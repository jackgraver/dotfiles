// The battery, volume and power pills grow into panels, the way the island grows
import { test, expect } from "../lib/index.ts";
import { recordPanel, type Panel } from "../lib/bar.ts";
import { shell } from "../lib/shell.ts";
import { Failure, fail } from "../lib/expect.ts";
import { report } from "../lib/report.ts";
import type { Context } from "../lib/index.ts";

// Longer than Motion.confirmWindow (3s)
const DISARMED = 3500;

async function open({ bar }: Context, p: Panel) {
    await bar.click(p);
    await expect(bar.open(p), `clicking the ${p} pill opens its panel`).toBe(true);
    await expect(bar.progress(p), "its content is fully shown").toBe(1);
    await expect(bar.settled(p), "the shape has settled on the panel").toBe(true);
}

async function closesOntoPill({ bar }: Context, p: Panel) {
    await expect(bar.open(p), "it closes").toBe(false);
    await expect(bar.visible(p), "the window goes once the shape is back on the pill").toBe(false);
    const s = (await bar.state())[p];
    await expect(Math.abs(s.shape.w - s.pill.w) < 1 && s.shape.h === s.pill.h, "the shape ends exactly on the pill").toBe(true);
}

for (const p of ["batteries", "audio", "power"] as Panel[]) {
    test(`the ${p} pill grows into its panel @motion`, async t => {
        const { bar } = t;
        const pill = (await bar.state())[p].pill;
        const samples = await recordPanel(p, 1200, () => bar.click(p));
        const first = samples[0].shape;
        const right = pill.x + pill.w;
        if (Math.abs(first.x + first.w - right) > 1 || first.y !== pill.y)
            fail("it starts on the pill", `first shape ${JSON.stringify(first)}, pill ${JSON.stringify(pill)}`);
        report.ok("it starts on the pill");
        const off = samples.filter(s => Math.abs(s.shape.x + s.shape.w - right) > 1 || s.shape.y !== pill.y);
        if (off.length) fail("its top right corner stays on the pill's", `${off.length} samples moved it, e.g. ${JSON.stringify(off[0].shape)}`);
        report.ok("its top right corner stays on the pill's");
        const xs = samples.map(s => s.progress);
        if (xs.some((x, i) => i > 0 && x < xs[i - 1] - 1e-6)) fail("content only rises while it opens", xs.map(x => +x.toFixed(3)).join(" "));
        report.ok("content only rises while it opens");
        if (xs[0] > 0.5) fail("content waits for the shape", `already ${xs[0]} at the first sample`);
        report.ok("content waits for the shape");
        await expect(bar.progress(p), "its content is fully shown").toBe(1);
        await expect(bar.settled(p), "the shape settles on the panel").toBe(true);
        const s = (await bar.state())[p];
        await expect(s.shape.w > s.pill.w && s.shape.h > s.pill.h, "the panel is bigger than the pill").toBe(true);
    });

    test(`clicking the ${p} pill again shrinks it back`, async t => {
        await open(t, p);
        await t.bar.click(p);
        await closesOntoPill(t, p);
    });

    test(`Escape closes the ${p} panel`, async t => {
        await open(t, p);
        await t.keyboard.press("esc");
        await closesOntoPill(t, p);
    });
}

test("the audio panel lists the outputs", async t => {
    await open(t, "audio");
    await expect(async () => (await t.bar.state()).audio.outputs, "at least one output").toBeGreaterThan(0);
});

test("one panel at a time", async t => {
    const { bar } = t;
    await open(t, "audio");
    await bar.click("power");
    await expect(bar.popup, "the power panel takes over").toBe("power");
    await expect(bar.open("audio"), "the audio panel closes").toBe(false);
    await expect(bar.settled("power"), "the power panel settles").toBe(true);
});

test("clicking outside closes it", async t => {
    const { bar, mouse, skip } = t;
    // On the live desktop that click would land in the user's window
    if (!shell.isTest) skip("only in the test compositor");
    await open(t, "power");
    const b = await bar.box("power");
    await mouse.click(b.x - 200, b.y + b.h + 200);
    await closesOntoPill(t, "power");
});

test("shut down asks for a second click, which runs it", async t => {
    const { bar, mouse } = t;
    await open(t, "power");
    const at = await bar.action("shutdown");
    await mouse.click(at.x, at.y);
    await expect(bar.armed, "the first click only asks").toBe("shutdown");
    await expect.steady(bar.open("power"), "the panel stays open", 400).toBe(true);
    await expect(bar.ran, "nothing ran").toBe("");
    // Test mode is what keeps the second click from shutting the machine down
    if (!(await bar.state()).testMode) throw new Failure("test mode is off; not clicking shut down again");
    await mouse.click(at.x, at.y);
    await expect(bar.ran, "the second click runs it (test mode only records it)").toBe("shutdown");
    await expect(bar.open("power"), "the panel closes").toBe(false);
});

test("an unanswered shut down stops asking", async t => {
    const { bar, mouse } = t;
    await open(t, "power");
    const at = await bar.action("shutdown");
    await mouse.click(at.x, at.y);
    await expect(bar.armed, "the first click asks").toBe("shutdown");
    await expect(bar.armed, "after a few seconds it stops asking", { timeout: DISARMED }).toBe("");
    await expect(bar.ran, "nothing ran").toBe("");
});

test("lock runs on the first click", async t => {
    const { bar, mouse } = t;
    await open(t, "power");
    if (!(await bar.state()).testMode) throw new Failure("test mode is off; not clicking lock");
    const at = await bar.action("lock");
    await mouse.click(at.x, at.y);
    await expect(bar.ran, "lock runs at once").toBe("lock");
    await expect(bar.open("power"), "the panel closes").toBe(false);
});

for (const p of ["batteries", "audio", "power"] as Panel[]) {
    test(`the ${p} pill's face fades out while its panel is open`, async t => {
        await open(t, p);
        await expect(async () => (await t.bar.state())[p].face, "the face is gone").toBe(0);
        await t.keyboard.press("esc");
        await closesOntoPill(t, p);
        await expect(async () => (await t.bar.state())[p].face, "the face is back").toBe(1);
    });
}

test("the power tiles sit in one row under the header", async t => {
    await open(t, "power");
    const { actions: a, pill } = (await t.bar.state()).power;
    await expect(a.lock.y === a.hibernate.y && a.hibernate.y === a.shutdown.y, "one row").toBe(true);
    await expect(a.lock.x < a.hibernate.x && a.hibernate.x < a.shutdown.x, "lock, hibernate, shut down").toBe(true);
    await expect(a.lock.y > pill.y + pill.h, "below the top row").toBe(true);
});
