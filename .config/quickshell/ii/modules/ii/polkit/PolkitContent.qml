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
    function isPlacement(value) {
        return /^(?:🫆|place (?:your )?(?:(?:right|left) (?:thumb|(?:index|middle|ring|little)(?: finger)?)|finger) on [^\n]+)$/i.test(value.trim())
    }

    readonly property bool scanHint: !PolkitService.flow?.isResponseRequired &&
        (isPlacement(supplementary) || isPlacement(PolkitService.cleanPrompt) || isPlacement(PolkitService.cleanMessage))
    readonly property string actionText: isPlacement(PolkitService.cleanMessage) ? "" : PolkitService.cleanMessage
        .replace(/^Authentication is (?:needed|required) to run [`‘'](.+)['’] as the super user$/i, "Run as administrator?\n$1")
    readonly property string statusMessage: supplementary && !isPlacement(supplementary)
        && !/^Verification timed out[.]?$/i.test(supplementary) ? supplementary : localError
    readonly property bool statusIsError: statusMessage.length > 0 && (supplementaryIsError || statusMessage === localError)

    property bool showPassword: false
    property bool submitting: false
    property bool appeared: false
    property string localError: ""

    readonly property bool canRespond: PolkitService.interactionAvailable
        && !!PolkitService.flow?.isResponseRequired && !submitting
    property bool choseScan: false

    function startScan() {
        if (!canRespond || !usePasswordChars) return;
        inputField.clear();
        showPassword = false;
        choseScan = true;
        submitting = true;
        PolkitService.submit("");
    }

    function submit() {
        if (!canRespond || inputField.text.length === 0) return;
        submitting = true;
        PolkitService.submit(inputField.text);
        inputField.clear();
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
            root.choseScan = false;
            inputField.clear();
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

        function onIsResponseRequiredChanged() {
            if (PolkitService.flow?.isResponseRequired) root.focusField();
        }

        function onAuthenticationFailed() {
            root.choseScan = false;
            root.submitting = false;
            root.localError = Translation.tr("Authentication failed. Try again.");
            inputField.text = "";
            root.focusField();
        }

        function onAuthenticationSucceeded() {
            root.choseScan = false;
            inputField.clear();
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
        width: 440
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

            StyledText {
                Layout.fillWidth: true
                Layout.leftMargin: 4
                Layout.rightMargin: 4
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                text: root.actionText
                textFormat: Text.PlainText
                visible: text.length > 0
                color: "#ebebef"
                font {
                    family: Appearance.font.family.main
                    pixelSize: 19
                }
                lineHeight: 1.15
            }

            Item { Layout.preferredHeight: 18 }

            RowLayout {
                Layout.fillWidth: true
                spacing: 12

                MaterialSymbol {
                    Layout.alignment: Qt.AlignVCenter
                    visible: root.usePasswordChars
                    fill: 1
                    text: "fingerprint"
                    iconSize: Appearance.font.pixelSize.hugeass
                    color: root.scanHint || scanButton.containsMouse ? Appearance.colors.colPrimary : Appearance.colors.colOnSurfaceVariant
                    Accessible.name: Translation.tr("Fingerprint")
                    Accessible.role: Accessible.Button
                    Accessible.onPressAction: root.startScan()
                    MouseArea {
                        id: scanButton
                        anchors.fill: parent
                        anchors.margins: -5
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        enabled: root.canRespond
                        onClicked: root.startScan()
                    }
                }

                Rectangle {
                    id: fieldBox
                    Layout.fillWidth: true
                    Layout.preferredHeight: 52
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
                        text: root.scanHint ? Translation.tr("Scanning…") : root.isPlacement(PolkitService.cleanPrompt) ? Translation.tr("Password") : PolkitService.cleanPrompt
                        color: "#66666e"
                        elide: Text.ElideRight
                        font {
                            family: Appearance.font.family.main
                            pixelSize: 18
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
                        enabled: root.canRespond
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
                            pixelSize: 18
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
            }

            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.max(30, statusRow.height + 10)
                visible: root.statusMessage.length > 0

                Row {
                    id: statusRow
                    anchors.centerIn: parent
                    spacing: 5

                    CustomIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        source: root.statusIsError
                            ? "auth-alert.svg"
                            : "auth-info.svg"
                        width: 18
                        height: width
                        opacity: 0.85
                    }

                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(implicitWidth, card.width - 72)
                        wrapMode: Text.Wrap
                        textFormat: Text.PlainText
                        text: root.statusMessage
                        color: root.statusIsError ? "#ff9d94" : "#96969e"
                        font {
                            family: Appearance.font.family.main
                            pixelSize: 16
                        }
                    }
                }
            }

            Item { Layout.preferredHeight: 12 }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Rectangle {
                    Layout.preferredHeight: 44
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
                            pixelSize: 16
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
                    readonly property bool canSubmit: root.canRespond
                        && inputField.text.length > 0 && !root.submitting
                    Layout.preferredHeight: 44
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
                        text: root.scanHint || root.choseScan ? Translation.tr("Scanning…") : root.submitting
                            ? Translation.tr("Verifying…")
                            : (root.usePasswordChars ? Translation.tr("Unlock") : Translation.tr("Continue"))
                        color: primaryButton.canSubmit ? "#141416" : "#66666e"
                        font {
                            family: Appearance.font.family.main
                            pixelSize: 16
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
