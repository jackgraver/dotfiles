// A media player for tests, on the shell's D-Bus. Only in the test compositor: on the
// live desktop it would show up in the user's own shell.
import { spawn } from "node:child_process";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import { shell } from "./shell.ts";
import { expect } from "./expect.ts";
import { island } from "./island.ts";

const PLAYER = join(dirname(fileURLToPath(import.meta.url)), "../headless/fake-player.py");

// Starts it and waits for the island to see it; the returned function stops it.
// With `tab` it's a browser tab playing that address.
export async function startPlayer(tab?: { url: string; title: string }): Promise<() => Promise<void>> {
    if (!shell.isTest) throw new Error("a fake media player only runs in the test compositor");
    const p = spawn(PLAYER, tab ? [tab.url, tab.title] : [], { stdio: "ignore" });
    const stop = async () => {
        p.kill();
        await expect(async () => (await island.state()).player, undefined).toBe(false);
    };
    try {
        await expect(async () => (await island.state()).playing, undefined, { timeout: 5000 }).toBe(true);
    } catch (e) {
        p.kill();
        throw e;
    }
    return stop;
}
