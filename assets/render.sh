#!/bin/bash
# Render the SVG sources into the image's assets. Needs: librsvg2-bin python3-pil grub-common fonts-inter
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
out="$here/../config/includes.chroot"
share="$out/usr/share/osprey"
mkdir -p "$share/branding" "$share/wallpapers" "$out/etc/skel"

cp "$here/logo.svg" "$here/logo-symbolic.svg" "$share/branding/"
rsvg-convert -w 256 -h 256 "$here/logo.svg" -o "$share/branding/logo.png"
rsvg-convert -w 128 -h 128 "$here/logo-symbolic.svg" -o "$share/branding/plymouth-logo.png"
rsvg-convert -w 256 -h 256 "$here/avatar.svg" -o "$out/etc/skel/.face"

tmp=$(mktemp --suffix=.png)
rsvg-convert -w 3840 -h 2160 "$here/wallpaper.svg" -o "$tmp"
python3 -c 'import sys; from PIL import Image; Image.open(sys.argv[1]).convert("RGB").save(sys.argv[2], quality=90, optimize=True, progressive=True)' "$tmp" "$share/wallpapers/default.jpg"
for name in dawn graphite midnight daylight light; do
	rsvg-convert -w 3840 -h 2160 "$here/wallpaper-$name.svg" -o "$tmp"
	python3 -c 'import sys; from PIL import Image; Image.open(sys.argv[1]).convert("RGB").save(sys.argv[2], quality=90, optimize=True, progressive=True)' "$tmp" "$share/wallpapers/$name.jpg"
done

# Boot menu theme: one copy for the installed system, one for the live ISO.
grub="$(mktemp -d)"
rsvg-convert -w 1920 -h 1080 "$here/wallpaper.svg" -o "$tmp"
rsvg-convert -w 72 -h 72 "$here/logo.svg" -o "$grub/logo.png"
python3 - "$tmp" "$grub" <<'EOF'
import sys
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter
src, dst = sys.argv[1], sys.argv[2]
# Background: the wallpaper, blurred and dimmed like the login screen, so menu text reads well.
bg = Image.open(src).convert("RGB").filter(ImageFilter.GaussianBlur(36))
ImageEnhance.Brightness(bg).enhance(0.55).save(f"{dst}/background.png", optimize=True)
# Selection pill, 40 px high, drawn at 4x and split into GRUB's left/centre/right pieces.
s, h, r = 4, 40, 10
pill = Image.new("RGBA", ((2 * r + 1) * s, h * s), (0, 0, 0, 0))
ImageDraw.Draw(pill).rounded_rectangle((0, 0, pill.width - 1, pill.height - 1), radius=r * s, fill=(255, 255, 255, 40))
pill = pill.resize((2 * r + 1, h), Image.LANCZOS)
pill.crop((0, 0, r, h)).save(f"{dst}/select_w.png")
pill.crop((r, 0, r + 1, h)).save(f"{dst}/select_c.png")
pill.crop((r + 1, 0, 2 * r + 1, h)).save(f"{dst}/select_e.png")
Image.new("RGBA", (1, 1), (0, 0, 0, 0)).save(f"{dst}/term_c.png")  # transparent console box
EOF
fonts=/usr/share/fonts/opentype/inter
range=0x20-0x7E,0xA0-0x17F,0x2010-0x2027,0x2190-0x2193,0x21B5-0x21B5,0x2318-0x2318,0x2325-0x2325
# -n: Inter-Medium.otf reports style "Regular" too, so give it its own family ("InterMedium Regular 18").
for spec in Regular:14 Regular:16 Regular:18 Medium:18; do
	w=${spec%:*} size=${spec#*:}
	grub-mkfont -s "$size" -r "$range" -n "$([ "$w" = Medium ] && echo InterMedium || echo Inter)" \
		-o "$grub/inter-$w-$size.pf2" "$fonts/Inter-$w.otf" 2>/dev/null
done
cp "$here/grub/theme.txt" "$grub/"
for dest in "$out/boot/grub/themes/osprey" "$here/../config/bootloaders/grub-pc/live-theme"; do
	rm -rf "$dest"; mkdir -p "$dest"; cp "$grub"/* "$dest/"
done
rm -rf "$grub" "$tmp"
echo "assets rendered"
