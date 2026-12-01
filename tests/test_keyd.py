# Run: python3 tests/test_keyd.py   (the keyd config settings-root writes for Sticky Keys and Slow Keys)
# With keyd installed (or KEYD=/path/to/keyd.rvaiya), every key name is also checked against keyd's own list.
import os
import re
import shutil
import subprocess
import tempfile

ROOT = os.path.join(os.path.dirname(__file__), "../config/includes.chroot/usr/lib/osprey/settings-root")
src = open(ROOT).read()
funcs = re.search(r"^KEYD_CONF=.*?(?=^keys_set\(\))", src, re.S | re.M).group(0)


def sh(cmd, conf):
    return subprocess.run(["bash", "-c", funcs.replace("/etc/keyd/osprey-a11y.conf", conf) + cmd],
                          capture_output=True, text=True, check=True).stdout


keyd = os.environ.get("KEYD") or shutil.which("keyd.rvaiya")
names = set(subprocess.run([keyd, "list-keys"], capture_output=True, text=True).stdout.split()) if keyd else set()

with tempfile.TemporaryDirectory() as d:
    conf = os.path.join(d, "osprey-a11y.conf")
    assert sh("keys_state", conf).strip() == "off 0", "no file: both off"
    for sticky, slow in [("on", "0"), ("off", "300"), ("on", "1000")]:
        out = sh(f"keys_conf {sticky} {slow}", conf)
        open(conf, "w").write(out)
        assert sh("keys_state", conf).split() == [sticky, slow], out[:80]
        body = [line for line in out.splitlines() if line and not line.startswith("#")]
        assert body[:3] == ["[ids]", "*", "[main]"], body[:3]
        sections = {}
        for line in body[2:]:
            if line.startswith("["):
                cur = sections.setdefault(line, [])
                continue
            key, val = line.split(" = ")
            cur.append(key)
            assert val.count("(") == val.count(")"), line
            assert (f"timeout(noop, {slow}, " in val) == (slow != "0"), line
            if names:
                assert key in names | {"shift", "control", "meta"}, key
        assert ("[shift]" in sections) == (sticky == "on"), "double tap locks only with Sticky Keys"
        assert ("a = timeout(noop, 300, a)" in out) == (slow == "300")
        assert "rightalt = " in out and "leftalt = " in out, "AltGr and Alt both handled, never swapped"
print("keyd config: all checks passed" + ("" if names else " (keyd not installed: key names not checked)"))
