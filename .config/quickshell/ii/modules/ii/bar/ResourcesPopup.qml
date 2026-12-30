import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.services

StyledPopup {
    id: root

    // Match the bar's transparent glass pills: no border, no shadow, blur behind.
    popupBackgroundColor: Qt.rgba(0.03, 0.03, 0.04, 0.30)
    popupBorderColor: "transparent"
    popupShadow: false
    popupRadius: 24

    readonly property real cardWidth: 356
    property var stats: ({
        "gpu": { "percent": 0, "renderer": 0, "tiler": 0, "freq_mhz": 0, "used_kb": 0, "total_kb": 0 },
        "top_cpu": [],
        "top_mem": []
    })
    readonly property bool popupActive: root.hoverTarget ? root.hoverTarget.containsMouse : false

    function memText(kb) {
        const n = Number(kb) || 0;
        if (n >= 1024 * 1024) return (n / (1024 * 1024)).toFixed(1) + " GB";
        if (n >= 1024) return Math.max(1, Math.round(n / 1024)) + " MB";
        return Math.round(n) + " KB";
    }
    function cpuText(v) {
        const n = Number(v) || 0;
        if (n < 0.05) return "<0.1%";
        if (n < 10) return n.toFixed(1) + "%";
        return Math.round(n) + "%";
    }
    function memPct(kb) {
        const total = ResourceUsage.memoryTotal || 1;
        return Math.max(0, Math.min(100, Math.round((Number(kb) / total) * 100))) + "%";
    }
    function appIconSource(name) {
        const key = String(name || "").toLowerCase();
        const map = {
            "firefox": "firefox",
            "opencode": "opencode",
            "codex": "codex",
            "quickshell": "org.quickshell",
            "hyprland": "hyprland",
            "kitty": "kitty",
            "blender": "blender",
            "steam": "steam",
        };
        const iconName = map[key] || key;
        return Quickshell.iconPath(iconName, "");
    }
    function fallbackIconFor(name) {
        switch (String(name || "").toLowerCase()) {
            case "firefox": return "local_fire_department";
            case "opencode": return "code";
            case "codex": return "terminal";
            case "hyprland": return "desktop_windows";
            case "quickshell": return "widgets";
            case "kitty": return "terminal";
            case "blender": return "view_in_ar";
            case "steam": return "sports_esports";
            case "btrfs-transaction": return "storage";
            default: return "terminal";
        }
    }

    Item {
        id: content
        implicitWidth: root.cardWidth
        implicitHeight: columnLayout.implicitHeight

        Process {
            id: statsProc
            command: ["python3", Quickshell.env("HOME") + "/.config/quickshell/ii/scripts/resources/popup-stats.py"]
            stdout: StdioCollector {
                onStreamFinished: {
                    try {
                        const parsed = JSON.parse(text.trim());
                        if (parsed && parsed.gpu) root.stats = parsed;
                    } catch (e) {}
                }
            }
        }

        Timer {
            interval: 1800
            repeat: true
            running: root.popupActive
            triggeredOnStart: true
            onTriggered: if (!statsProc.running) statsProc.running = true
        }

        component Metric: ColumnLayout {
            id: metric
            property string icon: ""
            property string label: ""
            property string value: ""
            Layout.alignment: Qt.AlignHCenter
            spacing: 1

            MaterialSymbol {
                Layout.alignment: Qt.AlignHCenter
                text: metric.icon
                iconSize: 16
                color: Appearance.colors.colSubtext
            }
            StyledText {
                Layout.alignment: Qt.AlignHCenter
                text: metric.value
                font.pixelSize: 18
                font.weight: Font.DemiBold
                font.variableAxes: ({ "wght": 650, "wdth": 100 })
                color: Appearance.colors.colOnLayer0
            }
            StyledText {
                Layout.alignment: Qt.AlignHCenter
                text: metric.label
                font.pixelSize: 9
                font.weight: Font.DemiBold
                font.variableAxes: ({ "wght": 600, "wdth": 100 })
                color: Appearance.colors.colSubtext
            }
        }

        component Separator: Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            Layout.leftMargin: 6
            Layout.rightMargin: 6
            color: Appearance.colors.colOutlineVariant
            opacity: 0.28
        }

        component SectionTitle: RowLayout {
            property string icon: ""
            property string label: ""
            Layout.alignment: Qt.AlignHCenter
            spacing: 5
            MaterialSymbol {
                text: parent.icon
                iconSize: 13
                color: Appearance.colors.colSubtext
            }
            StyledText {
                text: parent.label
                font.pixelSize: 10
                font.weight: Font.DemiBold
                font.variableAxes: ({ "wght": 700, "wdth": 100 })
                color: Appearance.colors.colSubtext
            }
        }

        component ProcRow: RowLayout {
            id: row
            property string procName: ""
            property string value: ""
            property string meta: ""
            Layout.fillWidth: true
            Layout.leftMargin: 8
            Layout.rightMargin: 8
            spacing: 8

            Item {
                id: procIcon
                Layout.preferredWidth: 22
                Layout.preferredHeight: 22
                Layout.alignment: Qt.AlignVCenter
                readonly property string iconSrc: root.appIconSource(row.procName)
                Rectangle {
                    anchors.centerIn: parent
                    width: 22
                    height: 22
                    radius: 11
                    visible: procIcon.iconSrc.length === 0
                    color: ColorUtils.transparentize(Appearance.colors.colGlassItem, 0.45)
                }
                Loader {
                    anchors.centerIn: parent
                    active: procIcon.iconSrc.length > 0
                    sourceComponent: IconImage {
                        implicitSize: 18
                        source: procIcon.iconSrc
                    }
                }
                MaterialSymbol {
                    anchors.centerIn: parent
                    visible: procIcon.iconSrc.length === 0
                    text: root.fallbackIconFor(row.procName)
                    iconSize: 14
                    color: Appearance.colors.colSubtext
                }
            }
            StyledText {
                Layout.fillWidth: true
                text: row.procName
                elide: Text.ElideRight
                font.pixelSize: 12
                color: Appearance.colors.colOnLayer0
            }
            StyledText {
                text: row.value
                font.pixelSize: 12
                font.weight: Font.DemiBold
                font.variableAxes: ({ "wght": 600, "wdth": 100 })
                color: Appearance.colors.colOnLayer0
            }
            StyledText {
                Layout.preferredWidth: 62
                horizontalAlignment: Text.AlignRight
                text: row.meta
                font.pixelSize: 10
                color: Appearance.colors.colSubtext
            }
        }

        ColumnLayout {
            id: columnLayout
            width: root.cardWidth
            spacing: 8

            // Four centered metrics grouped inside one prominent glass pill
            Rectangle {
                id: metricsPill
                Layout.fillWidth: true
                Layout.leftMargin: 2
                Layout.rightMargin: 2
                Layout.topMargin: 6
                Layout.preferredHeight: metricsRow.implicitHeight + 22
                radius: height / 2
                color: Qt.rgba(1, 1, 1, 0.065)
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.085)

                RowLayout {
                    id: metricsRow
                    anchors.centerIn: parent
                    spacing: 24

                    Metric { icon: "speed"; label: "CPU"; value: Math.round(ResourceUsage.cpuUsage * 100) + "%" }
                    Metric { icon: "memory"; label: "RAM"; value: Math.round(ResourceUsage.memoryUsedPercentage * 100) + "%" }
                    Metric { icon: "swap_horiz"; label: "SWAP"; value: Math.round(ResourceUsage.swapUsedPercentage * 100) + "%" }
                    Metric { icon: "developer_board"; label: "GPU"; value: (root.stats.gpu?.percent ?? 0) + "%" }
                }
            }

            Separator {}

            // Centered GPU detail line
            RowLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignHCenter
                Layout.leftMargin: 8
                Layout.rightMargin: 8
                spacing: 5
                MaterialSymbol {
                    Layout.alignment: Qt.AlignVCenter
                    text: "developer_board"
                    iconSize: 13
                    color: Appearance.colors.colSubtext
                }
                StyledText {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    font.pixelSize: 10
                    color: Appearance.colors.colSubtext
                    text: `GPU ${root.stats.gpu?.percent ?? 0}%  ·  renderer ${root.stats.gpu?.renderer ?? 0}%  ·  tiler ${root.stats.gpu?.tiler ?? 0}%  ·  ${root.stats.gpu?.freq_mhz ?? 0} MHz  ·  ${root.memText(root.stats.gpu?.used_kb ?? 0)} / ${root.memText(root.stats.gpu?.total_kb ?? 0)}`
                }
            }

            Separator {}

            SectionTitle { icon: "speed"; label: "TOP CPU" }
            Repeater {
                model: root.stats.top_cpu || []
                delegate: ProcRow {
                    procName: modelData.name
                    value: root.cpuText(modelData.cpu)
                    meta: root.memText(modelData.mem_kb)
                }
            }

            Separator {}

            SectionTitle { icon: "memory"; label: "TOP RAM" }
            Repeater {
                model: root.stats.top_mem || []
                delegate: ProcRow {
                    procName: modelData.name
                    value: root.memPct(modelData.mem_kb)
                    meta: root.memText(modelData.mem_kb)
                }
            }
        }
    }
}
