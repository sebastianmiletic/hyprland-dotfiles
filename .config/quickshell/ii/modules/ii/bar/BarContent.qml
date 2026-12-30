import QtQuick
import Quickshell
import qs.modules.common

Item {
    id: root
    readonly property var screen: root.QsWindow.window?.screen
    readonly property bool hasNotch: String(root.screen?.name ?? "") === "eDP-1"

    Loader {
        anchors.fill: parent
        sourceComponent: root.hasNotch ? notchBar : standardBar
    }

    Component { id: notchBar; NotchBarContent {} }
    Component { id: standardBar; BarContentStandard {} }
}
