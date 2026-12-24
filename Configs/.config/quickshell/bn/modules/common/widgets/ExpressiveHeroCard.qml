import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

/**
 * Reusable M3 Expressive status hero. One tonal card owns the whole state
 * treatment: headline, supporting copy, live chips, an animated orb with
 * halo, a busy loading pill and an actions slot. Domain panels only bind
 * state colors, copy and actions, so status cards stay consistent and no
 * panel re-implements the visual boilerplate.
 *
 * `default property alias actions` receives layout children (Layout.* work).
 * When `busy` is true the action area is swapped for the loading pill.
 */
Item {
    id: root

    property string stateKey: ""
    property color containerColor: Appearance.m3colors.m3primaryContainer
    property color foregroundColor: Appearance.m3colors.m3onPrimaryContainer
    property color accentColor: Appearance.m3colors.m3primary
    property color onAccentColor: Appearance.m3colors.m3onPrimary
    property string icon: "notifications"
    property string headline: ""
    property string supporting: ""
    property var chips: []
    // Motion with a purpose: active drives the halo + ambient drift that
    // signal work in progress; spin/spinIcon add rotation for syncing.
    property bool active: false
    property bool spin: false
    property bool spinIcon: false
    property bool busy: false
    property string busyLabel: "Working…"
    property string busyIndicatorLabel: "Working"
    property int orbPoints: 7
    property int orbIconSize: 32
    property int headlineSize: 27

    default property alias actions: actionColumn.data

    implicitHeight: contentLayout.implicitHeight + 40

    function pop() {
        orb.scale = 1.14;
        orbIcon.scale = 0.8;
        popAnimation.restart();
    }

    onStateKeyChanged: if (stateKey.length > 0) pop()
    onSpinChanged: if (!spin) orb.rotation = 0
    onSpinIconChanged: if (!spinIcon) orbIcon.rotation = 0

    Rectangle {
        id: card
        anchors.fill: parent
        radius: 28
        color: root.containerColor
        clip: true

        Behavior on color {
            ColorAnimation {
                duration: 320
                easing.type: Easing.OutCubic
            }
        }

        // Ambient cookie motif: shape signature kept clear of text.
        CookieShape {
            anchors {
                right: parent.right
                rightMargin: -86
                top: parent.top
                topMargin: -78
            }
            width: 236
            height: 236
            points: 8
            color: Appearance.withAlpha(root.accentColor, 0.14)
            rotation: 12

            Behavior on color {
                ColorAnimation { duration: 320 }
            }

            NumberAnimation on rotation {
                running: root.active
                loops: Animation.Infinite
                from: 12
                to: 372
                duration: 18000
                easing.type: Easing.Linear
            }
        }

        ColumnLayout {
            id: contentLayout
            anchors {
                top: parent.top
                left: parent.left
                right: parent.right
                margins: 20
            }
            spacing: 14

            RowLayout {
                Layout.fillWidth: true
                spacing: 16

                Item {
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: 72
                    implicitHeight: 72

                    CookieShape {
                        anchors.centerIn: parent
                        width: 94
                        height: 94
                        points: root.orbPoints
                        color: Appearance.withAlpha(root.accentColor, 0.3)
                        opacity: root.active ? 1 : 0
                        visible: opacity > 0

                        Behavior on opacity {
                            NumberAnimation { duration: 240 }
                        }
                        Behavior on color {
                            ColorAnimation { duration: 320 }
                        }

                        NumberAnimation on rotation {
                            running: root.active
                            loops: Animation.Infinite
                            from: 0
                            to: 360
                            duration: 7000
                            easing.type: Easing.Linear
                        }

                        SequentialAnimation on scale {
                            running: root.active
                            loops: Animation.Infinite
                            NumberAnimation {
                                to: 1.1
                                duration: 850
                                easing.type: Easing.InOutSine
                            }
                            NumberAnimation {
                                to: 0.92
                                duration: 850
                                easing.type: Easing.InOutSine
                            }
                            onRunningChanged: if (!running) parent.scale = 1
                        }
                    }

                    CookieShape {
                        id: orb
                        anchors.fill: parent
                        points: root.orbPoints
                        color: root.accentColor

                        Behavior on color {
                            ColorAnimation {
                                duration: 320
                                easing.type: Easing.OutCubic
                            }
                        }

                        NumberAnimation on rotation {
                            running: root.spin
                            loops: Animation.Infinite
                            from: 0
                            to: 360
                            duration: 5200
                            easing.type: Easing.Linear
                        }
                    }

                    MaterialSymbol {
                        id: orbIcon
                        anchors.centerIn: parent
                        text: root.icon
                        iconSize: root.orbIconSize
                        fill: 1
                        color: root.onAccentColor

                        Behavior on color {
                            ColorAnimation { duration: 240 }
                        }

                        NumberAnimation on rotation {
                            running: root.spinIcon
                            loops: Animation.Infinite
                            from: 0
                            to: 360
                            duration: 1600
                            easing.type: Easing.Linear
                        }
                    }

                    ParallelAnimation {
                        id: popAnimation
                        SpringAnimation {
                            target: orb
                            property: "scale"
                            to: 1
                            spring: 3.2
                            damping: 0.42
                        }
                        SpringAnimation {
                            target: orbIcon
                            property: "scale"
                            to: 1
                            spring: 3.8
                            damping: 0.5
                        }
                    }

                    Accessible.role: Accessible.Indicator
                    Accessible.name: root.headline
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 5

                    StyledText {
                        Layout.fillWidth: true
                        text: root.headline
                        font.pixelSize: root.headlineSize
                        font.weight: 700
                        elide: Text.ElideRight
                        color: root.foregroundColor

                        Behavior on color {
                            ColorAnimation { duration: 280 }
                        }
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: root.supporting
                        font.pixelSize: 13
                        lineHeight: 1.15
                        wrapMode: Text.Wrap
                        maximumLineCount: 3
                        elide: Text.ElideRight
                        color: root.foregroundColor
                        opacity: 0.82

                        Behavior on color {
                            ColorAnimation { duration: 280 }
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: -4
                spacing: 8
                visible: root.chips.length > 0

                Repeater {
                    model: root.chips

                    delegate: Rectangle {
                        required property var modelData

                        implicitWidth: chipContent.implicitWidth + 22
                        implicitHeight: 28
                        radius: 14
                        color: Appearance.withAlpha(root.foregroundColor, 0.13)

                        Behavior on color {
                            ColorAnimation { duration: 280 }
                        }

                        Row {
                            id: chipContent
                            anchors.centerIn: parent
                            spacing: 5

                            MaterialSymbol {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: String(modelData.icon ?? "").length > 0
                                text: modelData.icon ?? ""
                                iconSize: 15
                                color: root.foregroundColor
                            }

                            StyledText {
                                anchors.verticalCenter: parent.verticalCenter
                                text: modelData.text
                                font.pixelSize: 11
                                font.weight: 600
                                color: root.foregroundColor
                            }
                        }
                    }
                }

                Item { Layout.fillWidth: true }
            }

            // Busy state: the action area morphs into a live loading pill.
            Rectangle {
                Layout.fillWidth: true
                visible: root.busy
                implicitHeight: 48
                radius: 24
                color: Appearance.withAlpha(root.foregroundColor, 0.12)

                Behavior on color {
                    ColorAnimation { duration: 280 }
                }

                Row {
                    anchors.centerIn: parent
                    spacing: 10

                    M3LoadingIndicator {
                        anchors.verticalCenter: parent.verticalCenter
                        contained: true
                        size: 30
                        running: root.busy
                        containerColor: root.accentColor
                        shapeColor: root.onAccentColor
                        label: root.busyIndicatorLabel
                    }

                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.busyLabel
                        font.pixelSize: 13
                        font.weight: 600
                        color: root.foregroundColor
                    }
                }
            }

            ColumnLayout {
                id: actionColumn
                Layout.fillWidth: true
                spacing: 10
                visible: !root.busy
            }
        }
    }
}
