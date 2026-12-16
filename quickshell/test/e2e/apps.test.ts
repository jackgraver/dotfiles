// Find an app: Super+Space. Never launches one.
import { test, expect } from "../lib/index.ts";

test("lists apps and ranks what's typed", async ({ island }) => {
    await island.open("apps");
    await expect(island.apps.text, "the field starts empty").toBe("");
    await expect(island.apps.results, "nothing typed still lists apps").not.toBe([]);
    await island.press("down");
    await expect(island.apps.selection, "↓ chooses the next one").toBe(1);
    await island.type("firef");
    await expect(island.apps.first, "typing ranks the match first").toBe("Firefox");
    await expect(island.apps.selection, "and chooses it").toBe(0);
    await island.type("zzqx");
    await expect(island.apps.results, "no match lists nothing").toBe([]);
    await island.press("esc");
    await expect(island.mode, "Esc closes it").toBe("idle");
});

test("> switches to running a command", async ({ island }) => {
    await island.open("apps");
    await island.type(">");
    await expect(island.mode, "> switches to running a command").toBe("run");
    await island.type("echo hi");
    await expect(island.run.text, "and keeps typing there").toBe("echo hi");
    await island.press("esc");
    await expect(island.cards("apps", "run"), "no card is left").toBe([0, 0]);
});
