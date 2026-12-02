# ST Gauge Box enclosure v3.1

Printed case for the Autosport Labs ESP32-CAN-X2 (Rev D) with the flex input circuit on top. Fit-checked on the real board.

| File | What |
|---|---|
| `base_v3_1.stl` | Base. Print upright, no supports |
| `lid_v3_1.stl` | Lid. Print plate down, no supports |
| `make_enclosure_v3_1.py` | Generator (Python with manifold3d, trimesh, numpy). Writes both STLs to `out/` |

Print in ABS or ASA. Hardware: 4 × M3 heat-set inserts (~5 mm OD), 4 × M3 × 6–8 mm screws, foam tape for the lid pad.

Assembly and dimensions: [docs/gauge-box/enclosure.md](../../docs/gauge-box/enclosure.md).

License: GPL-3.0 (see LICENSE).
