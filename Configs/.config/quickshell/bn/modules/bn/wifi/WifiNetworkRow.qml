import qs.modules.common
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Layouts

// One WiFi network as a separated expressive row: tonal cookie with a lock
// badge, clear state line, signal meter and trailing settings / connect actions.
ExpressiveListItem {
    id: row

    required property var network

    property bool busy: false
    property bool showDetails: false

    signal connectRequested()
    signal detailsRequested()

    interactive: true
    padding: 14
    outerRadius: 16
    innerRadius: 4
    hoverRadius: 14

    readonly property bool active: row.network.active === true
    readonly property bool saved: row.network.saved === true
    readonly property bool secure: row.network.secure === true
    readonly property int signal: Number(row.network.signal ?? -1)
    readonly property string band: String(row.network.band ?? "")
    readonly property string security: String(row.network.security ?? "")
    readonly property int litBars: {
        if (row.signal < 0) return 0;
        if (row.signal >= 65) return 3;
        if (row.signal >= 35) return 2;
        return 1;
    }
    readonly property color stateColor: {
        if (row.active) return Appearance.m3colors.m3primary;
        if (row.saved) return Appearance.m3colors.m3tertiary;
        return Appearance.m3colors.m3onSurfaceVariant;
    }
    readonly property color foreground: row.selected
        ? Appearance.m3colors.m3onSecondaryContainer
        : Appearance.m3colors.m3onSurface
    readonly property color secondaryForeground: row.selected
        ? Appearance.m3colors.m3onSecondaryContainer
        : Appearance.m3colors.m3onSurfaceVariant
    readonly property color accent: row.selected
        ? Appearance.m3colors.m3onSecondaryContainer
        : row.stateColor
    readonly property string stateLabel: row.active
        ? "Connected"
        : row.saved ? "Saved" : row.secure ? "Secured" : "Open"
    readonly property string signalIcon: {
        if (row.signal < 0) return "wifi";
        if (row.signal >= 65) return "wifi";
        if (row.signal >= 35) return "wifi_2_bar";
        return "wifi_1_bar";
    }
    readonly property string detailText: {
        const parts = [];
        if (row.signal >= 0) parts.push(`${row.signal}%`);
        if (row.band.length > 0) parts.push(row.band);
        if (row.secure && row.security.length > 0) parts.push(row.security);
        return parts.join(" · ");
    }

    onClicked: row.connectRequested()

    onActiveChanged: {
        orb.scale = 1.14;
        glyph.scale = 0.8;
        pop.restart();
    }

    ParallelAnimation {
        id: pop
        SpringAnimation {
            target: orb
            property: "scale"
            to: 1
            spring: 3.2
            damping: 0.44
        }
        SpringAnimation {
            target: glyph
            property: "scale"
            to: 1
            spring: 3.8
            damping: 0.5
        }
    }

    RowLayout {
        anchors {
            top: parent.top
            left: parent.left
            right: parent.right
        }
        spacing: 12

        Item {
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: 44
            implicitHeight: 44

            CookieShape {
                id: orb
                anchors.fill: parent
                points: 4
                color: Appearance.withAlpha(row.stateColor, row.selected ? 0.34 : 0.22)

                Behavior on color {
                    ColorAnimation { duration: 260 }
                }
            }

            MaterialSymbol {
                id: glyph
                anchors.centerIn: parent
                text: row.signalIcon
                iconSize: 22
                fill: row.active ? 1 : 0
                color: row.accent

                Behavior on color {
                    ColorAnimation { duration: 260 }
                }
            }

            Rectangle {
                visible: row.secure
                anchors {
                    right: parent.right
                    bottom: parent.bottom
                    rightMargin: -1
                    bottomMargin: -1
                }
                implicitWidth: 18
                implicitHeight: 18
                radius: 9
                color: row.selected
                    ? Appearance.m3colors.m3secondaryContainer
                    : Appearance.m3colors.m3surfaceContainerHigh

                MaterialSymbol {
                    anchors.centerIn: parent
                    text: "lock"
                    iconSize: 11
                    fill: 1
                    color: row.accent
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 4

            StyledText {
                Layout.fillWidth: true
                text: row.network.ssid
                font.pixelSize: 14
                font.weight: 600
                elide: Text.ElideRight
                color: row.foreground

                Behavior on color {
                    ColorAnimation { duration: 180 }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 5

                Rectangle {
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: 7
                    implicitHeight: 7
                    radius: 3.5
                    color: row.selected ? row.foreground : row.stateColor

                    Behavior on color {
                        ColorAnimation { duration: 220 }
                    }
                }

                StyledText {
                    text: row.stateLabel
                    font.pixelSize: 11
                    font.weight: 600
                    color: row.accent

                    Behavior on color {
                        ColorAnimation { duration: 180 }
                    }
                }

                StyledText {
                    Layout.fillWidth: true
                    visible: row.detailText.length > 0
                    text: `· ${row.detailText}`
                    font.pixelSize: 11
                    elide: Text.ElideRight
                    color: row.secondaryForeground
                    opacity: 0.85
                }

                Item { Layout.fillWidth: true }
            }
        }

        // Compact signal meter: three rounded bars lit by signal strength.
        Item {
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: 18
            implicitHeight: 16

            Row {
                anchors {
                    right: parent.right
                    bottom: parent.bottom
                }
                spacing: 3

                Repeater {
                    model: [6, 10, 14]

                    delegate: Rectangle {
                        required property int index
                        required property int modelData

                        width: 4
                        height: modelData
                        radius: 2
                        anchors.bottom: parent.bottom
                        color: index < row.litBars
                            ? row.accent
                            : Appearance.withAlpha(row.secondaryForeground, 0.24)

                        Behavior on color {
                            ColorAnimation { duration: 220 }
                        }
                    }
                }
            }
        }

        RowLayout {
            Layout.alignment: Qt.AlignVCenter
            spacing: 2

            M3IconButton {
                visible: !row.busy && row.showDetails
                implicitWidth: 38
                implicitHeight: 38
                iconSize: 19
                icon: "settings"
                label: "Network settings"
                variant: "standard"
                foregroundColor: row.secondaryForeground
                onClicked: row.detailsRequested()
            }

            M3IconButton {
                visible: !row.busy
                implicitWidth: 38
                implicitHeight: 38
                iconSize: 19
                icon: row.active ? "link_off" : row.saved ? "link" : "add_link"
                label: row.active ? "Disconnect network"
                    : row.saved ? "Connect to network" : "Join network"
                variant: row.active ? "standard" : "tonal"
                foregroundColor: row.active
                    ? row.accent
                    : row.selected ? Appearance.m3colors.m3onSecondaryContainer : "transparent"
                onClicked: row.connectRequested()
            }

            M3LoadingIndicator {
                visible: row.busy
                contained: true
                size: 36
                running: row.busy
                label: "Working on WiFi network"
            }
        }
    }
}
