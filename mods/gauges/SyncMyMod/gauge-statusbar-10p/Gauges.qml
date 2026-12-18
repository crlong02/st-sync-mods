import QtQuick 2.6
import Hmi.Ford.Controls 1.0
import Hmi.Ford.Controls.Settings 1.0
import HmiGui 1.0
import HmiGuiFramework.Controls 1.0

// gauge-statusbar-10p v0.11: "Gauges" page for Custom Settings.
// Saves to /fs/rwdata/gauge/config.json (created by the installer). Every save
// keeps keys this page doesn't show (src, Mod Manager's on, ...) and is padded
// with spaces, because a QML PUT may not shorten the file.
// v0.10: warning colours per reading, session peaks with a reset button.
// v0.15.3: "Tune" line at the top: reads http://192.168.4.1/pcmid (gauge box firmware
// v0.7.7+) when the page opens and every 5 s until the box says "done". Shows the tune's
// saved name if the box has one, else its CVN and calibration ID. No VIN (people
// photograph screens). Hidden if the box can't be reached or has older firmware.
// v0.16: "Prefer gauge box Wi-Fi" switch (config "wifiPrefer"): on a cold start, if SYNC
// joined another network (home Wi-Fi), the status bar switches it to STGauge. US spellings.
// v0.16.1: the switch is on by default (config "wifiPreferBox"; the v0.16 "wifiPrefer" key
// is ignored, so a switch saved off by v0.16 starts on again).
Item {
    id: root
    // v0.17 / v7.1: our accent follows Ford's theme (blue stock, red with the color theme mod)
    readonly property color themeAccent: (UiTheme.palette && UiTheme.palette.activatedMenuBarFontColor !== undefined)
                                         ? UiTheme.palette.activatedMenuBarFontColor : "#1E9FE3"

    property string title: "Gauges"
    property string icon: "shared/icon_generalgear"
    property var parentLoader: null

    readonly property string configUrl: "file:///fs/rwdata/gauge/config.json"
    readonly property string peaksUrl: "file:///fs/rwdata/gauge/peaks.json"
    readonly property int maxSelected: 3

    // id, label shown on the page; order here is also the order on the status bar
    readonly property var readings: [
        { id: "boost", label: "Boost" },
        { id: "eth",   label: "Ethanol %" },
        { id: "fuel",  label: "Fuel temperature" },
        { id: "tft",   label: "Transmission temperature" },
        { id: "ect",   label: "Coolant temperature" },
        { id: "eot",   label: "Oil temperature" },
        { id: "iat2",  label: "Intake temp (after intercooler)" },
        { id: "batt",  label: "Battery voltage" }
    ]
    // default warning levels in base units (kPa, °C, V). Battery warns when LOW.
    readonly property var warnDefaults: ({ boost: 172, fuel: 60, tft: 110, ect: 107, eot: 127, iat2: 60, batt: 12.4 })
    readonly property var warnNames: ({ boost: "Boost", fuel: "Fuel temp", tft: "Trans temp", ect: "Coolant", eot: "Oil temp", iat2: "Intake temp", batt: "Battery (low)" })

    property bool gaugesOn: false
    property var selected: []          // reading ids, any order
    // Gauge Dash (v0.11): reading ids shown as dials, in display order
    readonly property var allIds: ["boost", "eth", "fuel", "tft", "ect", "eot", "iat2", "batt"]
    property var dash: allIds
    property bool unitBar: false       // false = psi
    property bool unitC: false         // false = °F
    property bool warnOn: false
    property bool preferBox: true      // v0.16.1: config "wifiPreferBox", on unless switched off
    property var warn: ({})
    property var peaks: ({})
    property bool loaded: false
    property var _cfg: ({})            // the whole file as read, so unknown keys survive
    property int _len: 0
    property var _keep: []
    function keep(x) { var k = _keep; k.push(x); if (k.length > 10) k.shift(); _keep = k }

    function isSelected(id) { return selected.indexOf(id) >= 0 }

    function toggleReading(id) {
        var s = selected.slice()
        var i = s.indexOf(id)
        if (i >= 0) s.splice(i, 1)
        else if (s.length < maxSelected) s.push(id)
        selected = s
        save()
    }

    function labelOf(id) {
        for (var i = 0; i < readings.length; i++) if (readings[i].id === id) return readings[i].label
        return id
    }
    // rows for the dash picker: chosen readings in dial order, then the rest
    function dashRows() {
        var out = dash.slice()
        for (var i = 0; i < allIds.length; i++) if (out.indexOf(allIds[i]) < 0) out.push(allIds[i])
        return out
    }
    function toggleDash(id) {
        var d = dash.slice()
        var i = d.indexOf(id)
        if (i >= 0) d.splice(i, 1); else d.push(id)
        dash = d
        save()
    }
    function moveDash(id, dir) {
        var d = dash.slice()
        var i = d.indexOf(id), j = i + dir
        if (i < 0 || j < 0 || j >= d.length) return
        d[i] = d[j]; d[j] = id
        dash = d
        save()
    }

    function save(extra) {
        var cfg = {}
        for (var k in _cfg) cfg[k] = _cfg[k]
        cfg.on = gaugesOn
        cfg.sel = selected
        cfg.boost = unitBar ? "bar" : "psi"
        cfg.temp = unitC ? "C" : "F"
        cfg.warnOn = warnOn
        cfg.wifiPreferBox = preferBox
        cfg.warn = warn
        cfg.dash = dash
        if (extra) for (var e in extra) cfg[e] = extra[e]
        _cfg = cfg
        var t = JSON.stringify(cfg)
        var n = Math.max(256, _len)
        while (t.length < n) t += " "
        _len = t.length
        var xhr = new XMLHttpRequest()
        keep(xhr)
        xhr.open("PUT", configUrl)
        xhr.send(t)
    }

    function load() {
        var xhr = new XMLHttpRequest()
        keep(xhr)
        xhr.onreadystatechange = function() {
            if (xhr.readyState !== XMLHttpRequest.DONE) return
            _len = xhr.responseText ? xhr.responseText.length : 0
            try {
                var c = JSON.parse(xhr.responseText)
                if (!c || typeof c !== "object") c = {}
                _cfg = c
                gaugesOn = !!c.on
                selected = (c.sel && c.sel.length !== undefined) ? c.sel.slice(0, maxSelected) : []
                unitBar = (c.boost === "bar")
                unitC = (c.temp === "C")
                warnOn = (c.warnOn === true)
                preferBox = (c.wifiPreferBox !== false)
                var w = {}
                for (var k in warnDefaults) w[k] = (c.warn && typeof c.warn[k] === "number") ? c.warn[k] : warnDefaults[k]
                warn = w
                var ds = []
                if (c.dash && c.dash.length !== undefined) {
                    for (var j = 0; j < c.dash.length; j++)
                        if (allIds.indexOf(c.dash[j]) >= 0 && ds.indexOf(c.dash[j]) < 0) ds.push(c.dash[j])
                } else ds = allIds
                dash = ds
            } catch (e) {
                _cfg = {}; gaugesOn = false; selected = []; unitBar = false; unitC = false
                warnOn = false; warn = warnDefaults
            }
            loaded = true
        }
        xhr.open("GET", configUrl)
        xhr.send()
        loadPeaks()
    }

    function loadPeaks() {
        var x = new XMLHttpRequest()
        keep(x)
        x.onreadystatechange = function() {
            if (x.readyState !== XMLHttpRequest.DONE) return
            try { var p = JSON.parse(x.responseText); peaks = (p && typeof p === "object") ? p : {} } catch (e) { peaks = {} }
        }
        x.open("GET", peaksUrl)
        x.send()
    }
    Timer { interval: 2000; repeat: true; running: root.parentLoader !== null; onTriggered: root.loadPeaks() }

    // --- formatting (display units) ---
    function fmtTemp(c) { return unitC ? Math.round(c) + "°C" : Math.round(c * 9 / 5 + 32) + "°F" }
    function fmtBoost(kpa) {
        if (unitBar) return (kpa >= 0 ? "+" : "") + (kpa / 100).toFixed(2) + " bar"
        var p = kpa / 6.89476
        return (p >= 0 ? "+" : "") + p.toFixed(1) + " psi"
    }
    function fmtValue(id, v) {
        if (id === "boost") return fmtBoost(v)
        if (id === "batt") return v.toFixed(1) + " V"
        return fmtTemp(v)
    }

    // --- warning steppers: one step = 1 psi / 0.05 bar, 5 °F / 2 °C, 0.1 V ---
    function stepWarn(id, dir) {
        var w = {}
        for (var k in warn) w[k] = warn[k]
        var v = w[id]
        if (id === "boost") {
            if (unitBar) { var b = Math.round(v / 5) * 5 + dir * 5; w[id] = Math.max(0, b) }
            else { var p = Math.round(v / 6.89476) + dir; w[id] = Math.max(0, p) * 6.89476 }
        } else if (id === "batt") {
            w[id] = Math.round((v + dir * 0.1) * 10) / 10
        } else if (unitC) {
            w[id] = Math.round(v / 2) * 2 + dir * 2
        } else {
            var f = Math.round((v * 9 / 5 + 32) / 5) * 5 + dir * 5
            w[id] = Math.round((f - 32) * 5 / 9 * 100) / 100
        }
        warn = w
        save()
    }
    // readings that can have a warning: selected ones, except ethanol %
    function warnIds() {
        var out = []
        for (var i = 0; i < readings.length; i++) {
            var id = readings[i].id
            if (id !== "eth" && isSelected(id)) out.push(id)
        }
        return out
    }
    // peaks the status bar has recorded this drive
    function peakRows() {
        var out = [], p = peaks
        if (typeof p.boost_kpa === "number") out.push({ label: "Highest boost", value: fmtBoost(p.boost_kpa) })
        var t = [["fuel_c", "Highest fuel temp"], ["tft_c", "Highest trans temp"], ["ect_c", "Highest coolant"], ["eot_c", "Highest oil temp"], ["iat2_c", "Highest intake temp"]]
        for (var i = 0; i < t.length; i++) if (typeof p[t[i][0]] === "number") out.push({ label: t[i][1], value: fmtTemp(p[t[i][0]]) })
        if (typeof p.batt_v_min === "number") out.push({ label: "Lowest battery", value: p.batt_v_min.toFixed(1) + " V" })
        return out
    }

    // CustomSettings makes a throwaway copy to read the title; only load when opened.
    onParentLoaderChanged: if (parentLoader) { load(); loadTune() }

    // --- v0.15.3: tune line from the gauge box ---
    readonly property string pcmidUrl: "http://192.168.4.1/pcmid"
    property string tuneText: ""        // "" = line hidden
    property bool tuneDone: false
    property bool _stopped: false
    property var _tuneReq: null
    function tuneLine(r) {
        if (!r || typeof r !== "object" || typeof r.state !== "string") return ""
        if (r.state !== "done") return "Tune: reading from the PCM\u2026"
        var cvn = (r.cvns && r.cvns.length) ? String(r.cvns[0]).toUpperCase() : ""
        var cal = (r.cal_ids && r.cal_ids.length) ? String(r.cal_ids[0]) : ""
        if (r.name) return "Tune: " + r.name + (cvn ? " (CVN " + cvn + ")" : "")
        if (cvn) return "Tune: CVN " + cvn + (cal ? " (cal " + cal + ")" : "")
        if (cal) return "Tune: cal " + cal + " (the PCM gave no CVN)"
        return "Tune: the PCM didn't report its IDs"
    }
    function loadTune() {
        if (_stopped || tuneDone) return
        try {
            var x = new XMLHttpRequest()
            _tuneReq = x
            keep(x)
            x.onreadystatechange = function() {
                if (x.readyState !== XMLHttpRequest.DONE) return
                if (!root || root._stopped) return
                tuneAbort.stop()
                var r = null
                if (x.status === 200) { try { r = JSON.parse(x.responseText) } catch (e) { r = null } }
                // older firmware answers 404 / not JSON; no box = status 0: hide the line
                root.tuneText = root.tuneLine(r)
                root.tuneDone = !!(r && r.state === "done")
            }
            x.open("GET", pcmidUrl)
            x.send()
            tuneAbort.restart()
        } catch (e2) { tuneText = "" }
    }
    Timer { id: tuneAbort; interval: 3000; onTriggered: { try { if (root._tuneReq) root._tuneReq.abort() } catch (e) { } } }
    Timer { interval: 5000; repeat: true; running: root.parentLoader !== null && !root.tuneDone && !root._stopped; onTriggered: root.loadTune() }
    Component.onDestruction: { _stopped = true; try { if (_tuneReq) _tuneReq.abort() } catch (e) { } }

    function back() {
        if (parentLoader) {
            parentLoader.source = ""
            parentLoader.active = false
        }
    }

    // section heading, same look as the rest of the page text
    Component {
        id: sectionHeader
        Item {
            property string text: ""
            width: contentColumn.width
            height: 72
            Text {
                anchors.left: parent.left
                anchors.leftMargin: 24
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 8
                color: UiTheme.palette.fontColor
                font.family: UiTheme.styleRoot.fontFamilyMedium
                font.pixelSize: UiTheme.styleRoot.fontSizeBig
                text: parent.text
            }
        }
    }

    Flickable {
        anchors.fill: parent
        contentHeight: contentColumn.height + 40
        clip: true

        Column {
            id: contentColumn
            width: parent.width

            Item {
                visible: root.tuneText !== ""
                width: contentColumn.width
                height: visible ? tuneLabel.implicitHeight + 24 : 0
                Text {
                    id: tuneLabel
                    anchors.left: parent.left
                    anchors.leftMargin: 24
                    anchors.right: parent.right
                    anchors.rightMargin: 24
                    anchors.verticalCenter: parent.verticalCenter
                    wrapMode: Text.WordWrap
                    color: UiTheme.palette.fontColor
                    font.family: UiTheme.styleRoot.fontFamily
                    font.pixelSize: UiTheme.styleRoot.fontSizeNormal
                    text: root.tuneText
                }
            }

            SettingsSwitch {
                text: "Show gauges in status bar"
                toggled: root.gaugesOn
                enabled: root.loaded
                infoButtonVisible: true
                moreInfoPopupSize: HmiGui.Regular
                moreInfoTitle: "Gauges"
                moreInfoText: "Shows up to three live readings from the gauge box to the left of the clock. Readings appear only while the engine is running and the box is sending data."
                onToggleButtonClicked: { root.gaugesOn = !root.gaugesOn; root.save() }
            }

            Item {
                visible: root.gaugesOn
                width: parent.width
                height: countLabel.implicitHeight + 24
                TextLabel {
                    id: countLabel
                    anchors.left: parent.left
                    anchors.leftMargin: 24
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    variation: HmiGui.DefaultLabelVariation
                    text: root.selected.length + " of " + root.maxSelected + " selected" +
                          (root.selected.length >= root.maxSelected ? ". Turn one off to choose another." : "")
                }
            }

            Repeater {
                model: root.readings
                SettingsSwitch {
                    visible: root.gaugesOn
                    text: modelData.label
                    toggled: root.isSelected(modelData.id)
                    enabled: root.isSelected(modelData.id) || root.selected.length < root.maxSelected
                    onToggleButtonClicked: root.toggleReading(modelData.id)
                }
            }

            SettingsSwitch {
                visible: root.gaugesOn
                text: "Boost in bar (off = psi)"
                toggled: root.unitBar
                onToggleButtonClicked: { root.unitBar = !root.unitBar; root.save() }
            }

            SettingsSwitch {
                visible: root.gaugesOn
                text: "Temperatures in °C (off = °F)"
                toggled: root.unitC
                onToggleButtonClicked: { root.unitC = !root.unitC; root.save() }
            }

            SettingsSwitch {
                visible: root.gaugesOn
                text: "Prefer gauge box Wi-Fi"
                toggled: root.preferBox
                enabled: root.loaded
                infoButtonVisible: true
                moreInfoPopupSize: HmiGui.Regular
                moreInfoTitle: "Prefer gauge box Wi-Fi"
                moreInfoText: "On: when the engine starts and SYNC joins another network, like your home Wi-Fi, SYNC is switched to the gauge box (STGauge) so the gauges work. Off: SYNC stays on that network and the gauges wait. Turn it off at home when SYNC needs internet (ModSync, updates). Takes effect at the next engine start."
                onToggleButtonClicked: { root.preferBox = !root.preferBox; root.save() }
            }

            // --- Gauge Dash (full-page dials) ---
            Loader { sourceComponent: sectionHeader; onLoaded: item.text = "Gauge Dash" }

            Item {
                width: contentColumn.width
                height: dashInfo.implicitHeight + 16
                Text {
                    id: dashInfo
                    anchors.left: parent.left
                    anchors.leftMargin: 24
                    anchors.right: parent.right
                    anchors.rightMargin: 24
                    anchors.verticalCenter: parent.verticalCenter
                    wrapMode: Text.WordWrap
                    color: UiTheme.palette.fontColor
                    font.family: UiTheme.styleRoot.fontFamily
                    font.pixelSize: UiTheme.styleRoot.fontSizeNormal
                    text: "Round dials, full page. Open it by tapping the gauges in the status bar, or from Gauge Dash in Custom Settings. Choose the dials below; the arrows set their order (" + root.dash.length + " of 8 shown)."
                }
            }

            Repeater {
                model: root.dashRows()
                Item {
                    id: dashRow
                    objectName: "dashRow_" + modelData
                    width: contentColumn.width
                    height: 96
                    property bool on: root.dash.indexOf(modelData) >= 0
                    property int pos: root.dash.indexOf(modelData)
                    TextLabel {
                        anchors.left: parent.left
                        anchors.leftMargin: 24
                        anchors.right: dashControls.left
                        anchors.rightMargin: 16
                        anchors.verticalCenter: parent.verticalCenter
                        variation: HmiGui.DefaultLabelVariation
                        elide: Text.ElideRight
                        text: (dashRow.on ? (dashRow.pos + 1) + ".  " : "") + root.labelOf(modelData)
                        opacity: dashRow.on ? 1 : 0.6
                    }
                    Row {
                        id: dashControls
                        anchors.right: parent.right
                        anchors.rightMargin: 24
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 16
                        Rectangle {
                            width: 72; height: 64; radius: 8
                            opacity: dashRow.on && dashRow.pos > 0 ? 1 : 0.25
                            color: "transparent"; border.width: 2; border.color: "#6E6E6E"
                            Canvas { anchors.centerIn: parent; width: 30; height: 24
                                onPaint: { var ctx = getContext("2d"); var w = width, h = height; ctx.reset(); ctx.fillStyle = "#E6E6E6"; ctx.beginPath(); ctx.moveTo(w/2, h*0.2); ctx.lineTo(w*0.85, h*0.8); ctx.lineTo(w*0.15, h*0.8); ctx.closePath(); ctx.fill() } }
                            MouseArea { id: upArea; property bool beepOnClick: true; anchors.fill: parent
                                enabled: dashRow.on && dashRow.pos > 0
                                onClicked: { try { ViewController.buttonClicked(upArea) } catch (e) { } root.moveDash(modelData, -1) } }
                        }
                        Rectangle {
                            width: 72; height: 64; radius: 8
                            opacity: dashRow.on && dashRow.pos < root.dash.length - 1 ? 1 : 0.25
                            color: "transparent"; border.width: 2; border.color: "#6E6E6E"
                            Canvas { anchors.centerIn: parent; width: 30; height: 24
                                onPaint: { var ctx = getContext("2d"); var w = width, h = height; ctx.reset(); ctx.fillStyle = "#E6E6E6"; ctx.beginPath(); ctx.moveTo(w*0.15, h*0.2); ctx.lineTo(w*0.85, h*0.2); ctx.lineTo(w/2, h*0.8); ctx.closePath(); ctx.fill() } }
                            MouseArea { id: downArea; property bool beepOnClick: true; anchors.fill: parent
                                enabled: dashRow.on && dashRow.pos < root.dash.length - 1
                                onClicked: { try { ViewController.buttonClicked(downArea) } catch (e) { } root.moveDash(modelData, 1) } }
                        }
                        // on/off pill, same as Mod Manager's
                        Item {
                            id: dashToggle
                            width: 84; height: 44
                            anchors.verticalCenter: parent.verticalCenter
                            Rectangle {
                                anchors.fill: parent
                                radius: height / 2
                                color: dashRow.on ? root.themeAccent : "transparent"
                                border.width: dashRow.on ? 0 : 2
                                border.color: "#6E6E6E"
                            }
                            Rectangle {
                                width: 34; height: 34; radius: 17
                                anchors.verticalCenter: parent.verticalCenter
                                x: dashRow.on ? parent.width - width - 5 : 5
                                color: dashRow.on ? Qt.lighter(root.themeAccent, 1.6) : "#E6E6E6"
                            }
                            MouseArea { id: dashToggleArea; property bool beepOnClick: true
                                anchors.fill: parent; anchors.margins: -12
                                enabled: root.loaded
                                onClicked: { try { ViewController.buttonClicked(dashToggleArea) } catch (e) { } root.toggleDash(modelData) } }
                        }
                    }
                }
            }

            // --- warnings ---
            Loader { sourceComponent: sectionHeader; visible: root.gaugesOn; onLoaded: item.text = "Warnings" }

            SettingsSwitch {
                visible: root.gaugesOn
                text: "Warning colors"
                toggled: root.warnOn
                enabled: root.loaded
                infoButtonVisible: true
                moreInfoPopupSize: HmiGui.Regular
                moreInfoTitle: "Warning colors"
                moreInfoText: "A reading turns amber at its warning level and red when it goes well past it (8 °C / 15 °F, 2 psi, or 0.6 V below for the battery). Set a level for each reading you show below."
                onToggleButtonClicked: { root.warnOn = !root.warnOn; root.save() }
            }

            Repeater {
                model: root.gaugesOn && root.warnOn ? root.warnIds() : []
                Item {
                    width: contentColumn.width
                    height: 96
                    TextLabel {
                        anchors.left: parent.left
                        anchors.leftMargin: 24
                        anchors.verticalCenter: parent.verticalCenter
                        variation: HmiGui.DefaultLabelVariation
                        text: root.warnNames[modelData]
                    }
                    Row {
                        anchors.right: parent.right
                        anchors.rightMargin: 24
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 16
                        Rectangle {
                            width: 72; height: 64; radius: 8
                            color: "transparent"; border.width: 2; border.color: "#6E6E6E"
                            TextLabel { anchors.centerIn: parent; text: "−"; variation: HmiGui.DefaultLabelVariation }
                            MouseArea { id: minusArea; property bool beepOnClick: true; anchors.fill: parent
                                onClicked: { try { ViewController.buttonClicked(minusArea) } catch (e) { } root.stepWarn(modelData, -1) } }
                        }
                        TextLabel {
                            width: 170
                            horizontalAlignment: Text.AlignHCenter
                            anchors.verticalCenter: parent.verticalCenter
                            variation: HmiGui.DefaultLabelVariation
                            text: root.fmtValue(modelData, root.warn[modelData])
                        }
                        Rectangle {
                            width: 72; height: 64; radius: 8
                            color: "transparent"; border.width: 2; border.color: "#6E6E6E"
                            TextLabel { anchors.centerIn: parent; text: "+"; variation: HmiGui.DefaultLabelVariation }
                            MouseArea { id: plusArea; property bool beepOnClick: true; anchors.fill: parent
                                onClicked: { try { ViewController.buttonClicked(plusArea) } catch (e) { } root.stepWarn(modelData, 1) } }
                        }
                    }
                }
            }

            // --- peaks ---
            Loader { sourceComponent: sectionHeader; visible: root.gaugesOn; onLoaded: item.text = "Peaks this drive" }

            Item {
                visible: root.gaugesOn && root.peakRows().length === 0
                width: contentColumn.width
                height: 72
                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: 24
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    wrapMode: Text.WordWrap
                    color: UiTheme.palette.fontColor
                    font.family: UiTheme.styleRoot.fontFamily
                    font.pixelSize: UiTheme.styleRoot.fontSizeNormal
                    text: "No peaks yet. They're recorded while the engine runs and the gauges have data."
                }
            }

            Repeater {
                model: root.gaugesOn ? root.peakRows() : []
                Item {
                    width: contentColumn.width
                    height: 64
                    TextLabel {
                        anchors.left: parent.left
                        anchors.leftMargin: 24
                        anchors.verticalCenter: parent.verticalCenter
                        variation: HmiGui.DefaultLabelVariation
                        text: modelData.label
                    }
                    TextLabel {
                        anchors.right: parent.right
                        anchors.rightMargin: 24
                        anchors.verticalCenter: parent.verticalCenter
                        variation: HmiGui.DefaultLabelVariation
                        text: modelData.value
                    }
                }
            }

            Item {
                visible: root.gaugesOn
                width: contentColumn.width
                height: 110
                Rectangle {
                    id: resetButton
                    anchors.left: parent.left
                    anchors.leftMargin: 24
                    anchors.verticalCenter: parent.verticalCenter
                    width: 260; height: 68; radius: 8
                    color: "transparent"; border.width: 2; border.color: "#6E6E6E"
                    TextLabel { anchors.centerIn: parent; text: "Reset peaks"; variation: HmiGui.DefaultLabelVariation }
                    MouseArea { id: resetArea; property bool beepOnClick: true; anchors.fill: parent
                        onClicked: { try { ViewController.buttonClicked(resetArea) } catch (e) { }
                                     root.peaks = {}; root.save({ peakReset: Date.now() }) } }
                }
                Text {
                    anchors.left: resetButton.right
                    anchors.leftMargin: 24
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    wrapMode: Text.WordWrap
                    color: UiTheme.palette.fontColor
                    font.family: UiTheme.styleRoot.fontFamily
                    font.pixelSize: UiTheme.styleRoot.fontSizeNormal
                    text: "Peaks also reset each time the engine starts."
                }
            }
        }
    }
}
