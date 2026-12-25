// The dashboard: opened by a click, kept open by the pointer nearby, closed by leaving
import { test, expect, cards, record } from "../lib/index.ts";
import type { Context } from "../lib/index.ts";

// Long enough for the leave grace (Motion.leaveGrace, 250ms) to have run out
const STAYS = 600;

async function openDash({ island, mouse }: Context) {
    await island.waitForNoNotification();
    const pill = await island.pill();
    await mouse.click(pill.x, pill.y);
    await expect(island.dashOpen, "clicking the date opens it").toBe(true);
}

test("opens on a click and stays open", async t => {
    const { island } = t;
    await openDash(t);
    await expect.steady(island.dashOpen, "it stays open", STAYS).toBe(true);
    await expect(island.mode, "mode is dash").toBe("dash");
});

test("the pointer nearby keeps it open, far away closes it", async t => {
    const { island, mouse } = t;
    await openDash(t);
    await expect(island.card("dash")).toBe(1);
    const b = await island.box();
    await mouse.move(b.x + b.w / 2, b.y + b.h / 2);
    await expect.steady(island.dashOpen, "pointer inside keeps it open", STAYS).toBe(true);
    await mouse.move(b.x + b.w + 40, b.y + b.h / 2);
    await expect.steady(island.dashOpen, "40px to the side keeps it open", STAYS).toBe(true);
    await mouse.move(b.x + b.w / 2, b.y + b.h + 40);
    await expect.steady(island.dashOpen, "40px below keeps it open", STAYS).toBe(true);
    await mouse.move(b.x + b.w / 2, b.y + b.h + 300);
    await expect(island.dashOpen, "far below closes it").toBe(false);
    await expect(island.mode, "the island is back to idle").toBe("idle");
});

test("cards only rise while it opens, and all go when it closes @motion", async ({ island, mouse }) => {
    await island.waitForNoNotification();
    const top = await island.topEdge();
    await mouse.move(top.x, top.y);
    const opening = await record(1200, () => mouse.click());
    await expect(island.dashOpen, "clicking the top edge opens it").toBe(true);
    cards(opening).onlyRises("dash", "dash card only rises while opening");
    cards(opening).endsAt("dash", 1, "dash card is fully shown");
    cards(opening).noOtherRises("dash", "no other card comes in");

    const pill = await island.pill();
    await mouse.move(pill.x, pill.y);
    const closing = await record(600, () => mouse.click());
    await expect(island.dashOpen, "clicking the top row closes it").toBe(false);
    cards(closing).noOtherRises(null, "no card comes in while it closes");
    await expect(island.card("dash"), "dash card is gone").toBe(0);
    await expect.steady(island.mode, "no media card while still on the island", 400).toBe("idle");
    await expect(island.cards("volume", "notif", "media", "dash"), "no card at all").toBe([0, 0, 0, 0]);
});

// The case the cards' only-rises guard is for: reopened while it closes, the island is
// still shrinking (and bouncing) as the dash card comes back in
test("reopening it while it closes doesn't flicker @motion", async ({ island, mouse }) => {
    await island.waitForNoNotification();
    const pill = await island.pill();
    await mouse.click(pill.x, pill.y);
    await expect(island.card("dash"), "it opens fully").toBe(1);
    await mouse.click();
    await expect(island.dashOpen, "clicking the top row closes it").toBe(false);
    await expect(async () => (await island.state()).shape.h, "the island starts shrinking").toSatisfy(h => h < 360, "to be under 360px");
    const reopening = await record(1200, () => mouse.click());
    await expect(island.dashOpen, "clicking again reopens it").toBe(true);
    cards(reopening).onlyRises("dash", "dash card only rises while it comes back");
    cards(reopening).endsAt("dash", 1, "dash card is fully shown again");
});
