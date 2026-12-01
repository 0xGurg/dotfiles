import QtQuick
import Quickshell
import "components"
import "services" as Svc

ShellRoot {
    // Top bar per screen
    Variants {
        model: Quickshell.screens

        TopBar {
            required property var modelData
            screen: modelData
        }
    }

    // Side panel — only primary screen
    Variants {
        model: Quickshell.screens

        SidePanel {
            required property var modelData
            visible: Svc.GlobalStates.sidePanelOpen
            screen: modelData
        }
    }
}
