import QtQuick
import qs

// This month, weeks starting on Monday, today highlighted.
Column {
    id: cal
    property date today: new Date()
    readonly property int cell: 32
    spacing: 4

    readonly property var days: {
        const y = today.getFullYear(), m = today.getMonth();
        const first = new Date(y, m, 1);
        const offset = (first.getDay() + 6) % 7;   // Monday = 0
        const out = [];
        for (let i = 0; i < 42; i++) {
            const d = new Date(y, m, 1 - offset + i);
            out.push({
                day: d.getDate(),
                inMonth: d.getMonth() === m,
                isToday: d.getMonth() === m && d.getDate() === today.getDate()
            });
        }
        // Drop the last week when it's entirely next month
        return out[35].inMonth ? out : out.slice(0, 35);
    }

    Row {
        Repeater {
            model: ["M", "T", "W", "T", "F", "S", "S"]
            Text {
                required property string modelData
                width: cal.cell
                horizontalAlignment: Text.AlignHCenter
                text: modelData
                color: Theme.muted
                font.family: Theme.sans
                font.pixelSize: 11
                font.bold: true
            }
        }
    }

    Grid {
        columns: 7
        Repeater {
            model: cal.days
            Item {
                required property var modelData
                width: cal.cell
                height: 28

                Rectangle {
                    anchors.centerIn: parent
                    width: 26
                    height: 26
                    radius: 13
                    color: Theme.accent
                    visible: parent.modelData.isToday
                }
                Text {
                    anchors.centerIn: parent
                    text: parent.modelData.day
                    color: parent.modelData.isToday ? Theme.bg
                        : parent.modelData.inMonth ? Theme.text : Theme.muted
                    font.family: Theme.mono
                    font.pixelSize: 12
                    font.bold: parent.modelData.isToday
                }
            }
        }
    }
}
