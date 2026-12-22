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
    property bool closing: false
    property bool ready: false

    readonly property bool pinMode: root.filterIndex === 3
    readonly property var filterItems: [
        { label: "All" },
        { label: "Text" },
        { label: "Images" },
        { label: "Pinned" }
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
        if (root.closing) return;
        root.closing = true;
    }

    function flash(message) {
        root.toast = message;
        toastTimer.restart();
    }

    function scrollActive(direction) {
        const list = root.pinMode ? pinList : historyList;
        const limit = Math.max(0, list.contentHeight - list.height);
        list.contentY = Math.max(0, Math.min(limit, list.contentY + direction * 72));
    }

    onFilterIndexChanged: navigation.clamp()
    onFilteredEntriesChanged: navigation.clamp()
    onFilteredPinsChanged: navigation.clamp()

    PanelNavigation {
        id: navigation
        list: root.pinMode ? pinList : historyList
        searchField: searchField
        tabs: filterTabs
        tabCount: 4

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

    Component.onCompleted: readyTimer.start()

    Timer {
        id: readyTimer
        interval: 16
        onTriggered: {
            root.ready = true;
            navigation.clamp();
        }
    }

    Timer {
        id: toastTimer
        interval: 1800
        onTriggered: root.toast = ""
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
                iconPoints: 7 // M3E Cookie7Sided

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

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                M3SegmentedButton {
                    id: filterTabs
                    items: root.filterItems
                    currentIndex: root.filterIndex
                    onSelected: index => root.filterIndex = index
                }

                Item { Layout.fillWidth: true }

                M3IconButton {
                    implicitWidth: 40
                    implicitHeight: 40
                    icon: "refresh"
                    label: "Refresh clipboard"
                    onClicked: Cliphist.refresh()
                }

                M3IconButton {
                    visible: !root.pinMode
                    implicitWidth: 40
                    implicitHeight: 40
                    icon: "delete_sweep"
                    label: "Wipe clipboard history"
                    onClicked: {
                        Cliphist.wipe();
                        root.flash("History wiped");
                    }
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                ListView {
                    id: historyList
                    anchors.fill: parent
                    visible: !root.pinMode
                    clip: true
                    spacing: 10
                    boundsBehavior: Flickable.StopAtBounds
                    model: root.filteredEntries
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
                            onHovered: navigation.hover(entryWrapper.index)
                            onSelectRequested: navigation.select(entryWrapper.index)
                            onCopyRequested: {
                                Cliphist.copy(entryCard.entry);
                                root.requestClose();
                            }
                            onPinRequested: {
                                Cliphist.pin(entryCard.entry);
                                root.flash("Pinned");
                            }
                            onDeleteRequested: {
                                Cliphist.deleteEntry(entryCard.entry);
                                root.flash("Deleted");
                            }
                        }
                    }
                }

                ListView {
                    id: pinList
                    anchors.fill: parent
                    visible: root.pinMode
                    clip: true
                    spacing: 10
                    boundsBehavior: Flickable.StopAtBounds
                    model: root.pinMode ? root.filteredPins : []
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
                            onHovered: navigation.hover(pinWrapper.index)
                            onSelectRequested: navigation.select(pinWrapper.index)
                            onCopyRequested: {
                                Cliphist.copyPin(pinCardItem.pin);
                                root.requestClose();
                            }
                            onUnpinRequested: {
                                Cliphist.unpin(pinCardItem.pin);
                                root.flash("Unpinned");
                            }
                        }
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
            visible: opacity > 0

            Behavior on opacity {
                NumberAnimation { duration: 160 }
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
    }
}
