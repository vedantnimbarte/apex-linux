"""Checks Activity Monitor's /proc parsing and rate maths (monitor-sample). Run: python3 tests/test_monitor.py"""
import os
from importlib.machinery import SourceFileLoader

HERE = os.path.dirname(os.path.abspath(__file__))
m = SourceFileLoader("monitor_sample", os.path.join(HERE, "../config/includes.chroot/usr/lib/osprey/monitor-sample")).load_module()

# /proc/stat: aggregate line and core count; CPU split from the change between two samples.
STAT1 = "cpu  100 0 50 800 50 0 0 0 0 0\ncpu0 50 0 25 400 25 0 0 0 0 0\ncpu1 50 0 25 400 25 0 0 0 0 0\nintr 1 2 3\n"
STAT2 = "cpu  160 20 70 880 70 0 0 0 0 0\ncpu0 80 10 35 440 35 0 0 0 0 0\ncpu1 80 10 35 440 35 0 0 0 0 0\n"
t1, cores = m.parse_stat(STAT1)
t2, _ = m.parse_stat(STAT2)
assert cores == 2 and t1 == [100, 0, 50, 800, 50, 0, 0, 0]
# delta: user 60 + nice 20 = 80, system 20, idle 80 + iowait 20 = 100, span 200
assert m.cpu_split(t1, t2) == {"user": 40.0, "system": 10.0, "idle": 50.0}

# A process that used 50 of the machine's 200 ticks on 2 cores used half a core... times 2 = 50 %.
assert m.proc_cpu(50, 200, 2) == 50.0
assert m.proc_cpu(100, 200, 2) == 100.0   # one whole core
assert m.proc_cpu(10, 0, 2) == 0.0

# /proc/PID/stat with a name holding spaces and parentheses.
STAT_PID = "1234 (Web Content (x)) S 1 1234 1234 0 -1 4194560 100 0 0 0 30 12 0 0 20 0 7 0 5000 123456789 2500 18446744073709551615"
p = m.parse_pid_stat(STAT_PID)
assert p == {"comm": "Web Content (x)", "state": "S", "ticks": 42, "threads": 7, "start": 5000, "rss": 2500}, p

# Names: comm is cut at 15 characters.
assert m.proc_name("gnome-text-edit", "/usr/bin/gnome-text-editor\0--new\0") == "gnome-text-editor"
assert m.proc_name("python3", "/usr/bin/python3\0x.py\0") == "python3"
assert m.proc_name("Isolated Web Co", "/usr/lib/firefox-esr/firefox-esr\0-contentproc\0") == "Isolated Web Co"

MEMINFO = """MemTotal:       16000000 kB
MemFree:         2000000 kB
MemAvailable:    9000000 kB
Buffers:          100000 kB
Cached:          4000000 kB
SwapCached:            0 kB
Shmem:            500000 kB
SReclaimable:     400000 kB
SwapTotal:       8000000 kB
SwapFree:        7000000 kB
HugePages_Total:       0
"""
mi = m.parse_meminfo(MEMINFO)
assert mi["MemTotal"] == 16000000 * 1024 and mi["HugePages_Total"] == 0
mem = m.memory(mi, 1.5)
assert mem["used"] == 7000000 * 1024 and mem["cached"] == 4000000 * 1024 and mem["swapUsed"] == 1000000 * 1024
assert mem["pressure"] == 1.5

assert m.parse_pressure("some avg10=2.31 avg60=0.50 avg300=0.10 total=1234\nfull avg10=1.00 avg60=0 avg300=0 total=1\n") == 2.31
assert m.parse_pressure("") == 0.0

# Whole disks only: partitions, loop and zram devices don't count twice.
DISKSTATS = """ 259       0 nvme0n1 100 0 2000 50 200 0 4000 80 0 100 130 0 0 0 0
 259       1 nvme0n1p1 50 0 1000 20 100 0 2000 40 0 50 60 0 0 0 0
   8       0 sda 10 0 100 5 20 0 300 9 0 10 14 0 0 0 0
   7       0 loop0 5 0 999 1 0 0 0 0 0 1 1 0 0 0 0
 252       0 zram0 5 0 999 1 9 0 999 0 0 1 1 0 0 0 0
 179       0 mmcblk0 1 0 8 1 1 0 8 1 0 1 1 0 0 0 0
 179       1 mmcblk0p1 1 0 8 1 1 0 8 1 0 1 1 0 0 0 0
"""
assert m.parse_diskstats(DISKSTATS) == ((2000 + 100 + 8) * 512, (4000 + 300 + 8) * 512)

NETDEV = """Inter-|   Receive                                                |  Transmit
 face |bytes    packets errs drop fifo frame compressed multicast|bytes    packets errs drop fifo colls carrier compressed
    lo: 5000      50    0    0    0     0          0         0     5000      50    0    0    0     0       0          0
  eth0: 1000      10    0    0    0     0          0         0      400       4    0    0    0     0       0          0
 wlan0: 2000      20    0    0    0     0          0         0      600       6    0    0    0     0       0          0
"""
assert m.parse_netdev(NETDEV) == (3000, 1000)

assert m.rate(1000, 3000, 2.0) == 1000
assert m.rate(3000, 1000, 2.0) == 0      # counter reset (interface gone): no negative rates
assert m.rate(0, 10, 0) == 0

IO = "rchar: 100\nwchar: 200\nsyscr: 1\nsyscw: 2\nread_bytes: 4096\nwrite_bytes: 8192\ncancelled_write_bytes: 0\n"
assert m.parse_io(IO) == (4096, 8192)

assert m.agent_of("0::/user.slice/user-1000.slice/user@1000.service/app.slice/osprey-agent-claude-1732000000.scope\n") == "claude"
assert m.agent_of("0::/user.slice/user-1000.slice/user@1000.service/app.slice/osprey-agent-gemini-cli-17320.scope") == "gemini-cli"
assert m.agent_of("0::/user.slice/user-1000.slice/session-2.scope") == ""

b = m.battery({"status": "Discharging", "capacity": "80", "energy_now": "40000000", "energy_full": "50000000", "power_now": "10000000"})
assert b == {"level": 80, "status": "Discharging", "hours": 4.0}, b
b = m.battery({"status": "Charging", "capacity": "80", "charge_now": "4000", "charge_full": "5000", "current_now": "2000"})
assert b["hours"] == 0.5
assert m.battery({"status": "Full", "capacity": "100", "energy_now": "", "power_now": ""})["hours"] is None

print("monitor: all tests passed")
