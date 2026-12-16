import qs.services
import QtQuick
import qs.modules.bn.onScreenDisplay

OsdValueIndicator {
    value: 0
    icon: DoNotDisturb.paused ? "notifications_off" : "notifications"
    name: DoNotDisturb.paused ? "Do not disturb" : "Notifications"
    showProgress: false
}
