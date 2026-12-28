pragma ComponentBehavior: Bound

import QtQuick
import qs.Common
import qs.Widgets
import qs.DCommon.Widgets
import "."

Rectangle {
    id: panel

    required property var shownStats

    readonly property var gpu: Backend.gpu
    readonly property var gauges: ["usage", "vram"].filter(k => shownStats.includes(k))
    readonly property var tiles: Backend.statKinds.filter(k => ["temperature", "power"].includes(k.value) && shownStats.includes(k.value))

    function gibibytes(mebibytes) {
        return (mebibytes / 1024).toFixed(1);
    }

    function labelOf(kind) {
        return Backend.statKinds.find(k => k.value === kind).label;
    }

    function colorOf(kind) {
        if (kind !== "vram")
            return Theme.primary;
        return Theme.isLightMode ? Theme.accents.teal.onContainer : Theme.accents.teal.container;
    }

    implicitHeight: body.implicitHeight + Theme.spacingM * 2
    radius: Theme.cornerRadiusL
    color: Theme.chipSurface

    Column {
        id: body

        x: Theme.spacingM
        y: Theme.spacingM
        width: parent.width - Theme.spacingM * 2
        spacing: Theme.spacingM

        Row {
            visible: panel.gauges.length > 0 || panel.tiles.length > 0
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Theme.spacingXL

            Repeater {
                model: panel.gauges

                Column {
                    id: gauge

                    required property string modelData

                    spacing: Theme.spacingXS

                    DRingGauge {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 104
                        height: 104
                        strokeWidth: 10
                        trackGap: 3
                        ringColor: panel.colorOf(gauge.modelData)
                        trackColor: Theme.withAlpha(ringColor, 0.18)
                        value: !panel.gpu ? 0 : gauge.modelData === "usage" ? panel.gpu.usage / 100 : panel.gpu.memoryUsed / panel.gpu.memoryTotal

                        Column {
                            anchors.centerIn: parent

                            StyledText {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: Backend.statText(gauge.modelData, false)
                                font.pixelSize: Theme.fontSizeXLarge
                                font.weight: Font.DemiBold
                                color: Theme.surfaceText
                            }

                            StyledText {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: panel.labelOf(gauge.modelData)
                                font.pixelSize: Theme.fontSizeSmall
                                color: Theme.surfaceVariantText
                            }
                        }
                    }

                    StyledText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: {
                            if (gauge.modelData === "usage")
                                return "core load";
                            return panel.gpu ? panel.gibibytes(panel.gpu.memoryUsed) + " / " + panel.gibibytes(panel.gpu.memoryTotal) + " GiB" : "memory";
                        }
                        font.pixelSize: Theme.fontSizeSmall
                        color: Theme.surfaceVariantText
                    }
                }
            }

            Column {
                visible: panel.tiles.length > 0
                anchors.verticalCenter: parent.verticalCenter
                spacing: Theme.spacingM

                Repeater {
                    model: panel.tiles

                    Row {
                        id: tile

                        required property var modelData

                        spacing: Theme.spacingS

                        DIcon {
                            anchors.verticalCenter: parent.verticalCenter
                            name: tile.modelData.icon
                            size: Theme.iconSize
                            color: Theme.primary
                        }

                        Column {
                            StyledText {
                                text: Backend.statText(tile.modelData.value, false)
                                font.pixelSize: Theme.fontSizeLarge
                                font.weight: Font.DemiBold
                                color: Theme.surfaceText
                            }

                            StyledText {
                                text: tile.modelData.value === "power" ? "power" : "temperature"
                                font.pixelSize: Theme.fontSizeSmall
                                color: Theme.surfaceVariantText
                            }
                        }
                    }
                }
            }
        }

        Column {
            visible: panel.shownStats.includes("history")
            width: parent.width
            spacing: Theme.spacingXS

            Item {
                width: parent.width
                height: 56

                Repeater {
                    model: 3

                    Rectangle {
                        required property int index

                        y: index * (parent.height - height) / 2
                        width: parent.width
                        height: 1
                        color: Theme.withAlpha(Theme.surfaceText, 0.08)
                    }
                }

                DSparkline {
                    anchors.fill: parent
                    values: Backend.vramHistory
                    historyLength: Backend.historyLength
                    maximum: 100
                    lineColor: panel.colorOf("vram")
                    fillOpacity: 0.08
                }

                DSparkline {
                    anchors.fill: parent
                    values: Backend.usageHistory
                    historyLength: Backend.historyLength
                    maximum: 100
                    lineColor: panel.colorOf("usage")
                    fillOpacity: 0.18
                }
            }

            Item {
                width: parent.width
                height: legend.implicitHeight

                Row {
                    id: legend
                    spacing: Theme.spacingM

                    Repeater {
                        model: ["usage", "vram"]

                        Row {
                            id: entry

                            required property string modelData

                            spacing: Theme.spacingXS

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 8
                                height: 8
                                radius: 4
                                color: panel.colorOf(entry.modelData)
                            }

                            StyledText {
                                text: panel.labelOf(entry.modelData)
                                font.pixelSize: Theme.fontSizeSmall
                                color: Theme.surfaceVariantText
                            }
                        }
                    }
                }

                StyledText {
                    anchors.right: parent.right
                    text: "last " + Math.round(Backend.historyLength * Backend.pollSeconds / 60) + " min"
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.surfaceVariantText
                }
            }
        }
    }
}
