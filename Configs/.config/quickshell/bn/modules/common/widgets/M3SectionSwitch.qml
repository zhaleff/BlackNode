import qs.modules.common
import qs.modules.common.widgets
import QtQuick

// Expressive full-width section switch: one pill track, a sliding tonal thumb
// and an icon + label + live count per segment.
Item {
    id: root

    property var items: []
    property int currentIndex: 0
    property color trackColor: Appearance.m3colors.m3surfaceContainerHigh
    property real trackBorderAlpha: 0.5
    property int controlHeight: 48
    // Opt-in: size each segment to its icon + label + count instead of equal slices.
    property bool adaptiveSegments: false

    signal selected(int index)

    readonly property int segmentCount: Math.max(1, root.items.length)
    readonly property real segmentWidth: (width - 8) / root.segmentCount
    readonly property real adaptiveContentWidth: {
        let total = 8;
        for (let i = 0; i < root.items.length; i++) total += root.adaptiveSegmentWidth(i);
        return total;
    }
    readonly property real adaptiveScale: root.adaptiveContentWidth > 8 && width > 8
        ? Math.min(1, (width - 8) / (root.adaptiveContentWidth - 8))
        : 1

    function adaptiveSegmentWidth(index) {
        const item = root.items[index] ?? {};
        const labelWidth = String(item.label ?? "").length * 7.6;
        const iconWidth = item.icon ? 25 : 0;
        const count = Number(item.count ?? -1);
        const countWidth = count >= 0 ? 21 + String(count).length * 6.1 : 0;
        const countGap = count >= 0 ? 7 : 0;
        return 32 + iconWidth + labelWidth + countGap + countWidth;
    }

    function adaptiveSegmentX(index) {
        let x = 4;
        for (let i = 0; i < index; i++) x += root.adaptiveSegmentWidth(i) * root.adaptiveScale;
        return x;
    }

    implicitWidth: root.adaptiveSegments ? root.adaptiveContentWidth : 320
    implicitHeight: root.controlHeight

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: root.trackColor
        border.width: 1
        border.color: Appearance.withAlpha(Appearance.m3colors.m3outlineVariant, root.trackBorderAlpha)
    }

    Rectangle {
        id: thumb
        y: 4
        height: parent.height - 8
        width: root.adaptiveSegments
            ? root.adaptiveSegmentWidth(root.currentIndex) * root.adaptiveScale
            : root.segmentWidth
        x: root.adaptiveSegments
            ? root.adaptiveSegmentX(root.currentIndex)
            : 4 + root.currentIndex * root.segmentWidth
        radius: height / 2
        color: Appearance.m3colors.m3secondaryContainer

        Behavior on x {
            NumberAnimation {
                duration: 300
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animationCurves.microBounce
            }
        }
        Behavior on width {
            NumberAnimation {
                duration: 300
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animationCurves.microBounce
            }
        }
        Behavior on color {
            ColorAnimation { duration: 220 }
        }
    }

    Row {
        anchors {
            fill: parent
            leftMargin: 4
            rightMargin: 4
        }

        Repeater {
            model: root.items

            delegate: Item {
                id: segment
                required property var modelData
                required property int index

                readonly property bool current: segment.index === root.currentIndex

                width: root.adaptiveSegments
                    ? root.adaptiveSegmentWidth(segment.index) * root.adaptiveScale
                    : root.segmentWidth
                height: root.height

                HoverHandler {
                    id: segmentHover
                    cursorShape: Qt.PointingHandCursor
                }

                Rectangle {
                    anchors.fill: parent
                    radius: height / 2
                    color: Appearance.m3colors.m3onSurface
                    opacity: !segment.current && segmentHover.hovered ? 0.06 : 0

                    Behavior on opacity {
                        NumberAnimation { duration: 120 }
                    }
                }

                Row {
                    id: segmentRow
                    anchors.centerIn: parent
                    spacing: 7

                    MaterialSymbol {
                        anchors.verticalCenter: parent.verticalCenter
                        text: segment.modelData.icon ?? ""
                        iconSize: 18
                        fill: segment.current ? 1 : 0
                        color: segment.current
                            ? Appearance.m3colors.m3onSecondaryContainer
                            : Appearance.m3colors.m3onSurfaceVariant

                        Behavior on color {
                            ColorAnimation { duration: 200 }
                        }
                    }

                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: segment.modelData.label ?? ""
                        font.pixelSize: 13
                        font.weight: 600
                        color: segment.current
                            ? Appearance.m3colors.m3onSecondaryContainer
                            : Appearance.m3colors.m3onSurfaceVariant

                        Behavior on color {
                            ColorAnimation { duration: 200 }
                        }
                    }

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: (segment.modelData.count ?? -1) >= 0
                        implicitWidth: countLabel.implicitWidth + 14
                        implicitHeight: 20
                        radius: 10
                        color: segment.current
                            ? Appearance.withAlpha(Appearance.m3colors.m3onSecondaryContainer, 0.16)
                            : Appearance.m3colors.m3surfaceContainerHighest

                        Behavior on color {
                            ColorAnimation { duration: 200 }
                        }

                        StyledText {
                            id: countLabel
                            anchors.centerIn: parent
                            text: String(segment.modelData.count ?? 0)
                            font.pixelSize: 10
                            font.weight: 700
                            color: segment.current
                                ? Appearance.m3colors.m3onSecondaryContainer
                                : Appearance.m3colors.m3onSurfaceVariant

                            Behavior on color {
                                ColorAnimation { duration: 200 }
                            }
                        }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (segment.index === root.currentIndex) return;
                        root.currentIndex = segment.index;
                        root.selected(segment.index);
                    }
                }

                Accessible.role: Accessible.Button
                Accessible.name: `${segment.modelData.label ?? ""}, ${segment.modelData.count ?? 0}`
                Accessible.checked: segment.current
            }
        }
    }
}
