backup-mods v3 (read-only)

v3: shows the FMods progress screen while it runs (it didn't before), and
restarts SYNC when you remove the USB, like the other sticks. Still changes
nothing on SYNC.

v2: also backs up the Mods button and the wireless-charging icon file.

Copies your mod settings, the factory backups of the Ford files the mods
replace, and the installed mod files to this stick (folder mod-backup),
with a hash list. Changes nothing on SYNC.

1. MBR stick, FAT32 or FAT16. Copy SyncMyMod to the root.
2. SYNC fully booted (about 2 minutes), plug in. Takes under a minute.
   Wait for "Finished", then remove the USB; SYNC restarts.
3. Copy the mod-backup folder to your PC/NAS and keep it.
   Run it again after installing new mod versions.
