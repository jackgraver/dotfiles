// Do the tests catch real bugs? Each mutant is one we had (or one close to it), put
// back into a copy of the shell; the e2e then runs headless against that copy and
// must fail. A mutant that passes is a bug the tests would let through.
//   test/mutants [name…]     all of them, or some; a clean copy runs first and must pass
// Several run at once, each in a compositor of its own, and each stops at the first test that catches it. That
// test has to fail twice: timing checks can fail once on a busy machine without the bug being seen.
import { spawn } from "node:child_process";
import { cpSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import { red, green, dim } from "./report.ts";
import { buildVinput } from "./input.ts";

const TEST_DIR = join(dirname(fileURLToPath(import.meta.url)), "..");
const SHELL = join(TEST_DIR, "..");
const AT_ONCE = 4;

interface Edit { file: string; from: string; to: string }
interface Mutant { name: string; bug: string; edits: Edit[] }
const edit = (file: string, from: string, to: string): Edit[] => [{ file, from, to }];

const MUTANTS: Mutant[] = [
    {
        name: "note-time-runs", bug: "a notification's time runs out behind another stage",
        edits: edit("island/NoteCard.qml", "held: card.isl.hovered || !card.active", "held: card.isl.hovered"),
    },
    {
        name: "clock-jumps", bug: "the clock snaps aside instead of making room as the slot opens",
        edits: edit("island/Island.qml", "(isl.width - implicitWidth - slot.at) / 2", "(isl.width - implicitWidth - isl.wantSlot) / 2"),
    },
    {
        name: "note-first-action", bug: "clicking a notification takes its first action, whatever it is",
        edits: edit("services/Notifs.qml", "n.actions.find(a => a.identifier === \"default\")", "n.actions.find(a => a.identifier === \"default\") ?? n.actions[0]"),
    },
    {
        name: "note-lost-to-tool", bug: "a notification arriving while a tool is open never shows",
        edits: edit("island/NoteCard.qml", "card.missed = n;", ""),
    },
    {
        name: "hover-edge", bug: "the pixels above the pill don't count as the island",
        edits: edit("island/Island.qml", "        y: 0\n        width: isl.wantW + 2 * pad", "        y: shape.y\n        width: isl.wantW + 2 * pad"),
    },
    {
        name: "no-reach", bug: "no margin around the open dashboard",
        edits: edit("island/Island.qml", "readonly property real reach: 80", "readonly property real reach: 0"),
    },
    {
        name: "no-leave-grace", bug: "leaving closes the dashboard at once (the compositor's brief leaves close it too)",
        edits: edit("island/Island.qml", "else if (isl.opened === \"dash\") leaveTimer.restart();", "else if (isl.opened === \"dash\") isl.close();"),
    },
    // Without its only-rises guard a card would flicker, but only on a spring bouncy
    // enough to drop back below "fits" after overshooting. Today's (Motion.grow) isn't:
    // the dashboard overshoots to 376px and settles at 370 from above, so removing the
    // guard alone changes nothing visible. With a bouncier spring it does.
    {
        name: "card-follows-bouncy-spring", bug: "no only-rises guard on cards, and a spring that bounces back below",
        edits: [
            { file: "components/Card.qml", from: "reached = Math.max(reached, room)", to: "reached = room" },
            { file: "Motion.qml", from: "grow:   ({ spring: 4, damping: 0.36,", to: "grow:   ({ spring: 4, damping: 0.08," },
        ],
    },
    {
        name: "card-follows-spring", bug: "no only-rises guard on cards (with today's springs)",
        edits: edit("components/Card.qml", "reached = Math.max(reached, room)", "reached = room"),
    },
    {
        name: "notification-repop", bug: "notifications kept over a reload pop up again",
        edits: edit("services/Notifs.qml", "if (n.lastGeneration) return;", ""),
    },
    {
        name: "no-hold-media", bug: "closing the dashboard on the island brings the media card straight back",
        edits: [
            { file: "island/Island.qml", from: "onStageChanged: if (hovered && stage && stage !== mediaCard) holdMedia = true", to: "" },
            { file: "island/Island.qml", from: "isl.holdMedia = hovered && isl.stage !== null && isl.stage !== mediaCard;", to: "isl.holdMedia = false;" },
        ],
    },
    {
        name: "test-writes-history", bug: "commands run in test mode are saved to the history",
        edits: edit("island/RunCard.qml", "if (!TestMode.on) store.setText(JSON.stringify(history));", "store.setText(JSON.stringify(history));"),
    },
    {
        name: "clipboard-var-history", bug: "clipboard history in a var: empty after every reload",
        edits: edit("services/Clipboard.qml", "property list<string> items: []", "property var items: []"),
    },
    {
        name: "grab-both-windows", bug: "while typing, the focus grab holds the bar too, and keys never arrive",
        edits: edit("island/Island.qml", "windows: isl.typing ? isl.grabWindows.slice(0, 1) : isl.grabWindows", "windows: isl.grabWindows"),
    },
    {
        name: "terminal-ctrl-v", bug: "terminals get Ctrl+V, which they pass on, instead of pasting",
        edits: edit("services/Clipboard.qml", "wtype -M ctrl -M shift -k v -m shift -m ctrl", "wtype -M ctrl -k v -m ctrl"),
    },
    {
        name: "highlight-chases", bug: "the workspace highlight follows a number still moving, and waits until it stops",
        edits: edit("bar/Workspaces.qml", "target ? row.restingBefore(target.index) : 0", "target ? target.x : 0"),
    },
];

function copyShell(): string {
    const dir = mkdtempSync(join(tmpdir(), "island-mutant-"));
    cpSync(SHELL, dir, { recursive: true, filter: src => !src.startsWith(join(TEST_DIR, "artifacts")) });
    return dir;
}

function mutate(dir: string, m: Mutant): void {
    for (const e of m.edits) {
        const path = join(dir, e.file);
        const src = readFileSync(path, "utf8");
        const count = src.split(e.from).length - 1;
        if (count !== 1) throw new Error(`${m.name}: "${e.from}" is in ${e.file} ${count} times, not once: the code moved, update the mutant`);
        writeFileSync(path, src.replace(e.from, e.to));
    }
}

// The e2e, headless, against `dir`: its exit code, and each failed test with the
// first check that failed in it
function runE2e(dir: string, options: string[]): Promise<{ code: number; failed: string[]; output: string }> {
    return new Promise(resolve => {
        const p = spawn(process.execPath, ["--disable-warning=ExperimentalWarning", join(TEST_DIR, "lib/runner.ts"), "e2e", "--no-artifacts", "--shell", dir, ...options],
            { stdio: ["ignore", "pipe", "pipe"] });
        let output = "";
        p.stdout.on("data", d => (output += d));
        p.stderr.on("data", d => (output += d));
        p.on("exit", code => {
            const plain = output.replace(/\x1b\[[0-9;]*m/g, "");
            const failed: string[] = [];
            let test = "";
            for (const line of plain.split("\n")) {
                if (/^  \S/.test(line)) test = line.trim();
                else if (/^    FAIL/.test(line) && !failed.some(f => f.startsWith(`${test}: `)))
                    failed.push(`${test}: ${line.trim().replace(/^FAIL\s+/, "")}`);
            }
            resolve({ code: code ?? 1, output: plain, failed });
        });
    });
}

async function main() {
    const names = process.argv.slice(2);
    const chosen = names.length ? MUTANTS.filter(m => names.includes(m.name)) : MUTANTS;
    if (names.length && chosen.length !== names.length) {
        console.error(`mutants: ${MUTANTS.map(m => m.name).join(", ")}`);
        process.exit(64);
    }

    await buildVinput();
    process.stdout.write("clean copy ");
    const clean = copyShell();
    const base = await runE2e(clean, ["--jobs", String(AT_ONCE)]);
    rmSync(clean, { recursive: true, force: true });
    if (base.code !== 0) {
        console.log(red("fails"));
        console.log(base.output);
        console.log("the unchanged shell must pass first; nothing to compare against");
        process.exit(1);
    }
    console.log(green("passes"));

    let missed = 0;
    const waiting = [...chosen];
    const worker = async () => {
        for (let m; (m = waiting.shift()); ) if (!(await catches(m))) missed++;
    };
    await Promise.all(Array.from({ length: AT_ONCE }, worker));
    console.log(`\n${chosen.length - missed} of ${chosen.length} caught`);
    process.exit(missed ? 1 : 0);
}

/** Runs the tests against a copy of the shell with this bug in, and says whether one failed. */
async function catches(m: Mutant): Promise<boolean> {
    const title = `${m.name} ${dim(`(${m.bug})`)}`;
    const dir = copyShell();
    try {
        mutate(dir, m);
        const r = await runE2e(dir, ["--jobs", "1", "--bail", "--twice"]);
        const caught = r.code === 1 && r.failed.length > 0;
        if (caught) console.log(`${title}\n  ${green("caught")} by:\n    ${r.failed.at(-1)}`);
        else if (r.code === 0) console.log(`${title}\n  ${red("MISSED")}: every test passed with this bug in`);
        else console.log(`${title}\n  ${red("ERROR")} (exit ${r.code}):\n${r.output}`);
        return caught;
    } finally {
        rmSync(dir, { recursive: true, force: true });
    }
}

main().catch(e => { console.error(e); process.exit(1); });
