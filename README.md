# ST SYNC Mods

Free SYNC 3 mods and a flex-fuel gauge box for the 2020+ Ford Explorer ST with the 10.1" portrait screen.

**Website:** https://crlong02.github.io/st-sync-mods/
**Downloads:** [Releases](https://github.com/crlong02/st-sync-mods/releases)

| | |
|---|---|
| Vehicle | 2020+ Ford Explorer ST |
| Screen | 10.1" portrait (10P) |
| SYNC | SYNC 3.4, build 26057 |
| Needs | FMods jailbreak |

## What's here

| Mod | What it does | Needs the gauge box |
|---|---|---|
| Custom Settings (portrait) | Adds a Custom Settings tile to Settings. Install this first. | No |
| Mod Manager | Status of every mod, SYNC version, free space, live on/off toggles | No |
| Status Bar Icons | Hide status-bar icons, optionally only during CarPlay / Android Auto | No |
| Gauges + Gauge Dash | Boost, ethanol and temperatures in the status bar, plus a full-screen dial dashboard | **Yes** |
| Mods button | "Mods" button on the bottom menu bar | Long press only |
| Backup & Restore sticks | Back up and restore your mod settings | No |
| [ST Gauge Box](docs/gauge-box/README.md) | ESP32 box that reads the PCM and a flex-fuel sensor and feeds SYNC over Wi-Fi | — |

## Installing
Install order: **Custom Settings → Mod Manager → Status Bar Icons and/or Gauges → Mods button.**

Every SYNC mod installs from a USB stick. See the [install guide on the website](https://crlong02.github.io/st-sync-mods/#/install).

Each installer checks every file it touches against known hashes, keeps a factory backup, and refuses to change anything it doesn't recognise. The sticks carry no Ford files: where a mod changes one of Ford's screen files, the stick holds only the mod's own changes and rebuilds the file on the truck (see [mods/](mods/)). To uninstall, change `SyncMyMod/action.txt` to `UNINSTALL` and run the stick again.

## Support
Report problems in [Issues](https://github.com/crlong02/st-sync-mods/issues) and attach the install log the stick saves.

Everything is free. If it saved you time, you can [tip on Ko-fi](https://ko-fi.com/J3J7K5HF).

## For mod developers
Want your own mod to show up in Mod Manager with an on/off switch? See [docs/mod-manager-toggle.md](docs/mod-manager-toggle.md).

## Credits
These mods run on the [FMods](https://www.fmods.net/) SYNC 3 jailbreak, Daemon and FMods Tools, and follow its installer conventions. The Mods button builds on FMods' 10" portrait (10P) work. Huge thanks to the FMods team, and to the SyncDB developers.

No FMods or Ford files are included here: each stick carries only its own changes and applies them to the files already on your SYNC. FMods content is free, and so is everything in this repo. Not affiliated with FMods.

## Disclaimer
Not affiliated with or endorsed by Ford Motor Company. These mods change your vehicle's infotainment software and the gauge box connects to the vehicle's CAN bus. Use at your own risk. A dealer SYNC update or recall reflash may replace modified files.

## License
- **Gauge box firmware and the flex input board** ([hardware/flex-input-pcb](hardware/flex-input-pcb)): [GPL-3.0](hardware/flex-input-pcb/LICENSE). Build, change or sell boxes, as long as you share your changes under the same license. The firmware is temporarily unpublished while a Wi-Fi stability issue is fixed.
- **SYNC mods and the website:** [MIT](LICENSE).
- **Documentation and images:** [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/).
