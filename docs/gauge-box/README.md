# ST Gauge Box: build guide

The ST Gauge Box is a small ESP32 board that sits behind the lower dash. It reads boost and temperatures from the PCM over the OBD2 port's CAN bus, reads ethanol content and fuel temperature from a Continental flex-fuel sensor, and serves the readings to SYNC over its own Wi-Fi network (`STGauge`). The [Gauges](../../README.md) mod on SYNC shows them.

**It only reads data. It doesn't change your tune.**

Firmware and board are open source under GPL-3.0: build your own, change it, or build them for friends.

![The gauge box: ESP32-CAN-X2 with the flex input perfboard, and an earlier version of the printed enclosure](../images/gauge-box-build.jpg)

> **Status: beta.** Built and running on one 2021 Explorer ST. Expect rough edges and please report what you find.

**On this page:** [Safety](#safety-first) · [Parts](#what-you-need) · [Part 1: bench build](#part-1-bench-build) · [Part 2: flex sensor](#part-2-install-the-flex-fuel-sensor) · [Part 3: cabin wiring](#part-3-cabin-wiring) · [Part 4: checks and power-up](#part-4-checks-before-and-after-power-up) · [Part 5: SYNC](#part-5-close-up-and-connect-sync) · [Troubleshooting](#troubleshooting)

Detail pages: [wiring reference](wiring.md) · [firmware](firmware.md) · [enclosure](enclosure.md) · [flex input board](../../hardware/flex-input-pcb)

---

## Safety first
- **Pull the box's fuse and unplug its leg of the OBD splitter before any FORScan programming** (As-Built changes, PCM flash, tuning). The box transmits on the CAN bus.
- **Pull the box's fuse before FORScan logging or reading codes.** Both tools see each other's PCM replies and can confuse each other.
- **Never connect the board to the truck while it runs the factory demo firmware.** The demo sends test frames on the bus. Flash the gauge firmware first.
- **Fuel work:** cold engine, truck sat for a few hours, negative battery terminal disconnected, rags under the joint. Expect a few ounces of fuel when the line comes apart. No sparks or smoking.
- **Go by function, not wire colour.** Pigtail colours on our build broke every convention (details in [Part 3](#part-3-cabin-wiring)). Meter every wire before you splice it.

## What you need

### Electronics
| Part | Notes |
|---|---|
| Autosport Labs ESP32-CAN-X2 (Rev D) | Comes with the X1 CAN pigtail. Solder the headers; **cut the CAN1 termination trace (TERM1)** |
| Continental flex-fuel sensor + hose kit for the Explorer ST | Bracket bolts into the heater-hose bracket's 10 mm bolt hole. We used Rick Chioffi's kit |
| Flex sensor pigtail (GT150 3-pin, e.g. PT-E85-2 style) | Colours vary between pigtails; see [Part 3](#flex-sensor-pigtail) |
| OBD2 male 16-pin open pigtail, about 5 ft | Trim to the run you need plus a service loop |
| OBD2 Y-splitter | Box on one leg, FORScan on the other |
| Add-a-circuit fuse tap + **1 A** fuse | Match the tap to the panel's fuse type (mini or micro). Box and sensor run only when the truck is on |
| [Flex input board](../../hardware/flex-input-pcb) + 1 kΩ and 4.7 kΩ resistors + 1N4729A (3.6 V) zener | Order the board for a few dollars, or build the same circuit on perfboard |
| Dual-wall (adhesive) heat shrink | 3/16" or 1/4" for three-way splices, 1/8" for straight splices |
| Tesa cloth tape, small zip ties, Dupont jumper wires | |
| *Optional:* 3-pin sealed connector pair | Deutsch DT 3-pin or an auto-parts-store weatherproof 3-wire pigtail set; see [3.6](#36-connect-the-sensor) |
| M3 heat-set inserts + M3 × 6–8 mm screws | For the printed enclosure |

### Tools
Soldering iron and solder, multimeter (with continuity beep), wire strippers, 3/8" fuel-line disconnect tool, 10 mm socket, blue threadlocker, fuse puller, USB-C data cable, a computer with the Arduino IDE, and a 3D printer (or a small project box).

---

## Part 1: bench build
Do all of this at a desk before going near the truck.

### 1.1 Prepare the ESP32-CAN-X2
1. Solder the two header rows (SV1 and SV2).
2. **Cut the TERM1 trace** (CAN1 termination). The truck's bus is already terminated at both ends; a third terminator loads it down.
3. Check for solder bridges with the meter, especially neighbouring header pins.
4. Find X1 on the back silkscreen (next to SV1 pin 1): **+12v / CAN1H / CAN1L / GND**. X2 is the second CAN bus and isn't used.

### 1.2 Build the flex input circuit
The sensor's signal swings to 12 V. This circuit pulls it up to 3.3 V and clamps it so the ESP32 is safe:

- 4.7 kΩ from 3.3 V to the GPIO lead
- 1 kΩ from the sensor input to the GPIO lead
- 1N4729A zener from the GPIO lead to ground, **band toward the GPIO lead**

**Easiest:** solder the three parts to the [flex input board](../../hardware/flex-input-pcb). Pads are labelled IN, 3V3, OUT and GND; the zener's band goes toward the square pad side (OUT).

**Perfboard:** a scrap of 2 × 8 cm double-sided perfboard about 6 holes wide works. Ours, for reference:

| Lead | Perfboard | Goes to |
|---|---|---|
| GPIO (yellow on ours) | T1 | SV1-9 (GPIO47) |
| 3.3 V (red on ours) | Y4 | SV2-12 (3.3 V) |
| GND (gray on ours) | Y6 | SV2-16 (GND) |
| Sensor input (orange on ours) | Y2 | Flex sensor Vout, through a disconnect |

**Meter it before you connect anything:**
| Between | Expect |
|---|---|
| 3.3 V lead ↔ GPIO lead | ≈ 4.7 kΩ |
| Sensor input ↔ GPIO lead | ≈ 1.0 kΩ |
| Sensor input ↔ 3.3 V lead | ≈ 5.7 kΩ |
| 3.3 V lead ↔ GND | Open |
| Diode test, + on GND, − on GPIO | ≈ 0.7 V (open when reversed) |

Then solder the leads to the header pins (low on the pins, so the enclosure still fits) and fix the board on top of the ESP32 module between the header rows. A felt or foam pad underneath (as in the photo) plus a dab of hot glue works.

**Strain-relieve every lead.** A solder joint on a header pin can't take a pull, and the sensor lead gets tugged every time the box is plugged in or moved. Ours pulled off on its first drive.
- Use **22 AWG stranded** wire (silicone insulation is ideal). Very thick or solid wire is stiff and passes every tug straight to the joint.
- Tin the pin and the wire first, solder low on the pin, and leave no stray strands near the next pin.
- **Tack each lead down about 1 cm from its joint** with a dab of hot glue or a wrap of tape, so a pull lands on the glue, not the solder.
- The sensor lead should leave the box through the X1 opening with the pigtail, with a little slack inside.

### 1.3 Flash the firmware
Follow [firmware](firmware.md). In short: Arduino IDE, ESP32 board package, board **AutosportLabs ESP32-CAN-X2**, *USB CDC On Boot: Enabled*, copy `secrets.example.h` to `secrets.h` and **set your own Wi-Fi password**, then upload.

### 1.4 Bench self-test
1. Jumper the sensor input lead to **SV1-8 (GPIO21)**. The firmware puts a 100 Hz test signal there.
2. Power the board from USB-C. Join `STGauge` from your phone and open **http://192.168.4.1**.
3. Expect **E50 / 100 Hz** and the flex sensor `live`.
4. "PCM not answering" and climbing CAN error counts are **normal on the bench**. Nothing is connected to CAN yet.
5. Remove the jumper.

Want to watch the serial log without installing anything? Plug in USB-C and use the [Chrome serial terminal](https://googlechromelabs.github.io/serial-terminal/) at 115200.

### 1.5 Print the enclosure
Print it now so it's ready when the wiring is done. See [enclosure](enclosure.md). ABS or PETG for an interior that gets hot in summer; PLA can sag.

---

## Part 2: install the flex-fuel sensor
Follow your sensor kit's instructions. This is the order that worked for us.

1. **Pre-assemble on the bench.** Sensor in the bracket with the notched end of the strap toward the connector, blue threadlocker, snug (don't crush). **Straight** hose on the connector-side port, **90°** hose on the other. Coupler into the free end of the 90° hose. Oil the fittings and o-rings with clean oil.
2. **Truck cold and sat for a few hours.** Disconnect the negative battery terminal.
3. Remove the **heater hose bracket's 10 mm bolt** at the back of the engine bay. That hole is the sensor mount.
4. Rags under the **low-pressure fuel quick disconnect by the dipstick** (the hose in the yellow loom on our truck). Pull the retention clip, release it with the 3/8" disconnect tool, and catch the fuel.
5. Bolt the sensor bracket into the heater-bracket hole with threadlocker.
6. Straight hose (with coupler) onto the factory hose, then the 90° hose onto the hard line. **Listen for the click on each and tug-test.** Refit the retention clip.
7. Zip-tie the hoses so they can't rub.
8. **Plug in the sensor pigtail now**, before buttoning up. Reach behind the cowl is tight later.
9. Reconnect the battery. **Cycle the key on several times without starting** to prime the fuel system. Check for leaks and fuel smell, then start it and watch for a few minutes before a test drive.

### Through the firewall
Route the pigtail's three wires into the cabin through an existing grommet. **Don't drill blind**: harnesses run on the cabin side.

1. **Hood release cable grommet** (driver side). What we used, and the common route.
2. Rubber plug under the driver-side dash, left of the steering column, with a matching engine-side grommet.
3. Behind or below the under-hood fuse box (poor access).
4. Passenger side behind the glovebox (poor access, longer run).

Keep the wires clear of the exhaust and moving parts, and loom them on the engine side.

---

## Part 3: cabin wiring

![Gauge box harness by function](images/harness.png)

Five connections, all by function:

| Circuit | From | To |
|---|---|---|
| **12 V (switched)** | Fuse tap | 12 V splice → X1 +12 V and sensor Vcc |
| **Ground** | OBD pins 4 + 5 | Ground splice → X1 GND and sensor GND (middle pin) |
| **CAN High** | OBD pin 6 | X1 CAN1H |
| **CAN Low** | OBD pin 14 | X1 CAN1L |
| **Flex signal** | Sensor Vout | Flex circuit's sensor input lead |

There's no 12 V inside the box. 12 V only reaches X1, which feeds the board's own regulator.

### Colours lie: meter every wire
These are from our build. **Yours may differ.**
- **X1 pigtail:** black = **+12 V**, red = **CAN High**, white = CAN Low, yellow = GND.
- **Flex sensor pigtail:** the plug isn't marked, but the **sensor body** is labelled **Vcc** and **Vout**, and the **middle pin is ground**. On ours: black = **Vcc**, white = **ground**, red = **Vout (signal)**. Wiring it red-to-12 V by habit meant the sensor never powered up.
- **OBD pigtail:** pin 6 was solid **green**; pin 16 (always-on 12 V, **not used**) was **green/white**. Don't mix them up.

To identify OBD pigtail wires, put one meter probe in the plug's pin and beep through the loose ends. Label each wire with tape as you find it.

### 3.1 Find a switched fuse slot
![Fuse tap](images/fuse-tap.png)

The cabin fuse panel is under the dash, left of the steering column (panel cover off). You want a slot that is **dead with the truck off and live with it on**.

1. Black meter probe on bare chassis metal.
2. With the fuse out of a candidate slot, probe **both** terminals: truck off, then truck on.
3. A good slot reads **0 V off and 12 V on** at one terminal (the hot side). The other terminal is the load side.
4. On our 2021, **spare slot 35** worked. Other candidates from public 2021 charts: fuse 36 (15 A) and spare 37. Confirm with your meter, since panels vary by year and options.
5. **Avoid** airbag, ABS, steering, PCM and ignition circuits.

### 3.2 Fit the fuse tap
1. **1 A fuse in the tap's upper (new-circuit) slot**, the one farther from the blades. The box and sensor draw about 0.2–0.3 A. Up to 2–3 A works, but the X1 wires are thin and 1 A protects them best.
2. Lower slot: the slot's original fuse, or leave it empty in a spare slot.
3. Push the tap in **oriented so the tap's input feeds from the hot terminal** you found. If it's backwards, the new circuit is unprotected or dead.
4. Truck on: the tap's lead should read 12 V. Truck off: 0 V.

### 3.3 Make the 12 V splice
Tap lead + X1 +12 V + sensor Vcc (or the 12 V wire of the sensor plug, if you use the optional plug in 3.6) in one three-way splice. Solder, then 3/16" or 1/4" dual-wall heat shrink.

### 3.4 Make the ground splice
OBD pin 4 + OBD pin 5 + X1 GND + sensor GND (middle pin), or the ground wire of the optional sensor plug. Solder, heat shrink. This is the only ground: no chassis ring terminal needed.

### 3.5 Splice CAN High and CAN Low
1. OBD pin 6 → X1 CAN1H. 1/8" heat shrink.
2. OBD pin 14 → X1 CAN1L. 1/8" heat shrink.
3. **Twist CAN High and Low together** for the whole run (about one twist per inch) and keep the CAN branch short, about a foot.

### 3.6 Connect the sensor
Sensor Vout goes to the flex circuit's sensor input lead. Pick one of these:

**Option A: separate connections (what the steps above assume).** Sensor Vcc and ground go straight into the 12 V and ground splices. Put a disconnect on the signal wire at the box (an insulated spade connector, or a Dupont plug) so the box can come out without cutting wires.

**Option B (optional): one 3-pin plug.** All three sensor wires go through one keyed, sealed plug, so the sensor can only plug in one way and you never sort wire colours again. Use any 3-way sealed connector you like:
- **Deutsch DT 3-pin** (DT04-3P / DT06-3S). Pre-wired pigtail pairs with the contacts already crimped are sold online, so no Deutsch crimper is needed.
- **A 3-wire weatherproof pigtail set from an auto parts store** (the Weather Pack style ones on the electrical aisle). Readily available and fine for this.

| Plug pin | Function | Sensor side | Box side |
|---|---|---|---|
| 1 | +12 V (switched) | Sensor Vcc | 12 V splice |
| 2 | Ground | Sensor middle pin | Ground splice |
| 3 | Signal | Sensor Vout | Flex circuit sensor input lead |

- Put the **female (socket) half on the box side**, since it carries 12 V; no bare pins are live when it's unplugged. The male half goes on the sensor pigtail.
- Pigtail kits often use thicker wire (16 AWG) than the sensor and box leads. Solder those joints and cover them with heat shrink rather than relying on crimp butt connectors sized for the thick wire.
- Before plugging in the sensor, meter the box-side socket: pin 1 to pin 2 reads 12 V with the truck on and 0 V off; pin 3 to pin 2 reads about 3.3 V.

### 3.7 Tape off everything else
Fold back and tape every unused OBD pigtail wire individually, **including pin 16**, so nothing can short. Ours had 11 unused wires besides pin 16.

### 3.8 Strain relief and loom
- Leave a 6–8 in service loop.
- Strain-relieve the OBD pigtail near the port and where it enters the box.
- Wrap the runs in Tesa tape and zip-tie them away from the pedals and the steering column.

---

## Part 4: checks before and after power-up

### Before power-up (meter)
| Check | Expect |
|---|---|
| 12 V splice to ground, truck off | 0 V |
| 12 V splice to ground, truck on | 12–14 V |
| 12 V splice ↔ ground splice, truck off (resistance) | **Not** a short |
| CAN H ↔ CAN L at the splices, splitter plugged in, truck off | 60–120 Ω (the truck's terminated bus) |
| Ground splice ↔ chassis | Near 0 Ω |

If 6↔14 reads about 40 Ω, the board's TERM1 trace probably isn't cut.

### Power up
1. Plug the box's leg of the splitter into the OBD port. Truck on.
2. `STGauge` should appear in your phone's Wi-Fi list within a few seconds.
3. Truck off: the box should go dark. If it stays up, you're on an always-on circuit.
4. Truck on, join `STGauge`, open **http://192.168.4.1**:
   - **PCM answering**, with live boost and temperatures and CAN errors not climbing.
   - **Ethanol showing a real reading**: 50–150 Hz on the flex line, `live`. A known fill (pump E85 vs. regular) is a good sanity check.

---

## Part 5: close up and connect SYNC
1. Install the board in the [enclosure](enclosure.md), with the USB-C port reachable for future firmware updates.
2. Mount the box behind the lower dash near the OBD port, clear of the pedals.
3. On SYNC, join the `STGauge` network once with your password.
4. Install the [Gauges](../../README.md) mod and set its source to the box on the Gauges page.
5. SYNC can take a couple of minutes after start-up to join the box's network. The gauges appear once it does.

> **Known issue (being worked on):** after a cold start, when the truck has been parked overnight, SYNC sometimes doesn't reconnect to `STGauge` for several minutes. SYNC wakes up before the box has power, fails to find the network, and then waits a long time before trying again. **Workaround:** while stopped, open **Settings → Wi-Fi → View Available Networks**; SYNC finds `STGauge` and connects within a few seconds. A fix that does this automatically is in testing.

---

## Troubleshooting
| Symptom | Likely cause |
|---|---|
| Ethanol reads nothing / `live:false` | A flex circuit lead has pulled off its header pin (check the sensor-input lead reads about 1.0 kΩ to the GPIO lead), or the sensor pigtail is wired by colour, not by the Vcc / middle-ground / Vout pinout. Check 12 V and ground at the sensor plug |
| PCM not answering in the truck | CAN H/L swapped, splitter leg not plugged in, or TERM1 not cut |
| Box stays on with the truck off | Fuse tap on an always-on slot, or OBD pin 16 used by mistake |
| No `STGauge` network | No 12 V at X1: check the fuse tap orientation and the 1 A fuse |
| FORScan acts strangely | The box is polling. Pull its fuse first |
| SYNC gauges show nothing at first | Give SYNC a couple of minutes after start-up to join the network |
| Gauges missing after the truck sat overnight | Known issue, being worked on: SYNC gave up on `STGauge` before the box powered up. While stopped, open Settings → Wi-Fi → View Available Networks and it connects in a few seconds |

## Getting help
Open an [issue](https://github.com/crlong02/st-sync-mods/issues) with a photo of your wiring and a screenshot of the box's status page.
