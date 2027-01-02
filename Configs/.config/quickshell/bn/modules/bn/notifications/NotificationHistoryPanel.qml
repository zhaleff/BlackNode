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
    property bool confirmingClear: false
    property bool modalMounted: false
    property string clearScope: "all"
    property bool emptyMounted: true
    property bool opening: true
    property real refreshStartedAt: 0

    readonly property real maxPanelHeight: Math.min(root.height - 100, 680)
    readonly property real maxListHeight: Math.max(176, root.maxPanelHeight - 168)
    readonly property real listPreferredHeight: Math.max(176,
        Math.min(root.maxListHeight, groupList.contentHeight + 8))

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

    // Live clear scopes for the modal. Counts mirror NotificationHistory's
    // clear(), clearOlder(5) and clearNonUrgent() so labels match what runs.
    function countOlderThan(minutes) {
        if (!root.bootEpoch) return 0;
        const nowSinceBoot = Date.now() / 1000 - root.bootEpoch;
        return root.items.filter(item =>
            nowSinceBoot - Number(item.timestamp) / 1000000 > minutes * 60).length;
    }
    readonly property int nonUrgentCount: root.itemCount - root.criticalCount
    readonly property int olderCount: root.countOlderThan(5)
    readonly property var clearOptions: [
        {
            scope: "all",
            icon: "delete_sweep",
            label: "Everything",
            detail: `${root.itemCount} ${root.itemCount === 1 ? "notification" : "notifications"} in total`,
            count: root.itemCount
        },
        {
            scope: "older",
            icon: "history",
            label: "Older than 5 min",
            detail: `${root.olderCount} matching`,
            count: root.olderCount
        },
        {
            scope: "nonurgent",
            icon: "mark_chat_unread",
            label: "Non-urgent only",
            detail: `${root.nonUrgentCount} non-urgent`
                + (root.criticalCount > 0 ? ` · keeps ${root.criticalCount} critical` : ""),
            count: root.nonUrgentCount
        }
    ]
    readonly property int selectedClearCount: {
        if (root.clearScope === "older") return root.olderCount;
        if (root.clearScope === "nonurgent") return root.nonUrgentCount;
        return root.itemCount;
    }
    readonly property string confirmClearLabel: {
        if (root.selectedClearCount <= 0) return "Nothing to clear";
        if (root.clearScope === "older") return `Clear ${root.selectedClearCount} older`;
        if (root.clearScope === "nonurgent") return `Clear ${root.selectedClearCount} non-urgent`;
        return `Clear ${root.selectedClearCount}`;
    }

    function openClearModal() {
        if (root.itemCount === 0) return;
        root.clearScope = "all";
        root.confirmingClear = true;
    }

    function confirmClearSelection() {
        if (root.selectedClearCount <= 0) return;
        const scope = root.clearScope;
        root.confirmingClear = false;
        if (scope === "older") root.clearOlderRequested();
        else if (scope === "nonurgent") root.clearNonUrgentRequested();
        else root.clearRequested();
    }

    function stepClearScope(delta) {
        const n = root.clearOptions.length;
        const idx = root.clearOptions.findIndex(o => o.scope === root.clearScope);
        for (let step = 1; step <= n; step++) {
            const candidate = root.clearOptions[((idx < 0 ? 0 : idx) + delta * step + n * 2) % n];
            if (candidate.count > 0) {
                root.clearScope = candidate.scope;
                return;
            }
        }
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
            Qt.callLater(() => modalOverlay.forceActiveFocus());
        } else {
            if (root.modalMounted) modalCloseTimer.restart();
            searchField.forceFocus();
        }
    }
    onSelectedClearCountChanged: {
        if (!root.confirmingClear || root.selectedClearCount > 0) return;
        const fallback = root.clearOptions.find(o => o.count > 0);
        if (fallback) root.clearScope = fallback.scope;
    }

    PanelNavigation {
        id: navigation
        list: groupList
        searchField: searchField
        tabs: filterTabs
        tabCount: 2
        modalOpen: root.confirmingClear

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
        surfaceHeight: Math.min(root.maxPanelHeight, contentColumn.implicitHeight + 40)
        onCloseRequested: {
            if (root.confirmingClear) root.confirmingClear = false;
            else root.requestClose();
        }
        onClosed: root.closeFinished()

        ColumnLayout {
            id: contentColumn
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

                M3Button {
                    Layout.alignment: Qt.AlignVCenter
                    label: DoNotDisturb.paused ? "Resume" : "Pause"
                    icon: DoNotDisturb.paused ? "notifications" : "notifications_off"
                    variant: DoNotDisturb.paused ? "tonal" : "text"
                    buttonHeight: 40
                    onClicked: root.dndToggleRequested()
                }

                M3Button {
                    Layout.alignment: Qt.AlignVCenter
                    label: "Clear"
                    icon: "delete_sweep"
                    variant: "outlined"
                    destructive: true
                    buttonHeight: 40
                    enabled: root.itemCount > 0
                    onClicked: root.openClearModal()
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

            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                NotificationTabs {
                    id: filterTabs
                    Layout.alignment: Qt.AlignVCenter
                    items: root.filterItems
                    currentIndex: root.filterIndex
                    onSelected: index => root.filterIndex = index
                }

                Item { Layout.fillWidth: true }

                M3SearchField {
                    id: searchField
                    Layout.alignment: Qt.AlignVCenter
                    Layout.preferredWidth: 280
                    Layout.minimumWidth: 180
                    placeholder: "Search notifications"
                    fieldHeight: 44
                    outlined: true
                    keyHandler: event => navigation.handleKey(event)
                    onTextChanged: root.query = text
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredHeight: root.listPreferredHeight
                Layout.minimumHeight: 176

                ListView {
                    id: groupList
                    anchors {
                        fill: parent
                        rightMargin: 10
                    }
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
                            ageFormatter: timestamp => root.formatAge(timestamp)
                            onHovered: (sceneX, sceneY) => navigation.hover(groupWrapper.index, sceneX, sceneY)
                            onSelectRequested: navigation.select(groupWrapper.index)
                            onRemoveRequested: id => root.removeRequested(id)
                        }
                    }
                }

                Rectangle {
                    id: listScrollbar
                    anchors {
                        right: parent.right
                        rightMargin: 1
                        top: parent.top
                        topMargin: 4
                        bottom: parent.bottom
                        bottomMargin: 20
                    }
                    width: 3
                    color: "transparent"
                    visible: groupList.contentHeight > groupList.height

                    Rectangle {
                        width: parent.width
                        radius: width / 2
                        height: Math.max(24, parent.height * groupList.height
                            / Math.max(1, groupList.contentHeight))
                        y: (parent.height - height) * Math.max(0, Math.min(1,
                            groupList.contentY
                            / Math.max(1, groupList.contentHeight - groupList.height)))
                        color: Appearance.withAlpha(Appearance.m3colors.m3outlineVariant, 0.9)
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

            }
        }

    }

    Item {
        id: modalOverlay
        anchors.fill: parent
        z: 11
        visible: root.modalMounted
        opacity: root.confirmingClear ? 1 : 0

        Keys.onShortcutOverride: event => {
            // Consume Escape so PanelSurface's Shortcut doesn't close the
            // whole panel while only the dialog should dismiss.
            if (event.key === Qt.Key_Escape) event.accepted = true;
        }

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Escape) {
                root.confirmingClear = false;
                event.accepted = true;
            } else if (event.key === Qt.Key_Down || event.key === Qt.Key_Right || event.key === Qt.Key_Tab) {
                root.stepClearScope(event.modifiers & Qt.ShiftModifier ? -1 : 1);
                event.accepted = true;
            } else if (event.key === Qt.Key_Up || event.key === Qt.Key_Left || event.key === Qt.Key_Backtab) {
                root.stepClearScope(-1);
                event.accepted = true;
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                root.confirmClearSelection();
                event.accepted = true;
            }
        }

        Behavior on opacity {
            NumberAnimation {
                duration: 160
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animationCurves.snappy
            }
        }

        Rectangle {
            anchors.fill: parent
            radius: 0
            color: Appearance.withAlpha(Appearance.m3colors.m3scrim, 0.4)

            MouseArea {
                anchors.fill: parent
                onClicked: root.confirmingClear = false
                onWheel: wheel => wheel.accepted = true
            }
        }

        Rectangle {
            id: clearDialog
            anchors.centerIn: parent
            // Overlay dialog: bounded by the window, not by the panel surface.
            width: Math.min(parent.width - 48, 460)
            height: dialogColumn.implicitHeight + 48
            radius: 28
            color: Appearance.m3colors.m3surfaceContainerHigh
            scale: root.confirmingClear ? 1 : 0.94
            clip: true

            Accessible.role: Accessible.Dialog
            Accessible.name: "Clear notifications"

            Behavior on scale {
                SpringAnimation { spring: 3.4; damping: 0.62 }
            }

            Behavior on height {
                NumberAnimation {
                    duration: 220
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Appearance.animationCurves.snappy
                }
            }

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
                onClicked: {}
                onWheel: wheel => wheel.accepted = true
            }

            ColumnLayout {
                id: dialogColumn
                anchors {
                    left: parent.left
                    right: parent.right
                    top: parent.top
                    margins: 24
                }
                spacing: 16

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 14

                    M3CookieBadge {
                        Layout.alignment: Qt.AlignTop
                        size: 44
                        points: 6
                        icon: "delete_sweep"
                        containerColor: Appearance.m3colors.m3errorContainer
                        iconColor: Appearance.m3colors.m3onErrorContainer
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 2

                        StyledText {
                            Layout.fillWidth: true
                            text: "Clear notifications"
                            font.pixelSize: 20
                            font.weight: 700
                            wrapMode: Text.Wrap
                            color: Appearance.m3colors.m3onSurface
                        }

                        StyledText {
                            Layout.fillWidth: true
                            text: `Choose what to remove · ${root.itemCount} in history`
                                + (root.criticalCount > 0 ? ` (${root.criticalCount} critical)` : "")
                            font.pixelSize: 12
                            wrapMode: Text.Wrap
                            color: Appearance.m3colors.m3onSurfaceVariant
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    Repeater {
                        model: root.clearOptions

                        delegate: Rectangle {
                            id: optionRow
                            required property var modelData
                            required property int index

                            readonly property bool selected: root.clearScope === modelData.scope
                            readonly property bool optionEnabled: modelData.count > 0

                            Layout.fillWidth: true
                            implicitHeight: optionRowLayout.implicitHeight + 24
                            radius: selected ? 20 : 14
                            color: selected
                                ? Appearance.m3colors.m3secondaryContainer
                                : "transparent"
                            opacity: optionEnabled ? 1 : 0.45
                            clip: true

                            Accessible.role: Accessible.RadioButton
                            Accessible.name: modelData.label
                            Accessible.description: modelData.detail
                            Accessible.checked: optionRow.selected

                            Behavior on color { ColorAnimation { duration: 180 } }
                            Behavior on radius { NumberAnimation { duration: 180 } }
                            Behavior on opacity { NumberAnimation { duration: 140 } }

                            Rectangle {
                                anchors.fill: parent
                                radius: parent.radius
                                color: Appearance.m3colors.m3onSurface
                                opacity: optionRow.optionEnabled
                                    ? optionMouse.pressed ? 0.1 : optionHover.hovered && !optionRow.selected ? 0.05 : 0
                                    : 0

                                Behavior on opacity { NumberAnimation { duration: 120 } }
                            }

                            RowLayout {
                                id: optionRowLayout
                                anchors {
                                    left: parent.left
                                    right: parent.right
                                    top: parent.top
                                    margins: 12
                                }
                                spacing: 12

                                MaterialSymbol {
                                    Layout.alignment: Qt.AlignTop
                                    Layout.topMargin: 1
                                    text: optionRow.modelData.icon
                                    iconSize: 20
                                    fill: optionRow.selected ? 1 : 0
                                    color: optionRow.selected
                                        ? Appearance.m3colors.m3onSecondaryContainer
                                        : Appearance.m3colors.m3onSurfaceVariant
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 2

                                    StyledText {
                                        Layout.fillWidth: true
                                        text: optionRow.modelData.label
                                        font.pixelSize: 14
                                        font.weight: 600
                                        wrapMode: Text.Wrap
                                        color: optionRow.selected
                                            ? Appearance.m3colors.m3onSecondaryContainer
                                            : Appearance.m3colors.m3onSurface
                                    }

                                    StyledText {
                                        Layout.fillWidth: true
                                        text: optionRow.modelData.detail
                                        font.pixelSize: 12
                                        wrapMode: Text.Wrap
                                        color: optionRow.selected
                                            ? Appearance.m3colors.m3onSecondaryContainer
                                            : Appearance.m3colors.m3onSurfaceVariant
                                        opacity: optionRow.selected ? 0.9 : 1
                                    }
                                }

                                // M3 radio indicator: outer ring + inner dot.
                                Rectangle {
                                    Layout.alignment: Qt.AlignVCenter
                                    implicitWidth: 20
                                    implicitHeight: 20
                                    radius: 10
                                    color: "transparent"
                                    border.width: 2
                                    border.color: optionRow.selected
                                        ? Appearance.m3colors.m3onSecondaryContainer
                                        : Appearance.m3colors.m3onSurfaceVariant

                                    Rectangle {
                                        anchors.centerIn: parent
                                        width: 10
                                        height: 10
                                        radius: 5
                                        color: Appearance.m3colors.m3onSecondaryContainer
                                        scale: optionRow.selected ? 1 : 0

                                        Behavior on scale {
                                            SpringAnimation { spring: 3.6; damping: 0.5 }
                                        }
                                    }
                                }
                            }

                            HoverHandler {
                                id: optionHover
                                enabled: optionRow.optionEnabled
                                cursorShape: Qt.PointingHandCursor
                            }

                            MouseArea {
                                id: optionMouse
                                anchors.fill: parent
                                enabled: optionRow.optionEnabled
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.clearScope = optionRow.modelData.scope
                            }
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: 4
                    spacing: 8

                    Item { Layout.fillWidth: true }

                    M3Button {
                        label: "Cancel"
                        variant: "text"
                        buttonHeight: 40
                        onClicked: root.confirmingClear = false
                    }

                    M3Button {
                        label: root.confirmClearLabel
                        icon: "delete"
                        variant: "filled"
                        destructive: true
                        buttonHeight: 40
                        enabled: root.selectedClearCount > 0
                        onClicked: root.confirmClearSelection()
                    }
                }
            }
        }
    }
}
