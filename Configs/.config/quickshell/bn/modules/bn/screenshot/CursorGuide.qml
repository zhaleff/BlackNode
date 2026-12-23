// Based on end4's dots-hyprland (https://github.com/end-4/dots-hyprland)
// Original code licensed under GPL-3.0.

import qs.modules.common
import qs.modules.common.widgets
import QtQuick

Item {
    id: root
    property var action
    property var selectionMode

    property string description: {
        if (root.selectionMode === RegionSelection.SelectionMode.Window)
            return root.action === RegionSelection.SnipAction.Lens
                ? "Click a window to search with Lens"
                : "Click a window";
        if (root.action === RegionSelection.SnipAction.Lens)
            return "Drag to search with Lens";
        return root.action === RegionSelection.SnipAction.Edit
            ? "Drag to annotate"
            : "Drag to select · right-click to annotate";
    }

    property string materialSymbol: {
        if (root.action === RegionSelection.SnipAction.Lens) return "image_search";
        if (root.selectionMode === RegionSelection.SelectionMode.Window)
            return "select_window";
        return root.action === RegionSelection.SnipAction.Edit ? "edit" : "crop_free";
    }

    property bool showDescription: true
    property real reveal: 0

    Timer {
        id: descTimeout
        interval: 2200
        running: true
        onTriggered: root.showDescription = false
    }

    onActionChanged: root.refresh()
    onSelectionModeChanged: root.refresh()
    onVisibleChanged: if (visible) pop.restart()

    function refresh() {
        root.showDescription = true;
        descTimeout.restart();
        pop.restart();
    }

    NumberAnimation {
        id: pop
        target: root
        property: "reveal"
        from: 0.88
        to: 1
        duration: 180
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Appearance.animationCurves.microBounce
    }

    property int margins: 10
    implicitWidth: content.implicitWidth + margins * 2
    implicitHeight: content.implicitHeight + margins * 2

    Rectangle {
        id: content
        anchors.centerIn: parent
        property real padding: 10
        implicitHeight: 38
        implicitWidth: root.showDescription ? contentRow.implicitWidth + padding * 2 : 38
        clip: true
        radius: height / 2
        scale: root.reveal
        color: Appearance.m3colors.m3surface
        border.width: 1
        border.color: Qt.rgba(
            Appearance.colors.colOutlineVariant.r,
            Appearance.colors.colOutlineVariant.g,
            Appearance.colors.colOutlineVariant.b,
            0.45
        )

        Behavior on implicitWidth {
            NumberAnimation {
                duration: 130
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animationCurves.snappy
            }
        }

        Row {
            id: contentRow
            anchors {
                verticalCenter: parent.verticalCenter
                left: parent.left
                leftMargin: (content.width - contentRow.implicitWidth) / 2
            }
            spacing: 8

            MaterialSymbol {
                anchors.verticalCenter: parent.verticalCenter
                iconSize: 19
                color: Appearance.colors.colPrimary
                text: root.materialSymbol
            }

            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.showDescription
                opacity: root.showDescription ? 1 : 0
                color: Appearance.colors.colOnSurface
                font.pixelSize: Appearance.font.pixelSize.small
                text: root.description

                Behavior on opacity {
                    NumberAnimation { duration: 100 }
                }
            }
        }
    }
}
