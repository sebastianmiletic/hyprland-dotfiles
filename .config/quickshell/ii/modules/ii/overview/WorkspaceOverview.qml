import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import Quickshell.Hyprland
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets

// macOS-style Mission Control: 4-finger swipe up opens the desktop/workspace
// strip where windows can be dragged between desktops and clicked to focus.
Scope {
    id: root

    PanelWindow {
        id: panelWindow
        readonly property bool showing: GlobalStates.workspaceOverviewOpen
        property real progress: showing ? 1 : 0
        Behavior on progress {
            NumberAnimation {
                duration: panelWindow.showing ? 220 : 150
                easing.type: Easing.OutCubic
            }
        }
        visible: showing || progress > 0
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "quickshell:workspaceOverview"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: GlobalStates.workspaceOverviewOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
        color: "transparent"

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        mask: Region {
            item: GlobalStates.workspaceOverviewOpen ? contentArea : null
        }

        Connections {
            target: GlobalStates
            function onWorkspaceOverviewOpenChanged() {
                if (GlobalStates.workspaceOverviewOpen) {
                    GlobalStates.overviewOpen = false;
                    GlobalFocusGrab.addDismissable(panelWindow);
                } else {
                    GlobalFocusGrab.removeDismissable(panelWindow);
                }
            }
        }

        Connections {
            target: GlobalFocusGrab
            function onDismissed() {
                GlobalStates.workspaceOverviewOpen = false;
            }
        }

        Component.onDestruction: {
            GlobalFocusGrab.removeDismissable(panelWindow);
        }

        Keys.onEscapePressed: GlobalStates.workspaceOverviewOpen = false

        // Soft dark glass veil behind the desktop strip (blurred by Hyprland).
        Rectangle {
            anchors.fill: parent
            opacity: panelWindow.progress
            color: Qt.rgba(0.02, 0.02, 0.03, 0.58)
        }

        MouseArea {
            anchors.fill: parent
            onClicked: GlobalStates.workspaceOverviewOpen = false
        }

        Item {
            id: contentArea
            anchors.centerIn: parent
            anchors.verticalCenterOffset: 24 * (1 - panelWindow.progress)
            opacity: panelWindow.progress
            enabled: panelWindow.showing
            width: workspaceWidget.implicitWidth
            height: workspaceWidget.implicitHeight

            OverviewWidget {
                id: workspaceWidget
                singleRow: true
                anchors.centerIn: parent
                screen: panelWindow.screen
            }
        }
    }

    GlobalShortcut {
        name: "workspaceOverviewToggle"
        description: "Toggle Mission Control workspace overview"
        onPressed: GlobalStates.workspaceOverviewOpen = !GlobalStates.workspaceOverviewOpen
    }

    GlobalShortcut {
        name: "workspaceOverviewClose"
        description: "Close Mission Control workspace overview"
        onPressed: GlobalStates.workspaceOverviewOpen = false
    }

    IpcHandler {
        target: "workspaceOverview"

        function toggle(): void {
            GlobalStates.workspaceOverviewOpen = !GlobalStates.workspaceOverviewOpen;
        }
        function open(): void {
            GlobalStates.workspaceOverviewOpen = true;
        }
        function close(): void {
            GlobalStates.workspaceOverviewOpen = false;
        }
    }
}
