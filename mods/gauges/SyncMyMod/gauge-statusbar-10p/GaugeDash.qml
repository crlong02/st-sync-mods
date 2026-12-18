import QtQuick 2.0
import HmiGuiFramework 1.0
import HmiGui 1.0
import AL2HMIBridge 1.0 as AL2HMIBridge

// gauge-statusbar-10p v0.11.3: "Gauge Dash" - full-page round dials.
// v0.11.3: after reverse (or a popup) it comes back full screen: it hides
// while blocked instead of closing, then shows again (closes for good after
// 5 minutes hidden). New tile icon.
// v0.11.2 SAFETY: the full-screen view closes itself (and won't open) while
// the reverse camera, any Ford popup, a see-through view (camera/nav) or a
// 911 screen is up. v0.11.1 drew over the camera.
// v0.17.1: Ford's volume and climate-temperature popups no longer push the
// full-screen dash aside: it stays up and shows its own short readout. Every
// other popup, the camera and 911 still make it step aside. Day mode: the page
// and dials draw light (grays inverted) when Ford's palette is the day one.
// v0.12: opened from Custom Settings it goes full screen straight away, by
// asking the status bar (gauges v0.11+) to open its overlay; the dials drawn
// inside the Custom Settings page are only the fallback.
// Lives in hmisettings/customsettings/ so Custom Settings lists it, and the
// status bar (gauges v0.11) also opens it full-screen when you tap the
// gauge readout (overlay: true). Uses only QtQuick, so it runs the same way
// in both places.
// Settings: /fs/rwdata/gauge/config.json (shared with the Gauges page):
//   dash  - reading ids in display order (missing = all eight)
//   boost "psi"|"bar", temp "F"|"C", src "file"|"box", warnOn, warn{}
// Data:  /fs/tmpfs/gauge.json, or the gauge box when src is "box".
// Peaks: /fs/rwdata/gauge/peaks.json (written by the status bar), combined
// with the highest/lowest values seen while this page is open.
Item {
    id: root
    // v0.17 / v7.1: our accent follows Ford's theme (blue stock, red with the color theme mod)
    readonly property color themeAccent: (UiTheme.palette && UiTheme.palette.activatedMenuBarFontColor !== undefined)
                                         ? UiTheme.palette.activatedMenuBarFontColor : "#1E9FE3"
    // v0.17.1: day mode = Ford's palette text is dark; our grays are then inverted
    readonly property bool dayMode: {
        try { var c = UiTheme.palette.fontColor; return (0.299 * c.r + 0.587 * c.g + 0.114 * c.b) < 0.5 } catch (e) { return false }
    }
    function tc(c) {
        if (!dayMode) return c
        var q = Qt.darker(c, 1.0)
        return Qt.rgba(1 - q.r, 1 - q.g, 1 - q.b, 1)
    }
    function tcs(c) { return "" + tc(c) }
    // v0.17.1: Ford popups that may show over the full-screen dash (volume, climate temps)
    readonly property var peekNames: ["SystemVolumeRepeaterPopup", "LeftTemperatureRepeater", "RightTemperatureRepeater"]
    readonly property var _popup: { try { return ViewManager.activePopup } catch (e) { return null } }
    readonly property string peekName: (_popup && !_popup.hiding && peekNames.indexOf(_popup.objectName) >= 0) ? _popup.objectName : ""
    function peekText() {
        var p = _popup
        if (!p || peekName === "") return ""
        var label = peekName === "SystemVolumeRepeaterPopup" ? "Volume"
                  : peekName === "LeftTemperatureRepeater" ? "Driver temp" : "Passenger temp"
        try { if (peekName === "SystemVolumeRepeaterPopup" && p.labelText) label = p.labelText() } catch (e1) { }
        var v = ""
        try { v = (p.valueLabel !== undefined && p.valueLabel !== "") ? p.valueLabel : Math.round(p.value) } catch (e2) { }
        return label + "  " + v
    }

    property string title: "Gauge Dash"
    property string icon: "settings/icon_speed_limiter"
    property var parentLoader: null
    property bool overlay: false            // true when opened from the status bar
    signal closeRequested()

    property bool stopped: false
    readonly property bool running: (parentLoader !== null || overlay) && !stopped && !fullOpen && !hiddenForSafety
    // ---- v0.11.2: never cover the camera, popups or 911 screens ----
    // Returns "" when the full-screen view may show, otherwise why not.
    // Each check is wrapped: a missing property must never stop the others.
    function blockReason() {
        try { if (ViewController.qrvc) return "qrvc" } catch (e1) { }
        try {
            var st = AL2HMIBridge.rvcSource.rvcState
            if (st !== undefined && st !== AL2HMIBridge.RVCSource.RVCStatusOff) return "rvcState " + st
        } catch (e2) { }
        try {
            var pp = ViewManager.activePopup
            if (pp && !pp.hiding && root.peekNames.indexOf(pp.objectName) < 0) return "popup"
        } catch (e3) { }
        try { if (ViewManager.activeViewItem && ViewManager.activeViewItem.transparentWindow) return "see-through view" } catch (e4) { }
        try { if (ViewController.transparentWindowPopupShown) return "see-through popup" } catch (e5) { }
        try { if (AL2HMIBridge.eaPhoneSource.eventsBlocked) return "911" } catch (e6) { }
        return ""
    }
    // a binding, so a change closes it at once; the Timer is a second net
    readonly property string blockNow: blockReason()
    onBlockNowChanged: safetyCheck()
    property bool hiddenForSafety: false
    property int _hiddenTicks: 0
    Timer { interval: 150; repeat: true; running: root.overlay && !root.stopped
        onTriggered: {
            root.safetyCheck()
            if (root.hiddenForSafety && ++root._hiddenTicks > 2000) root.safetyClose("hidden over 5 min")
        } }
    // opened while blocked (e.g. tapped while reversing): refuse
    Component.onCompleted: if (overlay) { var r = blockReason(); if (r !== "") safetyClose(r) }
    // hide at once while blocked; show again when it clears
    function safetyCheck() {
        if (!overlay || stopped || _closing) return
        var r = blockReason()
        if (r !== "") {
            if (!hiddenForSafety) { hiddenForSafety = true; _hiddenTicks = 0; visible = false; _log({ hidden: r }) }
        } else if (hiddenForSafety) {
            hiddenForSafety = false; visible = true; _log({ shown: "again" })
        }
    }
    property bool _closing: false
    property var _logReq: null
    function _log(o) {
        try {
            var t = JSON.stringify(o)
            while (t.length < 256) t += " "
            var x = new XMLHttpRequest()
            _logReq = x
            x.open("PUT", "file:///fs/rwdata/gauge/dash-debug.txt")
            x.send(t)
        } catch (e) { }
    }
    function safetyClose(why) {
        if (_closing) return
        _closing = true
        visible = false
        _log({ closed: why })
        closeRequested()
    }

    // ---- full screen from Custom Settings ----
    property bool fullOpen: false          // our overlay is up (this page then rests)
    property var _sb: null
    property bool fullTried: false
    function findStatusBar() {
        var top = root
        while (top.parent) top = top.parent
        var queue = [top], seen = 0
        while (queue.length > 0 && seen < 20000) {
            var it = queue.shift()
            seen++
            if (it.objectName === "statusBarCenterContent" && typeof it.gOpenDash === "function") return it
            var k = it.children
            if (k) for (var i = 0; i < k.length; i++) queue.push(k[i])
        }
        return null
    }
    function openFull() {
        if (blockReason() !== "") return
        fullTried = true
        if (!_sb) _sb = findStatusBar()
        if (!_sb) return
        _sb.gOpenDash()
        fullOpen = !!_sb.gDash
    }
    // notice when the overlay is closed (Close button or a screen change)
    Timer { interval: 700; repeat: true; running: root.fullOpen
        onTriggered: if (!root._sb || !root._sb.gDash) root.fullOpen = false }
    onParentLoaderChanged: if (parentLoader !== null && !overlay) fullTimer.start()
    Timer { id: fullTimer; interval: 150; onTriggered: root.openFull() }
    // called before the page is destroyed: stop polling and drop requests
    function shutdown() {
        stopped = true
        try { if (_req) _req.abort() } catch (e) { }
        _req = null; _cfgReq = null; _pkReq = null
    }
    Component.onDestruction: shutdown()

    readonly property var allIds: ["boost", "eth", "fuel", "tft", "ect", "eot", "iat2", "batt"]
    readonly property var names: ({ boost: "BOOST", eth: "ETHANOL", fuel: "FUEL TEMP", tft: "TRANS TEMP",
                                    ect: "COOLANT", eot: "OIL TEMP", iat2: "INTAKE AIR", batt: "BATTERY" })

    property var dash: allIds
    property bool unitBar: false
    property bool unitC: false
    property string src: "file"
    property bool warnOn: false
    property var warn: ({})
    property var reading: null              // last good reading object
    property bool live: false
    property var filePeaks: ({})
    property var seenPeaks: ({})

    property var _lastSeq: undefined
    property int _stale: 0
    property var _req: null
    property int _reqTick: 0
    property int _ticks: 0
    property var _cfgReq: null
    property var _pkReq: null

    // ---------------- units and scales ----------------
    function cToF(c) { return c * 9 / 5 + 32 }
    // raw value in file units (kPa gauge, °C, %, V)
    function raw(id, d) {
        if (!d) return undefined
        switch (id) {
        case "boost": return typeof d.boost_kpa === "number" ? d.boost_kpa : (typeof d.boost === "number" ? d.boost * 6.89476 : undefined)
        case "eth":  return typeof d.eth_pct === "number" ? d.eth_pct : (typeof d.eth === "number" ? d.eth : undefined)
        case "fuel": return d.fuel_c
        case "tft":  return d.tft_c
        case "ect":  return d.ect_c
        case "eot":  return d.eot_c
        case "iat2": return d.iat2_c
        case "batt": return d.batt_v
        }
        return undefined
    }
    function isTemp(id) { return id === "fuel" || id === "tft" || id === "ect" || id === "eot" || id === "iat2" }
    // file units -> display units
    function disp(id, v) {
        if (typeof v !== "number") return v
        if (id === "boost") return unitBar ? v / 100 : v / 6.89476
        if (isTemp(id)) return unitC ? v : cToF(v)
        return v
    }
    function unitText(id) {
        if (id === "boost") return unitBar ? "bar" : "psi"
        if (id === "eth") return "% ethanol"
        if (id === "batt") return "volts"
        return unitC ? "°C" : "°F"
    }
    // dial range in display units: [min, max, label step]
    function scale(id) {
        switch (id) {
        case "boost": return unitBar ? [-1, 2, 0.5] : [-15, 30, 5]
        case "eth":   return [0, 100, 20]
        case "fuel":  return unitC ? [-20, 100, 20] : [0, 200, 40]
        case "tft":   return unitC ? [40, 160, 20] : [100, 300, 50]
        case "ect":   return unitC ? [40, 140, 20] : [100, 280, 30]
        case "eot":   return unitC ? [40, 160, 20] : [100, 300, 50]
        case "iat2":  return unitC ? [-20, 100, 20] : [0, 200, 40]
        case "batt":  return [10, 16, 1]
        }
        return [0, 100, 20]
    }
    function digits(id) {
        if (id === "boost") return unitBar ? 2 : 1
        if (id === "batt") return 1
        return 0
    }
    function fmt(id, v) {
        if (typeof v !== "number") return "--"
        var s = v.toFixed(digits(id))
        if (id === "boost" && v >= 0) s = "+" + s
        return s
    }
    // warning thresholds in file units -> [amber, red] in display units, or null
    function warnBand(id) {
        if (!warnOn || !warn || id === "eth") return null
        var w = warn[id]
        if (typeof w !== "number") return null
        if (id === "batt") return [w, w - 0.6]
        var red = id === "boost" ? 14 : 8
        return [disp(id, w), disp(id, w + red)]
    }
    function level(id, v) {             // v in display units
        var b = warnBand(id)
        if (!b || typeof v !== "number") return 0
        if (id === "batt") return v <= b[1] ? 2 : (v <= b[0] ? 1 : 0)
        return v >= b[1] ? 2 : (v >= b[0] ? 1 : 0)
    }
    readonly property var levelColor: ["#FFFFFF", "#FFB300", "#FF5252"]
    function lvlColor(l) { return l === 0 ? tc("#FFFFFF") : levelColor[l] }   // v0.17.1: normal text dark in day mode

    // peak in display units: highest (lowest for battery); eth has none
    function peak(id) {
        if (id === "eth") return undefined
        var key = id === "boost" ? "boost_kpa" : id === "batt" ? "batt_v_min" : id + "_c"
        var a = filePeaks ? filePeaks[key] : undefined
        var b = seenPeaks ? seenPeaks[key] : undefined
        var v
        if (typeof a === "number" && typeof b === "number") v = id === "batt" ? Math.min(a, b) : Math.max(a, b)
        else v = typeof a === "number" ? a : b
        return typeof v === "number" ? disp(id, v) : undefined
    }
    function trackSeen(d) {
        var p = {}
        for (var k in seenPeaks) p[k] = seenPeaks[k]
        var keys = ["fuel_c", "tft_c", "ect_c", "eot_c", "iat2_c"]
        for (var i = 0; i < keys.length; i++)
            if (typeof d[keys[i]] === "number" && (typeof p[keys[i]] !== "number" || d[keys[i]] > p[keys[i]])) p[keys[i]] = d[keys[i]]
        var b = raw("boost", d)
        if (typeof b === "number" && (typeof p.boost_kpa !== "number" || b > p.boost_kpa)) p.boost_kpa = b
        if (typeof d.batt_v === "number" && d.batt_v > 5 && (typeof p.batt_v_min !== "number" || d.batt_v < p.batt_v_min)) p.batt_v_min = d.batt_v
        seenPeaks = p
    }

    // ---------------- reading files ----------------
    function readConfig() {
        try {
            var x = new XMLHttpRequest()
            _cfgReq = x
            x.onreadystatechange = function() {
                if (x.readyState !== XMLHttpRequest.DONE) return
                if (!root || root.stopped) return
                var c = null
                try { c = JSON.parse(x.responseText) } catch (e) { c = null }
                if (!c || typeof c !== "object") return
                var ds = []
                if (c.dash && c.dash.length !== undefined) {
                    for (var i = 0; i < c.dash.length; i++)
                        if (allIds.indexOf(c.dash[i]) >= 0 && ds.indexOf(c.dash[i]) < 0) ds.push(c.dash[i])
                } else ds = allIds
                if (ds.join(",") !== dash.join(",")) dash = ds
                if (unitBar !== (c.boost === "bar")) unitBar = (c.boost === "bar")
                if (unitC !== (c.temp === "C")) unitC = (c.temp === "C")
                src = c.src === "box" ? "box" : "file"
                var wo = (c.warnOn === true)
                var w = (c.warn && typeof c.warn === "object") ? c.warn : ({})
                if (wo !== warnOn || JSON.stringify(w) !== JSON.stringify(warn)) { warnOn = wo; warn = w }
            }
            x.open("GET", "file:///fs/rwdata/gauge/config.json")
            x.send()
        } catch (e2) { }
    }
    function readPeaks() {
        try {
            var x = new XMLHttpRequest()
            _pkReq = x
            x.onreadystatechange = function() {
                if (x.readyState !== XMLHttpRequest.DONE) return
                if (!root || root.stopped) return
                try { var p = JSON.parse(x.responseText); if (p && typeof p === "object") filePeaks = p } catch (e) { }
            }
            x.open("GET", "file:///fs/rwdata/gauge/peaks.json")
            x.send()
        } catch (e2) { }
    }
    function apply(t) {
        var d = null
        if (t && t.length > 0) { try { d = JSON.parse(t) } catch (e) { d = null } }
        if (!d || typeof d !== "object") { live = false; return }
        if (d.seq === _lastSeq) { _stale++; if (_stale >= 6) live = false; return }
        _lastSeq = d.seq
        _stale = 0
        reading = d
        live = true
        trackSeen(d)
    }
    function poll() {
        _ticks++
        if (_ticks % 4 === 1) readConfig()
        if (_ticks % 4 === 3) readPeaks()
        if (_req !== null) {
            if (_ticks - _reqTick < 4) return
            try { _req.abort() } catch (ea) { }
            _req = null
            live = false
        }
        try {
            var x = new XMLHttpRequest()
            _req = x
            _reqTick = _ticks
            x.onreadystatechange = function() {
                if (x.readyState !== XMLHttpRequest.DONE) return
                if (!root || root.stopped || root._req !== x) return
                root._req = null
                root.apply(x.responseText)
            }
            if (src === "box") x.open("GET", "http://192.168.4.1/data.json?sel=" + dash.join(","))
            else x.open("GET", "file:///fs/tmpfs/gauge.json")
            x.send()
        } catch (e) { _req = null; live = false }
    }
    Timer { interval: 500; repeat: true; running: root.running; triggeredOnStart: true; onTriggered: root.poll() }

    // ---------------- layout ----------------
    Rectangle { anchors.fill: parent; color: root.tc("#080808") }
    // swallow taps so nothing underneath reacts while the dash is up
    MouseArea { anchors.fill: parent; enabled: root.overlay }
    // v0.17.1: our own readout while Ford's volume or temperature popup is up
    Rectangle {
        z: 10
        visible: root.overlay && root.peekName !== ""
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top; anchors.topMargin: 130
        width: peekLabel.implicitWidth + 80; height: 96; radius: 16
        color: root.tc("#1B1B1B"); border.width: 3; border.color: root.themeAccent
        Text { id: peekLabel; anchors.centerIn: parent; color: root.tc("#FFFFFF"); font.pixelSize: 44; text: root.peekText() }
    }

    Item {
        id: header
        visible: root.overlay
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: root.overlay ? 110 : 0
        Text {
            anchors.left: parent.left
            anchors.leftMargin: 32
            anchors.verticalCenter: parent.verticalCenter
            color: root.tc("#FFFFFF")
            font.pixelSize: 40
            text: "Gauges"
        }
        Rectangle {
            id: closeButton
            objectName: "gaugeDash_close"
            anchors.right: parent.right
            anchors.rightMargin: 24
            anchors.verticalCenter: parent.verticalCenter
            width: 150; height: 84; radius: 12
            color: closeArea.pressed ? root.tc("#333333") : root.tc("#1B1B1B")
            border.width: 2; border.color: root.tc("#6E6E6E")
            Text { anchors.centerIn: parent; color: root.tc("#FFFFFF"); font.pixelSize: 34; text: "Close" }
            MouseArea { id: closeArea; anchors.fill: parent; onClicked: root.closeRequested() }
        }
    }

    Item {
        id: inlineBar
        visible: !root.overlay
        anchors.top: header.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        height: visible ? 104 : 0
        Text {
            anchors.left: parent.left
            anchors.leftMargin: 32
            anchors.right: fullButton.left
            anchors.rightMargin: 16
            anchors.verticalCenter: parent.verticalCenter
            wrapMode: Text.WordWrap
            color: root.tc("#A6A6A6")
            font.pixelSize: 24
            text: root.fullTried && !root._sb ? "Full screen needs gauges v0.11 or later in the status bar." : "Tap Full screen for bigger dials."
        }
        Rectangle {
            id: fullButton
            objectName: "gaugeDash_full"
            anchors.right: parent.right
            anchors.rightMargin: 24
            anchors.verticalCenter: parent.verticalCenter
            width: 220; height: 80; radius: 12
            color: fullArea.pressed ? root.tc("#333333") : root.tc("#1B1B1B")
            border.width: 2; border.color: root.tc("#6E6E6E")
            Text { anchors.centerIn: parent; color: root.tc("#FFFFFF"); font.pixelSize: 32; text: "Full screen" }
            MouseArea { id: fullArea; anchors.fill: parent; onClicked: root.openFull() }
        }
    }

    Text {
        id: banner
        anchors.top: inlineBar.bottom
        anchors.topMargin: 8
        anchors.horizontalCenter: parent.horizontalCenter
        height: visible ? implicitHeight + 8 : 0
        visible: !root.live
        color: root.tc("#A6A6A6")
        font.pixelSize: 26
        text: root.reading ? "No new data - showing the last readings" : "Waiting for data (engine running and gauge box sending)"
    }

    Grid {
        id: grid
        anchors.top: banner.visible ? banner.bottom : inlineBar.bottom
        anchors.topMargin: 12
        anchors.horizontalCenter: parent.horizontalCenter
        readonly property int n: root.dash.length
        columns: n <= 1 ? 1 : 2
        readonly property int rowsN: Math.max(1, Math.ceil(n / columns))
        readonly property real cellW: (root.width - 48) / columns
        readonly property real cellH: (root.height - y - 24) / rowsN
        readonly property real size: Math.max(120, Math.min(cellW, cellH))
        spacing: 0

        Repeater {
            model: root.dash
            Item {
                id: dial
                objectName: "gaugeDash_dial_" + modelData
                width: grid.cellW
                height: grid.size
                readonly property string gid: modelData
                readonly property var sc: root.scale(gid)
                readonly property var v: root.disp(gid, root.raw(gid, root.reading))
                readonly property var pk: root.peak(gid)
                readonly property bool hasV: typeof root.raw(gid, root.reading) === "number"
                readonly property int lvl: root.level(gid, v)
                readonly property real r: grid.size * 0.38
                function frac(x) { return Math.max(0, Math.min(1, (x - sc[0]) / (sc[1] - sc[0]))) }
                // 270-degree sweep from lower-left (7:30) to lower-right (4:30)
                function ang(x) { return -135 + 270 * frac(x) }
                readonly property string bandKey: JSON.stringify(root.warnBand(gid)) + sc.join(",")
                onBandKeyChanged: face.requestPaint()
                readonly property bool dm: root.dayMode
                onDmChanged: face.requestPaint()

                Canvas {
                    id: face
                    width: dial.r * 2.6
                    height: width
                    anchors.centerIn: parent
                    onWidthChanged: requestPaint()
                    onPaint: {
                        var ctx = getContext("2d")
                        ctx.reset()
                        var cx = width / 2, cy = height / 2, R = dial.r
                        var a0 = Math.PI * 0.75, sweep = Math.PI * 1.5
                        function A(x) { return a0 + sweep * dial.frac(x) }
                        ctx.lineCap = "butt"
                        // track
                        ctx.lineWidth = R * 0.07
                        ctx.strokeStyle = root.tcs("#2C2C2C")
                        ctx.beginPath(); ctx.arc(cx, cy, R * 0.92, a0, a0 + sweep, false); ctx.stroke()
                        // warning zones
                        var b = root.warnBand(dial.gid)
                        if (b) {
                            var lo = dial.sc[0], hi = dial.sc[1]
                            ctx.lineWidth = R * 0.07
                            if (dial.gid === "batt") {
                                ctx.strokeStyle = "#FFB300"; ctx.beginPath(); ctx.arc(cx, cy, R * 0.92, A(b[1]), A(b[0]), false); ctx.stroke()
                                ctx.strokeStyle = "#FF5252"; ctx.beginPath(); ctx.arc(cx, cy, R * 0.92, A(lo), A(b[1]), false); ctx.stroke()
                            } else {
                                ctx.strokeStyle = "#FFB300"; ctx.beginPath(); ctx.arc(cx, cy, R * 0.92, A(b[0]), A(b[1]), false); ctx.stroke()
                                ctx.strokeStyle = "#FF5252"; ctx.beginPath(); ctx.arc(cx, cy, R * 0.92, A(b[1]), A(hi), false); ctx.stroke()
                            }
                        }
                        // ticks and numbers
                        var step = dial.sc[2]
                        var nT = Math.round((dial.sc[1] - dial.sc[0]) / step)
                        ctx.fillStyle = root.tcs("#C4C4C4")
                        ctx.font = Math.round(R * 0.14) + "px sans-serif"
                        ctx.textAlign = "center"
                        ctx.textBaseline = "middle"
                        for (var i = 0; i <= nT * 2; i++) {
                            var x = dial.sc[0] + i * step / 2
                            var a = A(x)
                            var major = (i % 2) === 0
                            ctx.strokeStyle = major ? root.tcs("#D8D8D8") : root.tcs("#666666")
                            ctx.lineWidth = major ? R * 0.025 : R * 0.015
                            var r1 = R * (major ? 0.74 : 0.79), r2 = R * 0.86
                            ctx.beginPath()
                            ctx.moveTo(cx + Math.cos(a) * r1, cy + Math.sin(a) * r1)
                            ctx.lineTo(cx + Math.cos(a) * r2, cy + Math.sin(a) * r2)
                            ctx.stroke()
                            if (major) {
                                var lr = R * 1.12
                                var lab = Math.abs(step) < 1 ? x.toFixed(1) : Math.round(x).toString()
                                ctx.fillText(lab, cx + Math.cos(a) * lr, cy + Math.sin(a) * lr)
                            }
                        }
                    }
                }

                // peak marker: a short orange bar on the outside of the track
                Item {
                    anchors.centerIn: face
                    width: 1; height: 1
                    visible: typeof dial.pk === "number" && !isNaN(dial.pk)
                    rotation: visible ? dial.ang(dial.pk) : 0
                    Rectangle {
                        x: -width / 2
                        y: -dial.r * 0.72
                        width: dial.r * 0.06
                        height: dial.r * 0.14
                        radius: width / 2
                        color: root.themeAccent
                    }
                }

                // needle
                Item {
                    id: needleHub
                    anchors.centerIn: face
                    width: 1; height: 1
                    rotation: dial.hasV ? dial.ang(dial.v) : -135
                    Behavior on rotation { NumberAnimation { duration: 350; easing.type: Easing.OutCubic } }
                    Rectangle {
                        x: -width / 2
                        y: -dial.r * 0.80
                        width: Math.max(4, dial.r * 0.035)
                        height: dial.r * 0.80 + dial.r * 0.12
                        radius: width / 2
                        color: dial.hasV ? root.levelColor[dial.lvl] === "#FFFFFF" ? "#FF3B30" : root.levelColor[dial.lvl] : root.tc("#505050")
                        antialiasing: true
                    }
                }
                Rectangle {
                    anchors.centerIn: face
                    width: dial.r * 0.16; height: width; radius: width / 2
                    color: root.tc("#1F1F1F"); border.width: 2; border.color: root.tc("#666666")
                }

                Text {
                    id: nameText
                    anchors.horizontalCenter: face.horizontalCenter
                    y: face.y + face.height / 2 + dial.r * 0.80
                    color: root.tc("#A6A6A6")
                    font.pixelSize: Math.round(dial.r * 0.12)
                    font.letterSpacing: 2
                    text: root.names[dial.gid]
                }
                Text {
                    id: valueText
                    anchors.horizontalCenter: face.horizontalCenter
                    y: face.y + face.height / 2 + dial.r * 0.14
                    color: dial.hasV && root.live ? root.lvlColor(dial.lvl) : root.tc("#787878")
                    font.pixelSize: Math.round(dial.r * 0.32)
                    font.bold: true
                    text: dial.hasV ? root.fmt(dial.gid, dial.v) : "--"
                }
                Text {
                    anchors.horizontalCenter: face.horizontalCenter
                    anchors.top: valueText.bottom
                    color: root.tc("#A6A6A6")
                    font.pixelSize: Math.round(dial.r * 0.11)
                    text: root.unitText(dial.gid) +
                          (typeof dial.pk === "number" && !isNaN(dial.pk) ? "   " + (dial.gid === "batt" ? "low " : "peak ") + root.fmt(dial.gid, dial.pk) : "")
                }
            }
        }
    }

    Text {
        anchors.centerIn: parent
        visible: root.dash.length === 0
        color: root.tc("#A6A6A6")
        font.pixelSize: 30
        text: "No readings chosen. Pick them on the Gauges page."
    }
}
