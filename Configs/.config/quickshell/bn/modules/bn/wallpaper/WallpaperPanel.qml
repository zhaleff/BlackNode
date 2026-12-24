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

    property bool ready: false
    property bool closing: false

    readonly property int columnCount: Math.max(2, Math.floor(grid.width / 220))
    readonly property var crumbs: {
        const home = Directories.home.replace(/\/+$/, "");
        const current = Wallpapers.directory.replace(/\/+$/, "");
        const insideHome = current === home || current.startsWith(home + "/");
        const base = insideHome ? home : "";
        const result = [{
            label: insideHome ? "Home" : "/",
            icon: insideHome ? "home" : "",
            path: insideHome ? home : "/"
        }];
        const relative = (insideHome ? current.slice(home.length) : current)
            .split("/")
            .filter(part => part.length > 0);
        let accumulated = base;
        for (const part of relative) {
            accumulated += "/" + part;
            result.push({ label: part, icon: "", path: accumulated });
        }
        return result;
    }

    function requestClose() {
        if (root.closing) return;
        root.closing = true;
    }

    function activateSelection() {
        const item = Wallpapers.filtered[navigation.selectedIndex];
        if (!item) return;
        if (item.isDir) {
            Wallpapers.setDirectory(item.path);
            return;
        }
        Wallpapers.apply(item.path);
        root.requestClose();
    }


    Connections {
        target: Wallpapers
        function onFilteredChanged() { navigation.clamp(); }
    }

    PanelNavigation {
        id: navigation
        list: grid
        searchField: searchField
        columns: root.columnCount

        onActivated: root.activateSelection()
        onCloseRequested: root.requestClose()
    }

    visible: true
    color: "transparent"
    WlrLayershell.namespace: "quickshell:wallpaper"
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

    PanelSurface {
        anchors.fill: parent
        surfaceWidth: Math.min(parent.width - 64, 1000)
        surfaceHeight: Math.min(parent.height - 100, 700)
        opened: root.ready && !root.closing
        onCloseRequested: {
            if (searchField.text.length > 0) {
                searchField.text = "";
                return;
            }
            root.requestClose();
        }
        onClosed: root.closeFinished()

        ColumnLayout {
            anchors {
                fill: parent
                margins: 20
            }
            spacing: 12

            PanelHeader {
                title: "Wallpaper"
                subtitle: `${Wallpapers.filtered.filter(entry => !entry.isDir).length} images`
                icon: "wallpaper"
                iconPoints: 7 // M3E Cookie7Sided

                M3IconButton {
                    implicitWidth: 40
                    implicitHeight: 40
                    icon: Wallpapers.darkMode ? "dark_mode" : "light_mode"
                    variant: "surface"
                    label: Wallpapers.darkMode ? "Use light theme" : "Use dark theme"
                    onClicked: Wallpapers.darkMode = !Wallpapers.darkMode
                }

                M3IconButton {
                    implicitWidth: 40
                    implicitHeight: 40
                    icon: "casino"
                    variant: "tonal"
                    label: "Random wallpaper"
                    onClicked: {
                        Wallpapers.random();
                        root.requestClose();
                    }
                }

                M3IconButton {
                    implicitWidth: 40
                    implicitHeight: 40
                    icon: "close"
                    label: "Close wallpaper picker"
                    onClicked: root.requestClose()
                }
            }

            M3SearchField {
                id: searchField
                Layout.fillWidth: true
                placeholder: "Search wallpapers..."
                keyHandler: event => navigation.handleKey(event)
                onTextChanged: {
                    Wallpapers.searchQuery = text;
                    navigation.clamp();
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                M3IconButton {
                    implicitWidth: 32
                    implicitHeight: 32
                    iconSize: 18
                    icon: "arrow_upward"
                    variant: "surface"
                    label: "Parent folder"
                    onClicked: Wallpapers.navigateUp()
                }

                Flow {
                    Layout.fillWidth: true
                    spacing: 2

                    Repeater {
                        model: root.crumbs

                        delegate: RowLayout {
                            required property var modelData
                            required property int index

                            spacing: 2

                            M3Button {
                                label: modelData.label
                                icon: modelData.icon
                                variant: index === root.crumbs.length - 1 ? "tonal" : "text"
                                buttonHeight: 28
                                iconSize: 13
                                labelSize: 10
                                onClicked: Wallpapers.setDirectory(modelData.path)
                            }

                            StyledText {
                                visible: index < root.crumbs.length - 1
                                text: "/"
                                font.pixelSize: 11
                                color: Appearance.m3colors.m3onSurfaceVariant
                                opacity: 0.5
                            }
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 12

                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    GridView {
                        id: grid
            PanelWheelHandler { flickable: grid }
                        anchors.fill: parent
                        clip: true
                        cellWidth: Math.max(1, width / root.columnCount)
                        cellHeight: cellWidth * 0.62
                        boundsBehavior: Flickable.StopAtBounds
                        model: Wallpapers.filtered

                        delegate: Item {
                            id: tileWrapper
                            required property int index
                            required property var modelData

                            width: grid.cellWidth
                            height: grid.cellHeight

                            WallpaperTile {
                                anchors.fill: parent
                                anchors.margins: 4
                                path: tileWrapper.modelData.path
                                isFolder: tileWrapper.modelData.isDir
                                selected: tileWrapper.index === navigation.selectedIndex
                                onHovered: (sceneX, sceneY) => navigation.hover(tileWrapper.index, sceneX, sceneY)
                                onActivated: {
                                    navigation.select(tileWrapper.index);
                                    root.activateSelection();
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
                        height: 40
                        visible: Wallpapers.filtered.length > 0
                        gradient: Gradient {
                            GradientStop { position: 0.0; color: "transparent" }
                            GradientStop { position: 0.55; color: Appearance.withAlpha(Appearance.m3colors.m3surface, 0.7) }
                            GradientStop { position: 1.0; color: Appearance.m3colors.m3surface }
                        }
                    }

                    ColumnLayout {
                        anchors.centerIn: parent
                        width: parent.width
                        visible: Wallpapers.filtered.length === 0
                        spacing: 12

                        M3CookieBadge {
                            Layout.alignment: Qt.AlignHCenter
                            size: 64
                            points: 7
                            icon: "hide_image"
                        }

                        StyledText {
                            Layout.alignment: Qt.AlignHCenter
                            text: Wallpapers.searchQuery.trim().length > 0
                                ? "No matches"
                                : "No wallpapers here"
                            font.pixelSize: 15
                            font.weight: 600
                            color: Appearance.m3colors.m3onSurface
                        }

                        StyledText {
                            Layout.alignment: Qt.AlignHCenter
                            text: "Try another folder or search"
                            font.pixelSize: 12
                            color: Appearance.m3colors.m3onSurfaceVariant
                        }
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

    }
}
