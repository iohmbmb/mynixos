.pragma library

// How Nival moves about a screen. No drawing here: Stroll.qml hands over what is
// on the screen and shows the outcome. x is the middle of its body, y its feet.
//
// The world: { w, h, cell, lands: [{ id, x, y, w, top, rest }], moon: { x, w, h }, open }
//   lands   edges it may stand on. "top" is the row under the bar, "rest" says
//           it may go there by itself.
//   open    no window is in the way, so it may use the bottom of the screen too
const PULL = 1900;
const MELT = 25;                       // a snowball nobody touches, in seconds

function between(a, b) { return a + Math.random() * (b - a); }
function clamp(low, v, high) { return Math.max(low, Math.min(high, v)); }

function create() {
    return {
        state: "gone",                 // gone walk stand sit sleep happy pet jump fall held
        x: 0, y: 0, vx: 0, vy: 0, dir: 0,
        on: "", goal: null, target: null, left: 0, until: 0, after: null,
        door: false,                   // partly behind the half moon
        plans: 0,                      // things to do before it goes home
        leaving: false, nap: false, called: false,
        ball: null, carry: false, bits: []
    };
}
function half(world) { return 14.5 * world.cell; }
function floor(world) { return { id: "floor", x: 0, y: world.h, w: world.w, top: false, rest: !!world.open }; }
function lands(world) { return world.lands.concat([floor(world)]); }
function land(world, id) { return lands(world).find(l => l.id === id) || null; }
// Where on it both feet have ground, and all of it is on the screen.
function inside(world, l, x) {
    const edge = Math.min(l.w / 2, l.top ? half(world) + 2 : 11 * world.cell);
    return clamp(half(world), clamp(l.x + edge, x, l.x + l.w - edge), world.w - half(world));
}
function somewhere(world, l) { return inside(world, l, between(l.x, l.x + l.w)); }
function pick(list) { return list[Math.floor(Math.random() * list.length)]; }

// The end of the top row that touches the half moon: it comes out from behind it.
function doorway(world, near) {
    const m = world.moon;
    const all = world.lands.filter(l => l.top && l.rest && (Math.abs(l.x - m.x - m.w) < 60 || Math.abs(l.x + l.w - m.x) < 60));
    if (all.length === 0)
        return null;
    const right = l => l.x >= m.x + m.w / 2;
    const l = near === undefined ? pick(all) : all.sort((a, b) => Math.abs(a.x + a.w / 2 - near) - Math.abs(b.x + b.w / 2 - near))[0];
    return { id: l.id, right: right(l), x: right(l) ? m.x + m.w - half(world) - 4 : m.x + half(world) + 4 };
}

function puff(s, x, y, n, up) {
    for (let i = 0; i < n; i++)
        s.bits.push({ x: x + between(-18, 18), y: y + between(-6, 4), vx: between(-50, 50), vy: -between(up / 2, up), t: between(0.5, 1.1), heart: false });
    s.bits = s.bits.slice(-16);
}
function gone(s) {
    Object.assign(s, { state: "gone", goal: null, after: null, door: false, leaving: false, nap: false, called: false, carry: false, ball: null, bits: [] });
}

// Out it comes. False when there is nowhere to go that is not in your way.
function start(s, world, how) {
    const good = world.lands.filter(l => l.rest).concat(world.open || how.called ? [floor(world)] : []);
    if (good.length === 0)
        return false;
    gone(s);
    Object.assign(s, { plans: how.nap ? 0 : 3 + Math.floor(Math.random() * 3), nap: !!how.nap, called: !!how.called, vx: 0, vy: 0 });
    const door = doorway(world);
    if (door) {
        const l = land(world, door.id);
        s.x = door.x;
        s.y = l.y;
        s.on = l.id;
        s.door = true;
        s.state = "stand";
        s.until = 0.2;
        const out = between(50, 200);
        go(s, l.id, inside(world, l, door.right ? world.moon.x + world.moon.w + half(world) + out : world.moon.x - half(world) - out));
    } else {
        const l = pick(good);
        s.x = world.moon.x + world.moon.w / 2;
        s.y = world.moon.h + 20 * world.cell;
        puff(s, s.x, s.y - 10 * world.cell, 8, 120);
        jump(s, world, l, somewhere(world, l));
    }
    return true;
}
function go(s, id, x, done) { s.goal = { id: id, x: x, done: done || null }; }
function jump(s, world, l, x) {
    const t = 0.55 + Math.min(0.45, Math.abs(l.y - s.y) / 900);
    s.state = "jump";
    s.dir = Math.sign(x - s.x);
    s.vx = (x - s.x) / t;
    s.vy = (l.y - s.y - PULL * t * t / 2) / t;
    s.left = t;
    s.target = l.id;
}
function home(s, world) {
    s.leaving = true;
    s.goal = null;
    s.after = null;
    s.nap = false;
    s.plans = 0;
    const door = doorway(world, s.x);
    if (!door) {
        // No way in from here, so up to the moon in one jump.
        s.state = "jump";
        s.target = "moon";
        const x = world.moon.x + world.moon.w / 2;
        const y = world.moon.h + 14 * world.cell;
        const t = 0.7;
        s.dir = Math.sign(x - s.x);
        s.vx = (x - s.x) / t;
        s.vy = (y - s.y - PULL * t * t / 2) / t;
        s.left = t;
        return;
    }
    go(s, door.id, door.x, "home");
}

