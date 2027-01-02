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

    signal closeFinished()

    property int filterIndex: 0
    property string query: ""
    property string toast: ""
    property var detailEntry: null
    // Expressive animation hierarchy (purpose -> duration, interruptible):
    //  1. Panel container: spring 0.96 -> 1, 300ms / 180ms (PanelSurface).
    //  2. Overlays: scrim fade 160ms + card spring 0.92/0.94 -> 1, ~260ms;
    //     mounted until the exit finishes, never clipped by visible.
    //  3. Content: staggered list reveal only on panel open (240ms snappy),
    //     empty-state fade + spring; no replay on search, filter or refresh.
    //  4. Micro feedback: toast spring 180ms, image fade 220ms, shared M3
    //     hover/press/radius 100-160ms.
    readonly property bool detailIsPin: root.detailEntry !== null
        && root.detailEntry.path !== undefined
    readonly property bool detailReady: root.detailEntry !== null
        && (root.detailIsPin
            ? Cliphist.decodedPath === root.detailEntry.path
            : Cliphist.decodedId === Cliphist.entryId(root.detailEntry))

    onDetailEntryChanged: {
        if (root.detailEntry !== null) {
            if (root.detailIsPin) Cliphist.decodePin(root.detailEntry);
            else Cliphist.decodeText(root.detailEntry);
            detailCloseTimer.stop();
            detailLayer.active = true;
            detailLayer.forceActiveFocus();
        } else {
            if (detailLayer.active) detailCloseTimer.restart();
            keyCatcher.forceActiveFocus();
        }
    }
    property bool closing: false
    property bool ready: false
    property bool refreshing: false
    property bool confirmingWipe: false
    property var pendingDeleteEntry: null
    property bool toastMounted: false
    property bool emptyMounted: true
    property bool opening: true
    property real refreshStartedAt: 0
    readonly property bool confirmOpen: root.confirmingWipe || root.pendingDeleteEntry !== null
    readonly property bool modalOpen: root.detailEntry !== null || root.confirmOpen

    readonly property bool pinMode: root.filterIndex === 3
    readonly property int textCount: Cliphist.entries.filter(entry => !Cliphist.entryIsImage(entry)).length
    readonly property int imageCount: Cliphist.entries.filter(entry => Cliphist.entryIsImage(entry)).length
    readonly property var filterItems: [
        { label: "All", icon: "all_inbox", count: Cliphist.entries.length },
        { label: "Text", icon: "text_fields", count: root.textCount },
        { label: "Images", icon: "image", count: root.imageCount },
        { label: "Pinned", icon: "push_pin", count: Cliphist.pins.length }
    ]
    readonly property var filteredEntries: {
        const needle = root.query.trim().toLowerCase();
        let list = Cliphist.entries;
        if (root.filterIndex === 1) list = list.filter(entry => !Cliphist.entryIsImage(entry));
        if (root.filterIndex === 2) list = list.filter(entry => Cliphist.entryIsImage(entry));
        if (needle.length === 0) return list;
        return list.filter(entry => Cliphist.entryText(entry).toLowerCase().includes(needle));
    }
    readonly property var filteredPins: {
        const needle = root.query.trim().toLowerCase();
        if (needle.length === 0) return Cliphist.pins;
        return Cliphist.pins.filter(pin =>
            `${pin.preview} ${pin.path} ${pin.mime}`.toLowerCase().includes(needle));
    }
    readonly property int visibleCount: root.pinMode ? root.filteredPins.length : root.filteredEntries.length

    function requestClose() {
        if (root.confirmOpen) {
            root.closeConfirm();
            return;
        }
        if (root.detailEntry !== null) {
            root.detailEntry = null;
            return;
        }
        if (root.closing) return;
        root.closing = true;
    }

    function closeConfirm() {
        root.confirmingWipe = false;
        root.pendingDeleteEntry = null;
    }

    function clearHistory() {
        root.confirmingWipe = false;
        root.detailEntry = null;
        root.query = "";
        searchField.text = "";
        root.filterIndex = 0;
        Cliphist.wipe();
        root.flash("History cleared");
    }

    function deletePendingEntry() {
        const entry = root.pendingDeleteEntry;
        if (entry === null) return;
        root.pendingDeleteEntry = null;
        Cliphist.deleteEntry(entry);
        root.flash("Deleted");
    }

    function copyDetailEntry() {
        const entry = root.detailEntry;
        if (entry === null) return;
        const isPin = root.detailIsPin;
        root.detailEntry = null;
        if (isPin) Cliphist.copyPin(entry);
        else Cliphist.copy(entry);
        root.requestClose();
    }

    function flash(message) {
        root.toast = message;
        toastTimer.restart();
    }

    function triggerRefresh() {
        if (root.refreshing) return;
        root.refreshing = true;
        root.refreshStartedAt = Date.now();
        refreshWatchdog.restart();
        Cliphist.refresh();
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

    function scrollActive(direction) {
        const list = root.pinMode ? pinList : historyList;
        const limit = Math.max(0, list.contentHeight - list.height);
        list.contentY = Math.max(0, Math.min(limit, list.contentY + direction * 72));
    }

    onFilterIndexChanged: navigation.clamp()
    onFilteredEntriesChanged: navigation.clamp()
    onFilteredPinsChanged: navigation.clamp()
    onVisibleCountChanged: {
        if (root.visibleCount === 0) {
            emptyCloseTimer.stop();
            root.emptyMounted = true;
        } else if (root.emptyMounted) {
            emptyCloseTimer.restart();
        }
    }
    onToastChanged: {
        if (root.toast.length > 0) {
            toastCloseTimer.stop();
            root.toastMounted = true;
        } else if (root.toastMounted) {
            toastCloseTimer.restart();
        }
    }
    onConfirmOpenChanged: {
        if (root.confirmOpen) {
            Qt.callLater(() => root.confirmingWipe
                ? clearHistoryDialog.forceActiveFocus()
                : deleteItemDialog.forceActiveFocus());
        } else if (root.detailEntry === null) {
            Qt.callLater(() => keyCatcher.forceActiveFocus());
        }
    }

    Connections {
        target: Cliphist
        function onRefreshed() { root.refreshFinished(); }
    }

    PanelNavigation {
        id: navigation
        list: root.pinMode ? pinList : historyList
        searchField: searchField
        tabs: filterTabs
        tabCount: 4
        modalOpen: root.modalOpen

        onActivated: index => {
            if (root.pinMode) {
                const pin = root.filteredPins[index];
                if (!pin) return;
                Cliphist.copyPin(pin);
            } else {
                const entry = root.filteredEntries[index];
                if (!entry) return;
                Cliphist.copy(entry);
            }
            root.requestClose();
        }
        onCloseRequested: root.requestClose()
        onModalDismissRequested: {
            root.detailEntry = null;
            root.confirmingWipe = false;
            root.pendingDeleteEntry = null;
        }
        onTabRequested: index => root.filterIndex = index
    }

    visible: true
    color: "transparent"
    WlrLayershell.namespace: "quickshell:clipboard"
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
            keyCatcher.forceActiveFocus();
        }
    }

    // List reveal only on initial open; model resets stay instant.
    Timer {
        id: revealTimer
        interval: 600
        onTriggered: root.opening = false
    }

    Timer {
        id: toastTimer
        interval: 1800
        onTriggered: root.toast = ""
    }

    Timer {
        id: toastCloseTimer
        interval: 180
        onTriggered: root.toastMounted = false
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
        id: detailCloseTimer
        interval: 220
        onTriggered: detailLayer.active = false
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
                title: "Clipboard"
                subtitle: `${root.visibleCount} ${root.visibleCount === 1 ? "item" : "items"}`
                icon: "content_paste"
                iconPoints: 6
                iconSize: 44
                titleSize: 22

                M3Button {
                    Layout.alignment: Qt.AlignVCenter
                    label: "Clear"
                    icon: "delete_sweep"
                    variant: "outlined"
                    buttonHeight: 40
                    destructive: true
                    enabled: Cliphist.entries.length > 0
                    onClicked: root.confirmingWipe = true
                }

                M3RefreshButton {
                    Layout.alignment: Qt.AlignVCenter
                    label: "Refresh clipboard"
                    refreshing: root.refreshing
                    onClicked: root.triggerRefresh()
                }

                M3IconButton {
                    implicitWidth: 40
                    implicitHeight: 40
                    icon: "close"
                    label: "Close clipboard"
                    onClicked: root.requestClose()
                }
            }

            M3SearchField {
                id: searchField
                Layout.fillWidth: true
                placeholder: "Search clipboard"
                keyHandler: event => navigation.handleKey(event)
                onTextChanged: root.query = text
            }

            M3SectionSwitch {
                id: filterTabs
                Layout.alignment: Qt.AlignLeft
                Layout.preferredWidth: Math.min(parent.width, filterTabs.adaptiveContentWidth)
                adaptiveSegments: true
                items: root.filterItems
                currentIndex: root.filterIndex
                onSelected: index => root.filterIndex = index
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                ListView {
                    id: historyList
                    anchors {
                        fill: parent
                        rightMargin: 10
                    }
                    visible: !root.pinMode
                    clip: true
                    spacing: 8
                    bottomMargin: 16
                    boundsBehavior: Flickable.StopAtBounds
                    model: root.filteredEntries
                    PanelWheelHandler { flickable: historyList }

                    add: Transition {
                        NumberAnimation {
                            property: "opacity"; from: 0; to: 1; duration: 200
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Appearance.animationCurves.snappy
                        }
                    }
                    populate: Transition {
                        NumberAnimation {
                            property: "opacity"
                            from: root.opening ? 0 : 1
                            to: 1
                            duration: root.opening ? 240 : 1
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Appearance.animationCurves.snappy
                        }
                    }
                    delegate: Item {
                        id: entryWrapper
                        required property int index
                        required property var modelData

                        width: ListView.view.width
                        implicitHeight: entryCard.implicitHeight

                        ClipEntryCard {
                            id: entryCard
                            width: parent.width
                            entry: entryWrapper.modelData
                            selected: navigation.selectedIndex === entryWrapper.index
                            onHovered: (sceneX, sceneY) => navigation.hover(entryWrapper.index, sceneX, sceneY)
                            onSelectRequested: navigation.select(entryWrapper.index)
                            onCopyRequested: {
                                Cliphist.copy(entryCard.entry);
                                root.requestClose();
                            }
                            pinned: Cliphist.isPinned(entryCard.entry)
                            onPinRequested: {
                                const wasPinned = Cliphist.isPinned(entryCard.entry);
                                Cliphist.pin(entryCard.entry);
                                root.flash(wasPinned ? "Unpinned" : "Pinned");
                            }
                            onViewRequested: root.detailEntry = entryCard.entry
                            onDeleteRequested: root.pendingDeleteEntry = entryCard.entry
                        }
                    }
                }

                ListView {
                    id: pinList
                    anchors {
                        fill: parent
                        rightMargin: 10
                    }
                    visible: root.pinMode
                    clip: true
                    spacing: 8
                    bottomMargin: 16
                    boundsBehavior: Flickable.StopAtBounds
                    model: root.pinMode ? root.filteredPins : []
                    PanelWheelHandler { flickable: pinList }

                    add: Transition {
                        NumberAnimation {
                            property: "opacity"; from: 0; to: 1; duration: 200
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Appearance.animationCurves.snappy
                        }
                    }
                    populate: Transition {
                        NumberAnimation {
                            property: "opacity"
                            from: root.opening ? 0 : 1
                            to: 1
                            duration: root.opening ? 240 : 1
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Appearance.animationCurves.snappy
                        }
                    }
                    delegate: Item {
                        id: pinWrapper
                        required property int index
                        required property var modelData

                        width: ListView.view.width
                        implicitHeight: pinCardItem.implicitHeight

                        ClipPinCard {
                            id: pinCardItem
                            width: parent.width
                            pin: pinWrapper.modelData
                            selected: navigation.selectedIndex === pinWrapper.index
                            onHovered: (sceneX, sceneY) => navigation.hover(pinWrapper.index, sceneX, sceneY)
                            onSelectRequested: navigation.select(pinWrapper.index)
                            onCopyRequested: {
                                Cliphist.copyPin(pinCardItem.pin);
                                root.requestClose();
                            }
                            onUnpinRequested: {
                                Cliphist.unpin(pinCardItem.pin);
                                root.flash("Unpinned");
                            }
                            onViewRequested: root.detailEntry = pinCardItem.pin
                        }
                    }
                }

                Rectangle {
                    id: listScrollbar
                    property var activeList: root.pinMode ? pinList : historyList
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
                    visible: activeList.contentHeight > activeList.height

                    Rectangle {
                        width: parent.width
                        radius: width / 2
                        height: Math.max(24, parent.height * listScrollbar.activeList.height
                            / Math.max(1, listScrollbar.activeList.contentHeight))
                        y: (parent.height - height) * Math.max(0, Math.min(1,
                            listScrollbar.activeList.contentY
                            / Math.max(1, listScrollbar.activeList.contentHeight - listScrollbar.activeList.height)))
                        color: Appearance.withAlpha(Appearance.m3colors.m3outlineVariant, 0.9)
                    }
                }

                ColumnLayout {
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
                        points: 7
                        icon: root.pinMode ? "push_pin" : "content_paste_off"
                    }

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: root.query.trim().length > 0
                            ? "No matches"
                            : root.pinMode ? "Nothing pinned" : "Clipboard is empty"
                        font.pixelSize: 15
                        font.weight: 600
                        color: Appearance.m3colors.m3onSurface
                    }

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: root.query.trim().length > 0
                            ? `Nothing matches “${root.query.trim()}”`
                            : root.pinMode
                                ? "Pin an item to keep it here"
                                : "Copy something and it will appear here"
                        font.pixelSize: 12
                        color: Appearance.m3colors.m3onSurfaceVariant
                    }
                }

            }
        }

        Item {
            id: keyCatcher
            anchors.fill: parent
            focus: true
            Keys.onPressed: event => {
                if (navigation.handleKey(event)) event.accepted = true;
            }
        }

        Rectangle {
            anchors {
                horizontalCenter: parent.horizontalCenter
                bottom: parent.bottom
                bottomMargin: 20
            }
            z: 10
            implicitWidth: toastText.implicitWidth + 32
            implicitHeight: 40
            radius: 20
            color: Appearance.m3colors.m3inverseSurface
            opacity: root.toast.length > 0 ? 1 : 0
            scale: root.toast.length > 0 ? 1 : 0.92
            visible: root.toastMounted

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

            StyledText {
                id: toastText
                anchors.centerIn: parent
                text: root.toast
                font.pixelSize: 12
                font.weight: 600
                color: Appearance.m3colors.m3inverseOnSurface
            }
        }

        Item {
            id: detailLayer
            anchors.fill: parent
            visible: detailLayer.active
            z: 100
            focus: true

            property bool active: false

            Keys.onShortcutOverride: event => {
                if (event.key === Qt.Key_Escape) event.accepted = true;
            }

            Keys.onPressed: event => {
                if (event.key === Qt.Key_Escape) {
                    root.detailEntry = null;
                    event.accepted = true;
                } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                    root.copyDetailEntry();
                    event.accepted = true;
                }
            }

            Rectangle {
                anchors.fill: parent
                color: Appearance.withAlpha(Appearance.m3colors.m3scrim, 0.45)
                opacity: detailLayer.active ? 1 : 0

                Behavior on opacity {
                    NumberAnimation {
                        duration: 160
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Appearance.animationCurves.snappy
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: root.detailEntry = null
                    onWheel: wheel => wheel.accepted = true
                }
            }

            M3Card {
                id: detailCard
                anchors.centerIn: parent
                width: Math.min(560, parent.width - 48)
                height: Math.min(parent.height - 96, detailColumn.implicitHeight + 48)
                padding: 0
                radius: 28
                opacity: root.detailEntry !== null ? 1 : 0
                scale: root.detailEntry !== null ? 1 : 0.94

                Behavior on opacity {
                    NumberAnimation {
                        duration: 180
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Appearance.animationCurves.snappy
                    }
                }
                Behavior on scale {
                    SpringAnimation { spring: 3.2; damping: 0.62 }
                }
                Behavior on radius {
                    NumberAnimation {
                        duration: 240
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Appearance.animationCurves.microBounce
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.AllButtons
                    onClicked: {}
                    onWheel: wheel => wheel.accepted = true
                }

                ColumnLayout {
                    id: detailColumn
                    anchors {
                        top: parent.top
                        left: parent.left
                        right: parent.right
                        margins: 24
                    }
                    spacing: 12

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.rightMargin: 32
                        spacing: 10

                        M3CookieBadge {
                            size: 40
                            points: 4
                            icon: "subject"
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1

                            StyledText {
                                text: root.detailIsPin ? "Pinned text" : "Text"
                                font.pixelSize: 16
                                font.weight: 600
                                color: Appearance.m3colors.m3onSurface
                            }

                            StyledText {
                                text: root.detailReady
                                    ? `${Cliphist.decodedText.length} characters`
                                    : "Loading…"
                                font.pixelSize: 10
                                color: Appearance.m3colors.m3onSurfaceVariant
                                opacity: 0.7
                            }
                        }

                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: Math.min(280, Math.max(96, detailText.implicitHeight + 24))
                        radius: 16
                        color: Appearance.withAlpha(Appearance.m3colors.m3surfaceContainerHighest, 0.55)
                        clip: true

                        Flickable {
                            id: detailFlick
                            anchors.fill: parent
                            anchors.margins: 12
                            clip: true
                            contentWidth: width
                            contentHeight: detailText.implicitHeight
                            boundsBehavior: Flickable.StopAtBounds

                            StyledText {
                                id: detailText
                                width: detailFlick.width - 8
                                text: root.detailReady
                                    ? Cliphist.decodedText
                                    : root.detailEntry ? "Loading…" : ""
                                textFormat: Text.PlainText
                                wrapMode: Text.Wrap
                                font.pixelSize: 13
                                lineHeight: 1.4
                                color: Appearance.m3colors.m3onSurface
                            }
                        }

                        Rectangle {
                            anchors {
                                top: detailFlick.top
                                bottom: detailFlick.bottom
                                right: parent.right
                                rightMargin: 4
                            }
                            width: 3
                            color: "transparent"
                            visible: detailFlick.contentHeight > detailFlick.height

                            Rectangle {
                                width: parent.width
                                radius: width / 2
                                height: Math.max(24, parent.height * detailFlick.height
                                    / Math.max(1, detailFlick.contentHeight))
                                y: (parent.height - height) * detailFlick.contentY
                                    / Math.max(1, detailFlick.contentHeight - detailFlick.height)
                                color: Appearance.withAlpha(Appearance.m3colors.m3outlineVariant, 0.9)
                            }
                        }
                    }

                    RowLayout {
                        Layout.alignment: Qt.AlignRight
                        spacing: 12

                        M3Button {
                            label: "Close"
                            variant: "text"
                            buttonHeight: 40
                            onClicked: root.detailEntry = null
                        }

                        M3Button {
                            label: "Copy"
                            icon: "content_copy"
                            variant: "filled"
                            buttonHeight: 40
                            onClicked: root.copyDetailEntry()
                        }
                    }
                }

                M3IconButton {
                    anchors {
                        top: parent.top
                        right: parent.right
                        topMargin: 16
                        rightMargin: 16
                    }
                    z: 2
                    implicitWidth: 32
                    implicitHeight: 32
                    iconSize: 18
                    icon: "close"
                    label: "Close text"
                    onClicked: root.detailEntry = null
                }
            }

        }

        ClearClipboardDialog {
            id: clearHistoryDialog
            anchors.fill: parent
            z: 11
            open: root.confirmingWipe
            entryCount: Cliphist.entries.length
            pinCount: Cliphist.pins.length
            onDismissed: root.closeConfirm()
            onConfirmed: root.clearHistory()
        }

        DeleteClipboardItemDialog {
            id: deleteItemDialog
            anchors.fill: parent
            z: 11
            open: root.pendingDeleteEntry !== null
            entry: root.pendingDeleteEntry
            onDismissed: root.closeConfirm()
            onConfirmed: root.deletePendingEntry()
        }

    }
}
