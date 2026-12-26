.pragma library

// Nival's den, 208 by 124 pixels, as lists of { x, y, w, h, c }.
const width = 208;
const height = 124;
// What a finished focus round brings, and where it stands: x is its middle, y
// its feet. "back" is behind Nival. The lantern hangs, so it stays put.
const things = [
    { id: "lantern", n: 1, name: "Lantern", x: 52, y: 14, fixed: true, z: 1, box: [-5, 0, 11, 13] },
    { id: "rug", n: 2, name: "Rug", x: 104, y: 104, z: 2, box: [-34, 2, 68, 14] },
    { id: "cushion", n: 4, name: "Cushion", x: 50, y: 112, z: 5, box: [-15, -8, 30, 13] },
    { id: "desk", n: 7, name: "Tiny desk", x: 160, y: 102, z: 8, box: [-20, -32, 40, 34] },
    { id: "fir", n: 10, name: "Little fir", x: 22, y: 100, z: 4, box: [-14, -41, 28, 45] },
    { id: "shelf", n: 14, name: "Bookshelf", x: 62, y: 93, z: 1, box: [-16, -44, 32, 44] },
    { id: "music", n: 18, name: "Record player", x: 134, y: 94, z: 3, box: [-11, -26, 22, 26] },
    { id: "telescope", n: 25, name: "Telescope", x: 190, y: 104, z: 4, box: [-12, -32, 24, 36] }
];
function has(rounds) { return things.filter(t => rounds >= t.n); }
function next(rounds) { return things.find(t => t.n > rounds) || null; }

function list() {
    const out = [];
    const put = (x, y, w, h, c) => out.push({ x: Math.round(x), y: Math.round(y), w: w, h: h, c: c });
    return { out: out, put: put };
}
function disc(put, cx, cy, r, c, grow) {
    for (let y = -r; y <= r; y++) {
        const w = Math.floor(Math.sqrt(r * r - y * y)) + (grow || 0);
        if (w > 0)
            put(cx - w, cy + y, w * 2, 1, c);
    }
}
// Walls of ice, a round window, snow on the floor.
const room = (() => {
    const { out, put } = list();
    for (let r = 0; r < 11; r++)
        for (let c = -1; c < 10; c++) {
            const x = Math.max(0, c * 22 + r % 2 * 11);
            const w = Math.min(width, c * 22 + r % 2 * 11 + 21) - x;
            if (w <= 0)
                continue;
            put(x, r * 8, w, 7, ["#2b7486", "#2f7c8e", "#286c7d"][(r * 3 + c * 5 + 30) % 3]);
            put(x, r * 8, w, 1, "#3f8fa1");
        }
    for (let y = 0; y < 26; y++) {
        const w = Math.round(26 - Math.sqrt(26 * 26 - (26 - y) * (26 - y)));
        if (w > 0) {
            put(0, y, w, 1, "#082630");
            put(width - w, y, w, 1, "#082630");
        }
    }
    disc(put, 104, 36, 19, "#bfe3ec", 3);
    disc(put, 104, 36, 18, "#0a2a38");
    for (let y = -8; y <= 8; y++) {
        const w = Math.floor(Math.sqrt(64 - y * y));
        if (w > 0)
            put(108 - w, 33 + y, w, 1, "#f4fbfc");
    }
    put(82, 55, 44, 3, "#e4f2f9");
    put(0, 88, width, 36, "#d5ebf1");
    put(0, 88, width, 2, "#f4fbfc");
    for (let i = 0; i < 9; i++)
        put(i * 53 % 199, 95 + i * 11 % 27, 9, 1, "#b9dae4");
    return out;
})();
function stars(beat) {
    const { out, put } = list();
    for (let i = 0; i < 14; i++) {
        const x = i * 37 % 46 - 23;
        const y = i * 23 % 34 - 17;
        if (x * x + y * y < 250 && !(x < 5 && x > -5 && y > -12 && y < 6) && (i + beat) % 7)
            put(104 + x, 36 + y, 1, 1, "#f4fbfc");
    }
    return out;
}

