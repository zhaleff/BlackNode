import qs.services
import QtQuick
import qs.modules.bn.onScreenDisplay

OsdValueIndicator {
    icon: Hyprsunset.temperatureActive ? "bedtime" : "wb_sunny"
    name: Hyprsunset.temperatureActive
        ? `Night light · ${Hyprsunset.colorTemperature}K`
        : "Night light off"
    value: 0
    showProgress: false
}
