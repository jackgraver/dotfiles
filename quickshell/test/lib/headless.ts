// The test compositor: a second Hyprland with its own qs, nested in the real one as a
// window on a special workspace that is never shown. Hyprland 0.57 can't run headless
// on its own (no GPU allocator without a session or a parent compositor), so this is
// as headless as it gets: the real desktop shows nothing, its pointer and keyboard are
// never touched, and the test's input goes to the nested one only (vinput).
import { existsSync, readFileSync, readdirSync, rmSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import { environ, run, shell, sleep } from "./shell.ts";

const START = join(dirname(fileURLToPath(import.meta.url)), "../headless/start.sh");
const WORKSPACE = "special:island-test";

let instance: { sig: string; pid: number } | null = null;

const hyprDir = () => join(process.env.XDG_RUNTIME_DIR ?? `/run/user/${process.getuid!()}`, "hypr");
const alive = (pid: number) => existsSync(`/proc/${pid}`);

async function until<T>(what: string, ms: number, get: () => Promise<T | undefined> | T | undefined): Promise<T> {
    const end = Date.now() + ms;
    while (Date.now() < end) {
        const v = await Promise.resolve().then(get).catch(() => undefined);
        if (v !== undefined) return v;
        await sleep(200);
    }
    throw new Error(`the test compositor didn't start: ${what}`);
}

// `shellDir`: the folder of the shell to test (holding shell.qml)
export async function startHeadless(shellDir: string): Promise<void> {
    if (/['"\\]/.test(shellDir)) throw new Error(`can't pass a shell folder with quotes: ${shellDir}`);
    // Launched by the real Hyprland, so the window rules put it out of sight
    await shell.connect();
    const before = new Set(readdirSync(hyprDir()));
    const rules = `{ workspace = "${WORKSPACE} silent", no_initial_focus = true, float = true, size = "1920 1080" }`;
    const command = `ISLAND_TEST_SHELL='${shellDir}' ${START}`;
    const answer = await run("hyprctl", ["dispatch", `hl.dsp.exec_cmd("${command}", ${rules})`]);
    if (answer.trim() !== "ok") throw new Error(`hyprctl: ${answer.trim()}`);

    const [sig, pid, wayland] = await until("no new Hyprland instance", 15_000, () => {
        for (const sig of readdirSync(hyprDir()).filter(d => !before.has(d))) {
            const lock = join(hyprDir(), sig, "hyprland.lock");
            if (!existsSync(lock) || !existsSync(join(hyprDir(), sig, ".socket.sock"))) continue;
            const [pid, wayland] = readFileSync(lock, "utf8").split("\n");
            if (pid && wayland && environ(pid).ISLAND_TEST === "1") return [sig, Number(pid), wayland] as const;
        }
    });
    instance = { sig, pid };
    process.env.HYPRLAND_INSTANCE_SIGNATURE = sig;
    process.env.WAYLAND_DISPLAY = wayland;

    await until("its qs never came up", 15_000, async () => {
        await shell.connect({ test: true });
        return JSON.parse(await shell.ipc("island", "state")).mode;
    });
    // The island ignores the values that arrive at startup for a moment (Motion.startupQuiet)
    await sleep(2000);
}

export async function stopHeadless(): Promise<void> {
    if (!instance) return;
    const { sig, pid } = instance;
    instance = null;
    // By its pid, and only if it's marked as the test's: an exit dispatch sent to the
    // wrong instance would end the user's session
    if (!alive(pid) || environ(pid).ISLAND_TEST !== "1") return;
    process.kill(pid, "SIGTERM");
    for (let i = 0; i < 50 && alive(pid); i++) await sleep(100);
    rmSync(join(hyprDir(), sig), { recursive: true, force: true });
}
