pragma Singleton
import QtQuick
import Quickshell

Item {
    id: root

    property int unreadCount: 0
    property bool silent: false

    function refresh() {
        try {
            silent = Notifications.dnd || false
            var pending = Notifications.pending
            if (pending && pending.length !== undefined) {
                unreadCount = pending.length
            }
        } catch (e) {}
    }

    Timer {
        interval: 5000
        running: true
        repeat: true
        onTriggered: refresh()
    }

    readonly property string icon: silent ? " " : unreadCount > 0 ? " " : " "

    Component.onCompleted: refresh()
}
