import qs.modules.common
import qs.modules.common.widgets
import QtQuick

// M3E segmented button: pill container, connected segments, check on the
// selected one.
Item {
    id: root

    property var items: []
    property int currentIndex: 0
    signal selected(int index)

    implicitWidth: segmentRow.implicitWidth
    implicitHeight: 40

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: Appearance.m3colors.m3surfaceContainerHighest
        border.width: 1
        border.color: Appearance.withAlpha(Appearance.m3colors.m3outlineVariant, 0.6)
    }

    Row {
        id: segmentRow
        anchors.centerIn: parent

        Repeater {
            model: root.items

            delegate: Rectangle {
                id: segment
                required property var modelData
                required property int index

                readonly property bool current: segment.index === root.currentIndex
                readonly property bool first: segment.index === 0
                readonly property bool last: segment.index === root.items.length - 1

                height: 40
                width: segmentContent.implicitWidth + 28
                color: segment.current ? Appearance.m3colors.m3secondaryContainer : "transparent"

                topLeftRadius: segment.first ? 20 : 0
                bottomLeftRadius: segment.first ? 20 : 0
                topRightRadius: segment.last ? 20 : 0
                bottomRightRadius: segment.last ? 20 : 0

                Behavior on color {
                    ColorAnimation {
                        duration: 160
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Appearance.animationCurves.snappy
                    }
                }

                Row {
                    id: segmentContent
                    anchors.centerIn: parent
                    spacing: 6

                    MaterialSymbol {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: segment.current
                        text: "check"
                        iconSize: 16
                        color: Appearance.m3colors.m3onSecondaryContainer
                    }

                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: segment.modelData.label ?? ""
                        font.pixelSize: 12
                        font.weight: 600
                        color: segment.current
                            ? Appearance.m3colors.m3onSecondaryContainer
                            : Appearance.m3colors.m3onSurfaceVariant
                    }
                }

                HoverHandler {
                    id: segmentHover
                }

                Rectangle {
                    anchors.fill: parent
                    topLeftRadius: parent.topLeftRadius
                    bottomLeftRadius: parent.bottomLeftRadius
                    topRightRadius: parent.topRightRadius
                    bottomRightRadius: parent.bottomRightRadius
                    color: Appearance.m3colors.m3onSurface
                    opacity: !segment.current && segmentHover.hovered ? 0.06 : 0

                    Behavior on opacity {
                        NumberAnimation { duration: 120 }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.currentIndex = segment.index;
                        root.selected(segment.index);
                    }
                }

                Accessible.role: Accessible.Button
                Accessible.name: segment.modelData.label ?? ""
                Accessible.checked: segment.current
            }
        }
    }
}
