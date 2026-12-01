pragma Singleton
import QtQuick

QtObject {
    id: root

    property bool barOpen: true
    property bool sidePanelOpen: false
    property bool superHeld: false

    function toggleSidePanel() {
        sidePanelOpen = !sidePanelOpen
    }

    function showSidePanel() {
        sidePanelOpen = true
    }

    function hideSidePanel() {
        sidePanelOpen = false
    }

    function toggleBar() {
        barOpen = !barOpen
    }
}
