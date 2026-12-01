# Hardware

Computers Osprey has been installed on, and how well each part works. Every row comes from someone running
`osprey-hwtest` on that computer and sending a [hardware report](../../../issues/new?template=hardware.yml).
Not listed doesn't mean it won't work: most PCs from the last ten years with Intel or AMD graphics do.

✅ works · ❌ doesn't · — not in that computer · ❔ not checked

No reports yet: yours can be the first.

| Computer | Osprey | Graphics | Wi-Fi | Bluetooth | Sound | Camera | Battery | Touchpad | Fingerprint | Sleep |
|---|---|---|---|---|---|---|---|---|---|---|

## What's known

- **NVIDIA**: the driver installs on the first start (`nvidia-detect` picks it), so the first boot after
  installing runs on Nouveau. For older cards `nvidia-detect` may name a legacy driver Debian no longer
  ships; those stay on Nouveau.
- **Snapdragon X laptops** (arm64) don't boot yet: they need device-tree entries.
- **Broadcom Wi-Fi** on some older MacBooks needs `broadcom-sta-dkms`, which isn't in the image.

Found something that belongs here? Open an issue, or a pull request editing this file.
