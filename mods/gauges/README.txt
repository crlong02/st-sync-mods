gauges-10p v0.14 - Gauges for the 10" portrait SYNC 3

v0.14: the clock file is now the same one Status Bar Icons v1.7.1 installs
(gauges keep clear of icons left of the clock; readings ride out data dropouts
of up to 5 s). It is shared with Status Bar Icons: install either mod and you
get it; uninstalling Gauges leaves it in place while Status Bar Icons is
installed. The stick carries no Ford files, only this mod's changes, and builds
the clock file from the stock copy on SYNC. Updates Mod Manager to status v6.5.

Needs the ST Gauge Box for readings.

v0.12: the clock and outside temperature follow Status Bar Icons' new
"Only during CarPlay / AA" switch. Status Bar Icons v1.6 installs this same
clock file, so you only need this stick to reinstall gauges.

v0.11.3: full-screen Gauge Dash now hides while the reverse camera, a popup or
a 911 screen is up and comes back full screen afterwards (gives up after 5
minutes hidden). New tile icons: dial for Gauge Dash, gear for Gauges.

v0.11.2 SAFETY FIX: full-screen Gauge Dash closes itself (and will not open)
while the reverse camera, any Ford popup (calls, warnings) or a 911 screen is
up. v0.11.1 could stay drawn over the camera - replace it with this.

New in v0.11.1: opening Gauge Dash from Custom Settings goes straight to
full screen (status bar kept, dials fill the rest). Close returns to the
smaller in-page view; its "Full screen" button reopens it. Only the
GaugeDash.qml page changes; Mod Manager still says "Installed (v0.11)".


New in v0.11: Gauge Dash - round dials, full page.
- Open it by tapping the gauge readout in the status bar, or from
  Custom Settings > Gauge Dash.
- Choose which dials show and their order on the Gauges page
  (section "Gauge Dash"). All eight show until you change it.
- Dials show warning zones (when warning colours are on) and an orange
  peak marker for this drive (lowest voltage for the battery).
- Opened from the status bar, it closes with its Close button or
  whenever SYNC switches screens.

Upgrades v0.3-v0.10 in place and keeps your settings. Also updates
Mod Manager's status script from v6 to v6.1 so it shows "Installed (v0.11)".

Install
1. MBR stick, FAT32. Copy SyncMyMod and DONTINDX.MSA to the root.
2. SYNC fully booted, plug in, wait for "INSTALL complete", remove the USB.
   SYNC restarts. The log is saved to the stick as gauge-statusbar-10p.log.

Needs custom-settings-10p. Install Status Bar Icons v1.5 before or after;
either order works.

Uninstall: change SyncMyMod/gauge-statusbar-10p/action.txt to UNINSTALL and
run the stick again.
