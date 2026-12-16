// test/run [area…] [--grep text] [--list]
//   area     a file's name in unit/ or e2e/ (clipboard, match, …), or unit / e2e for all of one kind
//   --grep   only tests whose "area title" matches (a regex, any case): --grep @motion, --grep Esc
//   --list   show what would run
//   --live   run e2e on the live desktop (the user's own shell, real pointer) instead of
//            the default: a test compositor of its own, nested and out of sight
//   --shell DIR  the shell to test, not live (default: the one these tests sit in)
// Unit tests run anywhere. e2e tests run one at a time; live, they move the real pointer
// and stop if the user touches the mouse.
import { readdirSync } from "node:fs";
import { dirname, join, relative, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import { registered, loading, type TestCase } from "./registry.ts";
import { Failure, Interrupted } from "./expect.ts";
import { Skipped, beforeEach, closeSession, makeContext, openSession } from "./fixtures.ts";
import { clearArtifacts, saveArtifacts } from "./artifacts.ts";
import { report, red, green, dim } from "./report.ts";

const TEST_DIR = join(dirname(fileURLToPath(import.meta.url)), "..");
// e2e areas run in this order (the order a person meets them); any others after
const ORDER = ["hover", "dashboard", "run", "maths", "apps", "clipboard"];
const TIMEOUT = 30_000;

function parseArgs(argv: string[]) {
    const opts = { areas: [] as string[], grep: null as RegExp | null, list: false, headless: true, shell: join(TEST_DIR, "..") };
    for (let i = 0; i < argv.length; i++) {
        const a = argv[i];
        if (a === "--grep" || a === "-g") opts.grep = new RegExp(argv[++i] ?? "", "i");
        else if (a === "--list") opts.list = true;
        else if (a === "--headless") opts.headless = true;
        else if (a === "--live") opts.headless = false;
        else if (a === "--shell") opts.shell = resolve(argv[++i] ?? "");
        else if (a === "--help" || a === "-h") { console.log(readUsage()); process.exit(0); }
        else if (a.startsWith("-")) { console.error(`unknown option ${a}\n\n${readUsage()}`); process.exit(64); }
        else opts.areas.push(a);
    }
    return opts;
}

function readUsage(): string {
    return `usage: test/run [area…] [--grep text] [--list] [--live | --shell DIR]\nareas: unit, e2e, ${files().map(f => f.area).join(", ")}`;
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

    clearArtifacts();
    let area = "";
    try {
        for (const t of tests) {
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
            } catch (e) {
                if (e instanceof Interrupted) { stopped = e; break; }
                if (e instanceof Skipped) { counts.skipped++; report.note(`skipped: ${e.message}`); continue; }
                counts.failed++;
                if (e instanceof Failure) { if (!e.reported) report.fail(undefined, e.message); }
                else report.fail(undefined, (e as Error)?.stack ?? String(e));
                let where = "";
                if (t.kind === "e2e") where = relative(process.cwd(), await saveArtifacts(t.area, t.title, e));
                failures.push(`${t.area}: ${t.title}${where ? dim(`  (${where})`) : ""}`);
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
    console.log();
    for (const f of failures) console.log(`${red("failed")}  ${f}`);
    const parts = [green(`${counts.passed} passed`)];
    if (counts.failed) parts.push(red(`${counts.failed} failed`));
    if (counts.skipped) parts.push(`${counts.skipped} skipped`);
    console.log(parts.join(", "));
    process.exit(counts.failed ? 1 : 0);
}

main().catch(e => {
    console.error(e);
    process.exit(1);
});
