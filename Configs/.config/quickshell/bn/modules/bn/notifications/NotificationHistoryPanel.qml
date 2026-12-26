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
    property bool refreshing: false
    property int filterIndex: 0
    property string query: ""
    property int expandedId: -1
    property bool confirmingClear: false
    property bool modalMounted: false
    property bool emptyMounted: true
    property bool opening: true
    property real refreshStartedAt: 0

    // Expressive animation hierarchy (purpose -> duration, interruptible):
    //  1. Panel container: spring 0.96 -> 1, 300ms / 180ms (PanelSurface).
    //  2. Modal: scrim fade 160ms + dialog spring 0.92 -> 1, ~220ms; exit
    //     reverse, mounted until the exit finishes (never clipped by visible).
    //  3. Content: staggered card reveal only on panel open (220/260ms,
    //     microBounce), empty-state fade 160ms + spring; no replay on search,
    //     filter, refresh or delete.
    //  4. Micro feedback: hover/radius/color 120-160ms snappy, expand height
    //     260ms snappy + body fade 180ms, icon rotation 220ms microBounce.

    readonly property int criticalCount: root.items.filter(item =>
        (item.urgency ?? "").toUpperCase() === "CRITICAL").length
    readonly property var filterItems: [
        { label: "All", icon: "notifications", count: root.itemCount },
        { label: "Critical", icon: "error", count: root.criticalCount }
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

    function triggerRefresh() {
        if (root.refreshing) return;
        root.refreshing = true;
        root.refreshStartedAt = Date.now();
        refreshWatchdog.restart();
        root.refreshRequested();
    }

    function refreshFinished() {
        if (!root.refreshing) return;
        refreshWatchdog.stop();
        const elapsed = Date.now() - root.refreshStartedAt;
        if (elapsed >= 420) {
            root.refreshing = false;
        } else {
            refreshMinTimer.interval = 420 - elapsed;
            refreshMinTimer.restart();
        }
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

    onFilterIndexChanged: navigation.clamp()
    onGroupsChanged: navigation.clamp()
    onVisibleCountChanged: {
        if (root.visibleCount === 0) {
            emptyCloseTimer.stop();
            root.emptyMounted = true;
        } else if (root.emptyMounted) {
            emptyCloseTimer.restart();
        }
    }
    onConfirmingClearChanged: {
        if (root.confirmingClear) {
            modalCloseTimer.stop();
            root.modalMounted = true;
        } else if (root.modalMounted) {
            modalCloseTimer.restart();
        }
    }

    PanelNavigation {
        id: navigation
        list: groupList
        searchField: searchField
        tabs: filterTabs
        tabCount: 2
        modalOpen: root.confirmingClear

        onActivated: index => {
            const group = root.groups[index];
            if (!group || group.items.length === 0) return;
            const id = group.items[0].id;
            root.expandedId = root.expandedId === id ? -1 : id;
        }
        onCloseRequested: root.requestClose()
        onModalDismissRequested: root.confirmingClear = false
        onTabRequested: index => root.filterIndex = index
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

    Component.onCompleted: {
        root.emptyMounted = root.visibleCount === 0;
        readyTimer.start();
    }

    Timer {
        id: readyTimer
        interval: 16
        onTriggered: {
            root.ready = true;
            revealTimer.start();
            navigation.clamp();
        }
    }

    // Cards only animate on the initial reveal, not on every model rebuild.
    Timer {
        id: revealTimer
        interval: 600
        onTriggered: root.opening = false
    }

    Timer {
        id: refreshMinTimer
        onTriggered: root.refreshing = false
    }

    Timer {
        id: refreshWatchdog
        interval: 2000
        onTriggered: root.refreshing = false
    }

    Timer {
        id: modalCloseTimer
        interval: 200
        onTriggered: root.modalMounted = false
    }

    Timer {
        id: emptyCloseTimer
        interval: 180
        onTriggered: root.emptyMounted = false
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
                    onClicked: root.confirmingClear = true
                    onActionTriggered: action => {
                        if (action === "older") {
                            root.clearOlderRequested();
                        } else if (action === "nonurgent") {
                            root.clearNonUrgentRequested();
                        } else if (action === "dnd") {
                            root.dndToggleRequested();
                        } else if (action === "refresh") {
                            root.triggerRefresh();
                        }
                    }
                }

                M3RefreshButton {
                    Layout.alignment: Qt.AlignVCenter
                    label: "Refresh notifications"
                    refreshing: root.refreshing
                    onClicked: root.triggerRefresh()
                }

                M3IconButton {
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: 40
                    implicitHeight: 40
                    icon: "close"
                    label: "Close notifications"
                    onClicked: root.requestClose()
                }
            }

            M3SearchField {
                id: searchField
                Layout.fillWidth: true
                placeholder: "Search notifications"
                keyHandler: event => navigation.handleKey(event)
                onTextChanged: root.query = text
            }

            M3SectionSwitch {
                id: filterTabs
                Layout.fillWidth: true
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
                    spacing: 12
                    bottomMargin: 16
                    boundsBehavior: Flickable.StopAtBounds
                    PanelWheelHandler { flickable: groupList }
                    model: root.groups
                    delegate: Item {
                        id: groupWrapper
                        required property int index
                        required property var modelData

                        width: ListView.view.width
                        implicitHeight: groupItem.implicitHeight

                        NotificationGroup {
                            id: groupItem
                            width: parent.width
                            groupData: groupWrapper.modelData
                            animateIn: root.opening
                            staggerBase: groupWrapper.index * 3
                            selected: navigation.selectedIndex === groupWrapper.index
                            expandedId: root.expandedId
                            ageFormatter: timestamp => root.formatAge(timestamp)
                            onDismissRequested: appname => root.groupRemoveRequested(appname)
                            onHovered: (sceneX, sceneY) => navigation.hover(groupWrapper.index, sceneX, sceneY)
                            onSelectRequested: navigation.select(groupWrapper.index)
                            onExpandRequested: id => root.expandedId = root.expandedId === id ? -1 : id
                            onRemoveRequested: id => root.removeRequested(id)
                        }
                    }
                }

                ColumnLayout {
                    id: emptyState
                    anchors.centerIn: parent
                    width: parent.width
                    visible: root.emptyMounted
                    opacity: root.visibleCount === 0 ? 1 : 0
                    scale: root.visibleCount === 0 ? 1 : 0.94
                    spacing: 12

                    Behavior on opacity {
                        NumberAnimation {
                            duration: 160
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Appearance.animationCurves.snappy
                        }
                    }
                    Behavior on scale {
                        SpringAnimation { spring: 3.4; damping: 0.6 }
                    }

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

                Rectangle {
                    anchors {
                        left: parent.left
                        right: parent.right
                        bottom: parent.bottom
                    }
                    height: 16
                    visible: groupList.count > 0
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: "transparent" }
                        GradientStop { position: 1.0; color: Appearance.m3colors.m3surface }
                    }
                }
            }
        }

        Item {
            anchors.fill: parent
            z: 11
            visible: root.modalMounted
            opacity: root.confirmingClear ? 1 : 0

            Behavior on opacity {
                NumberAnimation {
                    duration: 160
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Appearance.animationCurves.snappy
                }
            }

            Rectangle {
                anchors.fill: parent
                radius: 28
                color: Appearance.withAlpha(Appearance.m3colors.m3scrim, 0.35)

                MouseArea {
                    anchors.fill: parent
                    onClicked: root.confirmingClear = false
                    onWheel: wheel => wheel.accepted = true
                }
            }

            M3Card {
                anchors.centerIn: parent
                width: Math.min(420, parent.width - 64)
                implicitHeight: confirmColumn.implicitHeight + 40
                radius: 28
                scale: root.confirmingClear ? 1 : 0.92

                Behavior on scale {
                    SpringAnimation { spring: 3.2; damping: 0.62 }
                }

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.AllButtons
                    onClicked: {}
                    onWheel: wheel => wheel.accepted = true
                }

                ColumnLayout {
                    id: confirmColumn
                    anchors {
                        left: parent.left
                        right: parent.right
                        top: parent.top
                        margins: 20
                    }
                    spacing: 12

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        M3CookieBadge {
                            size: 40
                            points: 6
                            icon: "delete"
                        }

                        StyledText {
                            Layout.fillWidth: true
                            text: "Clear notifications?"
                            font.pixelSize: 16
                            font.weight: 600
                            color: Appearance.m3colors.m3onSurface
                        }
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: "This will remove all notifications from history."
                        font.pixelSize: 12
                        wrapMode: Text.Wrap
                        color: Appearance.m3colors.m3onSurfaceVariant
                    }

                    RowLayout {
                        Layout.alignment: Qt.AlignRight
                        spacing: 8

                        M3Button {
                            label: "Cancel"
                            variant: "text"
                            buttonHeight: 40
                            onClicked: root.confirmingClear = false
                        }

                        M3Button {
                            label: "Clear"
                            icon: "delete_sweep"
                            variant: "filled"
                            buttonHeight: 40
                            onClicked: {
                                root.confirmingClear = false;
                                root.clearRequested();
                            }
                        }
                    }
                }
            }
        }
    }
}
