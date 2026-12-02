# ST Gauge Box: enclosure

[← Build guide](README.md)

A two-part printed case for the ESP32-CAN-X2 with the flex input circuit on top. The files are in the `gauge-box` release.

## Files
| File | Print |
|---|---|
| `base_v2.stl` | Upright |
| `lid_v2.stl` | Plate down |

No supports needed. **Print in ABS or ASA**: the inside of a cabin gets hot in summer, and PLA can soften.

## Hardware
- 4 × M3 brass heat-set inserts (about 5 mm OD), in the Ø4.2 mm holes in the corner lugs
- 4 × M3 × 6–8 mm screws
- About 3 mm of foam tape for the pad under the lid
- Zip ties (there are tunnels in the base) or Velcro to mount it

## Dimensions
Body 95.5 × 50 mm; 95.5 × 68 mm including the screw lugs.

## Assembly
1. Press the inserts into the lugs with a soldering iron.
2. Slide the board in on the rails, USB-C toward the opening.
3. Sit the perfboard on a foam or felt pad on the ESP32 module, between the header rows.
4. Run the OBD pigtail and the sensor signal lead out through the X1 slot.
5. Put foam tape on the pad under the lid. It holds the perfboard down when the lid is screwed on.
6. RESET and BOOT can be pressed through the pin holes at the antenna end.

The OBD-side 12 V and ground splices and the CAN joins live outside the box.
