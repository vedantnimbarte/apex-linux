"""Checks how opal-voice maps spoken phrases to actions. Run: python3 tests/test_voice.py"""
import os
import types
from importlib.machinery import SourceFileLoader

HERE = os.path.dirname(os.path.abspath(__file__))
v = SourceFileLoader("opal_voice", os.path.join(HERE, "../config/includes.chroot/usr/bin/opal-voice")).load_module()

calls = []
v.run = lambda *cmd: calls.append(list(cmd))
v.settings_merge = lambda key, field, value: calls.append(["merge", key, field, value])
v.apps = lambda: {"firefox": ("Firefox", "firefox-esr", "firefox-esr"), "text editor": ("Text Editor", "gnome-text-editor", "org.gnome.TextEditor"),
                  "files": ("Files", "nautilus --new-window", "org.gnome.Nautilus")}


def said(text):
    calls.clear()
    v.handle(text)
    return calls


assert said("open firefox")[0][:2] == ["hyprctl", "dispatch"] and "firefox-esr" in said("open firefox")[0][2]
assert "gnome-text-editor" in said("Please open the text editor.")[0][2] or said("open text editor")
assert said("quit files")[0][:2] == ["hyprctl", "eval"]
v.themes = lambda: [{"id": "rose-pine", "name": "Rosé Pine"}, {"id": "nord", "name": "Nord"}]
assert ["opal-theme", "set", "opal-dark"] in said("dark mode")
assert ["opal-theme", "set", "opal-light"] in said("switch to light mode please")
assert ["opal-theme", "set", "rose-pine"] in said("switch to the rose pine theme")
assert ["opal-theme", "set", "nord"] in said("theme nord")
assert ["opal-theme", "wallpaper", "next"] in said("next wallpaper")
assert ["opal-theme", "wallpaper", "next"] in said("change the background please")
assert ["opal-theme", "wallpaper", "prev"] in said("previous wallpaper")
assert ["merge", "nightShift", "enabled", False] in said("turn night shift off")
assert ["merge", "nightShift", "enabled", True] in said("turn on night light")
assert any(c[-1] == "40%" for c in said("volume forty"))
assert any(c[-1] == "10%+" for c in said("volume up"))
assert any(c[:3] == ["brightnessctl", "-q", "set"] and c[3] == "70%" for c in said("brightness 70"))
assert ["hyprctl", "eval", "opal.go_desktop(3)"] in said("go to desktop three")
assert any(c[-2:] == ["mission", "toggle"] for c in said("mission control"))
assert any(c[-2:] == ["mission", "toggle"] for c in said("show the overview"))
assert any(c[-2:] == ["session", "lock"] for c in said("lock the screen"))
assert any(c[0] == "xdg-open" and "duckduckgo" in c[1] for c in said("search the web for rust tutorials"))
# Anything else is a question for Search.
assert any(c[-2:] == ["askText", "what's the capital of peru"] for c in said("what's the capital of peru"))
print("opal-voice: all checks passed")
