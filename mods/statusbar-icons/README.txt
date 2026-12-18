statusbar-icons-10p v1.8.1 - Status Bar Icons for the 10" portrait SYNC 3

v1.8.1: clock file = Gauges v0.17.1 (Wi-Fi join fix). Mod Manager status v7.1.1.

v1.8: clock file = Gauges v0.17 (lag meter, quiet after screen changes, one timer). Mod Manager status v7.1.

v1.7.8: clock file = Gauges v0.16.1 (prefer gauge box Wi-Fi on by default). Mod Manager status v7.0.3.

v1.7.7: clock file = Gauges v0.16 (prefer gauge box Wi-Fi). Mod Manager status v7.0.2.

v1.7.6: clock file = Gauges v0.15.4 (network search left to finish). Mod Manager status v6.11.

v1.7.5: clock file = Gauges v0.15.2 (network search after a cold start when
SYNC hasn't scanned). Updates Mod Manager to status v6.9.

v1.7.4: clock file = Gauges v0.15.1 (the Wi-Fi off/on step that could leave
SYNC's Wi-Fi switched off is removed). Updates Mod Manager to status v6.8.

v1.7.3: clock file = Gauges v0.15 (Wi-Fi wake-up after a cold start; gauge
readout goes back to the large font when it fits). Updates Mod Manager to
status v6.6.

v1.7.2: same mod as v1.7.1. The stick carries no Ford files, only this mod's
changes, and builds each file from the stock copy on SYNC. The clock file is
shared with the Gauges mod. Updates Mod Manager to status v6.5.

Adds a "Status Bar Icons" page to Custom Settings with show/hide switches for:
  Location, Wi-Fi, 911 Assist, Phone signal, Phone battery, Wireless charging,
  Clock, Outside temperature, Gauges,
  Driver set temperature, Driver seat heat/cool, Heated steering wheel,
  Passenger set temperature, Passenger seat heat/cool
911 is hidden by default; everything else starts shown.
Changes take effect within about 3 seconds, with no restart.
Mod Manager v4 can switch the whole mod off (every icon shows) and back on.
v1.5 upgrades v1-v1.4.1 in place. New in v1.5: the five climate switches
(one more Ford file: hmihome/components/+10inchP/TemperatureHeatedSeat.qml,
shared by the driver and passenger side). Seat and wheel icons only ever show
away from the Home screen; that is Ford's behaviour.

v1.7.1: the gauges keep their last readings through short data dropouts (up to
5 s) instead of disappearing on the first slow reply. Mod Manager status.sh -> v6.4.

v1.7: new switch "Wireless charging" (hides Ford's wireless-charging icon at the
left of the status bar; SiriusXM weather alerts in that spot still show). One
more Ford file: hmitravellink/+10inchP/StatusBarAlert.qml (factory backup kept).
The clock file goes to gauges v0.13: the gauges now also keep clear of icons
left of the clock, so they no longer run over the wireless-charging icon.
Mod Manager's status script goes to v6.3 (knows gauges v0.13).

v1.6: new switch "Only during CarPlay / AA" at the top of the page: when on,
the icons you switch off are hidden only while CarPlay or Android Auto fills
the screen. Also updates the clock file (gauges v0.12, same gauges plus this)
and Mod Manager's status script to v6.2.
v1.5.3: tile icon fixed (adds the _active image Ford draws). v1.5.2: own tile icon. v1.5.1: the tile is now called "Status Bar",
because "Status Bar Icons" did not fit the tile.

Install
1. MBR stick, FAT32 or FAT16. Copy SyncMyMod and DONTINDX.MSA to the root.
2. SYNC fully booted, plug in, wait for "INSTALL complete", remove the USB.
   SYNC restarts. The log is saved to the stick as statusbar-icons-10p.log.

Needs custom-settings-10p. Also upgrades the gauges status bar file from
older versions to v0.10 if needed (v0.10 is already on the truck). Use the gauges v0.10
stick from now on; older gauges sticks will refuse the newer file.

Uninstall: change SyncMyMod/statusbar-icons-10p/action.txt to UNINSTALL and
run the stick again. Ford's files go back to stock. If the gauges mod is
installed, its file stays at v0.10.
