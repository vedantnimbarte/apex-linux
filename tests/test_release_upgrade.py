"""Checks osprey-release-upgrade's APT sources switch (trixie -> forky): Debian's suites in sources.list, *.list
and *.sources move, other repositories (their own Signed-By key) and Osprey's own (Suites: ./) don't; the backports
pin follows. Needs bash and awk. Run: python3 tests/test_release_upgrade.py"""
import os
import subprocess
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
SCRIPT = os.path.join(HERE, "../config/includes.chroot/usr/bin/osprey-release-upgrade")

FILES = {
    "sources.list": """\
deb http://deb.debian.org/debian trixie main contrib non-free non-free-firmware
deb-src http://deb.debian.org/debian trixie-updates main
deb [arch=amd64 signed-by=/usr/share/keyrings/debian-archive-keyring.gpg] http://security.debian.org/debian-security trixie-security main
  deb   http://deb.debian.org/debian   trixie-backports main
# deb http://deb.debian.org/debian trixie main
deb http://mirror.example.edu/debian trixie2 main
""",
    "sources.list.d/docker.list": "deb [arch=amd64 signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/debian trixie stable\n",
    "sources.list.d/debian.sources": """\
Types: deb deb-src
URIs: https://deb.debian.org/debian
Suites: trixie trixie-updates trixie-backports
Components: main
Signed-By: /usr/share/keyrings/debian-archive-keyring.pgp

# security
Types: deb
URIs: https://security.debian.org/debian-security
suites: trixie-security
Components: main
""",
    "sources.list.d/vendor.sources": """\
Types: deb
URIs: https://vendor.example.com/debian
Suites: trixie
Components: main
Signed-By:
 -----BEGIN PGP PUBLIC KEY BLOCK-----
 .
 mQINBGexample
 -----END PGP PUBLIC KEY BLOCK-----
""",
    "sources.list.d/osprey.sources": """\
Types: deb
URIs: https://github.com/vedantnimbarte/osprey-linux/releases/download/apt/
Suites: ./
Trusted: yes
""",
    "preferences.d/osprey-backports": "Package: *\nPin: release n=trixie-backports\nPin-Priority: 500\n",
}

root = tempfile.mkdtemp()
for name, text in FILES.items():
    path = os.path.join(root, "etc/apt", name)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", newline="\n") as f:
        f.write(text)
subprocess.run(["bash", SCRIPT, "--switch-sources", root, "trixie", "forky"], check=True)
got = {name: open(os.path.join(root, "etc/apt", name)).read() for name in FILES}

lines = got["sources.list"].splitlines()
assert lines[0] == "deb http://deb.debian.org/debian forky main contrib non-free non-free-firmware", lines[0]
assert lines[1] == "deb-src http://deb.debian.org/debian forky-updates main", lines[1]
assert lines[2].endswith("debian-security forky-security main"), lines[2]
assert lines[3] == "  deb   http://deb.debian.org/debian   forky-backports main", lines[3]
assert lines[4] == "# deb http://deb.debian.org/debian trixie main", "comments stay"
assert lines[5].endswith(" trixie2 main"), "only whole suite names"
assert got["sources.list.d/docker.list"] == FILES["sources.list.d/docker.list"], "other repositories keep theirs"

deb = got["sources.list.d/debian.sources"]
assert "Suites: forky forky-updates forky-backports\n" in deb, deb
assert "suites: forky-security\n" in deb, deb
assert "trixie" not in deb, deb
assert "trixie" in got["sources.list.d/vendor.sources"] and "-----END PGP PUBLIC KEY BLOCK-----" in got["sources.list.d/vendor.sources"]
for name in "sources.list.d/osprey.sources", "sources.list.d/vendor.sources":   # untouched, byte for byte (conffiles)
    assert got[name] == FILES[name], name
assert "Pin: release n=forky-backports\n" in got["preferences.d/osprey-backports"]

# Running it again changes nothing.
subprocess.run(["bash", SCRIPT, "--switch-sources", root, "trixie", "forky"], check=True)
assert got == {name: open(os.path.join(root, "etc/apt", name)).read() for name in FILES}
print("ok")
