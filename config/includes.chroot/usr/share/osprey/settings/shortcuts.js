.pragma library
// Keyboard shortcuts for Settings > Keyboard: the catalog (shortcuts.txt), the user's changes
// (settings.json "shortcuts": {id: {keys, off}}), conflicts, recording keys and keycap labels.
// Combos are Hyprland bind strings: "SUPER + SHIFT + Left". Tested by tests/logic.test.js.

// "id | keys | name | note" lines under "[Category]" headers; "#" lines are comments.
function parse(text) {
    const out = []
    let cat = ""
    for (const line of (text || "").split("\n")) {
        const sec = /^\s*\[(.+)\]\s*$/.exec(line)
        if (sec) { cat = sec[1]; continue }
        if (/^\s*#/.test(line) || !line.includes("|")) continue
        const [id, keys, name, note] = line.split("|").map(s => s.trim())
        out.push({ cat, id, keys, name: name || id, note: note || "" })
    }
    return out
}

const ORDER = { SUPER: 1, CTRL: 2, ALT: 3, SHIFT: 4 }
function parts(combo) {
    const mods = []
    let key = ""
    for (let p of combo.split("+")) {
        p = p.trim()
        let u = p.toUpperCase()
        if (u === "CONTROL") u = "CTRL"
        if (ORDER[u]) { if (!mods.includes(u)) mods.push(u) } else if (p) key = p
    }
    mods.sort((a, b) => ORDER[a] - ORDER[b])
    return { mods, key }
}
// Same rule as norm() in osprey.lua.
function norm(combo) {
    const p = parts(combo)
    return p.mods.concat([p.key.toLowerCase()]).join(" + ")
}
function make(mods, key) { return parts(mods.concat([key]).join(" + ")).mods.concat([key]).join(" + ") }

function split(keys) { return (keys || "").split(",").map(s => s.trim()).filter(s => s) }
function canon(keys) { return split(keys).map(norm).join(", ") }
function expand(combo) { return combo.includes("#") ? [1, 2, 3, 4, 5, 6, 7, 8, 9].map(i => combo.replace("#", i)) : [combo] }
function isMouse(e) { return split(e.keys).some(c => /mouse:/.test(c)) }

// The user's change to one shortcut ({keys?, off?}), or {}.
function mineOf(mine, id) { const o = mine && mine[id]; return o && typeof o === "object" ? o : {} }
function keysOf(e, mine) { const o = mineOf(mine, e.id); return typeof o.keys === "string" ? o.keys : e.keys }
function isOff(e, mine) { return mineOf(mine, e.id).off === true }
function changed(e, mine) { return canon(keysOf(e, mine)) !== canon(e.keys) }

// Another enabled shortcut that already uses (any expansion of) combo: {entry, combo} or null.
function conflict(list, mine, id, combo) {
    const want = new Set(expand(combo).map(norm))
    for (const e of list) {
        if (e.id === id || isOff(e, mine)) continue
        for (const c of split(keysOf(e, mine)))
            if (expand(c).some(x => want.has(norm(x)))) return { entry: e, combo: c }
    }
    return null
}

// New settings.json "shortcuts" value with id's keys set (or reset to the default, which is dropped).
function withKeys(list, mine, id, keys) {
    const out = Object.assign({}, mine || {})
    const e = list.find(x => x.id === id)
    const o = Object.assign({}, mineOf(mine, id))
    if (e && canon(keys) === canon(e.keys)) delete o.keys
    else o.keys = keys
    if (Object.keys(o).length) out[id] = o; else delete out[id]
    return out
}
function withOff(mine, id, off) {
    const out = Object.assign({}, mine || {})
    const o = Object.assign({}, mineOf(mine, id))
    if (off) o.off = true; else delete o.off
    if (Object.keys(o).length) out[id] = o; else delete out[id]
    return out
}
function withReset(mine, id) { const out = Object.assign({}, mine || {}); delete out[id]; return out }

// ----------------------------------------------------------------- recording (Qt key events)
const QT_SHIFT = 0x02000000, QT_CTRL = 0x04000000, QT_ALT = 0x08000000, QT_META = 0x10000000
const QT_KEYS = {
    0x01000000: "Escape", 0x01000001: "Tab", 0x01000002: "Tab", 0x01000003: "BackSpace", 0x01000004: "Return",
    0x01000005: "Return", 0x01000006: "Insert", 0x01000007: "Delete", 0x01000008: "Pause", 0x01000009: "Print",
    0x01000010: "Home", 0x01000011: "End", 0x01000012: "Left", 0x01000013: "Up", 0x01000014: "Right",
    0x01000015: "Down", 0x01000016: "Prior", 0x01000017: "Next", 0x20: "Space",
    0x01000070: "XF86AudioLowerVolume", 0x01000071: "XF86AudioMute", 0x01000072: "XF86AudioRaiseVolume",
    0x01000080: "XF86AudioPlay", 0x01000081: "XF86AudioStop", 0x01000082: "XF86AudioPrev", 0x01000083: "XF86AudioNext",
    0x01000085: "XF86AudioPause", 0x01000086: "XF86AudioPlay", 0x010000b2: "XF86MonBrightnessUp",
    0x010000b3: "XF86MonBrightnessDown", 0x01000113: "XF86AudioMicMute",
}
// Symbols to xkb names; shifted symbols to the key they're on (US layout).
// ponytail: US positions only for shifted symbols; on other layouts Hyprland-grabbed combos still come back
// exact (via osprey.lua). Letters of other scripts (Cyrillic, Greek…) aren't recordable; their keysyms aren't
// their code points. Use the keycode (code:N) if that's needed.
const SYMBOLS = {
    "`": "grave", "-": "minus", "=": "equal", "[": "bracketleft", "]": "bracketright", "\\": "backslash",
    ";": "semicolon", "'": "apostrophe", ",": "comma", ".": "period", "/": "slash",
    "~": "grave", "_": "minus", "+": "equal", "{": "bracketleft", "}": "bracketright", "|": "backslash",
    ":": "semicolon", "\"": "apostrophe", "<": "comma", ">": "period", "?": "slash",
    "!": "1", "@": "2", "#": "3", "$": "4", "%": "5", "^": "6", "&": "7", "*": "8", "(": "9", ")": "0",
}
// Latin-1 keys (ö, ß, é, ñ, å, ç, §, °…: German, French, Spanish, Nordic, Italian, Portuguese layouts): their xkb
// keysym is their code point, and these are the names, from 0xA1. Qt reports a letter as its capital, so
// capitals are recorded by their small letter, which is what the key types.
const LATIN1 = ("exclamdown cent sterling currency yen brokenbar section diaeresis copyright ordfeminine guillemotleft "
    + "notsign hyphen registered macron degree plusminus twosuperior threesuperior acute mu paragraph periodcentered "
    + "cedilla onesuperior masculine guillemotright onequarter onehalf threequarters questiondown Agrave Aacute "
    + "Acircumflex Atilde Adiaeresis Aring AE Ccedilla Egrave Eacute Ecircumflex Ediaeresis Igrave Iacute Icircumflex "
    + "Idiaeresis ETH Ntilde Ograve Oacute Ocircumflex Otilde Odiaeresis multiply Oslash Ugrave Uacute Ucircumflex "
    + "Udiaeresis Yacute THORN ssharp agrave aacute acircumflex atilde adiaeresis aring ae ccedilla egrave eacute "
    + "ecircumflex ediaeresis igrave iacute icircumflex idiaeresis eth ntilde ograve oacute ocircumflex otilde "
    + "odiaeresis division oslash ugrave uacute ucircumflex udiaeresis yacute thorn ydiaeresis").split(" ")
function latin1Name(code) {
    if (code >= 0xc0 && code <= 0xde && code !== 0xd7) code += 0x20       // capital -> its small letter
    return code >= 0xa1 && code <= 0xff ? LATIN1[code - 0xa1] : ""
}
// Qt key event -> combo, or "" for a modifier on its own (or a key with no name).
function fromQt(key, modifiers) {
    let name = QT_KEYS[key] || ""
    if (!name && key >= 0x01000030 && key <= 0x01000047) name = "F" + (key - 0x01000030 + 1)
    else if (!name && ((key >= 0x41 && key <= 0x5a) || (key >= 0x30 && key <= 0x39))) name = String.fromCharCode(key)
    else if (!name && key > 0x20 && key < 0x7f) name = SYMBOLS[String.fromCharCode(key)] || ""
    else if (!name) name = latin1Name(key)
    if (!name) return ""
    const mods = []
    if (modifiers & QT_META) mods.push("SUPER")
    if (modifiers & QT_CTRL) mods.push("CTRL")
    if (modifiers & QT_ALT) mods.push("ALT")
    if (modifiers & QT_SHIFT) mods.push("SHIFT")
    return make(mods, name)
}
// Modifiers held right now, for the live "⌃⌘…" hint while recording.
function heldCaps(modifiers) {
    let s = ""
    if (modifiers & QT_CTRL) s += "⌃"
    if (modifiers & QT_ALT) s += "⌥"
    if (modifiers & QT_SHIFT) s += "⇧"
    if (modifiers & QT_META) s += "⌘"
    return s
}

// ----------------------------------------------------------------- keycaps
const MOD_CAPS = { CTRL: "⌃", ALT: "⌥", SHIFT: "⇧", SUPER: "⌘" }
const MAC_ORDER = ["CTRL", "ALT", "SHIFT", "SUPER"]
const KEY_CAPS = {
    left: "←", right: "→", up: "↑", down: "↓", return: "↩", backspace: "⌫", delete: "⌦", escape: "esc",
    tab: "⇥", space: "Space", grave: "`", minus: "-", equal: "=", bracketleft: "[", bracketright: "]",
    backslash: "\\", semicolon: ";", apostrophe: "'", comma: ",", period: ".", slash: "/", prior: "Page Up",
    next: "Page Down", "#": "1…9", "mouse:272": "Drag", "mouse:273": "Right-drag",
    xf86audioraisevolume: "Volume Up", xf86audiolowervolume: "Volume Down", xf86audiomute: "Mute",
    xf86audiomicmute: "Mic Mute", xf86monbrightnessup: "Brightness Up", xf86monbrightnessdown: "Brightness Down",
    xf86audioplay: "Play", xf86audiopause: "Pause", xf86audionext: "Next Track", xf86audioprev: "Previous Track",
    xf86audiostop: "Stop", xf86launcha: "Overview key", xf86launchb: "Apps key",
}
// A letter as a capital, unless that isn't one letter ("ß" would become "SS").
function upper1(c) { const u = c.toUpperCase(); return u.length === 1 ? u : c }
// One combo -> keycap labels in Mac order: "SUPER + SHIFT + 3" -> ["⇧", "⌘", "3"].
function caps(combo) {
    const p = parts(combo)
    const k = p.key.toLowerCase()
    const latin = LATIN1.indexOf(p.key)
    const label = KEY_CAPS[k] || (k.startsWith("xf86") ? p.key.slice(4).replace(/([a-z])([A-Z])/g, "$1 $2")
                                  : latin >= 0 ? upper1(String.fromCharCode(0xa1 + latin))
                                  : p.key.length === 1 ? p.key.toUpperCase() : p.key)
    return MAC_ORDER.filter(m => p.mods.includes(m)).map(m => MOD_CAPS[m]).concat(label ? [label] : [])
}
// Text to search shortcuts by: "⇧⌘3 shift cmd 3".
function searchText(e, mine) {
    return split(keysOf(e, mine)).map(c => caps(c).join("") + " " + c.replace(/SUPER/g, "cmd").replace(/\s*\+\s*/g, " ")).join(" ").toLowerCase()
}
