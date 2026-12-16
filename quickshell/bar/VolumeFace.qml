import QtQuick
import qs
import qs.components

// What the volume pill shows: icon and level
Row {
    id: face
    property real level
    property bool muted

    spacing: 7

    Icon {
        text: face.muted ? "" : (face.level < 0.01 ? "" : (face.level < 0.5 ? "" : ""))
        color: face.muted ? Theme.alert : Theme.text
        width: 16
    }
    Text {
        text: face.muted ? "muted" : Math.round(face.level * 100) + "%"
        color: face.muted ? Theme.alert : Theme.text
        font.family: Theme.mono
        font.pixelSize: 12
    }
}
