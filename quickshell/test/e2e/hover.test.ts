// What counts as the island for the pointer
import { test, expect } from "../lib/index.ts";

test("the top edge and the pill count, far below doesn't", async ({ island, mouse }) => {
    const pill = await island.pill();
    await mouse.move(pill.x, 0);
    await expect(island.hovered, "the top edge counts as the island").toBe(true);
    await mouse.move(pill.x, pill.y);
    await expect(island.hovered, "the pill counts").toBe(true);
    await mouse.move(pill.x, 300);
    await expect(island.hovered, "far below does not").toBe(false);
});
