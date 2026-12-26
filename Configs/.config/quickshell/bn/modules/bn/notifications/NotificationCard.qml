import qs.modules.common
import qs.modules.common.widgets
import Qt5Compat.GraphicalEffects
import QtQuick
import QtQuick.Layouts

// One notification row: app icon or cover image, time, summary, expandable
// body and dismiss. Rows group into a connected M3E list.
ExpressiveListItem {
    id: card

    required property var notification

    property bool expanded: false
    property bool animateIn: false
    property int staggerMs: 0
    property string timeLabel: ""
    padding: 14
    outerRadius: 20
    innerRadius: 5
    hoverRadius: 18

    readonly property bool critical: (card.notification.urgency ?? "").toUpperCase() === "CRITICAL"
    readonly property string summaryText: card.notification.summary ?? ""
    readonly property string bodyText: card.notification.body ?? ""
    readonly property string iconPath: card.notification.icon ?? ""
    readonly property bool expandable: card.bodyText.length > 0 && card.bodyText !== card.summaryText
    readonly property bool hasImagePath: card.iconPath.startsWith("/") || card.iconPath.startsWith("file://")
    readonly property string iconSource: card.iconPath.length === 0
        ? ""
        : card.iconPath.startsWith("file://")
            ? card.iconPath
            : "file://" + card.iconPath
    // Icon rides the app-name line on tall cards, stays centered on compact ones.
    readonly property bool multiline: card.expanded || summaryLabel.lineCount + bodyLabel.lineCount > 2

    signal expandRequested()
    signal removeRequested()

    opacity: 1
    property real entrance: 0
    transform: Translate { y: card.entrance }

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

    onClicked: {
        if (card.expandable) card.expandRequested();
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
            Layout.alignment: card.multiline ? Qt.AlignTop : Qt.AlignVCenter
            implicitWidth: 60
            implicitHeight: 60

            // M3E Cookie7Sided badge: app symbol, or cover art clipped to it.
            CookieShape {
                anchors.fill: parent
                points: 7 // M3E Cookie7Sided
                alignToCorners: true
                color: card.critical
                    ? Appearance.m3colors.m3errorContainer
                    : Appearance.m3colors.m3primaryContainer

                Behavior on color { ColorAnimation { duration: 240 } }
            }

            Image {
                id: iconImage
                anchors.fill: parent
                source: card.iconSource
                sourceSize.width: 120
                sourceSize.height: 120
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                visible: card.hasImagePath && status === Image.Ready
                layer.enabled: visible
                layer.effect: OpacityMask {
                    maskSource: CookieShape {
                        width: iconImage.width
                        height: iconImage.height
                        points: 7 // M3E Cookie7Sided
                        alignToCorners: true
                        color: "black"
                    }
                }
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
            spacing: 2

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                StyledText {
                    Layout.fillWidth: true
                    text: card.timeLabel
                    font.pixelSize: 11
                    elide: Text.ElideRight
                    color: card.critical
                        ? Appearance.m3colors.m3error
                        : Appearance.m3colors.m3onSurfaceVariant
                    opacity: 0.8
                }

                M3IconButton {
                    visible: card.expandable
                    implicitWidth: 28
                    implicitHeight: 28
                    iconSize: 18
                    icon: "expand_more"
                    iconRotation: card.expanded ? 180 : 0
                    label: card.expanded ? "Collapse notification" : "Expand notification"
                    onClicked: card.expandRequested()
                }

                M3IconButton {
                    implicitWidth: 32
                    implicitHeight: 32
                    iconSize: 20
                    icon: "close"
                    label: "Remove notification"
                    onClicked: card.removeRequested()
                }
            }

            StyledText {
                id: summaryLabel
                Layout.fillWidth: true
                Layout.topMargin: 2
                visible: card.summaryText.length > 0
                text: card.summaryText
                font.pixelSize: 15
                font.weight: 600
                wrapMode: Text.Wrap
                color: Appearance.m3colors.m3onSurface
            }

            StyledText {
                id: bodyLabel
                Layout.fillWidth: true
                visible: card.bodyText.length > 0 && card.bodyText !== card.summaryText
                text: card.bodyText
                font.pixelSize: 13
                lineHeight: 1.35
                wrapMode: Text.Wrap
                maximumLineCount: card.expanded ? 100 : 1
                elide: Text.ElideRight
                color: Appearance.m3colors.m3onSurfaceVariant
                opacity: card.expanded ? 1 : 0.72

                Behavior on opacity {
                    NumberAnimation {
                        duration: 180
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Appearance.animationCurves.snappy
                    }
                }
            }
        }
    }
}
