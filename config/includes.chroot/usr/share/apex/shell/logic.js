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
    let i = 0
    const skip = () => { while (s[i] === " ") i++ }
    function atom() {
        skip()
        if (s[i] === "(") {
            i++
            const v = sum()
            skip()
            if (s[i++] !== ")") throw new Error("paren")
            return v
        }
        if (s[i] === "-") { i++; return -atom() }
        if (s[i] === "+") { i++; return atom() }
        const m = /^(\d+\.?\d*|\.\d+)/.exec(s.slice(i))
        if (!m) throw new Error("number")
        i += m[0].length
        return parseFloat(m[0])
    }
    function power() {
        const b = atom()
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
