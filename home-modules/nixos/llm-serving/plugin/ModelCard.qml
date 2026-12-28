pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Common
import qs.Widgets
import qs.DCommon.Widgets
import "."

Rectangle {
    id: card

    required property var model
    signal startRequested
    signal stopRequested

    readonly property string status: Backend.stateOf(model.key)
    readonly property bool running: status === "active"
    readonly property bool starting: status === "activating" || status === "reloading"
    readonly property bool stopping: status === "deactivating"
    readonly property bool failed: status === "failed"
    readonly property bool replacesOther: !Backend.isBusy(model.key) && Backend.models.some(m => Backend.isBusy(m.key))
    readonly property color accent: failed ? Backend.errorColor : (starting || stopping ? Backend.warningColor : Theme.primary)
    readonly property bool highlighted: running || starting || failed
    readonly property string logCommand: "journalctl --user -u " + model.unit.replace(".service", "")
    readonly property string statusText: {
        if (running)
            return "Running";
        if (starting)
            return "Starting";
        if (stopping)
            return "Stopping";
        if (failed)
            return "Failed";
        return "";
    }

    property int loadSeconds: 0

    implicitHeight: body.implicitHeight + Theme.spacingM * 2
    radius: Theme.cornerRadiusL
    color: highlighted ? Theme.withAlpha(accent, 0.12) : Theme.chipSurface
    border.width: highlighted ? 1 : 0
    border.color: Theme.withAlpha(accent, 0.55)

    Behavior on color {
        ColorAnimation {
            duration: Theme.shortDuration
        }
    }

    Behavior on implicitHeight {
        NumberAnimation {
            duration: Theme.shortDuration
            easing.type: Easing.OutCubic
        }
    }

    Timer {
        interval: 1000
        repeat: true
        running: card.starting && card.visible
        triggeredOnStart: true
        onTriggered: card.loadSeconds = Math.max(0, Math.round((Date.now() - (Backend.startedAt[card.model.key] ?? Date.now())) / 1000))
    }

    Column {
        id: body

        x: Theme.spacingM
        y: Theme.spacingM
        width: parent.width - Theme.spacingM * 2
        spacing: Theme.spacingS

        Item {
            width: parent.width
            height: Math.max(badge.height, texts.implicitHeight)

            Rectangle {
                id: badge

                width: 44
                height: 44
                radius: card.running ? Theme.cornerRadiusM : width / 2
                anchors.verticalCenter: parent.verticalCenter
                color: card.highlighted ? card.accent : Theme.withAlpha(Theme.primary, 0.14)

                Behavior on radius {
                    NumberAnimation {
                        duration: Theme.mediumDuration
                        easing.type: Easing.OutBack
                    }
                }

                DIcon {
                    anchors.centerIn: parent
                    name: card.failed ? "error" : card.model.icon
                    size: Theme.iconSize
                    color: card.highlighted ? Theme.surface : Theme.primary
                }
            }

            Column {
                id: texts

                anchors.left: badge.right
                anchors.leftMargin: Theme.spacingM
                anchors.right: action.left
                anchors.rightMargin: Theme.spacingS
                anchors.verticalCenter: parent.verticalCenter
                spacing: Theme.spacingXXS

                StyledText {
                    width: parent.width
                    text: card.model.title
                    elide: Text.ElideRight
                    font.pixelSize: Theme.fontSizeMedium
                    font.weight: Font.DemiBold
                    color: Theme.surfaceText
                }

                StyledText {
                    width: parent.width
                    text: card.model.description
                    elide: Text.ElideRight
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.surfaceVariantText
                }

                Row {
                    spacing: Theme.spacingXS

                    StyledText {
                        visible: card.statusText !== ""
                        text: card.statusText + "  ·"
                        font.pixelSize: Theme.fontSizeSmall
                        font.weight: Font.Medium
                        color: card.accent
                    }

                    StyledText {
                        text: Math.round(card.model.context / 1024) + "k context"
                        font.pixelSize: Theme.fontSizeSmall
                        color: Theme.surfaceVariantText
                    }
                }
            }

            DButton {
                id: action

                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                enabled: !card.stopping
                variant: card.running || card.starting ? "tonal" : (card.replacesOther ? "outlined" : "filled")
                text: card.running ? "Stop" : card.starting ? "Cancel" : card.replacesOther ? "Switch" : card.failed ? "Retry" : "Start"
                iconName: card.running ? "stop" : card.starting ? "close" : card.replacesOther ? "swap_horiz" : card.failed ? "refresh" : "play_arrow"
                onClicked: card.running || card.starting ? card.stopRequested() : card.startRequested()
            }
        }

        Column {
            visible: card.starting
            width: parent.width
            spacing: Theme.spacingXS

            DLinearProgress {
                width: parent.width
                indeterminate: true
                color: card.accent
            }

            StyledText {
                text: "Loading the model into the GPU · " + card.loadSeconds + " s"
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.surfaceVariantText
            }
        }

        Column {
            visible: card.failed
            width: parent.width
            spacing: Theme.spacingXS

            StyledText {
                visible: text !== ""
                width: parent.width
                text: Backend.failureReasons[card.model.key] ?? ""
                wrapMode: Text.Wrap
                maximumLineCount: 3
                elide: Text.ElideRight
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.surfaceText
            }

            Rectangle {
                width: parent.width
                height: copy.height + Theme.spacingXS
                radius: Theme.cornerRadiusS
                color: Theme.withAlpha(Theme.surfaceText, 0.07)

                StyledText {
                    anchors.left: parent.left
                    anchors.leftMargin: Theme.spacingS
                    anchors.right: copy.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: card.logCommand
                    wrapMode: Text.NoWrap
                    elide: Text.ElideRight
                    isMonospace: true
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.surfaceVariantText
                }

                DIconButton {
                    id: copy

                    property bool copied: false

                    anchors.right: parent.right
                    anchors.rightMargin: Theme.spacingXXS
                    anchors.verticalCenter: parent.verticalCenter
                    iconName: copied ? "check" : "content_copy"
                    iconSize: Theme.iconSizeSmall
                    onClicked: {
                        Quickshell.clipboardText = card.logCommand;
                        copied = true;
                    }
                }
            }
        }
    }
}
