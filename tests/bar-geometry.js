// Run from any directory with Node.js. The application itself does not use Node.
const assert = require("node:assert/strict")
const fs = require("node:fs")
const path = require("node:path")

// Exercise the actual JavaScript in the renderer so the test cannot drift to a copy.
const source = fs.readFileSync(path.join(__dirname, "../qml/components/NotchBar.qml"), "utf8")
const buildPath = Function("return " + source.slice(source.indexOf("function buildPath"), source.indexOf("onPaint:")))()
const paint = Function("getContext", "width", "height", "pathPoints", "thickness",
    "percentage", "fade", "filled", "empty", "capped", "limit", "inverted", "cutout", "curved",
    source.slice(source.indexOf("var points = pathPoints"), source.lastIndexOf("    }")))

// Record each color's path length before the interior fill closes the polygon.
function recorder(lengths, canFill) {
    let x, y, distance
    return {
        save() {}, restore() {}, translate() {}, scale() {}, clearRect() {}, closePath() {},
        beginPath() { distance = 0 },
        moveTo(a, b) { x = a; y = b },
        lineTo(a, b) {
            assert(Number.isFinite(a) && Number.isFinite(b))
            distance += Math.hypot(a - x, b - y)
            x = a
            y = b
        },
        stroke() { lengths[this.strokeStyle] = distance },
        fill() { assert(canFill, "A flat edge or camera gap must stay unfilled") }
    }
}

// Exercise the JP26 curve, its gap mode, the bottom edge and a side edge.
const edges = [[1032, 414, true], [1032, 414, false], [1032, 0, false], [2272, 0, false]]
const trims = [[7, 2], [0, 0], [20, 20], [0, 20], [20, 0], [24, 2], [60, 0], [60, 20]]
let checks = 0
for (const [width, gap, curved] of edges) {
    const cutout = {x: 310, y: 0, width: gap, height: 66}
    for (const thickness of [1, 7, 20]) {
        for (const [side, bottom] of trims) {
            for (const offset of [0, 10, 20]) {
                const points = buildPath(width, thickness, cutout, curved, side, bottom, offset)
                const total = points[points.length - 1].distance
                if (curved) {
                    // With 24 samples per turn, points 25 and 50 end the first two turns.
                    assert(Math.abs(points[25].x - (276.5 + side)) < 1e-6)
                    assert(Math.abs(points[50].y + offset - (67 - bottom + thickness / 2)) < 1e-6)
                } else {
                    assert.equal(total, width - gap)
                }
                for (const cap of [80, 85, 90, 95, 100]) {
                    for (let level = 0; level <= 100; level++) {
                        const actual = [0, 0, 0]
                        const ctx = recorder(actual, curved)
                        // Numeric brush IDs stand in for the three configured colors.
                        paint(() => ctx, width, 88, points, thickness, level, false,
                            0, 1, 2, cap, !gap, cutout, curved)
                        const expected = [level, Math.max(0, cap - level), 100 - Math.max(cap, level)]
                        expected.forEach((percent, i) => {
                            assert(Math.abs(actual[i] - total * percent / 100) < 0.001,
                                JSON.stringify({width, gap, curved, thickness, side, bottom, offset, cap, level, i}))
                        })
                        checks++
                    }
                }
            }
        }
    }
}
console.log(checks + " battery bar geometry checks passed")
