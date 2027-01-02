import qs.modules.common
import QtQuick

// M3E card surface: one reusable container, content owns its layout.
Rectangle {
    id: root

    property real padding: 16
    property bool selected: false

    default property alias content: contentItem.data

    implicitWidth: contentItem.childrenRect.width + root.padding * 2
    implicitHeight: contentItem.childrenRect.height + root.padding * 2
    radius: 24
    color: root.selected
        ? Appearance.m3colors.m3secondaryContainer
        : Appearance.m3colors.m3surfaceContainerHigh
    clip: true

    Behavior on color {
        ColorAnimation {
            duration: 160
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.animationCurves.snappy
        }
    }

    Item {
        id: contentItem
        anchors.fill: parent
        anchors.margins: root.padding
    }
}
