import QtQuick

// Faster, consistent wheel scrolling for panel lists. The default Flickable
// step is too small for our tall cards.
WheelHandler {
    id: root

    property Flickable flickable: null
    property real speed: 2.5
    signal manualScroll()

    onWheel: event => {
        if (!root.flickable) return;
        const delta = event.pixelDelta.y !== 0
            ? event.pixelDelta.y
            : event.angleDelta.y * root.speed;
        if (delta === 0) return;
        const limit = Math.max(0, root.flickable.contentHeight - root.flickable.height);
        root.flickable.contentY = Math.max(0, Math.min(limit, root.flickable.contentY - delta));
        root.manualScroll();
        event.accepted = true;
    }
}
