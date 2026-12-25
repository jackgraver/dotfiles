// The run field's calculator (island/calc.js)
import { test, expect, loadQmlLib } from "../lib/index.ts";

const Calc = loadQmlLib("island/calc.js", ["evaluate"]);

function is(text: string, want: string, why = "") {
    const says = want === "" ? "not maths" : want;
    test(`${JSON.stringify(text)} → ${says}${why ? `: ${why}` : ""}`, () => expect(Calc.evaluate(text)).toBe(want));
}

is("2+3*4", "14");
is("(2+3)*4", "20");
is("10/4", "2.5");
is("2^10", "1024");
is("2**3", "8");
is("2^3^2", "512", "powers go right to left");
is("-2^2", "-4");
is("15% * 80", "12");
is("50%", "0.5");
is("3x4", "12");
is("6 ÷ 4 × 2", "3");
is("1,200 - 80", "1120");
is("1,234,567*1", "1234567");
is("1,5*2", "");
is("3*1024^4", "3298534883328");
is("1234567*1234567", "1524155677489");
is("2^53", "9007199254740992");
is("0.1+0.2", "0.3");
is(".5*2", "1");
is("sqrt(2)", "1.41421356237");
is("sqrt(16)+1", "5");
is("2*pi", "6.28318530718");
is("round(2.6)", "3");
is("1e3", "", "no exponent syntax");
is("2^64", "1.84467440737e19");
is("2^-1", "0.5");
is("1/3", "0.333333333333");

// Never mistaken for maths: these are commands
for (const cmd of ["ls", "ls -la", "sudo dnf install qalc", "echo 2+2", "7z x file.zip", "top", "rm -rf /"]) is(cmd, "", "a command");
is("42", "", "a lone number isn't a calculation");
is("pi", "");
is("1/0", "");
is("2+", "");
is("(2+3", "");
