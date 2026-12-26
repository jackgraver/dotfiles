// Real input through the compositor, over a virtual mouse and keyboard: the bugs so
// far lived in exactly that path (input region, focus grab, layer keyboard focus).
// Hyprland's own cursor warp moves the cursor without telling the surface under it,
// so it can't stand in.
//   live session   dotool (uinput: the kernel sees a new device, as the real ones)
//   test compositor vinput (Wayland's virtual pointer and keyboard; see headless/)
import { spawn, type ChildProcess } from "node:child_process";
import { existsSync, statSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import { createInterface } from "node:readline";
import { run, shell, sleep } from "./shell.ts";
import { Interrupted } from "./expect.ts";

export interface Point { x: number; y: number }

interface Driver {
    move(p: Point): Promise<void>;
    click(): Promise<void>;
    button(down: boolean): Promise<void>;
    key(combo: string): Promise<void>;
    type(text: string): Promise<void>;
    stop(): void;
}

let driver: Driver | null = null;
let screen = { x: 0, y: 0, width: 1920, height: 1080 };

async function dotool(): Promise<Driver> {
    // dotoold takes a second to set up its devices; dotoolc then sends to it instantly
    const daemon = spawn("dotoold", [], { stdio: "ignore" });
    await sleep(1000);
    const send = (line: string) => run("dotoolc", [], line + "\n");
    return {
        move: p => send(`mouseto ${(p.x - screen.x) / screen.width} ${(p.y - screen.y) / screen.height}`),
        click: () => send("click left"),
        button: down => send(down ? "buttondown left" : "buttonup left"),
        key: combo => send(`key ${combo}`),
        type: text => send(`type ${text}`),
        stop: () => daemon.kill(),
    };
}

const VINPUT = join(dirname(fileURLToPath(import.meta.url)), "../headless/vinput");

/** Builds it if it's missing or out of date. Runs started together must do this before they start. */
export async function buildVinput(): Promise<string> {
    const bin = join(VINPUT, "vinput");
    if (!existsSync(bin) || statSync(bin).mtimeMs < statSync(join(VINPUT, "vinput.c")).mtimeMs)
        await run(join(VINPUT, "build.sh"));
    return bin;
}

async function vinput(): Promise<Driver> {
    const bin = await buildVinput();
    const proc = spawn(bin, [String(screen.width), String(screen.height)], { stdio: ["pipe", "pipe", "inherit"] });
    const lines = createInterface({ input: proc.stdout! })[Symbol.asyncIterator]();
    // It answers each command once it's done
    const send = async (line: string) => {
        proc.stdin!.write(line + "\n");
        if ((await lines.next()).done) throw new Error("vinput stopped");
    };
    return {
        move: p => send(`move ${p.x - screen.x} ${p.y - screen.y}`),
        click: () => send("click"),
        button: down => send(down ? "down" : "up"),
        key: combo => send(`key ${combo}`),
        type: text => send(`type ${text}`),
        stop: () => proc.stdin!.end(),
    };
}

export async function startInput(kind: "dotool" | "vinput"): Promise<void> {
    const [m] = await shell.hypr<any[]>("monitors");
    screen = { x: m.x, y: m.y, width: m.width, height: m.height };
    driver = kind === "dotool" ? await dotool() : await vinput();
}

export function stopInput(): void {
    driver?.stop();
    driver = null;
}

function input(): Driver {
    if (!driver) throw new Error("input isn't started");
    return driver;
}

export function center(): Point {
    return { x: screen.x + Math.round(screen.width / 2), y: screen.y + Math.round(screen.height * 0.55) };
}

async function cursor(): Promise<Point> {
    const { x, y } = await shell.hypr<Point>("cursorpos");
    return { x, y };
}

const near = (a: Point, b: Point) => (a.x - b.x) ** 2 + (a.y - b.y) ** 2 <= 9;

// Where the test last put the pointer. If it's anywhere else, the user moved the mouse
// and the results mean nothing: the run stops.
let placed: Point | null = null;

export const mouse = {
    position: cursor,

    async move(x: number, y: number): Promise<void> {
        const to = { x: Math.round(x), y: Math.round(y) };
        await input().move(to);
        for (let i = 0; i < 25; i++) {
            if (near(await cursor(), to)) {
                placed = to;
                return;
            }
            await sleep(20);
        }
        await moved(to);
    },

    async click(x?: number, y?: number): Promise<void> {
        if (x !== undefined && y !== undefined) await mouse.move(x, y);
        else await mouse.guard();
        await input().click();
    },

    async drag(x1: number, y1: number, x2: number, y2: number): Promise<void> {
        await mouse.move(x1, y1);
        await input().button(true);
        await mouse.move((x1 + x2) / 2, (y1 + y2) / 2);
        await mouse.move(x2, y2);
        await input().button(false);
    },

    async guard(): Promise<void> {
        if (placed && !near(await cursor(), placed)) await moved(placed);
    },

    // Forget the guard: for putting the pointer back after the run
    async restore(p: Point): Promise<void> {
        placed = null;
        await input().move(p);
    },
};

async function moved(want: Point): Promise<never> {
    const at = await cursor();
    throw new Interrupted(`the pointer is at ${at.x},${at.y}, not ${want.x},${want.y}: the mouse moved during the run, so it stopped. Rerun without touching it.`);
}

// Keys go to whatever has the keyboard: tests type through the island, which checks
// it has it first (island.type, island.press)
export const keyboard = {
    async press(combo: string): Promise<void> {
        await mouse.guard();
        await input().key(combo);
    },
    async type(text: string): Promise<void> {
        if (text.includes("\n")) throw new Error("typing a newline would press Enter");
        await mouse.guard();
        await input().type(text);
    },
};
