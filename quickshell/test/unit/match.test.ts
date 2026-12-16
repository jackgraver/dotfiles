// The launcher's ranking (island/match.js)
import { test, expect, loadQmlLib } from "../lib/index.ts";

const Match = loadQmlLib("island/match.js", ["score", "rank"]);

const app = (name: string, ...also: string[]) => ({ key: name, name, also });
const apps = [
    app("Firefox", "Web Browser", "firefox"),
    app("Files", "File Manager", "nautilus"),
    app("Visual Studio Code", "Text Editor", "code"),
    app("kitty", "Terminal emulator", "kitty"),
    app("Discord", "Internet Messenger", "discord"),
    app("Settings", "gnome-control-center"),
    app("System Monitor", "gnome-system-monitor"),
    app("Fonts", "font-viewer"),
    app("LibreOffice Impress", "Presentation", "libreoffice"),
];
const rank = (query: string, counts = {}) => Match.rank(apps, query, counts, 7).map((a: { name: string }) => a.name);

function top(query: string, want: string, why: string, counts = {}) {
    test(`"${query}" → ${want}: ${why}`, () => expect(rank(query, counts)[0]).toBe(want));
}
top("fire", "Firefox", "prefix");
top("fi", "Files", "shorter name wins a tie on prefix");
top("fi", "Firefox", "until the other is used more", { Firefox: 5 });
top("vsc", "Visual Studio Code", "initials");
top("code", "Visual Studio Code", "a later word");
top("studio", "Visual Studio Code", "a middle word");
top("browser", "Firefox", "generic name");
top("nautilus", "Files", "the command");
top("frfx", "Firefox", "letters in order");
top("SETTINGS", "Settings", "any case");
top("  kitty ", "kitty", "spaces around");
top("", "Discord", "nothing typed: most used", { Discord: 3, kitty: 1 });
top("", "Discord", "nothing typed, no counts: by name");

test(`"fire" matches only Firefox, not letters spread across a long name`, () =>
    expect(rank("fire")).toBe(["Firefox"]));
for (const q of ["zzz", "q"]) test(`"${q}" matches nothing`, () => expect(rank(q)).toBe([]));
