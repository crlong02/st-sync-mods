mod-manager-10p v6.7 - Mod Manager page for the 10" portrait SYNC 3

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
