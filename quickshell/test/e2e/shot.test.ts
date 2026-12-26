// Screenshots: Print freezes the screen, a drag or a click picks what to take
import { existsSync, readdirSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { test, expect } from "../lib/index.ts";
import { testDir } from "../lib/headless.ts";
import { run, shell } from "../lib/shell.ts";

const saved = () => { try { return readdirSync(join(testDir, "Screenshots")); } catch { return []; } };
// Width and height from a PNG's header
const pngSize = (path: string) => {
    const b = readFileSync(path);
    return [b.readUInt32BE(16), b.readUInt32BE(20)];
};

test("dragging takes that area, copies it, and saves only when asked", async ({ island, mouse, keyboard, skip }) => {
    if (!shell.isTest) skip("needs the test compositor (it would take the user's screen)");
    await keyboard.press("Print");
    await expect(island.shot.picking).toBe(true);
    await mouse.drag(300, 400, 700, 650);
    await expect(island.shot.picking, "letting go takes it").toBe(false);
    await expect(island.card("shot"), "the island offers it").toBe(1);
    const shot = (await island.shot.last())!;
    await expect([shot.w, shot.h]).toBe([400, 250]);
    await expect(pngSize(shot.path), "the file has every pixel of the area").toBe([400, 250]);
    await expect(async () => (await run("wl-paste", ["--list-types"])).includes("image/png"), "it's on the clipboard").toBe(true);
    await expect(saved().length, "nothing is saved yet").toBe(0);
    const box = await island.box();
    await mouse.click(box.x + box.w - 14 - 29, box.y + 26 + 6 + 36);
    await expect(island.shot.saved, "Save keeps it").toBe(true);
    await expect(saved().length).toBe(1);
});

test("Enter takes the whole screen, Esc takes nothing", async ({ island, keyboard, skip }) => {
    if (!shell.isTest) skip("needs the test compositor (it would take the user's screen)");
    const before = (await island.shot.last())?.path;
    await keyboard.press("Print");
    await expect(island.shot.picking).toBe(true);
    await new Promise(r => setTimeout(r, 300));
    await keyboard.press("esc");
    await expect(island.shot.picking).toBe(false);
    await expect((await island.shot.last())?.path, "Esc took nothing").toBe(before);
    await keyboard.press("Print");
    await expect(island.shot.picking).toBe(true);
    await new Promise(r => setTimeout(r, 300));
    await keyboard.press("enter");
    await expect(island.shot.picking).toBe(false);
    const shot = (await island.shot.last())!;
    await expect(existsSync(shot.path)).toBe(true);
    await expect([shot.w, shot.h]).toBe([1920, 1080]);
});

test("a click takes the window under the pointer", async ({ island, mouse, keyboard, terminal, skip }) => {
    if (!shell.isTest) skip("needs the test compositor (it would take the user's screen)");
    await terminal("sleep 60");
    const { size } = await shell.hypr<{ size: number[] }>("activewindow");
    await keyboard.press("Print");
    await expect(island.shot.picking).toBe(true);
    await new Promise(r => setTimeout(r, 300));
    await mouse.click(960, 600);
    await expect(island.shot.picking).toBe(false);
    const shot = (await island.shot.last())!;
    await expect([shot.w, shot.h], "the window's size, not the screen's").toBe(size);
});
