"""Checks how Disk Utility shapes lsblk output (osprey-disks list). Run: python3 tests/test_disks.py"""
import os
from importlib.machinery import SourceFileLoader

HERE = os.path.dirname(os.path.abspath(__file__))
d = SourceFileLoader("osprey_disks", os.path.join(HERE, "../config/includes.chroot/usr/bin/osprey-disks")).load_module()


def dev(name, typ, size, path=None, **kw):
    n = {"name": name, "path": path or "/dev/" + name, "type": typ, "size": size, "fstype": None, "label": None,
         "partlabel": None, "uuid": None, "tran": None, "rm": False, "model": None, "mountpoints": [None],
         "fsused": None, "fsavail": None, "ro": False}
    n.update(kw)
    return n


TREE = [
    # Installed Osprey: EFI + LUKS with Btrfs subvolumes.
    dev("nvme0n1", "disk", 512e9, tran="nvme", model="Samsung SSD 980 ", children=[
        dev("nvme0n1p1", "part", 1e9, fstype="vfat", mountpoints=["/boot/efi"], fsused=6e6, fsavail=994e6),
        dev("nvme0n1p2", "part", 511e9, fstype="crypto_LUKS", children=[
            dev("root", "crypt", 511e9, path="/dev/mapper/root", fstype="btrfs", label="Osprey",
                mountpoints=["/home", "/", "/.snapshots"], fsused="100000000000", fsavail="400000000000")]),
    ]),
    # A second internal disk with Windows on it.
    dev("sda", "disk", 1e12, tran="sata", model="WDC", children=[
        dev("sda1", "part", 1e12, fstype="ntfs", label="Windows")]),
    # USB stick: one mounted partition, one locked LUKS partition.
    dev("sdb", "disk", 64e9, tran="usb", rm=True, model="SanDisk", children=[
        dev("sdb1", "part", 32e9, fstype="exfat", label="STICK", mountpoints=["/media/osprey/STICK"], fsused=1e9, fsavail=31e9),
        dev("sdb2", "part", 32e9, fstype="crypto_LUKS")]),
    # Superfloppy: a filesystem straight on the disk, no partitions.
    dev("sdc", "disk", 8e9, tran="usb", fstype="vfat", label="CAMERA"),
    # Empty disk: no volumes.
    dev("sdd", "disk", 4e9, tran="usb"),
    dev("zram0", "disk", 8e9, mountpoints=["[SWAP]"]),
    dev("loop0", "loop", 1e9, fstype="squashfs", mountpoints=["/run/live/rootfs/filesystem.squashfs"]),
]

disks = {x["name"]: x for x in d.shape(TREE)}
assert set(disks) == {"nvme0n1", "sda", "sdb", "sdc", "sdd"}, disks.keys()

nv = disks["nvme0n1"]
assert nv["system"] and not nv["external"] and nv["model"] == "Samsung SSD 980" and nv["tran"] == "nvme"
efi, root = nv["volumes"]
assert efi["system"] and efi["used"] == 6000000
assert root["path"] == "/dev/mapper/root" and root["part"] == "/dev/nvme0n1p2" and root["system"]
assert root["label"] == "Osprey" and root["used"] == 100000000000 and root["mounts"] == ["/home", "/", "/.snapshots"]

sda = disks["sda"]
assert not sda["system"] and not sda["external"] and sda["volumes"][0]["mounts"] == []

usb = disks["sdb"]
assert usb["external"] and not usb["system"]
stick, locked = usb["volumes"]
assert stick["mounts"] == ["/media/osprey/STICK"] and not stick["system"] and stick["part"] == "/dev/sdb1"
assert locked["locked"] and locked["fstype"] == "crypto_LUKS"

cam = disks["sdc"]["volumes"]
assert len(cam) == 1 and cam[0]["path"] == cam[0]["part"] == "/dev/sdc" and cam[0]["label"] == "CAMERA"
assert disks["sdd"]["volumes"] == []

# The live USB stick Osprey was started from counts as the system disk.
live = d.shape([dev("sde", "disk", 16e9, tran="usb", rm=True, children=[
    dev("sde1", "part", 4e9, fstype="iso9660", mountpoints=["/run/live/medium"])])])[0]
assert live["external"] and live["system"]

# Device paths the helpers accept.
assert d.DEVICE.match("/dev/sdb") and d.DEVICE.match("/dev/nvme0n1p2")
assert not d.DEVICE.match("/dev/mapper/root") and not d.DEVICE.match("/dev/sdb; rm -rf /") and not d.DEVICE.match("/dev/../sda")

print("disks: all tests passed")
