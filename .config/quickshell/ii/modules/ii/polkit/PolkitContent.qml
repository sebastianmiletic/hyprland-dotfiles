import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.widgets

Item {
    id: root
    anchors.fill: parent

    readonly property bool usePasswordChars: !PolkitService.flow?.responseVisible ?? true
    readonly property string supplementary: (PolkitService.flow?.supplementaryMessage ?? "").trim()
    readonly property bool supplementaryIsError: PolkitService.flow?.supplementaryIsError ?? false
    readonly property string statusMessage: supplementary.length > 0 ? supplementary : localError
    readonly property bool statusIsError: supplementary.length > 0 ? supplementaryIsError : localError.length > 0
    readonly property bool statusIsFingerprint: /finger|fingerprint|touch|biometric/i.test(statusMessage)

    property bool showPassword: false
    property bool submitting: false
    property bool appeared: false
    property string localError: ""

    function submit() {
        if (!PolkitService.interactionAvailable || inputField.text.length === 0)
            return;
        submitting = true;
        PolkitService.submit(inputField.text);
    }

    function focusField() {
        if (PolkitService.interactionAvailable)
            inputField.forceActiveFocus();
    }

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Escape) {
            PolkitService.cancel();
            event.accepted = true;
        }
    }

    Connections {
        target: PolkitService

        function onActiveChanged() {
            if (PolkitService.active) {
                root.localError = "";
                root.showPassword = false;
                root.submitting = false;
                inputField.text = "";
                root.focusField();
            } else {
                root.submitting = false;
            }
        }

        function onInteractionAvailableChanged() {
            if (!PolkitService.interactionAvailable)
                return;
            root.submitting = false;
            inputField.text = "";
            root.focusField();
        }
    }

    Connections {
        target: PolkitService.flow

        function onAuthenticationFailed() {
            root.submitting = false;
            root.localError = Translation.tr("Incorrect password. Try again.");
            inputField.text = "";
            root.focusField();
        }

        function onAuthenticationSucceeded() {
            root.submitting = false;
        }
    }

    Component.onCompleted: {
        appeared = true;
        if (PolkitService.interactionAvailable)
            inputField.forceActiveFocus();
    }

    Rectangle {
        id: scrim
        anchors.fill: parent
        color: "#000000"
        opacity: root.appeared ? 0.42 : 0
        Behavior on opacity {
            NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
        }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        hoverEnabled: true
    }

    Rectangle {
        id: card
        anchors.centerIn: parent
        width: 380
        height: content.implicitHeight + 48
        radius: 20
        color: "#f0171719"
        border.width: 1
        border.color: "#17ffffff"
        scale: root.appeared ? 1 : 0.97
        opacity: root.appeared ? 1 : 0

        Behavior on scale {
            NumberAnimation { duration: 170; easing.type: Easing.OutCubic }
        }
        Behavior on opacity {
            NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
        }

        ColumnLayout {
            id: content
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.leftMargin: 24
            anchors.rightMargin: 24
            anchors.topMargin: 24
            spacing: 0

            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: 8

                CustomIcon {
                    source: "auth-lock.svg"
                    width: 16
                    height: 16
                    opacity: root.submitting ? 0.4 : 0.86
                    Layout.alignment: Qt.AlignVCenter
                    Behavior on opacity {
                        NumberAnimation { duration: 120 }
                    }
                }

                StyledText {
                    text: Translation.tr("Authentication")
                    color: "#f3f3f4"
                    font {
                        family: Appearance.font.family.title
                        pixelSize: 16
                        weight: Font.Medium
                    }
                }
            }

            Item {
                Layout.preferredHeight: PolkitService.cleanMessage.length > 0 ? 8 : 0
                visible: PolkitService.cleanMessage.length > 0
            }

            StyledText {
                Layout.fillWidth: true
                Layout.leftMargin: 4
                Layout.rightMargin: 4
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                text: PolkitService.cleanMessage
                visible: text.length > 0
                color: "#96969e"
                font {
                    family: Appearance.font.family.main
                    pixelSize: 12
                }
                lineHeight: 1.15
            }

            Item { Layout.preferredHeight: 18 }

            Rectangle {
                id: fieldBox
                Layout.fillWidth: true
                Layout.preferredHeight: 42
                radius: 11
                color: inputField.activeFocus ? "#12ffffff" : "#0bffffff"
                border.width: 1
                border.color: root.statusIsError
                    ? "#66ff9d94"
                    : (inputField.activeFocus ? "#4dffffff" : "#1cffffff")

                Behavior on color {
                    ColorAnimation { duration: 120 }
                }
                Behavior on border.color {
                    ColorAnimation { duration: 120 }
                }

                StyledText {
                    anchors.left: parent.left
                    anchors.leftMargin: 14
                    anchors.right: eyeButton.visible ? eyeButton.left : parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    visible: inputField.text.length === 0
                    text: PolkitService.cleanPrompt
                    color: "#66666e"
                    elide: Text.ElideRight
                    font {
                        family: Appearance.font.family.main
                        pixelSize: 13
                    }
                }

                TextField {
                    id: inputField
                    anchors.left: parent.left
                    anchors.leftMargin: 14
                    anchors.right: eyeButton.visible ? eyeButton.left : parent.right
                    anchors.rightMargin: eyeButton.visible ? 2 : 14
                    anchors.verticalCenter: parent.verticalCenter
                    height: 40
                    padding: 0
                    topPadding: 0
                    bottomPadding: 0
                    background: null
                    focus: true
                    enabled: PolkitService.interactionAvailable
                    verticalAlignment: TextInput.AlignVCenter
                    color: "#f3f3f4"
                    placeholderText: ""
                    echoMode: root.usePasswordChars && !root.showPassword
                        ? TextInput.Password
                        : TextInput.Normal
                    passwordCharacter: "•"
                    selectByMouse: true
                    selectionColor: "#40ffffff"
                    selectedTextColor: "#ffffff"
                    font {
                        family: Appearance.font.family.main
                        pixelSize: 13
                    }

                    onAccepted: root.submit()
                    onTextEdited: root.localError = ""

                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Escape) {
                            PolkitService.cancel();
                            event.accepted = true;
                        }
                    }
                }

                Rectangle {
                    id: eyeButton
                    visible: root.usePasswordChars
                    anchors.right: parent.right
                    anchors.rightMargin: 4
                    anchors.verticalCenter: parent.verticalCenter
                    width: 32
                    height: 32
                    radius: 9
                    color: eyeMouse.containsMouse ? "#12ffffff" : "transparent"

                    Behavior on color {
                        ColorAnimation { duration: 110 }
                    }

                    CustomIcon {
                        anchors.centerIn: parent
                        source: root.showPassword ? "auth-eye-off.svg" : "auth-eye.svg"
                        width: 16
                        height: 16
                        opacity: eyeMouse.containsMouse ? 0.88 : 0.46
                    }

                    MouseArea {
                        id: eyeMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.showPassword = !root.showPassword;
                            inputField.forceActiveFocus();
                        }
                    }
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: root.statusMessage.length > 0 ? 26 : 0
                visible: root.statusMessage.length > 0

                Row {
                    anchors.centerIn: parent
                    spacing: 5

                    CustomIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        source: root.statusIsError
                            ? "auth-alert.svg"
                            : (root.statusIsFingerprint ? "auth-fingerprint.svg" : "auth-info.svg")
                        width: 12
                        height: 12
                        opacity: 0.75
                    }

                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.statusMessage
                        color: root.statusIsError ? "#ff9d94" : "#96969e"
                        font {
                            family: Appearance.font.family.main
                            pixelSize: 12
                        }
                    }
                }
            }

            Item { Layout.preferredHeight: 12 }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Rectangle {
                    Layout.preferredHeight: 34
                    Layout.preferredWidth: cancelText.implicitWidth + 20
                    radius: 10
                    color: cancelMouse.containsMouse ? "#10ffffff" : "transparent"

                    Behavior on color {
                        ColorAnimation { duration: 110 }
                    }

                    StyledText {
                        id: cancelText
                        anchors.centerIn: parent
                        text: Translation.tr("Cancel")
                        color: "#b4b4bb"
                        font {
                            family: Appearance.font.family.main
                            pixelSize: 12
                            weight: Font.Medium
                        }
                    }

                    MouseArea {
                        id: cancelMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: PolkitService.cancel()
                    }
                }

                Item { Layout.fillWidth: true }

                Rectangle {
                    id: primaryButton
                    readonly property bool canSubmit: PolkitService.interactionAvailable
                        && inputField.text.length > 0 && !root.submitting
                    Layout.preferredHeight: 34
                    Layout.preferredWidth: primaryText.implicitWidth + 28
                    radius: 10
                    color: canSubmit
                        ? (primaryMouse.pressed ? "#d6d6da" : (primaryMouse.containsMouse ? "#ffffff" : "#ececef"))
                        : "#242426"
                    border.width: canSubmit ? 0 : 1
                    border.color: "#14ffffff"

                    Behavior on color {
                        ColorAnimation { duration: 110 }
                    }

                    StyledText {
                        id: primaryText
                        anchors.centerIn: parent
                        text: root.submitting
                            ? Translation.tr("Verifying…")
                            : (root.usePasswordChars ? Translation.tr("Unlock") : Translation.tr("Continue"))
                        color: primaryButton.canSubmit ? "#141416" : "#66666e"
                        font {
                            family: Appearance.font.family.main
                            pixelSize: 12
                            weight: Font.DemiBold
                        }
                    }

                    MouseArea {
                        id: primaryMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: primaryButton.canSubmit
                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: root.submit()
                    }
                }
            }
        }
    }
}
