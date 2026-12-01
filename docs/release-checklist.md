# Release checklist

Before pushing a `vX.Y` tag. The VM smoke test in CI only proves the ISO boots to a picture; this list is
what it can't see. Tick each one on a real computer (note which), and on a VM where a real one isn't handy.

## Install

- [ ] Boot the ISO from USB with Secure Boot **on**; "Try Osprey" reaches the desktop.
- [ ] Erase-disk install, with encryption; the first start asks for the passphrase and reaches Setup Assistant.
- [ ] Install next to Windows (free space), with BitLocker on in Windows. Windows still boots, and still
      opens without asking for the recovery key.
- [ ] Setup Assistant: account, theme, tiling, optional apps install in the background.
- [ ] A language other than English in the installer: texts change at once and the installed system is in it.

## Every day

- [ ] Sleep and wake (lid and menu); Wi-Fi and sound come back (`osprey-hwtest` does this).
- [ ] External screen: plug in, arrange in Displays, unplug; windows come back to the laptop.
- [ ] Wi-Fi, Bluetooth headphones, a USB stick (mount, eject), printing a page.
- [ ] Firefox plays a video full screen, sound through the speakers and headphones.
- [ ] Brightness and volume keys, fingerprint unlock if the computer has a reader.
- [ ] Orca: turn it on in Accessibility; it reads the menu bar, Search and System Settings.

## Updates

- [ ] An installed older release takes the update to this one in Software Update, and restarts fine.
- [ ] `apt-get update` shows no signature warnings (once the apt key is in, `tools/apt-key.sh`).
- [ ] Atomic edition: update, restart, roll back from Snapshots.

## Publish

- [ ] `VERSION` bumped, README's download link points at the release.
- [ ] Release notes: what's new, known problems, SHA256SUMS.
