import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

// One What's New entry row: severity, date, title and collapsible body.
ExpressiveListItem {
    id: root

    required property var entry
    property bool expanded: false
    padding: 14

    readonly property string severity: String(root.entry.severity ?? "update").toLowerCase()
    readonly property string severityLabel: root.severity.length > 0
        ? root.severity.charAt(0).toUpperCase() + root.severity.slice(1)
        : "Update"
    readonly property color badgeContainer: {
        if (root.severity === "feature") return Appearance.m3colors.m3primaryContainer;
        if (root.severity === "change") return Appearance.m3colors.m3tertiaryContainer;
        if (root.severity === "fix") return Appearance.m3colors.m3errorContainer;
        return Appearance.m3colors.m3surfaceContainerHighest;
    }
    readonly property color badgeForeground: {
        if (root.severity === "feature") return Appearance.m3colors.m3onPrimaryContainer;
        if (root.severity === "change") return Appearance.m3colors.m3onTertiaryContainer;
        if (root.severity === "fix") return Appearance.m3colors.m3onErrorContainer;
        return Appearance.m3colors.m3onSurfaceVariant;
    }
    readonly property string badgeIcon: {
        if (root.severity === "feature") return "auto_awesome";
        if (root.severity === "change") return "swap_horiz";
        if (root.severity === "fix") return "bug_report";
        return "new_releases";
    }
    readonly property color primaryText: root.selected
        ? Appearance.m3colors.m3onSecondaryContainer
        : Appearance.m3colors.m3onSurface
    readonly property color secondaryText: root.selected
        ? Appearance.m3colors.m3onSecondaryContainer
        : Appearance.m3colors.m3onSurfaceVariant
    readonly property string dateLabel: {
        const months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun",
            "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
        const raw = String(root.entry.date ?? "");
        const parts = raw.split("-");
        if (parts.length !== 3) return raw;
        const month = Number(parts[1]);
        const day = Number(parts[2]);
        if (!Number.isFinite(month) || month < 1 || month > 12 || !Number.isFinite(day)) return raw;
        return `${months[month - 1]} ${day}, ${parts[0]}`;
    }

    signal expandRequested()

    onClicked: root.expandRequested()

    ColumnLayout {
        anchors {
            top: parent.top
            left: parent.left
            right: parent.right
        }
        spacing: 6

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Rectangle {
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: badgeRow.implicitWidth + 16
                implicitHeight: 22
                radius: 11
                color: root.badgeContainer

                Row {
                    id: badgeRow
                    anchors.centerIn: parent
                    spacing: 4

                    MaterialSymbol {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.badgeIcon
                        iconSize: 12
                        color: root.badgeForeground
                    }

                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.severityLabel
                        font.pixelSize: 10
                        font.weight: 700
                        color: root.badgeForeground
                    }
                }
            }

            StyledText {
                Layout.fillWidth: true
                text: root.dateLabel
                font.pixelSize: 11
                font.weight: 500
                elide: Text.ElideRight
                color: root.secondaryText
                opacity: root.selected ? 0.8 : 0.75
            }

            M3IconButton {
                implicitWidth: 28
                implicitHeight: 28
                iconSize: 18
                icon: "expand_more"
                iconRotation: root.expanded ? 180 : 0
                foregroundColor: root.selected
                    ? Appearance.m3colors.m3onSecondaryContainer
                    : "transparent"
                label: root.expanded ? "Collapse update" : "Expand update"
                onClicked: root.expandRequested()
            }
        }

        StyledText {
            Layout.fillWidth: true
            text: String(root.entry.title ?? "")
            font.pixelSize: 15
            font.weight: 600
            wrapMode: Text.Wrap
            color: root.primaryText
        }

        StyledText {
            Layout.fillWidth: true
            visible: String(root.entry.body ?? "").length > 0
            text: String(root.entry.body ?? "")
            font.pixelSize: 13
            lineHeight: 1.35
            wrapMode: Text.Wrap
            maximumLineCount: root.expanded ? 100 : 2
            elide: Text.ElideRight
            color: root.secondaryText
            opacity: root.selected ? 0.82 : 1
        }
    }
}
