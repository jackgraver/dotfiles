// Tests leave no trace: in test mode nothing is saved, and once it ends each store
// goes back to what's on disk
import { readFileSync } from "node:fs";
import { test, expect } from "../lib/index.ts";
import { shell } from "../lib/shell.ts";

const contents = (file: string) => { try { return readFileSync(file, "utf8"); } catch { return "(none)"; } };

test("a command run in test mode isn't saved to the history", async ({ island, cleanup }) => {
    const file = await shell.ipc("test", "statePath", "run-history.json");
    const before = contents(file);
    const cmd = `echo not-saved-${Date.now()}`;

    await island.open("run");
    await island.type(cmd);
    await expect(island.run.text).toBe(cmd);
    await island.press("shift+enter");
    await expect(island.run.exitCode).toBe(0);
    await island.press("esc");
    await island.open("run");
    await island.press("up");
    await expect(island.run.text, "it's in the history for now").toBe(cmd);
    await island.press("esc");
    await expect(() => contents(file), "the history file is untouched").toBe(before);

    // Test mode ends: the history goes back to what's on disk
    cleanup(() => shell.ipc("test", "start"));
    await shell.ipc("test", "stop");
    await island.open("run");
    await island.press("up");
    await expect.steady(island.run.text, "once test mode ends, it's gone from the history", 300).not.toBe(cmd);
    await expect(() => contents(file), "and still never written").toBe(before);
});

test("clipboard history from before the test survives a reload during it", async ({ island, clipboard, cleanup, skip }) => {
    if (!shell.isTest) skip("needs the test compositor (reloads the shell)");
    cleanup(() => shell.ipc("test", "start"));
    await shell.ipc("test", "stop");
    await clipboard.copy("e2e-from-before");
    await shell.ipc("test", "start");
    await clipboard.copy("e2e-during-the-test");
    await shell.ipc("test", "reload");
    await expect(async () => (await shell.ipc("test", "isOn")) === "true", "test mode survives the reload").toBe(true);
    await expect(async () => (await island.state()).clip.slice(0, 2), "the history survives the reload")
        .toBe(["e2e-during-the-test", "e2e-from-before"]);
    await shell.ipc("test", "stop");
    await expect(async () => (await island.state()).clip.slice(0, 2), "after the test, the history is as it was before it")
        .toSatisfy(items => items[0] === "e2e-from-before" && !items.includes("e2e-during-the-test"), "to start with e2e-from-before, without e2e-during-the-test");
});