function think(s, world) {
    const here = land(world, s.on);
    if (s.nap) {
        if (here && here.rest) {
            s.state = "sleep";
            s.until = 5;
            return;
        }
    }
    if (!s.nap && s.plans-- <= 0) {
        home(s, world);
        return;
    }
    const rest = lands(world).filter(l => l.rest);
    // Called onto a screen with no room, it stays where it is.
    if (rest.length === 0) {
        if (!s.called) {
            home(s, world);
            return;
        }
        s.state = "stand";
        s.dir = 0;
        s.until = between(3, 6);
        return;
    }
    // The two halves of the top row are only joined behind the half moon.
    const others = rest.filter(l => l.id !== s.on && !(l.top && here && here.top));
    const r = Math.random();
    if (!here || !here.rest || (r < 0.28 && others.length > 0)) {
        const l = pick(others.length > 0 ? others : rest);
        go(s, l.id, somewhere(world, l));
    } else if (r < 0.62) {
        go(s, here.id, somewhere(world, here));
    } else if (r < 0.86 && here.id !== "floor") {
        s.state = "sit";
        s.until = between(6, 12);
    } else {
        s.state = "stand";
        s.dir = Math.floor(between(-1, 2));
        s.until = between(1.5, 4);
    }
}
function fetch(s, world) {
    if (!s.ball || !s.ball.thrown || !s.ball.rest || s.carry)
        return;
    s.leaving = false;
    s.state = s.state === "sleep" || s.state === "sit" ? "stand" : s.state;
    go(s, s.ball.on, s.ball.x, "ball");
}
function arrived(s, world, what) {
    if (what === "home") {
        gone(s);
    } else if (what === "ball") {
        if (!s.ball)
            return;
        s.carry = true;
        s.state = "happy";
        s.until = 0.7;
        s.after = "return";
    } else if (what === "give") {
        // It lays it down in front of you, ready to be thrown again.
        s.carry = false;
        const l = land(world, s.on);
        Object.assign(s.ball, { x: clamp(l.x + 6, s.x + (s.dir || 1) * 16 * world.cell, l.x + l.w - 6), y: l.y, on: l.id, rest: true, thrown: false, age: 0 });
        s.state = "happy";
        s.until = 1.6;
        s.plans = Math.max(s.plans, 2);
        puff(s, s.x, s.y - 24 * world.cell, 6, 110);
    }
}

// The edge that something falling from y0 to y1 lands on.
function under(world, x, y0, y1, slack) {
    return lands(world).filter(l => x > l.x - slack && x < l.x + l.w + slack && y0 <= l.y + 2 && y1 >= l.y).sort((a, b) => a.y - b.y)[0] || null;
}

