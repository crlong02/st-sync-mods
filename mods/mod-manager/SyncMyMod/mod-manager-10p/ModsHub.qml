import QtQuick 2.6
import HmiGui 1.0
import HmiGuiFramework 1.0
import Hmi.Ford.Controls 1.0
import Qt.labs.folderlistmodel 2.1

// Mods hub (mod-manager-10p v7.0): the page the Mods button opens.
// Tabs: Installed | Gauges | Dash | Status Bar | System | FMods.
// Lives in hmisettings/ (not customsettings/, so it is not listed as a page of
// its own). The Mods button (menubar-mods-10p v1.5+) points Settings'
// Custom Settings loader here; if this file is missing, Settings falls back to
// FMods' CustomSettings.qml as before.
// Same contract as CustomSettings.qml: parentLoader, currentTitle, titleButton,
// titleButtonText, onTitleButtonClicked(), back().
// Each tab loads an existing page (customsettings/*.qml) into one Loader and
// gives it that Loader as its parentLoader, exactly as CustomSettings does.
// Tabs whose page is not installed are hidden. Qt 5.6: ES5 only.
Item {
    id: root
    // v0.17 / v7.1: our accent follows Ford's theme (blue stock, red with the color theme mod)
    readonly property color themeAccent: (UiTheme.palette && UiTheme.palette.activatedMenuBarFontColor !== undefined)
                                         ? UiTheme.palette.activatedMenuBarFontColor : "#1E9FE3"

    property var parentLoader: null
    property string currentTitle: "Mods"
    property bool titleButton: false
    property string titleButtonText: ""
    function onTitleButtonClicked() {
        var it = activeItem()
        if (it && typeof it.onTitleButtonClicked === "function") it.onTitleButtonClicked()
    }

    // our own pages; everything else in customsettings/ is shown on the FMods tab
    readonly property var ownPages: ["GaugeDash.qml", "Gauges.qml", "ModManager.qml", "StatusBarIcons.qml", "WifiScanTest.qml"]
    readonly property var tabDefs: [
        { key: "installed", label: "Installed",  file: "ModManager.qml",     view: "installed" },
        { key: "gauges",    label: "Gauges",     file: "Gauges.qml" },
        { key: "dash",      label: "Dash",       file: "GaugeDash.qml" },
        { key: "sbi",       label: "Status Bar", file: "StatusBarIcons.qml" },
        { key: "system",    label: "System",     file: "ModManager.qml",     view: "system" },
        { key: "fmods",     label: "FMods",      file: "" }
    ]
    property var present: ({})          // file name -> true, from the customsettings folder
    property var fmodsPages: []         // [{file, name, icon}]
    property string tab: "installed"
    property string fmodsOpen: ""       // FMods page open inside the FMods tab

    function tabVisible(d) { return d.file === "" ? fmodsPages.length > 0 : present[d.file] === true }
    function activeItem() {
        if (tab === "fmods") return fmodsLoader.item
        return pageLoader.item
    }

    function back() {
        // an FMods page open inside its tab: back to the FMods grid first
        if (tab === "fmods" && fmodsOpen !== "") { closeFmodsPage(); return }
        if (parentLoader) {
            parentLoader.source = ""
            parentLoader.active = false
        }
    }

    // pages call this (ModManager's Open buttons) to switch tabs
    function openTab(key) {
        for (var i = 0; i < tabDefs.length; i++)
            if (tabDefs[i].key === key && tabVisible(tabDefs[i])) { selectTab(key); return true }
        return false
    }

    function selectTab(key) {
        if (key === tab && (pageLoader.item || key === "fmods")) return
        tab = key
        fmodsOpen = ""
        fmodsLoader.source = ""
        fmodsLoader.active = false
        var d = null
        for (var i = 0; i < tabDefs.length; i++) if (tabDefs[i].key === key) d = tabDefs[i]
        pageLoader.view = d && d.view ? d.view : ""
        _switching = true
        pageLoader.source = ""
        if (d && d.file !== "") {
            pageLoader.source = "customsettings/" + d.file
            pageLoader.active = true
        } else {
            pageLoader.active = false
        }
        _switching = false
        syncTitle()
    }

    function syncTitle() {
        var it = activeItem()
        titleButton = !!(it && it.titleButton === true)
        titleButtonText = it && it.titleButtonText ? it.titleButtonText : ""
        if (tab === "fmods" && fmodsOpen !== "") {
            var n = fmodsOpen
            for (var i = 0; i < fmodsPages.length; i++) if (fmodsPages[i].file === fmodsOpen) n = fmodsPages[i].name
            currentTitle = n
        } else {
            currentTitle = "Mods"
        }
    }

    function openFmodsPage(file) {
        fmodsOpen = file
        fmodsLoader.source = "customsettings/" + file
        fmodsLoader.active = true
        syncTitle()
    }
    function closeFmodsPage() {
        fmodsOpen = ""
        fmodsLoader.source = ""
        fmodsLoader.active = false
        syncTitle()
    }

    FolderListModel {
        id: folderModel
        folder: Qt.resolvedUrl("customsettings/")
        nameFilters: ["*.qml"]
        showDirs: false
        sortField: FolderListModel.Name
        onCountChanged: root.scanPages()
    }

    // the same title/icon probe CustomSettings.qml uses, for the FMods pages only
    function scanPages() {
        var p = {}, f = []
        for (var i = 0; i < folderModel.count; i++) {
            var name = folderModel.get(i, "fileName")
            p[name] = true
            if (ownPages.indexOf(name) !== -1) continue
            var title = folderModel.get(i, "fileBaseName"), icon = ""
            try {
                var comp = Qt.createComponent("customsettings/" + name)
                var obj = comp.status === Component.Ready ? comp.createObject(root, { visible: false }) : null
                if (obj) {
                    if (obj.title) title = obj.title
                    if (obj.icon) icon = obj.icon
                    obj.destroy()
                }
            } catch (e) { }
            f.push({ file: name, name: title, icon: icon })
        }
        present = p
        fmodsPages = f
        // first open (or the current tab vanished): the first tab that exists
        var cur = null
        for (var j = 0; j < tabDefs.length; j++) if (tabDefs[j].key === tab) cur = tabDefs[j]
        if (!pageLoader.item && tab !== "fmods" || (cur && !tabVisible(cur))) {
            for (var k = 0; k < tabDefs.length; k++)
                if (tabVisible(tabDefs[k])) { tab = ""; selectTab(tabDefs[k].key); return }
        }
    }

    // ---- tab bar ----------------------------------------------------------
    readonly property int tabBarHeight: 76
    // titleBarHeight leaves ~90 px of empty space under the title line on the
    // 10" portrait screen (seen on the truck, v7.0); the tabs sit just under it
    readonly property int topY: Math.max(0, UiTheme.styleRoot.titleBarHeight - 90)
    readonly property color accent: root.themeAccent
    Row {
        id: tabBar
        anchors.top: parent.top
        anchors.topMargin: root.topY
        anchors.left: parent.left
        anchors.right: parent.right
        height: root.tabBarHeight
        property int shown: {
            var n = 0
            for (var i = 0; i < root.tabDefs.length; i++) if (root.tabVisible(root.tabDefs[i])) n++
            return Math.max(n, 1)
        }
        Repeater {
            model: root.tabDefs.length
            delegate: Item {
                property var d: root.tabDefs[index]
                property bool sel: root.tab === d.key
                visible: root.tabVisible(d)
                width: visible ? tabBar.width / tabBar.shown : 0
                height: tabBar.height
                Text {
                    anchors.centerIn: parent
                    width: parent.width - 8
                    horizontalAlignment: Text.AlignHCenter
                    fontSizeMode: Text.HorizontalFit
                    minimumPixelSize: 16
                    text: d.label
                    color: UiTheme.palette.fontColor
                    opacity: sel ? 1.0 : 0.65
                    font.family: sel ? UiTheme.styleRoot.fontFamilyMedium : UiTheme.styleRoot.fontFamily
                    font.pixelSize: UiTheme.styleRoot.fontSizeNormal
                }
                Rectangle {
                    anchors.bottom: parent.bottom
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: parent.width - 16
                    height: 5
                    radius: 2
                    color: root.accent
                    visible: sel
                }
                MouseArea {
                    id: tabArea
                    property bool beepOnClick: true
                    anchors.fill: parent
                    onClicked: {
                        try { ViewController.buttonClicked(tabArea) } catch (e) { }
                        if (sel && d.key === "fmods" && root.fmodsOpen !== "") root.closeFmodsPage()
                        else root.selectTab(d.key)
                    }
                }
            }
        }
    }
    Rectangle {
        anchors.top: tabBar.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        height: 1
        color: UiTheme.palette.fontColor
        opacity: 0.25
    }

    // ---- tab content ------------------------------------------------------
    Loader {
        id: pageLoader
        property string view: ""
        anchors.fill: parent
        anchors.topMargin: root.topY + root.tabBarHeight + 2
        active: false
        visible: root.tab !== "fmods"
        onLoaded: {
            item.width = pageLoader.width
            item.height = pageLoader.height
            if (item.hubView !== undefined) item.hubView = pageLoader.view
            if (item.hub !== undefined) item.hub = root
            item.parentLoader = pageLoader
            root.syncTitle()
        }
        // a page that closes itself (its own back()) would leave an empty tab:
        // go to the Installed tab instead
        onSourceChanged: if (source == "" && !root._switching && root.tab !== "fmods" && root.tab !== "installed") root.selectTab("installed")
    }
    property bool _switching: false

    // FMods tab: grid of the other Custom Settings pages, then the page itself
    GridView {
        id: fmodsGrid
        anchors.fill: parent
        anchors.topMargin: root.topY + root.tabBarHeight + 17
        anchors.leftMargin: 29
        visible: root.tab === "fmods" && root.fmodsOpen === ""
        cellWidth: 188
        cellHeight: 158
        clip: true
        model: root.fmodsPages.length
        delegate: IconTextPushButton {
            shape: HmiGui.Square
            size: HmiGui.Bigger
            textLabelVariation: HmiGui.DefaultLabelVariation
            text: root.fmodsPages[index].name
            iconId: root.fmodsPages[index].icon
            iconSize: HmiGui.IconSmall
            resizeIcons: true
            onClicked: root.openFmodsPage(root.fmodsPages[index].file)
        }
    }
    Loader {
        id: fmodsLoader
        anchors.fill: parent
        anchors.topMargin: root.topY + root.tabBarHeight + 2
        active: false
        visible: root.tab === "fmods"
        onLoaded: {
            item.width = fmodsLoader.width
            item.height = fmodsLoader.height
            item.parentLoader = fmodsLoader
            root.syncTitle()
        }
        // the FMods page closed itself: back to the grid
        onSourceChanged: if (source == "" && root.fmodsOpen !== "") { root.fmodsOpen = ""; root.syncTitle() }
    }

    Component.onCompleted: scanPages()
}
