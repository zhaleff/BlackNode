import qs.modules.common
import qs.modules.common.widgets
import qs.modules.bn.common
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

/**
 * What's New panel: reads the repository's whatnews.json, lists entries from
 * newest to oldest and lets keyboard or mouse expand each one.
 */
PanelWindow {
    id: root

    signal closeFinished()

    property bool ready: false
    property bool closing: false
    property bool loaded: false
    property string loadError: ""
    property var entries: []
    property string expandedId: ""
    property bool refreshing: false
    property string activeCategory: "all"

    readonly property int maxAgeDays: 10
    readonly property string newsPath: `${Directories.home}/BlackNode/whatnews.json`
    readonly property var categoryDefs: [
        { key: "all", label: "All", icon: "apps" },
        { key: "feature", label: "Feature", icon: "auto_awesome" },
        { key: "fix", label: "Fix", icon: "bug_report" },
        { key: "style", label: "Style", icon: "palette" }
    ]
    readonly property var visibleCategories: root.categoryDefs.filter(def =>
        def.key === "all" || root.entries.some(entry => root.matchesCategory(entry, def.key)))
    readonly property var filteredEntries: root.entries.filter(entry =>
        root.matchesCategory(entry, root.activeCategory))

    function matchesCategory(entry, key) {
        if (key === "all") return true;
        const severity = String(entry?.severity ?? "").toLowerCase();
        if (key === "style") return severity === "style" || severity === "change";
        return severity === key;
    }

    function triggerReload() {
        if (root.refreshing) return;
        root.refreshing = true;
        refreshTimer.restart();
        newsFile.reload();
    }

    function cutoffDate() {
        const cutoff = new Date();
        cutoff.setDate(cutoff.getDate() - root.maxAgeDays);
        const month = String(cutoff.getMonth() + 1).padStart(2, "0");
        const day = String(cutoff.getDate()).padStart(2, "0");
        return `${cutoff.getFullYear()}-${month}-${day}`;
    }

    function requestClose() {
        if (root.closing) return;
        root.closing = true;
    }

    function applyNews(raw) {
        try {
            const parsed = JSON.parse(raw);
            const cutoff = root.cutoffDate();
            const list = Array.isArray(parsed?.entries) ? parsed.entries : [];
            root.entries = list
                .filter(entry => entry
                    && (String(entry.date ?? "").length === 0 || String(entry.date) >= cutoff))
                .slice()
                .sort((a, b) => String(b.date ?? "").localeCompare(String(a.date ?? "")))
                .map((entry, index) => {
                    const copy = Object.assign({}, entry);
                    copy.id = entry.id ?? `entry-${index}`;
                    return copy;
                });
            root.loadError = "";
        } catch (error) {
            root.entries = [];
            root.loadError = "Could not read whatnews.json";
        }
        root.loaded = true;
        navigation.clamp();
    }

    onEntriesChanged: {
        if (!root.visibleCategories.some(def => def.key === root.activeCategory))
            root.activeCategory = "all";
        navigation.clamp();
    }
    onFilteredEntriesChanged: navigation.clamp()

    PanelNavigation {
        id: navigation
        list: newsList

        onActivated: index => {
            const entry = root.filteredEntries[index];
            if (!entry) return;
            root.expandedId = root.expandedId === entry.id ? "" : entry.id;
        }
        onCloseRequested: root.requestClose()
    }

    visible: true
    color: "transparent"
    WlrLayershell.namespace: "quickshell:whatsnew"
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
            keyCatcher.forceActiveFocus();
        }
    }

    // Keep the loading indicator visible long enough to register after a
    // local file reload, which can finish in the same frame as the click.
    Timer {
        id: refreshTimer
        interval: 1400
        onTriggered: root.refreshing = false
    }

    FileView {
        id: newsFile
        path: root.newsPath
        watchChanges: true
        onLoaded: root.applyNews(newsFile.text())
        onFileChanged: reload()
        onLoadFailed: error => {
            root.entries = [];
            root.loaded = true;
            root.loadError = "Could not read whatnews.json";
        }
    }

    PanelSurface {
        anchors.fill: parent
        opened: root.ready && !root.closing
        surfaceWidth: Math.min(parent.width - 64, 760)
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
                title: "What's New"
                subtitle: root.refreshing
                    ? "Refreshing..."
                    : root.loadError.length > 0
                        ? root.loadError
                        : !root.loaded
                            ? "Loading..."
                            : `${root.entries.length} update${root.entries.length === 1 ? "" : "s"}`
                icon: "new_releases"
                iconPoints: 7 // M3E Cookie7Sided

                M3RefreshButton {
                    label: "Reload What's New"
                    refreshing: root.refreshing
                    onClicked: root.triggerReload()
                }

                M3IconButton {
                    implicitWidth: 40
                    implicitHeight: 40
                    icon: "close"
                    label: "Close What's New"
                    onClicked: root.requestClose()
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                visible: root.visibleCategories.length > 0

                Repeater {
                    model: root.visibleCategories

                    delegate: M3FilterChip {
                        id: categoryChip
                        required property var modelData

                        label: categoryChip.modelData.label
                        icon: categoryChip.modelData.icon
                        selected: root.activeCategory === categoryChip.modelData.key
                        onClicked: {
                            root.activeCategory = categoryChip.modelData.key;
                            root.expandedId = "";
                            navigation.select(0);
                        }
                    }
                }

                Item { Layout.fillWidth: true }
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                ListView {
                    id: newsList
                    PanelWheelHandler { flickable: newsList }
                    anchors.fill: parent
                    clip: true
                    spacing: 2
                    bottomMargin: 16
                    boundsBehavior: Flickable.StopAtBounds
                    model: root.filteredEntries

                    delegate: Item {
                        id: entryWrapper
                        required property int index
                        required property var modelData

                        width: ListView.view.width
                        implicitHeight: entryItem.implicitHeight

                        WhatsNewEntry {
                            id: entryItem
                            width: parent.width
                            entry: entryWrapper.modelData
                            index: entryWrapper.index
                            count: root.filteredEntries.length
                            selected: navigation.selectedIndex === entryWrapper.index
                            expanded: root.expandedId === entryWrapper.modelData.id
                            onHovered: (sceneX, sceneY) => navigation.hover(entryWrapper.index, sceneX, sceneY)
                            onExpandRequested: {
                                navigation.select(entryWrapper.index);
                                root.expandedId = root.expandedId === entryWrapper.modelData.id
                                    ? ""
                                    : entryWrapper.modelData.id;
                            }
                        }
                    }
                }

                Rectangle {
                    anchors {
                        left: parent.left
                        right: parent.right
                        bottom: parent.bottom
                    }
                    height: 28
                    visible: root.filteredEntries.length > 0
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: "transparent" }
                        GradientStop { position: 1.0; color: Appearance.m3colors.m3surface }
                    }
                }

                ColumnLayout {
                    anchors.centerIn: parent
                    width: parent.width
                    visible: root.filteredEntries.length === 0
                    spacing: 10

                    M3LoadingIndicator {
                        Layout.alignment: Qt.AlignHCenter
                        visible: !root.loaded
                        contained: false
                        size: 64
                        running: !root.loaded && root.ready && !root.closing
                        label: "Loading What's New"
                    }

                    M3CookieBadge {
                        Layout.alignment: Qt.AlignHCenter
                        visible: root.loaded
                        size: 56
                        points: 7
                        icon: root.loadError.length > 0 ? "error" : "campaign"
                        containerColor: root.loadError.length > 0
                            ? Appearance.m3colors.m3errorContainer
                            : Appearance.m3colors.m3primaryContainer
                        iconColor: root.loadError.length > 0
                            ? Appearance.m3colors.m3onErrorContainer
                            : Appearance.m3colors.m3onPrimaryContainer
                    }

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: root.loadError.length > 0
                            ? "Could not load What's New"
                            : root.loaded
                                ? (root.entries.length > 0 ? "No matches" : "Nothing new yet")
                                : "Loading..."
                        font.pixelSize: 15
                        font.weight: 600
                        color: Appearance.m3colors.m3onSurface
                    }

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        visible: root.loadError.length > 0 || root.loaded
                        text: root.loadError.length > 0
                            ? "Check whatnews.json in the BlackNode folder"
                            : root.entries.length > 0
                                ? "Try another category"
                                : "Updates will show up here"
                        font.pixelSize: 12
                        color: Appearance.m3colors.m3onSurfaceVariant
                    }

                    M3Button {
                        Layout.alignment: Qt.AlignHCenter
                        visible: root.loadError.length > 0
                        enabled: !root.refreshing
                        label: "Retry"
                        icon: "refresh"
                        variant: "tonal"
                        buttonHeight: 36
                        iconSize: 16
                        labelSize: 12
                        onClicked: root.triggerReload()
                    }
                }
            }

            StyledText {
                Layout.alignment: Qt.AlignHCenter
                text: "↑↓ move · Enter expand · Esc close"
                font.pixelSize: 10
                color: Appearance.m3colors.m3onSurfaceVariant
                opacity: 0.6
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
    }
}
