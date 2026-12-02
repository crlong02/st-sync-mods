menubar-mods-10p v1.3.1 - "Mods" button on the 10" portrait bottom menu bar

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
It upgrades v1, v1.1 and v1.2 in place.

Install:
1. Empty FAT32 stick. Copy DONTINDX.MSA and the SyncMyMod folder to its root.
2. Truck on, SYNC fully booted. Plug in. Wait for "INSTALL complete."
3. Pull the USB. SYNC restarts (first boot after a screen-file change is slow).

Uninstall: change SyncMyMod/menubar-mods-10p/action.txt to UNINSTALL and run the
stick again. If the bottom bar ever fails to appear, the stick still runs: use
UNINSTALL to put the FMods version back.
The log is saved to the stick as menubar-mods-10p.log.
