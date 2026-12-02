# ST Gauge Box: firmware

[← Build guide](README.md)

> **Never connect the board to the truck with the factory demo firmware.** It transmits CAN test frames.

Open source under [GPL-3.0](../../firmware/gauge-box/LICENSE). Source: [firmware/gauge-box](../../firmware/gauge-box).

## Download
Get the latest `gauge-box` release from [Releases](https://github.com/crlong02/st-sync-mods/releases?q=gauge-box-v). It contains the firmware binary for the ESP32-CAN-X2.

## Flashing
_To be written: browser flasher or esptool steps._

Until then: connect the board by USB-C, hold BOOT, tap RESET, release BOOT, then flash the binary at the address given in the release notes with [esptool](https://docs.espressif.com/projects/esptool/).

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
