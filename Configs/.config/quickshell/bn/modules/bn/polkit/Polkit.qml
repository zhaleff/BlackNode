import qs
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Polkit

Scope {
    id: root

    readonly property var flow: agent.flow
    readonly property bool pending: agent.flow ? !agent.flow.isCompleted : false

    function focusedScreenName() {
        return Hyprland.focusedMonitor?.name ?? Quickshell.screens[0]?.name ?? "";
    }

    function cancel() {
        if (agent.flow) agent.flow.cancelAuthenticationRequest();
    }

    PolkitAgent {
        id: agent
    }

    Variants {
        model: Quickshell.screens

        delegate: Loader {
            id: panelLoader
            required property var modelData
            active: root.pending && modelData.name === root.focusedScreenName()

            sourceComponent: PolkitPanel {
                screen: panelLoader.modelData
                flow: root.flow
                onDismiss: root.cancel()
            }
        }
    }

    IpcHandler {
        target: "polkit"

        function cancel(): void {
            root.cancel();
        }
    }
}
