// Run a command: Super+X
import { existsSync } from "node:fs";
import { test, expect } from "../lib/index.ts";

test("Shift+Enter runs a command and shows how it went", async ({ island, tmpdir }) => {
    const cmd = `touch ${tmpdir()}/ran`;
    await island.open("run");
    await expect(island.run.text, "the field starts empty").toBe("");
    await island.type(cmd);
    await expect(island.run.text, "typing fills the field").toBe(cmd);
    await expect.steady(island.mode, "the pointer being elsewhere doesn't close it", 400).toBe("run");
    await island.press("shift+enter");
    await expect(() => existsSync(cmd.slice(6)), "Shift+Enter runs the command").toBe(true);
    await expect(island.run.exitCode, "exit code shown").toBe(0);
    await expect(island.mode, "and stays open to show how it went").toBe("run");

    // The finished command stays selected, so typing replaces it
    const cmd2 = "echo out; echo err >&2; exit 3";
    await island.type(cmd2);
    await expect(island.run.text, "typing replaces the finished command").toBe(cmd2);
    await island.press("shift+enter");
    await expect(island.run.output, "output and errors both show").toBe("out\nerr\n");
    await expect(island.run.exitCode, "a failure shows its exit code").toBe(3);
});

test("↑ and ↓ go through earlier commands", async ({ island }) => {
    const ran = async (cmd: string) => {
        await island.type(cmd);
        await expect(island.run.text).toBe(cmd);
        await island.press("shift+enter");
        await expect(island.run.exitCode).toBe(0);
    };
    await island.open("run");
    await ran("true");
    await ran("echo two");
    await island.press("esc");
    await expect(island.mode).toBe("idle");

    await island.open("run");
    await expect(island.run.output, "opening again starts clean").toBe("");
    await island.press("up");
    await expect(island.run.text, "↑ recalls the last command").toBe("echo two");
    await island.press("up");
    await expect(island.run.text, "↑ again goes further back").toBe("true");
    await island.press("down");
    await expect(island.run.text).toBe("echo two");
    await island.press("down");
    await expect(island.run.text, "↓ goes back to the empty line").toBe("");
});

test("Esc closes it and leaves no card", async ({ island }) => {
    await island.open("run");
    await island.press("esc");
    await expect(island.mode, "Esc closes it").toBe("idle");
    await expect(island.card("run"), "no card is left").toBe(0);
});
