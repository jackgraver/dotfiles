// The media card: shown while hovering the island with a player, held back right
// after the user is done with the island (dashboard closed, notification opened).
// What it says for a browser tab on a streaming site
import { test, expect } from "../lib/index.ts";
import { startPlayer } from "../lib/media.ts";
import { shell } from "../lib/shell.ts";

test("closing the dashboard holds the media card back until the pointer leaves", async ({ island, mouse, cleanup, skip }) => {
    if (!shell.isTest) skip("needs the test compositor (a fake media player)");
    cleanup(await startPlayer());
    await island.waitForNoNotification();
    const pill = await island.pill();
    await mouse.move(pill.x, pill.y);
    await expect(island.mode, "hovering with a player shows the media card").toBe("media");
    await mouse.click();
    await expect(island.dashOpen, "clicking opens the dashboard").toBe(true);
    await mouse.click();
    await expect(island.dashOpen, "clicking the top row closes it").toBe(false);
    await expect.steady(island.mode, "no media card while still on the island", 600).toBe("idle");
    await mouse.move(pill.x, 300);
    await expect(island.hovered).toBe(false);
    await mouse.move(pill.x, pill.y);
    await expect(island.mode, "coming back shows the media card again").toBe("media");
});

const media = async () => JSON.parse(await shell.ipc("island", "state")).media;

test("Netflix shows its name once, and the time left", async ({ island, mouse, cleanup, skip }) => {
    if (!shell.isTest) skip("needs the test compositor (a fake media player)");
    cleanup(await startPlayer({ url: "https://www.netflix.com/watch/1?trackId=2", title: "Netflix" }));
    await island.waitForNoNotification();
    const pill = await island.pill();
    await mouse.move(pill.x, pill.y);
    await expect(island.mode).toBe("media");
    await expect(media).toBe({ title: "Netflix", subtitle: "", left: "24 min left" });
});

test("another streaming site is named, not the browser", async ({ cleanup, skip }) => {
    if (!shell.isTest) skip("needs the test compositor (a fake media player)");
    cleanup(await startPlayer({ url: "https://www.disneyplus.com/play/abc", title: "Some Film" }));
    await expect(async () => (await media()).title).toBe("Some Film");
    await expect(async () => (await media()).subtitle).toBe("Disney+");
});
