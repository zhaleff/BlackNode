import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

// One notification card: icon, time, summary, expandable body and dismiss.
M3Card {
    id: card

    required property var notification

    property bool expanded: false
    property string timeLabel: ""

    readonly property bool critical: (card.notification.urgency ?? "").toUpperCase() === "CRITICAL"
    readonly property string summaryText: card.notification.summary ?? ""
    readonly property string bodyText: card.notification.body ?? ""
    readonly property string iconPath: card.notification.icon ?? ""
    readonly property bool expandable: card.bodyText.length > 0 && card.bodyText !== card.summaryText
    // Icon rides the app-name line on tall cards, stays centered on compact ones.
    readonly property bool multiline: card.expanded || summaryLabel.lineCount + bodyLabel.lineCount > 2

    signal expandRequested()
    signal removeRequested()

    opacity: 0
    property real entrance: 8
    transform: Translate { y: card.entrance }

    Component.onCompleted: appear.start()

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
            duration: 240
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.animationCurves.snappy
        }
    }

    MouseArea {
        parent: card
        anchors.fill: parent
        z: -1
        cursorShape: card.expandable ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: {
            if (card.expandable) card.expandRequested();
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
            Layout.alignment: card.multiline ? Qt.AlignTop : Qt.AlignVCenter
            implicitWidth: 52
            implicitHeight: 52

            CookieShape {
                anchors.fill: parent
                points: 9 // M3E Cookie9Sided
                alignToCorners: true
                color: card.critical
                    ? Appearance.m3colors.m3errorContainer
                    : Appearance.m3colors.m3primaryContainer
            }

            Image {
                id: iconImage
                anchors.centerIn: parent
                width: 26
                height: 26
                source: card.iconPath.length > 0 ? "file://" + card.iconPath : ""
                sourceSize.width: 52
                sourceSize.height: 52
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
                    : Appearance.m3colors.m3onPrimaryContainer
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
            }
        }
    }
}
