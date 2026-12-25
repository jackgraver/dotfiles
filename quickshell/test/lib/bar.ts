// The bar's pills and the panels they grow into, as a test sees them. Everything is
// read from `qs ipc call bar state`; boxes there are in the bar window's coordinates.
import { shell, sleep } from "./shell.ts";
import { mouse, type Point } from "./input.ts";
import { fail, type Query } from "./expect.ts";
import { report } from "./report.ts";

export type Panel = "batteries" | "audio" | "power";
export type Action = "lock" | "hibernate" | "shutdown";
export interface Box { x: number; y: number; w: number; h: number }

export interface PanelState {
    open: boolean; visible: boolean; progress: number; face: number;
    pill: Box; shape: Box; mask: Box;
}
export interface WindowsState {
    shown: boolean; settled: boolean; title: string;
    highlight: { on: number; x: number; goal: number };
    icons: { address: string; active: boolean; box: Box }[];
}
export interface State {
    popup: "" | Panel; testMode: boolean;
    windows: WindowsState;
    audio: PanelState & { outputs: number };
    power: PanelState & { armed: "" | Action; ran: "" | Action; actions: Record<Action, Box> };
    batteries: PanelState & { pillShown: boolean };
}

const read = <T>(pick: (s: State) => T): Query<T> => async () => pick(await bar.state());
const middle = (b: Box): Point => ({ x: b.x + Math.round(b.w / 2), y: b.y + Math.round(b.h / 2) });

export const bar = {
    async state(): Promise<State> {
        return JSON.parse(await shell.ipc("bar", "state"));
    },

    popup: read(s => s.popup),
    open: (p: Panel) => read(s => s[p].open),
    visible: (p: Panel) => read(s => s[p].visible),
    progress: (p: Panel) => read(s => s[p].progress),
    shape: (p: Panel) => read(s => s[p].shape),
    // The shape has settled on the panel: input covers exactly what's drawn
    settled: (p: Panel) => read(s => {
        const { shape: a, mask: b } = s[p];
        return a.x === b.x && a.y === b.y && a.w === Math.round(b.w) && a.h === Math.round(b.h);
    }),
    armed: read(s => s.power.armed),
    ran: read(s => s.power.ran),

    // The bar window on screen
    async origin(): Promise<Point> {
        const monitors = await shell.hypr<Record<string, any>>("layers");
        for (const m of Object.values(monitors))
            for (const level of Object.values<any[]>(m.levels))
                for (const l of level) if (l.namespace === "shell-bar") return { x: l.x, y: l.y };
        throw new Error("no shell-bar layer");
    },
    async onScreen(b: Box): Promise<Box> {
        const o = await bar.origin();
        return { ...b, x: o.x + b.x, y: o.y + b.y };
    },

    async pill(p: Panel): Promise<Point> {
        return middle(await bar.onScreen((await bar.state())[p].pill));
    },
    async box(p: Panel): Promise<Box> {
        return bar.onScreen((await bar.state())[p].shape);
    },
    async action(a: Action): Promise<Point> {
        return middle(await bar.onScreen((await bar.state()).power.actions[a]));
    },

    async click(p: Panel): Promise<void> {
        const at = await bar.pill(p);
        await mouse.click(at.x, at.y);
    },

    // No panel open, and both shapes back on their pills
    async reset(): Promise<void> {
        await shell.ipc("bar", "close");
        for (const end = Date.now() + 3000; ; await sleep(50)) {
            const s = await bar.state();
            if (!s.audio.visible && !s.power.visible && !s.batteries.visible) return;
            if (Date.now() > end) fail(undefined, "a bar panel didn't go away before the test");
        }
    },
};

// Samples a panel while something happens, for judging how it moved
export async function recordPanel(p: Panel, ms: number, action: () => Promise<void>): Promise<PanelState[]> {
    await action();
    const samples: PanelState[] = [];
    const end = Date.now() + ms;
    while (Date.now() < end) samples.push((await bar.state())[p]);
    report.note(`${samples.length} samples over ${ms}ms`);
    return samples;
}
