import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

// One notification row: cookie + contained app icon, summary with inline
// age, full body text and a dismiss button revealed only on hover.
ExpressiveListItem {
    id: card

    required property var notification

    property bool animateIn: false
    property int staggerMs: 0
    property string timeLabel: ""
    padding: 14
    outerRadius: 16
    innerRadius: 4
    hoverRadius: 12
    interactive: false

    readonly property bool critical: (card.notification.urgency ?? "").toUpperCase() === "CRITICAL"
    readonly property string summaryText: card.notification.summary ?? ""
    readonly property string bodyText: card.notification.body ?? ""
    readonly property string iconPath: card.notification.icon ?? ""
    readonly property bool hasImagePath: card.iconPath.startsWith("/") || card.iconPath.startsWith("file://")
    readonly property string iconSource: card.iconPath.length === 0
        ? ""
        : card.iconPath.startsWith("file://")
            ? card.iconPath
            : "file://" + card.iconPath
    readonly property bool showActions: cardHover.hovered || removeButton.hovered

    signal removeRequested()

    opacity: 1
    property real entrance: 0
    transform: Translate { y: card.entrance }

    HoverHandler {
        id: cardHover
    }

    // Entrance plays only on the panel's initial reveal. Model resets from
    // search, filtering, refresh or deletion must not replay every row.
    Component.onCompleted: {
        if (!card.animateIn) return;
        card.opacity = 0;
        card.entrance = 8;
        appearDelay.start();
    }

    Timer {
        id: appearDelay
        interval: card.staggerMs
        onTriggered: appear.start()
    }

    ParallelAnimation {
        id: appear
        NumberAnimation {
            target: card
            property: "opacity"
            to: 1
            duration: 220
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.animationCurves.snappy
        }
        NumberAnimation {
            target: card
            property: "entrance"
            to: 0
            duration: 260
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.animationCurves.microBounce
        }
    }

    Behavior on implicitHeight {
        NumberAnimation {
            duration: 260
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.animationCurves.snappy
        }
    }

    RowLayout {
        id: cardRow
        anchors {
            top: parent.top
            left: parent.left
            right: parent.right
        }
        spacing: 12

        Item {
            id: leading
            Layout.alignment: Qt.AlignTop
            implicitWidth: 60
            implicitHeight: 60

            // M3E Cookie7Sided badge: app symbol, or icon inside it.
            CookieShape {
                anchors.fill: parent
                points: 7 // M3E Cookie7Sided
                alignToCorners: true
                color: card.critical
                    ? Appearance.m3colors.m3errorContainer
                    : Appearance.m3colors.m3primaryContainer

                Behavior on color { ColorAnimation { duration: 240 } }
            }

            // Dunst app icon: contained inside the cookie, never cropped or
            // blown up to fill it like cover art.
            Image {
                id: iconImage
                anchors {
                    fill: parent
                    margins: 10
                }
                source: card.iconSource
                sourceSize.width: 80
                sourceSize.height: 80
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                visible: card.hasImagePath && status === Image.Ready
            }

            MaterialSymbol {
                anchors.centerIn: parent
                visible: !iconImage.visible
                text: card.hasImagePath ? "image" : card.critical ? "error" : "notifications"
                iconSize: card.hasImagePath ? 24 : 22
                color: card.hasImagePath
                    ? Appearance.m3colors.m3onSurfaceVariant
                    : card.critical
                        ? Appearance.m3colors.m3onErrorContainer
                        : Appearance.m3colors.m3onPrimaryContainer

                Behavior on color { ColorAnimation { duration: 240 } }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignTop
            spacing: 4

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                StyledText {
                    id: summaryLabel
                    Layout.fillWidth: true
                    visible: card.summaryText.length > 0
                    text: card.summaryText
                    font.pixelSize: 15
                    font.weight: 600
                    lineHeight: 1.25
                    wrapMode: Text.Wrap
                    color: Appearance.m3colors.m3onSurface
                }

                StyledText {
                    Layout.alignment: Qt.AlignTop
                    visible: card.timeLabel.length > 0
                    text: card.timeLabel
                    font.pixelSize: 11
                    color: card.critical
                        ? Appearance.m3colors.m3error
                        : Appearance.m3colors.m3onSurfaceVariant
                    opacity: 0.8
                }

                M3IconButton {
                    id: removeButton
                    Layout.alignment: Qt.AlignTop
                    implicitWidth: 28
                    implicitHeight: 28
                    iconSize: 18
                    icon: "close"
                    label: "Remove notification"
                    opacity: card.showActions ? 1 : 0
                    enabled: card.showActions
                    onClicked: card.removeRequested()

                    Behavior on opacity {
                        NumberAnimation { duration: 120 }
                    }
                }
            }

            StyledText {
                id: bodyLabel
                Layout.fillWidth: true
                visible: card.bodyText.length > 0 && card.bodyText !== card.summaryText
                text: card.bodyText
                font.pixelSize: 13
                lineHeight: 1.35
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
                color: Appearance.m3colors.m3onSurfaceVariant
                opacity: 0.85
            }
        }
    }
}