const drawn = {
    lantern: (put, t) => {
        put(0, -14, 1, 14, "#0a2a34");
        put(-4, 0, 9, 2, "#e0955a");
        put(-3, 2, 7, 9, t % 3 ? "#ffe3a1" : "#ffd57d");
        put(-1, 4, 3, 5, "#fff6dc");
        put(-4, 11, 9, 2, "#e0955a");
    },
    rug: put => {
        put(-34, 2, 68, 12, "#b66e62");
        put(-32, 4, 64, 8, "#d98f82");
        for (let i = -28; i < 28; i += 8)
            put(i, 7, 4, 2, "#f4fbfc");
        for (let i = -34; i < 34; i += 3) {
            put(i, 1, 1, 2, "#f0cf7e");
            put(i, 14, 1, 2, "#f0cf7e");
        }
    },
    cushion: put => {
        put(-15, -5, 30, 9, "#8fb58a");
        put(-13, -8, 26, 4, "#a9cba4");
        put(-13, 3, 26, 2, "#6f956b");
        put(-1, -5, 2, 2, "#6f956b");
    },
    desk: (put, t, busy) => {
        put(-20, -20, 40, 4, "#c98d5c");
        put(-20, -16, 40, 1, "#9a6540");
        put(-18, -15, 3, 17, "#9a6540");
        put(15, -15, 3, 17, "#9a6540");
        put(-9, -32, 18, 11, "#24434f");
        put(-8, -31, 16, 9, "#7cc3d0");
        put(-6, -29, busy ? 4 + t % 8 : 7, 1, "#f4fbfc");
        put(-6, -27, 5, 1, "#f4fbfc");
        put(-11, -21, 22, 1, "#24434f");
        put(13, -24, 4, 4, "#ff8465");
        put(14, -27 - t % 2, 1, 2, "#f4fbfc");
    },
    fir: (put, t) => {
        for (const a of [[3, 38], [5, 34], [7, 30], [5, 28], [8, 24], [11, 20], [8, 18], [11, 14], [14, 10]])
            put(-a[0], -a[1], a[0] * 2, 4, a[1] % 4 ? "#4d8068" : "#5f9a7d");
        put(-2, -7, 4, 4, "#9a6540");
        put(-7, -4, 14, 8, "#b66e62");
        put(-8, -5, 16, 2, "#d98f82");
        [[-4, -28], [5, -22], [-8, -15], [2, -13], [9, -10]].forEach((a, i) => put(a[0], a[1], 2, 2, (t + i) % 3 ? "#f0cf7e" : "#ffffff"));
        put(-1, -41, 2, 3, "#f0cf7e");
    },
    shelf: put => {
        put(-16, -44, 32, 44, "#9a6540");
        for (let r = 0; r < 3; r++) {
            put(-14, -42 + r * 14, 28, 11, "#5f3c28");
            for (let i = 0, x = -14; x < (r === 1 ? 6 : 12); i++) {
                const w = Math.min(14 - x, 2 + (i * 7 + r) % 3);
                put(x, -40 + r * 14 + i % 3, w, 9 - i % 3, ["#d98f82", "#7cc3d0", "#f0cf7e", "#8fb58a", "#f4fbfc"][(i + r * 2) % 5]);
                x += w;
            }
        }
        put(9, -22, 4, 5, "#bfe3ec");
    },
    music: (put, t) => {
        put(-11, -10, 22, 10, "#9a6540");
        put(-11, -12, 22, 2, "#c98d5c");
        put(-7, -14, 14, 2, "#1c3341");
        put(-1 + t % 2, -15, 2, 1, "#ff8465");
        put(6, -21, 1, 7, "#f0cf7e");
        put(2, -26, 9, 2, "#f0cf7e");
        put(3, -24, 7, 2, "#e0955a");
        put(5, -22, 3, 2, "#e0955a");
    },
    telescope: put => {
        put(-1, -20, 2, 8, "#24434f");
        for (let i = 0; i < 10; i++) {
            put(-2 - i * 0.6, -13 + i * 1.6, 1, 2, "#24434f");
            put(1 + i * 0.6, -13 + i * 1.6, 1, 2, "#24434f");
        }
        for (let i = 0; i < 9; i++)
            put(8 - i * 2.4, -20 - i * 1.3, 4, 5, i > 6 ? "#f0cf7e" : "#6e9db6");
    }
};
const still = {};
function draw(id, beat, busy) {
    const live = drawn[id].length > 1;
    if (!live && still[id])
        return still[id];
    const { out, put } = list();
    drawn[id](put, beat, busy);
    if (!live)
        still[id] = out;
    return out;
}
