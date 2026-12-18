# Mod sources

The source for every SYNC 3 USB stick. Built stick zips are attached to [Releases](https://github.com/crlong02/st-sync-mods/releases); you only need this folder to change a mod.

| Folder | Stick | Version |
|---|---|---|
| `custom-settings/` | custom-settings-10p | v3.1 |
| `mod-manager/` | mod-manager-10p | v7.1.1 |
| `statusbar-icons/` | statusbar-icons-10p | v1.8.1 |
| `gauges/` | gauges-10p | v0.17.1 |
| `menubar-mods/` | menubar-mods-10p (Mods button) | v1.4.2 (Android Auto return test) |
| `backup-mods/`, `restore-mods/` | toolkit | backup v3, restore v2.10 |

Install order on a fresh truck: **Custom Settings → Mod Manager → Status Bar Icons and/or Gauges → Mods button**. (Install Mod Manager before the Mods button, or the button's on/off switch won't show in Mod Manager.)

## No Ford files
These sticks carry **no Ford files**. Where a mod changes one of Ford's screen files, the stick carries a *change list* (`*.chg`) with only the mod's own lines. On SYNC the installer:

1. checks the file is exactly Ford's stock version (SHA-256),
2. keeps a factory backup in `/fs/rwdata`,
3. rebuilds the modded file from that backup plus the change list, in RAM,
4. checks the result against the expected SHA-256, and only then writes it.

Uninstall puts the factory backup back. A file changed by anything else is never touched.

### Change list format
```
CHG1 <stock sha256> <modded sha256>
K <n>   keep the next n stock lines
S <n>   skip (drop) the next n stock lines
A <n>   add the next n lines of this file
E       end (result ends with a newline)   or   Z   end (no final newline)
```
Lines are copied byte for byte (Ford's files use CRLF; the CRs are kept). The applier (`lib/chg.sh`) uses only shell builtins, so it runs on SYNC's ksh.

## Shared clock file
Gauges and Status Bar Icons both change Ford's status-bar clock file (`StatusbarCenterContent.qml`). It's one shared file, the same version on both sticks: installing either mod installs it, the second leaves it alone, and uninstalling restores Ford's file only when the other mod is gone.

## Building
```
python3 tools/build.py        # makes build/<stick>/ and build/<stick>.zip
```
`build.py` inlines `lib/chg.sh` into each `install.sh` (`@CHGLIB@`) and fills in each change list's SHA-256 (`@SHA:…@`).

To make a change list after editing a Ford file on your own truck:
```
python3 tools/make_chg.py <stock file> <your modded file> <out.chg>
```
Then update the mod's hashes in its `install.sh` and in `common/status.sh` (Mod Manager), and copy `common/status.sh` into every stick that ships it.

## Testing without a truck
`sim/` runs the installers against a fake `/fs` tree under `ksh` or `mksh`:
```
python3 tools/build.py
BK=/path/to/mod-backup SH=ksh bash sim/scenarios.sh
BK=/path/to/mod-backup SH=ksh bash sim/backup-restore.sh
```
`BK` is a `mod-backup` folder made by the backup-mods v2 stick on your own truck; it supplies the stock Ford files, which aren't in this repo.

**Always test under ksh** (`apt install ksh mksh`): SYNC's `/bin/sh` reads `|` inside `${var%%pattern}` as "or", which bash and dash don't, and QNX `grep` has no `\|`.

## Writing your own mod
See [docs/mod-manager-toggle.md](../docs/mod-manager-toggle.md) to give your mod a row and an on/off switch in Mod Manager.

## License
MIT, like the rest of the SYNC mods (see the repo's [LICENSE](../LICENSE)).
