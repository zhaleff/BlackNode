import qs.modules.common
import qs.modules.common.widgets
import QtQuick

// M3E cookie badge: expressive shape behind a single Material symbol.
Item {
    id: root

    property int size: 44
    property int points: 6
    property string icon: "notifications"
    property color containerColor: Appearance.m3colors.m3primaryContainer
    property color iconColor: Appearance.m3colors.m3onPrimaryContainer

    implicitWidth: size
    implicitHeight: size
    width: size
    height: size

    CookieShape {
        anchors.fill: parent
        points: root.points
        color: root.containerColor
    }

    MaterialSymbol {
        anchors.centerIn: parent
        text: root.icon
        iconSize: Math.round(root.size / 2)
        color: root.iconColor
    }
}
