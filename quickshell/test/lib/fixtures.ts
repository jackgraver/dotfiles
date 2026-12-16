// What a test gets to work with, and the promise that whatever it changes is put back
// however it ends: test mode, the clipboard, the pointer, windows it opened.
import { mkdtempSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { spawn } from "node:child_process";
import { launch, run, shell, sleep } from "./shell.ts";
import { keyboard, mouse, startInput, stopInput, type Point } from "./input.ts";
import { island } from "./island.ts";
import { bar } from "./bar.ts";
import { startHeadless, stopHeadless } from "./headless.ts";
import { Failure } from "./expect.ts";

export class Skipped extends Error {}

const clipboard = {
    async read(): Promise<string> {
        return run("wl-paste", ["--no-newline", "--type", "text"]).catch(() => "");
    },
    async copy(text: string): Promise<void> {
        await launch("wl-copy", [], text);
        // The island's clipboard watcher needs a moment to see it
        await sleep(300);
    },
};

// ---- the whole run --------------------------------------------------------
let saved: { clipboard: string; pointer: Point } | null = null;
let headless = false;

// Live: the user's own shell and desktop. Headless: a test compositor of the run's own,
// which nothing needs putting back in but the files on disk (test mode still guards those).
export async function openSession(opts: { headless: boolean; shell: string }): Promise<void> {
    headless = opts.headless;
    if (headless) {
        await startHeadless(opts.shell);
        await startInput("vinput");
        saved = { clipboard: "", pointer: await mouse.position() };
        return;
    }
    await shell.connect();
    await startInput("dotool");
    saved = { clipboard: await clipboard.read(), pointer: await mouse.position() };
}

export async function closeSession({ pointer = true } = {}): Promise<void> {
    const s = saved;
    saved = null;
    if (s?.clipboard) await clipboard.copy(s.clipboard).catch(() => {});
    // Test mode ends: anything the run would have saved is dropped and reloaded from disk
    await shell.ipc("test", "stop").catch(() => {});
    if (s && pointer && !headless) await mouse.restore(s.pointer).catch(() => {});
    await sleep(200);
    stopInput();
    if (headless) await stopHeadless();
}

// ---- one test -------------------------------------------------------------
export function makeContext(cleanups: (() => unknown)[]) {
    const cleanup = (fn: () => unknown) => { cleanups.push(fn); };
    return {
        island, bar, mouse, keyboard, clipboard, cleanup,

        skip(why: string): never {
            throw new Skipped(why);
        },

        // A folder of the test's own, removed after it
        tmpdir(): string {
            const dir = mkdtempSync(join(tmpdir(), "island-test-"));
            cleanup(() => rmSync(dir, { recursive: true, force: true }));
            return dir;
        },

        // A terminal running `command`, which has the keyboard once this returns
        async terminal(command: string): Promise<number> {
            const term = spawn("kitty", ["sh", "-c", command], { stdio: "ignore", detached: true });
            cleanup(() => { try { process.kill(-term.pid!); } catch {} });
            let win: { pid?: number; class?: string } = {};
            for (let i = 0; i < 100; i++) {
                win = await shell.hypr<typeof win>("activewindow").catch(() => ({}));
                if (win.pid === term.pid) return term.pid!;
                await sleep(100);
            }
            const running = term.exitCode === null ? "running" : `exited with ${term.exitCode}`;
            throw new Failure(`the test's terminal (kitty, ${running}) never got the keyboard in 10s; ${win.class ?? "nothing"} has it`);
        },
    };
}

export type Context = ReturnType<typeof makeContext>;

// Before each e2e test: test mode on (again: it ends by itself after 2 minutes), and
// the island idle with the pointer out of the way
export async function beforeEach(): Promise<void> {
    await shell.ipc("test", "start");
    await bar.reset();
    await island.reset();
}
