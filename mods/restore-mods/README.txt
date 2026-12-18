restore-mods v2.10

v2.10: also puts back Mod Manager status script v7.1.1.

v2.9: also puts back Mod Manager status script v7.1.

v2.8: also puts back Mod Manager status script v7.0.3.

v2.7: also puts back Mod Manager status script v7.0.2.
v2.6: also puts back Mod Manager status script v7.0.
v2.5: also puts back Mod Manager status script v6.11.
v2.4: also puts back Mod Manager status script v6.10.
v2.3: also puts back Mod Manager status script v6.9.
v2.2: the progress bar moves folder by folder; puts back Mod Manager status
scripts v6.7 and v6.8 too.
v2.1: also puts back Mod Manager status script v6.6.
v2: knows the Mods button and wireless-charging backups, and Mod Manager
status scripts up to v6.5.

Puts your mod settings and the factory backups of Ford's files back on the
truck from a backup made by the backup-mods stick. It writes only to
/fs/rwdata. It never touches Ford's files or the mods themselves and never
restarts SYNC. If the mods are gone (SYNC update or reflash), reinstall them
with their own sticks first, then run this to get your settings back.

1. MBR stick, FAT32 or FAT16. Copy SyncMyMod to the root.
2. Copy your saved mod-backup folder to the root of the same stick.
3. Choose the mode in SyncMyMod/restore-mode.txt:
     MISSING  (default) only put back files that are missing on the truck
     ALL      also overwrite settings that exist (factory backups are never
              overwritten if the truck already has a valid one)
4. SYNC fully booted, plug in. Wait for "Done", then remove the USB.
   restore-report.txt on the stick lists what was restored, kept or skipped.

Safety: a factory backup is restored only if it is byte-for-byte a known
stock Ford file; anything that doesn't match the backup's hash list is skipped.
