import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "logic.js" as Logic

// Desktop widgets, top right of each screen, above the wallpaper and under windows.
// settings.json "widgets": { clock, calendar, weather (bools), place ("Berlin"; empty = where wttr.in
// thinks you are), units ("c" | "f") }. Turned on in System Settings > Desktop & Dock. All off by default.
PanelWindow {
    id: w
    readonly property var cfg: Theme.widgets
    readonly property bool any: cfg.clock === true || cfg.calendar === true || cfg.weather === true

    visible: any
    anchors { top: true; right: true }
    margins { top: Theme.barHeight + 18; right: 18 }
    exclusionMode: ExclusionMode.Ignore
    implicitWidth: 240
    implicitHeight: col.implicitHeight
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "osprey-widgets"

    SystemClock { id: clock; precision: SystemClock.Minutes }

    // Weather from wttr.in, every 30 minutes while the widget is on (the only network use here).
    property var weather: null
    Process {
        id: weatherProc
        command: ["curl", "-sf", "--max-time", "15", "https://wttr.in/" + encodeURIComponent(w.cfg.place ?? "") + "?format=j1"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text)
                    const c = d.current_condition[0]
                    const a = d.nearest_area?.[0]
                    w.weather = { c: c.temp_C, f: c.temp_F, desc: c.weatherDesc?.[0]?.value ?? "",
                                  place: w.cfg.place || a?.areaName?.[0]?.value || "",
                                  hi: d.weather?.[0]?.maxtempC, lo: d.weather?.[0]?.mintempC,
                                  hiF: d.weather?.[0]?.maxtempF, loF: d.weather?.[0]?.mintempF }
                } catch (e) {}
            }
        }
    }
    Timer {
        interval: 1800000
        running: w.cfg.weather === true
        repeat: true
        triggeredOnStart: true
        onTriggered: weatherProc.running = true
    }
    onCfgChanged: if (cfg.weather === true) weatherProc.running = true

    component Card: Rectangle {
        default property alias content: inner.data
        Layout.fillWidth: true
        implicitHeight: inner.implicitHeight + 28
        radius: Theme.r(18)
        color: Theme.panel
        border.color: Theme.stroke
        GlassEdge {}
        ColumnLayout {
            id: inner
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
            spacing: 4
        }
    }

    ColumnLayout {
        id: col
        width: parent.width
        spacing: 12

        Card {
            visible: w.cfg.clock === true
            Text {
                text: Qt.formatTime(clock.date, Theme.clock24 ? "HH:mm" : "h:mm")
                color: Theme.text
                font { family: Theme.font; pixelSize: Theme.t(44); weight: Font.Light }
            }
            Text {
                text: Qt.formatDate(clock.date, "dddd d MMMM")
                color: Theme.textDim
                font { family: Theme.font; pixelSize: Theme.t(13) }
            }
        }

        Card {
            id: cal
            visible: w.cfg.calendar === true
            readonly property int first: Qt.locale().firstDayOfWeek % 7
            Text {
                text: Qt.formatDate(clock.date, "MMMM").toUpperCase()
                color: Theme.red
                font { family: Theme.font; pixelSize: Theme.t(11); weight: Font.Bold }
            }
            GridLayout {
                columns: 7
                columnSpacing: 0
                rowSpacing: 2
                Layout.fillWidth: true
                Repeater {
                    model: 7
                    Text {
                        required property int index
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: Qt.locale().dayName((index + cal.first) % 7, Locale.NarrowFormat)
                        color: Theme.textDim
                        font { family: Theme.font; pixelSize: Theme.t(10); weight: Font.DemiBold }
                    }
                }
                Repeater {
                    model: Logic.monthGrid(clock.date.getFullYear(), clock.date.getMonth(), cal.first)
                    Rectangle {
                        required property int modelData
                        Layout.fillWidth: true
                        implicitHeight: 22
                        radius: 11
                        color: modelData === clock.date.getDate() ? Theme.red : "transparent"
                        Text {
                            anchors.centerIn: parent
                            text: modelData || ""
                            color: modelData === clock.date.getDate() ? "white" : Theme.text
                            font { family: Theme.font; pixelSize: Theme.t(11) }
                        }
                    }
                }
            }
        }

        Card {
            id: wx
            visible: w.cfg.weather === true
            readonly property bool f: w.cfg.units === "f"
            Text {
                text: w.weather?.place || "Weather"
                color: Theme.text
                font { family: Theme.font; pixelSize: Theme.t(13); weight: Font.DemiBold }
            }
            Text {
                text: w.weather ? (wx.f ? w.weather.f : w.weather.c) + "°" : "—"
                color: Theme.text
                font { family: Theme.font; pixelSize: Theme.t(40); weight: Font.Light }
            }
            Text {
                visible: w.weather !== null
                text: (w.weather?.desc ?? "") + "   H:" + (wx.f ? w.weather?.hiF : w.weather?.hi) + "°  L:" + (wx.f ? w.weather?.loF : w.weather?.lo) + "°"
                color: Theme.textDim
                font { family: Theme.font; pixelSize: Theme.t(12) }
            }
        }
    }
}
