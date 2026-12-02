import QtQuick 2.6
import Hmi.Ford.Controls 1.0
import Hmi.Ford.Controls.Settings 1.0
import HmiGui 1.0
import HmiGuiFramework.Controls 1.0

// statusbar-icons-10p v1.7 (v1.6 + Wireless charging switch): "Status Bar Icons" page for Custom Settings (tile: "Status Bar", own icon).
// Saves show/hide choices to /fs/rwdata/statusbar-icons/config.json (created by
// the installer). The status bar files re-read it every 3 s.
// The Gauges switch flips "on" in /fs/rwdata/gauge/config.json and keeps the
// rest of that file (readings, units, source) as it is.
Item {
    id: root

    property string title: "Status Bar"
    property string icon: "settings/icon_mod_statusbar"
    property var parentLoader: null

    readonly property string configUrl: "file:///fs/rwdata/statusbar-icons/config.json"
    readonly property string gaugeUrl: "file:///fs/rwdata/gauge/config.json"

    // key in config.json, label, info text
    readonly property var icons: [
        { id: "nav",    label: "Location icon",
          info: "The location-pin icon at the right of the status bar. It shows when location or vehicle data sharing is on." },
        { id: "wifi",   label: "Wi-Fi icon",
          info: "Hides the Wi-Fi signal icon. The mute, microphone mute and software update icons use the same spot and still show." },
        { id: "ea",     label: "911 Assist icon",
          info: "Hides the 911 Assist icon in the status bar and next to the phone icons at the top of each page. 911 Assist itself is not changed." },
        { id: "signal", label: "Phone signal",
          info: "Hides your phone's signal bars (and the roaming or Bluetooth icon) in the status bar and at the top of each page. Call, unread text and alert icons still show." },
        { id: "batt",   label: "Phone battery",
          info: "Hides your phone's battery icon at the top of each page." },
        { id: "wcharge", label: "Wireless charging",
          info: "Hides the wireless-charging icon at the left of the status bar. The charging pad keeps working. SiriusXM weather alerts use the same spot and still show." },
        { id: "clock",  label: "Clock",
          info: "Hides the clock in the status bar. Gauges still show in the same place." },
        { id: "temp",   label: "Outside temperature",
          info: "Hides the outside temperature in the status bar." },
        { id: "dtemp",  label: "Driver set temperature",
          info: "Hides the driver's climate set temperature at the left of the status bar." },
        { id: "dseat",  label: "Driver seat heat/cool",
          info: "Hides the driver's heated or cooled seat icon. The seat itself is not changed. Ford only shows this icon away from the Home screen." },
        { id: "wheel",  label: "Heated steering wheel",
          info: "Hides the heated steering wheel icon. The wheel heater is not changed. Ford only shows this icon away from the Home screen." },
        { id: "ptemp",  label: "Passenger set temperature",
          info: "Hides the passenger's climate set temperature at the right of the status bar." },
        { id: "pseat",  label: "Passenger seat heat/cool",
          info: "Hides the passenger's heated or cooled seat icon. The seat itself is not changed. Ford only shows this icon away from the Home screen." }
    ]

    property var shown: ({ nav: true, wifi: true, ea: true, signal: true, batt: true, wcharge: true, clock: true, temp: true,
                   dtemp: true, dseat: true, wheel: true, ptemp: true, pseat: true })
    property bool loaded: false
    property bool modOn: true          // false = switched off in Mod Manager
    property string clockPos: "center" // left | center | right
    property bool projOnly: false      // v1.6: hide only while CarPlay / Android Auto is on screen
    function toggleProjOnly() { projOnly = !projOnly; save() }

    property bool gaugesInstalled: false
    property var gaugeCfg: null

    property var _keep: []
    function keep(x) { var k = _keep; k.push(x); if (k.length > 10) k.shift(); _keep = k }

    // A QML PUT may not shorten an existing file, so a shorter write would leave
    // old bytes after the JSON. Pad every write with spaces (JSON ignores them)
    // to at least the old file's length.
    property int _cfgLen: 0
    property int _gaugeLen: 0
    function pad(t, n) { while (t.length < n) t += " "; return t }

    function setClockPos(p) { clockPos = p; save() }

    function isShown(id) { return shown[id] !== false }

    function toggleIcon(id) {
        var s = {}
        for (var i = 0; i < icons.length; i++) s[icons[i].id] = isShown(icons[i].id)
        s[id] = !s[id]
        shown = s
        save()
    }

    function save() {
        var xhr = new XMLHttpRequest()
        keep(xhr)
        xhr.open("PUT", configUrl)
        var out = { on: modOn, clockpos: clockPos, projonly: projOnly }
        for (var k in shown) out[k] = shown[k]
        var t = pad(JSON.stringify(out), Math.max(256, _cfgLen))
        _cfgLen = t.length
        xhr.send(t)
    }

    function toggleGauges() {
        if (!gaugeCfg) return
        var c = {}
        for (var k in gaugeCfg) c[k] = gaugeCfg[k]
        c.on = !c.on
        gaugeCfg = c
        var xhr = new XMLHttpRequest()
        keep(xhr)
        xhr.open("PUT", gaugeUrl)
        var t = pad(JSON.stringify(c), Math.max(256, _gaugeLen))
        _gaugeLen = t.length
        xhr.send(t)
    }

    function load() {
        var xhr = new XMLHttpRequest()
        keep(xhr)
        xhr.onreadystatechange = function() {
            if (xhr.readyState !== XMLHttpRequest.DONE) return
            var s = { nav: true, wifi: true, ea: true, signal: true, batt: true, wcharge: true, clock: true, temp: true,
                   dtemp: true, dseat: true, wheel: true, ptemp: true, pseat: true }
            _cfgLen = xhr.responseText ? xhr.responseText.length : 0
            try {
                var c = JSON.parse(xhr.responseText)
                for (var k in s) if (c[k] === false) s[k] = false
                modOn = (c.on !== false)
                clockPos = (c.clockpos === "left" || c.clockpos === "right") ? c.clockpos : "center"
                projOnly = (c.projonly === true)
            } catch (e) { }
            shown = s
            loaded = true
        }
        xhr.open("GET", configUrl)
        xhr.send()

        var g = new XMLHttpRequest()
        keep(g)
        g.onreadystatechange = function() {
            if (g.readyState !== XMLHttpRequest.DONE) return
            _gaugeLen = g.responseText ? g.responseText.length : 0
            try {
                var c = JSON.parse(g.responseText)
                if (c && typeof c === "object") { gaugeCfg = c; gaugesInstalled = true }
            } catch (e) { gaugesInstalled = false }
        }
        g.open("GET", gaugeUrl)
        g.send()
    }

    // CustomSettings makes a throwaway copy to read the title; only load when opened.
    onParentLoaderChanged: if (parentLoader) load()

    function back() {
        if (parentLoader) {
            parentLoader.source = ""
            parentLoader.active = false
        }
    }

    Flickable {
        anchors.fill: parent
        contentHeight: contentColumn.height
        clip: true

        Column {
            id: contentColumn
            width: parent.width

            Item {
                width: parent.width
                height: headLabel.implicitHeight + 24
                TextLabel {
                    id: headLabel
                    anchors.left: parent.left
                    anchors.leftMargin: 24
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    variation: HmiGui.DefaultLabelVariation
                    wrapMode: Text.WordWrap
                    text: root.modOn ? (root.projOnly ? "Choose which icons to hide while CarPlay or Android Auto is on screen. Everywhere else every icon shows."
                                                      : "Choose which icons show in the status bar.")
                                     : "Status Bar Icons is switched off in Mod Manager, so every icon is showing. Your choices below are kept and apply when you switch it back on."
                }
            }

            SettingsSwitch {
                text: "Only during CarPlay / AA"
                toggled: root.projOnly
                enabled: root.loaded
                infoButtonVisible: true
                moreInfoPopupSize: HmiGui.Regular
                moreInfoTitle: "Only during CarPlay / Android Auto"
                moreInfoText: "On: the icons you switch off below are hidden only while CarPlay or Android Auto fills the screen. On every other screen the status bar looks normal. Off: your choices apply all the time."
                onToggleButtonClicked: root.toggleProjOnly()
            }

            Repeater {
                model: root.icons
                SettingsSwitch {
                    text: modelData.label
                    toggled: root.isShown(modelData.id)
                    enabled: root.loaded
                    infoButtonVisible: true
                    moreInfoPopupSize: HmiGui.Regular
                    moreInfoTitle: modelData.label
                    moreInfoText: modelData.info
                    onToggleButtonClicked: root.toggleIcon(modelData.id)
                }
            }

            Item {
                width: parent.width
                height: posLabel.implicitHeight + 40
                TextLabel {
                    id: posLabel
                    anchors.left: parent.left
                    anchors.leftMargin: 24
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 8
                    variation: HmiGui.DefaultLabelVariation
                    text: "Clock position (when gauges aren't showing)"
                }
            }

            Repeater {
                model: [ { id: "left", label: "Left" }, { id: "center", label: "Centre" }, { id: "right", label: "Right" } ]
                SettingsSwitch {
                    text: modelData.label
                    toggled: root.clockPos === modelData.id
                    enabled: root.loaded
                    infoButtonVisible: true
                    moreInfoPopupSize: HmiGui.Regular
                    moreInfoTitle: "Clock position"
                    moreInfoText: "Moves the clock and outside temperature toward that side of the status bar, stopping short of the icons there. While gauges are showing, they decide where the clock sits."
                    onToggleButtonClicked: root.setClockPos(modelData.id)
                }
            }

            SettingsSwitch {
                visible: root.gaugesInstalled
                text: "Gauges"
                toggled: root.gaugeCfg ? !!root.gaugeCfg.on : false
                infoButtonVisible: true
                moreInfoPopupSize: HmiGui.Regular
                moreInfoTitle: "Gauges"
                moreInfoText: "Same switch as on the Gauges page. Choose readings and units there."
                onToggleButtonClicked: root.toggleGauges()
            }
        }
    }
}
