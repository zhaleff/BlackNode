import qs.modules.common
import qs.modules.common.widgets
import qs.modules.bn.common
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

/**
 * First-run welcome, four pages: the idea, what is inside, what you stop
 * doing, and the keys. Content only; state lives in Welcome.qml.
 */
PanelWindow {
    id: root

    signal closeFinished()

    property bool ready: false
    property bool closing: false
    property int page: 0
    property int pageDirection: 1
    property real pageProgress: 1

    readonly property int pageCount: 5
    readonly property bool wide: surface.surfaceWidth >= 720
    readonly property string userName: {
        const raw = Quickshell.env("USER") || "friend";
        return raw.charAt(0).toUpperCase() + raw.slice(1);
    }
    readonly property var principles: [
        { icon: "lock_open", title: "Some things are up to us", text: "The session is plain files you own. No daemon decides how it behaves." },
        { icon: "filter_alt", title: "Ask whether it is necessary", text: "One palette, one bar layout, one menu, one keybind grammar." },
        { icon: "schedule", title: "Time is the material", text: "After setup, the session should cost you almost no attention." },
        { icon: "restore", title: "Prepare for failure", text: "Backups, an install log and reversible steps are part of the design." },
        { icon: "palette", title: "Beauty is a preferred indifferent", text: "Coherence improves the day; it is not the purpose of the day." }
    ]
    readonly property var stack: [
        { icon: "window", title: "Hyprland", text: "The session, the scrolling layout and the window rules." },
        { icon: "view_week", title: "Waybar · Launcher", text: "The bar and the Quickshell launcher that open everything else." },
        { icon: "layers", title: "Quickshell panels", text: "Notifications, tasks, calendar, clipboard, music, displays, Syncthing and more." },
        { icon: "palette", title: "matugen", text: "Builds the palette from one image, and every piece reads it." },
        { icon: "terminal", title: "Kitty · Zsh · Neovim", text: "The terminal, the shell and the editor, already themed." },
        { icon: "screenshot", title: "grim · slurp · cliphist", text: "Screenshots and clipboard history without extra setup." },
        { icon: "lock", title: "hyprlock · wlogout", text: "Lock screen and session menu with the same palette." },
        { icon: "monitoring", title: "btop · fastfetch · cava", text: "The extras that make a terminal feel like home." }
    ]
    readonly property var stops: [
        { icon: "tune", title: "Tuning for two days, again", text: "One command and you get a desktop that holds." },
        { icon: "palette", title: "Five apps in five different looks", text: "One palette covers everything you see." },
        { icon: "keyboard", title: "Relearning keybinds", text: "One grammar handles focus, movement and workspaces." },
        { icon: "check_circle", title: "Calling your setup almost right", text: "You stop noticing it, which is the point." },
        { icon: "backup", title: "Worrying about your old config", text: "It sits in a timestamped backup with a full install log." }
    ]
    readonly property var shortcuts: [
        { keys: "SUPER + SPACE", action: "Menu" },
        { keys: "SUPER + R", action: "Apps" },
        { keys: "SUPER + TAB", action: "Workspaces" },
        { keys: "SUPER + C", action: "Calendar" },
        { keys: "SUPER + N", action: "Notifications" },
        { keys: "SUPER + V", action: "Clipboard" },
        { keys: "SUPER + M", action: "Music" },
        { keys: "SUPER + W", action: "Wallpaper" },
        { keys: "SUPER + SHIFT + W", action: "What's New" },
        { keys: "SUPER + SHIFT + Y", action: "Syncthing" },
        { keys: "SUPER + ESCAPE", action: "Lock" },
        { keys: "SUPER + Q", action: "Close window" }
    ]

    function requestClose() {
        if (root.closing) return;
        root.closing = true;
    }

    function goTo(target) {
        const next = Math.max(0, Math.min(root.pageCount - 1, target));
        if (next === root.page) return;
        root.pageDirection = next > root.page ? 1 : -1;
        root.page = next;
        root.pageProgress = 0;
        pageAnim.restart();
    }

    function next() {
        if (root.page < root.pageCount - 1) root.goTo(root.page + 1);
        else root.requestClose();
    }

    function previous() {
        root.goTo(root.page - 1);
    }

    function openMenu() {
        Quickshell.execDetached(["qs", "-p", Quickshell.shellPath(""), "ipc", "call", "launcher", "toggle"]);
        root.requestClose();
    }

    function openWallpaper() {
        Quickshell.execDetached(["qs", "-p",
            `${Directories.home}/BlackNode/Configs/.config/quickshell/bn`,
            "ipc", "call", "wallpaper", "toggle"]);
        root.requestClose();
    }

    NumberAnimation {
        id: pageAnim
        target: root
        property: "pageProgress"
        to: 1
        duration: 240
        easing.type: Easing.OutCubic
    }

    visible: true
    color: "transparent"
    WlrLayershell.namespace: "quickshell:welcome"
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
        readyTimer.start();
        keyCatcher.forceActiveFocus();
    }

    Timer {
        id: readyTimer
        interval: 16
        onTriggered: root.ready = true
    }

    PanelSurface {
        id: surface
        anchors.fill: parent
        opened: root.ready && !root.closing
        surfaceWidth: Math.min(parent.width - 64, 840)
        surfaceHeight: Math.max(320, Math.min(parent.height - 100, contentColumn.implicitHeight + 40))
        onCloseRequested: root.requestClose()
        onClosed: root.closeFinished()

        ColumnLayout {
            id: contentColumn
            anchors {
                fill: parent
                margins: 20
            }
            spacing: 12

            PanelHeader {
                title: "Welcome to BlackNode"
                subtitle: `Step ${root.page + 1} of ${root.pageCount}`
                icon: "waving_hand"
                iconPoints: 7

                M3IconButton {
                    implicitWidth: 40
                    implicitHeight: 40
                    icon: "close"
                    label: "Close welcome"
                    onClicked: root.requestClose()
                }
            }

            // Page 0: a note for you
            ColumnLayout {
                Layout.fillWidth: true
                visible: root.page === 0
                opacity: root.pageProgress
                transform: Translate {
                    x: (1 - root.pageProgress) * 26 * root.pageDirection
                }
                spacing: 10

                StyledText {
                    Layout.fillWidth: true
                    text: `Hi, ${root.userName}.`
                    font.pixelSize: 28
                    font.weight: 700
                    elide: Text.ElideRight
                    color: Appearance.m3colors.m3onSurface
                }

                StyledText {
                    Layout.fillWidth: true
                    text: "Thank you for installing BlackNode. You could have kept what you had; you chose to spend this evening making your desktop feel like yours. That matters."
                    font.pixelSize: 13
                    lineHeight: 1.35
                    wrapMode: Text.Wrap
                    color: Appearance.m3colors.m3onSurface
                }

                StyledText {
                    Layout.fillWidth: true
                    text: "A desktop is the first thing you see and the last thing you close. You deserve one that fits you, and this one was assembled with that in mind."
                    font.pixelSize: 12
                    lineHeight: 1.35
                    wrapMode: Text.Wrap
                    color: Appearance.m3colors.m3onSurfaceVariant
                }

                RowLayout {
                    Layout.topMargin: 4
                    spacing: 8

                    M3CookieBadge {
                        size: 28
                        points: 4
                        icon: "favorite"
                        containerColor: Appearance.m3colors.m3tertiaryContainer
                        iconColor: Appearance.m3colors.m3onTertiaryContainer
                    }

                    StyledText {
                        text: "Made for people who notice."
                        font.pixelSize: 11
                        font.weight: 600
                        color: Appearance.m3colors.m3onSurfaceVariant
                    }
                }

                StyledText {
                    Layout.topMargin: 2
                    text: "Welcome home."
                    font.pixelSize: 16
                    font.weight: 600
                    color: Appearance.m3colors.m3primary
                }
            }

            // Page 1: the idea
            ColumnLayout {
                Layout.fillWidth: true
                visible: root.page === 1
                opacity: root.pageProgress
                transform: Translate {
                    x: (1 - root.pageProgress) * 26 * root.pageDirection
                }
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        StyledText {
                            Layout.fillWidth: true
                            text: `Hi, ${root.userName}.`
                            font.pixelSize: 26
                            font.weight: 700
                            elide: Text.ElideRight
                            color: Appearance.m3colors.m3onSurface
                        }

                        StyledText {
                            Layout.fillWidth: true
                            text: "You look at your desktop before you start any work. BlackNode finishes the last ten percent."
                            font.pixelSize: 12
                            wrapMode: Text.Wrap
                            color: Appearance.m3colors.m3onSurfaceVariant
                        }
                    }

                    MaterialSymbol {
                        Layout.alignment: Qt.AlignVCenter
                        text: "auto_awesome"
                        iconSize: 24
                        color: Appearance.m3colors.m3primary

                        SequentialAnimation on scale {
                            loops: Animation.Infinite
                            NumberAnimation { to: 1.15; duration: 900; easing.type: Easing.InOutSine }
                            NumberAnimation { to: 1.0; duration: 900; easing.type: Easing.InOutSine }
                        }
                    }
                }

                StyledText {
                    Layout.topMargin: 2
                    text: "Install it once. Stop fixing it."
                    font.pixelSize: 15
                    font.weight: 600
                    color: Appearance.m3colors.m3primary
                }

                RowLayout {
                    Layout.topMargin: 4
                    spacing: 8

                    MaterialSymbol {
                        text: "lightbulb"
                        iconSize: 15
                        color: Appearance.m3colors.m3onSurfaceVariant
                    }

                    StyledText {
                        text: "The philosophy"
                        font.pixelSize: 12
                        font.weight: 700
                        color: Appearance.m3colors.m3onSurface
                    }
                }

                Repeater {
                    model: root.principles

                    delegate: Item {
                        id: principleWrapper
                        required property int index
                        required property var modelData

                        Layout.fillWidth: true
                        implicitHeight: principleRow.implicitHeight

                        WelcomeRow {
                            id: principleRow
                            width: parent.width
                            entry: principleWrapper.modelData
                            index: principleWrapper.index
                            count: root.principles.length
                        }
                    }
                }
            }

            // Page 2: what is inside
            ColumnLayout {
                Layout.fillWidth: true
                visible: root.page === 2
                opacity: root.pageProgress
                transform: Translate {
                    x: (1 - root.pageProgress) * 26 * root.pageDirection
                }
                spacing: 8

                StyledText {
                    Layout.fillWidth: true
                    text: "One system, not a pile of themes. Each part shares the palette and the keyboard grammar. You do not have to understand all of it today."
                    font.pixelSize: 12
                    wrapMode: Text.Wrap
                    color: Appearance.m3colors.m3onSurfaceVariant
                }

                Repeater {
                    model: root.stack

                    delegate: Item {
                        id: stackWrapper
                        required property int index
                        required property var modelData

                        Layout.fillWidth: true
                        implicitHeight: stackRow.implicitHeight

                        WelcomeRow {
                            id: stackRow
                            width: parent.width
                            entry: stackWrapper.modelData
                            index: stackWrapper.index
                            count: root.stack.length
                        }
                    }
                }
            }

            // Page 3: what you stop doing
            ColumnLayout {
                Layout.fillWidth: true
                visible: root.page === 3
                opacity: root.pageProgress
                transform: Translate {
                    x: (1 - root.pageProgress) * 26 * root.pageDirection
                }
                spacing: 8

                StyledText {
                    Layout.fillWidth: true
                    text: "The point is not more features. It is the work you no longer do, and the attention you get back."
                    font.pixelSize: 12
                    wrapMode: Text.Wrap
                    color: Appearance.m3colors.m3onSurfaceVariant
                }

                Repeater {
                    model: root.stops

                    delegate: Item {
                        id: stopsWrapper
                        required property int index
                        required property var modelData

                        Layout.fillWidth: true
                        implicitHeight: stopsRow.implicitHeight

                        WelcomeRow {
                            id: stopsRow
                            width: parent.width
                            entry: stopsWrapper.modelData
                            index: stopsWrapper.index
                            count: root.stops.length
                        }
                    }
                }

                RowLayout {
                    Layout.topMargin: 6
                    spacing: 8

                    MaterialSymbol {
                        text: "check_circle"
                        iconSize: 16
                        color: Appearance.m3colors.m3tertiary
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: "Three or more of those and it was built for you."
                        font.pixelSize: 11
                        font.weight: 600
                        wrapMode: Text.Wrap
                        color: Appearance.m3colors.m3onSurface
                    }
                }
            }

            // Page 4: keys and start
            ColumnLayout {
                Layout.fillWidth: true
                visible: root.page === 4
                opacity: root.pageProgress
                transform: Translate {
                    x: (1 - root.pageProgress) * 26 * root.pageDirection
                }
                spacing: 10

                M3Card {
                    Layout.fillWidth: true
                    padding: 14

                    ColumnLayout {
                        anchors {
                            top: parent.top
                            left: parent.left
                            right: parent.right
                        }
                        spacing: 8

                        RowLayout {
                            spacing: 8

                            MaterialSymbol {
                                text: "bolt"
                                iconSize: 16
                                color: Appearance.m3colors.m3onSurfaceVariant
                            }

                            StyledText {
                                text: "Muscle memory"
                                font.pixelSize: 13
                                font.weight: 700
                                color: Appearance.m3colors.m3onSurface
                            }
                        }

                        Flow {
                            Layout.fillWidth: true
                            Layout.preferredHeight: childrenRect.height
                            spacing: 6

                            Repeater {
                                model: root.shortcuts

                                delegate: Rectangle {
                                    required property var modelData

                                    implicitWidth: shortcutRow.implicitWidth + 14
                                    implicitHeight: 26
                                    radius: 13
                                    color: Appearance.m3colors.m3surfaceContainerHighest

                                    Row {
                                        id: shortcutRow
                                        anchors.centerIn: parent
                                        spacing: 5

                                        StyledText {
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: modelData.keys
                                            font.pixelSize: 9
                                            font.weight: 700
                                            font.family: Appearance.font.family.numbers
                                            color: Appearance.m3colors.m3primary
                                        }

                                        StyledText {
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: modelData.action
                                            font.pixelSize: 10
                                            color: Appearance.m3colors.m3onSurfaceVariant
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                M3Card {
                    Layout.fillWidth: true
                    padding: 14

                    ColumnLayout {
                        anchors {
                            top: parent.top
                            left: parent.left
                            right: parent.right
                        }
                        spacing: 10

                        RowLayout {
                            spacing: 8

                            MaterialSymbol {
                                text: "rocket_launch"
                                iconSize: 16
                                color: Appearance.m3colors.m3onSurfaceVariant
                            }

                            StyledText {
                                text: "Start here"
                                font.pixelSize: 13
                                font.weight: 700
                                color: Appearance.m3colors.m3onSurface
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            M3Button {
                                label: "Open the menu"
                                icon: "apps"
                                variant: "tonal"
                                buttonHeight: 34
                                iconSize: 15
                                labelSize: 11
                                onClicked: root.openMenu()
                            }

                            M3Button {
                                label: "Change wallpaper"
                                icon: "wallpaper"
                                variant: "outlined"
                                buttonHeight: 34
                                iconSize: 15
                                labelSize: 11
                                onClicked: root.openWallpaper()
                            }

                            Item { Layout.fillWidth: true }
                        }
                    }
                }

                StyledText {
                    Layout.fillWidth: true
                    text: "You do not have to learn it all today. Pick one key. The desktop will wait for you."
                    font.pixelSize: 11
                    wrapMode: Text.Wrap
                    color: Appearance.m3colors.m3onSurfaceVariant
                }

                StyledText {
                    Layout.alignment: Qt.AlignHCenter
                    text: "Nothing here is locked. If you don't like it, change it."
                    font.pixelSize: 10
                    color: Appearance.m3colors.m3onSurfaceVariant
                    opacity: 0.7
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 2
                spacing: 8

                M3Button {
                    label: "Back"
                    icon: "arrow_back"
                    variant: "text"
                    buttonHeight: 34
                    iconSize: 15
                    labelSize: 11
                    visible: root.page > 0
                    onClicked: root.previous()
                }

                Item { Layout.fillWidth: true }

                Row {
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 6

                    Repeater {
                        model: root.pageCount

                        delegate: Rectangle {
                            required property int index

                            width: root.page === index ? 18 : 6
                            height: 6
                            radius: 3
                            color: root.page === index
                                ? Appearance.m3colors.m3primary
                                : Appearance.withAlpha(Appearance.m3colors.m3onSurfaceVariant, 0.35)

                            Behavior on width {
                                NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
                            }
                            Behavior on color {
                                ColorAnimation { duration: 180 }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.goTo(index)
                            }
                        }
                    }
                }

                Item { Layout.fillWidth: true }

                M3Button {
                    label: root.page === root.pageCount - 1 ? "Let's go" : "Next"
                    icon: root.page === root.pageCount - 1 ? "check" : "arrow_forward"
                    variant: "filled"
                    buttonHeight: 34
                    iconSize: 15
                    labelSize: 11
                    onClicked: root.next()
                }
            }
        }

        Item {
            id: keyCatcher
            anchors.fill: parent
            focus: true

            Keys.onPressed: event => {
                if (event.key === Qt.Key_Right || event.key === Qt.Key_L
                    || event.key === Qt.Key_Down || event.key === Qt.Key_J) {
                    root.next();
                    event.accepted = true;
                } else if (event.key === Qt.Key_Left || event.key === Qt.Key_H
                    || event.key === Qt.Key_Up || event.key === Qt.Key_K) {
                    root.previous();
                    event.accepted = true;
                } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter
                    || event.key === Qt.Key_Space) {
                    root.next();
                    event.accepted = true;
                }
            }
        }
    }
}
