pragma Singleton
import QtQuick
import Quickshell.Networking

Item {
    id: root

    property bool connected: false
    property bool isWifi: false
    property bool isEthernet: false
    property int signalStrength: 0
    property string ssid: ""
    property string icon: "󰤭 "

    function refresh() {
        var active = null
        try {
            for (var i = 0; i < Networking.connections.length; i++) {
                var d = Networking.connections[i]
                if (d.active && (d.type === "802-11-wireless" || d.type === "802-3-ethernet")) {
                    active = d
                    break
                }
            }
        } catch (e) {}

        if (active) {
            root.connected = true
            root.isWifi = active.type === "802-11-wireless"
            root.isEthernet = active.type === "802-3-ethernet"
            root.signalStrength = Math.round(active.strength || 0)
            root.ssid = active.id || ""
            root.icon = root.isEthernet ? "󰈀 " : root.signalStrength >= 75 ? "󰤨 " : root.signalStrength >= 50 ? "󰤥 " : root.signalStrength >= 25 ? "󰤢 " : "󰤟 "
        } else {
            root.connected = false; root.isWifi = false; root.isEthernet = false
            root.signalStrength = 0; root.ssid = ""; root.icon = "󰤭 "
        }
    }

    Timer {
        interval: 5000
        running: true
        repeat: true
        onTriggered: refresh()
    }

    Component.onCompleted: refresh()
}
