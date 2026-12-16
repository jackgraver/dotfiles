// What the run prints: areas, tests, and each named check under its test. e2e tests
// show their title first and checks as they happen (they're slow); unit tests print
// one line once done, with any lines from their checks under it.
const tty = process.stdout.isTTY;
const paint = (code: string, s: string) => (tty ? `\x1b[${code}m${s}\x1b[0m` : s);
export const red = (s: string) => paint("31", s);
export const green = (s: string) => paint("32", s);
export const dim = (s: string) => paint("2", s);

let held: string[] | null = null;
const out = (line: string) => (held ? held.push(line) : console.log(line));

export const report = {
    area(name: string) { console.log(`\n${name}`); },
    test(title: string) { console.log(`  ${title}`); },
    // For unit tests: hold the check lines until the result is known
    hold() { held = []; },
    done(title: string, passed: boolean) {
        console.log(`  ${passed ? green("ok") : red("FAIL")}  ${title}`);
        for (const line of held ?? []) console.log(line);
        held = null;
    },
    ok(check?: string) { if (check) out(`    ${green("ok")}    ${check}`); },
    fail(check: string | undefined, why: string) {
        out(`    ${red("FAIL")}  ${check ? `${check}: ` : ""}${why}`);
    },
    note(text: string) { out(`          ${dim(text)}`); },
};
