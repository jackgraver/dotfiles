// test("name", async ({ island, … }) => …) records a test; the runner decides which run.
// Tag a test in its name, like "card only rises @motion", and pick tags with --grep.
import type { Context } from "./fixtures.ts";

export interface TestCase {
    area: string;
    kind: "unit" | "e2e";
    title: string;
    fn: (t: Context) => Promise<void> | void;
}

export const registered: TestCase[] = [];
export const loading = { area: "", kind: "unit" as TestCase["kind"] };

export function test(title: string, fn: TestCase["fn"]): void {
    registered.push({ ...loading, title, fn });
}
