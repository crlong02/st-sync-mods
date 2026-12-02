# CAN listen test

Checks whether the truck's OBD-side CAN bus carries traffic on its own. The answer decides how the v2 gauge box wakes up.

The sketch runs in **listen-only mode**: the board never sends or acknowledges anything, so it can't disturb the truck.

## Setup
1. Open `can_listen_test.ino` in the Arduino IDE (board: AutosportLabs ESP-CAN-X2).
2. Set `CAN_TX_PIN` and `CAN_RX_PIN` to the same values the gauge box firmware uses for CAN1. It won't compile until you do.
3. Flash it to the box and plug the box into the OBD splitter as usual.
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
- **Traffic with key on and running:** the v2 board can wake on CAN, and the gauges can come up at key-on.
- **Silent unless something asks the PCM:** the v2 board wakes on battery voltage instead. That works, but only once the engine runs.
- **Traffic with the truck off (door, unlock):** the v2 board would wake on those events too and must go back to sleep quickly.
