# ST Gauge Box: wiring

[← Build guide](README.md)

**Go by function, not by wire colour.** Pigtail colours don't follow convention. On our build the X1 pigtail's *black* wire is +12 V and its *red* is CAN High, and the flex sensor pigtail's *red* wire is the signal. Check every wire with a meter.

## Overview

```
 Cabin fuse panel (switched spare slot) ── fuse tap, 1 A ──┬── X1 +12 V
                                                           └── sensor Vcc
 OBD pins 4 + 5 (ground) ──────────────────────────────────┬── X1 GND
                                                           └── sensor GND (middle pin)
 OBD pin 6  (CAN High) ── twisted pair ──── X1 CAN1H
 OBD pin 14 (CAN Low)  ──────────────────── X1 CAN1L
 Sensor Vout ── flex input circuit ── GPIO47 (SV1-9)
```

OBD pin 16 (always-on 12 V) is **not** used, so the box draws nothing with the truck off.

## Power: switched fuse tap
- Use a spare, switched slot in the cabin fuse panel (under the dash, left of the steering column). Meter it: 0 V with the truck off, 12 V with it on. On our 2021 that was **slot 35**.
- Put the **1 A** fuse in the tap's new-circuit slot (the one farther from the blades). The box and sensor draw about 0.2–0.3 A.
- Avoid airbag, ABS, steering, PCM and ignition circuits.

## OBD2 pigtail
| OBD pin | Function | Goes to |
|---|---|---|
| 4 | Chassis ground | Ground splice |
| 5 | Signal ground | Ground splice |
| 6 | CAN High (HS-CAN, 500 kbps) | X1 CAN1H |
| 14 | CAN Low | X1 CAN1L |
| 16 | +12 V always on | **Not used**, tape it off |

Tape off every other wire. Keep the CAN branch short (about 1 ft) and **twist CAN High and Low together**. Don't confuse a solid green (often CAN High) with green/white (often +12 V).

## ESP32-CAN-X2 connector X1 (CAN1)
The silkscreen on the back of the board labels X1 (next to SV1 pin 1) as +12v / CAN1H / CAN1L / GND. X2 is the second CAN bus and isn't used.

| X1 | Connects to |
|---|---|
| +12 V | 12 V splice (fuse tap), shared with sensor Vcc |
| CAN1H | OBD pin 6 |
| CAN1L | OBD pin 14 |
| GND | Ground splice (OBD 4 + 5), shared with sensor ground |

**Cut the CAN1 termination trace (TERM1).** The truck's bus is already terminated.

## Flex sensor pigtail (GT150 3-pin)
The plug itself isn't marked. The **sensor body** is labelled **Vcc** and **Vout**; the **middle pin is ground**.

| Sensor pin | Connects to |
|---|---|
| Vcc | 12 V splice |
| Middle (ground) | Ground splice |
| Vout (signal) | Flex input circuit input |

## Flex input circuit
The sensor's signal is a 12 V-tolerant open-collector output. This circuit pulls it up to 3.3 V and clamps it for the ESP32:

```
 3.3 V (SV2-12) ── 4.7 kΩ ──┬── GPIO47 (SV1-9)
 Sensor Vout ──── 1 kΩ ─────┤
                            └── 1N4729A zener (band toward GPIO47) ── GND (SV2-16)
```

- **Easiest:** order the [flex input board](../../hardware/flex-input-pcb) (20 × 14 mm, three through-hole parts). Its pads are labelled IN, 3V3, OUT and GND.
- Or build it on a small piece of perfboard. Either fits on top of the ESP32 module, between the header rows.
- Meter checks before connecting: 3.3 V lead to GPIO lead ≈ 4.7 kΩ; input to GPIO ≈ 1 kΩ; zener ≈ 0.7 V with the meter's + on GND.
- **Bench test:** jumper the input to SV1-8 (GPIO21). The firmware puts a 100 Hz test signal there, which should read E50.

## Header pins used
| Pin | Use |
|---|---|
| SV1-8 (GPIO21) | Bench test signal only |
| SV1-9 (GPIO47) | Flex input |
| SV2-12 or 13 | 3.3 V |
| SV2-16 to 18 | GND |

SV2 is the edge with the Autosport Labs logo and USB-C; pin 20 is next to USB-C. SV1 pin 1 is next to X1.

## Splicing
Solder and use dual-wall heat shrink. Wrap runs in Tesa tape. Strain-relieve the OBD pigtail near the port and at the box.
