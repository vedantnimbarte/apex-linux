"""Checks for the install engine's disk logic. Run: python tests/test_install_engine.py"""
import importlib.machinery
import importlib.util
import os
import sys

sys.dont_write_bytecode = True   # don't leave __pycache__ inside the image tree

here = os.path.dirname(os.path.abspath(__file__))
path = os.path.join(here, "..", "config", "includes.chroot", "usr", "lib", "osprey", "install-engine")
loader = importlib.machinery.SourceFileLoader("engine", path)
spec = importlib.util.spec_from_loader("engine", loader)
E = importlib.util.module_from_spec(spec)
loader.exec_module(E)

GiB = 1024 ** 3
SS = 512


def table(parts, total_gib=100, ss=SS):
    total = total_gib * GiB // ss
    return {"partitiontable": {"label": "gpt", "sectorsize": ss, "firstlba": 34, "lastlba": total - 34,
                               "partitions": [{"start": s, "size": n, "node": f"/dev/x{i + 1}", "type": t}
                                              for i, (s, n, t) in enumerate(parts)]}}


def sectors(gib):
    return gib * GiB // SS


def no_overlap(parts):
    spans = sorted((p["start"], p["start"] + p["size"]) for p in parts)
    return all(a_end <= b_start for (_, a_end), (b_start, _) in zip(spans, spans[1:]))


# --- free_gaps ---------------------------------------------------------------
# Empty disk: one gap covering almost everything, MiB aligned.
g = E.free_gaps(table([]))
assert len(g) == 1 and g[0]["start"] == 2048 and g[0]["start"] % 2048 == 0
assert g[0]["bytes"] > 99 * GiB

# Windows layout (EFI 100M, MSR 16M, C: 60G) leaves ~40G at the end.
win = [(2048, sectors(1) // 10, E.EFI_TYPE), (2048 + sectors(1) // 10, 32768, "E3C9E316"),
       (2048 + sectors(1) // 10 + 32768, sectors(60), "EBD0A0A2")]
g = E.free_gaps(table(win))
assert len(g) == 1, g
gap = g[0]
assert 38 * GiB < gap["bytes"] < 41 * GiB
assert gap["start"] >= win[-1][0] + win[-1][1], "gap must start after C:"
assert gap["start"] % 2048 == 0 and (gap["end"] + 1) % 2048 == 0

# Gaps smaller than 20 GB are not offered; several gaps come largest first.
small = [(2048, sectors(85), "x")]
assert E.free_gaps(table(small)) == []
two = [(2048, sectors(10), "x"), (sectors(40), sectors(10), "x")]
g = E.free_gaps(table(two))
assert [round(x["bytes"] / GiB) for x in g] == [50, 30], g

# 4K-sector disks align to 256 sectors.
g = E.free_gaps(table([], ss=4096), )
assert g and g[0]["start"] % 256 == 0

# --- layout ------------------------------------------------------------------
parts = E.layout(2048, sectors(100) - 35, SS, need_efi=True, encrypt=False)
assert [p["role"] for p in parts] == ["efi", "root"]
assert parts[0]["size"] * SS == E.EFI_SIZE and no_overlap(parts)
assert all(p["start"] % 2048 == 0 for p in parts)
assert parts[-1]["start"] + parts[-1]["size"] <= sectors(100) - 34

parts = E.layout(2048, sectors(100) - 35, SS, need_efi=True, encrypt=True)
assert [p["role"] for p in parts] == ["efi", "boot", "root"] and no_overlap(parts)

# Alongside Windows: reuse its EFI, stay inside the gap.
parts = E.layout(gap["start"], gap["end"], SS, need_efi=False, encrypt=False)
assert [p["role"] for p in parts] == ["root"]
assert parts[0]["start"] >= gap["start"] and parts[0]["start"] + parts[0]["size"] - 1 <= gap["end"]

try:
    E.layout(2048, sectors(15), SS, need_efi=True, encrypt=False)
    raise AssertionError("15 GB must be refused")
except ValueError:
    pass

# --- sfdisk script, fstab ----------------------------------------------------
s = E.sfdisk_script(E.layout(2048, sectors(100) - 35, SS, True, False))
assert s.count("\n") == 2 and "type=" + E.EFI_TYPE in s and 'name="Osprey"' in s

f = E.fstab("ROOT", "EFI")
for mnt in ["/ ", "/home ", "/.snapshots ", "/var/log ", "/var/cache ", "/boot/efi "]:
    assert mnt in f, mnt
assert "subvol=/@home" in f and "UUID=EFI" in f and "/boot " not in f

f = E.fstab("ROOT", "EFI", boot_uuid="BOOT", home={"uuid": "HOME", "fstype": "ext4"})
assert "subvol=/@home" not in f and "UUID=HOME  /home        ext4" in f and "UUID=BOOT  /boot" in f

# --- validate_plan -----------------------------------------------------------
ok = {"mode": "erase", "disk": "/dev/nvme0n1", "hostname": "osprey"}
assert E.validate_plan(dict(ok))
for bad in [
    {"mode": "format-everything"},
    {"mode": "erase", "disk": "/dev/sda; rm -rf /"},
    {"mode": "alongside", "disk": "/dev/sda"},
    {"mode": "manual", "root": "/dev/sda2"},
    {**ok, "encrypt": True, "passphrase": "ab"},
    {**ok, "encrypt": True, "passphrase": "1234567"},       # under MIN_PASSPHRASE
    {**ok, "hostname": "bad name"},
    {**ok, "user": {"name": "Root User"}},
]:
    try:
        E.validate_plan(bad)
        raise AssertionError(f"accepted bad plan {bad}")
    except ValueError:
        pass


# --- validate_plan: unlock with the TPM and a PIN ----------------------------
def refused(plan, why):
    try:
        E.validate_plan(plan)
    except ValueError as e:
        assert why in str(e), (plan, str(e))
        return
    raise AssertionError(f"accepted bad plan {plan}")


enc = {**ok, "encrypt": True, "passphrase": "long enough"}
E.has_tpm, E.secure_boot_on = (lambda: True), (lambda: True)
assert E.validate_plan({**enc, "tpmPin": "482916"})
assert E.validate_plan({**enc, "tpmPin": "x" * 64})
assert E.validate_plan({**enc, "tpmPin": "über-geheim"})     # letters and non-ASCII are fine
assert E.validate_plan(dict(enc))                           # no PIN: nothing to check
refused({**enc, "tpmPin": "12345"}, "6 to 64")
refused({**enc, "tpmPin": "x" * 65}, "6 to 64")
refused({**enc, "tpmPin": ""}, "6 to 64")
refused({**enc, "tpmPin": 482916}, "6 to 64")
refused({**enc, "tpmPin": "1234\n5678"}, "control characters")
refused({**enc, "tpmPin": "1234\x7f5678"}, "control characters")
refused({**ok, "tpmPin": "482916"}, "needs encryption")
E.has_tpm = lambda: False
refused({**enc, "tpmPin": "482916"}, "TPM 2.0")
assert E.validate_plan(dict(enc))                           # without the PIN, no TPM is fine
E.has_tpm, E.secure_boot_on = (lambda: True), (lambda: False)
refused({**enc, "tpmPin": "482916"}, "Secure Boot")

print("install-engine: all checks passed")
