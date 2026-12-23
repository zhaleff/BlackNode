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

    HoverHandler {
        id: hoverHandler
        onHoveredChanged: {
            if (!hovered) cookie.phase = 0;
        }
    }

    CookieShape {
        id: cookie
        anchors.fill: parent
        points: root.points
        color: root.containerColor

        property real phase: 0
        rotation: phase

        NumberAnimation on phase {
            running: hoverHandler.hovered
            loops: Animation.Infinite
            from: 0
            to: 360
            duration: 6000
            easing.type: Easing.Linear
        }

        Behavior on phase {
            enabled: !hoverHandler.hovered
            SpringAnimation {
                spring: 3.5
                damping: 0.45
            }
        }
    }

    MaterialSymbol {
        anchors.centerIn: parent
        text: root.icon
        iconSize: Math.round(root.size / 2)
        color: root.iconColor
    }
}
