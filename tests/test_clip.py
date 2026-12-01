# Run: python3 tests/test_clip.py   (clipboard history ordering and limits in osprey-clip)
import os
from importlib.machinery import SourceFileLoader

clip = SourceFileLoader("osprey_clip", os.path.join(os.path.dirname(__file__), "../config/includes.chroot/usr/bin/osprey-clip")).load_module()

a = clip.add([], "hi", 1)
b = clip.add(a, "yo", 2)
c = clip.add(b, "hi", 3)
assert [i["text"] for i in c] == ["hi", "yo"], "a repeated copy moves to the top, once"
assert c[0]["time"] == 3
assert clip.add(c, "   ", 4) is c, "blank copies are ignored"
assert clip.add(c, "x" * (clip.MAX_CHARS + 1), 4) is c, "huge copies are ignored"
assert len(clip.add([{"text": str(i)} for i in range(clip.MAX_ITEMS)], "new", 1)) == clip.MAX_ITEMS
print("osprey-clip: all checks passed")
