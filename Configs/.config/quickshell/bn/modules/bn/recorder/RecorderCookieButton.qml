import qs.modules.common
import qs.modules.common.widgets
import QtQuick

// Expressive cookie toggle used by the recorder bar.
Item {
    id: root

    property string icon: ""
    property string label: ""
    property bool active: false
    property int points: 6
    property int size: 38
    property color activeContainer: Appearance.m3colors.m3primary
    property color activeForeground: Appearance.m3colors.m3onPrimary
    property color restContainer: Appearance.m3colors.m3surfaceContainerHighest
    property color restForeground: Appearance.m3colors.m3onSurfaceVariant

    signal clicked()

    implicitWidth: size
    implicitHeight: size
    scale: pointer.pressed ? 0.92 : hover.hovered ? 1.08 : 1

    Behavior on scale {
        SpringAnimation { spring: 4.2; damping: 0.55 }
    }

    HoverHandler {
        id: hover
        cursorShape: Qt.PointingHandCursor
    }

    CookieShape {
        id: cookie
        anchors.fill: parent
        points: root.points
        color: root.active ? root.activeContainer : root.restContainer

        Behavior on color {
            ColorAnimation { duration: 220; easing.type: Easing.OutCubic }
        }

        // Selected options keep turning, so the active state is always alive.
        NumberAnimation on rotation {
            running: root.active || hover.hovered
            loops: Animation.Infinite
            from: 0
            to: 360
            duration: 9000
        }
    }

    MaterialSymbol {
        anchors.centerIn: parent
        text: root.icon
        iconSize: Math.round(root.size * 0.47)
        color: root.active ? root.activeForeground : root.restForeground

        Behavior on color {
            ColorAnimation { duration: 220 }
        }
    }

    MouseArea {
        id: pointer
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }

    Accessible.role: Accessible.Button
    Accessible.name: root.label
    Accessible.checkable: true
    Accessible.checked: root.active
}
