.pragma library

// Small checks for the Settings page. Each gives { value } or { error }.
function folder(text, empty) {
    const t = text.trim().replace(/(.)\/+$/, "$1");
    if (t === "" && empty)
        return { value: "" };
    return /^(~|~\/[^\n]*|\/[^\n]*)$/.test(t) ? { value: t } : { error: "Start it with ~/ or /" };
}
function address(text, empty) {
    const t = text.trim().replace(/\/+$/, "");
    if (t === "" && empty)
        return { value: "" };
    return /^https?:\/\/[^\s\/"'<>]+(\/[^\s"'<>]*)?$/i.test(t) ? { value: t } : { error: "Start it with http:// or https://" };
}
function program(text) {
    const t = text.trim();
    return /^[\w.+~\/-]+$/.test(t) ? { value: t } : { error: "Just the name of the program, such as kitty" };
}
function line(text) {
    const t = text.trim();
    return t !== "" && !/\n/.test(t) ? { value: t } : { error: "This cannot be empty" };
}
function names(text) {
    const all = text.split(",").map(t => t.trim().toLowerCase()).filter(t => t !== "");
    return { value: all.filter((t, i) => all.indexOf(t) === i) };
}
function font(text, known) {
    const t = text.trim();
    const found = Array.from(known).find(f => f.toLowerCase() === t.toLowerCase());
    return found ? { value: found } : { error: "No font by that name is installed" };
}
// "48.85, 2.35", or null for the name of a town.
function spot(text) {
    const m = text.trim().match(/^(-?\d+(?:\.\d+)?)\s*[,; ]\s*(-?\d+(?:\.\d+)?)$/);
    if (!m || Math.abs(m[1]) > 90 || Math.abs(m[2]) > 180)
        return null;
    return { latitude: Number(m[1]), longitude: Number(m[2]) };
}
function towns(text) {
    let raw;
    try { raw = JSON.parse(text); } catch (e) { return []; }
    return (raw.results || []).filter(p => isFinite(p.latitude) && isFinite(p.longitude) && p.name).slice(0, 6)
        .map(p => ({ name: String(p.name).slice(0, 60), where: [p.admin1, p.country].filter(x => x).join(", ").slice(0, 80), latitude: p.latitude, longitude: p.longitude }));
}
// Accents and capitals do not matter when you search.
function plain(text) { return text.normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase(); }
function fits(row, typed) {
    const text = plain([row.title, row.note, row.words, row.group].filter(x => x).join(" "));
    return plain(typed).split(/\s+/).filter(w => w !== "").every(w => text.includes(w));
}
