// test/run [area…] [--grep text] [--list]
//   area     a file's name in unit/ or e2e/ (clipboard, match, …), or unit / e2e for all of one kind
//   --grep   only tests whose "area title" matches (a regex, any case): --grep @motion, --grep Esc
//   --list   show what would run
//   --live   run e2e on the live desktop (the user's own shell, real pointer) instead of
//            the default: a test compositor of its own, nested and out of sight
//   --jobs N  how many test compositors to spread the e2e areas over (default 4; 1 with --live)
//   --bail   stop at the first test that fails
//   --twice  a test that fails runs again, and only counts as failed if it does so both times
//   --no-artifacts  don't save what the island was doing when a test failed
//   --shell DIR  the shell to test, not live (default: the one these tests sit in)
// Unit tests run anywhere. e2e tests run one at a time in each compositor; live, they move the real pointer
// and stop if the user touches the mouse.
import { spawn } from "node:child_process";
import { readdirSync } from "node:fs";
import { dirname, join, relative, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import { registered, loading, type TestCase } from "./registry.ts";
import { Failure, Interrupted } from "./expect.ts";
import { Skipped, beforeEach, closeSession, makeContext, openSession } from "./fixtures.ts";
import { clearArtifacts, saveArtifacts } from "./artifacts.ts";
import { report, red, green, dim } from "./report.ts";
import { buildVinput } from "./input.ts";

const TEST_DIR = join(dirname(fileURLToPath(import.meta.url)), "..");
// e2e areas run in this order (the order a person meets them); any others after
const ORDER = ["hover", "dashboard", "run", "maths", "apps", "clipboard"];
const TIMEOUT = 30_000;
// Rough seconds each area takes, to spread them evenly; any others count as 5
const SECONDS: Record<string, number> = { bar: 38, notifications: 26, dictation: 19, dashboard: 11, run: 11, windows: 9, hover: 6, testmode: 6 };
// Set for the runs that --jobs starts: only the first run clears the last one's artifacts
const PART = process.env.ISLAND_TEST_PART !== undefined;

function parseArgs(argv: string[]) {
    const opts = { areas: [] as string[], grep: null as RegExp | null, list: false, headless: true, bail: false, twice: false, artifacts: true, jobs: 4, shell: join(TEST_DIR, "..") };
    for (let i = 0; i < argv.length; i++) {
        const a = argv[i];
        if (a === "--grep" || a === "-g") opts.grep = new RegExp(argv[++i] ?? "", "i");
        else if (a === "--list") opts.list = true;
        else if (a === "--headless") opts.headless = true;
        else if (a === "--live") opts.headless = false;
        else if (a === "--bail") opts.bail = true;
        else if (a === "--twice") opts.twice = true;
        else if (a === "--no-artifacts") opts.artifacts = false;
        else if (a === "--jobs") opts.jobs = Math.max(1, Number(argv[++i]) || 1);
        else if (a === "--shell") opts.shell = resolve(argv[++i] ?? "");
        else if (a === "--help" || a === "-h") { console.log(readUsage()); process.exit(0); }
        else if (a.startsWith("-")) { console.error(`unknown option ${a}\n\n${readUsage()}`); process.exit(64); }
        else opts.areas.push(a);
    }
    return opts;
}

function readUsage(): string {
    return `usage: test/run [area…] [--grep text] [--list] [--bail] [--jobs N] [--live | --shell DIR]\nareas: unit, e2e, ${files().map(f => f.area).join(", ")}`;
}

function files() {
    const found: { kind: TestCase["kind"]; area: string; path: string }[] = [];
    for (const kind of ["unit", "e2e"] as const)
        for (const f of readdirSync(join(TEST_DIR, kind)).filter(f => f.endsWith(".test.ts")))
            found.push({ kind, area: f.replace(/\.test\.ts$/, ""), path: join(TEST_DIR, kind, f) });
    const rank = (f: (typeof found)[number]) =>
        (f.kind === "unit" ? 0 : 1) * 1000 + (ORDER.includes(f.area) ? ORDER.indexOf(f.area) : 999);
    return found.sort((a, b) => rank(a) - rank(b) || a.area.localeCompare(b.area));
}

function withTimeout<T>(p: Promise<T>, ms: number): Promise<T> {
    let timer: NodeJS.Timeout;
    const late = new Promise<never>((_, reject) => {
        timer = setTimeout(() => reject(new Failure(`timed out after ${ms / 1000}s`)), ms);
    });
    return Promise.race([p, late]).finally(() => clearTimeout(timer));
}

/** Spreads the areas over up to `jobs` runs of this file, each with a compositor of its own. */
async function runParts(areas: string[], jobs: number): Promise<number> {
    const parts = Array.from({ length: Math.min(jobs, areas.length) }, () => ({ seconds: 0, areas: [] as string[] }));
    const seconds = (a: string) => SECONDS[a] ?? 5;
    for (const a of [...areas].sort((x, y) => seconds(y) - seconds(x))) {
        const part = parts.reduce((least, p) => (p.seconds < least.seconds ? p : least));
        part.areas.push(a);
        part.seconds += seconds(a);
    }
    // Everything but the areas goes on to each part as it was given
    const options: string[] = [];
    const given = process.argv.slice(2);
    for (let i = 0; i < given.length; i++) {
        if (given[i] === "--jobs") i++;
        else if (given[i] === "--grep" || given[i] === "-g" || given[i] === "--shell") options.push(given[i], given[++i]);
        else if (given[i].startsWith("-")) options.push(given[i]);
    }
    const children = new Set<ReturnType<typeof spawn>>();
    let interrupted = false;
    process.on("SIGINT", () => { interrupted = true; for (const c of children) c.kill("SIGINT"); });

    const totals = { passed: 0, failed: 0, skipped: 0 };
    const failures: string[] = [];
    const codes = await Promise.all(parts.map(part => new Promise<number>(done => {
        const child = spawn(process.execPath, ["--disable-warning=ExperimentalWarning", fileURLToPath(import.meta.url), ...part.areas, ...options],
            { stdio: ["ignore", "pipe", "pipe"], detached: true, env: { ...process.env, ISLAND_TEST_PART: "1" } });
        children.add(child);
        let output = "";
        child.stdout.on("data", d => (output += d));
        child.stderr.on("data", d => (output += d));
        child.on("exit", code => {
            children.delete(child);
            // The last lines are the part's own totals, which are added up below instead
            const lines = output.trimEnd().split("\n");
            const total = /^\d+ passed/.test(lines.at(-1) ?? "") ? lines.pop()! : "";
            for (const [, n, what] of total.matchAll(/(\d+) (passed|failed|skipped)/g)) totals[what as keyof typeof totals] += Number(n);
            while (lines.at(-1)?.startsWith("failed  ")) failures.push(lines.pop()!.replace("failed  ", ""));
            console.log(lines.join("\n").trimEnd());
            if (code && !interrupted && !(totals.failed && code === 1))
                console.log(red(`${part.areas.join(", ")}: the run ended with exit code ${code}`));
            done(code ?? 1);
        });
    })));
    if (interrupted) return 130;
    printTotals(totals, failures);
    return codes.includes(2) ? 2 : Math.max(...codes);
}

function printTotals(counts: { passed: number; failed: number; skipped: number }, failures: string[]) {
    console.log();
    for (const f of failures) console.log(`${red("failed")}  ${f}`);
    const parts = [green(`${counts.passed} passed`)];
    if (counts.failed) parts.push(red(`${counts.failed} failed`));
    if (counts.skipped) parts.push(`${counts.skipped} skipped`);
    console.log(parts.join(", "));
}

async function main() {
    const opts = parseArgs(process.argv.slice(2));
    const all = files();
    const unknown = opts.areas.filter(a => a !== "unit" && a !== "e2e" && !all.some(f => f.area === a));
    if (unknown.length) { console.error(`no such area: ${unknown.join(", ")}\n\n${readUsage()}`); process.exit(64); }

    const chosen = all.filter(f => !opts.areas.length || opts.areas.includes(f.area) || opts.areas.includes(f.kind));
    for (const f of chosen) {
        Object.assign(loading, { area: f.area, kind: f.kind });
        await import(f.path);
    }
    const tests = registered.filter(t => !opts.grep || opts.grep.test(`${t.area} ${t.title}`));

    if (opts.list) {
        for (const t of tests) console.log(`${t.kind.padEnd(4)}  ${t.area}  ${t.title}`);
        return;
    }
    if (!tests.length) { console.log("no tests match"); return; }

    if (!PART && opts.artifacts) clearArtifacts();
    const areas = [...new Set(tests.filter(t => t.kind === "e2e").map(t => t.area))];
    if (opts.headless && !PART && opts.jobs > 1 && areas.length > 1) {
        await buildVinput();
        if (tests.some(t => t.kind === "unit")) areas.push("unit");
        process.exit(await runParts(areas, opts.jobs));
    }

    const counts = { passed: 0, failed: 0, skipped: 0 };
    const failures: string[] = [];
    let stopped: Interrupted | null = null;
    let cleanups: (() => unknown)[] = [];
    let session = false;

    const finish = async () => {
        for (const fn of cleanups.reverse()) await Promise.resolve().then(fn).catch(() => {});
        cleanups = [];
        if (session) await closeSession({ pointer: !stopped });
        session = false;
    };
    process.on("SIGINT", async () => {
        console.log("\ninterrupted; putting things back");
        await finish();
        process.exit(130);
    });

    // A check without `await` that fails lands here: without this, the run would end with its compositor still up
    process.on("unhandledRejection", async e => {
        console.error(e);
        await finish();
        process.exit(1);
    });

    let area = "";
    let again = false;
    try {
        for (let i = 0; i < tests.length; i++) {
            const t = tests[i];
            if (t.area !== area) report.area(`${t.kind === "e2e" ? "" : "unit: "}${(area = t.area)}`);
            if (t.kind === "e2e") report.test(t.title);
            else report.hold();
            let passed = false;
            cleanups = [];
            try {
                if (t.kind === "e2e") {
                    if (!session) {
                        session = true;
                        // Without a shell to talk to, every test would fail the same way: stop
                        await openSession({ headless: opts.headless, shell: opts.shell })
                            .catch(e => { throw new Interrupted(`couldn't start the e2e session: ${(e as Error).message}`); });
                    }
                    await beforeEach();
                }
                await withTimeout(Promise.resolve(t.fn(makeContext(cleanups))), TIMEOUT);
                counts.passed++;
                passed = true;
                again = false;
            } catch (e) {
                if (e instanceof Interrupted) { stopped = e; break; }
                if (opts.twice && !again && t.kind === "e2e" && !(e instanceof Skipped)) {
                    report.note("failed; once more, to be sure");
                    again = true;
                    i--;
                    continue;
                }
                again = false;
                if (e instanceof Skipped) { counts.skipped++; report.note(`skipped: ${e.message}`); continue; }
                counts.failed++;
                if (e instanceof Failure) { if (!e.reported) report.fail(undefined, e.message); }
                else report.fail(undefined, (e as Error)?.stack ?? String(e));
                let where = "";
                if (t.kind === "e2e" && opts.artifacts) where = relative(process.cwd(), await saveArtifacts(t.area, t.title, e));
                failures.push(`${t.area}: ${t.title}${where ? dim(`  (${where})`) : ""}`);
                if (opts.bail) break;
            } finally {
                if (t.kind === "unit") report.done(t.title, passed);
                for (const fn of cleanups.reverse()) await Promise.resolve().then(fn).catch(() => {});
                cleanups = [];
            }
        }
    } finally {
        // Back to idle before handing the island back; if the user took the mouse, leave it be
        if (session && !stopped) await import("./bar.ts").then(m => m.bar.reset()).catch(() => {});
        if (session && !stopped) await import("./island.ts").then(m => m.island.reset()).catch(() => {});
        await finish();
    }

    if (stopped) {
        console.log(`\n${red("stopped")}: ${stopped.message}`);
        process.exit(2);
    }
    printTotals(counts, failures);
    process.exit(counts.failed ? 1 : 0);
}

main().catch(e => {
    console.error(e);
    process.exit(1);
});
