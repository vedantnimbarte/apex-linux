# Osprey: tools installed per user (osprey-get, mise, uv, coding agents) live in ~/.local.
# Sourced by login shells and the graphical session, so Spotlight and the dock see them too.
case ":$PATH:" in
*":$HOME/.local/bin:"*) ;;
*) PATH="$HOME/.local/bin:$PATH" ;;
esac
case ":$PATH:" in
*":$HOME/.local/share/mise/shims:"*) ;;
*) PATH="$HOME/.local/share/mise/shims:$PATH" ;;
esac
export PATH
