menubar-mods-10p v1.5 - "Mods" button on the 10" portrait bottom menu bar

v1.5: opens the new Mods hub (tabs: Installed, Gauges, Dash, Status Bar, System, FMods)
when Mod Manager v7 is installed; the Settings "Custom Settings" tile opens it too.
Without Mod Manager v7 it opens FMods' Custom Settings list as before.

v1.4.3: tapping Mods while on a Settings sub-page (e.g. the Wi-Fi list) did nothing; it
now goes back to the Settings grid first, then opens Custom Settings.

v1.4.2: the Android Auto return log (aa-debug.txt) keeps its last 30 lines
across restarts, with dates, so taps from an earlier drive are still there
when you run the backup stick.

v1.4.1: same mod as v1.4. If the backup of the original menu bar file was
wiped (as in the Dec 11 settings loss) and v1.3 is installed, it rebuilds the
backup from v1.3 and checks it before installing.

v1.4 (TEST BUILD): Android Auto return test. Tapping the Android Auto button from a
Ford screen (Media, Mods, Settings) makes SYNC open Android Auto's app launcher
instead of the screen you left. Long press the Android Auto button to pick how a
tap goes back; a message shows the choice and it is remembered:
  0 = Ford's normal way (launcher) - the default, nothing changes until you pick
  1 = back route: returns the way the title-bar back button does; only when
      Android Auto was the screen you just left
  2 = Android Auto domain: asks SYNC for the Android Auto screen directly
Tapping it while you're already in Android Auto still opens the launcher.
If 1 or 2 doesn't switch screens within about a second, the normal way runs.
Each tap is logged to /fs/rwdata/menubar-mods-10p/aa-debug.txt (the backup-mods
stick copies that folder). With 2, the Android Auto button may not light up.
Turning the Mods button off in Mod Manager also turns this off.

v1.3.1: same mod as v1.3. The stick carries no Ford files, only this mod's
changes, and builds the menu bar file from the original on SYNC. Requires the
FMods video mod's "Media" version of the menu bar (as v1.3 did).

Adds a Mods button (wrench icon) between Media and Settings:
  short press  -> opens Custom Settings (the grid with Gauges, Status Bar, Mods...)
  long press   -> opens Gauge Dash full screen (from Home / Android Auto it
                  switches to Settings first: Gauge Dash never opens over a
                  see-through screen, so it can't cover the camera)
The button lights up while Custom Settings is open. Mod Manager shows a
"Mods menu button" row with an on/off switch: off hides the button and puts
the bar back to Ford's layout within 3 seconds, no restart. Pressing Settings while
Custom Settings is open goes back to the Settings grid.

Changes one Ford file: imports/Hmi/Ford/+10inchP/MenuBar.qml. It is built on the
FMods video-mod version of that file (the one that says "Media") and refuses any
other version. Backup: /fs/rwdata/menubar-mods-10p/before-MenuBar.qml, plus a
verified copy on this stick.

v1.2 fixes the missing wrench icon and long press on the Home screen.
v1.3: long press on Home (with or without Android Auto), the Navigation map or any other
see-through screen switches to Settings first, then opens Gauge Dash.
It upgrades v1, v1.1, v1.2 and v1.3 in place.

Install:
1. Empty FAT32 stick. Copy DONTINDX.MSA and the SyncMyMod folder to its root.
2. Truck on, SYNC fully booted. Plug in. Wait for "INSTALL complete."
3. Pull the USB. SYNC restarts (first boot after a screen-file change is slow).

Uninstall: change SyncMyMod/menubar-mods-10p/action.txt to UNINSTALL and run the
stick again. If the bottom bar ever fails to appear, the stick still runs: use
UNINSTALL to put the FMods version back.
The log is saved to the stick as menubar-mods-10p.log.
