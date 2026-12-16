import qs.services
import QtQuick
import qs.modules.bn.onScreenDisplay

OsdValueIndicator {
    value: 0
    icon: "keyboard"
    name: KeyboardLayout.currentName
    showProgress: false
}
