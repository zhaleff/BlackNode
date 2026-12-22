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
        root.selectedIndex = index;
        ensureVisible();
    }

    // Only called from onPositionChanged: real mouse movement.
    function hover(index) {
        if (index === root.selectedIndex) return;
        root.selectedIndex = index;
    }

    function move(delta) {
        if (root.count === 0) return;
        const base = root.selectedIndex < 0 ? 0 : root.selectedIndex;
        root.selectedIndex = Math.max(0, Math.min(root.count - 1, base + delta));
        ensureVisible();
    }

    function ensureVisible() {
        if (!root.list || root.selectedIndex < 0) return;
        const item = root.list.itemAtIndex(root.selectedIndex);
        let target = root.list.contentY;
        if (item) {
            if (item.y < root.list.contentY) target = item.y;
            else if (item.y + item.height > root.list.contentY + root.list.height)
                target = item.y + item.height - root.list.height;
        } else {
            target = root.selectedIndex * 80;
        }
        scrollAnimation.stop();
        scrollAnimation.target = root.list;
        scrollAnimation.property = "contentY";
        scrollAnimation.to = Math.max(0, Math.min(root.list.contentHeight - root.list.height, target));
        scrollAnimation.start();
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
            root.move(1);
            return true;
        }
        if ((ctrl && key === Qt.Key_K) || key === Qt.Key_Up) {
            root.move(-1);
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
            root.move(1);
            return true;
        }
        if (!searchFocused && key === Qt.Key_K) {
            root.move(-1);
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
        duration: 180
        easing.type: Easing.OutCubic
    }
}
