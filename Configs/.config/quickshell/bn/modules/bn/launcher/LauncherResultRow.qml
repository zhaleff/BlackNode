// Adapted from end-4/dots-hyprland (Quickshell ii), modules/ii/overview/SearchItem.qml
// Copyright (c) end-4 and contributors. Licensed under GPL-3.0.
// https://github.com/end-4/dots-hyprland

import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets

// One launcher result in the end-4 overview search style: transparent until
// focused/hovered, then a tonal rounded row with icon, type, name and verb.
Rectangle {
    id: root

    required property var item
    property int index: 0
    property int count: 1
    property bool selected: false
    property string searchQuery: ""

    signal activated()
    signal hovered(real sceneX, real sceneY)

    readonly property bool isApp: root.item?.type === "app"
    readonly property bool hasChildren: (root.item?.node?.children?.length ?? 0) > 0
    readonly property string title: root.item?.title ?? ""
    readonly property string subtitle: root.item?.subtitle ?? ""
    readonly property string itemType: root.isApp ? "" : root.hasChildren ? "Command" : "Action"
    readonly property string verb: root.item?.type === "confirmRun"
        ? "Confirm"
        : root.item?.type === "confirmCancel"
            ? "Back"
            : root.hasChildren ? "Open"
                : root.isApp ? "Open" : "Run"
    readonly property color foreground: root.selected
        ? Appearance.m3colors.m3onSecondaryContainer
        : Appearance.m3colors.m3onSurface
    readonly property color secondaryForeground: root.selected
        ? Appearance.m3colors.m3onSecondaryContainer
        : Appearance.m3colors.m3outline
    readonly property color iconColor: {
        if (root.selected) return Appearance.m3colors.m3onSecondaryContainer;
        if (root.item?.danger) return Appearance.m3colors.m3error;
        if (root.isApp) return Appearance.m3colors.m3primary;
        return Appearance.m3colors.m3onSurfaceVariant;
    }
    readonly property bool hasAppIcon: root.isApp
        && root.item?.entry?.icon
        && Quickshell.iconPath(root.item.entry.icon, true).length > 0

    function escapeHtml(value) {
        return String(value ?? "")
            .replace(/&/g, "&amp;")
            .replace(/</g, "&lt;")
            .replace(/>/g, "&gt;");
    }

    function highlightContent(content, query) {
        const text = String(content ?? "");
        const needle = String(query ?? "").trim().toLowerCase();
        if (needle.length === 0 || text.toLowerCase() === needle)
            return root.escapeHtml(text);
        let result = "";
        let lastIndex = 0;
        let qIndex = 0;
        const lower = text.toLowerCase();
        for (let i = 0; i < text.length && qIndex < needle.length; i++) {
            if (lower[i] === needle[qIndex]) {
                if (i > lastIndex) result += root.escapeHtml(text.slice(lastIndex, i));
                result += "<u><font color=\"" + Appearance.m3colors.m3primary + "\">"
                    + root.escapeHtml(text[i]) + "</font></u>";
                lastIndex = i + 1;
                qIndex++;
            }
        }
        if (lastIndex < text.length) result += root.escapeHtml(text.slice(lastIndex));
        return result;
    }

    implicitWidth: rowLayout.implicitWidth + 20
    implicitHeight: 48
    radius: Appearance.rounding.normal
    color: root.selected ? Appearance.m3colors.m3secondaryContainer : "transparent"
    scale: pointer.pressed ? 0.985 : 1

    Behavior on color {
        ColorAnimation {
            duration: 180
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.animationCurves.snappy
        }
    }
    Behavior on scale {
        NumberAnimation {
            duration: 140
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.animationCurves.snappy
        }
    }

    HoverHandler {
        id: rowHover
        cursorShape: Qt.PointingHandCursor
    }

    MouseArea {
        id: pointer
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPositionChanged: mouse => {
            const scene = mapToItem(null, mouse.x, mouse.y);
            root.hovered(scene.x, scene.y);
        }
        onClicked: root.activated()
    }

    RowLayout {
        id: rowLayout
        anchors {
            fill: parent
            leftMargin: 10
            rightMargin: 10
            topMargin: 6
            bottomMargin: 6
        }
        spacing: 10

        Item {
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: 35
            implicitHeight: 35

            Loader {
                anchors.centerIn: parent
                active: root.hasAppIcon
                sourceComponent: IconImage {
                    source: Quickshell.iconPath(root.item.entry.icon, "image-missing")
                    implicitSize: 32
                }
            }

            MaterialSymbol {
                anchors.centerIn: parent
                visible: !root.hasAppIcon
                text: root.item?.icon || "apps"
                iconSize: 28
                color: root.iconColor
                fill: root.selected ? 1 : 0

                Behavior on color {
                    ColorAnimation { duration: 180 }
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 0

            StyledText {
                Layout.fillWidth: true
                visible: root.itemType.length > 0
                elide: Text.ElideRight
                text: root.itemType
                font.pixelSize: 11
                color: root.secondaryForeground

                Behavior on color {
                    ColorAnimation { duration: 180 }
                }
            }

            StyledText {
                Layout.fillWidth: true
                elide: Text.ElideRight
                textFormat: Text.StyledText
                text: root.selected
                    ? root.escapeHtml(root.title)
                    : root.highlightContent(root.title, root.searchQuery)
                font.pixelSize: 15
                font.weight: Font.Medium
                color: root.foreground

                Behavior on color {
                    ColorAnimation { duration: 180 }
                }
            }
        }

        StyledText {
            Layout.alignment: Qt.AlignVCenter
            visible: root.selected
            text: root.verb
            font.pixelSize: 14
            color: root.foreground
        }
    }
}
