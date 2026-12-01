#!/usr/bin/env python3
"""Osprey translations (see usr/share/osprey/ui/I18n.qml).

  python3 tools/i18n.py template      write i18n/template.json: every I18n.tr("…") text, translations empty
  python3 tools/i18n.py check LANG    texts in i18n/LANG.json that no longer exist, and how many are missing
  python3 tools/i18n.py wrap FILE…    wrap plain display texts (text: "…", title: "…" …) in I18n.tr()

A translator copies template.json to LANG.json ("de", "pt_BR"…) and fills in the values; empty ones stay
English. Run `template` after changing texts.
"""
import json
import os
import re
import sys

OSPREY = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "config", "includes.chroot", "usr", "share", "osprey")
I18N = os.path.join(OSPREY, "i18n")
TR = re.compile(r'I18n\.tr\("((?:[^"\\]|\\.)*)"\s*[,)]')   # tr("text") or tr("text %1", value)
# Properties that are shown to people. A value is wrapped when it reads like words: it has a capital letter
# and isn't a colour, path or command (icon names and keys are lowercase).
PROPS = r"text|title|subtitle|label|detail|hint|placeholder|placeholderText|caption"
PLAIN = re.compile(r'(\b(?:%s)\s*:\s*)"([^"\\]*)"' % PROPS)


def texts():
    found = set()
    for root, _, files in os.walk(OSPREY):
        for f in files:
            if f.endswith((".qml", ".js")):
                with open(os.path.join(root, f), encoding="utf-8") as fh:
                    found.update(json.loads('"%s"' % m) for m in TR.findall(fh.read()))
    return found


def wraps(value):
    return re.search(r"[A-Z]", value) and not value.startswith(("#", "/", "qrc:", "file:")) and "/" not in value


def wrap(path):
    prefix = "I18n"   # apps import "ui"; the shell, installer and greeter have a link to ui/I18n.qml (package.sh)
    with open(path, encoding="utf-8") as fh:
        src = fh.read()
    out = PLAIN.sub(lambda m: '%s%s.tr("%s")' % (m[1], prefix, m[2]) if wraps(m[2]) else m[0], src)
    if out != src:
        with open(path, "w", encoding="utf-8", newline="\n") as fh:
            fh.write(out)
    return out.count(prefix + ".tr(") - src.count(prefix + ".tr(")


def main(args):
    cmd = args[0] if args else ""
    if cmd == "template":
        os.makedirs(I18N, exist_ok=True)
        with open(os.path.join(I18N, "template.json"), "w", encoding="utf-8", newline="\n") as fh:
            json.dump({t: "" for t in sorted(texts())}, fh, ensure_ascii=False, indent=1)
            fh.write("\n")
        print(len(texts()), "texts")
    elif cmd == "check" and len(args) == 2:
        with open(os.path.join(I18N, args[1] + ".json"), encoding="utf-8") as fh:
            done = json.load(fh)
        now = texts()
        for t in sorted(set(done) - now):
            print("gone:", t)
        print("%d of %d translated" % (sum(1 for t in now if done.get(t)), len(now)))
    elif cmd == "wrap" and len(args) > 1:
        print(sum(wrap(p) for p in args[1:]), "texts wrapped")
    else:
        sys.exit(__doc__)


def demo():
    assert wraps("Wi-Fi") and wraps("Free: ") and not wraps("wifi") and not wraps("#FFF") and not wraps("/usr/X")
    m = PLAIN.sub(lambda m: '%sI18n.tr("%s")' % (m[1], m[2]) if wraps(m[2]) else m[0],
                  'text: "Hello"; label: "wifi"; title: cond ? "A" : "B"; detail: "Up " + n')
    assert m == 'text: I18n.tr("Hello"); label: "wifi"; title: cond ? "A" : "B"; detail: I18n.tr("Up ") + n', m
    assert TR.findall('I18n.tr("Erase “%1”?", name) + I18n.tr("Done")') == ["Erase “%1”?", "Done"]


if __name__ == "__main__":
    demo()
    main(sys.argv[1:])
