// Run: node tests/logic.test.js   (loads the QML JS library by stripping its pragma)
const fs = require("fs")
const path = require("path")
const assert = require("assert")
const src = fs.readFileSync(path.join(__dirname, "../config/includes.chroot/usr/share/apex/shell/logic.js"), "utf8")
const L = new Function(src.replace(/^\.pragma library.*$/m, "") + "; return { score, calc, grid, magnify, inSchedule, appOrder }")()

// calc
assert.strictEqual(L.calc("2+2"), 4)
assert.strictEqual(L.calc("2 + 3 * 4"), 14)
assert.strictEqual(L.calc("(2+3)*4"), 20)
assert.strictEqual(L.calc("2^10"), 1024)
assert.strictEqual(L.calc("2^3^2"), 512)
assert.strictEqual(L.calc("-3 + 5"), 2)
assert.strictEqual(L.calc("10 / 4"), 2.5)
assert.strictEqual(L.calc("0.1 + 0.2"), 0.3)
assert.strictEqual(L.calc("10 % 3"), 1)
assert.strictEqual(L.calc("(5)"), 5)
assert.strictEqual(L.calc("1/0"), null)
assert.strictEqual(L.calc("42"), null)        // a bare number isn't a calculation
assert.strictEqual(L.calc("firefox"), null)
assert.strictEqual(L.calc("2+"), null)
assert.strictEqual(L.calc("(2+3"), null)
assert.strictEqual(L.calc("alert(1)"), null)

// score: exact > prefix > word prefix > substring > subsequence > none
const s = q => t => L.score(q, t)
assert.ok(s("fire")("Firefox") > s("fire")("Campfire"))
assert.ok(s("files")("Files") > s("files")("Files and Folders"))
assert.ok(s("edit")("Text Editor") > s("edit")("Credits"))
assert.ok(s("tx")("Text Editor") > 0)
assert.strictEqual(s("zzz")("Firefox"), 0)
assert.strictEqual(L.score("", "Firefox"), 0)

// grid: every window fits inside the area, keeps aspect ratio, no overlap
for (const n of [1, 2, 3, 5, 8, 13]) {
    const sizes = Array.from({ length: n }, (_, i) => [800 + i * 37, 600 + i * 11])
    const g = L.grid(sizes, 1600, 900, 20)
    assert.strictEqual(g.length, n)
    g.forEach((r, i) => {
        assert.ok(r.x >= 0 && r.y >= 0 && r.x + r.w <= 1600 + 1e-6 && r.y + r.h <= 900 + 1e-6, `fits ${n}/${i}`)
        assert.ok(Math.abs(r.w / r.h - sizes[i][0] / sizes[i][1]) < 1e-6, "aspect")
        g.forEach((o, j) => {
            if (j <= i) return
            const overlap = r.x < o.x + o.w && o.x < r.x + r.w && r.y < o.y + o.h && o.y < r.y + r.h
            assert.ok(!overlap, `overlap ${n}: ${i},${j}`)
        })
    })
}
assert.deepStrictEqual(L.grid([], 100, 100, 10), [])
assert.ok(L.grid([[200, 100]], 1600, 900, 20)[0].w === 200, "small windows are not upscaled")

// magnify: biggest under the pointer, falls off, base when outside
assert.strictEqual(L.magnify(0, 50, 4, -1, 0.6), 50)
assert.ok(L.magnify(2, 50, 4, 2 * 54 + 25, 0.6) === 80)
assert.ok(L.magnify(3, 50, 4, 2 * 54 + 25, 0.6) < 80)
assert.strictEqual(L.magnify(9, 50, 4, 25, 0.6), 50)

// inSchedule: plain ranges, ranges past midnight, bad input
assert.ok(L.inSchedule(9 * 60, "08:00", "17:00"))
assert.ok(!L.inSchedule(17 * 60, "08:00", "17:00"), "end is exclusive")
assert.ok(L.inSchedule(23 * 60, "22:00", "07:00") && L.inSchedule(3 * 60, "22:00", "07:00"))
assert.ok(!L.inSchedule(12 * 60, "22:00", "07:00"))
assert.ok(!L.inSchedule(600, "10:00", "10:00") && !L.inSchedule(600, "", "07:00") && !L.inSchedule(600, "ten", "11:00"))

// appOrder: most recent first, one entry per app, never-focused windows last
assert.deepStrictEqual(L.appOrder([{ cls: "a", addr: "1" }, { cls: "b", addr: "2" }, { cls: "a", addr: "3" }, { cls: "c", addr: "4" }], ["3", "2"]), ["a", "b", "c"])
assert.deepStrictEqual(L.appOrder([{ cls: "", addr: "1" }], []), [])

console.log("logic.js: all checks passed")
