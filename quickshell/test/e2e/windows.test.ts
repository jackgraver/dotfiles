// The windows behind a maximized one, as icons in the bar
import { execFileSync } from "node:child_process";
import { readFileSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { test, expect } from "../lib/index.ts";
import { shell, sleep } from "../lib/shell.ts";
import type { Context } from "../lib/index.ts";

const active = () => shell.hypr<{ address: string; fullscreen: number; pid: number }>("activewindow");
const icons = async (t: Context) => (await t.bar.state()).windows.icons;
const shown = (t: Context) => async () => (await t.bar.state()).windows.shown;
const settled = (t: Context) => async () => (await t.bar.state()).windows.settled;

async function centre(t: Context, i: number) {
    const b = await t.bar.onScreen((await icons(t))[i].box);
    return { x: b.x + b.w / 2, y: b.y + b.h / 2 };
}

async function maximized(t: Context, count = 2) {
    if (!shell.isTest) t.skip("moves windows around: test compositor only");
    for (let i = 0; i < count; i++) await t.terminal(`printf '\\033]0;window ${i}\\007'; exec sleep 60`);
    await expect(shown(t), "tiled windows show no icons").toBe(false);
    await t.keyboard.press("super+f");
    await expect(shown(t), "maximizing shows the icons").toBe(true);
    await expect(settled(t), "the number has opened up").toBe(true);
    await expect(async () => (await icons(t)).length, "one icon per window").toBe(count);
}

test("clicking an icon shows that window, still maximized", async t => {
    await maximized(t);
    const at = (await icons(t)).findIndex(i => !i.active);
    const { address } = (await icons(t))[at];
    const p = await centre(t, at);
    await t.mouse.click(p.x, p.y);
    await expect(async () => (await active()).address, "it has the focus").toBe(`0x${address}`);
    await expect(async () => (await active()).fullscreen, "and is maximized").toBe(1);
    await expect(async () => (await icons(t))[at].active, "its icon is marked").toBe(true);
    await expect(shown(t), "the icons stay").toBe(true);
    const now = await t.mouse.position();
    await expect(Math.hypot(now.x - p.x, now.y - p.y) < 3, "the pointer stays on the icon").toBe(true);
});

test("Super+Tab goes round the icons in order, Super+Shift+Tab back", async t => {
    await maximized(t, 3);
    const order = (await icons(t)).map(i => `0x${i.address}`);
    let at = order.indexOf((await active()).address);
    for (const [key, step] of [["super+tab", 1], ["super+tab", 1], ["super+tab", 1], ["super+shift+tab", 2]] as const) {
        await t.keyboard.press(key);
        at = (at + step) % 3;
        await expect(async () => (await active()).address, `${key} moves to icon ${at}`).toBe(order[at]);
        await expect(async () => (await active()).fullscreen, "still maximized").toBe(1);
        // Hyprland moved the pointer to the window; without this the run takes it for the user
        await t.mouse.restore(await t.mouse.position());
    }
});

test("Super+arrows go along the icons while maximized, and by direction when tiled", async t => {
    await maximized(t, 3);
    const order = (await icons(t)).map(i => `0x${i.address}`);
    let at = order.indexOf((await active()).address);
    for (const [key, step] of [["right", 1], ["down", 1], ["left", 2], ["up", 2]] as const) {
        await t.keyboard.press(`super+${key}`);
        at = (at + step) % 3;
        await expect(async () => (await active()).address, `${key} moves to icon ${at}`).toBe(order[at]);
        await expect(async () => (await active()).fullscreen, "still maximized").toBe(1);
        await t.mouse.restore(await t.mouse.position());
    }
    await t.keyboard.press("super+f");
    await expect(shown(t), "tiled again").toBe(false);
    // The first window has the left half, the other two share the right
    const wins = await shell.hypr<{ address: string; at: number[] }[]>("clients");
    const left = wins.reduce((a, b) => (b.at[0] < a.at[0] ? b : a)).address;
    if ((await active()).address === left) await t.keyboard.press("super+right");
    await expect(async () => (await active()).address !== left, "on the right half").toBe(true);
    await t.mouse.restore(await t.mouse.position());
    await t.keyboard.press("super+left");
    await expect(async () => (await active()).address, "left goes to the left half").toBe(left);
    await t.mouse.restore(await t.mouse.position());
});

test("Super+arrow while maximized shows the next window at once, with no fade", async t => {
    if (!shell.isTest) t.skip("moves windows around: test compositor only");
    const lua = (code: string) => execFileSync("hyprctl", ["eval", code]);
    const png = join(t.tmpdir(), "screen.png");
    // The colour in the middle of the screen
    const pixel = () => {
        execFileSync("qs", ["-p", join(import.meta.dirname, "../lib/screen")], { env: { ...process.env, SCREEN_PNG: png }, stdio: "ignore", timeout: 5000 });
        return execFileSync("magick", [png, "-format", "%[hex:p{96,54}]", "info:"]).toString().slice(0, 6);
    };
    const enabled = async () => { const o = await shell.hypr("getoption", "animations:enabled"); return Boolean(o.bool ?? o.int); };
    for (const colour of ["#ff0000", "#0000ff"]) await t.terminal(`printf '\\033]11;${colour}\\007'; exec sleep 60`);
    await t.keyboard.press("super+f");
    await expect(shown(t), "maximized").toBe(true);
    // Fades of 5s: one that plays is still going when the screen is read
    const fades = (rows: [string, number, string][]) => {
        for (const [leaf, speed, bezier] of rows) lua(`hl.animation({ leaf = "${leaf}", enabled = true, speed = ${speed}, bezier = "${bezier}" })`);
    };
    t.cleanup(() => fades([["fadeIn", 1.73, "almostLinear"], ["fadeOut", 1.46, "almostLinear"]]));
    await sleep(1000);
    fades([["fadeIn", 50, "linear"], ["fadeOut", 50, "linear"]]);
    const before = pixel();
    const was = (await active()).address;
    await t.keyboard.press("super+right");
    await expect(async () => (await active()).address !== was, "the other window has the focus").toBe(true);
    const after = pixel();
    await expect([before, after].sort(), "only the other window is on screen").toBe(["0000FF", "FF0000"]);
    await expect(enabled, "other animations are back on").toBe(true);
    await t.mouse.restore(await t.mouse.position());
});

const sizes = async () => (await shell.hypr<{ size: number[] }[]>("clients")).map(c => c.size.join("x")).sort();

test("windows behind a maximized one keep its size, so switching resizes nothing", async t => {
    if (!shell.isTest) t.skip("moves windows around: test compositor only");
    const log = join(t.tmpdir(), "resizes");
    writeFileSync(log, "");
    for (let i = 0; i < 3; i++) await t.terminal(`trap 'echo x >> ${log}' WINCH; while :; do sleep 0.05; done`);
    await sleep(500);
    const tiled = await sizes();
    await t.keyboard.press("super+f");
    await expect(async () => new Set(await sizes()).size, "all the size of the maximized one").toBe(1);
    await sleep(500);
    const before = readFileSync(log, "utf8");
    for (let i = 0; i < 3; i++) {
        await t.keyboard.press("super+right");
        await sleep(300);
        await t.mouse.restore(await t.mouse.position());
    }
    await expect(readFileSync(log, "utf8") === before, "no app was resized by switching").toBe(true);
    await t.keyboard.press("super+f");
    await expect(sizes, "tiled again, each at its own size").toBe(tiled);
});

test("a maximized window that's floated, then tiled again, leaves both tiles their own size", async t => {
    if (!shell.isTest) t.skip("moves windows around: test compositor only");
    for (let i = 0; i < 2; i++) await t.terminal("exec sleep 60");
    await sleep(500);
    const tiled = await sizes();
    // Floating keeps it maximized; the second Super+F ends that
    for (const key of ["super+f", "super+shift+v", "super+f", "super+shift+v"]) {
        await t.keyboard.press(key);
        await sleep(500);
        await t.mouse.restore(await t.mouse.position());
    }
    await expect(sizes, "as before").toBe(tiled);
});

test("hovering an icon shows its window's title", async t => {
    await maximized(t);
    const { address } = (await icons(t))[0];
    const win = (await shell.hypr<{ address: string; title: string }[]>("clients")).find(c => c.address === `0x${address}`)!;
    const p = await centre(t, 0);
    await t.mouse.move(p.x, p.y);
    await expect(async () => (await t.bar.state()).windows.title, "the title").toBe(win.title);
    await t.mouse.move(p.x, 600);
    await expect(async () => (await t.bar.state()).windows.title, "gone when the pointer leaves").toBe("");
});

test("the icons go when the window is tiled again, or is the only one", async t => {
    await maximized(t);
    await t.keyboard.press("super+f");
    await expect(shown(t), "tiled again").toBe(false);
    await expect(settled(t), "the number closes up").toBe(true);
    await t.keyboard.press("super+f");
    await expect(shown(t), "maximized again").toBe(true);
    process.kill((await active()).pid);
    await expect(shown(t), "nothing left behind it").toBe(false);
});

test("Super+Tab still switches tabs in a group", async t => {
    if (!shell.isTest) t.skip("moves windows around: test compositor only");
    await t.terminal("exec sleep 60");
    await t.keyboard.press("super+g");
    await t.terminal("exec sleep 60");
    const before = (await active()).address;
    await expect(async () => (await shell.hypr("activewindow")).grouped.length, "both in the group").toBe(2);
    await t.keyboard.press("super+tab");
    await expect(async () => (await active()).address !== before, "the other tab").toBe(true);
});
