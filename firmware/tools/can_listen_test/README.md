# CAN listen test

Checks whether a vehicle's OBD-side CAN bus carries traffic on its own.

**Already answered for the 2020+ Explorer:** the port is silent. It sits behind the Gateway Module, which passes only replies to diagnostic requests (tested 2026-11-25). Use this sketch to check other vehicles.

The sketch runs in **listen-only mode**: the board never sends or acknowledges anything, so it can't disturb the truck.

## Setup
1. Open `can_listen_test.ino` in the Arduino IDE (board: AutosportLabs ESP-CAN-X2).
2. The pins are set for the ESP32-CAN-X2's CAN1 (TX GPIO7, RX GPIO6). Change them for another board.
3. Flash it to the box (it replaces the gauge firmware until you flash that back) and plug the box into the OBD splitter as usual.
4. Connect a laptop to the box's USB-C and open the serial monitor at 115200.

The box gets its 12 V from the fuse tap, so it only runs with the truck on. To test the "truck off" states, power it from the laptop's USB instead: the CAN side still listens.

## Test sequence
Note the uptime shown at each step. Give each state at least 30 seconds.

| Step | State |
|---|---|
| 1 | Truck off, locked, sat 10+ minutes |
| 2 | Driver door opened |
| 3 | Key on (start button once, engine off) |
| 4 | Engine running |
| 5 | Engine off, door shut: watch until it goes silent |

Copy the serial output into a text file and share it.

## What the answers mean
- **Traffic with key on and running:** a box could wake on CAN, so gauges come up at key-on.
- **Silent unless something asks the PCM (the Explorer):** the box wakes on battery voltage instead, once the engine runs.
- **Traffic with the truck off (door, unlock):** a CAN-woken box would wake on those events too and must go back to sleep quickly.
