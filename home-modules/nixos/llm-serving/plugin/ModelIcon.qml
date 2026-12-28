import QtQuick
import qs.Common
import qs.DCommon.Widgets

DIcon {
    id: root

    property bool pulsing: false

    SequentialAnimation on opacity {
        running: root.pulsing && !Theme.motionOff
        loops: Animation.Infinite
        alwaysRunToEnd: true

        NumberAnimation {
            to: 0.25
            duration: 600
            easing.type: Easing.InOutSine
        }

        NumberAnimation {
            to: 1
            duration: 600
            easing.type: Easing.InOutSine
        }
    }
}
