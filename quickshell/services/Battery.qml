pragma Singleton

import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import QtQuick
import qs

// Mouse and headset charge. The mouse comes from UPower (the kernel's HID++ driver);
// UPower guesses its type from the interfaces it exposes and sometimes calls it a
// keyboard, so HID++ batteries count too. The headset isn't in UPower: headsetcontrol
// (4.x, in ~/.local/bin) is polled. A level of -1 means off or unread;
// headsetUnreadable tells the two apart. Between polls headset-events.py says when it's
// switched on or off, or goes on or off its cable.
// On its cable the mouse is a USB device of its own instead of one behind the
// receiver, and the kernel keeps saying "discharging"; on the cable counts as charging.
Singleton {
    id: battery

    readonly property int warn: 40
    readonly property int low: 20
    readonly property int critical: 10
    readonly property string mouseGlyph: "\uf8cc"
    readonly property string headsetGlyph: "\uf025"
    readonly property string bolt: "\uf0e7"
    readonly property string unlinked: "\uf127"
    readonly property string warning: "\uf071"

    // Colour for a charge: cyan while charging, warmer as it runs down
    function tint(level, charging) {
        if (charging) return Theme.cyan;
        if (level < 0 || level > warn) return Theme.text;
        return level <= critical ? Theme.critical : level <= low ? Theme.alert : Theme.warn;
    }
    function note(level, charging) {
        if (charging || level < 0) return "";
        return level <= critical ? "Nearly empty, charge now" : level <= low ? "Low, charge soon" : "";
    }

    readonly property var mouse: UPower.devices.values.find(d => d.type === UPowerDeviceType.Mouse)
        ?? UPower.devices.values.find(d => d.nativePath.startsWith("hidpp_battery")) ?? null
    readonly property int mouseLevel: mouse ? Math.round(mouse.percentage > 1 ? mouse.percentage : mouse.percentage * 100) : -1
    property bool mouseWired: false
    readonly property bool mouseCharging: mouseWired || mouse?.state === UPowerDeviceState.Charging
    readonly property bool mouseFull: mouse?.state === UPowerDeviceState.FullyCharged
    readonly property string mouseName: mouse?.model || "Mouse"

    property int headsetLevel: -1
    property bool headsetCharging: false
    property bool headsetUnreadable: false
    property string headsetName: "Headset"
    property int headsetMinutesLeft: -1
    property int headsetMinutesToFull: -1
    // When headsetcontrol last answered (ms since epoch), 0 before the first time
    property real headsetChecked: 0

    function refresh() {
        headset.running = true;
        checkWired();
    }

    // Its path, not the device: UPower can hand over the device before filling it in
    readonly property string mousePath: mouse?.nativePath ?? ""
    onMousePathChanged: checkWired()
    function checkWired() {
        if (!mousePath) {
            mouseWired = false;
            return;
        }
        wired.command = ["sh", "-c", 'basename "$(dirname "$(readlink -f "/sys/class/power_supply/$1/device")")"', "sh", mousePath];
        wired.running = true;
    }

    // The battery's device sits right under a USB interface ("5-2:1.2") when on the
    // cable, under the receiver's own device when paired through it
    Process {
        id: wired
        stdout: StdioCollector {
            onStreamFinished: battery.mouseWired = /^\d+-[\d.]+:\d+\.\d+$/.test(text.trim())
        }
    }

    Timer {
        interval: 5 * 60 * 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: battery.refresh()
    }

    Process {
        id: headset
        // By full path: at login PATH has only Fedora's 3.0.0, which can't read this battery.
        // Through sh so a missing binary still ends the stream and counts as unreadable.
        command: ["sh", "-c", 'exec "$HOME/.local/bin/headsetcontrol" -b -o json']
        stdout: StdioCollector {
            onStreamFinished: {
                let out = null;
                try { out = JSON.parse(text); } catch (e) {}
                const d = out?.devices?.[0];
                const b = d?.battery;
                const ok = !!b && (b.status === "BATTERY_AVAILABLE" || b.status === "BATTERY_CHARGING") && b.level >= 0;
                if (d?.device) battery.headsetName = d.device.replace(/^Logitech G /, "Logitech ");
                const offline = /offline|not responding|timed out/i.test(d?.errors?.battery ?? "");
                battery.headsetUnreadable = !out || (!!d && !ok && !offline);
                battery.headsetLevel = ok ? b.level : -1;
                battery.headsetCharging = ok && b.status === "BATTERY_CHARGING";
                battery.headsetMinutesLeft = ok ? (b.time_to_empty_min ?? -1) : -1;
                battery.headsetMinutesToFull = ok ? (b.time_to_full_min ?? -1) : -1;
                battery.headsetChecked = Date.now();
            }
        }
    }

    Process {
        id: events
        running: true
        command: ["python3", Quickshell.shellDir + "/services/headset-events.py"]
        stdout: SplitParser {
            onRead: event => {
                if (event === "off") {
                    battery.headsetLevel = -1;
                    battery.headsetCharging = false;
                    battery.headsetUnreadable = false;
                }
                settle.restart();
            }
        }
        onExited: relisten.start()
    }
    // Just switched on, the headset needs a moment before it answers
    Timer {
        id: settle
        interval: 1000
        onTriggered: headset.running = true
    }
    // The dongle was unplugged, or isn't there yet
    Timer {
        id: relisten
        interval: 5000
        onTriggered: events.running = true
    }
}