function step(s, world, dt) {
    if (s.state === "gone")
        return;
    s.until -= dt;
    if (s.state === "fall") {
        const was = s.y;
        s.vy += PULL * dt;
        s.x += s.vx * dt;
        s.y += s.vy * dt;
        if (s.x < half(world) || s.x > world.w - half(world)) {
            s.x = clamp(half(world), s.x, world.w - half(world));
            s.vx *= -0.5;
        }
        const l = s.vy > 0 ? under(world, s.x, was, s.y, 4) : null;
        if (l) {
            puff(s, s.x, l.y, s.vy > 700 ? 12 : 6, s.vy > 700 ? 190 : 110);
            Object.assign(s, { y: l.y, on: l.id, vx: 0, vy: 0, state: "stand", dir: 0, until: 0.8, goal: null, after: null });
        }
    } else if (s.state === "jump") {
        s.left -= dt;
        s.vy += PULL * dt;
        s.x += s.vx * dt;
        s.y += s.vy * dt;
        if (s.left <= 0) {
            const l = land(world, s.target);
            if (s.target === "moon") {
                gone(s);
                return;
            }
            // The window may have moved meanwhile.
            if (l && Math.abs(s.y - l.y) < 60 && s.x > l.x - 8 && s.x < l.x + l.w + 8) {
                Object.assign(s, { y: l.y, on: l.id, state: "stand", until: 0.15, vx: 0, vy: 0 });
                puff(s, s.x, s.y, 4, 90);
            } else {
                s.state = "fall";
            }
        }
    } else if (s.state !== "held") {
        ground(s, world, dt);
        if (s.state === "gone")
            return;
    }
    roll(s, world, dt);
    for (const b of s.bits) {
        b.t -= dt;
        b.vy += (b.heart ? -20 : 420) * dt;
        b.x += b.vx * dt;
        b.y += b.vy * dt;
    }
    if (s.bits.length > 0)
        s.bits = s.bits.filter(b => b.t > 0);
}
function ground(s, world, dt) {
    let l = land(world, s.on);
    // The top row changes with your windows, so any piece of it under its feet will do.
    if (!l || (l.top && !s.door && (s.x < l.x - 6 || s.x > l.x + l.w + 6)))
        l = world.lands.find(o => o.top && Math.abs(o.y - s.y) < 40 && s.x > o.x - 6 && s.x < o.x + o.w + 6) || l;
    // The half moon grew: it is pushed along.
    if (l && l.top && !s.door) {
        const to = inside(world, l, s.x);
        if (Math.abs(to - s.x) < 360)
            s.x = to;
    }
    if (!l || (!s.door && (s.x < l.x - 6 || s.x > l.x + l.w + 6))) {
        Object.assign(s, { state: "fall", vx: 0, vy: 0, door: false, goal: null, leaving: false });
        return;
    }
    s.on = l.id;
    s.y = l.y;
    if (s.door) {
        const m = world.moon;
        if (s.x - half(world) > m.x + m.w || s.x + half(world) < m.x)
            s.door = s.leaving && s.goal !== null && s.goal.done === "home";
    }
    if (s.state === "pet") {
        if (s.until < 0) {
            s.state = "stand";
            s.until = 1.2;
        }
        return;
    }
    if (s.goal && s.state !== "happy") {
        const g = s.goal;
        const t = land(world, g.id);
        if (!t) {
            s.goal = null;
            s.state = "stand";
            s.until = 0.5;
            if (s.leaving)
                home(s, world);
            return;
        }
        if (g.done === "ball" && s.ball)
            g.x = s.ball.x;
        // Home is behind the half moon, outside the row itself, and the moon moves.
        if (g.done === "home") {
            const d = doorway(world, s.x);
            if (!d) {
                home(s, world);
                return;
            }
            g.id = d.id;
            g.x = d.x;
        }
        if (s.on !== g.id) {
            if (g.done === "home" && l.top) {
                // On a piece of the row that does not reach the moon.
                puff(s, s.x, s.y - 10 * world.cell, 8, 120);
                gone(s);
                return;
            }
            jump(s, world, t, inside(world, t, g.x));
            return;
        }
        const x = g.done === "home" || s.door ? g.x : inside(world, t, g.x);
        if (g.done === "home")
            s.door = true;
        const d = x - s.x;
        const v = (g.done === "ball" || g.done === "give" ? 120 : 48) * world.cell / 3;
        s.state = "walk";
        s.dir = Math.sign(d);
        if (Math.abs(d) <= v * dt + 1) {
            s.x = x;
            s.state = "stand";
            s.until = between(1, 3);
            s.goal = null;
            if (g.done)
                arrived(s, world, g.done);
        } else {
            s.x += s.dir * v * dt;
        }
        return;
    }
    if (s.ball && s.ball.held && s.state !== "happy") {
        // It cannot take its eyes off it.
        s.state = "stand";
        s.dir = Math.abs(s.ball.x - s.x) < 20 ? 0 : Math.sign(s.ball.x - s.x);
        s.until = 0.5;
        return;
    }
    if (s.state !== "happy")
        fetch(s, world);
    if (s.goal || s.until > 0)
        return;
    // Also when a window went away under it on the way back.
    if (s.after === "return" || s.carry) {
        s.after = null;
        s.state = "stand";
        const b = s.ball;
        const back = land(world, b.from) || pick(lands(world).filter(o => o.rest)) || floor(world);
        go(s, back.id, inside(world, back, b.fromX), "give");
        return;
    }
    if (s.state === "happy") {
        s.state = "stand";
        s.until = 0.2;
        return;
    }
    // It waits while a snowball lies there for you.
    if (s.ball && !s.nap) {
        s.state = "stand";
        s.dir = 0;
        s.until = 1;
        return;
    }
    think(s, world);
}
function roll(s, world, dt) {
    const b = s.ball;
    if (!b || b.held || s.carry)
        return;
    b.age += dt;
    if (b.rest) {
        const l = land(world, b.on);
        if (!l || b.x < l.x || b.x > l.x + l.w) {
            b.rest = false;
            b.vy = 0;
        } else {
            b.y = l.y;
        }
        if (!b.thrown && b.age > MELT) {
            puff(s, b.x, b.y, 4, 60);
            s.ball = null;
        }
        return;
    }
    const was = b.y;
    b.vy += PULL * dt;
    b.x += b.vx * dt;
    b.y += b.vy * dt;
    if (b.x < 10 || b.x > world.w - 10) {
        b.x = clamp(10, b.x, world.w - 10);
        b.vx *= -0.6;
    }
    const l = b.vy > 0 ? under(world, b.x, was, b.y, 0) : null;
    if (!l)
        return;
    b.y = l.y;
    b.on = l.id;
    if (b.vy < 160) {
        b.vy = 0;
        b.vx *= Math.pow(0.02, dt * 6);
        if (Math.abs(b.vx) < 14)
            b.rest = true;
    } else {
        puff(s, b.x, b.y, 3, 90);
        b.vy *= -0.42;
        b.vx *= 0.72;
    }
}

