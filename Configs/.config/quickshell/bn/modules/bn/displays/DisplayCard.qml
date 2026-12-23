import qs.modules.common
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// One monitor: live mode, scale, rotation and recovery actions.
M3Card {
    id: card

    required property var monitor

    readonly property bool disabled: card.monitor.disabled === true
    readonly property var monitorModes: Displays.modes(card.monitor)

    ColumnLayout {
        anchors {
            top: parent.top
            left: parent.left
            right: parent.right
        }
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            MaterialSymbol {
                text: "monitor"
                iconSize: 22
                color: Appearance.m3colors.m3primary
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                StyledText {
                    Layout.fillWidth: true
                    text: card.monitor.name ?? ""
                    font.pixelSize: 14
                    font.weight: 600
                    elide: Text.ElideRight
                    color: Appearance.m3colors.m3onSurface
                }

                StyledText {
                    Layout.fillWidth: true
                    text: card.monitor.description ?? ""
                    font.pixelSize: 10
                    elide: Text.ElideRight
                    color: Appearance.m3colors.m3onSurfaceVariant
                    opacity: 0.7
                }
            }

            Rectangle {
                visible: card.monitor.focused === true
                implicitWidth: focusedText.implicitWidth + 16
                implicitHeight: 20
                radius: 10
                color: Appearance.m3colors.m3secondaryContainer

                StyledText {
                    id: focusedText
                    anchors.centerIn: parent
                    text: "Focused"
                    font.pixelSize: 10
                    font.weight: 600
                    color: Appearance.m3colors.m3onSecondaryContainer
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            StyledText {
                Layout.fillWidth: true
                text: card.disabled
                    ? "Disconnected"
                    : `${Displays.modeText(card.monitor)} · ${Displays.scaleText(card.monitor)} · ${Displays.rotationText(card.monitor)}`
                font.pixelSize: 11
                elide: Text.ElideRight
                color: Appearance.m3colors.m3onSurfaceVariant
            }

            M3Button {
                id: modeButton
                visible: !card.disabled
                label: "Resolution"
                icon: "expand_more"
                variant: "tonal"
                buttonHeight: 32
                iconSize: 15
                labelSize: 11
                onClicked: modePopup.opened ? modePopup.close() : modePopup.open()
            }
        }

        Popup {
            id: modePopup
            parent: card
            x: 0
            y: modeButton.mapToItem(card, 0, modeButton.height).y + 4
            width: card.width
            height: Math.min(280, modeList.contentHeight + 12)
            padding: 6
            focus: true
            closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

            background: Rectangle {
                color: Appearance.m3colors.m3surfaceContainerHighest
                radius: 16
                border.width: 1
                border.color: Appearance.withAlpha(Appearance.m3colors.m3outlineVariant, 0.65)
            }

            contentItem: ListView {
                id: modeList
                clip: true
                spacing: 2
                model: card.monitorModes
                boundsBehavior: Flickable.StopAtBounds

                delegate: Rectangle {
                    id: modeRow
                    required property var modelData

                    width: ListView.view.width
                    height: 36
                    radius: 10
                    color: modeMouse.pressed
                        ? Appearance.withAlpha(Appearance.m3colors.m3primary, 0.12)
                        : modeHover.hovered
                            ? Appearance.withAlpha(Appearance.m3colors.m3primary, 0.08)
                            : Displays.currentMode(card.monitor) === modelData.mode
                                ? Appearance.m3colors.m3secondaryContainer
                                : "transparent"

                    StyledText {
                        anchors {
                            left: parent.left
                            right: parent.right
                            verticalCenter: parent.verticalCenter
                            leftMargin: 12
                            rightMargin: 12
                        }
                        text: modeRow.modelData.label
                        font.pixelSize: 12
                        elide: Text.ElideRight
                        color: Displays.currentMode(card.monitor) === modeRow.modelData.mode
                            ? Appearance.m3colors.m3onSecondaryContainer
                            : Appearance.m3colors.m3onSurface
                    }

                    HoverHandler {
                        id: modeHover
                    }

                    MouseArea {
                        id: modeMouse
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            Displays.applyMode(card.monitor, modeRow.modelData.mode);
                            modePopup.close();
                        }
                    }
                }
            }
        }

        Flow {
            Layout.fillWidth: true
            spacing: 6
            visible: !card.disabled

            Repeater {
                model: [100, 125, 150, 175, 200]

                delegate: M3FilterChip {
                    required property int modelData
                    label: `${modelData}%`
                    selected: Math.abs((card.monitor.scale ?? 1) * 100 - modelData) < 1
                    onClicked: Displays.applyScale(card.monitor, modelData / 100)
                }
            }
        }

        Flow {
            Layout.fillWidth: true
            spacing: 6
            visible: !card.disabled

            Repeater {
                model: [0, 90, 180, 270]

                delegate: M3FilterChip {
                    required property int modelData
                    label: `${modelData}°`
                    selected: ((card.monitor.transform ?? 0) % 4) * 90 === modelData
                    onClicked: Displays.applyTransform(card.monitor, modelData / 90)
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            M3Button {
                visible: !card.disabled
                label: "Max quality"
                icon: "high_quality"
                variant: "text"
                buttonHeight: 32
                iconSize: 15
                labelSize: 11
                onClicked: Displays.maxQuality(card.monitor)
            }

            M3Button {
                visible: !card.disabled
                label: "Auto"
                icon: "settings_suggest"
                variant: "text"
                buttonHeight: 32
                iconSize: 15
                labelSize: 11
                onClicked: Displays.connect(card.monitor)
            }

            M3Button {
                visible: !card.disabled
                label: "Disconnect"
                icon: "power_off"
                variant: "text"
                destructive: true
                buttonHeight: 32
                iconSize: 15
                labelSize: 11
                enabled: Displays.activeCount > 1
                onClicked: Displays.disconnect(card.monitor)
            }

            Item { Layout.fillWidth: true }

            M3Button {
                visible: card.disabled
                label: "Connect"
                icon: "power"
                variant: "filled"
                buttonHeight: 34
                iconSize: 16
                labelSize: 11
                onClicked: Displays.connect(card.monitor)
            }

            M3Button {
                visible: card.disabled
                label: "Preferred"
                variant: "text"
                buttonHeight: 34
                labelSize: 11
                onClicked: Displays.connect(card.monitor)
            }

            M3Button {
                label: "Config"
                icon: "edit"
                variant: "text"
                buttonHeight: 32
                iconSize: 15
                labelSize: 11
                onClicked: Displays.openConfig()
            }
        }
    }
}
