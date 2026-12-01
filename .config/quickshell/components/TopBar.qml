import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import "../services" as Svc

PanelWindow {
    id: topBar

    anchors {
        top: true
        left: true
        right: true
    }

    implicitHeight: 36
    color: Svc.Colors.bg
    WlrLayershell.namespace: "quickshell:bar"

    // App class → Nerd Font icon mapping
    function iconForApp(appClass) {
        var c = (appClass || "").toLowerCase()
        if (c.indexOf("ghostty") >= 0 || c.indexOf("kitty") >= 0 || c.indexOf("alacritty") >= 0 || c.indexOf("terminal") >= 0 || c.indexOf("wezterm") >= 0) return " "
        if (c.indexOf("brave") >= 0 || c.indexOf("firefox") >= 0 || c.indexOf("chromium") >= 0 || c.indexOf("google-chrome") >= 0 || c.indexOf("zen") >= 0) return " "
        if (c.indexOf("nautilus") >= 0 || c.indexOf("thunar") >= 0 || c.indexOf("dolphin") >= 0 || c.indexOf("files") >= 0) return " "
        if (c.indexOf("code") >= 0 || c.indexOf("codium") >= 0 || c.indexOf("zed") >= 0 || c.indexOf("nvim") >= 0 || c.indexOf("neovide") >= 0) return " "
        if (c.indexOf("discord") >= 0 || c.indexOf("vesktop") >= 0) return "󰙯 "
        if (c.indexOf("spotify") >= 0) return " "
        if (c.indexOf("steam") >= 0) return " "
        if (c.indexOf("obsidian") >= 0) return "󰓩 "
        if (c.indexOf("obs") >= 0) return "󰑋 "
        if (c.indexOf("slack") >= 0) return " "
        if (c.indexOf("telegram") >= 0) return " "
        if (c.indexOf("signal") >= 0) return "󰭹 "
        if (c.indexOf("thunderbird") >= 0 || c.indexOf("mail") >= 0 || c.indexOf("geary") >= 0) return "󰇮 "
        return ""
    }

    function appsForWorkspace(ws) {
        if (!ws) return []
        var toplevels = ws.toplevels
        if (!toplevels) return []
        // Handle both ListModel (count/get) and Array (length/[])
        var count = toplevels.count !== undefined ? toplevels.count : (toplevels.length || 0)
        if (count === 0) return []
        var apps = []
        var seen = {}
        for (var i = 0; i < count; i++) {
            var w = toplevels.get ? toplevels.get(i) : toplevels[i]
            if (!w) continue
            var cls = (w.appId || w.class || "").toLowerCase()
            if (cls && !seen[cls]) {
                seen[cls] = true
                var icon = iconForApp(cls)
                if (icon) apps.push(icon)
            }
        }
        return apps
    }

    // ── Border bottom ────────────────────────────────────────────────
    Rectangle {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: 1
        color: Svc.Colors.border
    }

    RowLayout {
        anchors.fill: parent
        anchors { leftMargin: 10; rightMargin: 10 }
        spacing: 6

        // ── Workspaces ───────────────────────────────────────────────
        RowLayout {
            spacing: 4
            Layout.alignment: Qt.AlignVCenter

            Repeater {
                model: 10

                Rectangle {
                    property int wsNum: index + 1
                    property var ws: {
                        var values = Hyprland.workspaces.values
                        for (var i = 0; i < values.length; i++)
                            if (values[i].id === wsNum) return values[i]
                        return null
                    }
                    property bool isActive: {
                        var fw = Hyprland.focusedWorkspace
                        return fw && fw.id === wsNum
                    }
                    property bool isOccupied: ws !== null && !isActive
                    property var appIcons: topBar.appsForWorkspace(ws)

                    Layout.preferredWidth: isActive ? 42 : (isOccupied ? 38 : 30)
                    Layout.preferredHeight: 26
                    radius: 6
                    color: isActive ? Svc.Colors.wsActive
                           : isOccupied ? Svc.Colors.wsOccupied
                           : "transparent"

                    Behavior on Layout.preferredWidth { NumberAnimation { duration: 200 } }

                    Rectangle {
                        visible: isActive
                        anchors {
                            bottom: parent.bottom
                            horizontalCenter: parent.horizontalCenter
                            bottomMargin: -3
                        }
                        width: 18
                        height: 2
                        radius: 1
                        color: Svc.Colors.wsActive
                    }

                    // Show app icons when occupied, number when empty/active
                    Text {
                        anchors.centerIn: parent
                        text: appIcons.length > 0 ? appIcons[0] : wsNum
                        font.family: Svc.Colors.fontFamily
                        font.pixelSize: isActive || appIcons.length > 0 ? 13 : 12
                        font.bold: isActive
                        color: isActive ? Svc.Colors.surface
                               : isOccupied ? Svc.Colors.bg
                               : Svc.Colors.fgMuted
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Hyprland.dispatch("workspace " + wsNum)
                    }
                }
            }
        }

        // ── Brightness scroll zone ─────────────────────────────────
        Rectangle {
            Layout.alignment: Qt.AlignVCenter
            Layout.preferredWidth: brScrollIcon.visible ? 16 : 8
            Layout.fillHeight: true
            radius: 4
            color: brMa.containsMouse ? Svc.Colors.bgHighlight : Svc.Colors.bg

            Text {
                id: brScrollIcon
                anchors.centerIn: parent
                visible: brMa.containsMouse
                text: "󰃠 "
                font.family: Svc.Colors.fontFamily
                font.pixelSize: 10
                color: Svc.Colors.fgMuted
            }

            MouseArea {
                id: brMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.SplitHCursor
                onWheel: {
                    if (wheel.angleDelta.y > 0) Svc.Brightness.incrementBrightness()
                    else if (wheel.angleDelta.y < 0) Svc.Brightness.decrementBrightness()
                }
            }
        }

        // ── Center: Window Title ─────────────────────────────────────
        Text {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            horizontalAlignment: Text.AlignHCenter
            visible: text !== ""
            text: {
                var fw = Hyprland.focusedWorkspace
                if (!fw || !fw.lastWindowTitle) return ""
                return fw.lastWindowTitle.length > 60
                    ? fw.lastWindowTitle.substring(0, 57) + "..."
                    : fw.lastWindowTitle
            }
            font.family: Svc.Colors.fontFamily
            font.pixelSize: 12
            color: Svc.Colors.fgDim
            elide: Text.ElideRight
            Layout.maximumWidth: 500
        }

        // ── Right: Media | Notifications | Network | Volume | Clock ──
        RowLayout {
            visible: Svc.Mpris.active
            spacing: 4

            Text {
                text: Svc.Mpris.icon
                font.family: Svc.Colors.fontFamily
                font.pixelSize: 13
                color: Svc.Colors.green
            }
            Text {
                text: Svc.Mpris.label
                font.family: Svc.Colors.fontFamily
                font.pixelSize: 11
                color: Svc.Colors.fgDim
                elide: Text.ElideRight
                Layout.maximumWidth: 180
            }
        }

        // Notification bell (click = toggle sidebar)
        Rectangle {
            Layout.alignment: Qt.AlignVCenter
            radius: 6
            implicitWidth: notifIcon.implicitWidth + 12
            implicitHeight: notifIcon.implicitHeight + 6
            color: notifMa.containsMouse ? Svc.Colors.bgHighlight : "transparent"

            Text {
                id: notifIcon
                anchors.centerIn: parent
                text: Svc.Notifications.icon
                font.family: Svc.Colors.fontFamily
                font.pixelSize: 14
                color: Svc.Notifications.silent ? Svc.Colors.fgMuted
                       : Svc.Notifications.unreadCount > 0 ? Svc.Colors.yellow : Svc.Colors.fgDim
            }

            MouseArea {
                id: notifMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Svc.GlobalStates.toggleSidePanel()
            }
        }

        Text {
            text: Svc.Network.icon
            font.family: Svc.Colors.fontFamily
            font.pixelSize: 16
            color: Svc.Network.connected ? Svc.Colors.fgDim : Svc.Colors.fgMuted
        }

        // Volume (click = toggle mute)
        Rectangle {
            Layout.alignment: Qt.AlignVCenter
            radius: 6
            implicitWidth: volLabel.implicitWidth + volIcon.implicitWidth + 16
            implicitHeight: volLabel.implicitHeight + 6
            color: volMa.containsMouse ? Svc.Colors.bgHighlight : "transparent"

            RowLayout {
                anchors.centerIn: parent
                spacing: 2

                Text {
                    id: volIcon
                    text: Svc.Audio.icon
                    font.family: Svc.Colors.fontFamily
                    font.pixelSize: 14
                    color: Svc.Audio.muted ? Svc.Colors.red : Svc.Colors.fgDim
                }
                Text {
                    id: volLabel
                    text: Svc.Audio.label
                    font.family: Svc.Colors.fontFamily
                    font.pixelSize: 11
                    color: Svc.Audio.muted ? Svc.Colors.red : Svc.Colors.fgDim
                }
            }

            MouseArea {
                id: volMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    Svc.GlobalStates.toggleSidePanel()
                }
            }
        }

        // Clock (click = toggle sidebar)
        Rectangle {
            Layout.alignment: Qt.AlignVCenter
            radius: 6
            implicitWidth: clockText.implicitWidth + 12
            implicitHeight: clockText.implicitHeight + 6
            color: clockMa.containsMouse ? Svc.Colors.bgHighlight : "transparent"

            Text {
                id: clockText
                anchors.centerIn: parent
                text: Svc.DateTime._time
                font.family: Svc.Colors.fontFamily
                font.pixelSize: 13
                font.bold: true
                color: Svc.Colors.fg
            }

            MouseArea {
                id: clockMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Svc.GlobalStates.toggleSidePanel()
            }
        }

        // ── Volume scroll zone ─────────────────────────────────────
        Rectangle {
            Layout.alignment: Qt.AlignVCenter
            Layout.preferredWidth: volScrollIcon.visible ? 16 : 8
            Layout.fillHeight: true
            radius: 4
            color: volScrollMa.containsMouse ? Svc.Colors.bgHighlight : Svc.Colors.bg

            Text {
                id: volScrollIcon
                anchors.centerIn: parent
                visible: volScrollMa.containsMouse
                text: " "
                font.family: Svc.Colors.fontFamily
                font.pixelSize: 10
                color: Svc.Colors.fgMuted
            }

            MouseArea {
                id: volScrollMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.SplitHCursor
                onWheel: {
                    if (wheel.angleDelta.y > 0) Svc.Audio.incrementVolume()
                    else if (wheel.angleDelta.y < 0) Svc.Audio.decrementVolume()
                }
            }
        }
    }
}
