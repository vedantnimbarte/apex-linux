"""Checks Files' helper: names, sorting, copy/move (never overwriting), archives and Put Back.
Run: python3 tests/test_files.py"""
import os
import subprocess
import shutil
import tempfile
from importlib.machinery import SourceFileLoader

HERE = os.path.dirname(os.path.abspath(__file__))
f = SourceFileLoader("osprey_files", os.path.join(HERE, "../config/includes.chroot/usr/bin/osprey-files")).load_module()

# Names
assert f.split_ext("photo.JPG") == ("photo", ".JPG")
assert f.split_ext("backup.tar.gz") == ("backup", ".tar.gz")
assert f.split_ext(".bashrc") == (".bashrc", "")
assert [e["name"] for e in f.sort_entries([{"name": n, "dir": n == "b", "mtime": 0, "size": 0, "kind": ""}
                                           for n in ["File 10", "file 2", "b", "File 1"]])] == ["b", "File 1", "file 2", "File 10"]
assert f.valid_name("a/b") and f.valid_name("  ") and f.valid_name("..") and not f.valid_name("Notes.txt")
assert f.to_path("file:///home/a%20b/x", "/") == "/home/a b/x" and f.to_path("trash:///foo") == f.TRASH
assert f.inside("/a/b/c", "/a/b") and not f.inside("/a/bc", "/a/b")

# "Show in Folder" (FileManager1): one window per folder, its items selected together; non-local URIs skipped.
assert f.fm1_targets(["file:///home/a/x%201.txt", "file:///home/a/y", "file:///tmp/z", "https://e.com/f"]) == \
    ["/home/a/x 1.txt\n/home/a/y", "/tmp/z"]
assert f.fm1_targets(["file:///home/a", "file:///tmp"], folders=True) == ["/home/a", "/tmp"]


def tree(root, spec):
    for name, body in spec.items():
        p = os.path.join(root, name)
        if isinstance(body, dict):
            os.makedirs(p, exist_ok=True)
            tree(p, body)
        else:
            with open(p, "w") as fh:
                fh.write(body)


def read(p):
    with open(p) as fh:
        return fh.read()


with tempfile.TemporaryDirectory() as t:
    src, dst = os.path.join(t, "src"), os.path.join(t, "dst")
    tree(t, {"src": {"a.txt": "A", "pics": {"x.png": "X" * 5000, "sub": {"y": "Y"}}}, "dst": {"a.txt": "old"}})
    os.symlink("a.txt", os.path.join(src, "link"))

    assert f.unique_name(dst, "a.txt") == "a 2.txt"
    assert f.unique_name(src, "a.txt", suffix=" copy") == "a copy.txt"

    # Copy: the taken name gets " 2", nothing is overwritten; folders, links and contents come along.
    events = []
    j = f.Job(1, "copy", events.append)
    j.transfer([os.path.join(src, "a.txt"), os.path.join(src, "pics"), os.path.join(src, "link")], dst, move=False)
    assert read(os.path.join(dst, "a.txt")) == "old" and read(os.path.join(dst, "a 2.txt")) == "A"
    assert read(os.path.join(dst, "pics", "sub", "y")) == "Y" and os.readlink(os.path.join(dst, "link")) == "a.txt"
    assert j.total == j.done == 1 + 5000 + 1 and events[-1]["total"] == j.total
    assert os.path.exists(os.path.join(src, "a.txt"))

    # Copy onto its own folder: "a copy.txt"; moving onto its own folder does nothing.
    f.Job(2, "copy").transfer([os.path.join(src, "a.txt")], src, move=False)
    assert read(os.path.join(src, "a copy.txt")) == "A"
    j = f.Job(3, "move")
    j.transfer([os.path.join(src, "a copy.txt")], src)
    assert j.made == [] and os.path.exists(os.path.join(src, "a copy.txt"))

    # A folder can't go inside itself.
    try:
        f.Job(4, "copy").transfer([os.path.join(src, "pics")], os.path.join(src, "pics", "sub"))
        raise AssertionError("copied a folder into itself")
    except RuntimeError as e:
        assert "inside itself" in str(e)

    # Move (same disk, move=None): renamed into place.
    j = f.Job(5, "move")
    j.transfer([os.path.join(src, "a copy.txt")], dst)
    assert j.op == "move" and not os.path.exists(os.path.join(src, "a copy.txt")) and read(os.path.join(dst, "a copy.txt")) == "A"

    # Cancelling a copy leaves nothing half-made.
    j = f.Job(6, "copy")
    j.cancelled = True
    try:
        j.transfer([os.path.join(src, "pics")], os.path.join(t, "dst"), move=False)
    except f.Cancelled:
        pass
    assert not os.path.exists(os.path.join(dst, "pics 2"))

    # Compress and extract: one folder in, the same folder out (as "pics 2" next to the original).
    j = f.Job(7, "compress")
    j.compress([os.path.join(src, "pics")])
    assert j.made == [os.path.join(src, "pics.zip")]
    j = f.Job(8, "extract")
    j.extract(os.path.join(src, "pics.zip"))
    assert j.made == [os.path.join(src, "pics 2")] and read(os.path.join(src, "pics 2", "sub", "y")) == "Y"
    # Several items: "Archive.zip", extracted into a folder named after it.
    j = f.Job(9, "compress")
    j.compress([os.path.join(src, "a.txt"), os.path.join(src, "pics")])
    j = f.Job(10, "extract")
    j.extract(j_zip := os.path.join(src, "Archive.zip"))
    assert read(os.path.join(src, "Archive", "a.txt")) == "A" and os.path.isdir(os.path.join(src, "Archive", "pics"))
    assert not [n for n in os.listdir(src) if n.startswith(".osprey-extract")]

    # Put Back: to the original place (" 2" if it's taken again), and the .trashinfo goes.
    trash = os.path.join(t, "Trash")
    tree(trash, {"files": {"a.txt": "T"}, "info": {"a.txt.trashinfo": "[Trash Info]\n"}})
    back = f.put_back(os.path.join(trash, "files", "a.txt"), os.path.join(src, "a.txt"))
    assert back == os.path.join(src, "a 2.txt") and read(back) == "T"
    assert not os.path.exists(os.path.join(trash, "info", "a.txt.trashinfo"))

    # Listing hides dotfiles and .hidden names unless asked.
    tree(src, {".secret": "", ".hidden": "Archive\n"})
    names = [e["name"] for e in f.list_dir(src)["entries"]]
    assert ".secret" not in names and "Archive" not in names and names[0] == "pics"
    assert ".secret" in [e["name"] for e in f.list_dir(src, hidden=True)["entries"]]

    # Git: the branch and how many files changed, from the repository's folder or one inside it; None outside.
    assert f.list_dir(src)["git"] is None
    if shutil.which("git"):
        repo = os.path.join(t, "repo")
        os.makedirs(repo)
        tree(repo, {"a.txt": "A", "sub": {"b.txt": "B"}})
        run = lambda *a: subprocess.run(["git", "-C", repo, *a], check=True, capture_output=True)
        run("init", "-q", "-b", "main")
        assert f.git_state(repo) == {"branch": "main", "changed": 2}, f.git_state(repo)     # untracked count too
        run("add", "."); run("-c", "user.name=t", "-c", "user.email=t@t", "commit", "-qm", "x")
        assert f.git_state(os.path.join(repo, "sub")) == {"branch": "main", "changed": 0}
        open(os.path.join(repo, "a.txt"), "w").write("changed")
        assert f.git_state(repo)["changed"] == 1

print("ok")
