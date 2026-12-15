// Based on end4's dots-hyprland (https://github.com/end-4/dots-hyprland)
// Original code licensed under GPL-3.0.

import qs.modules.common
import qs.modules.common.widgets
import QtQuick

Item {
    id: root
    property var selectionMode

    signal modeRequested(var mode)
    signal outputRequested()
    signal allRequested()

    implicitWidth: background.implicitWidth
    implicitHeight: background.implicitHeight
    width: implicitWidth
    height: implicitHeight

    StyledRectangularShadow {
        target: background
    }

    Rectangle {
        id: background
        anchors.fill: parent
        implicitWidth: contentRow.implicitWidth + 20
        implicitHeight: 68
        radius: 18
        color: Appearance.m3colors.m3surface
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
