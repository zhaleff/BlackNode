import qs.modules.common
import qs.modules.common.widgets
import QtQuick

// Expressive task mode switch: a compact tonal pill track with a sliding
// secondary-container thumb, filled active icon and cookie-shaped count.
// It is deliberately narrower than a full-width control so it reads as the
// primary navigation while the outlined search stays secondary.
Item {
    id: root

    property var items: []
    property int currentIndex: 0

    readonly property int tabCount: Math.max(1, root.items.length)
    readonly property real segmentWidth: 146
    readonly property real sidePadding: 4

    signal selected(int index)

    implicitWidth: root.sidePadding * 2 + root.segmentWidth * root.tabCount
    implicitHeight: 48

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: Appearance.m3colors.m3surfaceContainerLow
        border.width: 1
        border.color: Appearance.withAlpha(Appearance.m3colors.m3outlineVariant, 0.35)
    }

    Rectangle {
        id: thumb
        y: root.sidePadding
        height: root.height - root.sidePadding * 2
        width: root.segmentWidth
        x: root.sidePadding + root.currentIndex * root.segmentWidth
        radius: height / 2
        color: Appearance.m3colors.m3secondaryContainer

        Behavior on x {
            NumberAnimation {
                duration: 340
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animationCurves.emphasizedDecel
            }
        }
        Behavior on width {
            NumberAnimation {
                duration: 340
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animationCurves.emphasizedDecel
            }
        }
        Behavior on color {
            ColorAnimation {
                duration: 220
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animationCurves.snappy
            }
        }
    }

    Row {
        anchors.fill: parent
        anchors.leftMargin: root.sidePadding
        anchors.rightMargin: root.sidePadding

        Repeater {
            model: root.items

            delegate: Item {
                id: segment
                required property var modelData
                required property int index

                readonly property bool current: segment.index === root.currentIndex
                width: root.segmentWidth
                height: root.height

                HoverHandler {
                    id: segmentHover
                    cursorShape: Qt.PointingHandCursor
                }

                Rectangle {
                    anchors {
                        fill: parent
                        margins: 4
                    }
                    radius: height / 2
                    color: Appearance.m3colors.m3onSurface
                    opacity: !segment.current && segmentHover.hovered ? 0.05 : 0

                    Behavior on opacity {
                        NumberAnimation {
                            duration: 120
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Appearance.animationCurves.snappy
                        }
                    }
                }

                Row {
                    id: segmentRow
                    anchors.centerIn: parent
                    spacing: 7

                    MaterialSymbol {
                        anchors.verticalCenter: parent.verticalCenter
                        text: segment.modelData.icon ?? ""
                        iconSize: 19
                        fill: segment.current ? 1 : 0
                        scale: segment.current ? 1.06 : 0.94
                        color: segment.current
                            ? Appearance.m3colors.m3onSecondaryContainer
                            : Appearance.m3colors.m3onSurfaceVariant

                        Behavior on scale {
                            NumberAnimation {
                                duration: 240
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Appearance.animationCurves.snappy
                            }
                        }
                        Behavior on color {
                            ColorAnimation {
                                duration: 200
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Appearance.animationCurves.snappy
                            }
                        }
                    }

                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: segment.modelData.label ?? ""
                        font.pixelSize: 13
                        font.weight: segment.current ? 700 : 550
                        color: segment.current
                            ? Appearance.m3colors.m3onSecondaryContainer
                            : Appearance.m3colors.m3onSurfaceVariant

                        Behavior on color {
                            ColorAnimation {
                                duration: 200
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Appearance.animationCurves.snappy
                            }
                        }
                    }

                    Item {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: (segment.modelData.count ?? -1) >= 0
                        implicitWidth: Math.max(24, countLabel.implicitWidth + 13)
                        implicitHeight: 24

                        CookieShape {
                            anchors.fill: parent
                            points: 7
                            color: segment.current
                                ? Appearance.withAlpha(Appearance.m3colors.m3onSecondaryContainer, 0.16)
                                : Appearance.m3colors.m3surfaceContainerHighest

                            Behavior on color {
                                ColorAnimation {
                                    duration: 200
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: Appearance.animationCurves.snappy
                                }
                            }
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
                                ColorAnimation {
                                    duration: 200
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: Appearance.animationCurves.snappy
                                }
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
