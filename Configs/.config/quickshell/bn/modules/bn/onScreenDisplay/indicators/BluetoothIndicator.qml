import qs.modules.bn.onScreenDisplay
import qs.services
import QtQuick

OsdValueIndicator {
    value: 0
    showProgress: false
    fitContent: true
    nameMaxWidth: 280
    icon: Bluetooth.eventIcon
    name: Bluetooth.eventDetail
        ? `${Bluetooth.eventTitle} · ${Bluetooth.eventDetail}`
        : Bluetooth.eventTitle
}
