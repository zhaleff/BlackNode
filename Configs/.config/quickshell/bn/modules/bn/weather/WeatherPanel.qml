import qs.modules.common
import qs.modules.common.widgets
import qs.modules.bn.common
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

/**
 * Compact weather widget under the Waybar weather module, matching the idle
 * toolbar surface: current conditions, key metrics and a short forecast.
 */
PanelWindow {
    id: root

    signal closeFinished()

    property var payload: null
    property real anchorX: -1
    property bool loaded: false
    property bool ready: false
    property bool closing: false

    readonly property var current: root.payload?.data?.current ?? null
    readonly property var daily: root.payload?.data?.daily ?? null
    readonly property string city: root.payload?.city ?? ""
    readonly property string country: root.payload?.country ?? ""
    readonly property bool available: root.current !== null && root.daily !== null
    readonly property int surfaceWidth: 376
    readonly property real horizontalOffset: {
        if (root.anchorX < 0) return 0;
        const half = root.surfaceWidth / 2;
        const desired = Math.max(16 + half, Math.min(root.width - 16 - half, root.anchorX));
        return desired - root.width / 2;
    }

    readonly property int weatherCode: Number(root.current?.weather_code ?? -1)
    readonly property bool isDay: Number(root.current?.is_day ?? 1) === 1
    readonly property string conditionLabel: root.conditionFor(root.weatherCode).label
    readonly property string conditionIcon: root.conditionFor(root.weatherCode).icon
    readonly property string temperature: root.available
        ? `${Math.round(Number(root.current.temperature_2m))}°`
        : "--"
    readonly property string locationText: {
        if (root.city.length > 0 && root.country.length > 0) return `${root.city}, ${root.country}`;
        return root.city || root.country || "Weather";
    }

    readonly property var metrics: [
        {
            label: "Feels like",
            value: root.available
                ? `${Math.round(Number(root.current.apparent_temperature))}°C`
                : "--"
        },
        {
            label: "Humidity",
            value: root.available
                ? `${Math.round(Number(root.current.relative_humidity_2m))}%`
                : "--"
        },
        {
            label: "Wind",
            value: root.available
                ? `${Math.round(Number(root.current.wind_speed_10m))} km/h`
                : "--"
        },
        {
            label: "Pressure",
            value: root.available
                ? `${Math.round(Number(root.current.surface_pressure))} hPa`
                : "--"
        }
    ]

    readonly property var forecast: {
        if (!root.daily || !root.daily.time) return [];
        const dayNames = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];
        const count = Math.min(5, root.daily.time.length);
        const rows = [];
        for (let i = 0; i < count; i++) {
            const iso = String(root.daily.time[i] ?? "");
            const date = new Date(iso + "T12:00:00");
            const code = Number(root.daily.weather_code?.[i] ?? -1);
            const info = root.conditionFor(code);
            rows.push({
                day: i === 0 ? "Today" : (isNaN(date.getTime()) ? iso : dayNames[date.getDay()]),
                date: iso.slice(5).replace("-", "/"),
                icon: info.icon,
                label: info.label,
                min: Math.round(Number(root.daily.temperature_2m_min?.[i] ?? 0)),
                max: Math.round(Number(root.daily.temperature_2m_max?.[i] ?? 0)),
                pop: Math.round(Number(root.daily.precipitation_probability_max?.[i] ?? 0))
            });
        }
        return rows;
    }

    function conditionFor(code) {
        if (code === 0) return root.isDay
            ? { icon: "wb_sunny", label: "Clear sky" }
            : { icon: "bedtime", label: "Clear night" };
        if (code === 1 || code === 2) return { icon: "partly_cloudy_day", label: code === 1 ? "Mainly clear" : "Partly cloudy" };
        if (code === 3) return { icon: "cloud", label: "Overcast" };
        if (code === 45 || code === 48) return { icon: "foggy", label: "Fog" };
        if (code >= 51 && code <= 57) return { icon: "rainy", label: "Drizzle" };
        if ((code >= 61 && code <= 67) || (code >= 80 && code <= 82)) return { icon: "rainy", label: "Rain" };
        if ((code >= 71 && code <= 77) || code === 85 || code === 86) return { icon: "weather_snowy", label: "Snow" };
        if (code >= 95) return { icon: "thunderstorm", label: "Thunderstorm" };
        return { icon: "cloud", label: "Weather" };
    }

    function requestClose() {
        if (root.closing) return;
        root.closing = true;
    }

    visible: true
    color: "transparent"
    WlrLayershell.namespace: "quickshell:weather"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    Item {
        id: keyCatcher
        anchors.fill: parent
        focus: true

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Escape) {
                root.requestClose();
                event.accepted = true;
            }
        }
    }

    Component.onCompleted: readyTimer.start()

    Timer {
        id: readyTimer
        interval: 16
        onTriggered: {
            root.ready = true;
            keyCatcher.forceActiveFocus();
        }
    }

    PanelSurface {
        anchors.fill: parent
        surfaceWidth: root.surfaceWidth
        horizontalCenterOffset: root.horizontalOffset
        surfaceHeight: contentColumn.implicitHeight + 40
        surfaceRadius: 28
        surfaceColor: Appearance.m3colors.m3surface
        centerVertically: false
        topOffset: 52
        scrimOpacity: 0
        opened: root.ready && !root.closing
        onCloseRequested: root.requestClose()
        onClosed: root.closeFinished()

        ColumnLayout {
            id: contentColumn
            anchors {
                fill: parent
                margins: 20
            }
            spacing: 14

            // Current conditions header.
            RowLayout {
                Layout.fillWidth: true
                spacing: 12

                M3CookieBadge {
                    Layout.alignment: Qt.AlignVCenter
                    size: 42
                    points: 6
                    icon: root.conditionIcon
                    containerColor: Appearance.m3colors.m3primaryContainer
                    iconColor: Appearance.m3colors.m3onPrimaryContainer
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 2

                    StyledText {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        text: root.locationText
                        font.pixelSize: 14
                        font.weight: 700
                        color: Appearance.m3colors.m3onSurface
                    }

                    StyledText {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        text: root.available ? root.conditionLabel : "No weather data"
                        font.pixelSize: 11
                        color: Appearance.m3colors.m3onSurfaceVariant
                    }
                }

                StyledText {
                    Layout.alignment: Qt.AlignVCenter
                    text: root.temperature
                    font.pixelSize: 30
                    font.weight: 700
                    color: Appearance.m3colors.m3onSurface
                }
            }

            // Current condition metrics.
            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                visible: root.available

                Repeater {
                    model: root.metrics

                    delegate: Rectangle {
                        id: metricTile

                        required property var modelData

                        Layout.fillWidth: true
                        implicitHeight: 48
                        radius: 14
                        color: Appearance.m3colors.m3surfaceContainerHigh

                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: 2

                            StyledText {
                                Layout.alignment: Qt.AlignHCenter
                                text: metricTile.modelData.value
                                font.pixelSize: 12
                                font.weight: 700
                                color: Appearance.m3colors.m3onSurface
                            }

                            StyledText {
                                Layout.alignment: Qt.AlignHCenter
                                text: metricTile.modelData.label
                                font.pixelSize: 9
                                color: Appearance.m3colors.m3onSurfaceVariant
                            }
                        }
                    }
                }
            }

            // Short forecast.
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 8
                visible: root.forecast.length > 0

                StyledText {
                    text: "Forecast"
                    font.pixelSize: 11
                    font.weight: 600
                    color: Appearance.m3colors.m3onSurfaceVariant
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    Repeater {
                        model: root.forecast

                        delegate: Rectangle {
                            id: forecastRow

                            required property var modelData

                            Layout.fillWidth: true
                            implicitHeight: 34
                            radius: 10
                            color: rowHover.hovered
                                ? Appearance.m3colors.m3surfaceContainerHigh
                                : "transparent"

                            Behavior on color {
                                ColorAnimation {
                                    duration: 160
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: Appearance.animationCurves.snappy
                                }
                            }

                            HoverHandler { id: rowHover }

                            RowLayout {
                                anchors {
                                    fill: parent
                                    leftMargin: 8
                                    rightMargin: 8
                                }
                                spacing: 6

                                StyledText {
                                    Layout.preferredWidth: 50
                                    text: forecastRow.modelData.day
                                    font.pixelSize: 12
                                    font.weight: 600
                                    color: Appearance.m3colors.m3onSurface
                                }

                                StyledText {
                                    Layout.preferredWidth: 34
                                    text: forecastRow.modelData.date
                                    font.pixelSize: 10
                                    color: Appearance.m3colors.m3onSurfaceVariant
                                }

                                MaterialSymbol {
                                    text: forecastRow.modelData.icon
                                    iconSize: 18
                                    color: Appearance.m3colors.m3primary
                                }

                                StyledText {
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                    text: forecastRow.modelData.label
                                    font.pixelSize: 11
                                    color: Appearance.m3colors.m3onSurfaceVariant
                                }

                                MaterialSymbol {
                                    visible: forecastRow.modelData.pop > 0
                                    text: "water_drop"
                                    iconSize: 13
                                    color: Appearance.m3colors.m3primary
                                }

                                StyledText {
                                    Layout.preferredWidth: 34
                                    horizontalAlignment: Text.AlignRight
                                    text: forecastRow.modelData.pop > 0
                                        ? `${forecastRow.modelData.pop}%`
                                        : ""
                                    font.pixelSize: 10
                                    color: Appearance.m3colors.m3onSurfaceVariant
                                }

                                StyledText {
                                    Layout.preferredWidth: 54
                                    horizontalAlignment: Text.AlignRight
                                    text: `${forecastRow.modelData.max}° / ${forecastRow.modelData.min}°`
                                    font.pixelSize: 11
                                    font.weight: 600
                                    color: Appearance.m3colors.m3onSurface
                                }
                            }
                        }
                    }
                }
            }

            StyledText {
                Layout.fillWidth: true
                visible: !root.available && root.loaded
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                text: "Weather data is not available yet. Wait for the Waybar weather module to refresh."
                font.pixelSize: 11
                color: Appearance.m3colors.m3onSurfaceVariant
            }
        }

        Rectangle {
            anchors.fill: parent
            radius: 28
            color: "transparent"
            border.width: 1
            border.color: Appearance.m3colors.m3outlineVariant
        }
    }
}
