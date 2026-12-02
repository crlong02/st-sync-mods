import QtQuick 2.6
import HmiGui 1.0
import HmiGuiFramework 1.0
import Hmi.Ford.Controls 1.0
import Hmi.Ford.Controls.Settings 1.0

// Mod Manager v6 page for the FMods "Custom Settings" menu.
// Status list; mods that have their own settings file get a live on/off
// toggle on their row (status.sh marks those rows with a 5th field, the
// switch id, and from v6 a 6th field with its settings file, so mods that
// register in /fs/rwdata/modmanager/mods.d/ get toggles too). The mod stays installed; install/uninstall is still done from USB.
// Asks the mod-bridge helper (via /fs/tmpfs/mod-bridge.request) to run
// /fs/rwdata/modmanager/status.sh, then reads
// /fs/tmpfs/modmanager.txt (lines: section|label|value|state) and shows it.
Item {
    id: root

    // Read by CustomSettings.qml
    property string title: "Mods"
    property string icon: "settings/icon_mod_wrench"
    property var parentLoader: null
    property bool titleButton: true
    property string titleButtonText: "Refresh"
    function onTitleButtonClicked() { refresh() }

    property string statusText: ""
    property var _keep: []          // holds in-flight requests so they are not garbage-collected
    function keep(x) { var k = _keep; k.push(x); if (k.length > 20) k.shift(); _keep = k }
    property string token: ""
    property int tries: 0

    // CustomSettings creates a throwaway copy just to read the title, so only
    // collect status once this page has really been opened.
    onParentLoaderChanged: if (parentLoader) refresh()

    // --- live on/off switches --------------------------------------------
    // Each mod keeps "on" in its own settings file. A switch shows only if
    // that file exists and reads as JSON (so only for installed mods).
    // pad: QML PUT may not shorten a file, so writes are padded with spaces
    // to at least this size (and never shorter than the old file).
    readonly property var switchDefs: [
        { id: "gauges", label: "Gauges", url: "file:///fs/rwdata/gauge/config.json", pad: 256,
          info: "Turns the gauge readout in the status bar on or off. Readings and units are kept; choose them on the Gauges page." },
        { id: "sbi", label: "Status Bar Icons", url: "file:///fs/rwdata/statusbar-icons/config.json", pad: 160,
          info: "Off shows every status bar icon as normal. Your hide choices are kept and come back when you switch it on again." }
    ]
    property var switchOn: ({})        // switch id -> true/false, for installed mods
    property var _cfg: ({})            // id -> parsed settings object
    property var _len: ({})            // id -> length of the file as read

    function pad(t, n) { while (t.length < n) t += " "; return t }

    // switches announced by status.sh rows (id -> {id, url, pad}); built-in ones keep their pad size
    property var dynDefs: ({})
    function allDefs() {
        var out = [], seen = {}
        switchDefs.forEach(function(d) { out.push(d); seen[d.id] = true })
        for (var id in dynDefs) if (!seen[id]) out.push(dynDefs[id])
        return out
    }

    function loadSwitches() {
        var found = {}
        var defs = allDefs()
        var pending = defs.length
        if (pending === 0) { root.switchOn = found; return }
        defs.forEach(function(d) {
            readFile(d.url, function(text) {
                try {
                    var c = JSON.parse(text)
                    if (c && typeof c === "object") {
                        var cfg = root._cfg; cfg[d.id] = c; root._cfg = cfg
                        var len = root._len; len[d.id] = text.length; root._len = len
                        found[d.id] = (c.on !== false)
                    }
                } catch (e) { }
                pending--
                if (pending === 0) root.switchOn = found
            })
        })
    }

    function toggleSwitch(id) {
        var d = null
        allDefs().forEach(function(x) { if (x.id === id) d = x })
        var old = _cfg[id]
        if (!d || !old) return
        var c = {}
        for (var k in old) c[k] = old[k]
        c.on = (old.on === false)
        var t = pad(JSON.stringify(c), Math.max(d.pad, _len[id] || 0))
        var cfg = _cfg; cfg[id] = c; _cfg = cfg
        var len = _len; len[id] = t.length; _len = len
        var m = {}
        for (var key in switchOn) m[key] = switchOn[key]
        m[id] = c.on
        switchOn = m
        writeFile(d.url, t, function(st, stx) {
            // read back so the switch always shows what is really in the file
            root.loadSwitches()
            // and update the status list, which also reports switched-off mods
            statusDelay.restart()
        })
    }
    // quiet refresh after a toggle: keep the list on screen, update it in place
    Timer { id: statusDelay; interval: 400; onTriggered: root.refresh(true) }
    property bool quietRun: false

    function refresh(quiet) {
        loadSwitches()
        quietRun = (quiet === true)
        token = String(Date.now())
        tries = 0
        if (!quietRun) statusText = "Checking..."
        // QML on this SYNC cannot write to qml2shell's FIFO, so use mod-bridge.
        writeFile("file:///fs/tmpfs/mod-bridge.request", "status " + token + "\n", function(st, stx) {})
        pollTimer.restart()
    }

    function sendCommand(cmd) {
        var xhr = new XMLHttpRequest()
        keep(xhr)
        xhr.open("PUT", "file:///fs/tmpfs/commands")
        xhr.send(cmd)
    }

    function writeFile(path, text, cb) {
        var xhr = new XMLHttpRequest()
        keep(xhr)
        xhr.onreadystatechange = function() {
            if (xhr.readyState === XMLHttpRequest.DONE) cb(xhr.status, xhr.statusText)
        }
        xhr.open("PUT", path)
        try { xhr.send(text) } catch (e) { cb(-1, String(e)) }
    }

    // Asynchronous read only (works on SYNC's Qt 5.6). cb(text) gets "" if missing.
    function readFile(path, cb) {
        var xhr = new XMLHttpRequest()
        keep(xhr)
        xhr.onreadystatechange = function() {
            if (xhr.readyState === XMLHttpRequest.DONE)
                cb(xhr.responseText || "")
        }
        xhr.open("GET", path)
        try { xhr.send() } catch (e) { cb("") }
    }

    function parseStatus(text) {
        var lines = text.split("\n")
        if (lines.length < 2 || lines[0].replace("\r", "") !== "token=" + token)
            return false
        rows.clear()
        var dd = {}
        var lastSection = ""
        for (var i = 1; i < lines.length; i++) {
            var line = lines[i].replace("\r", "")
            if (line === "end" || line === "") continue
            var f = line.split("|")
            if (f.length < 4) continue
            if (f[0] !== lastSection) {
                rows.append({ "header": true, "label": f[0], "value": "", "state": "", "sw": "" })
                lastSection = f[0]
            }
            rows.append({ "header": false, "label": f[1], "value": f[2], "state": f[3], "sw": f.length > 4 ? f[4] : "" })
            if (f.length > 5 && f[4] !== "" && f[5].indexOf("/fs/rwdata/") === 0)
                dd[f[4]] = { id: f[4], url: "file://" + f[5], pad: 128 }
        }
        dynDefs = dd
        statusText = ""
        loadSwitches()
        return true
    }

    // When nothing arrives in time, work out why and say so on screen.
    function diagnose() {
        readFile("file:///fs/tmpfs/modmanager.tmp", function(tmp) {
            var lines = tmp.split("\n").filter(function(l) { return l.replace("\r", "") !== "" })
            if (tmp === "" || lines.length === 0) {
                root.selfTest()
            } else if (lines[0].replace("\r", "") !== "token=" + root.token) {
                root.statusText = "Only an older run of the status script was found (" + lines[0] + ").\n\nThe new command may not be reaching qml2shell.\n\nTap Refresh to try again."
            } else {
                root.statusText = "The status script started but did not finish.\n\nLast step it reached:\n" + lines[lines.length - 1].replace(/\|/g, "  ") + "\n\nTap Refresh to try again."
            }
        })
    }

    // Checks each link in the chain separately and shows the results.
    property var testResults: []
    function addResult(t) { var r = testResults; r.push(t); testResults = r
        root.statusText = "The status check did not start. Self-test:\n\n" + r.join("\n") }
    function selfTest() {
        testResults = []
        // A: can the page read a file?
        readFile("file:///fs/mp/Version.inf", function(t) {
            addResult("A. Read a system file: " + (t.length > 0 ? "OK" : "FAILED (empty)"))
            // B: can the page write a normal file and read it back?
            var stamp = String(Date.now())
            writeFile("file:///fs/tmpfs/mm-put-test.txt", stamp, function(st, stx) {
                readFile("file:///fs/tmpfs/mm-put-test.txt", function(back) {
                    addResult("B. Write a file: " + (back.indexOf(stamp) === 0 ? "OK" : "FAILED (status " + st + " " + stx + ")"))
                    // C: is the mod-bridge helper running?
                    readFile("file:///fs/tmpfs/mod-bridge.pid", function(pid) {
                        var running = pid.replace(/\s/g, "") !== ""
                        addResult("C. mod-bridge helper: " + (running ? "running (pid " + pid.replace(/\s/g, "") + ")" : "not running yet. It starts about 2 minutes after SYNC boots; wait a minute and tap Refresh. If this keeps happening, reinstall the mod-bridge stick."))
                        addResult("\nTap Refresh to try again.")
                    })
                })
            })
        })
    }
    Timer {
        id: pollTimer
        interval: 700
        repeat: true
        onTriggered: {
            tries++
            var myTry = tries
            root.readFile("file:///fs/tmpfs/modmanager.txt", function(text) {
                if (!pollTimer.running && root.statusText !== "Checking..." && !root.quietRun) return
                if (root.parseStatus(text)) {
                    pollTimer.stop()
                } else if (myTry >= 43) {
                    pollTimer.stop()
                    if (!root.quietRun) root.diagnose()
                }
            })
        }
    }

    ListModel { id: rows }

    function stateColor(s) {
        if (s === "ok") return "#4CAF50"
        if (s === "warn") return "#FFB300"
        if (s === "off") return "#8A8A8A"
        return UiTheme.palette.fontColor
    }

    Flickable {
        id: flick
        anchors.fill: parent
        anchors.topMargin: 10
        anchors.leftMargin: 30
        anchors.rightMargin: 30
        contentHeight: list.height + 40
        clip: true
        flickableDirection: Flickable.VerticalFlick

        Column {
            id: list
            width: flick.width
            spacing: 6

            // checking / error message (shown instead of the status rows)
            Item {
                visible: root.statusText !== ""
                width: list.width
                height: statusMessage.paintedHeight + 60
                Text {
                    id: statusMessage
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.statusText
                    wrapMode: Text.WordWrap
                    horizontalAlignment: Text.AlignHCenter
                    color: UiTheme.palette.fontColor
                    font.family: UiTheme.styleRoot.fontFamily
                    font.pixelSize: UiTheme.styleRoot.fontSizeNormal
                }
            }

            Repeater {
                model: rows
                delegate: Item {
                    visible: root.statusText === ""
                    width: list.width
                    height: model.header ? 64 : Math.max(labelText.paintedHeight, valueText.paintedHeight) + 18

                    Text {
                        visible: model.header
                        anchors.left: parent.left
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 6
                        text: model.label
                        color: UiTheme.palette.fontColor
                        font.family: UiTheme.styleRoot.fontFamilyMedium
                        font.pixelSize: UiTheme.styleRoot.fontSizeBig
                    }
                    Rectangle {
                        visible: model.header
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        height: 2
                        color: UiTheme.palette.fontColor
                        opacity: 0.3
                    }

                    Rectangle {
                        id: dot
                        visible: !model.header
                        width: 14; height: 14; radius: 7
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        color: root.stateColor(model.state)
                    }
                    Text {
                        id: labelText
                        visible: !model.header
                        anchors.left: dot.right
                        anchors.leftMargin: 14
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width * 0.5
                        text: model.label
                        wrapMode: Text.WordWrap
                        color: UiTheme.palette.fontColor
                        font.family: UiTheme.styleRoot.fontFamily
                        font.pixelSize: UiTheme.styleRoot.fontSizeNormal
                    }
                    // live on/off toggle (only rows that status.sh marks with a switch id)
                    Item {
                        id: toggle
                        objectName: "mmToggle"
                        property bool hasSwitch: !model.header && model.sw !== "" && root.switchOn[model.sw] !== undefined
                        property bool on: hasSwitch && root.switchOn[model.sw] === true
                        visible: hasSwitch
                        width: hasSwitch ? 84 : 0
                        height: 44
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        Rectangle {
                            anchors.fill: parent
                            radius: height / 2
                            color: toggle.on ? "#1E9FE3" : "transparent"
                            border.width: toggle.on ? 0 : 2
                            border.color: "#5A7A9A"
                        }
                        Rectangle {
                            width: 34; height: 34; radius: 17
                            anchors.verticalCenter: parent.verticalCenter
                            x: toggle.on ? parent.width - width - 5 : 5
                            color: toggle.on ? "#7FD8FF" : "#E6E6E6"
                            Behavior on x { NumberAnimation { duration: 120 } }
                        }
                        MouseArea {
                            id: toggleArea
                            property bool beepOnClick: true
                            anchors.fill: parent
                            anchors.margins: -12
                            onClicked: {
                                try { ViewController.buttonClicked(toggleArea) } catch (e) { }
                                root.toggleSwitch(model.sw)
                            }
                        }
                    }
                    Text {
                        id: valueText
                        visible: !model.header
                        anchors.right: toggle.hasSwitch ? toggle.left : parent.right
                        anchors.rightMargin: toggle.hasSwitch ? 20 : 0
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width * 0.45 - 28 - (toggle.hasSwitch ? 104 : 0)
                        horizontalAlignment: Text.AlignRight
                        text: model.value
                        wrapMode: Text.WordWrap
                        color: root.stateColor(model.state)
                        font.family: UiTheme.styleRoot.fontFamily
                        font.pixelSize: UiTheme.styleRoot.fontSizeNormal
                    }
                }
            }
        }
    }
}
