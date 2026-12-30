import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland

LazyLoader {
    id: root

    property Item hoverTarget
    default property Item contentItem
    property real popupBackgroundMargin: 0
    property color popupBackgroundColor: Appearance.m3colors.m3surfaceContainer
    property color popupBorderColor: Appearance.colors.colLayer0Border
    property real popupRadius: Appearance.rounding.small
    property bool popupShadow: true
    property bool centerOnScreen: false

    active: hoverTarget && hoverTarget.containsMouse

    component: PanelWindow {
        id: popupWindow
        color: "transparent"

        anchors.left: !Config.options.bar.vertical || (Config.options.bar.vertical && !Config.options.bar.bottom)
        anchors.right: Config.options.bar.vertical && Config.options.bar.bottom
        anchors.top: Config.options.bar.vertical || (!Config.options.bar.vertical && !Config.options.bar.bottom)
        anchors.bottom: !Config.options.bar.vertical && Config.options.bar.bottom

        implicitWidth: popupBackground.implicitWidth + Appearance.sizes.elevationMargin * 2 + root.popupBackgroundMargin
        implicitHeight: popupBackground.implicitHeight + Appearance.sizes.elevationMargin * 2 + root.popupBackgroundMargin

        mask: Region {
            item: popupBackground
        }

        exclusionMode: ExclusionMode.Ignore
        exclusiveZone: 0
        margins {
            left: {
                if (!Config.options.bar.vertical) {
                    if (root.centerOnScreen && popupWindow.screen) {
                        return Math.max(0, Math.round((popupWindow.screen.width - popupWindow.implicitWidth) / 2));
                    }
                    return root.QsWindow?.mapFromItem(
                        root.hoverTarget, 
                        (root.hoverTarget.width - popupBackground.implicitWidth) / 2, 0
                    ).x;
                }
                return Appearance.sizes.verticalBarWidth
            }
            top: {
                if (!Config.options.bar.vertical) return Appearance.sizes.barHeight;
                return root.QsWindow?.mapFromItem(
                    root.hoverTarget, 
                    (root.hoverTarget.height - popupBackground.implicitHeight) / 2, 0
                ).y;
            }
            right: Appearance.sizes.verticalBarWidth
            bottom: Appearance.sizes.barHeight
        }
        WlrLayershell.namespace: "quickshell:popup"
        WlrLayershell.layer: WlrLayer.Overlay

        Loader {
            active: root.popupShadow
            anchors.fill: popupBackground
            sourceComponent: StyledRectangularShadow {
                target: popupBackground
                anchors.fill: undefined
            }
        }

        Rectangle {
            id: popupBackground
            readonly property real margin: 10
            anchors {
                fill: parent
                leftMargin: Appearance.sizes.elevationMargin + root.popupBackgroundMargin * (!popupWindow.anchors.left)
                rightMargin: Appearance.sizes.elevationMargin + root.popupBackgroundMargin * (!popupWindow.anchors.right)
                topMargin: Appearance.sizes.elevationMargin + root.popupBackgroundMargin * (!popupWindow.anchors.top)
                bottomMargin: Appearance.sizes.elevationMargin + root.popupBackgroundMargin * (!popupWindow.anchors.bottom)
            }
            implicitWidth: root.contentItem.implicitWidth + margin * 2
            implicitHeight: root.contentItem.implicitHeight + margin * 2
            color: root.popupBackgroundColor
            radius: root.popupRadius
            children: [root.contentItem]

            // Keep the popup content centred inside the glass background with
            // equal padding on all sides instead of touching the left/top edge.
            Binding {
                target: root.contentItem
                property: "x"
                value: popupBackground.margin
                when: root.contentItem !== null && root.contentItem !== undefined
            }
            Binding {
                target: root.contentItem
                property: "y"
                value: popupBackground.margin
                when: root.contentItem !== null && root.contentItem !== undefined
            }

            border.width: root.popupBorderColor.a > 0 ? 1 : 0
            border.color: root.popupBorderColor
        }
    }
}
