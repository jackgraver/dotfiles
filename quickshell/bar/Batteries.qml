import QtQuick
import qs.services

// Mouse and headset charge (services/Battery.qml). Click for a panel with each
// device's name, a level and what's known about time left; opening it re-reads the
// headset. A device that can't be read shows greyed out.
Pill {
    id: bat
    required property var barWindow

    active: barWindow.popup === "batteries"
    onActiveChanged: if (active) Battery.refresh()
    onClicked: m => { if (m.button === Qt.LeftButton) barWindow.toggle("batteries"); }

    function duration(min) {
        if (min < 60) return min + " min";
        const h = Math.round(min / 60);
        return "about " + h + (h === 1 ? " hour" : " hours");
    }

    BatteryFace {}

    readonly property alias popup: panel
    function state() {
        return Object.assign(panel.state(), {
            pillShown: visible,
            mouse: { level: Battery.mouseLevel, charging: Battery.mouseCharging, wired: Battery.mouseWired, name: Battery.mouseName },
            headset: { level: Battery.headsetLevel, charging: Battery.headsetCharging, unreadable: Battery.headsetUnreadable, name: Battery.headsetName,
                       minutesLeft: Battery.headsetMinutesLeft }
        });
    }
    BarPanel {
        id: panel
        pill: bat
        face: Component { BatteryFace {} }
        barWindow: bat.barWindow
        open: bat.active
        onDismissed: bat.barWindow.close("batteries")

        Column {
            width: 260
            spacing: 8

            SectionLabel { text: "Batteries" }

            BatteryRow {
                width: parent.width
                visible: Battery.mouse !== null
                glyph: Battery.mouseGlyph
                name: Battery.mouseName
                level: Battery.mouseLevel
                charging: Battery.mouseCharging
                status: Battery.mouseWired ? "Plugged in, charging"
                      : Battery.mouseCharging ? "Charging"
                      : Battery.mouseFull ? "Fully charged"
                      : Battery.note(Battery.mouseLevel, false)
            }

            Item { width: 1; height: 4 }

            BatteryRow {
                width: parent.width
                glyph: Battery.headsetGlyph
                name: Battery.headsetName
                level: Battery.headsetLevel
                charging: Battery.headsetCharging
                status: {
                    if (Battery.headsetChecked === 0) return "Checking…";
                    if (Battery.headsetUnreadable) return "Can't read battery";
                    if (Battery.headsetLevel < 0) return "Off or out of range";
                    const parts = [];
                    if (Battery.headsetCharging)
                        parts.push(Battery.headsetMinutesToFull > 0 ? "Charging, full in " + bat.duration(Battery.headsetMinutesToFull) : "Charging");
                    else {
                        const low = Battery.note(Battery.headsetLevel, false);
                        if (low) parts.push(low);
                        if (Battery.headsetMinutesLeft > 0) parts.push(bat.duration(Battery.headsetMinutesLeft) + " left");
                    }
                    const s = parts.join(" · ");
                    return s.charAt(0).toUpperCase() + s.slice(1);
                }
            }
        }
    }
}
