import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

// Password step for joining a secured WiFi network.
Item {
    id: root

    property string ssid: ""
    property string error: ""
    property bool busy: false
    property bool active: ssid.length > 0
    property string passwordText: ""
    property bool showPassword: false

    signal closeRequested()
    signal connectRequested(string ssid, string password)

    visible: opacity > 0
    opacity: root.active ? 1 : 0

    Behavior on opacity {
        NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
    }

    onActiveChanged: {
        if (!root.active) return;
        root.passwordText = "";
        root.showPassword = false;
        passwordField.text = "";
        Qt.callLater(() => passwordField.forceFocus());
    }

    function submit() {
        if (root.passwordText.length === 0 || root.busy) return;
        root.connectRequested(root.ssid, root.passwordText);
    }

    Rectangle {
        anchors.fill: parent
        color: Appearance.withAlpha(Appearance.m3colors.m3scrim, 0.45)

        MouseArea {
            anchors.fill: parent
            onClicked: root.closeRequested()
        }
    }

    Rectangle {
        id: sheet
        anchors.centerIn: parent
        width: Math.min(parent.width - 48, 440)
        height: Math.min(parent.height - 48, formColumn.implicitHeight + 32)
        radius: 28
        color: Appearance.m3colors.m3surfaceContainerHigh
        clip: true
        scale: root.active ? 1 : 0.94

        Behavior on height {
            NumberAnimation {
                duration: 220
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animationCurves.snappy
            }
        }

        Behavior on scale {
            SpringAnimation { spring: 4; damping: 0.62 }
        }

        MouseArea {
            anchors.fill: parent
            onClicked: {}
        }

        ColumnLayout {
            id: formColumn
            anchors {
                top: parent.top
                left: parent.left
                right: parent.right
                margins: 16
            }
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                M3CookieBadge {
                    size: 32
                    points: 5
                    icon: "lock"
                    containerColor: Appearance.m3colors.m3primaryContainer
                    iconColor: Appearance.m3colors.m3onPrimaryContainer
                }

                StyledText {
                    Layout.fillWidth: true
                    text: root.ssid
                    font.pixelSize: 16
                    font.weight: 700
                    elide: Text.ElideRight
                    color: Appearance.m3colors.m3onSurface
                }

                M3IconButton {
                    implicitWidth: 34
                    implicitHeight: 34
                    iconSize: 18
                    icon: "close"
                    label: "Close password"
                    onClicked: root.closeRequested()
                }
            }

            StyledText {
                Layout.fillWidth: true
                text: "Enter the password for this network."
                font.pixelSize: 11
                wrapMode: Text.Wrap
                color: Appearance.m3colors.m3onSurfaceVariant
            }

            M3TextField {
                id: passwordField
                Layout.fillWidth: true
                label: "Password"
                placeholder: "Network password"
                echoMode: root.showPassword ? TextInput.Normal : TextInput.Password
                trailingIcon: root.showPassword ? "visibility_off" : "visibility"
                errorText: root.error
                onTextChanged: root.passwordText = text
                onTrailingIconClicked: root.showPassword = !root.showPassword
                onAccepted: root.submit()
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Item { Layout.fillWidth: true }

                M3Button {
                    label: "Cancel"
                    variant: "text"
                    buttonHeight: 34
                    labelSize: 11
                    onClicked: root.closeRequested()
                }

                Item {
                    implicitWidth: connectButton.implicitWidth
                    implicitHeight: 34

                    M3Button {
                        id: connectButton
                        anchors.fill: parent
                        visible: !root.busy
                        label: "Connect"
                        icon: "link"
                        variant: "filled"
                        buttonHeight: 34
                        iconSize: 15
                        labelSize: 11
                        enabled: root.passwordText.length > 0
                        onClicked: root.submit()
                    }

                    M3LoadingIndicator {
                        anchors.centerIn: parent
                        visible: root.busy
                        contained: true
                        size: 30
                        running: root.busy
                        label: "Connecting to WiFi"
                    }
                }
            }
        }
    }
}
