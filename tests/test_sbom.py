# Run: python3 tests/test_sbom.py   (the ISO's CycloneDX SBOM from live-build's package list)
import json
import os
import subprocess
import sys
import tempfile
from importlib.machinery import SourceFileLoader

TOOL = os.path.join(os.path.dirname(__file__), "../tools/sbom.py")
sbom = SourceFileLoader("sbom", TOOL).load_module()

LIST = "zlib1g:amd64\t1:1.3.dfsg+really1.3.1-1+b1\nbash\t5.2.37-2+b5\n\nosprey-desktop\t0.3+20261130085150\nlibstdc++6:amd64\t14.2.0-19\n"

pkgs = sbom.parse(LIST, "amd64")
assert [p[0] for p in pkgs] == ["bash", "libstdc++6", "osprey-desktop", "zlib1g"], pkgs
assert sbom.parse("bash\t5.2\n")[0] == ("bash", "5.2", None)
try:
    sbom.parse("bash\n")
    assert False, "a line without a version"
except ValueError:
    pass

assert sbom.purl("zlib1g", "1:1.3.dfsg+really1.3.1-1+b1", "amd64") == "pkg:deb/debian/zlib1g@1%3A1.3.dfsg%2Breally1.3.1-1%2Bb1?arch=amd64"
assert sbom.purl("libstdc++6", "14.2.0-19", "arm64") == "pkg:deb/debian/libstdc%2B%2B6@14.2.0-19?arch=arm64"
assert sbom.purl("osprey-desktop", "0.3", "amd64") == "pkg:deb/osprey/osprey-desktop@0.3?arch=all"
assert sbom.purl("bash", "5.2", None) == "pkg:deb/debian/bash@5.2"

with tempfile.TemporaryDirectory() as d:
    path = os.path.join(d, "live-image-amd64.packages")
    with open(path, "w") as f:
        f.write(LIST)
    env = dict(os.environ, SOURCE_DATE_EPOCH="1764492710")
    run = lambda: subprocess.run([sys.executable, TOOL, path, "0.3"], env=env, capture_output=True, text=True, check=True).stdout
    out = run()
    assert out == run(), "same list, same SBOM"
    doc = json.loads(out)
    assert doc["bomFormat"] == "CycloneDX" and doc["specVersion"] == "1.5" and doc["version"] == 1
    assert doc["serialNumber"].startswith("urn:uuid:")
    assert doc["metadata"]["timestamp"] == "2025-11-30T08:51:50Z", doc["metadata"]
    assert doc["metadata"]["component"]["type"] == "operating-system"
    assert (doc["metadata"]["component"]["name"], doc["metadata"]["component"]["version"]) == ("Osprey", "0.3")
    by = {c["name"]: c for c in doc["components"]}
    assert all(c["type"] == "library" for c in doc["components"])
    assert by["bash"]["purl"] == "pkg:deb/debian/bash@5.2.37-2%2Bb5?arch=amd64", by["bash"]
    assert by["osprey-desktop"]["purl"].startswith("pkg:deb/osprey/osprey-desktop@")
    assert by["zlib1g"]["version"] == "1:1.3.dfsg+really1.3.1-1+b1"
    with open(path, "a") as f:
        f.write("curl\t8.14.1-2\n")
    assert json.loads(run())["serialNumber"] != doc["serialNumber"], "the serial number follows the content"
print("sbom: all checks passed")
