pragma Singleton
import QtQuick
import Quickshell.Io

Item {
    id: root

    property bool available: false
    property int percentage: 100

    readonly property string icon: percentage >= 75 ? "󰃠 " : percentage >= 40 ? "󰃟 " : "󰃞 "

    function incrementBrightness() {
        if (!available) return
        var pct = Math.min(100, percentage + 5)
        root.percentage = pct
        var p = new Process()
        p.command = ["brightnessctl", "set", pct + "%"]
        p.running = true
    }

    function decrementBrightness() {
        if (!available) return
        var pct = Math.max(0, percentage - 5)
        root.percentage = pct
        var p = new Process()
        p.command = ["brightnessctl", "set", pct + "%"]
        p.running = true
    }

    // Poll current brightness via brightnessctl (declarative Process)
    Process {
        id: checkProc
        command: ["brightnessctl", "m"]
        running: false

        stdout: SplitParser {
            onRead: data => {
                var match = data.match(/(\d+)%/)
                if (match) {
                    root.available = true
                    root.percentage = Math.max(0, Math.min(100, parseInt(match[1])))
                }
            }
        }
    }

    Timer {
        interval: 3000
        running: true
        repeat: true
        onTriggered: {
            if (!checkProc.running) checkProc.running = true
        }
    }
}
