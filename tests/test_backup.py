"""Checks osprey-backup's restore logic: backup timestamps, path checks, where restored files go.
Run: python3 tests/test_backup.py"""
import os
import re
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
src = open(os.path.join(HERE, "../config/includes.chroot/usr/bin/osprey-backup"), encoding="utf-8").read()
b = {"__name__": "osprey_backup"}
exec(re.search(r"RESTORE_PY <<'EOF'\n(.*?)\nEOF\n", src, re.S).group(1), b)


def raises(f, *a, **k):
    try:
        f(*a, **k)
    except ValueError:
        return True
    return False


# Backups on the disk: newest first, home and system paired by timestamp, anything else ignored.
got = b["backups"](["@home.20261128T1400", "@.20261128T1400", "@home.20261127T0900", "@home.20261128T1400_1",
                    "@.20261126T0100", "@home.latest", "@home.2026112T1400", "notes.txt", "@home.20261128T1400;rm"])
assert [x["stamp"] for x in got] == ["20261128T1400_1", "20261128T1400", "20261127T0900", "20261126T0100"], got
assert got[1]["home"] and got[1]["system"] and not got[0]["system"] and not got[3]["home"]
assert got[1]["time"] > got[2]["time"]

# Paths: relative to home or absolute inside it; never .., never outside, never home itself (that's restore-home).
H = "/home/ana"
assert b["rel"]("Documents/a.txt", H) == os.path.join("Documents", "a.txt")
assert b["rel"]("/home/ana/Documents/./a.txt", H) == os.path.join("Documents", "a.txt")
assert b["rel"]("/home/ana/", H, allow_home=True) == ""
for bad in ["../bob/x", "Documents/../../etc", "/etc/passwd", "/home/anabel/x", "~/x", "", "/home/ana", "."]:
    assert raises(b["rel"], bad, H), bad
assert raises(b["home_in"], "/nonexistent", H, "20261128T1400/../x")
assert raises(b["home_in"], "/nonexistent", H, "")

# With real folders: a backup snapshot and a home.
tmp = tempfile.mkdtemp()
snap, home, outside = (os.path.join(tmp, d) for d in ("snap", "home", "outside"))
for d in (snap + "/Documents/Old", home + "/Documents", outside):
    os.makedirs(d)
for f in (snap + "/Documents/report.pdf", snap + "/.bashrc", snap + "/Documents/Old/x.txt",
          home + "/Documents/report.pdf", home + "/Documents/report (restored).pdf", outside + "/secret"):
    open(f, "w").close()
links = True
try:
    os.symlink(outside, os.path.join(snap, "escape"))
    os.symlink(outside, os.path.join(home, "Linked"))
except OSError:   # Windows without symlink rights
    links = False

j = os.path.join
assert b["source"](snap, j("Documents", "report.pdf")) == j(os.path.realpath(snap), "Documents", "report.pdf")
assert raises(b["source"], snap, j("Documents", "missing.txt"))
if links:
    assert raises(b["source"], snap, j("escape", "secret"))          # a symlinked folder leading out
    assert b["source"](snap, "escape").endswith("escape")              # the link itself is fine (copied as a link)
    assert raises(b["target"], home, j("Linked", "x"))                 # nor into a symlinked folder that leads out
    assert raises(b["target"], home, "x", to="Linked")

# Where restored files go.
real = os.path.realpath(home)
t = b["target"]
assert t(home, j("Documents", "new.txt")) == j(real, "Documents", "new.txt")
assert t(home, j("Documents", "report.pdf")) == j(real, "Documents", "report (restored 2).pdf")
assert t(home, j("Documents", "report.pdf"), replace=True) == j(real, "Documents", "report.pdf")
assert t(home, "Documents", is_dir=True) == j(real, "Documents (restored)")
assert t(home, j("Documents", "report.pdf"), to="") == j(real, "report.pdf")
assert t(home, j("Gone", "a.txt")) == j(real, "Gone", "a.txt")      # folder deleted since: recreated
open(j(home, ".bashrc"), "w").close()
assert t(home, ".bashrc") == j(real, ".bashrc (restored)")

# Browsing: folders first, hidden last.
assert [e["name"] for e in b["entries"](snap) if e["name"] != "escape"] == ["Documents", ".bashrc"]
assert b["entries"](j(snap, "Documents"))[0] == {"name": "Old", "dir": True, "size": 0}

print("backup: ok")
