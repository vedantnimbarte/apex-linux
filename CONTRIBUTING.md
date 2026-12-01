# Contributing to Osprey

Thanks for helping. Osprey is GPL-3.0-or-later ([LICENSE](LICENSE)); by sending a change you agree it's
released under that license.

## Reporting a problem

- **Something broken:** Help menu › Report a Problem (or `osprey-report`) writes a system report and opens a new
  issue to attach it to. Say what you did, what you expected, and what happened.
- **How Osprey runs on your computer:** run `osprey-hwtest`, then open a
  [hardware report](../../issues/new?template=hardware.yml). Every report fills in the
  [hardware list](docs/hardware.md), the list people check before they install.

## Changing Osprey

1. Read the [Layout](README.md#layout) section: almost everything is a file in `config/includes.chroot`.
2. Try it in a VM: `sudo ./build.sh --dev ~/.ssh/id.pub`, then `.\test-vm.ps1` (Windows) or any QEMU.
   For shell and app changes you can skip the ISO: copy the QML file into `/usr/share/osprey/…` on a running
   Osprey system; Quickshell reloads the shell when its files change (reopen an app to see its change).
3. Run the tests: `node tests/logic.test.js`, `lua5.4 tests/desktops.test.lua` and
   `for t in tests/test_*.py; do python3 "$t"; done`. Changing texts? `python3 tools/i18n.py template`.
4. Open a pull request against `main`. Every change merged there reaches installed systems through Software
   Update, so keep it working on an existing install, not only on a fresh one.

Style: small changes, plain names, and comments that say why. Text people read is short and concrete and
goes through `I18n.tr("…")`.

## Translating

Copy `config/includes.chroot/usr/share/osprey/i18n/template.json` to `LANG.json` (`de`, `pt_BR`…), fill in
the values, and check it with `python3 tools/i18n.py check LANG`. Spanish, Portuguese, German, French and
Hindi were translated by machine and need a native speaker's read; corrections are very welcome.

## Releases

`VERSION` holds the version. Pushing a tag `vX.Y` builds the ISOs, boots one in QEMU and publishes a release
(`.github/workflows/iso.yml`). Before tagging: install the ISO on at least one real computer and go through
[docs/release-checklist.md](docs/release-checklist.md).
