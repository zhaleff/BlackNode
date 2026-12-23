import qs.modules.common
import QtQuick

/**
 * Hybrid keyboard + mouse navigation for panel lists.
 *
 * Panels provide a ListView, an optional search field and an optional
 * SegmentedButton. Keys are handled by handleKey(event); hover updates come
 * from a MouseArea's onPositionChanged, so a stationary mouse never steals
 * the selection while the keyboard is used.
 */
QtObject {
    id: root

    property var list: null
    property int selectedIndex: -1
    property var tabs: null
    property int tabCount: 0
    property var searchField: null
    property bool modalOpen: false
    property int pageStep: 5
    property int columns: 1
    property int _direction: 0
    property point _lastPointer: Qt.point(-1, -1)
    // Panel-specific keys, e.g. { [Qt.Key_Space]: () => Music.playPause() }.
    // Keeping them here means every shortcut for a panel lives in one place.
    property var keyActions: ({})

    signal activated(int index)
    signal closeRequested()
    signal modalDismissRequested()
    signal tabRequested(int index)

    readonly property int count: root.list ? root.list.count : 0

    function clamp() {
        const total = root.count;
        root.selectedIndex = total === 0
            ? -1
            : Math.max(0, Math.min(total - 1, root.selectedIndex));
    }

    function select(index) {
        const total = root.count;
        if (total === 0) return;
        const next = Math.max(0, Math.min(total - 1, index));
        root._direction = next > root.selectedIndex ? 1 : next < root.selectedIndex ? -1 : 0;
        root.selectedIndex = next;
        ensureVisible();
    }

    // Scene coordinates let us ignore positionChanged events that only fire
    // because the list scrolled under a stationary pointer.
    function hover(index, sceneX, sceneY) {
        if (sceneX !== undefined && sceneY !== undefined) {
            if (root._lastPointer.x >= 0
                && Math.hypot(sceneX - root._lastPointer.x, sceneY - root._lastPointer.y) < 3)
                return;
            root._lastPointer = Qt.point(sceneX, sceneY);
        }
        if (index === root.selectedIndex) return;
        root.selectedIndex = index;
    }

    function moveVertical(delta) {
        root.move(delta * root.columns);
    }

    function move(delta) {
        if (root.count === 0 || delta === 0) return;
        root._direction = delta > 0 ? 1 : -1;
        const base = root.selectedIndex < 0 ? 0 : root.selectedIndex;
        root.selectedIndex = Math.max(0, Math.min(root.count - 1, base + delta));
        ensureVisible();
    }

    function ensureVisible() {
        if (!root.list || root.selectedIndex < 0) return;
        const total = root.count;
        const maxY = Math.max(0, root.list.contentHeight - root.list.height);
        if (maxY <= 0) return;

        let target = root.list.contentY;
        const item = root.list.itemAtIndex(root.selectedIndex);
        if (item) {
            if (item.y < root.list.contentY) target = item.y;
            else if (item.y + item.height > root.list.contentY + root.list.height)
                target = item.y + item.height - root.list.height;
        } else {
            // The delegate is not created yet; use the average row height.
            const average = root.list.contentHeight / Math.max(1, total);
            if (root.selectedIndex === 0) target = 0;
            else if (root.selectedIndex === total - 1) target = maxY;
            else target = (root.selectedIndex + 0.5) * average - root.list.height / 2;
        }

        target = Math.max(0, Math.min(maxY, target));
        // Never rubber-band against the direction the user is moving.
        if (root._direction > 0) target = Math.max(target, root.list.contentY);
        if (root._direction < 0) target = Math.min(target, root.list.contentY);
        if (Math.abs(target - root.list.contentY) < 2) {
            snapIfNeeded();
            return;
        }

        scrollAnimation.stop();
        scrollAnimation.target = root.list;
        scrollAnimation.property = "contentY";
        scrollAnimation.to = target;
        scrollAnimation.start();
    }

    // Animation estimates can be off for variable-height delegates. Once it
    // settles, make sure the selected row is really inside the viewport.
    function snapIfNeeded() {
        if (!root.list || root.selectedIndex < 0) return;
        const item = root.list.itemAtIndex(root.selectedIndex);
        if (!item) {
            root.list.positionViewAtIndex(root.selectedIndex, ListView.Contain);
            return;
        }
        if (item.y < root.list.contentY
            || item.y + item.height > root.list.contentY + root.list.height)
            root.list.positionViewAtIndex(root.selectedIndex, ListView.Contain);
    }

    function cycleTab(direction) {
        if (!root.tabs || root.tabCount === 0) return;
        const current = root.tabs.currentIndex;
        const next = ((current + direction) % root.tabCount + root.tabCount) % root.tabCount;
        root.tabRequested(next);
    }

    function focusSearch() {
        if (!root.searchField) return;
        if (root.searchField.forceFocus) root.searchField.forceFocus();
        else root.searchField.forceActiveFocus();
    }

    function handleKey(event) {
        const key = event.key;
        const ctrl = (event.modifiers & Qt.ControlModifier) !== 0;
        const shift = (event.modifiers & Qt.ShiftModifier) !== 0;
        const searchText = root.searchField?.text ?? "";
        const searchFocused = root.searchField !== null
            && (root.searchField.activeFocus || (root.searchField.textInput?.activeFocus ?? false));

        const custom = root.keyActions[key];
        if (custom) {
            custom();
            return true;
        }

        if (key === Qt.Key_Escape) {
            if (searchText.length > 0) {
                root.searchField.text = "";
                return true;
            }
            if (root.modalOpen) {
                root.modalDismissRequested();
                return true;
            }
            root.closeRequested();
            return true;
        }

        if ((ctrl && key === Qt.Key_J) || key === Qt.Key_Down) {
            root.moveVertical(1);
            return true;
        }
        if ((ctrl && key === Qt.Key_K) || key === Qt.Key_Up) {
            root.moveVertical(-1);
            return true;
        }
        if (key === Qt.Key_Tab) {
            root.cycleTab(shift ? -1 : 1);
            return true;
        }
        if (key === Qt.Key_Backtab) {
            root.cycleTab(-1);
            return true;
        }
        if (key === Qt.Key_Return || key === Qt.Key_Enter) {
            if (root.selectedIndex >= 0) root.activated(root.selectedIndex);
            return true;
        }
        if (key === Qt.Key_Slash && !searchFocused) {
            root.focusSearch();
            return true;
        }
        if (!searchFocused && key === Qt.Key_J) {
            root.moveVertical(1);
            return true;
        }
        if (!searchFocused && key === Qt.Key_K) {
            root.moveVertical(-1);
            return true;
        }
        if (!searchFocused && (key === Qt.Key_H || key === Qt.Key_Left)) {
            root.move(-1);
            return true;
        }
        if (!searchFocused && (key === Qt.Key_L || key === Qt.Key_Right)) {
            root.move(1);
            return true;
        }
        if (!searchFocused && key === Qt.Key_G) {
            root.select(shift ? root.count - 1 : 0);
            return true;
        }
        if (key === Qt.Key_Home) {
            root.select(0);
            return true;
        }
        if (key === Qt.Key_End) {
            root.select(root.count - 1);
            return true;
        }
        if (key === Qt.Key_PageDown || (ctrl && key === Qt.Key_D)) {
            root.move(root.pageStep);
            return true;
        }
        if (key === Qt.Key_PageUp || (ctrl && key === Qt.Key_U)) {
            root.move(-root.pageStep);
            return true;
        }
        return false;
    }

    property NumberAnimation scrollAnimation: NumberAnimation {
        duration: 160
        easing.type: Easing.OutCubic
        onFinished: root.snapIfNeeded()
    }
}
