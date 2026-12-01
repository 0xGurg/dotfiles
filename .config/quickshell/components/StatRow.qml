import QtQuick
import QtQuick.Layouts
import "../services" as Svc

RowLayout {
    required property string label
    required property string value
    required property string icon
    required property color accentColor

    Layout.fillWidth: true
    spacing: 8

    Text {
        text: icon
        font { family: Svc.Colors.fontFamily; pixelSize: 14 }
        color: accentColor
    }

    Text {
        text: label
        font { family: Svc.Colors.fontFamily; pixelSize: 13 }
        color: Svc.Colors.fgDim
    }

    Item { Layout.fillWidth: true }

    Text {
        text: value
        font { family: Svc.Colors.fontFamily; pixelSize: 13; bold: true }
        color: Svc.Colors.fg
    }

    Rectangle {
        Layout.preferredWidth: 80
        Layout.preferredHeight: 4
        radius: 2
        color: Svc.Colors.bgHighlight

        Rectangle {
            anchors {
                left: parent.left
                top: parent.top
                bottom: parent.bottom
            }
            width: {
                var pct = parseFloat(value)
                return isNaN(pct) ? 0 : Math.min(parent.width * pct / 100, parent.width)
            }
            radius: 2
            color: accentColor
        }
    }
}
