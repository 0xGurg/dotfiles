import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import "../services" as Svc

Rectangle {
    id: root
    required property string label
    required property string icon
    required property string command

    Layout.fillWidth: true
    height: 36
    radius: 6
    color: mouseArea.containsMouse ? Svc.Colors.bgHighlight : "transparent"

    RowLayout {
        anchors.fill: parent
        anchors { leftMargin: 12; rightMargin: 12 }
        spacing: 10

        Text {
            text: icon
            font { family: Svc.Colors.fontFamily; pixelSize: 15 }
            color: Svc.Colors.fgDim
        }

        Text {
            text: label
            font { family: Svc.Colors.fontFamily; pixelSize: 13 }
            color: Svc.Colors.fg
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: launcherProc.running = true
    }

    Process {
        id: launcherProc
        command: ["sh", "-c", root.command + " &"]
        running: false
    }
}
