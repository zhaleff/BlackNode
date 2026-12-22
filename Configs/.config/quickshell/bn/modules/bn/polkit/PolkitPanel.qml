// M3 Expressive notes for this dialog:
// - Container: surfaceContainerHigh, 28 shape, no outline.
// - Hero: CookieShape points 7 (M3E Cookie7Sided) + Material Symbol.
// - Field: filled text field (surfaceContainerHighest), 20 shape, 2dp focus/error.
// - Actions: text button (Cancel) + filled button (Authenticate).

import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: root
    visible: true
    color: "transparent"
    WlrLayershell.namespace: "quickshell:polkit"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0
    anchors {
        left: true
        right: true
        top: true
        bottom: true
    }

    required property var flow
    signal dismiss()

    readonly property string prompt: {
        const raw = (root.flow?.inputPrompt ?? "").trim().replace(/:$/, "");
        return raw.length > 0 ? raw : (root.passwordVisible ? "Password" : "Response");
    }
    readonly property string message: {
        const raw = root.flow?.message ?? "";
        return raw.endsWith(".") ? raw.slice(0, -1) : raw;
    }
    readonly property bool responseRequired: root.flow?.isResponseRequired ?? true
    readonly property string polkitError: root.flow?.supplementaryIsError
        ? (root.flow?.supplementaryMessage ?? "")
        : ""
    readonly property bool hasError: root.localError.length > 0 || root.polkitError.length > 0
    readonly property string errorText: root.polkitError.length > 0 ? root.polkitError : root.localError

    property bool passwordVisible: false
    property string localError: ""
    property bool closing: false

    function requestClose() {
        if (root.closing) return;
        root.closing = true;
        exitAnim.start();
    }

    function submit() {
        if (!root.flow || !root.responseRequired) return;
        if (inputField.text.length === 0) {
            inputField.forceActiveFocus();
            return;
        }
        root.localError = "";
        root.flow.submit(inputField.text);
        inputField.text = "";
    }

    Component.onCompleted: {
        inputField.forceActiveFocus();
        intro.start();
    }

    Connections {
        target: root.flow

        function onAuthenticationFailed() {
            root.localError = "Incorrect password. Try again.";
            shakeAnim.restart();
            inputField.text = "";
            inputField.forceActiveFocus();
        }

        function onIsResponseRequiredChanged() {
            if (root.flow?.isResponseRequired) inputField.forceActiveFocus();
        }
    }

    Rectangle {
        anchors.fill: parent
        color: Appearance.withAlpha(Appearance.m3colors.m3scrim, 0.45)
    }

    Rectangle {
        id: card
        anchors.centerIn: parent
        width: Math.min(parent.width - 48, 420)
        implicitHeight: content.implicitHeight + 48
        radius: 28
        color: Appearance.m3colors.m3surfaceContainerHigh
        opacity: 0
        scale: 0.92
        transform: [
            Translate {
                id: cardShift
                y: 24
            },
            Translate {
                id: shake
                x: 0
            }
        ]

        Shortcut {
            sequence: "Escape"
            onActivated: root.requestClose()
        }

        ParallelAnimation {
            id: intro
            NumberAnimation {
                target: card
                property: "opacity"
                to: 1
                duration: 150
            }
            NumberAnimation {
                target: card
                property: "scale"
                to: 1
                duration: 220
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animationCurves.microBounce
            }
            NumberAnimation {
                target: cardShift
                property: "y"
                to: 0
                duration: 220
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animationCurves.microBounce
            }
        }

        ParallelAnimation {
            id: exitAnim
            NumberAnimation {
                target: card
                property: "opacity"
                to: 0
                duration: 120
            }
            NumberAnimation {
                target: card
                property: "scale"
                to: 0.96
                duration: 140
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animationCurves.snappy
            }
            onFinished: root.dismiss()
        }

        SequentialAnimation {
            id: shakeAnim
            NumberAnimation { target: shake; property: "x"; to: 8; duration: 45 }
            NumberAnimation { target: shake; property: "x"; to: -8; duration: 75 }
            NumberAnimation { target: shake; property: "x"; to: 5; duration: 60 }
            NumberAnimation { target: shake; property: "x"; to: 0; duration: 55 }
        }

        ColumnLayout {
            id: content
            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                margins: 24
            }
            spacing: 20

            RowLayout {
                Layout.fillWidth: true
                spacing: 16

                Item {
                    implicitWidth: 64
                    implicitHeight: 64

                    CookieShape {
                        anchors.fill: parent
                        points: 7 // M3E Cookie7Sided
                        color: Appearance.m3colors.m3primaryContainer
                    }

                    MaterialSymbol {
                        anchors.centerIn: parent
                        text: "lock"
                        iconSize: 28
                        color: Appearance.m3colors.m3onPrimaryContainer
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    StyledText {
                        Layout.fillWidth: true
                        text: "Authentication required"
                        font.pixelSize: 24
                        font.weight: Font.DemiBold
                        wrapMode: Text.Wrap
                        color: Appearance.m3colors.m3onSurface
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: "Administrator privileges"
                        font.pixelSize: 14
                        color: Appearance.m3colors.m3onSurfaceVariant
                    }
                }
            }

            StyledText {
                Layout.fillWidth: true
                visible: root.message.length > 0
                text: root.message
                font.pixelSize: 15
                lineHeight: 1.2
                wrapMode: Text.Wrap
                color: Appearance.m3colors.m3onSurfaceVariant
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 8

                StyledText {
                    text: root.prompt
                    font.pixelSize: 12
                    font.weight: 600
                    font.letterSpacing: 0.4
                    color: root.hasError
                        ? Appearance.m3colors.m3error
                        : Appearance.m3colors.m3onSurfaceVariant
                }

                Rectangle {
                    id: field
                    Layout.fillWidth: true
                    implicitHeight: 58
                    radius: 20
                    color: Appearance.m3colors.m3surfaceContainerHighest
                    border.width: inputField.activeFocus || root.hasError ? 2 : 0
                    border.color: root.hasError
                        ? Appearance.m3colors.m3error
                        : Appearance.m3colors.m3primary

                    Behavior on border.color {
                        ColorAnimation { duration: 120 }
                    }

                    RowLayout {
                        anchors {
                            fill: parent
                            leftMargin: 16
                            rightMargin: 8
                        }
                        spacing: 10

                        MaterialSymbol {
                            Layout.alignment: Qt.AlignVCenter
                            text: "key"
                            iconSize: 20
                            color: root.hasError
                                ? Appearance.m3colors.m3error
                                : Appearance.m3colors.m3onSurfaceVariant
                        }

                        TextInput {
                            id: inputField
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            enabled: root.responseRequired
                            clip: true
                            focus: true
                            font.family: Appearance.font.family.main
                            font.pixelSize: 16
                            color: Appearance.m3colors.m3onSurface
                            selectionColor: Appearance.m3colors.m3primary
                            selectedTextColor: Appearance.m3colors.m3onPrimary
                            echoMode: root.passwordVisible ? TextInput.Normal : TextInput.Password
                            passwordCharacter: "•"
                            passwordMaskDelay: 400
                            onAccepted: root.submit()

                            Accessible.role: Accessible.EditableText
                            Accessible.name: root.prompt

                            StyledText {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: inputField.text.length === 0
                                text: `Enter ${root.prompt.toLowerCase()}`
                                font: inputField.font
                                color: Appearance.withAlpha(Appearance.m3colors.m3onSurfaceVariant, 0.6)
                            }
                        }

                        M3IconButton {
                            Layout.alignment: Qt.AlignVCenter
                            implicitWidth: 40
                            implicitHeight: 40
                            icon: root.passwordVisible ? "visibility_off" : "visibility"
                            label: root.passwordVisible ? "Hide password" : "Show password"
                            onClicked: {
                                root.passwordVisible = !root.passwordVisible;
                                inputField.forceActiveFocus();
                            }
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    visible: root.hasError
                    spacing: 6

                    MaterialSymbol {
                        text: "error"
                        iconSize: 16
                        color: Appearance.m3colors.m3error
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: root.errorText
                        font.pixelSize: 12
                        wrapMode: Text.Wrap
                        color: Appearance.m3colors.m3error
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Item { Layout.fillWidth: true }

                M3Button {
                    label: "Cancel"
                    variant: "text"
                    buttonHeight: 48
                    iconSize: 18
                    labelSize: 14
                    onClicked: root.requestClose()
                }

                M3Button {
                    label: "Authenticate"
                    icon: "lock_open"
                    variant: "filled"
                    buttonHeight: 48
                    iconSize: 18
                    labelSize: 14
                    enabled: root.responseRequired
                    onClicked: root.submit()
                }
            }
        }
    }


}
