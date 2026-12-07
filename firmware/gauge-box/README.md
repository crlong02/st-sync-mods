# ST Gauge Box firmware

Firmware for the Autosport Labs ESP32-CAN-X2 that reads the Explorer ST's PCM over CAN and a Continental flex-fuel sensor, and serves the readings to SYNC over Wi-Fi.

Current version: **v0.7.5** (`st_gauge/st_gauge.ino`). The version history is at the top of the file.

## Building
1. Install the Arduino IDE and the ESP32 board package. Board: **AutosportLabs ESP32-CAN-X2**, with *USB CDC On Boot: Enabled*.
2. In `st_gauge/`, copy `secrets.example.h` to `secrets.h` and set your own Wi-Fi password. `secrets.h` is ignored by git, so it never gets published.
3. Open `st_gauge/st_gauge.ino`, connect the board by USB-C and upload.

The box makes its own Wi-Fi network, `STGauge`, at 192.168.4.1. Join it from SYNC once with your password.

Source zips are attached to the `gauge-box-v*` [releases](https://github.com/crlong02/st-sync-mods/releases?q=gauge-box-v) (no prebuilt binaries: the Wi-Fi password is compiled in). Flashing steps: [docs/gauge-box/firmware.md](../../docs/gauge-box/firmware.md).

## License
GPL-3.0. See [LICENSE](LICENSE). You can build, change and sell boxes using this firmware, as long as you share your changes under the same license.
