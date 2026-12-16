// Based on end4's dots-hyprland (https://github.com/end-4/dots-hyprland)
// Original code licensed under GPL-3.0.

import qs.modules.common
import qs.modules.common.widgets
import QtQuick

Item {
    id: root
    property var selectionMode
    property bool shown: false

    signal modeRequested(var mode)
    signal outputRequested()
    signal allRequested()

    implicitWidth: pill.implicitWidth
    implicitHeight: pill.implicitHeight

    opacity: root.shown ? 1 : 0

    property real entranceOffset: root.shown ? 0 : 40
    property real entranceScale: root.shown ? 1 : 0.94

    Behavior on opacity {
        NumberAnimation { duration: 140 }
    }
    Behavior on entranceOffset {
        NumberAnimation {
            duration: 180
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.animationCurves.microBounce
        }
    }
    Behavior on entranceScale {
        NumberAnimation {
            duration: 180
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.animationCurves.microBounce
        }
    }

    transform: [
        Translate {
            y: root.entranceOffset
        },
        Scale {
            xScale: root.entranceScale
            yScale: root.entranceScale
            origin.x: root.width / 2
            origin.y: root.height
        }
    ]

    StyledRectangularShadow {
        target: pill
    }

    Rectangle {
        id: pill
        anchors.centerIn: parent
        implicitWidth: contentRow.implicitWidth + 16
        implicitHeight: 60
        radius: height / 2
        color: Appearance.colors.colLayer0
        border.width: 1
        border.color: Qt.rgba(
            Appearance.colors.colOutlineVariant.r,
            Appearance.colors.colOutlineVariant.g,
            Appearance.colors.colOutlineVariant.b,
            0.4
        )

        Row {
            id: contentRow
            anchors.centerIn: parent
            spacing: 6

            ScreenshotBarButton {
                anchors.verticalCenter: parent.verticalCenter
                icon: "crop_free"
                label: "Region"
                active: root.selectionMode === RegionSelection.SelectionMode.Region
                onClicked: root.modeRequested(RegionSelection.SelectionMode.Region)
            }

            ScreenshotBarButton {
                anchors.verticalCenter: parent.verticalCenter
                icon: "select_window"
                label: "Window"
                active: root.selectionMode === RegionSelection.SelectionMode.Window
                onClicked: root.modeRequested(RegionSelection.SelectionMode.Window)
            }

            ScreenshotBarButton {
                anchors.verticalCenter: parent.verticalCenter
                icon: "computer"
                label: "Output"
                onClicked: root.outputRequested()
            }

            ScreenshotBarButton {
                anchors.verticalCenter: parent.verticalCenter
                icon: "fullscreen"
                label: "All"
                onClicked: root.allRequested()
            }
        }
    }
}
