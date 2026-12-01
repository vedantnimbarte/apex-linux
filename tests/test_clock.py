# Run: python3 tests/test_clock.py   (alarm checks and the systemd timers osprey-clock writes)
import datetime
import os
import tempfile
from importlib.machinery import SourceFileLoader

clock = SourceFileLoader("osprey_clock", os.path.join(os.path.dirname(__file__), "../config/includes.chroot/usr/bin/osprey-clock")).load_module()
calls = []
clock.systemctl = lambda *a: calls.append(a)

a = clock.clean({"id": "a1", "time": "7:05", "days": [5, 1, 1, 9], "label": "Wake up"})
assert a == {"id": "a1", "time": "07:05", "days": [1, 5], "label": "Wake up", "on": True}, a
for bad in [{"id": "../x", "time": "07:00"}, {"id": "a", "time": "24:00"}, {"id": "a", "time": "7"}]:
    try:
        clock.clean(bad)
        assert False, bad
    except (ValueError, AttributeError):
        pass

now = datetime.datetime(2026, 11, 29, 8, 0)
assert clock.on_calendar(a, now) == "Mon,Fri *-*-* 07:05:00"
assert clock.on_calendar(dict(a, days=[]), now) == "2026-11-30 07:05:00", "a time already past today rings tomorrow"
assert clock.on_calendar(dict(a, days=[], time="09:30"), now) == "2026-11-29 09:30:00"

with tempfile.TemporaryDirectory() as d:
    clock.ALARMS, clock.UNITS = os.path.join(d, "alarms.json"), os.path.join(d, "units")
    clock.set_alarm({"id": "a1", "time": "07:05", "days": [1], "label": "50% $HOME"})
    clock.set_alarm({"id": "a2", "time": "06:00", "on": False})
    assert [x["id"] for x in clock.load(clock.ALARMS, [])] == ["a2", "a1"], "sorted by time"
    assert sorted(os.listdir(clock.UNITS)) == ["osprey-alarm-a1.service", "osprey-alarm-a1.timer"], "only alarms that are on"
    service = open(os.path.join(clock.UNITS, "osprey-alarm-a1.service")).read()
    assert 'ring "50%% $$HOME" a1' in service, service
    assert "OnCalendar=Mon *-*-* 07:05:00" in open(os.path.join(clock.UNITS, "osprey-alarm-a1.timer")).read()
    clock.remove_alarm("a1")
    assert os.listdir(clock.UNITS) == []
    assert ("disable", "--now", "osprey-alarm-a1.timer") in calls
print("osprey-clock: all checks passed")
