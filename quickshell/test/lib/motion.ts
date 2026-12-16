// How the cards moved: sample their progress while something happens, then judge it
// by MOTION.md's rules (content only ever rises while it comes in, others stay out).
import { island, type CardName } from "./island.ts";
import { fail } from "./expect.ts";
import { report } from "./report.ts";

export type Sample = Record<CardName, number>;

// Starts `action`, then samples every card for `ms`
export async function record(ms: number, action: () => Promise<void>): Promise<Sample[]> {
    await action();
    const samples: Sample[] = [];
    const end = Date.now() + ms;
    while (Date.now() < end) samples.push((await island.state()).cards);
    report.note(`${samples.length} samples over ${ms}ms`);
    return samples;
}

const EPS = 1e-6;
const rises = (xs: number[]) => xs.some((x, i) => i > 0 && x > xs[i - 1] + EPS);

export function cards(samples: Sample[]) {
    const of = (name: CardName) => samples.map(s => s[name]);
    return {
        onlyRises(name: CardName, check: string) {
            const xs = of(name);
            if (xs.some((x, i) => i > 0 && x < xs[i - 1] - EPS)) fail(check, `dips: ${xs.map(x => +x.toFixed(3)).join(" ")}`);
            report.ok(check);
        },
        endsAt(name: CardName, value: number, check: string) {
            const last = samples.at(-1)?.[name];
            if (last !== value) fail(check, `ends at ${last}`);
            report.ok(check);
        },
        // Another card may be on its way out, but none other than `name` comes in
        noOtherRises(name: CardName | null, check: string) {
            const names = Object.keys(samples[0] ?? {}) as CardName[];
            const rising = names.filter(n => n !== name && rises(of(n)));
            if (rising.length) fail(check, `rising: ${rising.join(", ")}`);
            report.ok(check);
        },
    };
}
