pragma Singleton
import QtQuick
import Quickshell.Services.SystemTray as QsTray

Item {
    id: root

    readonly property var items: QsTray.SystemTray.items
    readonly property int count: items.length
    readonly property bool available: count > 0
}
