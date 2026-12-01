#!/usr/bin/env python3
"""CycloneDX 1.5 SBOM of an Osprey ISO, from live-build's package list.

  python3 tools/sbom.py live-image-amd64.packages VERSION > osprey-VERSION-amd64.sbom.cdx.json

The list has a line per installed package: "name<TAB>version", or "name:arch<TAB>version" for Multi-Arch
packages. Plain names get the architecture from the file name (live-image-<arch>.packages). The output is the
same for the same list: the serial number comes from the content, the time from SOURCE_DATE_EPOCH.
"""
import datetime
import json
import os
import re
import sys
import time
import uuid
from urllib.parse import quote


def parse(text, arch=None):
    packages = []
    for n, line in enumerate(text.splitlines(), 1):
        if not line.strip():
            continue
        fields = line.split()
        if len(fields) != 2:
            raise ValueError("line %d: expected name and version: %r" % (n, line))
        name, version = fields
        name, _, own_arch = name.partition(":")
        packages.append((name, version, own_arch or arch))
    return sorted(set(packages), key=lambda p: (p[0], p[2] or "", p[1]))


def purl(name, version, arch):
    # osprey-desktop is Osprey's own package (package.sh, Architecture: all), not Debian's.
    namespace, arch = ("osprey", "all") if name == "osprey-desktop" else ("debian", arch)
    # purl wants ":" (epochs) and "+" percent-encoded.
    p = "pkg:deb/%s/%s@%s" % (namespace, quote(name, safe=""), quote(version, safe=""))
    return p + "?arch=" + quote(arch, safe="") if arch else p


def sbom(packages, version):
    components = [{"type": "library", "bom-ref": purl(*p), "name": p[0], "version": p[1], "purl": purl(*p)}
                  for p in packages]
    osprey = {"type": "operating-system", "bom-ref": "osprey@" + version, "name": "Osprey", "version": version}
    serial = uuid.uuid5(uuid.NAMESPACE_URL, json.dumps([osprey, components], sort_keys=True))
    epoch = int(os.environ.get("SOURCE_DATE_EPOCH") or time.time())
    stamp = datetime.datetime.fromtimestamp(epoch, datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    return {
        "bomFormat": "CycloneDX",
        "specVersion": "1.5",
        "serialNumber": "urn:uuid:%s" % serial,
        "version": 1,
        "metadata": {"timestamp": stamp, "component": osprey},
        "components": components,
    }


def main(argv):
    if len(argv) != 3:
        sys.exit("usage: sbom.py LIST VERSION > sbom.cdx.json")
    match = re.search(r"live-image-([^./]+)\.packages$", argv[1])
    with open(argv[1], encoding="utf-8") as f:
        packages = parse(f.read(), match and match.group(1))
    json.dump(sbom(packages, argv[2]), sys.stdout, indent=2)
    print()


if __name__ == "__main__":
    main(sys.argv)
