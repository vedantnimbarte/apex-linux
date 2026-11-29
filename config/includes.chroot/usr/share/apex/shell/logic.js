.pragma library
// Pure helpers for the shell (no QML types), tested by tests/logic.test.js.

// Launcher relevance of `text` for lowercase query `q`; 0 means no match.
function score(q, text) {
    if (!q || !text) return 0
    const t = text.toLowerCase()
    if (t === q) return 1000
    if (t.startsWith(q)) return 800 - t.length
    if (t.split(/[\s\-_.]+/).some(w => w.startsWith(q))) return 600 - t.length
    const k = t.indexOf(q)
    if (k >= 0) return 400 - k
    let j = 0
    for (const c of t) {
        if (c === q[j]) j++
        if (j === q.length) return 200 - t.length
    }
    return 0
}

// Calculator for Spotlight: + - * / % ^ and parentheses. Returns a number, or null if `s` isn't math.
function calc(s) {
    s = s.trim()
    if (!/^[\d\s.+\-*/%^()]+$/.test(s) || !/\d/.test(s) || !/\d\s*[+\-*/%^]|\)/.test(s)) return null
    return evaluate(s, false)
}

// The Calculator app's maths (and calc's): + - × ÷ % ^ !, parentheses, sin cos tan asin acos atan (in degrees
// when `deg`), ln log sqrt √ abs, pi π e. "2(3)" and "2π" multiply. Returns a number, or null when `s` isn't
// a complete expression or the result isn't finite.
function evaluate(s, deg) {
    s = String(s).replace(/×/g, "*").replace(/÷/g, "/").replace(/−/g, "-").replace(/π/g, "pi").replace(/√/g, "sqrt").trim()
    if (!s) return null
    const toRad = x => deg ? x * Math.PI / 180 : x
    const fromRad = x => deg ? x * 180 / Math.PI : x
    const fns = {
        sin: x => Math.sin(toRad(x)), cos: x => Math.cos(toRad(x)), tan: x => Math.tan(toRad(x)),
        asin: x => fromRad(Math.asin(x)), acos: x => fromRad(Math.acos(x)), atan: x => fromRad(Math.atan(x)),
        ln: Math.log, log: Math.log10, sqrt: Math.sqrt, abs: Math.abs,
    }
    const consts = { pi: Math.PI, e: Math.E }
    let i = 0
    const skip = () => { while (s[i] === " ") i++ }
    function fact(n) {
        if (n < 0 || n !== Math.floor(n) || n > 170) throw new Error("factorial")
        let r = 1
        for (let k = 2; k <= n; k++) r *= k
        return r
    }
    function atom() {
        skip()
        if (s[i] === "(") {
            i++
            const v = sum()
            skip()
            if (s[i++] !== ")") throw new Error("paren")
            return v
        }
        if (s[i] === "-") { i++; return -power() }
        if (s[i] === "+") { i++; return power() }
        const word = /^[a-z]+/.exec(s.slice(i))
        if (word) {
            i += word[0].length
            if (word[0] in fns) return fns[word[0]](power())
            if (word[0] in consts) return consts[word[0]]
            throw new Error("name")
        }
        const m = /^(\d+\.?\d*|\.\d+)/.exec(s.slice(i))
        if (!m) throw new Error("number")
        i += m[0].length
        return parseFloat(m[0])
    }
    function postfix() {
        let v = atom()
        for (;;) {
            skip()
            if (s[i] === "!") { i++; v = fact(v); continue }
            if (s[i] === "(" || /[a-z]/.test(s[i] ?? "")) { v *= atom(); continue }   // 2(3), 2pi
            return v
        }
    }
    function power() {
        const b = postfix()
        skip()
        if (s[i] === "^") { i++; return Math.pow(b, power()) }
        return b
    }
    function product() {
        let v = power()
        for (;;) {
            skip()
            const op = s[i]
            if (op !== "*" && op !== "/" && op !== "%") return v
            i++
            const r = power()
            v = op === "*" ? v * r : op === "/" ? v / r : v % r
        }
    }
    function sum() {
        let v = product()
        for (;;) {
            skip()
            const op = s[i]
            if (op !== "+" && op !== "-") return v
            i++
            const r = product()
            v = op === "+" ? v + r : v - r
        }
    }
    try {
        const v = sum()
        skip()
        if (i !== s.length || !isFinite(v)) return null
        return Math.round(v * 1e10) / 1e10
    } catch (e) {
        return null
    }
}

