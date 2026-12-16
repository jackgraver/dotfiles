// Copied before: Super+V
import { readFileSync } from "node:fs";
import { test, expect } from "../lib/index.ts";

const contents = (file: string) => () => { try { return readFileSync(file, "utf8"); } catch { return ""; } };

test("lists copies newest first, filters, and Shift+Enter copies one", async ({ island, clipboard }) => {
    await clipboard.copy("e2e-one");
    await clipboard.copy("e2e-two");
    await island.open("clip");
    await expect(island.clip.first, "newest copy first").toBe("e2e-two");
    await expect(async () => (await island.clip.items()).slice(0, 2), "older copies after it").toBe(["e2e-two", "e2e-one"]);
    await island.type("one");
    await expect(island.clip.items, "typing filters").toBe(["e2e-one"]);
    // Shift+Enter only copies: Enter would paste into whatever window has the keyboard
    await island.press("shift+enter");
    await expect(island.mode, "Shift+Enter closes it").toBe("idle");
    await expect(clipboard.read, "and makes it the copy").toBe("e2e-one");
    await island.open("clip");
    await expect(island.clip.first, "the chosen copy moves to the top").toBe("e2e-one");
    await island.press("shift+delete");
    await expect(island.clip.first, "Shift+Delete forgets it").toBe("e2e-two");
    await island.press("esc");
    await expect(island.cards("clip", "run"), "no card is left").toBe([0, 0]);
});

// Into a terminal of the test's own that writes down the first 10 bytes it gets. One
// line, no newline: kitty asks before pasting several lines.
test("Enter pastes into the window you were in", async ({ island, clipboard, tmpdir, terminal }) => {
    const out = `${tmpdir()}/pasted`;
    await terminal(`stty raw -echo; head -c 10 > ${out}`);
    await clipboard.copy("e2e-pasted");
    await island.open("clip");
    await expect(island.clip.selection, "the newest copy is chosen").toBe(0);
    await expect(island.clip.first).toBe("e2e-pasted");
    await island.press("enter");
    await expect(contents(out), "Enter pastes it into the window you were in").toBe("e2e-pasted");
});
