import qs
import qs.modules.bn.onScreenDisplay
import QtQuick

OsdValueIndicator {
    value: 0
    showProgress: false
    fitContent: true
    icon: GlobalStates.privacyIcon
    name: GlobalStates.privacyText
}
