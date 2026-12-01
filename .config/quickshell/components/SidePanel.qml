import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../services" as Svc

PanelWindow {
  id: sidePanel

  anchors {
    right: true
    top: true
    bottom: true
  }

  implicitWidth: 340
  color: Svc.Colors.bg
  WlrLayershell.namespace: "quickshell:sidebar"

    // Border at left edge
    Rectangle {
        anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
        width: 1
        color: Svc.Colors.border
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 20
        spacing: 18

        // Header: Clock + Date
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            Text {
                id: panelClock
                Layout.alignment: Qt.AlignHCenter
                font {
                    family: Svc.Colors.fontFamily
                    pixelSize: 42
                    bold: true
                }
                color: Svc.Colors.fg

                Timer {
                    interval: 1000
                    running: true
                    repeat: true
                    onTriggered: panelClock.text = Qt.formatDateTime(new Date(), "HH:mm")
                }
                Component.onCompleted: panelClock.text = Qt.formatDateTime(new Date(), "HH:mm")
            }

            Text {
                id: panelDate
                Layout.alignment: Qt.AlignHCenter
                font {
                    family: Svc.Colors.fontFamily
                    pixelSize: 14
                }
                color: Svc.Colors.fgDim
                text: Qt.formatDateTime(new Date(), "dddd, MMMM d")
            }
        }

        // Divider
        Rectangle {
            Layout.fillWidth: true
            height: 1
            color: Svc.Colors.border
        }

        // System Stats
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 12

            Text {
                text: "System"
                font {
                    family: Svc.Colors.fontFamily
                    pixelSize: 11
                    bold: true
                }
                color: Svc.Colors.fgMuted
            }

            StatRow {
                label: "CPU"
                value: cpuUsage
                icon: " "
                accentColor: Svc.Colors.blue
            }

            StatRow {
                label: "RAM"
                value: memUsage
                icon: " "
                accentColor: Svc.Colors.cyan
            }
        }

        // Divider
        Rectangle {
            Layout.fillWidth: true
            height: 1
            color: Svc.Colors.border
        }

        // Quick Launchers
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
                text: "Quick Launch"
                font {
                    family: Svc.Colors.fontFamily
                    pixelSize: 11
                    bold: true
                }
                color: Svc.Colors.fgMuted
            }

            QuickLaunch {
                label: "Terminal"
                icon: " "
                command: "ghostty"
            }

            QuickLaunch {
                label: "Browser"
                icon: " "
                command: "brave"
            }

            QuickLaunch {
                label: "Files"
                icon: " "
                command: "nautilus"
            }

            QuickLaunch {
                label: "Launcher"
                icon: " "
                command: "hyprlauncher"
            }
        }

        // Spacer
        Item { Layout.fillHeight: true }
    }

    // System stat properties
    property string cpuUsage: "--%"
    property string memUsage: "--%"

    // CPU usage via /proc/stat
    Process {
        id: cpuProc
        command: ["grep", "cpu ", "/proc/stat"]

        stdout: SplitParser {
            onRead: data => {
                var parts = data.trim().split(/\s+/)
                if (parts.length >= 5) {
                    var user = parseInt(parts[1])
                    var nice = parseInt(parts[2])
                    var system = parseInt(parts[3])
                    var idle = parseInt(parts[4])
                    var total = user + nice + system + idle
                    if (total > 0) {
                        sidePanel.cpuUsage = Math.round(100 * (user + nice + system) / total) + "%"
                    }
                }
            }
        }
    }

    // Memory usage via /proc/meminfo
    Process {
        id: memProc
        command: ["grep", "-E", "^(MemTotal|MemAvailable):", "/proc/meminfo"]

        stdout: SplitParser {
            property int _memTotal: 0
            property int _memAvail: 0

            onRead: data => {
                var m = data.match(/(\d+)/)
                if (!m) return
                if (data.indexOf("MemTotal") >= 0) _memTotal = parseInt(m[1])
                else if (data.indexOf("MemAvailable") >= 0) _memAvail = parseInt(m[1])
                if (_memTotal > 0 && _memAvail > 0) {
                    sidePanel.memUsage = Math.round(100 * (_memTotal - _memAvail) / _memTotal) + "%"
                }
            }
        }
    }

    Timer {
        interval: 3000
        running: true
        repeat: true
        onTriggered: {
            // Restart processes if they stopped
            if (!cpuProc.running) cpuProc.running = true
            if (!memProc.running) memProc.running = true
        }
    }
}
