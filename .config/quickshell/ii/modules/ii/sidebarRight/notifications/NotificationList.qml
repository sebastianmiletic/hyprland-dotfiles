pragma ComponentBehavior: Bound

import qs.modules.common
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    spacing: 10

    RowLayout {
        Layout.fillWidth: true
        spacing: 10

        Rectangle {
            implicitWidth: 38
            implicitHeight: 38
            radius: 13
            color: Appearance.colors.colPrimaryContainer
            MaterialSymbol {
                anchors.centerIn: parent
                text: "notifications"
                iconSize: 21
                color: Appearance.colors.colOnPrimaryContainer
            }
        }
        StyledText {
            Layout.fillWidth: true
            text: Translation.tr("Notifications")
            color: Appearance.colors.colOnLayer1
            font.pixelSize: Appearance.font.pixelSize.large
            font.weight: Font.DemiBold
        }
        ActionButton {
            symbol: Notifications.silent ? "notifications_off" : "notifications_paused"
            actionLabel: Notifications.silent ? Translation.tr("Resume notifications") : Translation.tr("Do not disturb")
            isActiveToggle: Notifications.silent
            onClicked: Notifications.silent = !Notifications.silent
        }
        ActionButton {
            symbol: "delete_sweep"
            actionLabel: Translation.tr("Clear all")
            enabled: Notifications.list.length > 0
            onClicked: Notifications.discardAllNotifications()
        }
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 1
        color: Appearance.colors.colLayer0Border
    }

    Item {
        Layout.fillWidth: true
        Layout.fillHeight: true
        NotificationListView {
            anchors.fill: parent
            clip: true
            popup: false
        }
        ColumnLayout {
            anchors.centerIn: parent
            visible: Notifications.list.length === 0
            spacing: 6
            MaterialSymbol {
                Layout.alignment: Qt.AlignHCenter
                text: "notifications_none"
                iconSize: 34
                color: Appearance.colors.colSubtext
            }
            StyledText {
                Layout.alignment: Qt.AlignHCenter
                text: Translation.tr("No notifications")
                font.weight: Font.DemiBold
                color: Appearance.colors.colOnLayer1
            }
        }
    }

    component ActionButton: RippleButton {
        id: button
        required property string symbol
        required property string actionLabel
        property bool isActiveToggle: false
        implicitWidth: 34
        implicitHeight: 34
        buttonRadius: 17
        opacity: enabled ? 1 : 0.4
        Accessible.name: actionLabel
        contentItem: MaterialSymbol {
            anchors.centerIn: parent
            text: button.symbol
            iconSize: 19
            color: button.isActiveToggle ? Appearance.colors.colPrimary : Appearance.colors.colOnLayer1
        }
        StyledToolTip { text: button.actionLabel }
    }
}