// ---- Your hand
function pet(s, world) {
    if (["gone", "held", "fall", "jump"].includes(s.state) || s.door)
        return false;
    s.state = "pet";
    s.dir = 0;
    s.until = 1.5;
    s.nap = false;
    s.leaving = false;
    if (s.goal && s.goal.done === "home")
        s.goal = null;
    s.plans = Math.max(s.plans, 2);
    for (let i = 0; i < 3; i++)
        s.bits.push({ x: s.x + between(-26, 18), y: s.y - 26 * world.cell + between(-8, 8), vx: between(-14, 14), vy: -between(24, 50), t: between(0.9, 1.5), heart: true });
    return true;
}
function lift(s) {
    if (s.state === "gone")
        return;
    if (s.carry) {
        s.carry = false;
        Object.assign(s.ball, { x: s.x, y: s.y - 20, vx: 0, vy: 0, rest: false, age: 0 });
    }
    Object.assign(s, { state: "held", goal: null, after: null, dir: 0, door: false, leaving: false, nap: false, vx: 0, vy: 0 });
}
function carryTo(s, world, x, y) {
    s.x = clamp(half(world), x, world.w - half(world));
    s.y = clamp(27 * world.cell, y, world.h);
}
function drop(s, vx, vy) {
    if (s.state !== "held")
        return;
    s.state = "fall";
    s.vx = clamp(-900, vx, 900);
    s.vy = clamp(-1100, vy, 900);
    s.plans = Math.max(s.plans, 2);
}
function snowball(s, world) {
    if (s.ball || ["gone", "held", "fall", "jump"].includes(s.state) || s.door)
        return false;
    // On the side where there is ground for it to land on.
    const l = land(world, s.on);
    const side = l && s.x + 24 * world.cell < Math.min(l.x + l.w, world.w) ? 1 : -1;
    s.ball = { x: clamp(10, s.x + side * 17 * world.cell, world.w - 10), y: s.y - 8 * world.cell, vx: 0, vy: -200, on: s.on, from: s.on, fromX: s.x, held: false, rest: false, thrown: false, age: 0 };
    s.goal = null;
    s.leaving = false;
    s.nap = false;
    s.state = "happy";
    s.until = 0.9;
    return true;
}
function take(s) {
    s.carry = false;
    if (s.after === "return")
        s.after = null;
    if (s.goal && (s.goal.done === "give" || s.goal.done === "ball"))
        s.goal = null;
    if (s.ball)
        Object.assign(s.ball, { held: true, rest: false, thrown: false });
}
function toss(s, vx, vy) {
    if (!s.ball)
        return;
    Object.assign(s.ball, { held: false, rest: false, thrown: true, age: 0, vx: clamp(-1500, vx, 1500), vy: clamp(-1500, vy, 1500), from: s.on, fromX: s.x });
}
function wake(s) {
    if (!s.nap)
        return;
    s.nap = false;
    s.plans = 2;
    if (s.state === "sleep") {
        s.state = "happy";
        s.until = 1.4;
    }
}
