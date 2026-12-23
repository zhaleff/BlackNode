import qs.modules.common
import QtQuick

/**
 * M3 Expressive list item: one row in a tightly grouped list.
 *
 * Corner shape follows its position: first rounds the top, last rounds the
 * bottom, middle rows are compact, and a single row is fully rounded.
 * Selection expands the row to the full outer radius and fills it with the
 * secondary container color. Interactive content, such as icon buttons, can
 * be placed in the default content slot and keeps its own click handling.
 */
Rectangle {
    id: root

    property int index: 0
    property int count: 1
    property bool selected: false
    property bool interactive: true
    property real padding: 12
    property real outerRadius: 16
    property real innerRadius: 4
    property real hoverRadius: 14
    property color containerColor: Appearance.m3colors.m3surfaceContainerHigh
    property color selectedContainerColor: Appearance.m3colors.m3secondaryContainer

    default property alias content: contentItem.data

    signal clicked()
    signal hovered(real sceneX, real sceneY)

    readonly property bool isFirst: root.index <= 0
    readonly property bool isLast: root.index >= Math.max(0, root.count - 1)
    readonly property bool isOnly: root.count <= 1
    readonly property bool isHovered: rowHover.hovered
    readonly property bool pressed: pointer.pressed
    readonly property bool active: root.isHovered || root.pressed
    readonly property bool expanded: root.selected || root.isOnly
    readonly property real restTopRadius: root.expanded || root.isFirst ? root.outerRadius : root.innerRadius
    readonly property real restBottomRadius: root.expanded || root.isLast ? root.outerRadius : root.innerRadius
    readonly property real topRadius: root.selected
        ? root.outerRadius
        : root.active
            ? Math.max(root.hoverRadius, root.restTopRadius)
            : root.restTopRadius
    readonly property real bottomRadius: root.selected
        ? root.outerRadius
        : root.active
            ? Math.max(root.hoverRadius, root.restBottomRadius)
            : root.restBottomRadius

    implicitWidth: contentItem.childrenRect.width + root.padding * 2
    implicitHeight: contentItem.childrenRect.height + root.padding * 2

    topLeftRadius: root.topRadius
    topRightRadius: root.topRadius
    bottomLeftRadius: root.bottomRadius
    bottomRightRadius: root.bottomRadius
    color: root.selected ? root.selectedContainerColor : root.containerColor
    clip: true

    Behavior on topLeftRadius {
        NumberAnimation {
            duration: 150
            easing.type: Easing.OutCubic
        }
    }
    Behavior on topRightRadius {
        NumberAnimation {
            duration: 150
            easing.type: Easing.OutCubic
        }
    }
    Behavior on bottomLeftRadius {
        NumberAnimation {
            duration: 150
            easing.type: Easing.OutCubic
        }
    }
    Behavior on bottomRightRadius {
        NumberAnimation {
            duration: 150
            easing.type: Easing.OutCubic
        }
    }
    Behavior on color {
        ColorAnimation {
            duration: 160
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.animationCurves.snappy
        }
    }

    Rectangle {
        anchors.fill: parent
        topLeftRadius: root.topLeftRadius
        topRightRadius: root.topRightRadius
        bottomLeftRadius: root.bottomLeftRadius
        bottomRightRadius: root.bottomRightRadius
        color: Appearance.m3colors.m3onSurface
        opacity: root.interactive && root.isHovered ? 0.06 : 0

        Behavior on opacity {
            NumberAnimation { duration: 120 }
        }
    }

    HoverHandler {
        id: rowHover
        enabled: root.interactive
        blocking: false
        cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
    }

    MouseArea {
        id: pointer
        anchors.fill: parent
        enabled: root.interactive
        hoverEnabled: root.interactive
        cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
        onPositionChanged: mouse => {
            const scene = mapToItem(null, mouse.x, mouse.y);
            root.hovered(scene.x, scene.y);
        }
        onClicked: root.clicked()
    }

    Item {
        id: contentItem
        anchors.fill: parent
        anchors.margins: root.padding
    }
}
