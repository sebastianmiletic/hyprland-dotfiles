import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.UPower
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import qs.modules.ii.bar.weather

Item {
    id: root

    property var screen: root.QsWindow.window?.screen

    readonly property real notchWidth: 280      // generous clear keep-out around the physical notch
    readonly property real outerMargin: 10
    readonly property real notchGap: 20         // extra breathing room so pills never touch the notch
    readonly property real pillGap: 6
    readonly property real topMargin: 8
    readonly property real pillHeight: Appearance.sizes.baseBarHeight - 4   // 48 logical px
    readonly property bool compact: width < 1200
    readonly property bool mediaActive: (MprisController.activePlayer?.trackTitle?.length ?? 0) > 0

    readonly property real notchLeft: Math.round((width - notchWidth) / 2)
    readonly property real notchRight: notchLeft + notchWidth
    readonly property real leftZoneX: outerMargin
    readonly property real leftZoneW: Math.max(0, notchLeft - outerMargin - notchGap)
    readonly property real rightZoneX: notchRight + notchGap
    readonly property real rightZoneW: Math.max(0, width - outerMargin - rightZoneX)

    component Hairline: Rectangle {
        Layout.preferredWidth: 1
        Layout.preferredHeight: 22
        Layout.alignment: Qt.AlignVCenter
        color: Appearance.colors.colOutlineVariant
        opacity: 0.45
    }

    // One floating translucent glass pill. Every logical piece of the bar has
    // its own pill instead of one long opaque strip.
    component GlassPill: Rectangle {
        id: pill
        implicitHeight: root.pillHeight
        radius: root.pillHeight / 2
        // Borderless, very transparent glass pill: no outline, no gradient.
        color: Qt.rgba(0.03, 0.03, 0.04, 0.30)
        border.width: 0
    }

    // ---------- Left of the notch: separate pills ----------
    MouseArea {
        id: leftZone
        x: root.leftZoneX
        y: root.topMargin
        width: root.leftZoneW
        height: root.pillHeight
        acceptedButtons: Qt.LeftButton

        onClicked: GlobalStates.sidebarLeftOpen = !GlobalStates.sidebarLeftOpen

        RowLayout {
            anchors.fill: parent
            spacing: root.pillGap

            // Pill 1: sidebar button + active window
            GlassPill {
                Layout.preferredHeight: root.pillHeight
                Layout.fillWidth: true
                Layout.minimumWidth: 130

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 7
                    anchors.rightMargin: 12
                    spacing: 5

                    LeftSidebarButton {
                        id: leftSidebarButton
                        Layout.alignment: Qt.AlignVCenter
                        colBackground: leftZone.hovered ? Appearance.colors.colLayer1Hover : ColorUtils.transparentize(Appearance.colors.colLayer1Hover, 1)
                    }

                    ActiveWindow {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        Layout.preferredHeight: root.pillHeight
                        visible: !root.compact
                    }
                }
            }

            // Pill 2: workspaces
            GlassPill {
                Layout.preferredHeight: root.pillHeight
                Layout.preferredWidth: workspacesWidget.implicitWidth + 18

                Workspaces {
                    id: workspacesWidget
                    anchors.centerIn: parent
                    width: implicitWidth
                    height: parent.height
                    thicknessOverride: root.pillHeight
                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.RightButton
                        onPressed: event => {
                            if (event.button === Qt.RightButton)
                                GlobalStates.overviewOpen = !GlobalStates.overviewOpen;
                        }
                    }
                }
            }

            // Pill 3: system resources
            GlassPill {
                Layout.preferredHeight: root.pillHeight
                Layout.preferredWidth: resourcesWidget.implicitWidth + 18
                visible: !root.compact

                Resources {
                    id: resourcesWidget
                    anchors.centerIn: parent
                    width: implicitWidth
                    height: parent.height
                    resourceHeightOverride: root.pillHeight
                }
            }
        }
    }

    // ---------- Right of the notch: separate pills ----------
    MouseArea {
        id: rightZone
        x: root.rightZoneX
        y: root.topMargin
        width: root.rightZoneW
        height: root.pillHeight
        acceptedButtons: Qt.LeftButton

        onClicked: {
            if (!root.compact)
                GlobalStates.sidebarRightOpen = !GlobalStates.sidebarRightOpen;
        }

        RowLayout {
            anchors.fill: parent
            spacing: root.pillGap

            // Pill: clock + date
            GlassPill {
                Layout.preferredHeight: root.pillHeight
                Layout.preferredWidth: clockWidget.implicitWidth + 28

                ClockWidget {
                    id: clockWidget
                    anchors.centerIn: parent
                    width: implicitWidth
                    height: root.pillHeight
                    // Hide the date while media is playing so the compact media
                    // pill always fits inside the right zone without overflowing.
                    showDate: !root.compact && !root.mediaActive
                }
            }

            // Pill: media (only when a track is active)
            GlassPill {
                Layout.preferredHeight: root.pillHeight
                Layout.preferredWidth: visible ? mediaWidget.implicitWidth + 18 : 0
                visible: root.mediaActive && !root.compact

                Media {
                    id: mediaWidget
                    anchors.centerIn: parent
                    width: implicitWidth
                    height: root.pillHeight
                }
            }

            // Pill: weather
            GlassPill {
                Layout.preferredHeight: root.pillHeight
                Layout.preferredWidth: weatherWidget.implicitWidth + 24
                visible: Config.options.bar.weather.enable && !root.compact

                WeatherBar {
                    id: weatherWidget
                    anchors.centerIn: parent
                }
            }

            Item { Layout.fillWidth: true; Layout.preferredHeight: 1 }

            // Pill: tray
            GlassPill {
                Layout.preferredHeight: root.pillHeight
                Layout.preferredWidth: sysTrayWidget.implicitWidth + 20
                visible: sysTrayWidget.implicitWidth > 0 && !root.compact

                SysTray {
                    id: sysTrayWidget
                    anchors.centerIn: parent
                    width: implicitWidth
                    height: parent.height
                }
            }

            // Pill: status indicators
            GlassPill {
                Layout.preferredHeight: root.pillHeight
                Layout.preferredWidth: indicatorsRowLayout.implicitWidth + 28

                MouseArea {
                    anchors.fill: parent
                    onClicked: GlobalStates.sidebarRightOpen = !GlobalStates.sidebarRightOpen
                }

                RowLayout {
                    id: indicatorsRowLayout
                    anchors.centerIn: parent
                    spacing: 10

                    MaterialSymbol {
                        Layout.alignment: Qt.AlignVCenter
                        visible: Audio.sink?.audio?.muted ?? false
                        text: "volume_off"
                        iconSize: Appearance.font.pixelSize.larger
                        color: Appearance.colors.colOnLayer0
                    }
                    MaterialSymbol {
                        Layout.alignment: Qt.AlignVCenter
                        visible: Audio.source?.audio?.muted ?? false
                        text: "mic_off"
                        iconSize: Appearance.font.pixelSize.larger
                        color: Appearance.colors.colOnLayer0
                    }
                    BatteryIndicator {
                        Layout.alignment: Qt.AlignVCenter
                        visible: Battery.available
                    }
                    HyprlandXkbIndicator {
                        Layout.alignment: Qt.AlignVCenter
                        color: Appearance.colors.colOnLayer0
                    }
                    MaterialSymbol {
                        Layout.alignment: Qt.AlignVCenter
                        visible: Notifications.silent || Notifications.unread > 0
                        text: Notifications.silent ? "notifications_off" : "notifications"
                        iconSize: Appearance.font.pixelSize.larger
                        color: Appearance.colors.colOnLayer0
                    }
                    MaterialSymbol {
                        Layout.alignment: Qt.AlignVCenter
                        text: Network.materialSymbol
                        iconSize: Appearance.font.pixelSize.larger
                        color: Appearance.colors.colOnLayer0
                    }
                    MaterialSymbol {
                        Layout.alignment: Qt.AlignVCenter
                        visible: BluetoothStatus.available
                        text: BluetoothStatus.connected ? "bluetooth_connected" : BluetoothStatus.enabled ? "bluetooth" : "bluetooth_disabled"
                        iconSize: Appearance.font.pixelSize.larger
                        color: Appearance.colors.colOnLayer0
                    }
                }
            }
        }
    }
}
