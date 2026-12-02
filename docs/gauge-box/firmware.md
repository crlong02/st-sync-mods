# ST Gauge Box: firmware

[← Build guide](README.md)

> **Never connect the board to the truck with the factory demo firmware.** It transmits CAN test frames.

> **Temporarily unpublished.** We're fixing a Wi-Fi issue where SYNC drops off the box after start-up. The firmware will be back here once it's stable. Watch the repo or check back.

Open source under GPL-3.0.

## Build and flash
The firmware is built from source so your Wi-Fi password is your own (it's compiled in, so there's no shared prebuilt binary).

1. Install the [Arduino IDE](https://www.arduino.cc/en/software) and the ESP32 board package.
2. Board: **AutosportLabs ESP32-CAN-X2**, with *USB CDC On Boot: Enabled*.
3. Get the source from the latest `gauge-box` [release](https://github.com/crlong02/st-sync-mods/releases?q=gauge-box-v) once it's republished.
4. In `st_gauge/`, copy `secrets.example.h` to `secrets.h` and set your own Wi-Fi password (8+ characters).
5. Open `st_gauge/st_gauge.ino`, connect the board by USB-C and click Upload. If the port doesn't show up, hold BOOT, tap RESET, release BOOT and try again.

## After flashing
1. The box starts its own Wi-Fi network. Join it from your phone and open the status page.
2. On the bench (no truck), "PCM not answering" and climbing CAN error counts are normal.
3. With the flex input jumpered to the test pin, the page should show E50 at 100 Hz.

## Status page fields
| Field | Meaning |
|---|---|
| Boost, temps, battery | Live PCM readings |
| Ethanol / Fuel | Flex sensor: ethanol % from frequency, fuel temperature from pulse width. `live:false` means no sensor signal |
| CAN | Frames received, errors, timeouts |
| Link | SYNC requests, how long ago SYNC last asked, slow replies |
| Wi-Fi | Connected devices and recent joins and drops |

## Talking to SYNC
SYNC's Gauges mod (with its source set to the box) asks for `/data.json?sel=<readings>` about twice a second and only the readings you picked are polled.
