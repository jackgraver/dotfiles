.pragma library

// Ranks launcher items against what was typed. Plain functions with no QML, so
// test/match-test.js can check them without the shell.

// How well `q` (lowercase) matches `text`: 0 is no match, higher is better
function score(text, q) {
    const t = (text ?? "").toLowerCase();
    if (!q || !t) return 0;
    if (t === q) return 100;
    if (t.startsWith(q)) return 90 - Math.min(10, t.length - q.length) * 0.5;
    const words = t.split(/[\s\-_.]+/).filter(w => w !== "");
    if (words.some(w => w.startsWith(q))) return 75;
    if (words.length > 1 && words.map(w => w[0]).join("").startsWith(q)) return 70;
    if (t.includes(q)) return 55;
    return q.length >= 2 ? fuzzy(t, q) : 0;
}

// Every letter of q, in order and close together ("frfx" in firefox, not "fire" spread
// across "LibreOffice Impress"): up to 40, less for each letter skipped in between
function fuzzy(t, q) {
    let last = -1;
    let gaps = 0;
    for (const c of q) {
        const i = t.indexOf(c, last + 1);
        if (i < 0) return 0;
        if (last >= 0) gaps += i - last - 1;
        last = i;
    }
    return gaps > q.length ? 0 : 40 - gaps * 2;
}

// items: [{ key, name, also: [other names, keywords, …] }]; counts: { key: launches }.
// Nothing typed lists the most used first, then by name.
function rank(items, query, counts, limit) {
    const q = query.trim().toLowerCase();
    const scored = [];
    for (const item of items) {
        let s = 1;
        if (q !== "") {
            s = score(item.name, q);
            for (const a of item.also) s = Math.max(s, score(a, q) * 0.7);
            if (s <= 0) continue;
        }
        const used = counts[item.key] ?? 0;
        scored.push({ item, s: s + Math.min(15, 5 * Math.log2(1 + used)) });
    }
    scored.sort((a, b) => b.s - a.s || a.item.name.localeCompare(b.item.name));
    return scored.slice(0, limit).map(r => r.item);
}
