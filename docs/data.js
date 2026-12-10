/*
 * Site content. Edit this file to change what the site shows.
 *
 * Downloads: each item has a `tagPrefix`. The site asks GitHub for the repo's
 * releases and, for each item, picks the newest published release whose tag
 * starts with that prefix (e.g. tag "gauges-v0.14" matches "gauges-v").
 * The first asset whose name matches `asset` (a regular expression) becomes
 * the download button. Pre-releases are skipped unless `allowPrerelease: true`.
 *
 * Screenshots: put image files in /images and list them in `images`. Set `noImages: true` to hide the gallery (no placeholders).
 * Portrait SYNC screenshots look best around 3:4 or taller.
 *
 * Gauge box dependency: set `needsBox` to "required" or "partial" and write a
 * `boxNote`. The site then shows a callout on the card and the mod page that
 * links to the gauge box build page (the mod with id "gauge-box").
 *
 * Documentation: give any mod a `docs` list of { label, link }. Paths are
 * opened in the GitHub repo (main branch); full URLs are used as they are.
 */
window.SITE = {
  title: "ST SYNC Mods",
  tagline: "Free SYNC 3 mods and a flex-fuel gauge box for the 2020+ Explorer ST with the 10\" portrait screen.",
  author: "Cory",

  // ---- Fill these in -------------------------------------------------------
  github: { owner: "crlong02", repo: "st-sync-mods" },
  kofi: "https://ko-fi.com/J3J7K5HF",
  // -------------------------------------------------------------------------

  compat: [
    { label: "Vehicle", value: "2020+ Ford Explorer ST" },
    { label: "Screen", value: "10.1\" portrait (10P)" },
    { label: "SYNC", value: "SYNC 3.4, build 26057" },
    { label: "Needs", value: "FMods jailbreak" }
  ],

  installSteps: [
    "Use a USB stick partitioned as MBR and formatted FAT32 (or FAT16).",
    "Unzip the download to the root of the stick. You should see a SyncMyMod folder.",
    "Open SyncMyMod/action.txt and check it says INSTALL.",
    "With the truck running, plug the stick into the USB port SYNC reads mods from.",
    "Follow the FMods installer screen. Leave the stick in until it tells you to remove it.",
    "SYNC restarts by itself. The first boot after an install can be slow for a few minutes."
  ],
  uninstallSteps: [
    "Change SyncMyMod/action.txt from INSTALL to UNINSTALL.",
    "Run the stick again the same way. Factory files are restored from the backup the installer made."
  ],

  categories: [
    { id: "sync", name: "SYNC mods" },
    { id: "box", name: "Gauge box" },
    { id: "tools", name: "Tools" }
  ],

  mods: [
    {
      id: "gauges",
      name: "Gauges + Gauge Dash",
      category: "sync",
      status: "stable",
      icon: "gauge",
      summary: "Live boost, ethanol and temperature readouts in the status bar, plus a full-screen dial dashboard.",
      description: [
        "Shows up to three live readings to the left of the clock: boost, ethanol %, fuel temp, trans temp, coolant, oil temp, IAT2 or battery voltage. A Gauges page in Custom Settings lets you pick them and switch between psi/bar and °F/°C.",
        "Tap the readout (or open Gauge Dash from Custom Settings) for a full-screen dashboard of round dials with warning zones and session peaks. It hides itself whenever the reverse camera, a popup or a 911 screen comes up, then comes back."
      ],
      features: [
        "Pick any 3 of 8 readings for the status bar",
        "Amber/red warning colours with your own limits",
        "Session peaks (max boost and temps, min battery)",
        "Full-screen Gauge Dash with 270° dials",
        "Gives way to the reverse camera, popups and 911 screens",
        "On/off toggle in Mod Manager",
        "Works with or without Status Bar Icons"
      ],
      requires: ["custom-settings", "gauge-box"],
      // needsBox: "required" = won't show anything without the box;
      //           "partial"  = works without it, but some features need it.
      needsBox: "required",
      boxNote: "All readings come from the ST Gauge Box over Wi-Fi. Without the box the status-bar readout stays hidden and Gauge Dash shows \"Waiting for data\".",
      notes: [
        "Known issue, being worked on: after a cold start (truck parked overnight), SYNC sometimes takes several minutes to reconnect to the box's Wi-Fi, so the gauges don't appear. Workaround: while stopped, open Settings > Wi-Fi > View Available Networks; SYNC connects within a few seconds. A fix is in testing."
      ],
      images: [{ src: "images/gauges-android-auto.jpg", caption: "Status-bar gauges stay up with Android Auto (map and music blurred)" }, { src: "images/gauge-dash.jpg", caption: "Gauge Dash: round dials with warning zones (shown waiting for data)" }, { src: "images/gauges-picker.jpg", caption: "Pick up to 3 readings for the status bar" }, { src: "images/gauges-dash-setup.jpg", caption: "Choose and order the Gauge Dash dials" }, { src: "images/gauges-warnings.jpg", caption: "Warning levels and session peaks" }],
      tagPrefix: "gauges-v",
      asset: "\\.zip$"
    },
    {
      id: "statusbar-icons",
      name: "Status Bar Icons",
      category: "sync",
      status: "stable",
      icon: "statusbar",
      summary: "Hide the status-bar icons you don't want, optionally only while CarPlay or Android Auto is on screen.",
      description: [
        "Adds a Status Bar page to Custom Settings with show/hide switches for Location, Wi-Fi, 911 Assist, phone signal, phone battery, clock, outside temperature, gauges, set temperatures, seat heat/cool and the heated wheel. You can also move the clock left, centre or right.",
        "Turn on \"Only during CarPlay / AA\" and your choices apply only while a projection fills the screen. Everything shows again on Ford's own screens."
      ],
      features: [
        "Switches for 13 status-bar and title-bar icons",
        "911 Assist icon hidden by default",
        "Clock position: left, centre or right",
        "\"Only during CarPlay / AA\" mode",
        "Master on/off in Mod Manager restores every icon"
      ],
      requires: ["custom-settings"],
      notes: [],
      images: [{ src: "images/statusbar-icons-page.jpg", caption: "The Status Bar page: a switch for each icon" }],
      tagPrefix: "statusbar-icons-v",
      asset: "\\.zip$"
    },
    {
      id: "mod-manager",
      name: "Mod Manager",
      category: "sync",
      status: "stable",
      icon: "wrench",
      summary: "One page that shows what's installed, the SYNC version and free space, with live on/off toggles.",
      description: [
        "A \"Mods\" page in Custom Settings that lists your SYNC version, memory, free space, each installed mod and the background helpers, and flags anything that looks partly installed or changed.",
        "Mods that support it get an on/off toggle right on their row. Other mod developers can register their own mods and get a toggle too; see the developer guide."
      ],
      features: [
        "Status of every mod at a glance",
        "Live on/off toggles",
        "Third-party registration (mods.d)",
        "Built-in self-test"
      ],
      requires: ["custom-settings"],
      notes: ["Install Mod Manager before the Mods button, so the button gets its on/off switch."],
      images: [{ src: "images/mod-manager-list.jpg", caption: "Every mod's status, with on/off switches" }, { src: "images/mod-manager-system.jpg", caption: "SYNC version, memory and free space" }],
      tagPrefix: "mod-manager-v",
      asset: "\\.zip$"
    },
    {
      id: "menubar-mods",
      name: "Mods button",
      category: "sync",
      status: "stable",
      icon: "menu",
      summary: "A \"Mods\" button on the bottom menu bar between Media and Settings.",
      description: [
        "Short press opens the Custom Settings grid. Long press jumps straight to Gauge Dash. The button lights up while Custom Settings is open and can be turned off in Mod Manager."
      ],
      features: [
        "Short press: Custom Settings",
        "Long press: Gauge Dash",
        "Wrench icon matching Ford's style, day and night"
      ],
      requires: ["custom-settings", "mod-manager"],
      needsBox: "partial",
      boxNote: "The short press works on its own. The long press opens Gauge Dash, which needs the Gauges mod and the ST Gauge Box to show any readings.",
      notes: [],
      images: [{ src: "images/custom-settings-grid.jpg", caption: "The Mods button (bottom bar, highlighted) opens Custom Settings" }],
      tagPrefix: "menubar-mods-v",
      asset: "\\.zip$"
    },
    {
      id: "custom-settings",
      name: "Custom Settings (portrait)",
      category: "sync",
      status: "stable",
      icon: "grid",
      summary: "Adds a Custom Settings tile to the 10\" portrait Settings screen. The other mods' pages live here.",
      description: [
        "Adds a Custom Settings tile to the Connectivity tab and opens its pages full screen with a working back arrow. Pages from SyncDB mods such as Developer Settings show up here too.",
        "Install this first."
      ],
      features: [
        "Custom Settings tile on the 10P layout",
        "Working title-bar back arrow",
        "Compatible with SyncDB Custom Settings pages"
      ],
      requires: [],
      notes: [],
      images: [{ src: "images/custom-settings-tile.jpg", caption: "The Custom Settings tile in Settings, Connectivity" }, { src: "images/custom-settings-grid.jpg", caption: "Custom Settings with the mod pages" }],
      tagPrefix: "custom-settings-v",
      asset: "\\.zip$"
    },
    {
      id: "gauge-box",
      name: "ST Gauge Box",
      category: "box",
      status: "beta",
      icon: "chip",
      summary: "ESP32 box that reads the PCM over CAN and a flex-fuel sensor, and feeds SYNC over Wi-Fi.",
      description: [
        "A small ESP32-CAN-X2 box that plugs into the OBD2 port through a splitter. It reads boost and temperatures from the PCM and ethanol content and fuel temperature from a Continental flex-fuel sensor, then serves them to SYNC over its own 2.4 GHz access point. No subscription, no phone app.",
        "The download has the firmware, the wiring diagram, the parts list and the 3D-printed enclosure. Monitoring only: it reads data and does not change your tune."
      ],
      features: [
        "Boost, ethanol %, fuel temp, trans, coolant, oil, IAT2, battery",
        "Flex-fuel sensor input (ethanol and fuel temperature)",
        "Own Wi-Fi access point for SYNC, with a status web page",
        "Printable enclosure (STL)",
        "Open source: firmware and board under GPL-3.0"
      ],
      requires: [],
      notes: [
        "Known issue, being worked on: after a cold start (truck parked overnight), SYNC sometimes takes several minutes to reconnect to the box's Wi-Fi, so the gauges don't appear. Workaround: while stopped, open Settings > Wi-Fi > View Available Networks; SYNC connects within a few seconds. A fix is in testing.",
        "Unplug the box before any FORScan module programming; it transmits on the CAN bus.",
        "Relieve fuel pressure before opening fuel-line quick disconnects.",
        "Twist the CAN High and Low wires together for the run to the box."
      ],
      parts: [
        "ESP32-CAN-X2 board",
        "Continental flex-fuel sensor + hose kit",
        "Flex sensor pigtail",
        "OBD2 splitter and 16-pin pigtail",
        "Flex input board (order online for a few dollars) or perfboard",
        "3D-printed enclosure"
      ],
      images: [{ src: "images/gauge-box-build.jpg", caption: "ESP32-CAN-X2 with the flex input perfboard, and an earlier version of the printed enclosure" }],
      // Documentation links. A path is read as a file in the GitHub repo;
      // a full https:// URL is used as is. The first one is the main button.
      docs: [
        { label: "Build guide", link: "docs/gauge-box/README.md" },
        { label: "Wiring diagram", link: "docs/gauge-box/wiring.md" },
        { label: "Flashing the firmware", link: "docs/gauge-box/firmware.md" },
        { label: "Enclosure (STL)", link: "docs/gauge-box/enclosure.md" },
        { label: "Flex input board (order a PCB)", link: "hardware/flex-input-pcb/README.md" },
        { label: "Firmware source (GPL-3.0)", link: "firmware/gauge-box" }
      ],
      tagPrefix: "gauge-box-v",
      asset: "\\.zip$"
    },
    {
      id: "toolkit",
      name: "Backup & Restore sticks",
      category: "tools",
      status: "stable",
      icon: "shield",
      summary: "Read-only backup of your mod settings, a matching restore stick, and an SSH key installer.",
      description: [
        "The backup stick copies your mod settings, factory backups and installed mod files (with hashes) to the USB so you can keep them off the truck. The restore stick puts settings back after a SYNC reflash or reset without touching system files. The SSH key stick adds a public key to SYNC's authorized_keys."
      ],
      features: [
        "Backup: read-only, writes a hashes.txt",
        "Restore: MISSING or ALL mode, verifies every file",
        "Add SSH key: append-only, rejects private keys"
      ],
      requires: [],
      notes: [],
      images: [],
      noImages: true,   // no screenshots for this one: hides the gallery and its placeholders
      tagPrefix: "toolkit-v",
      asset: "toolkit.*\\.zip$"
    }
  ],

  developer: {
    blurb: "Building your own SYNC 3 mod? The Mod Manager toggle contract lets your mod show its status and get a live on/off switch with a few lines in your installer.",
    link: "docs/mod-manager-toggle.md"
  }
};
