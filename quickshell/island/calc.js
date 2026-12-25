.pragma library

// Arithmetic for the run field: a small parser, never eval, so typed text is only
// ever read as numbers and operators. test/calc-test.js checks it without the shell.
//   + - * / (also × ÷ and x between numbers)   ^ powers   n% is n/100   ( )
//   sqrt abs round floor ceil ln log sin cos tan (radians)   pi e

const funcs = {
    sqrt: Math.sqrt, abs: Math.abs, round: Math.round, floor: Math.floor, ceil: Math.ceil,
    ln: Math.log, log: Math.log10, sin: Math.sin, cos: Math.cos, tan: Math.tan,
};
const consts = { pi: Math.PI, e: Math.E };

function tokens(text) {
    const out = [];
    const re = /\s*(?:(\d+(?:\.\d*)?|\.\d+)|([a-z]+)|(\*\*|[-+*\/^%()×÷]))/y;
    const src = text.toLowerCase().replace(/\d{1,3}(,\d{3})+(?!\d)/g, n => n.replace(/,/g, ""));
    let m;
    while (re.lastIndex < src.length) {
        if (/^\s*$/.test(src.slice(re.lastIndex))) break;
        if (!(m = re.exec(src))) return null;
        if (m[1] !== undefined) out.push({ num: parseFloat(m[1]) });
        else if (m[2] !== undefined) out.push(m[2] === "x" ? { op: "*" } : { word: m[2] });
        else out.push({ op: { "**": "^", "×": "*", "÷": "/" }[m[3]] ?? m[3] });
    }
    return out;
}

// The answer as text, or "" when the text isn't a calculation (a lone number isn't one)
function evaluate(text) {
    const ts = tokens(text);
    if (!ts || ts.length < 2) return "";
    let i = 0;
    const peek = () => ts[i];
    const isOp = (o) => peek()?.op === o;
    const fail = () => { throw 0; };

    function expr() {
        let v = term();
        while (isOp("+") || isOp("-")) v = ts[i++].op === "+" ? v + term() : v - term();
        return v;
    }
    function term() {
        let v = unary();
        while (isOp("*") || isOp("/")) v = ts[i++].op === "*" ? v * unary() : v / unary();
        return v;
    }
    // Minus binds looser than a power: -2^2 is -4
    function unary() {
        if (isOp("-")) { i++; return -unary(); }
        if (isOp("+")) { i++; return unary(); }
        return power();
    }
    function power() {
        let v = primary();
        while (isOp("%")) { i++; v /= 100; }
        if (isOp("^")) { i++; return Math.pow(v, unary()); }
        return v;
    }
    function primary() {
        const t = ts[i++] ?? fail();
        if (t.num !== undefined) return t.num;
        if (t.op === "(") {
            const v = expr();
            if (!isOp(")")) fail();
            i++;
            return v;
        }
        if (t.word in consts) return consts[t.word];
        if (t.word in funcs) {
            if (!isOp("(")) fail();
            i++;
            const v = expr();
            if (!isOp(")")) fail();
            i++;
            return funcs[t.word](v);
        }
        fail();
    }

    try {
        const v = expr();
        if (i !== ts.length || !isFinite(v)) return "";
        return format(v);
    } catch (e) {
        return "";
    }
}

// 12 significant digits, no float noise (0.1+0.2 is 0.3), no exponent for everyday sizes
function format(v) {
    // Whole numbers a double holds exactly have no noise to round away
    if (Number.isInteger(v) && Math.abs(v) <= 2 ** 53) return String(v);
    const r = Number(v.toPrecision(12));
    if (r !== 0 && (Math.abs(r) >= 1e15 || Math.abs(r) < 1e-6)) return r.toExponential().replace("e+", "e");
    return String(r);
}
