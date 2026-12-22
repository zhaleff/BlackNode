// Based on end4's dots-hyprland (https://github.com/end-4/dots-hyprland)
// Original code licensed under GPL-3.0.

import qs.modules.common
import qs.modules.common.widgets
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
    property bool expanded: false
    property bool closing: false

    readonly property int headerHeight: 64
    readonly property real collapsedWidth: 248
    readonly property real expandedWidth: Math.max(320, Math.min((root.screen?.width ?? 1280) - 48, 540))
    readonly property real maxListHeight: Math.max(220, Math.min(540, (root.screen?.height ?? 800) - 52 - 32 - root.headerHeight))
    readonly property real bodyHeight: root.items.length === 0
        ? emptyState.height
        : Math.min(Math.max(contentColumn.implicitHeight + 20, 80), root.maxListHeight)
    readonly property real expandedHeight: root.headerHeight + root.bodyHeight
    readonly property int itemCount: root.items.length

    signal closeFinished()
    signal removeRequested(int id)
    signal clearRequested()

    function requestClose() {
        if (root.closing) return;
        root.closing = true;
        root.expanded = false;
        closeTimer.restart();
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

    Component.onCompleted: introTimer.start()

    Timer {
        id: introTimer
        interval: 16
        onTriggered: {
            root.ready = true;
            expandTimer.restart();
        }
    }

    Timer {
        id: expandTimer
        interval: 60
        onTriggered: root.expanded = true
    }

    Timer {
        id: closeTimer
        interval: 300
        onTriggered: root.closeFinished()
    }

    Item {
        id: keyCatcher
        anchors.fill: parent
        focus: true

        Component.onCompleted: forceActiveFocus()

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Escape) {
                root.requestClose();
                event.accepted = true;
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(Appearance.m3colors.m3scrim.r, Appearance.m3colors.m3scrim.g, Appearance.m3colors.m3scrim.b, 0.18)
        opacity: root.ready && !root.closing ? 1 : 0

        Behavior on opacity {
            NumberAnimation { duration: 180 }
        }

        MouseArea {
            anchors.fill: parent
            onClicked: root.requestClose()
        }
    }

    Rectangle {
        id: surface
        z: 1
        anchors.horizontalCenter: parent.horizontalCenter
        y: 52

        width: root.expanded && !root.closing ? root.expandedWidth : root.collapsedWidth
        height: root.expanded && !root.closing ? root.expandedHeight : root.headerHeight
        radius: root.expanded && !root.closing ? 28 : height / 2
        clip: true

        color: Appearance.m3colors.m3surface
        border.width: 1
        border.color: Qt.rgba(
            Appearance.m3colors.m3outlineVariant.r,
            Appearance.m3colors.m3outlineVariant.g,
            Appearance.m3colors.m3outlineVariant.b,
            0.55
        )
        opacity: root.ready && !root.closing ? 1 : 0

        Behavior on width {
            NumberAnimation {
                duration: 300
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animationCurves.emphasizedDecel
            }
        }
        Behavior on height {
            NumberAnimation {
                duration: 300
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animationCurves.emphasizedDecel
            }
        }
        Behavior on radius {
            NumberAnimation {
                duration: 300
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animationCurves.emphasizedDecel
            }
        }
        Behavior on opacity {
            NumberAnimation { duration: 160 }
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onClicked: {}
        }

        Item {
            id: header
            anchors {
                top: parent.top
                left: parent.left
                right: parent.right
            }
            height: root.headerHeight

            Row {
                id: titleRow
                anchors {
                    left: parent.left
                    leftMargin: 22
                    verticalCenter: parent.verticalCenter
                }
                spacing: 12

                Item {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 48
                    height: 48

                    CookieShape {
                        anchors.fill: parent
                        points: 6 // The shapes within the icons. M3E NAME: Cookie6Sided
                        color: DoNotDisturb.paused
                            ? Appearance.m3colors.m3surfaceContainerHigh
                            : Appearance.m3colors.m3primaryContainer
                    }

                    MaterialSymbol {
                        anchors.centerIn: parent
                        text: DoNotDisturb.paused ? "notifications_off" : "notifications"
                        iconSize: 24
                        color: DoNotDisturb.paused
                            ? Appearance.m3colors.m3onSurfaceVariant
                            : Appearance.m3colors.m3onPrimaryContainer
                    }
                }

                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 1

                    StyledText {
                        text: "Notifications"
                        font.pixelSize: 20
                        font.weight: 800
                        color: Appearance.m3colors.m3onSurface
                    }

                    StyledText {
                        text: root.itemCount === 0
                            ? "No notifications"
                            : `${root.itemCount} in history`
                        font.pixelSize: 12
                        color: Appearance.m3colors.m3onSurfaceVariant
                    }
                }
            }

            Row {
                id: actionsRow
                anchors {
                    right: parent.right
                    rightMargin: 12
                    verticalCenter: parent.verticalCenter
                }
                spacing: 8
                opacity: root.expanded && !root.closing ? 1 : 0
                enabled: root.expanded && !root.closing

                Behavior on opacity {
                    NumberAnimation { duration: 160 }
                }

                MaterialSplitButton {
                    text: "Clear"
                    icon: "delete_sweep"
                    variant: "tonal"
                    destructive: true
                    primaryEnabled: root.itemCount > 0
                    menuItems: root.itemCount > 0
                        ? [
                            { text: "Close", icon: "close", action: "close" },

                            { text: "Clear and close", icon: "delete_sweep", destructive: true, action: "clearAndClose" }
                        ]
                        : [
                            { text: "Close", icon: "close", action: "close" },
                            { text: "Test 1", icon: "close", action: "test1" },
                            { text: "Test 2", icon: "close", action: "test2"}
                        ]
                    onClicked: root.clearRequested()
                    onActionTriggered: action => {
                        if (action === "close") {
                            root.requestClose();
                        } else if (action === "clearAndClose") {
                            root.clearRequested();
                            root.requestClose();
                        }
                    }
                }
            }
        }

        Item {
            id: body
            anchors {
                top: header.bottom
                left: parent.left
                right: parent.right
                bottom: parent.bottom
            }
            clip: true
            opacity: root.expanded && !root.closing ? 1 : 0

            Behavior on opacity {
                NumberAnimation { duration: 160 }
            }

            Item {
                id: emptyState
                anchors {
                    top: parent.top
                    left: parent.left
                    right: parent.right
                }
                height: 152
                visible: root.items.length === 0

                Column {
                    anchors.centerIn: parent
                    spacing: 10

                    Item {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 56
                        height: 56

                        CookieShape {
                            anchors.fill: parent
                            points: 6
                            color: Appearance.m3colors.m3primaryContainer
                        }

                        MaterialSymbol {
                            anchors.centerIn: parent
                            text: "notifications_none"
                            iconSize: 24
                            color: Appearance.m3colors.m3onPrimaryContainer
                        }
                    }

                    StyledText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "Nothing here yet"
                        font.pixelSize: 15
                        font.weight: 600
                        color: Appearance.m3colors.m3onSurface
                    }

                    StyledText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "Past notifications will show up here"
                        font.pixelSize: 12
                        color: Appearance.m3colors.m3onSurfaceVariant
                    }
                }
            }

            Flickable {
                id: flick
                anchors {
                    top: parent.top
                    topMargin: 8
                    left: parent.left
                    leftMargin: 16
                    right: parent.right
                    rightMargin: 28
                    bottom: parent.bottom
                    bottomMargin: 12
                }
                visible: root.items.length > 0
                contentWidth: width
                contentHeight: contentColumn.implicitHeight
                boundsBehavior: Flickable.StopAtBounds
                clip: true
                interactive: contentHeight > height

                ColumnLayout {
                    id: contentColumn
                    width: flick.width
                    spacing: 12

                    Repeater {
                        model: root.items
                        delegate: NotificationCard {
                            Layout.fillWidth: true
                        }
                    }
                }
            }

            Rectangle {
                anchors {
                    top: flick.top
                    left: flick.left
                    right: flick.right
                }
                height: 20
                visible: flick.visible && flick.contentY > 1
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Appearance.m3colors.m3surface }
                    GradientStop { position: 1.0; color: "transparent" }
                }
            }

            Rectangle {
                anchors {
                    bottom: flick.bottom
                    left: flick.left
                    right: flick.right
                }
                height: 24
                visible: flick.visible && flick.contentY + flick.height < flick.contentHeight - 1
                gradient: Gradient {
                    GradientStop { position: 0.0; color: "transparent" }
                    GradientStop { position: 1.0; color: Appearance.m3colors.m3surface }
                }
            }

            Rectangle {
                id: scrollIndicator
                visible: flick.visible && flick.contentHeight > flick.height
                anchors {
                    right: parent.right
                    rightMargin: 12
                    top: flick.top
                    bottom: flick.bottom
                }
                width: 3
                radius: 1.5
                color: "transparent"

                Rectangle {
                    width: parent.width
                    height: Math.max(28, scrollIndicator.height * flick.height / flick.contentHeight)
                    y: (scrollIndicator.height - height) * flick.contentY / Math.max(1, flick.contentHeight - flick.height)
                    radius: width / 2
                    color: Qt.rgba(
                        Appearance.m3colors.m3outline.r,
                        Appearance.m3colors.m3outline.g,
                        Appearance.m3colors.m3outline.b,
                        0.85
                    )
                }
            }
        }
    }

    component NotificationCard: Rectangle {
        id: card
        required property var modelData
        readonly property bool critical: (card.modelData.urgency ?? "").toUpperCase() === "CRITICAL"
        readonly property string summaryText: card.modelData.summary ?? ""
        readonly property string bodyText: card.modelData.body ?? ""
        readonly property string iconPath: card.modelData.icon ?? ""

        radius: 20
        color: Appearance.m3colors.m3surfaceContainerHigh
        implicitHeight: cardRow.implicitHeight + 32

        RowLayout {
            id: cardRow
            anchors {
                top: parent.top
                left: parent.left
                right: parent.right
                margins: 16
            }
            spacing: 12

            Item {
                Layout.alignment: Qt.AlignTop
                implicitWidth: 40
                implicitHeight: 40

                CookieShape {
                    anchors.fill: parent
                    points: 4
                    alignToCorners: true
                    color: card.critical
                        ? Appearance.m3colors.m3errorContainer
                        : Appearance.m3colors.m3secondaryContainer
                }

                Image {
                    id: iconImage
                    anchors.centerIn: parent
                    width: 22
                    height: 22
                    source: card.iconPath.length > 0 ? "file://" + card.iconPath : ""
                    sourceSize.width: 44
                    sourceSize.height: 44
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
                        : Appearance.m3colors.m3onSecondaryContainer
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignTop
                spacing: 3

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    StyledText {
                        Layout.fillWidth: true
                        text: card.modelData.appname || "Notification"
                        font.pixelSize: 11
                        font.weight: 600
                        font.letterSpacing: 0.3
                        elide: Text.ElideRight
                        color: card.critical
                            ? Appearance.m3colors.m3error
                            : Appearance.m3colors.m3onSurfaceVariant
                    }

                    StyledText {
                        text: root.formatAge(card.modelData.timestamp)
                        font.pixelSize: 11
                        color: Appearance.m3colors.m3onSurfaceVariant
                        opacity: 0.85
                    }
                }

                StyledText {
                    Layout.fillWidth: true
                    visible: card.summaryText.length > 0
                    text: card.summaryText
                    font.pixelSize: 15
                    font.weight: 600
                    wrapMode: Text.Wrap
                    color: Appearance.m3colors.m3onSurface
                }

                StyledText {
                    Layout.fillWidth: true
                    visible: card.bodyText.length > 0 && card.bodyText !== card.summaryText
                    text: card.bodyText
                    font.pixelSize: 13
                    lineHeight: 1.2
                    wrapMode: Text.Wrap
                    color: Qt.rgba(
                        Appearance.m3colors.m3onSurfaceVariant.r,
                        Appearance.m3colors.m3onSurfaceVariant.g,
                        Appearance.m3colors.m3onSurfaceVariant.b,
                        0.92
                    )
                }
            }

            MaterialIconButton {
                Layout.alignment: Qt.AlignTop
                icon: "close"
                label: "Remove notification"
                onClicked: root.removeRequested(card.modelData.id)
            }
        }
    }
}
