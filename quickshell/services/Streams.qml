pragma Singleton

import Quickshell
import QtQuick

// Which video site a browser tab is on, from its address. Some tell the media session
// nothing else (Netflix only "Netflix"). Netflix's page for the id in the address does
// name the episode, but its terms forbid reading it with a script.
Singleton {
    id: streams

    readonly property var sites: ({
        "netflix.com": "Netflix",
        "primevideo.com": "Prime Video",
        "disneyplus.com": "Disney+",
        "crunchyroll.com": "Crunchyroll",
        "hulu.com": "Hulu",
        "max.com": "HBO Max",
        "hbomax.com": "HBO Max",
        "tv.apple.com": "Apple TV",
        "crave.ca": "Crave",
        "twitch.tv": "Twitch",
        "youtube.com": "YouTube",
    })

    function host(url: string): string {
        return /^https?:\/\/(?:www\.)?([^\/:?#]+)/.exec(url)?.[1] ?? "";
    }
    // The video site's name, or "" for anything else (music.youtube.com is music)
    function site(url: string): string {
        const h = host(url);
        if (h === "music.youtube.com") return "";
        const key = Object.keys(sites).find(s => h === s || h.endsWith("." + s));
        return key ? sites[key] : "";
    }
}
