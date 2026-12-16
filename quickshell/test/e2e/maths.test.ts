// Maths in the run field
import { test, expect } from "../lib/index.ts";

test("shows the answer while typing; Enter copies it", async ({ island, clipboard }) => {
    await island.open("run");
    await island.type("2+3*4");
    await expect(island.run.answer, "maths shows its answer while typing").toBe("14");
    await island.press("enter");
    await expect(island.mode, "Enter closes it").toBe("idle");
    await expect(clipboard.read, "and copies the answer").toBe("14");
});

test("a command is not maths", async ({ island }) => {
    await island.open("run");
    await island.type("ls -la");
    await expect(island.run.text).toBe("ls -la");
    await expect.steady(island.run.answer, "a command is not maths", 200).toBe("");
});
