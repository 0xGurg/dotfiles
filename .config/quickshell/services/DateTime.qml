pragma Singleton
import QtQuick

Item {
    id: root

    property string _time: Qt.formatDateTime(new Date(), "HH:mm")

    function date() { return Qt.formatDateTime(new Date(), "dddd, MMMM d") }
    function dateShort() { return Qt.formatDateTime(new Date(), "ddd M/d") }

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: {
            root._time = Qt.formatDateTime(new Date(), "HH:mm")
        }
    }
}
