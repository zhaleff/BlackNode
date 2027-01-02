import qs.modules.common
import qs.modules.common.widgets
import qs.modules.bn.common
import qs.services
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: root

    signal closeFinished()

    property bool ready: false
    property bool closing: false
    property int tabIndex: 0
    property string query: ""
    readonly property real maxPanelHeight: Math.min(root.height - 100, 680)
    readonly property real maxListHeight: Math.max(152, root.maxPanelHeight - 240)
    readonly property real listPreferredHeight: Math.max(152, Math.min(root.maxListHeight, taskList.contentHeight))
    readonly property var tabItems: [
        { label: "Pending", icon: "radio_button_unchecked", count: Tasks.pendingCount },
        { label: "Completed", icon: "check_circle", count: Tasks.doneCount }
    ]
    readonly property var visibleTasks: {
        const base = root.tabIndex === 0 ? Tasks.pending : Tasks.completed;
        const needle = root.query.trim().toLowerCase();
        if (needle.length === 0) return base;
        return base.filter(task => `${task.title} ${task.notes}`.toLowerCase().includes(needle));
    }

    function pad(value) {
        return String(value).padStart(2, "0");
    }

    function formatDue(timestamp) {
        const date = new Date(timestamp);
        const now = new Date();
        const time = `${root.pad(date.getHours())}:${root.pad(date.getMinutes())}`;
        if (date.toDateString() === now.toDateString()) return `Today ${time}`;
        const tomorrow = new Date(now);
        tomorrow.setDate(now.getDate() + 1);
        if (date.toDateString() === tomorrow.toDateString()) return `Tomorrow ${time}`;
        return `${date.getDate()}/${date.getMonth() + 1} ${time}`;
    }

    function isOverdue(timestamp) {
        return timestamp > 0 && timestamp < Date.now();
    }

    function isSoon(timestamp) {
        return timestamp > 0 && timestamp - Date.now() <= Tasks.soonMinutes * 60000;
    }

    function requestClose() {
        taskForm.close();
        root.closing = true;
    }

    function handleCloseRequest() {
        if (taskForm.opened) {
            taskForm.close();
            return;
        }
        root.requestClose();
    }

    function scrollList(direction) {
        const limit = Math.max(0, taskList.contentHeight - taskList.height);
        taskList.contentY = Math.max(0, Math.min(limit, taskList.contentY + direction * 72));
    }

    onTabIndexChanged: navigation.clamp()
    onVisibleTasksChanged: navigation.clamp()

    PanelNavigation {
        id: navigation
        list: taskList
        searchField: searchField
        tabs: tabTabs
        tabCount: 2
        modalOpen: taskForm.opened

        onActivated: index => {
            const task = root.visibleTasks[index];
            if (task) Tasks.toggle(task.id);
        }
        onCloseRequested: root.requestClose()
        onModalDismissRequested: taskForm.close()
        onTabRequested: index => root.tabIndex = index
    }

    visible: true
    color: "transparent"
    WlrLayershell.namespace: "quickshell:tasks"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    Component.onCompleted: readyTimer.start()

    Timer {
        id: readyTimer
        interval: 16
        onTriggered: {
            root.ready = true;
            navigation.clamp();
            keyCatcher.forceActiveFocus();
        }
    }

    PanelSurface {
        anchors.fill: parent
        opened: root.ready && !root.closing
        surfaceWidth: Math.min(parent.width - 64, 720)
        surfaceHeight: Math.min(root.maxPanelHeight, contentColumn.implicitHeight + 40)
        onCloseRequested: root.handleCloseRequest()
        onClosed: root.closeFinished()

        ColumnLayout {
            id: contentColumn
            anchors {
                fill: parent
                margins: 20
            }
            spacing: 12

            PanelHeader {
                title: "Tasks"
                subtitle: `${Tasks.pendingCount} pending · ${Tasks.doneCount} done`
                icon: "checklist"
                iconPoints: 7 // M3E Cookie7Sided

                M3Button {
                    label: "New Task"
                    icon: "add"
                    variant: "filled"
                    buttonHeight: 40
                    iconSize: 18
                    labelSize: 12
                    enabled: !taskForm.opened
                    onClicked: taskForm.openNew()
                }

                M3IconButton {
                    implicitWidth: 40
                    implicitHeight: 40
                    icon: "close"
                    label: "Close tasks"
                    onClicked: root.requestClose()
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                TaskTabs {
                    id: tabTabs
                    Layout.alignment: Qt.AlignVCenter
                    items: root.tabItems
                    currentIndex: root.tabIndex
                    onSelected: index => root.tabIndex = index
                }

                Item { Layout.fillWidth: true }

                M3SearchField {
                    id: searchField
                    Layout.alignment: Qt.AlignVCenter
                    Layout.preferredWidth: 280
                    Layout.minimumWidth: 180
                    fieldHeight: 44
                    outlined: true
                    placeholder: "Search tasks..."
                    keyHandler: event => navigation.handleKey(event)
                    onTextChanged: root.query = text
                }
            }

            RowLayout {
                Layout.fillWidth: true
                visible: root.tabIndex === 1
                spacing: 8

                Item { Layout.fillWidth: true }

                M3Button {
                    label: "Clear completed"
                    icon: "delete_sweep"
                    variant: "text"
                    buttonHeight: 36
                    iconSize: 16
                    labelSize: 12
                    enabled: Tasks.doneCount > 0
                    onClicked: Tasks.clearDone()
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredHeight: root.listPreferredHeight
                Layout.minimumHeight: 152

                ListView {
                    id: taskList
            PanelWheelHandler { flickable: taskList }
                    anchors.fill: parent
                    clip: true
                    spacing: 2
                    boundsBehavior: Flickable.StopAtBounds
                    model: root.visibleTasks
                    delegate: Item {
                        id: taskWrapper
                        required property int index
                        required property var modelData

                        width: ListView.view.width
                        implicitHeight: taskCardItem.implicitHeight

                        TaskCard {
                            id: taskCardItem
                            width: parent.width
                            task: taskWrapper.modelData
                            index: taskWrapper.index
                            count: root.visibleTasks.length
                            selected: navigation.selectedIndex === taskWrapper.index
                            dueLabel: root.formatDue(taskWrapper.modelData.dueTimestamp)
                            overdue: root.isOverdue(taskWrapper.modelData.dueTimestamp)
                            soon: root.isSoon(taskWrapper.modelData.dueTimestamp)
                            onHovered: (sceneX, sceneY) => navigation.hover(taskWrapper.index, sceneX, sceneY)
                            onSelectRequested: navigation.select(taskWrapper.index)
                            onEditRequested: taskForm.openEdit(taskCardItem.task)
                            onDeleteRequested: Tasks.remove(taskCardItem.task.id)
                        }
                    }
                }

                ColumnLayout {
                    anchors.centerIn: parent
                    width: parent.width
                    visible: root.visibleTasks.length === 0
                    spacing: 12

                    M3CookieBadge {
                        Layout.alignment: Qt.AlignHCenter
                        size: 64
                        points: 7
                        icon: root.query.trim().length > 0
                            ? "search_off"
                            : root.tabIndex === 0 ? "task_alt" : "checklist"
                    }

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: root.query.trim().length > 0
                            ? "No matches"
                            : root.tabIndex === 0 ? "No pending tasks" : "Nothing completed yet"
                        font.pixelSize: 15
                        font.weight: 600
                        color: Appearance.m3colors.m3onSurface
                    }

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: root.query.trim().length > 0
                            ? `Nothing matches “${root.query.trim()}”`
                            : root.tabIndex === 0
                                ? "Add something to get started"
                                : "Finished tasks will show up here"
                        font.pixelSize: 12
                        color: Appearance.m3colors.m3onSurfaceVariant
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                visible: Tasks.error.length > 0
                spacing: 6

                MaterialSymbol {
                    text: "error"
                    iconSize: 16
                    color: Appearance.m3colors.m3error
                }

                StyledText {
                    Layout.fillWidth: true
                    text: Tasks.error
                    font.pixelSize: 12
                    wrapMode: Text.Wrap
                    color: Appearance.m3colors.m3error
                }
            }
        }

        Item {
            id: keyCatcher
            anchors.fill: parent
            focus: true
            Keys.onPressed: event => {
                if (navigation.handleKey(event)) event.accepted = true;
            }
        }

    }

    TaskFormDialog {
        id: taskForm
        anchors.fill: parent
        onSaved: payload => {
            if (payload.id === -1) Tasks.add(payload);
            else Tasks.update(payload.id, payload);
        }
        onClosed: keyCatcher.forceActiveFocus()
    }
}
