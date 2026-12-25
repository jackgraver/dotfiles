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

test("one that arrives while a tool is open shows once it closes", async t => {
    const { island, skip } = t;
    if (!shell.isTest) skip("needs the test compositor (sends notifications)");
    await island.open("apps");
    const summary = `e2e held ${Date.now()}`;
    await run("notify-send", ["-a", "island-test", "-u", "critical", summary, "from the e2e"]);
    await expect(notes).toContain(summary);
    await expect(island.mode, "it doesn't take the tool away").toBe("apps");
    await island.press("esc");
    await expect(island.mode, "and isn't lost").toBe("notif");
    await expect(island.mode, undefined, { timeout: 13000 }).not.toBe("notif");
});

test("a click never picks one of a notification's other actions", async t => {
    const { island, mouse, tmpdir, skip } = t;
    if (!shell.isTest) skip("needs the test compositor (sends notifications)");
    const out = `${tmpdir()}/action`;
    const { spawn } = await import("node:child_process");
    const { readFileSync } = await import("node:fs");
    const sender = spawn("sh", ["-c", `notify-send -a island-test -A decline=Decline -A accept=Accept "e2e call" "from the e2e" > ${out}`]);
    await expect(island.mode).toBe("notif");
    const pill = await island.pill();
    await mouse.click(pill.x, pill.y + 40);
    await expect(island.mode, "the click closes it").not.toBe("notif");
    await expect(() => sender.exitCode !== null, "and it's dismissed").toBe(true);
    await expect(readFileSync(out, "utf8").trim(), "without declining").toBe("");
});
