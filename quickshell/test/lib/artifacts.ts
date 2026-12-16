// When a test fails, what the island was doing: test/artifacts/<area>/<test>/
import { existsSync, mkdirSync, rmSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import { shell, sleep } from "./shell.ts";
import { mouse } from "./input.ts";

export const ARTIFACTS = join(dirname(fileURLToPath(import.meta.url)), "../artifacts");

const slug = (s: string) => s.toLowerCase().replace(/[^a-z0-9]+/g, "-").replace(/^-|-$/g, "");

export function clearArtifacts(): void {
    rmSync(ARTIFACTS, { recursive: true, force: true });
}

export async function saveArtifacts(area: string, title: string, error: unknown): Promise<string> {
    const dir = join(ARTIFACTS, area, slug(title));
    mkdirSync(dir, { recursive: true });
    const attempt = async (file: string, get: () => Promise<string> | string) => {
        try { writeFileSync(join(dir, file), await get()); }
        catch (e) { writeFileSync(join(dir, file), `(couldn't get it: ${e})\n`); }
    };
    await attempt("error.txt", () => (error instanceof Error ? error.stack ?? error.message : String(error)) + "\n");
    await attempt("state.json", async () => JSON.stringify(JSON.parse(await shell.ipc("island", "state")), null, 2) + "\n");
    await attempt("notes.json", async () => JSON.stringify(JSON.parse(await shell.ipc("island", "notes")), null, 2) + "\n");
    await attempt("pointer.txt", async () => { const p = await mouse.position(); return `${p.x},${p.y}\n`; });
    await attempt("log.txt", () => shell.logTail(120) + "\n");
    // The island renders itself; the file appears a moment later
    const png = join(dir, "island.png");
    await shell.ipc("island", "snapshot", png).catch(() => {});
    for (let i = 0; i < 20 && !existsSync(png); i++) await sleep(50);
    return dir;
}
