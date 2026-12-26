import qs.modules.common
import qs.modules.common.widgets
import qs.services
import Qt5Compat.GraphicalEffects
import QtQuick

/**
 * Album art clipped to a spinning M3 Expressive 9-sided cookie.
 * The cookie shape rotates; the cover stays upright.
 */
Item {
    id: root

    // Kept for MusicPanel compatibility (unused).
    property string cavaConfig: ""

    implicitWidth: 200
    implicitHeight: 200

    property real angle: 0
    NumberAnimation on angle {
        from: 0
        to: 360
        duration: 14000
        loops: Animation.Infinite
        running: root.visible
        easing.type: Easing.Linear
    }

    Rectangle {
        id: art
        anchors.fill: parent
        color: Appearance.m3colors.m3surfaceContainerHighest
        layer.enabled: true
        layer.effect: OpacityMask {
            maskSource: CookieShape {
                width: art.width
                height: art.height
                points: 9
                alignToCorners: true
                color: "white"
                rotation: root.angle
            }
        }

        Image {
            id: cover
            anchors.fill: parent
            source: Music.artUrl
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            sourceSize.width: 512
            sourceSize.height: 512
        }

        MaterialSymbol {
            anchors.centerIn: parent
            visible: cover.status !== Image.Ready
            text: "music_note"
            iconSize: Math.round(root.width * 0.28)
            color: Appearance.m3colors.m3onSurfaceVariant
        }
    }
}
