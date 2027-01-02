// Adapted from end-4/dots-hyprland (Quickshell ii), modules/ii/overview/SearchWidget.qml
// and SearchBar.qml. Copyright (c) end-4 and contributors. Licensed under GPL-3.0.
// https://github.com/end-4/dots-hyprland

import qs.modules.common
import qs.modules.common.widgets
import qs.modules.bn.common
import qs.services
import "LauncherCommands.js" as Commands
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

/**
 * Top command pill adapted from end-4's overview search: collapsed it only
 * fits the search field; typing expands it and reveals results. Plain text
 * filters applications, while a leading "/" or ";" opens the command tree
 * (for example "/audio") as a list capped at six visible rows.
 */
PanelWindow {
    id: root

    signal closeFinished()

    property string initialQuery: ""
    property bool ready: false
    property bool closing: false
    property var results: []
    property var pendingConfirm: null
    property bool bookmarkDialogOpen: false
    property string bookmarkName: ""
    property string bookmarkUrl: ""
    property string bookmarkError: ""

    readonly property string query: searchField.textInput.text
    readonly property string prefix: root.query.startsWith("/") ? "/" : root.query.startsWith(";") ? ";" : ""
    readonly property bool commandMode: root.prefix.length > 0
    readonly property bool showResults: root.query.length > 0
    readonly property var commandTree: Commands.buildTree(Quickshell.shellPath(""))
    readonly property int maxVisibleRows: 6
    readonly property real rowHeight: 48
    readonly property real rowSpacing: 2
    readonly property real listVerticalMargin: 16
    readonly property real maxListHeight: root.maxVisibleRows * root.rowHeight
        + (root.maxVisibleRows - 1) * root.rowSpacing
        + root.listVerticalMargin * 2
    readonly property bool opened: root.ready && !root.closing
    readonly property string placeholderText: "Search apps or type / for commands"
    readonly property real collapsedInputWidth: placeholderMetrics.advanceWidth + 8
    readonly property real expandedInputWidth: 430
    readonly property string highlightQuery: {
        const text = root.query;
        if (!root.commandMode) return text;
        const parts = text.slice(1).trim().split(/\s+/).filter(Boolean);
        return parts.length > 0 ? parts[parts.length - 1] : "";
    }

    function searchApps(rawQuery) {
        const needle = rawQuery.trim().toLowerCase();
        if (needle.length === 0) return [];
        const seen = new Set();
        const matches = [];
        for (const entry of DesktopEntries.applications.values) {
            if (!entry || seen.has(entry.id)) continue;
            seen.add(entry.id);
            const name = String(entry.name ?? "").toLowerCase();
            const generic = String(entry.genericName ?? "").toLowerCase();
            const comment = String(entry.comment ?? "").toLowerCase();
            if (!name.includes(needle) && !generic.includes(needle) && !comment.includes(needle)) continue;
            let score = 1;
            if (name === needle) score = 4;
            else if (name.startsWith(needle)) score = 3;
            else if (name.split(/\s+/).some(word => word.startsWith(needle))) score = 2;
            matches.push({ score, entry });
        }
        matches.sort((a, b) => b.score - a.score || String(a.entry.name).localeCompare(String(b.entry.name)));
        return matches.map(match => ({
            type: "app",
            title: match.entry.name,
            subtitle: match.entry.comment ?? "",
            icon: match.entry.icon ?? "",
            entry: match.entry
        }));
    }

    function refresh(rawQuery) {
        const text = typeof rawQuery === "string" ? rawQuery : searchField.textInput.text;
        const isCommand = text.startsWith("/") || text.startsWith(";");

        if (root.pendingConfirm) {
            root.results = [
                { type: "confirmCancel", title: "Cancel", subtitle: "Go back without changing anything", icon: "arrow_back" },
                { type: "confirmRun", title: root.pendingConfirm.node.title, subtitle: root.pendingConfirm.node.confirm,
                    icon: root.pendingConfirm.node.icon, danger: true }
            ];
        } else if (isCommand) {
            const body = text.slice(1);
            const clean = String(body ?? "").trim();
            const resolved = clean.length === 0
                ? { path: [], results: root.commandTree }
                : Commands.resolve(clean, root.commandTree);
            root.results = resolved.results.map(node => ({
                type: "command",
                title: node.title ?? "",
                subtitle: node.subtitle ?? "",
                icon: node.icon ?? "terminal",
                node: node,
                path: resolved.path
            }));
            if (resolved.results.length === 1 && (resolved.results[0].dynamic === "bookmarkOpen" || resolved.results[0].dynamic === "bookmarkRemove")) {
                const removing = resolved.results[0].dynamic === "bookmarkRemove";
                const needle = clean.toLowerCase().split(/\s+/).slice(2).join(" ");
                const matches = Bookmarks.items.filter(item =>
                    !needle || `${item.title} ${item.url}`.toLowerCase().includes(needle));
                if (matches.length === 0) {
                    root.results = [{
                        type: "bookmarkEmpty",
                        title: "No saved bookmarks",
                        subtitle: "Use /bookmark add to save a URL",
                        icon: "bookmark_border"
                    }];
                } else {
                    root.results = matches.map(bookmark => ({
                        type: removing ? "bookmarkRemove" : "bookmarkOpen",
                        title: bookmark.title,
                        subtitle: bookmark.url,
                        icon: removing ? "delete" : "bookmark",
                        url: bookmark.url
                    }));
                }
            }
        } else {
            root.results = root.searchApps(text);
        }

        navigation.selectedIndex = root.results.length > 0 ? 0 : -1;
        if (resultList) resultList.contentY = 0;
    }

    function requestClose() {
        if (root.bookmarkDialogOpen) {
            root.bookmarkDialogOpen = false;
            searchField.forceFocus();
            return;
        }
        if (root.closing) return;
        root.closing = true;
    }

    function saveBookmark() {
        if (!Bookmarks.validUrl(root.bookmarkUrl)) {
            root.bookmarkError = "Enter a valid http:// or https:// URL";
            bookmarkUrlField.forceFocus();
            return;
        }
        if (!Bookmarks.add(root.bookmarkName, root.bookmarkUrl)) {
            root.bookmarkError = "This URL is already saved";
            bookmarkUrlField.forceFocus();
            return;
        }
        root.bookmarkDialogOpen = false;
        root.bookmarkError = "";
        root.bookmarkName = "";
        root.bookmarkUrl = "";
        root.refresh();
        searchField.forceFocus();
    }

    function enterCommand(item) {
        const text = searchField.textInput.text;
        const prefixChar = text.startsWith("/") ? "/" : ";";
        const parts = item.path.concat(item.node.name);
        searchField.setText(prefixChar + parts.join(" ") + " ");
    }

    function stepBackCommand() {
        const text = searchField.textInput.text;
        if (text.length <= 1) return false;
        const prefixChar = text.charAt(0);
        const tokens = text.slice(1).trim().split(/\s+/).filter(Boolean);
        if (tokens.length === 0) return false;
        tokens.pop();
        searchField.setText(tokens.length > 0
            ? prefixChar + tokens.join(" ") + " "
            : prefixChar);
        return true;
    }

    function runAction(action) {
        Quickshell.execDetached(action);
        root.requestClose();
    }

    function activate(item) {
        if (!item) return;
        if (item.type === "app") {
            item.entry.execute();
            root.requestClose();
            return;
        }
        if (item.type === "command" && item.node?.dynamic === "bookmarkAdd") {
            root.bookmarkName = "";
            root.bookmarkUrl = "";
            root.bookmarkError = "";
            root.bookmarkDialogOpen = true;
            Qt.callLater(() => bookmarkNameField.forceFocus());
            return;
        }
        if (item.type === "command"
            && (item.node?.dynamic === "bookmarkOpen" || item.node?.dynamic === "bookmarkRemove")) {
            root.enterCommand(item);
            return;
        }
        if (item.type === "bookmarkOpen") {
            Bookmarks.open(item.url);
            root.requestClose();
            return;
        }
        if (item.type === "bookmarkRemove") {
            Bookmarks.remove(item.url);
            root.refresh();
            return;
        }
        if (item.type === "bookmarkEmpty") return;
        if (item.type === "confirmCancel") {
            root.pendingConfirm = null;
            root.refresh();
            return;
        }
        if (item.type === "confirmRun") {
            const action = root.pendingConfirm?.node?.action;
            root.pendingConfirm = null;
            if (action) root.runAction(action);
            return;
        }
        if (item.type !== "command") return;
        const node = item.node;
        if (node.children && node.children.length > 0) {
            root.enterCommand(item);
            return;
        }
        if (node.confirm) {
            root.pendingConfirm = { node: node };
            root.refresh();
            return;
        }
        if (node.action) root.runAction(node.action);
    }

    visible: true
    color: "transparent"
    WlrLayershell.namespace: "quickshell:launcher"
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

    PanelNavigation {
        id: navigation
        list: resultList
        searchField: searchField
        modalOpen: root.pendingConfirm !== null || root.bookmarkDialogOpen
        onActivated: index => root.activate(root.results[index])
        onCloseRequested: root.requestClose()
        onModalDismissRequested: {
            root.pendingConfirm = null;
            root.refresh();
        }
    }

    TextMetrics {
        id: placeholderMetrics
        font.family: Appearance.font.family.main
        font.pixelSize: 16
        text: root.placeholderText
    }

    onCommandModeChanged: badgePulse.restart()

    SequentialAnimation {
        id: badgePulse
        NumberAnimation {
            target: modeBadge
            property: "scale"
            to: 1.08
            duration: 140
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.animationCurves.emphasizedDecel
        }
        NumberAnimation {
            target: modeBadge
            property: "scale"
            to: 1
            duration: 240
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.animationCurves.emphasizedDecel
        }
    }

    Rectangle {
        anchors.fill: parent
        color: Appearance.m3colors.m3scrim
        opacity: root.opened ? 0.32 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: root.closing ? 150 : 200
                easing.type: Easing.OutCubic
            }
        }

        MouseArea {
            anchors.fill: parent
            onClicked: root.requestClose()
        }
    }

    Rectangle {
        id: surface
        anchors {
            top: parent.top
            horizontalCenter: parent.horizontalCenter
            topMargin: 72
        }
        width: columnLayout.implicitWidth
        height: columnLayout.implicitHeight
        radius: 28
        color: Appearance.m3colors.m3surface
        clip: true
        opacity: root.opened ? 1 : 0
        scale: root.opened ? 1 : 0.94
        transformOrigin: Item.Top

        Behavior on width {
            enabled: root.ready && !root.closing
            NumberAnimation {
                duration: 300
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animationCurves.emphasizedDecel
            }
        }
        Behavior on height {
            enabled: root.ready && !root.closing
            NumberAnimation {
                duration: 300
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animationCurves.emphasizedDecel
            }
        }
        Behavior on opacity {
            NumberAnimation {
                duration: root.closing ? 150 : 200
                easing.type: Easing.OutCubic
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: root.closing ? 150 : 300
                easing.type: Easing.BezierSpline
                easing.bezierCurve: root.closing
                    ? Appearance.animationCurves.emphasizedAccel
                    : Appearance.animationCurves.emphasizedDecel
            }
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
        }

        ColumnLayout {
            id: columnLayout
            anchors {
                top: parent.top
                horizontalCenter: parent.horizontalCenter
            }
            spacing: 0

            RowLayout {
                id: searchBar
                Layout.fillWidth: true
                Layout.leftMargin: 10
                Layout.rightMargin: 6
                Layout.topMargin: 4
                Layout.bottomMargin: 4
                Layout.preferredHeight: 48
                spacing: 10

                M3CookieBadge {
                    id: modeBadge
                    Layout.alignment: Qt.AlignVCenter
                    size: 36
                    points: root.commandMode ? 7 : 5
                    icon: root.commandMode ? "terminal" : "search"
                }

                Item {
                    id: searchField
                    Layout.alignment: Qt.AlignVCenter
                    Layout.preferredWidth: implicitWidth
                    implicitWidth: root.showResults ? root.expandedInputWidth : root.collapsedInputWidth
                    implicitHeight: 40

                    Behavior on implicitWidth {
                        enabled: root.ready && !root.closing
                        NumberAnimation {
                            duration: 300
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Appearance.animationCurves.emphasizedDecel
                        }
                    }

                    property alias text: input.text
                    property alias textInput: input

                    function forceFocus() {
                        input.forceActiveFocus();
                    }

                    function setText(value) {
                        input.text = value;
                        input.cursorPosition = value.length;
                        input.forceActiveFocus();
                    }

                    TextInput {
                        id: input
                        anchors.fill: parent
                        verticalAlignment: TextInput.AlignVCenter
                        focus: false
                        font.family: Appearance.font.family.main
                        font.pixelSize: 16
                        color: Appearance.m3colors.m3onSurface
                        selectionColor: Appearance.m3colors.m3secondary
                        selectedTextColor: Appearance.m3colors.m3onSecondary
                        clip: true

                        onTextChanged: {
                            root.pendingConfirm = null;
                            root.refresh(input.text);
                        }

                        Keys.onPressed: event => {
                            if (event.key === Qt.Key_Escape && root.commandMode && root.stepBackCommand()) {
                                event.accepted = true;
                                return;
                            }
                            if (navigation.handleKey(event)) event.accepted = true;
                        }

                        Accessible.role: Accessible.EditableText
                        Accessible.name: "Search apps or commands"

                        StyledText {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: input.text.length === 0
                            text: root.placeholderText
                            font: input.font
                            color: Appearance.withAlpha(Appearance.m3colors.m3onSurfaceVariant, 0.6)
                        }
                    }
                }

                M3IconButton {
                    Layout.alignment: Qt.AlignVCenter
                    visible: searchField.text.length > 0
                    implicitWidth: 32
                    implicitHeight: 32
                    iconSize: 18
                    icon: "close"
                    label: "Clear"
                    onClicked: searchField.setText("")
                }
            }

            Rectangle {
                visible: root.showResults
                Layout.fillWidth: true
                implicitHeight: 1
                color: Appearance.m3colors.m3outlineVariant
            }

            Item {
                id: listArea
                visible: root.showResults
                Layout.fillWidth: true
                Layout.preferredHeight: implicitHeight
                implicitHeight: Math.min(root.maxListHeight,
                    resultList.contentHeight + root.listVerticalMargin * 2)
                clip: true

            ListView {
                id: resultList
                anchors {
                    fill: parent
                    topMargin: root.listVerticalMargin
                    bottomMargin: root.listVerticalMargin
                }
                clip: true
                spacing: root.rowSpacing
                boundsBehavior: Flickable.StopAtBounds
                model: root.results

                add: Transition {
                    NumberAnimation {
                        property: "opacity"
                        from: 0
                        to: 1
                        duration: 260
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Appearance.animationCurves.emphasizedDecel
                    }
                    NumberAnimation {
                        property: "scale"
                        from: 0.97
                        to: 1
                        duration: 280
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Appearance.animationCurves.emphasizedDecel
                    }
                }
                populate: Transition {
                    NumberAnimation {
                        property: "opacity"
                        from: 0
                        to: 1
                        duration: 260
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Appearance.animationCurves.emphasizedDecel
                    }
                    NumberAnimation {
                        property: "scale"
                        from: 0.97
                        to: 1
                        duration: 280
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Appearance.animationCurves.emphasizedDecel
                    }
                }
                displaced: Transition {
                    NumberAnimation {
                        property: "y"
                        duration: 260
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Appearance.animationCurves.emphasizedDecel
                    }
                }
                moveDisplaced: Transition {
                    NumberAnimation {
                        property: "y"
                        duration: 260
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Appearance.animationCurves.emphasizedDecel
                    }
                    NumberAnimation {
                        property: "opacity"
                        to: 1
                        duration: 260
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Appearance.animationCurves.emphasizedDecel
                    }
                }

                delegate: Item {
                    id: rowWrapper
                    required property int index
                    required property var modelData

                    width: ListView.view.width
                    implicitHeight: row.implicitHeight

                    LauncherResultRow {
                        id: row
                        anchors {
                            left: parent.left
                            right: parent.right
                            leftMargin: 10
                            rightMargin: 10
                        }
                        item: rowWrapper.modelData
                        index: rowWrapper.index
                        count: root.results.length
                        searchQuery: root.highlightQuery
                        selected: navigation.selectedIndex === rowWrapper.index
                        onHovered: (sceneX, sceneY) => navigation.hover(rowWrapper.index, sceneX, sceneY)
                        onActivated: root.activate(rowWrapper.modelData)
                    }
                }
            }
            }
        }
    }


    Item {
        id: bookmarkOverlay
        anchors.fill: parent
        z: 20
        visible: root.bookmarkDialogOpen
        opacity: root.bookmarkDialogOpen ? 1 : 0
        focus: root.bookmarkDialogOpen

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Escape) {
                root.bookmarkDialogOpen = false;
                searchField.forceFocus();
                event.accepted = true;
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                root.saveBookmark();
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
            color: Appearance.withAlpha(Appearance.m3colors.m3scrim, 0.42)
            MouseArea {
                anchors.fill: parent
                onClicked: {
                    root.bookmarkDialogOpen = false;
                    searchField.forceFocus();
                }
            }
        }

        Rectangle {
            anchors.centerIn: parent
            width: Math.min(parent.width - 48, 460)
            height: bookmarkDialogContent.implicitHeight + 48
            radius: Appearance.rounding.normal + 7
            color: Appearance.m3colors.m3surfaceContainerHigh
            border.width: 1
            border.color: Appearance.withAlpha(Appearance.m3colors.m3outlineVariant, 0.25)
            scale: root.bookmarkDialogOpen ? 1 : 0.94

            Behavior on scale {
                SpringAnimation { spring: 3.4; damping: 0.62 }
            }

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
                onClicked: {}
            }

            ColumnLayout {
                id: bookmarkDialogContent
                anchors {
                    left: parent.left
                    right: parent.right
                    top: parent.top
                    margins: 24
                }
                spacing: 14

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12
                    M3CookieBadge {
                        size: 44
                        points: 6
                        icon: "bookmark_add"
                        containerColor: Appearance.m3colors.m3secondaryContainer
                        iconColor: Appearance.m3colors.m3onSecondaryContainer
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        StyledText {
                            text: "Add bookmark"
                            font.pixelSize: 20
                            font.weight: 700
                            color: Appearance.m3colors.m3onSurface
                        }
                        StyledText {
                            text: "Save a URL for quick access"
                            font.pixelSize: 12
                            color: Appearance.m3colors.m3onSurfaceVariant
                        }
                    }
                }

                M3TextField {
                    id: bookmarkNameField
                    Layout.fillWidth: true
                    label: "Name"
                    placeholder: "Optional"
                    text: root.bookmarkName
                    maxLength: 80
                    onTextChanged: root.bookmarkName = text
                    onAccepted: bookmarkUrlField.forceFocus()
                }

                M3TextField {
                    id: bookmarkUrlField
                    Layout.fillWidth: true
                    label: "URL"
                    placeholder: "https://example.com"
                    text: root.bookmarkUrl
                    errorText: root.bookmarkError
                    onTextChanged: {
                        root.bookmarkUrl = text;
                        if (root.bookmarkError.length > 0) root.bookmarkError = "";
                    }
                    onAccepted: root.saveBookmark()
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Item { Layout.fillWidth: true }
                    M3Button {
                        label: "Cancel"
                        variant: "text"
                        buttonHeight: 40
                        onClicked: {
                            root.bookmarkDialogOpen = false;
                            searchField.forceFocus();
                        }
                    }
                    M3Button {
                        label: "Save"
                        icon: "bookmark_add"
                        variant: "filled"
                        buttonHeight: 40
                        onClicked: root.saveBookmark()
                    }
                }
            }
        }
    }

    Connections {
        target: Bookmarks
        function onItemsChanged() {
            const text = root.query.trim().toLowerCase();
            if (text.startsWith("/bookmark open") || text.startsWith("/bookmark remove"))
                root.refresh();
        }
    }

    Component.onCompleted: {
        if (root.initialQuery.length > 0) searchField.setText(root.initialQuery);
        root.refresh();
        readyTimer.start();
    }

    Timer {
        id: readyTimer
        interval: 16
        onTriggered: {
            root.ready = true;
            searchField.forceFocus();
            searchField.textInput.cursorPosition = searchField.text.length;
        }
    }

    Timer {
        id: closeTimer
        interval: 170
        onTriggered: root.closeFinished()
    }

    onClosingChanged: if (root.closing) closeTimer.restart()
}
