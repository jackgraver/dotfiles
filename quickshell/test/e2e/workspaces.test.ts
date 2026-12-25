// The highlight behind the focused workspace's number
import { test, expect } from "../lib/index.ts";
import { shell, sleep } from "../lib/shell.ts";

test("the highlight sets off at once, in either direction and to a new workspace @motion", async t => {
    if (!shell.isTest) t.skip("switches workspaces: test compositor only");
    const highlight = async () => (await t.bar.state()).windows.highlight;
    t.cleanup(async () => { await t.keyboard.press("super+1"); });
    for (const to of [1, 2, 3, 2, 5, 1]) {
        const from = await highlight();
        if (from.on === to) continue;
        await t.keyboard.press(`super+${to}`);
        await expect(async () => (await highlight()).on, `on ${to}`).toBe(to);
        await sleep(200);
        const now = await highlight();
        await expect(Math.abs(now.x - now.goal) < Math.abs(from.x - now.goal) / 3, `most of the way from ${from.on} to ${to}`).toBe(true);
        await expect(async () => { const h = await highlight(); return Math.abs(h.x - h.goal) < 0.5; }, "and arrives").toBe(true);
        await t.mouse.restore(await t.mouse.position());
    }
});