// Mission Control: lay out windows (sizes = [[w, h], ...]) in a W x H area.
// Returns [{x, y, w, h}] — a centred grid that keeps each window's aspect ratio.
function grid(sizes, W, H, gap) {
    const n = sizes.length
    if (!n) return []
    const cols = Math.max(1, Math.min(n, Math.ceil(Math.sqrt(n * W / H / 1.4))))
    const rows = Math.ceil(n / cols)
    const cw = (W - gap * (cols + 1)) / cols
    const ch = (H - gap * (rows + 1)) / rows
    return sizes.map((sz, idx) => {
        const r = Math.floor(idx / cols)
        const c = idx % cols
        const inRow = r === rows - 1 ? n - cols * (rows - 1) : cols
        const k = Math.min(cw / Math.max(sz[0], 1), ch / Math.max(sz[1], 1), 1)
        const w = sz[0] * k
        const h = sz[1] * k
        const x0 = (W - (inRow * cw + (inRow - 1) * gap)) / 2
        return { x: x0 + c * (cw + gap) + (cw - w) / 2, y: gap + r * (ch + gap) + (ch - h) / 2, w: w, h: h }
    })
}

// Dock magnification: icon size for the icon at `index` when the pointer is at `mouseX`
// (in row coordinates of the un-magnified dock; pass -1 when the pointer is outside).
function magnify(index, base, spacing, mouseX, amount) {
    if (mouseX < 0) return base
    const center = index * (base + spacing) + base / 2
    const f = Math.max(0, 1 - Math.abs(mouseX - center) / (base * 2.5))
    return base * (1 + amount * f * f)
}

// Schedules (Night Shift, Focus): is `now` (minutes since midnight) between "HH:MM" `from` and `to`?
// Wraps past midnight (22:00–07:00). Equal times mean never.
function inSchedule(now, from, to) {
    const m = s => { const p = /^(\d{1,2}):(\d{2})$/.exec(String(s || "").trim()); return p ? (+p[1] % 24) * 60 + Math.min(59, +p[2]) : -1 }
    const a = m(from), b = m(to)
    if (a < 0 || b < 0 || a === b) return false
    return a < b ? now >= a && now < b : now >= a || now < b
}

// Cmd+Tab: apps (window classes) in most-recently-used order. windows: [{cls, addr}], mru: [addr, ...].
function appOrder(windows, mru) {
    const rank = a => { const i = mru.indexOf(a); return i < 0 ? 1e9 : i }
    const sorted = windows.slice().sort((x, y) => rank(x.addr) - rank(y.addr))
    const out = []
    for (const w of sorted) if (w.cls && !out.includes(w.cls)) out.push(w.cls)
    return out
}

// Emoji picker: Unicode's emoji-test.txt -> [{ e, n, g }] (glyph, name, group). Fully-qualified only,
// without skin-tone variants and components, so each emoji appears once.
function parseEmoji(text) {
    const out = []
    let g = ""
    for (const line of text.split("\n")) {
        if (line.startsWith("# group: ")) { g = line.slice(9).trim(); continue }
        const m = /;\s*fully-qualified\s*#\s*(\S+)\s+E\d+\.\d+\s+(.+)$/.exec(line)
        if (m && g !== "Component" && !m[2].includes("skin tone")) out.push({ e: m[1], n: m[2].trim(), g })
    }
    return out
}

// Emoji whose name matches `q` (lowercase), best first; no fuzzy matches ("cat" shouldn't find "ice skate").
function emojiFind(list, q) {
    if (!q) return list
    return list.map((x, i) => ({ x, i, s: score(q, x.n) }))
        .filter(y => y.s >= 400 - y.x.n.length)
        .sort((a, b) => b.s - a.s || a.i - b.i)
        .map(y => y.x)
}

// Calendar widget: day numbers for `month` (0-11) of `year` in rows of 7, starting on `firstDay`
// (0 = Sunday, 1 = Monday…); 0 marks the blanks before the 1st and after the last day.
function monthGrid(year, month, firstDay) {
    const lead = (new Date(year, month, 1).getDay() - firstDay + 7) % 7
    const days = new Date(year, month + 1, 0).getDate()
    const out = []
    for (let i = 0; i < lead; i++) out.push(0)
    for (let d = 1; d <= days; d++) out.push(d)
    while (out.length % 7) out.push(0)
    return out
}

// Desktops as the shell shows them: workspaces with a positive id, in order, numbered by position (1, 2, 3…)
// so a gap left by a removed desktop never shows. A desktop holding one full-screen window is that app's own
// desktop (as on a Mac): `cls` is its app id, for its name and icon; otherwise "".
//   workspaces: [{ id }]; windows: [{ ws, fullscreen, cls }] (fullscreen: Hyprland's 0..3; 2 and 3 are full screen)
function desktops(workspaces, windows) {
    return workspaces.filter(w => w.id > 0).sort((a, b) => a.id - b.id).map((w, i) => {
        const mine = windows.filter(t => t.ws === w.id)
        const own = mine.length === 1 && mine[0].fullscreen >= 2
        return { id: w.id, n: i + 1, cls: own ? mine[0].cls : "" }
    })
}
