// Notifications: shown in the island for a while, then kept in the list. Only in the
// test compositor: on the live desktop they'd go to the user, and one test reloads the shell.
import { test, expect } from "../lib/index.ts";
import { run, shell } from "../lib/shell.ts";
import type { Context } from "../lib/index.ts";

const notes = async () => JSON.parse(await shell.ipc("island", "notes")).map((n: { summary: string }) => n.summary);

async function notify({ island, skip }: Context, summary: string) {
    if (!shell.isTest) skip("needs the test compositor (sends notifications, reloads the shell)");
    await run("notify-send", ["-a", "island-test", summary, "from the e2e"]);
    await expect(island.mode, "a notification shows in the island").toBe("notif");
    // Shown for Motion.noteShown (5s), then it leaves the island
    await expect(island.mode, "then the island lets it go", { timeout: 8000 }).not.toBe("notif");
    await expect(notes, "and it waits in the list").toContain(summary);
}

test("a notification shows, then waits in the list", async t => {
    await notify(t, `e2e note ${Date.now()}`);
});

test("notifications kept over a reload don't pop up again", async t => {
    const { island } = t;
    const summary = `e2e kept ${Date.now()}`;
    await notify(t, summary);
    await shell.ipc("test", "reload");
    await expect(async () => (await notes()).includes(summary), "the reload keeps it in the list", { timeout: 5000 }).toBe(true);
    await expect(async () => (await shell.ipc("test", "isOn")) === "true", "test mode survives the reload").toBe(true);
    await expect.steady(island.mode, "it doesn't show in the island again", 1500).not.toBe("notif");
});
