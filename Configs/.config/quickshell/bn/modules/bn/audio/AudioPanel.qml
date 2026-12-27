import qs.modules.common
import qs.modules.common.widgets
import qs.modules.bn.common
import qs.services
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

/**
 * Audio panel: output/input volume, mute controls and Pipewire device
 * selection. Pipewire (through the Audio service) stays the source of truth,
 * replacing the standalone rofi audio menu.
 *
 * Expressive animation hierarchy (purpose -> duration, interruptible):
 *  1. Panel container: spring 0.96 -> 1, 300ms / 180ms (PanelSurface).
 *  2. State transitions: muted hero color 280ms + cookie spring pulse,
 *     device selection 160ms snappy color + spring check.
 *  3. Content: staggered list reveal only on panel open (240ms snappy),
 *     empty-state fade + spring; no replay when switching Output/Input.
 *  4. Micro feedback: shared M3 hover/press 100-160ms, direct slider response.
 */
PanelWindow {
    id: root

    signal closeFinished()

    property bool ready: false
    property bool closing: false
    property bool opening: true
    property int deviceMode: 0

    readonly property var devices: root.deviceMode === 0 ? Audio.outputNodes : Audio.inputNodes
    readonly property var activeNode: root.deviceMode === 0 ? Audio.sink : Audio.source
    readonly property string levelLabel: `${Math.round(Audio.value * 100)}%`
    readonly property string headerSubtitle: Audio.sinkMuted
        ? `Muted · ${Audio.outputLabel}`
        : `${root.levelLabel} · ${Audio.outputLabel}`

    function requestClose() {
        if (root.closing) return;
        root.closing = true;
    }

    function selectDevice(node) {
        if (!node) return;
        if (root.deviceMode === 0) Audio.selectOutput(node);
        else Audio.selectInput(node);
    }

    function deviceTitle(node) {
        return node.description || node.nickname || node.name || "Unknown device";
    }

    function deviceSubtitle(node) {
        const title = root.deviceTitle(node);
        return node.name && node.name !== title ? node.name : "";
    }

    visible: true
    color: "transparent"
    WlrLayershell.namespace: "quickshell:audio"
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
        tabs: deviceTabs
        tabCount: 2
        keyActions: ({
            [Qt.Key_M]: () => Audio.toggleMute()
        })
        onCloseRequested: root.requestClose()
        onTabRequested: index => root.deviceMode = index
    }

    Item {
        id: keyCatcher
        anchors.fill: parent
        focus: true
        Keys.onPressed: event => {
            if (navigation.handleKey(event)) event.accepted = true;
        }
    }

    Component.onCompleted: readyTimer.start()

    Timer {
        id: readyTimer
        interval: 16
        onTriggered: {
            root.ready = true;
            revealTimer.start();
            keyCatcher.forceActiveFocus();
        }
    }

    Timer {
        id: revealTimer
        interval: 600
        onTriggered: root.opening = false
    }

    PanelSurface {
        id: surface
        anchors.fill: parent
        surfaceWidth: Math.min(parent.width - 48, Math.max(400, parent.width * 0.4))
        surfaceHeight: Math.min(parent.height - 80, contentColumn.implicitHeight + 48)
        surfaceRadius: 32
        opened: root.ready && !root.closing
        onCloseRequested: root.requestClose()
        onClosed: root.closeFinished()

        ColumnLayout {
            id: contentColumn
            anchors {
                fill: parent
                margins: 24
            }
            spacing: 14

            PanelHeader {
                id: headerRow
                title: "Audio"
                subtitle: root.headerSubtitle
                icon: Audio.sinkMuted ? "volume_off" : "volume_up"
                iconPoints: 6
                iconContainer: Audio.sinkMuted
                    ? Appearance.m3colors.m3errorContainer
                    : Appearance.m3colors.m3primaryContainer
                iconColor: Audio.sinkMuted
                    ? Appearance.m3colors.m3onErrorContainer
                    : Appearance.m3colors.m3onPrimaryContainer

                M3IconButton {
                    implicitWidth: 40
                    implicitHeight: 40
                    icon: "close"
                    label: "Close audio"
                    onClicked: root.requestClose()
                }
            }

            M3Card {
                id: outputCard
                Layout.fillWidth: true
                Layout.preferredHeight: outputColumn.implicitHeight + outputCard.padding * 2
                padding: 24
                radius: 28
                color: Audio.sinkMuted
                    ? Appearance.m3colors.m3errorContainer
                    : Appearance.m3colors.m3primaryContainer

                readonly property color foreground: Audio.sinkMuted
                    ? Appearance.m3colors.m3onErrorContainer
                    : Appearance.m3colors.m3onPrimaryContainer
                readonly property color accent: Audio.sinkMuted
                    ? Appearance.m3colors.m3error
                    : Appearance.m3colors.m3primary

                Behavior on color {
                    ColorAnimation {
                        duration: 280
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Appearance.animationCurves.snappy
                    }
                }

                ColumnLayout {
                    id: outputColumn
                    anchors.fill: parent
                    anchors.margins: outputCard.padding
                    spacing: 14

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 14

                        M3CookieBadge {
                            id: volumeBadge
                            Layout.alignment: Qt.AlignVCenter
                            size: 60
                            points: 8
                            icon: Audio.sinkMuted ? "volume_off" : "volume_up"
                            containerColor: outputCard.accent
                            iconColor: Audio.sinkMuted
                                ? Appearance.m3colors.m3onError
                                : Appearance.m3colors.m3onPrimary
                            property real mutePulse: 1
                            scale: volumeBadge.mutePulse

                            Behavior on containerColor { ColorAnimation { duration: 280 } }
                            Behavior on iconColor { ColorAnimation { duration: 280 } }
                            Behavior on mutePulse {
                                SpringAnimation { spring: 3.4; damping: 0.5 }
                            }

                            Timer {
                                id: mutePulseTimer
                                interval: 60
                                onTriggered: volumeBadge.mutePulse = 1
                            }

                            Connections {
                                target: Audio
                                function onSinkMutedChanged() {
                                    volumeBadge.mutePulse = 0.88;
                                    mutePulseTimer.start();
                                }
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            spacing: 1

                            StyledText {
                                Layout.fillWidth: true
                                text: "Output volume"
                                font.pixelSize: 13
                                font.weight: 600
                                color: outputCard.foreground
                                opacity: 0.82
                            }

                            StyledText {
                                Layout.fillWidth: true
                                text: root.levelLabel
                                font.family: Appearance.font.family.numbers
                                font.pixelSize: 36
                                font.weight: 700
                                color: outputCard.foreground
                            }
                        }

                        M3IconButton {
                            Layout.alignment: Qt.AlignVCenter
                            implicitWidth: 44
                            implicitHeight: 44
                            icon: Audio.sinkMuted ? "volume_off" : "volume_up"
                            variant: Audio.sinkMuted ? "filled" : "tonal"
                            label: Audio.sinkMuted ? "Unmute output" : "Mute output"
                            onClicked: Audio.toggleMute()
                        }
                    }

                    M3Slider {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 22
                        value: Audio.value
                        leftText: "0%"
                        rightText: "100%"
                        onSeek: fraction => Audio.setSinkVolume(fraction)
                    }
                }
            }

            M3Card {
                id: micCard
                Layout.fillWidth: true
                Layout.preferredHeight: micColumn.implicitHeight + micCard.padding * 2
                padding: 16
                radius: 24

                ColumnLayout {
                    id: micColumn
                    anchors.fill: parent
                    anchors.margins: micCard.padding
                    spacing: 10

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 12

                        M3CookieBadge {
                            Layout.alignment: Qt.AlignVCenter
                            size: 40
                            points: 6
                            icon: Audio.sourceMuted ? "mic_off" : "mic"
                            containerColor: Audio.sourceMuted
                                ? Appearance.m3colors.m3errorContainer
                                : Appearance.m3colors.m3secondaryContainer
                            iconColor: Audio.sourceMuted
                                ? Appearance.m3colors.m3onErrorContainer
                                : Appearance.m3colors.m3onSecondaryContainer
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            spacing: 1

                            StyledText {
                                Layout.fillWidth: true
                                text: "Microphone"
                                font.pixelSize: 14
                                font.weight: 700
                                color: Appearance.m3colors.m3onSurface
                            }

                            StyledText {
                                Layout.fillWidth: true
                                text: Audio.inputLabel
                                font.pixelSize: 11
                                elide: Text.ElideRight
                                color: Appearance.m3colors.m3onSurfaceVariant
                            }
                        }

                        M3IconButton {
                            Layout.alignment: Qt.AlignVCenter
                            implicitWidth: 40
                            implicitHeight: 40
                            icon: Audio.sourceMuted ? "mic_off" : "mic"
                            variant: Audio.sourceMuted ? "filled" : "surface"
                            label: Audio.sourceMuted ? "Unmute microphone" : "Mute microphone"
                            onClicked: Audio.toggleSourceMute()
                        }
                    }

                    M3Slider {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 22
                        value: Audio.sourceVolume
                        leftText: "0%"
                        rightText: "100%"
                        onSeek: fraction => Audio.setSourceVolume(fraction)
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                MaterialSymbol {
                    Layout.alignment: Qt.AlignVCenter
                    text: "devices"
                    iconSize: 17
                    color: Appearance.m3colors.m3onSurfaceVariant
                }

                StyledText {
                    Layout.alignment: Qt.AlignVCenter
                    text: "Devices"
                    font.pixelSize: 13
                    font.weight: 700
                    color: Appearance.m3colors.m3onSurface
                }

                Item { Layout.fillWidth: true }

                M3SegmentedButton {
                    id: deviceTabs
                    Layout.alignment: Qt.AlignVCenter
                    items: [{ label: "Output" }, { label: "Input" }]
                    currentIndex: root.deviceMode
                    onSelected: index => root.deviceMode = index
                }
            }

            Item {
                id: listArea
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(deviceList.contentHeight, 220)
                clip: true

                ListView {
                    id: deviceList
                    anchors.fill: parent
                    clip: true
                    spacing: 2
                    bottomMargin: 8
                    boundsBehavior: Flickable.StopAtBounds
                    model: root.devices
                    PanelWheelHandler { flickable: deviceList }

                    add: Transition {
                        NumberAnimation {
                            property: "opacity"
                            from: 0
                            to: 1
                            duration: 200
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
                        id: deviceWrapper
                        required property int index
                        required property var modelData

                        width: ListView.view.width
                        implicitHeight: deviceRow.implicitHeight

                        ExpressiveListItem {
                            id: deviceRow
                            width: parent.width
                            index: deviceWrapper.index
                            count: root.devices.length
                            selected: root.activeNode?.name === deviceWrapper.modelData.name
                            onClicked: root.selectDevice(deviceWrapper.modelData)

                            RowLayout {
                                anchors {
                                    top: parent.top
                                    left: parent.left
                                    right: parent.right
                                }
                                spacing: 12

                                MaterialSymbol {
                                    Layout.alignment: Qt.AlignVCenter
                                    text: root.deviceMode === 0 ? "speaker" : "mic"
                                    iconSize: 20
                                    color: deviceRow.selected
                                        ? Appearance.m3colors.m3onSecondaryContainer
                                        : Appearance.m3colors.m3onSurfaceVariant
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    Layout.alignment: Qt.AlignVCenter
                                    spacing: 1

                                    StyledText {
                                        Layout.fillWidth: true
                                        text: root.deviceTitle(deviceWrapper.modelData)
                                        font.pixelSize: 13
                                        font.weight: 600
                                        elide: Text.ElideRight
                                        color: deviceRow.selected
                                            ? Appearance.m3colors.m3onSecondaryContainer
                                            : Appearance.m3colors.m3onSurface
                                    }

                                    StyledText {
                                        Layout.fillWidth: true
                                        visible: text.length > 0
                                        text: root.deviceSubtitle(deviceWrapper.modelData)
                                        font.pixelSize: 10
                                        elide: Text.ElideRight
                                        color: deviceRow.selected
                                            ? Appearance.m3colors.m3onSecondaryContainer
                                            : Appearance.m3colors.m3onSurfaceVariant
                                        opacity: 0.85
                                    }
                                }

                                MaterialSymbol {
                                    Layout.alignment: Qt.AlignVCenter
                                    visible: deviceRow.selected
                                    text: "check"
                                    iconSize: 18
                                    color: Appearance.m3colors.m3onSecondaryContainer
                                    scale: deviceRow.selected ? 1 : 0.6

                                    Behavior on scale {
                                        SpringAnimation { spring: 3.6; damping: 0.55 }
                                    }
                                }
                            }
                        }
                    }
                }

                PanelEmptyState {
                    anchors.fill: parent
                    opacity: deviceList.count === 0 ? 1 : 0
                    scale: deviceList.count === 0 ? 1 : 0.94
                    visible: opacity > 0
                    icon: root.deviceMode === 0 ? "speaker" : "mic_off"
                    title: root.deviceMode === 0 ? "No outputs" : "No inputs"
                    message: root.deviceMode === 0
                        ? "Connect an audio output to switch devices."
                        : "Connect a microphone to switch inputs."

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
                }
            }
        }
    }
}
