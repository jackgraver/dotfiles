pragma Singleton

import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import QtQuick
import qs

// Mouse and headset charge. The mouse comes from UPower (the kernel's HID++ driver);
// UPower guesses its type from the interfaces it exposes and sometimes calls it a
// keyboard, so HID++ batteries count too. The headset isn't in UPower: headsetcontrol
// (4.x, in ~/.local/bin) is polled. A level of -1 means off or unread.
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
    property string headsetName: "Headset"
    property int headsetMinutesLeft: -1
    property int headsetMinutesToFull: -1
    // When headsetcontrol last answered (ms since epoch), 0 before the first time
    property real headsetChecked: 0

    function refresh() {
        headset.running = true;
        checkWired();
    }

    onMouseChanged: checkWired()
    function checkWired() {
        if (!mouse?.nativePath) {
            mouseWired = false;
            return;
        }
        wired.command = ["sh", "-c", 'basename "$(dirname "$(readlink -f "/sys/class/power_supply/$1/device")")"', "sh", mouse.nativePath];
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
        command: ["headsetcontrol", "-b", "-o", "json"]
        stdout: StdioCollector {
            onStreamFinished: {
                let d = null;
                try { d = JSON.parse(text).devices?.[0] ?? null; } catch (e) {}
                const b = d?.battery;
                const ok = !!b && (b.status === "BATTERY_AVAILABLE" || b.status === "BATTERY_CHARGING") && b.level >= 0;
                if (d?.device) battery.headsetName = d.device.replace(/^Logitech G /, "Logitech ");
                battery.headsetLevel = ok ? b.level : -1;
                battery.headsetCharging = ok && b.status === "BATTERY_CHARGING";
                battery.headsetMinutesLeft = ok ? (b.time_to_empty_min ?? -1) : -1;
                battery.headsetMinutesToFull = ok ? (b.time_to_full_min ?? -1) : -1;
                battery.headsetChecked = Date.now();
            }
        }
    }
}
