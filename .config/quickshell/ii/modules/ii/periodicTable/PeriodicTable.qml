pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import qs
import qs.services
import qs.modules.common

Scope {
    id: root

    function close() {
        GlobalStates.periodicTableOpen = false;
        GlobalStates.periodicTableFocus = 0;
    }

    IpcHandler {
        target: "periodic"
        function open(number: int) {
            GlobalStates.periodicTableFocus = (number >= 1 && number <= 118) ? number : 0;
            GlobalStates.periodicTableOpen = true;
        }
        function close() {
            root.close();
        }
    }

    Loader {
        active: GlobalStates.periodicTableOpen

        sourceComponent: Variants {
            model: Quickshell.screens

            delegate: PanelWindow {
                id: panelWindow
                required property var modelData
                screen: modelData

                anchors {
                    top: true
                    left: true
                    right: true
                    bottom: true
                }

                color: "transparent"
                exclusionMode: ExclusionMode.Ignore
                WlrLayershell.namespace: "quickshell:periodicTable"
                WlrLayershell.layer: WlrLayer.Overlay
                WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

                PeriodicTableContent {
                    anchors.fill: parent
                    onCloseRequested: root.close()
                }
            }
        }
    }
}
