# ST Gauge Box: build guide

The ST Gauge Box is a small ESP32 board that sits behind the lower dash. It reads boost and temperatures from the PCM over the OBD2 port's CAN bus, reads ethanol content and fuel temperature from a Continental flex-fuel sensor, and serves the readings to SYNC over its own 2.4 GHz Wi-Fi network. The [Gauges](../../README.md) mod on SYNC shows them.

**It only reads data. It doesn't change your tune.**

Firmware and board are open source under GPL-3.0: build your own, change it, or build them for friends.

> **Status: beta.** Built and running on one 2021 Explorer ST. Expect rough edges and please report what you find.

## Safety first
- **Pull the box's fuse and unplug its leg of the OBD splitter before any FORScan programming** (As-Built changes, PCM flash, tuning). The box transmits on the CAN bus.
- Don't run FORScan logging while the box is polling. Pull its fuse first.
- **Relieve fuel pressure** before opening fuel-line quick disconnects, and keep rags under the joint. Expect a few ounces of fuel.
- Work on a cold truck with the negative battery terminal disconnected for the fuel-line part.
- Never connect the board to the truck while it runs the factory demo firmware. The demo transmits test frames.

## What you need

### Electronics
| Part | Notes |
|---|---|
| Autosport Labs ESP32-CAN-X2 (Rev D) | Solder the headers; **cut the CAN1 termination trace (TERM1)** |
| Continental flex-fuel sensor + hose kit | Kit made for the Explorer ST (bracket bolts into the heater-hose bracket hole) |
| Flex sensor pigtail (GT150 3-pin) | Colours vary between pigtails; see [wiring](wiring.md) |
| OBD2 male 16-pin open pigtail | About 12–18 in of run plus a service loop |
| OBD2 Y-splitter | Box on one leg, FORScan on the other |
| Add-a-circuit fuse tap + 1 A fuse | Feeds the box and sensor only when the truck is on |
| [Flex input board](../../hardware/flex-input-pcb) + 1 kΩ, 4.7 kΩ resistors and a 1N4729A (3.6 V) zener | Order the board from any PCB maker for a few dollars, or build the circuit on perfboard |
| Heat shrink, Tesa tape, M3 heat-set inserts and M3 × 6–8 mm screws | |

### Tools
3/8" fuel-line disconnect tool, soldering iron, multimeter, 3D printer (or a small project box), USB-C cable.

## Steps
1. **Install the flex-fuel sensor.** Follow the sensor kit's instructions. Plug in the sensor pigtail before buttoning up; reach behind the cowl is tight. Prime by cycling the key several times without starting and check for leaks.
2. **Run the sensor wires** through the firewall. The hood-release cable grommet on the driver side works. Don't drill blind.
3. **Build the flex input board.** Order the [flex input PCB](../../hardware/flex-input-pcb) and solder the three parts, or build the same circuit on perfboard. See [wiring](wiring.md).
4. **Prepare the board:** solder headers, cut TERM1, and check for bridges with a meter.
5. **Flash the firmware.** See [firmware](firmware.md).
6. **Bench test:** jumper the circuit's input to the test-signal pin. You should read E50 at 100 Hz on the box's web page.
7. **Wire it into the truck:** fuse tap, ground, CAN, sensor. See [wiring](wiring.md).
8. **Print the enclosure** and close it up. See [enclosure](enclosure.md).
9. **Connect SYNC to the box's Wi-Fi network**, install the Gauges mod, and set its source to the box on the Gauges page.

## First checks
- Phone on the box's Wi-Fi: open the status page and confirm CAN shows frames and the flex sensor shows `live`.
- A known fill (pump E85 vs. regular) is a good first check of the ethanol reading.
- SYNC can take a couple of minutes after start-up to join the box's network. The gauges appear once it does.

## Getting help
Open an [issue](https://github.com/crlong02/st-sync-mods/issues) with a photo of your wiring and the box's status page.
