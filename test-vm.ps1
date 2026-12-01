# Boot the Osprey ISO in QEMU (Windows host, WHPX acceleration, UEFI).
#   .\test-vm.ps1                       # live ISO from the WSL build dir
#   .\test-vm.ps1 -Disk osprey.qcow2      # also attach a disk (created if missing) to test installing
#   .\test-vm.ps1 -Boot -Disk osprey.qcow2  # boot the installed disk (no ISO)
# SSH into a --dev build: ssh -p 2222 osprey@localhost
# The VM uses a relative mouse: click into the window to capture it, Ctrl+Alt+G releases it.
param(
    [string]$Iso = "\\wsl.localhost\Debian\var\tmp\osprey-build\live-image-amd64.hybrid.iso",
    [string]$Disk = "",
    [int]$MemoryMB = 4096,
    [switch]$Headless,
    [switch]$Boot,
    # Absolute tablet pointer (no capture needed). Hyprland 0.55 sends no wl_pointer.frame after
    # absolute motion, so Qt (the Osprey shell) then misses hover: dock magnification, menu switching.
    [switch]$Tablet,
    # A second disk on USB (created if missing), e.g. to try Time Machine backups: -Usb usb.qcow2
    [string]$Usb = "",
    # Fixed screen size, e.g. -Size 1920x1080 -Headless for README screenshots (a window would resize it).
    [string]$Size = ""
)
$qemu = "C:\Program Files\qemu"
# UEFI boot entries live next to each disk image (like separate machines), so an old install's
# "Osprey" entry never hijacks booting the ISO with a different disk.
$vars = if ($Disk) { "$Disk.vars.fd" } else { Join-Path $env:TEMP "osprey-ovmf-vars.fd" }
if (-not $Disk) { Remove-Item $vars -ErrorAction SilentlyContinue }   # no disk: always a fresh machine
if (-not (Test-Path $vars)) { Copy-Item "$qemu\share\edk2-i386-vars.fd" $vars -ErrorAction SilentlyContinue; if (-not (Test-Path $vars)) { fsutil file createnew $vars 3653632 | Out-Null } }

$qargs = @(
    "-accel", "whpx,kernel-irqchip=off", "-accel", "tcg",
    "-machine", "q35", "-cpu", "max", "-smp", "4", "-m", "$MemoryMB",
    "-drive", "if=pflash,format=raw,readonly=on,file=$qemu\share\edk2-x86_64-code.fd",
    "-drive", "if=pflash,format=raw,file=$vars",
    "-device", $(if ($Size) { $w, $h = $Size -split "x"; "virtio-vga,xres=$w,yres=$h,edid=on" } else { "virtio-vga" }), "-device", $(if ($Tablet) { "virtio-tablet-pci" } else { "virtio-mouse-pci" }), "-device", "virtio-keyboard-pci",
    "-netdev", "user,id=n0,hostfwd=tcp::2222-:22", "-device", "virtio-net-pci,netdev=n0",
    "-audiodev", "dsound,id=a0", "-device", "intel-hda", "-device", "hda-duplex,audiodev=a0",
    "-qmp", "tcp:127.0.0.1:4444,server,nowait"
)
if (-not $Boot) { $qargs += @("-cdrom", $Iso) }
if ($Disk) {
    if (-not (Test-Path $Disk)) { & "$qemu\qemu-img.exe" create -f qcow2 $Disk 40G | Out-Null }
    $fmt = if ($Disk -like "*.img") { "raw" } else { "qcow2" }
    $qargs += @("-drive", "file=$Disk,if=virtio,format=$fmt")
}
if ($Usb) {
    if (-not (Test-Path $Usb)) { & "$qemu\qemu-img.exe" create -f qcow2 $Usb 32G | Out-Null }
    $qargs += @("-device", "qemu-xhci", "-drive", "if=none,id=usb1,format=qcow2,file=$Usb", "-device", "usb-storage,drive=usb1")
}
if ($Headless) { $qargs += @("-display", "none") } else { $qargs += @("-display", "sdl") }
& "$qemu\qemu-system-x86_64.exe" @qargs
