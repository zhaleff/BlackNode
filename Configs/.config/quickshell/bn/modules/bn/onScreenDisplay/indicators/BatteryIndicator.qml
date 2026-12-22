import qs.modules.common
import qs.modules.bn.onScreenDisplay
import qs.services
import QtQuick

OsdValueIndicator {
    value: 0
    showProgress: false
    fitContent: true
    icon: Battery.alert === "critical" ? "battery_alert"
        : Battery.charging ? "battery_charging_full"
        : Battery.percentage >= 98 ? "battery_full"
        : `battery_${Math.max(0, Math.min(6, Math.round(Battery.percentage / 100 * 6)))}_bar`
    name: Battery.alert === "critical" ? "Battery critical"
        : Battery.alert === "warning" ? "Battery low"
        : Battery.alert === "plugged" ? "Charger connected"
        : "Battery"
}
