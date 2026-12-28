pragma ComponentBehavior: Bound

import QtQuick
import qs.Common
import qs.Widgets
import qs.DCommon.Widgets
import "."

Rectangle {
    id: section

    required property var settings
    required property bool customized
    signal changed(string key, var value)
    signal resetRequested

    readonly property var pollChoices: [1, 2, 5, 10]
    readonly property var groups: [
        {
            "key": "pillStats",
            "title": "Show in the bar",
            "choices": Backend.statKinds
        },
        {
            "key": "popoutStats",
            "title": "Show in this window",
            "choices": Backend.statKinds.concat([
                {
                    "value": "history",
                    "label": "History"
                }
            ])
        }
    ]

    function toggled(key, value, selected) {
        const current = settings[key].filter(v => v !== value);
        const order = groups[1].choices.map(c => c.value);
        changed(key, order.filter(v => current.includes(v) || (selected && v === value)));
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

        Repeater {
            model: section.groups

            Column {
                id: group

                required property var modelData

                width: parent.width
                spacing: Theme.spacingS

                StyledText {
                    text: group.modelData.title
                    font.pixelSize: Theme.fontSizeSmall
                    font.weight: Font.DemiBold
                    color: Theme.primary
                }

                DFilterChips {
                    width: parent.width
                    multiSelect: true
                    showCheck: true
                    chipPadding: Theme.spacingM
                    model: group.modelData.choices.map(c => ({
                                "value": c.value,
                                "label": c.label
                            }))
                    selectedValues: section.settings[group.modelData.key]
                    onSelectionToggled: (index, selected) => section.toggled(group.modelData.key, group.modelData.choices[index].value, selected)
                }
            }
        }

        DToggle {
            width: parent.width
            text: "Bar stats when no model runs"
            checked: section.settings.statsWhenStopped
            onToggled: checked => section.changed("statsWhenStopped", checked)
        }

        Column {
            width: parent.width
            spacing: Theme.spacingS

            StyledText {
                text: "Update every"
                font.pixelSize: Theme.fontSizeSmall
                font.weight: Font.DemiBold
                color: Theme.primary
            }

            DButtonGroup {
                model: section.pollChoices.map(s => s + " s")
                currentIndex: section.pollChoices.indexOf(section.settings.pollSeconds)
                size: "small"
                onSelectionChanged: (index, selected) => {
                    if (selected)
                        section.changed("pollSeconds", section.pollChoices[index]);
                }
            }
        }

        DButton {
            anchors.right: parent.right
            visible: section.customized
            variant: "text"
            iconName: "restart_alt"
            text: "Use the defaults"
            onClicked: section.resetRequested()
        }
    }
}
