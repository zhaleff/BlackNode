// Based on end4's dots-hyprland (https://github.com/end-4/dots-hyprland)
// Original code licensed under GPL-3.0.

import qs.modules.common
import qs.modules.common.widgets
import qs.modules.bn.common
import qs.services
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: root

    property var items: []
    property real bootEpoch: 0
    property bool ready: false
    property bool closing: false
    property int filterIndex: 0
    property string query: ""

    readonly property var filterItems: [
        { label: "All" },
        { label: "Critical" }
    ]
    readonly property var filteredItems: {
        const needle = root.query.trim().toLowerCase();
        return root.items.filter(item => {
            if (root.filterIndex === 1 && (item.urgency ?? "").toUpperCase() !== "CRITICAL") return false;
            if (needle.length === 0) return true;
            return `${item.appname} ${item.summary} ${item.body}`.toLowerCase().includes(needle);
        });
    }
    readonly property var groups: {
        const groups = [];
        const index = {};
        for (const item of root.filteredItems) {
            const name = item.appname || "Notification";
            if (!(name in index)) {
                index[name] = groups.length;
                groups.push({ name: name, items: [] });
            }
            groups[index[name]].items.push(item);
        }
        return groups;
    }
    readonly property int itemCount: root.items.length
    readonly property int visibleCount: {
        let count = 0;
        for (const group of root.groups) count += group.items.length;
        return count;
    }

    signal closeFinished()
    signal removeRequested(int id)
    signal clearRequested()
    signal dndToggleRequested()
    signal refreshRequested()
    signal clearOlderRequested()
    signal clearNonUrgentRequested()
    signal groupRemoveRequested(string appname)

    function requestClose() {
        if (root.closing) return;
        root.closing = true;
    }

    function formatAge(timestampUs) {
        if (!root.bootEpoch || !timestampUs) return "";
        const epoch = root.bootEpoch + Number(timestampUs) / 1000000;
        const seconds = Math.max(0, Math.floor(Date.now() / 1000 - epoch));
        if (seconds < 60) return "just now";
        if (seconds < 3600) return `${Math.floor(seconds / 60)} min ago`;
        if (seconds < 86400) return `${Math.floor(seconds / 3600)} h ago`;
        return `${Math.floor(seconds / 86400)} d ago`;
    }

    function scrollList(direction) {
        const limit = Math.max(0, groupList.contentHeight - groupList.height);
        groupList.contentY = Math.max(0, Math.min(limit, groupList.contentY + direction * 72));
    }

    visible: true
    color: "transparent"
    WlrLayershell.namespace: "quickshell:notificationHistory"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    Component.onCompleted: readyTimer.start()

    Timer {
        id: readyTimer
        interval: 16
        onTriggered: root.ready = true
    }

    PanelSurface {
        anchors.fill: parent
        opened: root.ready && !root.closing
        surfaceWidth: Math.min(parent.width - 64, 820)
        surfaceHeight: Math.min(parent.height - 100, 680)
        onCloseRequested: root.requestClose()
        onClosed: root.closeFinished()

        ColumnLayout {
            anchors {
                fill: parent
                margins: 20
            }
            spacing: 12

            PanelHeader {
                title: "Notifications"
                subtitle: `${root.visibleCount} in history`
                icon: DoNotDisturb.paused ? "notifications_off" : "notifications"
                iconPoints: 6 // M3E Cookie6Sided

                M3SplitButton {
                    Layout.alignment: Qt.AlignVCenter
                    text: "Clear"
                    icon: "delete_sweep"
                    variant: "tonal"
                    destructive: true
                    primaryEnabled: root.itemCount > 0
                    menuItems: [
                        { text: "Clear older than 5 min", icon: "history", action: "older" },
                        { text: "Clear non-urgent", icon: "mark_chat_unread", action: "nonurgent" },
                        {
                            text: DoNotDisturb.paused ? "Resume notifications" : "Pause notifications",
                            icon: DoNotDisturb.paused ? "notifications" : "notifications_off",
                            action: "dnd"
                        },
                        { text: "Refresh history", icon: "refresh", action: "refresh" }
                    ]
                    onClicked: root.clearRequested()
                    onActionTriggered: action => {
                        if (action === "older") {
                            root.clearOlderRequested();
                        } else if (action === "nonurgent") {
                            root.clearNonUrgentRequested();
                        } else if (action === "dnd") {
                            root.dndToggleRequested();
                        } else if (action === "refresh") {
                            root.refreshRequested();
                        }
                    }
                }

            }

            M3SearchField {
                Layout.fillWidth: true
                placeholder: "Search notifications"
                onTextChanged: root.query = text
                onDownPressed: root.scrollList(1)
                onUpPressed: root.scrollList(-1)
            }

            M3SegmentedButton {
                items: root.filterItems
                currentIndex: root.filterIndex
                onSelected: index => root.filterIndex = index
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                ListView {
                    id: groupList
                    anchors.fill: parent
                    clip: true
                    spacing: 14
                    boundsBehavior: Flickable.StopAtBounds
                    model: root.groups
                    delegate: NotificationGroup {
                        width: ListView.view.width
                    }
                }

                ColumnLayout {
                    anchors.centerIn: parent
                    width: parent.width
                    visible: root.visibleCount === 0
                    spacing: 12

                    M3CookieBadge {
                        Layout.alignment: Qt.AlignHCenter
                        size: 64
                        points: 6
                        icon: root.query.trim().length > 0 ? "search_off" : "notifications_none"
                    }

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: root.query.trim().length > 0
                            ? "No matches"
                            : root.filterIndex === 1 ? "No critical notifications" : "Nothing here yet"
                        font.pixelSize: 15
                        font.weight: 600
                        color: Appearance.m3colors.m3onSurface
                    }

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: root.query.trim().length > 0
                            ? `Nothing matches “${root.query.trim()}”`
                            : "Past notifications will show up here"
                        font.pixelSize: 12
                        color: Appearance.m3colors.m3onSurfaceVariant
                    }
                }
            }
        }
    }

    // Based on end4's notification grouping: app header + expandable entries.
    component NotificationGroup: ColumnLayout {
        id: group
        required property var modelData
        spacing: 6

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 4
            Layout.rightMargin: 4
            spacing: 8

            StyledText {
                Layout.fillWidth: true
                text: group.modelData.name
                font.pixelSize: 12
                font.weight: 600
                elide: Text.ElideRight
                color: Appearance.m3colors.m3onSurfaceVariant
            }

            StyledText {
                text: group.modelData.items.length
                font.pixelSize: 11
                opacity: 0.6
                color: Appearance.m3colors.m3onSurfaceVariant
            }

            M3IconButton {
                implicitWidth: 28
                implicitHeight: 28
                iconSize: 18
                icon: "close"
                label: "Dismiss group"
                onClicked: root.groupRemoveRequested(group.modelData.name)
            }
        }

        Repeater {
            model: group.modelData.items
            delegate: NotificationCard {
                Layout.fillWidth: true
            }
        }
    }

    component NotificationCard: M3Card {
        id: card
        required property var modelData
        readonly property bool critical: (card.modelData.urgency ?? "").toUpperCase() === "CRITICAL"
        readonly property string summaryText: card.modelData.summary ?? ""
        readonly property string bodyText: card.modelData.body ?? ""
        readonly property string iconPath: card.modelData.icon ?? ""
        readonly property bool expandable: card.bodyText.length > 0 && card.bodyText !== card.summaryText
        property bool expanded: false
        // Icon rides the app-name line on tall cards, stays centered on compact ones.
        readonly property bool multiline: card.expanded || summaryLabel.lineCount + bodyLabel.lineCount > 2

        opacity: 0
        property real entrance: 8
        transform: Translate { y: card.entrance }

        Component.onCompleted: appear.start()

        ParallelAnimation {
            id: appear
            NumberAnimation {
                target: card
                property: "opacity"
                to: 1
                duration: 220
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animationCurves.snappy
            }
            NumberAnimation {
                target: card
                property: "entrance"
                to: 0
                duration: 260
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animationCurves.microBounce
            }
        }

        Behavior on implicitHeight {
            NumberAnimation {
                duration: 240
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animationCurves.snappy
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: card.expandable ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: {
                if (card.expandable) card.expanded = !card.expanded;
            }
        }

        RowLayout {
            id: cardRow
            anchors {
                top: parent.top
                left: parent.left
                right: parent.right
            }
            spacing: 12

            Item {
                Layout.alignment: card.multiline ? Qt.AlignTop : Qt.AlignVCenter
                implicitWidth: 52
                implicitHeight: 52

                CookieShape {
                    anchors.fill: parent
                    points: 9 // M3E Cookie9Sided
                    alignToCorners: true
                    color: card.critical
                        ? Appearance.m3colors.m3errorContainer
                        : Appearance.m3colors.m3primaryContainer
                }

                Image {
                    id: iconImage
                    anchors.centerIn: parent
                    width: 26
                    height: 26
                    source: card.iconPath.length > 0 ? "file://" + card.iconPath : ""
                    sourceSize.width: 52
                    sourceSize.height: 52
                    fillMode: Image.PreserveAspectFit
                    visible: status === Image.Ready
                    asynchronous: true
                }

                MaterialSymbol {
                    anchors.centerIn: parent
                    visible: !iconImage.visible
                    text: card.critical ? "error" : "notifications"
                    iconSize: 20
                    color: card.critical
                        ? Appearance.m3colors.m3onErrorContainer
                        : Appearance.m3colors.m3onPrimaryContainer
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignTop
                spacing: 2

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    StyledText {
                        Layout.fillWidth: true
                        text: root.formatAge(card.modelData.timestamp)
                        font.pixelSize: 11
                        elide: Text.ElideRight
                        color: card.critical
                            ? Appearance.m3colors.m3error
                            : Appearance.m3colors.m3onSurfaceVariant
                        opacity: 0.8
                    }

                    M3IconButton {
                        visible: card.expandable
                        implicitWidth: 28
                        implicitHeight: 28
                        iconSize: 18
                        icon: "expand_more"
                        iconRotation: card.expanded ? 180 : 0
                        label: card.expanded ? "Collapse notification" : "Expand notification"
                        onClicked: card.expanded = !card.expanded
                    }

                    M3IconButton {
                        implicitWidth: 32
                        implicitHeight: 32
                        iconSize: 20
                        icon: "close"
                        label: "Remove notification"
                        onClicked: root.removeRequested(card.modelData.id)
                    }
                }

                StyledText {
                    id: summaryLabel
                    Layout.fillWidth: true
                    Layout.topMargin: 2
                    visible: card.summaryText.length > 0
                    text: card.summaryText
                    font.pixelSize: 15
                    font.weight: 600
                    wrapMode: Text.Wrap
                    color: Appearance.m3colors.m3onSurface
                }

                StyledText {
                    id: bodyLabel
                    Layout.fillWidth: true
                    visible: card.bodyText.length > 0 && card.bodyText !== card.summaryText
                    text: card.bodyText
                    font.pixelSize: 13
                    lineHeight: 1.35
                    wrapMode: Text.Wrap
                    maximumLineCount: card.expanded ? 100 : 1
                    elide: Text.ElideRight
                    color: Appearance.m3colors.m3onSurfaceVariant
                }
            }
        }
    }
}
