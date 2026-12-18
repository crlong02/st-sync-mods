mod-manager-10p v7.1.1 - Mod Manager page and Mods hub for the 10" portrait SYNC 3

v7.1.1: status script knows Gauges v0.17.1 / Status Bar Icons v1.8.1.

v7.1: page and hub colors follow the theme accent. Status script knows Gauges v0.17 / Status Bar Icons v1.8.

v7.0.3: status script knows Gauges v0.16.1 / Status Bar Icons v1.7.8.

v7.0.2: status script knows Gauges v0.16 / Status Bar Icons v1.7.7.

v7.0.1: the hub's tabs sit right under the title (no empty band); System names the
ModSync overlay image instead of calling it a second FMods overlay.

v7.0: adds the Mods hub (ModsHub.qml), a tabbed page: Installed (your mods as cards
with on/off and Open), Gauges, Dash, Status Bar, System (SYNC, storage, helpers, gauge
box and tune) and FMods (the other Custom Settings pages). Needs the Mods button v1.5 to
open it from the menu bar. Status script v7.0.

v6.12: status script v6.11, knows Gauges v0.15.4 / Status Bar Icons v1.7.6.

v6.11: status script v6.10, knows Gauges v0.15.3.

v6.10: status script v6.9, knows Gauges v0.15.2 / Status Bar Icons v1.7.5.

v6.9: status script v6.8. Every mod we wrote shows its version, like Gauges:
Custom Settings tile (v3.1), Status Bar Icons (v1.7.4 etc.), Mods menu button
(v1.4.2 etc., read from its menu bar file), Camera button. A System row shows
the Mod Manager version. Mods that register for a toggle can add an optional
version= line to their .conf ("Installed (<version>)"). Knows Gauges v0.15.1;
v0.15 shows in yellow as needing the update. (v6.8 was the same without
v0.15.1; status 6.7.)

v6.7: status script v6.6. Knows Gauges v0.15. (Gauges v0.15 and Status Bar
Icons v1.7.3 update the script themselves; this stick is for reinstalling.)

v6.6: status script v6.5. Knows Gauges v0.14, and shows Gauges as installed
only when the Gauges page is there (the clock file is shared with Status Bar
Icons).

New in v6
- Other developers' mods can register for a toggle (see the developer guide):
  /fs/rwdata/modmanager/mods.d/<id>.conf. Bad registrations are flagged.
- On/off toggles sit on the Gauges and Status Bar Icons rows in the Mods list:
  without uninstalling. A switch appears only for mods that are installed.
  Install and uninstall are still done from each mod's USB stick.
- Status list now shows Gauges (with version) and Status Bar Icons, and
  says "switched off" when a mod is switched off.
- Fix: Custom Settings tile v3 no longer shows "Changed by something else".
- Fix: the installer screen reaches 100% on "Already installed".

Install: copy SyncMyMod and DONTINDX.MSA to an MBR FAT32/FAT16 stick, plug
in with SYNC booted, wait for "INSTALL complete", remove the USB.
Upgrades v1-v5 in place. Uninstall: set mod-manager-10p/action.txt to UNINSTALL.

v6.1 (2026-11-20): status.sh only - recognises gauges v0.11. The gauges v0.11 stick
already updates status.sh from v6, so you only need this stick to reinstall Mod Manager.
v6.2 (2026-11-21): page only - the Custom Settings tile is now "Mods" with a gear
icon ("Mod Manager" did not fit the tile).
v6.3 (2026-11-22): own wrench icon for the "Mods" tile (6 small new PNG files in
Ford's icon folder; uninstall removes them).
v6.4 (2026-11-23): adds the _active/_activepressed icon files; the tile draws the "_active" state, so v6.3's icon showed blank.
v6.5 (2026-11-23): status script 6.2 (shows gauges v0.12). Status Bar Icons v1.6 and gauges v0.12 already update it, so this stick is only for reinstalling.
