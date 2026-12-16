// Checks. Given a value, a check looks once; given a function (a query like
// `island.mode`), it asks again until the check holds or the time runs out.
import { isDeepStrictEqual, inspect } from "node:util";
import { sleep } from "./shell.ts";
import { report } from "./report.ts";

export type Query<T> = () => Promise<T> | T;

// A check that didn't hold: the test fails, the run goes on
export class Failure extends Error {
    reported = false;
}
// The run can't mean anything any more (the user moved the mouse, a notification is
// in the way): stop everything, put things back, and say why
export class Interrupted extends Error {}

type Test = [pass: (v: any) => boolean, says: string];

const show = (v: unknown) => inspect(v, { depth: 4, breakLength: Infinity });

function matchers<R>(check: (t: Test) => R) {
    const make = (negate: boolean) => {
        const m = (pass: (v: any) => boolean, says: string) =>
            check(negate ? [v => !pass(v), `not ${says}`] : [pass, says]);
        return {
            toBe: (x: unknown) => m(v => isDeepStrictEqual(v, x), `to be ${show(x)}`),
            toBeTruthy: () => m(v => !!v, "to be truthy"),
            toContain: (x: unknown) => m(v => v?.includes?.(x), `to contain ${show(x)}`),
            toBeGreaterThan: (n: number) => m(v => v > n, `to be greater than ${n}`),
            toSatisfy: (pass: (v: any) => boolean, says = "to satisfy the check") => m(pass, says),
        };
    };
    return { ...make(false), not: make(true) };
}

interface Options { timeout?: number; interval?: number }

// expect(island.mode, "Super+X opens it").toBe("run")
export function expect<T>(actual: T | Query<T>, name?: string, { timeout = 3000, interval = 40 }: Options = {}) {
    return matchers(async ([pass, says]) => {
        const end = Date.now() + timeout;
        let last: unknown;
        let error: Error | null = null;
        while (true) {
            // A query that errors (the shell mid-reload) is asked again, like a wrong answer
            try {
                last = typeof actual === "function" ? await (actual as Query<T>)() : actual;
                error = null;
                if (pass(last)) return report.ok(name);
            } catch (e) {
                if (typeof actual !== "function") throw e;
                error = e as Error;
            }
            if (typeof actual !== "function" || Date.now() > end) break;
            await sleep(interval);
        }
        fail(name, error ? `expected ${says}, but asking failed: ${error.message}` : `expected ${says}, got ${show(last)}`);
    });
}

// The check holds the whole time, not just once: for "it stays open"
expect.steady = function <T>(query: Query<T>, name: string | undefined, ms: number, interval = 40) {
    return matchers(async ([pass, says]) => {
        const end = Date.now() + ms;
        do {
            const v = await query();
            if (!pass(v)) fail(name, `expected ${says} for ${ms}ms, got ${show(v)}`);
            await sleep(interval);
        } while (Date.now() < end);
        report.ok(name);
    });
};

export function fail(name: string | undefined, why: string): never {
    report.fail(name, why);
    const f = new Failure(name ? `${name}: ${why}` : why);
    f.reported = true;
    throw f;
}
