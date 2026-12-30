pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import "elements.js" as Elements

Item {
    id: root
    anchors.fill: parent

    signal closeRequested()

    property int selectedNumber: 1
    property bool appeared: false
    readonly property var selectedElement: Elements.byNumber(selectedNumber) || Elements.elements[0]

    readonly property real cellSize: 52
    readonly property real cellGap: 4
    readonly property real gridWidth: 18 * cellSize + 17 * cellGap
    readonly property real gridHeight: 9 * cellSize + 8 * cellGap + 20

    function tileX(entry) { return (entry.xpos - 1) * (cellSize + cellGap); }
    function tileY(entry) {
        if (entry.ypos <= 7) return (entry.ypos - 1) * (cellSize + cellGap);
        return (7 + (entry.ypos - 9)) * (cellSize + cellGap) + 20;
    }

    function categoryTone(cat) {
        const c = String(cat || "");
        if (c === "alkali metal") return Qt.rgba(1, 1, 1, 0.125);
        if (c === "alkaline earth metal") return Qt.rgba(1, 1, 1, 0.105);
        if (c === "transition metal") return Qt.rgba(1, 1, 1, 0.072);
        if (c === "post-transition metal") return Qt.rgba(1, 1, 1, 0.085);
        if (c === "metalloid") return Qt.rgba(1, 1, 1, 0.095);
        if (c === "diatomic nonmetal" || c === "polyatomic nonmetal") return Qt.rgba(1, 1, 1, 0.13);
        if (c === "halogen") return Qt.rgba(1, 1, 1, 0.11);
        if (c === "noble gas") return Qt.rgba(1, 1, 1, 0.145);
        if (c === "lanthanide") return Qt.rgba(1, 1, 1, 0.058);
        if (c === "actinide") return Qt.rgba(1, 1, 1, 0.05);
        return Qt.rgba(1, 1, 1, 0.045);
    }

    function select(number) {
        if (number >= 1 && number <= 118)
            root.selectedNumber = number;
    }

    function openInitial() {
        const target = GlobalStates.periodicTableFocus;
        selectedNumber = (target >= 1 && target <= 118) ? target : 1;
        searchField.text = "";
        appeared = true;
        Qt.callLater(function() { searchField.forceActiveFocus(); });
    }

    Component.onCompleted: openInitial()

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Escape) {
            root.closeRequested();
            event.accepted = true;
        }
    }

    Connections {
        target: GlobalStates
        function onPeriodicTableFocusChanged() {
            if (GlobalStates.periodicTableOpen && GlobalStates.periodicTableFocus > 0)
                root.select(GlobalStates.periodicTableFocus);
        }
    }

    Rectangle {
        anchors.fill: parent
        color: "#000000"
        opacity: root.appeared ? 0.42 : 0
        Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: root.closeRequested()
    }

    Rectangle {
        id: card
        anchors.centerIn: parent
        width: 1320
        height: cardColumn.implicitHeight + 48
        radius: 24
        color: "#f0131315"
        border.width: 1
        border.color: "#1fffffff"
        scale: root.appeared ? 1 : 0.975
        opacity: root.appeared ? 1 : 0
        clip: true

        Behavior on scale { NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onPressed: mouse => mouse.accepted = true
        }

        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            opacity: 0.55
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#10ffffff" }
                GradientStop { position: 0.4; color: "#00ffffff" }
            }
        }

        ColumnLayout {
            id: cardColumn
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.leftMargin: 24
            anchors.rightMargin: 24
            anchors.topMargin: 24
            spacing: 14

            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                MaterialSymbol {
                    text: "science"
                    iconSize: 22
                    color: "#f0f0f2"
                    Layout.alignment: Qt.AlignVCenter
                }

                StyledText {
                    text: Translation.tr("Periodic Table")
                    color: "#f4f4f5"
                    font {
                        family: Appearance.font.family.title
                        pixelSize: 18
                        weight: Font.DemiBold
                    }
                }

                StyledText {
                    text: "118 elements"
                    color: "#77777e"
                    font.pixelSize: 11
                    Layout.leftMargin: 4
                    Layout.alignment: Qt.AlignBottom
                    Layout.bottomMargin: 2
                }

                Item { Layout.fillWidth: true }

                Rectangle {
                    Layout.preferredWidth: 236
                    Layout.preferredHeight: 36
                    radius: 10
                    color: searchField.activeFocus ? "#12ffffff" : "#0affffff"
                    border.width: 1
                    border.color: searchField.activeFocus ? "#44ffffff" : "#1cffffff"

                    Behavior on color { ColorAnimation { duration: 120 } }
                    Behavior on border.color { ColorAnimation { duration: 120 } }

                    CustomIcon {
                        id: searchIcon
                        anchors.left: parent.left
                        anchors.leftMargin: 11
                        anchors.verticalCenter: parent.verticalCenter
                        source: "auth-info.svg"
                        width: 14
                        height: 14
                        opacity: 0.42
                    }

                    TextField {
                        id: searchField
                        anchors.left: searchIcon.right
                        anchors.leftMargin: 8
                        anchors.right: parent.right
                        anchors.rightMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        height: 34
                        padding: 0
                        topPadding: 0
                        bottomPadding: 0
                        background: null
                        color: "#f3f3f4"
                        placeholderText: Translation.tr("Search element…")
                        placeholderTextColor: "#66666e"
                        selectByMouse: true
                        selectionColor: "#40ffffff"
                        selectedTextColor: "#ffffff"
                        verticalAlignment: TextInput.AlignVCenter
                        font {
                            family: Appearance.font.family.main
                            pixelSize: 12
                        }

                        onTextChanged: {
                            if (text.trim().length === 0) return;
                            const found = Elements.find(text.trim());
                            if (found) root.select(found.number);
                        }

                        Keys.onPressed: event => {
                            if (event.key === Qt.Key_Escape) {
                                root.closeRequested();
                                event.accepted = true;
                            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                const found = Elements.find(text.trim());
                                if (found) root.select(found.number);
                                event.accepted = true;
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.preferredHeight: 26
                    Layout.preferredWidth: escText.implicitWidth + 16
                    radius: 8
                    color: "#0affffff"
                    border.width: 1
                    border.color: "#18ffffff"

                    StyledText {
                        id: escText
                        anchors.centerIn: parent
                        text: "esc"
                        color: "#8f8f97"
                        font {
                            family: Appearance.font.family.monospace
                            pixelSize: 10
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 20

                // Periodic grid
                Item {
                    id: grid
                    Layout.preferredWidth: root.gridWidth
                    Layout.preferredHeight: root.gridHeight
                    Layout.alignment: Qt.AlignTop

                    Repeater {
                        model: Elements.elements

                        delegate: Rectangle {
                            id: tile
                            required property var modelData
                            property bool selected: root.selectedNumber === modelData.number
                            property bool hovered: tileMouse.containsMouse

                            x: root.tileX(modelData)
                            y: root.tileY(modelData)
                            width: root.cellSize
                            height: root.cellSize
                            radius: 9
                            color: selected
                                ? "#f1f1f3"
                                : (hovered
                                    ? Qt.rgba(1, 1, 1, 0.19)
                                    : root.categoryTone(modelData.category))
                            border.width: 1
                            border.color: selected
                                ? "#ffffff"
                                : (hovered ? "#44ffffff" : "#17ffffff")

                            Behavior on color { ColorAnimation { duration: 100 } }
                            Behavior on border.color { ColorAnimation { duration: 100 } }

                            StyledText {
                                anchors.left: parent.left
                                anchors.leftMargin: 5
                                anchors.top: parent.top
                                anchors.topMargin: 3
                                text: String(tile.modelData.number)
                                color: tile.selected ? "#5b5b62" : Qt.rgba(1, 1, 1, 0.48)
                                font.pixelSize: 8
                            }

                            StyledText {
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.verticalCenterOffset: -2
                                text: tile.modelData.symbol
                                color: tile.selected ? "#131315" : "#f2f2f4"
                                font {
                                    family: Appearance.font.family.main
                                    pixelSize: 16
                                    weight: Font.DemiBold
                                }
                            }

                            StyledText {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.leftMargin: 3
                                anchors.rightMargin: 3
                                anchors.bottom: parent.bottom
                                anchors.bottomMargin: 3
                                horizontalAlignment: Text.AlignHCenter
                                text: tile.modelData.name
                                elide: Text.ElideRight
                                color: tile.selected ? "#4a4a50" : Qt.rgba(1, 1, 1, 0.42)
                                font.pixelSize: 7
                            }

                            MouseArea {
                                id: tileMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.select(tile.modelData.number)
                            }
                        }
                    }

                    // Lanthanide / actinide placeholders in group 3
                    Repeater {
                        model: [
                            { x: 3, y: 6, label: "57–71" },
                            { x: 3, y: 7, label: "89–103" }
                        ]

                        delegate: Rectangle {
                            required property var modelData
                            x: (modelData.x - 1) * (root.cellSize + root.cellGap)
                            y: (modelData.y - 1) * (root.cellSize + root.cellGap)
                            width: root.cellSize
                            height: root.cellSize
                            radius: 9
                            color: "transparent"
                            border.width: 1
                            border.color: "#16ffffff"

                            StyledText {
                                anchors.centerIn: parent
                                text: modelData.label
                                color: "#5d5d65"
                                font.pixelSize: 9
                            }
                        }
                    }
                }

                // Element detail panel
                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.preferredHeight: root.gridHeight
                    Layout.alignment: Qt.AlignTop
                    radius: 16
                    color: "#09ffffff"
                    border.width: 1
                    border.color: "#17ffffff"
                    clip: true

                    Flickable {
                        anchors.fill: parent
                        anchors.margins: 18
                        clip: true
                        contentWidth: width
                        contentHeight: detailColumn.implicitHeight
                        boundsBehavior: Flickable.StopAtBounds

                        ColumnLayout {
                            id: detailColumn
                            width: parent.width
                            spacing: 0

                            RowLayout {
                                Layout.fillWidth: true

                                StyledText {
                                    text: "Z = " + root.selectedElement.number
                                    color: "#8d8d95"
                                    font {
                                        family: Appearance.font.family.monospace
                                        pixelSize: 11
                                    }
                                }

                                Item { Layout.fillWidth: true }

                                StyledText {
                                    text: Elements.categoryLabel(root.selectedElement.category)
                                    color: "#9a9aa2"
                                    font.pixelSize: 10
                                    elide: Text.ElideRight
                                    Layout.maximumWidth: 165
                                }
                            }

                            Item { Layout.preferredHeight: 4 }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 12

                                StyledText {
                                    text: root.selectedElement.symbol
                                    color: "#f5f5f6"
                                    font {
                                        family: Appearance.font.family.title
                                        pixelSize: 56
                                        weight: Font.DemiBold
                                    }
                                    Layout.alignment: Qt.AlignBottom
                                }

                                ColumnLayout {
                                    Layout.alignment: Qt.AlignBottom
                                    Layout.bottomMargin: 9
                                    spacing: 0

                                    StyledText {
                                        text: root.selectedElement.name
                                        color: "#ececef"
                                        font {
                                            family: Appearance.font.family.title
                                            pixelSize: 17
                                            weight: Font.Medium
                                        }
                                    }

                                    StyledText {
                                        text: String(root.selectedElement.mass) + " u"
                                        color: "#8b8b93"
                                        font.pixelSize: 11
                                    }
                                }
                            }

                            Item { Layout.preferredHeight: 12 }

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 1
                                color: "#18ffffff"
                            }

                            Item { Layout.preferredHeight: 12 }

                            GridLayout {
                                Layout.fillWidth: true
                                columns: 2
                                columnSpacing: 12
                                rowSpacing: 7

                                Repeater {
                                    model: [
                                        { label: "Period / Group", value: root.selectedElement.period + "  /  " + (root.selectedElement.group > 0 ? root.selectedElement.group : "–") },
                                        { label: "Phase", value: root.selectedElement.phase || "–" },
                                        { label: "Block", value: root.selectedElement.block ? root.selectedElement.block + "-block" : "–" },
                                        { label: "Electronegativity", value: root.selectedElement.en !== null && root.selectedElement.en !== undefined ? String(root.selectedElement.en) : "–" },
                                        { label: "Discovered by", value: root.selectedElement.discoveredBy || "–" }
                                    ]

                                    delegate: RowLayout {
                                        required property var modelData
                                        Layout.columnSpan: 2
                                        Layout.fillWidth: true
                                        spacing: 10

                                        StyledText {
                                            text: modelData.label
                                            color: "#77777f"
                                            font.pixelSize: 10
                                            Layout.preferredWidth: 112
                                            Layout.alignment: Qt.AlignTop
                                        }

                                        StyledText {
                                            text: modelData.value
                                            color: "#dedee2"
                                            font.pixelSize: 11
                                            wrapMode: Text.Wrap
                                            Layout.fillWidth: true
                                        }
                                    }
                                }

                                StyledText {
                                    text: "Electron config"
                                    color: "#77777f"
                                    font.pixelSize: 10
                                    Layout.preferredWidth: 112
                                    Layout.alignment: Qt.AlignTop
                                }

                                StyledText {
                                    text: root.selectedElement.config || "–"
                                    color: "#dedee2"
                                    font {
                                        family: Appearance.font.family.monospace
                                        pixelSize: 10
                                    }
                                    wrapMode: Text.Wrap
                                    Layout.fillWidth: true
                                }
                            }

                            Item { Layout.preferredHeight: 12 }

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 1
                                color: "#18ffffff"
                            }

                            Item { Layout.preferredHeight: 10 }

                            StyledText {
                                Layout.fillWidth: true
                                text: root.selectedElement.summary
                                color: "#9d9da5"
                                font.pixelSize: 11
                                wrapMode: Text.Wrap
                                lineHeight: 1.18
                            }

                            Item { Layout.preferredHeight: 8 }
                        }
                    }
                }
            }
        }
    }
}
