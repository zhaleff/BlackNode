import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

// Shared panel header: cookie badge, title block and a trailing action slot.
RowLayout {
    id: root

    property string title: ""
    property string subtitle: ""
    property string icon: "notifications"
    property int iconPoints: 6
    property int iconSize: 44
    property real titleSize: 22
    property color iconContainer: Appearance.m3colors.m3primaryContainer
    property color iconColor: Appearance.m3colors.m3onPrimaryContainer

    default property alias actions: actionsRow.data

    Layout.fillWidth: true
    spacing: 12

    M3CookieBadge {
        Layout.alignment: Qt.AlignVCenter
        size: root.iconSize
        points: root.iconPoints
        icon: root.icon
        containerColor: root.iconContainer
        iconColor: root.iconColor
    }

    ColumnLayout {
        Layout.alignment: Qt.AlignVCenter
        spacing: 2

        StyledText {
            text: root.title
            font.pixelSize: root.titleSize
            font.weight: 700
            color: Appearance.m3colors.m3onSurface
        }

        StyledText {
            visible: root.subtitle.length > 0
            text: root.subtitle
            font.pixelSize: 12
            color: Appearance.m3colors.m3onSurfaceVariant
        }
    }

    Item { Layout.fillWidth: true }

    RowLayout {
        id: actionsRow
        Layout.alignment: Qt.AlignVCenter
        spacing: 8
    }
}
