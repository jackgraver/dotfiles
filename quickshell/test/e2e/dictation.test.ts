// Dictation: a card of its own, or next to the clock while a tool is open. The test plays voxtype's daemon: it writes the state files
// in the run's own folder, and its audio bridge prints a level the microphone never heard.
import { chmodSync, mkdirSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { test, expect } from "../lib/index.ts";
import { testDir } from "../lib/headless.ts";
import { run, shell } from "../lib/shell.ts";

function phase(p: string) {
    mkdirSync(join(testDir, "voxtype"), { recursive: true });
    writeFileSync(join(testDir, "voxtype/state"), p);
}

function bridge() {
    const path = join(testDir, "audio-bridge");
    writeFileSync(path, `#!/bin/sh\necho '{"status":"connected"}'\nwhile echo '{"peak":0.25,"rms":0.1,"vad":1,"ts_ms":1}'; do sleep 0.02; done\n`);
    chmodSync(path, 0o755);
}

test("dictation shows the microphone while recording, and leaves once it's written", async ({ island, cleanup, skip }) => {
    if (!shell.isTest) skip("needs the test compositor (a fake voxtype)");
    cleanup(() => phase("idle"));
    bridge();
    phase("recording");
    await expect(island.card("dictate"), "the island grows a card for it").toBe(1);
    await expect(island.mode).toBe("dictate");
    await expect(island.inline, "and doesn't show it twice").toBe("");
    await expect(async () => (await island.state()).levels.every(l => l > 0.5), "the bars fill with the level").toBe(true);
    phase("transcribing");
    await expect.steady(island.card("dictate"), "it stays while the text is written", 500).toBe(1);
    phase("idle");
    await expect(island.card("dictate"), "and goes once it's done").toBe(0);
    await expect(island.mode).toBe("idle");
});

test("dictating into a tool keeps the tool open", async ({ island, cleanup, skip }) => {
    if (!shell.isTest) skip("needs the test compositor (a fake voxtype)");
    cleanup(() => phase("idle"));
    bridge();
    await island.open("run");
    phase("recording");
    await expect(island.cards("run", "dictateRow", "dictate"), "it shows next to the clock").toBe([1, 1, 0]);
    await expect(island.mode).toBe("run");
    phase("idle");
    await expect(island.cards("run", "dictateRow"), "the tool stays").toBe([1, 0]);
});

test("a notification waits until dictation is done", async ({ island, cleanup, skip }) => {
    if (!shell.isTest) skip("needs the test compositor (a fake voxtype)");
    cleanup(() => phase("idle"));
    bridge();
    phase("recording");
    await expect(island.mode).toBe("dictate");
    await run("notify-send", ["-a", "island-test", `e2e waits ${Date.now()}`, "from the e2e"]);
    await expect.steady(island.mode, "it doesn't push dictation out, however long that takes", 5500).toBe("dictate");
    phase("idle");
    await expect(island.mode, "then it shows").toBe("notif");
    await expect.steady(island.mode, "for its whole time", 3500).toBe("notif");
    await expect(island.mode, undefined, { timeout: 4000 }).toBe("idle");
});

test("the clock slides over for dictation instead of jumping @motion", async ({ island, cleanup, skip }) => {
    if (!shell.isTest) skip("needs the test compositor (a fake voxtype)");
    cleanup(() => phase("idle"));
    bridge();
    await island.open("run");
    await expect(island.card("run")).toBe(1);
    const from = (await island.state()).clockX;
    phase("recording");
    const seen: number[] = [];
    for (const end = Date.now() + 1500; Date.now() < end;) seen.push((await island.state()).clockX);
    const to = seen.at(-1)!;
    await expect(to < from - 40, `the clock makes room (${from} to ${to})`).toBe(true);
    await expect(seen.some(x => x < from - 8 && x > to + 8), `it passes through the middle (${[...new Set(seen)].join(" ")})`).toBe(true);
});
