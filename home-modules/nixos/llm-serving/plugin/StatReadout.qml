import QtQuick
import qs.Common
import qs.Widgets
import qs.DCommon.Widgets
import "."

Grid {
    id: root

    required property var kind
    property bool vertical: false
    property int iconSize: Theme.iconSizeSmall
    property int textSize: Theme.fontSizeSmall

    columns: vertical ? 1 : 2
    spacing: vertical ? 0 : Theme.spacingXXS
    horizontalItemAlignment: Grid.AlignHCenter
    verticalItemAlignment: Grid.AlignVCenter

    DIcon {
        name: root.kind.icon
        size: root.iconSize - 2
        color: Theme.surfaceVariantText
    }

    StyledText {
        text: Backend.statText(root.kind.value, root.vertical)
        width: root.vertical ? implicitWidth : Math.max(implicitWidth, widest.width)
        horizontalAlignment: Text.AlignLeft
        font.pixelSize: root.textSize
        color: Theme.widgetTextColor

        TextMetrics {
            id: widest
            font.pixelSize: root.textSize
            text: root.kind.value === "power" ? "000 W" : root.kind.value === "temperature" ? "00°" : "00%"
        }
    }
}
