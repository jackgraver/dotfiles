// The island's logic (island/*.js) is QML's JavaScript: a `.pragma library` file of
// top-level functions. Tests load it as it is, without the shell.
import { readFileSync } from "node:fs";
import { join, dirname } from "node:path";
import { fileURLToPath } from "node:url";

const ROOT = join(dirname(fileURLToPath(import.meta.url)), "../..");

export function loadQmlLib<T = Record<string, (...args: any[]) => any>>(file: string, names: string[]): T {
    const src = readFileSync(join(ROOT, file), "utf8").replace(".pragma library", "");
    return new Function(`${src}; return { ${names.join(", ")} };`)();
}
