import qs.modules.common
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Layouts

// One WiFi network as an expressive row: state cookie, live data and actions.
ExpressiveListItem {
    id: row

    required property var network

    property bool busy: false
    property bool showDetails: false

    signal connectRequested()
    signal detailsRequested()

    interactive: true
    padding: 12

    readonly property bool active: row.network.active === true
    readonly property bool saved: row.network.saved === true
    readonly property bool secure: row.network.secure === true
    readonly property int signal: row.network.signal ?? -1
    readonly property color stateColor: {
        if (row.active) return Appearance.m3colors.m3primary;
        if (row.saved) return Appearance.m3colors.m3tertiary;
        return Appearance.m3colors.m3onSurfaceVariant;
    }
    readonly property string signalIcon: {
        if (row.signal < 0) return "wifi";
        if (row.signal >= 65) return "wifi";
        if (row.signal >= 35) return "wifi_2_bar";
        return "wifi_1_bar";
    }

    onClicked: row.connectRequested()

    RowLayout {
        anchors {
            top: parent.top
            left: parent.left
            right: parent.right
        }
        spacing: 10

        Item {
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: 36
            implicitHeight: 36

            CookieShape {
                anchors.fill: parent
                points: 4
                color: Appearance.withAlpha(row.stateColor, row.selected ? 0.28 : 0.16)

                Behavior on color {
                    ColorAnimation { duration: 260 }
                }
            }

            MaterialSymbol {
                anchors.centerIn: parent
                text: row.signalIcon
                iconSize: 19
                color: row.stateColor

                Behavior on color {
                    ColorAnimation { duration: 260 }
                }
            }

            MaterialSymbol {
                anchors {
                    right: parent.right
                    bottom: parent.bottom
                    margins: 1
                }
                visible: row.secure
                text: "lock"
                iconSize: 11
                color: row.stateColor
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 2

            StyledText {
                Layout.fillWidth: true
                text: row.network.ssid
                font.pixelSize: 13
                font.weight: 600
                elide: Text.ElideRight
                color: row.selected
                    ? Appearance.m3colors.m3onSecondaryContainer
                    : Appearance.m3colors.m3onSurface
            }

            RowLayout {
                spacing: 5

                StyledText {
                    text: row.active
                        ? "Connected"
                        : row.saved ? "Saved" : row.secure ? "Secured" : "Open"
                    font.pixelSize: 11
                    font.weight: 600
                    color: row.selected
                        ? Appearance.m3colors.m3onSecondaryContainer
                        : row.stateColor
                }

                StyledText {
                    visible: row.signal >= 0
                    text: `· ${row.signal}%`
                    font.pixelSize: 10
                    color: row.selected
                        ? Appearance.m3colors.m3onSecondaryContainer
                        : Appearance.m3colors.m3onSurfaceVariant
                    opacity: 0.75
                }

                StyledText {
                    visible: String(row.network.band ?? "").length > 0
                    text: `· ${row.network.band}`
                    font.pixelSize: 10
                    color: row.selected
                        ? Appearance.m3colors.m3onSecondaryContainer
                        : Appearance.m3colors.m3onSurfaceVariant
                    opacity: 0.7
                }

                StyledText {
                    visible: row.secure && String(row.network.security ?? "").length > 0
                    Layout.fillWidth: true
                    text: `· ${row.network.security}`
                    font.pixelSize: 10
                    elide: Text.ElideRight
                    color: row.selected
                        ? Appearance.m3colors.m3onSecondaryContainer
                        : Appearance.m3colors.m3onSurfaceVariant
                    opacity: 0.6
                }
            }
        }

        M3IconButton {
            Layout.alignment: Qt.AlignVCenter
            visible: !row.busy && row.showDetails
            implicitWidth: 30
            implicitHeight: 30
            iconSize: 16
            icon: "settings"
            label: "Network settings"
            opacity: hovered || row.selected ? 1 : 0.5
            onClicked: row.detailsRequested()

            Behavior on opacity {
                NumberAnimation { duration: 140 }
            }
        }

        M3IconButton {
            Layout.alignment: Qt.AlignVCenter
            visible: !row.busy
            implicitWidth: 32
            implicitHeight: 32
            iconSize: 17
            icon: row.active ? "link_off" : row.saved ? "link" : "add_link"
            label: row.active ? "Disconnect network"
                : row.saved ? "Connect to network" : "Join network"
            opacity: hovered || row.selected ? 1 : 0.55
            onClicked: row.connectRequested()

            Behavior on opacity {
                NumberAnimation { duration: 140 }
            }
        }

        M3LoadingIndicator {
            Layout.alignment: Qt.AlignVCenter
            visible: row.busy
            contained: true
            size: 28
            running: row.busy
            label: "Working on WiFi network"
        }
    }
}
