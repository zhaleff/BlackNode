import qs.modules.common
import qs.modules.common.widgets
import QtQuick

// Low-weight row action: ghost circle that tints on hover/focus and morphs
// between pause and play with a spring.
Item {
    id: root

    property bool paused: false
    property string label: ""
    property color tintColor: Appearance.m3colors.m3primary
    property int size: 34

    signal clicked()

    implicitWidth: size
    implicitHeight: size
    scale: hover.hovered ? 1.06 : 1

    Behavior on scale {
        SpringAnimation { spring: 4.2; damping: 0.62 }
    }

    HoverHandler {
        id: hover
        cursorShape: Qt.PointingHandCursor
    }

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: root.tintColor
        opacity: hover.hovered || pointer.pressed ? 0.14 : 0

        Behavior on opacity {
            NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
        }
    }

    MaterialSymbol {
        anchors.centerIn: parent
        text: "pause"
        iconSize: 18
        color: root.tintColor
        opacity: root.paused ? 0 : 1
        scale: root.paused ? 0.55 : 1
        rotation: root.paused ? -90 : 0

        Behavior on opacity {
            SpringAnimation { spring: 4; damping: 0.6 }
        }
        Behavior on scale {
            SpringAnimation { spring: 4; damping: 0.55 }
        }
        Behavior on rotation {
            SpringAnimation { spring: 3.6; damping: 0.6 }
        }
    }

    MaterialSymbol {
        anchors.centerIn: parent
        text: "play_arrow"
        iconSize: 18
        color: root.tintColor
        opacity: root.paused ? 1 : 0
        scale: root.paused ? 1 : 0.55
        rotation: root.paused ? 0 : 90

        Behavior on opacity {
            SpringAnimation { spring: 4; damping: 0.6 }
        }
        Behavior on scale {
            SpringAnimation { spring: 4; damping: 0.55 }
        }
        Behavior on rotation {
            SpringAnimation { spring: 3.6; damping: 0.6 }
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
}
