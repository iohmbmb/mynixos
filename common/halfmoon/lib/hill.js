.pragma library

// The hill in the control centre: how far you walk is how long you work.
// Places go from 0 on the left to 1 on the right, heights from the top.
const HIGH = 92, SHORT = 5, LONG = 60, START = 0.07;

function ground(x) { return 74 - 34 * Math.exp(-Math.pow((x - 0.6) / 0.2, 2) / 2) + 3 * Math.sin(x * 9); }
function spot(minutes) { return 0.14 + 0.68 * Math.min(LONG, minutes) / LONG; }
// In steps of five minutes.
function minutesAt(x) { return Math.max(SHORT, Math.min(LONG, Math.round((x - 0.14) / 0.68 * LONG / 5) * 5)); }
// Between the start and the goal, by how much of the round is over (0 to 1).
function along(minutes, over) { return START + (spot(minutes) - START) * Math.max(0, Math.min(1, over)); }
function path(from, to, width) {
    const parts = [];
    for (let i = 0; i <= 60; i++) {
        const x = from + (to - from) * i / 60;
        parts.push((x * width).toFixed(1) + " " + ground(x).toFixed(1));
    }
    return "M" + parts.join("L");
}
