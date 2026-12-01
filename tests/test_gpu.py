# Run: python3 tests/test_gpu.py   (osprey-gpu: which machines are hybrid, and what "run" sets, on fake /sys trees)
import os
import subprocess
import tempfile

GPU = os.path.join(os.path.dirname(__file__), "../config/includes.chroot/usr/bin/osprey-gpu")


def machine(cards):
    """A fake /sys with cards [(vendor, boot_vga)], plus a connector entry that must be ignored."""
    root = tempfile.mkdtemp()
    for i, (vendor, boot) in enumerate(cards):
        d = os.path.join(root, "class/drm/card%d/device" % i)
        os.makedirs(d)
        open(os.path.join(d, "vendor"), "w").write(vendor + "\n")
        open(os.path.join(d, "boot_vga"), "w").write("%d\n" % boot)
    os.makedirs(os.path.join(root, "class/drm/card0-eDP-1/device"), exist_ok=True)
    return root


def gpu(root, *args):
    return subprocess.run(["bash", GPU, *args], env=dict(os.environ, OSPREY_SYS=root), capture_output=True, text=True)


def env_of(root):
    out = gpu(root, "run", "env").stdout
    return {k: v for k, v in (l.split("=", 1) for l in out.splitlines() if "=" in l)}


intel_nvidia = machine([("0x8086", 1), ("0x10de", 0)])
assert gpu(intel_nvidia, "hybrid").returncode == 0
e = env_of(intel_nvidia)
assert e.get("__NV_PRIME_RENDER_OFFLOAD") == "1" and e.get("__GLX_VENDOR_LIBRARY_NAME") == "nvidia" and "DRI_PRIME" not in e

intel_amd = machine([("0x8086", 1), ("0x1002", 0)])
assert gpu(intel_amd, "hybrid").returncode == 0 and env_of(intel_amd).get("DRI_PRIME") == "1"

apu_radeon = machine([("0x1002", 1), ("0x1002", 0)])
assert env_of(apu_radeon).get("DRI_PRIME") == "1"

one = machine([("0x1002", 1)])
assert gpu(one, "hybrid").returncode != 0, "one GPU: not hybrid"
assert "DRI_PRIME" not in env_of(one) and "__NV_PRIME_RENDER_OFFLOAD" not in env_of(one), "run still runs, unchanged"

desktop = machine([("0x10de", 1), ("0x8086", 0)])
assert gpu(desktop, "hybrid").returncode != 0, "screen on the graphics card: the integrated GPU isn't 'dedicated'"

assert gpu(one, "run").returncode == 2
print("osprey-gpu: all checks passed")
