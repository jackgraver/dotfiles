// The island as a test sees it: where it is, what it shows, and the steps a person
// takes with it. Everything is read from `qs ipc call island state`.
import { shell, sleep } from "./shell.ts";
import { center, keyboard, mouse, type Point } from "./input.ts";
import { expect, fail, Failure, Interrupted, type Query } from "./expect.ts";

export type Tool = "run" | "apps" | "clip";
export type CardName = "volume" | "notif" | "media" | "dash" | "run" | "apps" | "clip" | "shot" | "dictate" | "dictateRow";
interface Box { x: number; y: number; w: number; h: number }

export interface State {
    mode: string; opened: "" | "dash" | Tool; hovered: boolean;
    cards: Record<CardName, number>;
    runText: string; runOutput: string; runExit: number; runAnswer: string;
    appsText: string; apps: string[]; appsSel: number;
    clip: string[]; clipSel: number;
    inline: string; dictation: string; levels: number[]; clockX: number;
    shotPicking: boolean; shotSaved: boolean; shot: { path: string; w: number; h: number } | null;
    holdMedia: boolean; playing: boolean; player: boolean;
    shape: Box; mask: Box;
}

export const SHORTCUTS: Record<Tool, string> = { run: "super+x", apps: "super+space", clip: "super+v" };

const read = <T>(pick: (s: State) => T): Query<T> => async () => pick(await island.state());

export const island = {
    async state(): Promise<State> {
        return JSON.parse(await shell.ipc("island", "state"));
    },

    mode: read(s => s.mode),
    hovered: read(s => s.hovered),
    dashOpen: read(s => s.opened === "dash"),
    card: (name: CardName) => read(s => s.cards[name]),
    cards: (...names: CardName[]) => read(s => names.map(n => s.cards[n])),

    run: {
        text: read(s => s.runText),
        output: read(s => s.runOutput),
        exitCode: read(s => s.runExit),
        answer: read(s => s.runAnswer),
    },
    apps: {
        text: read(s => s.appsText),
        results: read(s => s.apps),
        first: read(s => s.apps[0] ?? ""),
        selection: read(s => s.appsSel),
    },
    clip: {
        items: read(s => s.clip),
        first: read(s => s.clip[0] ?? ""),
        selection: read(s => s.clipSel),
    },

    inline: read(s => s.inline),
    shot: {
        picking: read(s => s.shotPicking),
        saved: read(s => s.shotSaved),
        last: read(s => s.shot),
    },

    // The island's window on screen; the shape and mask are relative to it
    async origin(): Promise<Point> {
        const monitors = await shell.hypr<Record<string, any>>("layers");
        for (const m of Object.values(monitors))
            for (const level of Object.values<any[]>(m.levels))
                for (const l of level) if (l.namespace === "shell-island") return { x: l.x, y: l.y };
        throw new Error("no shell-island layer");
    },

    // The island's shape, on screen
    async box(): Promise<Box> {
        const [o, s] = await Promise.all([island.origin(), island.state()]);
        return { x: o.x + s.shape.x, y: o.y + s.shape.y, w: s.shape.w, h: s.shape.h };
    },

    // The middle of the top row (the date), and the screen edge above it
    async pill(): Promise<Point> {
        const b = await island.box();
        return { x: b.x + Math.round(b.w / 2), y: 18 };
    },
    async topEdge(): Promise<Point> {
        return { ...(await island.pill()), y: 0 };
    },

    // A click while a notification shows would open it: wait it out, or stop the run
    async waitForNoNotification(ms = 10_000): Promise<void> {
        const end = Date.now() + ms;
        while ((await island.mode()) === "notif") {
            if (Date.now() > end) throw new Interrupted("a notification is showing; not clicking it. Rerun in a moment.");
            await sleep(250);
        }
    },

    async open(tool: Tool): Promise<void> {
        await keyboard.press(SHORTCUTS[tool]);
        await expect(island.mode, undefined).toBe(tool);
    },

    // Keys only while the island has the keyboard: anywhere else they'd type into the
    // user's window
    async type(text: string): Promise<void> {
        await island.mustHaveKeyboard();
        await keyboard.type(text);
    },
    async press(combo: string): Promise<void> {
        await island.mustHaveKeyboard();
        await keyboard.press(combo);
    },
    async mustHaveKeyboard(): Promise<void> {
        const s = await island.state();
        if (!s.opened) throw new Failure(`the island doesn't have the keyboard (mode ${s.mode}); not typing`);
    },

    // Back to idle with the pointer out of the way, from whatever a test left behind
    async reset(): Promise<void> {
        if (await island.mode() !== "notif") {
            const s = await island.state();
            if (s.opened) await keyboard.press("esc");
        }
        const c = center();
        await mouse.move(c.x, c.y);
        const settled = async () => {
            const s = await island.state();
            return !s.opened;
        };
        for (const end = Date.now() + 2000; !(await settled()); await sleep(50))
            if (Date.now() > end) fail(undefined, `couldn't get the island back to idle before the test (mode ${await island.mode()}): an earlier test left it stuck`);
    },

    async snapshot(path: string): Promise<void> {
        await shell.ipc("island", "snapshot", path);
    },
};
