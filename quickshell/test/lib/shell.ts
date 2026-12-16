// The live Quickshell and Hyprland: find them, borrow their session, talk to them.
import { execFile, spawn } from "node:child_process";
import { readFileSync, readdirSync, readlinkSync } from "node:fs";

export function run(cmd: string, args: string[] = [], input = ""): Promise<string> {
    return new Promise((resolve, reject) => {
        const p = execFile(cmd, args, { timeout: 10_000, maxBuffer: 1 << 24 }, (err, stdout, stderr) => {
            if (err) reject(new Error(`${cmd} ${args.join(" ")}: ${(stderr || err.message).trim()}`));
            else resolve(stdout);
        });
        p.stdin?.end(input);
    });
}

// For programs that leave a child running with the parent's output (wl-copy serves
// the clipboard until something else is copied): waiting on a pipe would never end
export function launch(cmd: string, args: string[], input?: string): Promise<void> {
    return new Promise((resolve, reject) => {
        const p = spawn(cmd, args, { stdio: [input === undefined ? "ignore" : "pipe", "ignore", "ignore"] });
        p.on("error", reject);
        p.on("exit", () => resolve());
        p.stdin?.end(input);
    });
}

export const sleep = (ms: number) => new Promise(r => setTimeout(r, ms));

const SESSION_ENV = ["HYPRLAND_INSTANCE_SIGNATURE", "WAYLAND_DISPLAY", "XDG_RUNTIME_DIR", "DBUS_SESSION_BUS_ADDRESS"];

export function environ(pid: string | number): Record<string, string> {
    const env: Record<string, string> = {};
    try {
        for (const line of readFileSync(`/proc/${pid}/environ`, "utf8").split("\0")) {
            const i = line.indexOf("=");
            if (i > 0) env[line.slice(0, i)] = line.slice(i + 1);
        }
    } catch {}
    return env;
}

export const shell = {
    pid: 0,
    // In the test compositor (not the user's desktop): tests that reload the shell or
    // send notifications only run here
    isTest: false,

    // Works from a shell outside Hyprland too: the session's variables come from qs
    // itself. `test` picks the qs in the test compositor (headless/start.sh marks it).
    async connect({ test = false } = {}): Promise<void> {
        const pids = (await run("pgrep", ["-x", "qs"]).catch(() => "")).split("\n").filter(Boolean);
        // Other shells run qs too (voxtype's): the one with an island is ours
        let pid: string | undefined;
        // A nested Hyprland's (HYPRLAND_NO_SD_VARS, headless/start.sh) is never the live one
        const nested = (p: string) => environ(p).ISLAND_TEST === "1" || environ(p).HYPRLAND_NO_SD_VARS === "1";
        for (const p of pids.filter(p => (test ? environ(p).ISLAND_TEST === "1" : !nested(p)))) {
            // qs exits 0 even for a target it doesn't have: the answer must be the state
            const answers = await run("qs", ["ipc", "--pid", p, "call", "island", "state"]).then(o => o.startsWith("{"), () => false);
            if (answers) { pid = p; break; }
        }
        if (!pid) throw new Error(test ? "no qs with an island in the test compositor" : "no running qs with an island");
        this.pid = Number(pid);
        this.isTest = test;
        const env = environ(pid);
        for (const name of SESSION_ENV) if (env[name] !== undefined) process.env[name] = env[name];
    },

    async ipc(target: string, fn: string, ...args: string[]): Promise<string> {
        return (await run("qs", ["ipc", "--pid", String(this.pid), "call", target, fn, ...args])).trim();
    },

    async hypr<T = any>(...args: string[]): Promise<T> {
        return JSON.parse(await run("hyprctl", ["-j", ...args]));
    },

    logTail(lines = 80): string {
        const fds = `/proc/${this.pid}/fd`;
        for (const fd of readdirSync(fds)) {
            const target = readlinkSync(`${fds}/${fd}`, { encoding: "utf8" });
            if (target.endsWith("/log.log")) return readFileSync(target, "utf8").split("\n").slice(-lines).join("\n");
        }
        return "(no log found)";
    },
};
