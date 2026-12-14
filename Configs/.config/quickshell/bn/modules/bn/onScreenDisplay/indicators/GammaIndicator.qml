// Based on end4's dots-hyprland (https://github.com/end-4/dots-hyprland)
// Original code licensed under GPL-3.0.

import qs.services
import QtQuick
import qs.modules.bn.onScreenDisplay

OsdValueIndicator {
    icon: "wb_twilight"
    name: "Gamma"
    from: Hyprsunset.gammaLowerLimit / 100
    value: Hyprsunset.gamma / 100
}
