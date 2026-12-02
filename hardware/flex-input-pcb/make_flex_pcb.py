#!/usr/bin/env python3
"""Generate Gerber + Excellon files for the ST Gauge Box flex-sensor input board.

Circuit:
  IN  --[R1 1k]---+--- OUT (to ESP32 GPIO47)
  3V3 --[R2 4.7k]-+
                  +--|<|-- GND   (D1 1N4729A 3.6 V zener, band/cathode toward OUT)

All through-hole. Traces on the bottom layer. Units: mm.
Usage: python3 make_flex_pcb.py OUTDIR
"""
import sys, os, math, zipfile
from matplotlib.textpath import TextPath
from matplotlib.font_manager import FontProperties
from matplotlib.path import Path

OUT = sys.argv[1] if len(sys.argv) > 1 else "gerbers"
os.makedirs(OUT, exist_ok=True)
NAME = "st-gauge-flex-input"

W, H = 20.0, 14.0
PITCH = 2.54
JX = 2.0                      # header column
LX, RX = 7.5, 7.5 + 10.16     # part pads, 400 mil spacing
ROW = {"GND": 4.38, "OUT": 4.38 + PITCH, "3V3": 4.38 + 2 * PITCH, "IN": 4.38 + 3 * PITCH}
ZY = 2.0                      # zener row
TRACE = 0.5

# pads: (x, y, drill, pad_dia, square)
pads = []
for n, y in ROW.items():
    pads.append((JX, y, 1.0, 1.7, n == "GND"))          # J1, pin 1 = GND (square)
pads += [(LX, ROW["IN"], 0.8, 1.6, False), (RX, ROW["IN"], 0.8, 1.6, False)]      # R1
pads += [(LX, ROW["3V3"], 0.8, 1.6, False), (RX, ROW["3V3"], 0.8, 1.6, False)]    # R2
pads += [(LX, ZY, 1.0, 2.0, False), (RX, ZY, 1.0, 2.0, True)]                    # D1 anode, cathode(square)

traces = [  # bottom copper polylines
    [(JX, ROW["IN"]), (LX, ROW["IN"])],
    [(JX, ROW["3V3"]), (LX, ROW["3V3"])],
    [(JX, ROW["OUT"]), (RX, ROW["OUT"])],
    [(RX, ZY), (RX, ROW["IN"])],
    [(JX, ROW["GND"]), (4.2, ZY), (LX, ZY)],
]

def f(v): return f"{int(round(v * 1e6))}"

class G:
    def __init__(self, fn, func):
        self.fn, self.lines, self.ap, self.n = fn, [], {}, 10
        self.lines += ["%FSLAX46Y46*%", "%MOMM*%", f"%TF.FileFunction,{func}*%", "%LPD*%"]
    def aperture(self, kind, *dims):
        k = (kind,) + dims
        if k not in self.ap:
            self.ap[k] = self.n
            self.lines.insert(4, f"%ADD{self.n}{kind},{'X'.join(f'{d:.4f}' for d in dims)}*%")
            self.n += 1
        return self.ap[k]
    def use(self, a): self.lines.append(f"D{a}*")
    def flash(self, x, y): self.lines.append(f"X{f(x)}Y{f(y)}D03*")
    def line(self, pts):
        x, y = pts[0]; self.lines.append(f"X{f(x)}Y{f(y)}D02*")
        for x, y in pts[1:]: self.lines.append(f"X{f(x)}Y{f(y)}D01*")
    def region(self, pts):
        self.lines += ["G36*"]; self.line(list(pts) + [pts[0]]); self.lines += ["G37*"]
    def pol(self, dark): self.lines.append("%LPD*%" if dark else "%LPC*%")
    def save(self):
        self.lines.append("M02*")
        open(os.path.join(OUT, self.fn), "w").write("\n".join(self.lines) + "\n")

FONT = FontProperties(family="DejaVu Sans", weight="bold")
def text(g, s, x, y, h=1.0, anchor="left", mirror=False):
    tp = TextPath((0, 0), s, size=h * 1.37, prop=FONT)
    ext = tp.get_extents()
    dx = {"left": -ext.x0, "center": -(ext.x0 + ext.x1) / 2, "right": -ext.x1}[anchor]
    dy = -(ext.y0 + ext.y1) / 2
    polys = [[((px + dx) * (-1 if mirror else 1) + x, py + dy + y) for px, py in p] for p in tp.to_polygons()]
    paths = [Path(p) for p in polys]
    holes = [any(j != i and paths[j].contains_point(polys[i][0]) for j in range(len(polys))) for i in range(len(polys))]
    for p, hole in zip(polys, holes):
        if not hole: g.region(p)
    if any(holes):
        g.pol(False)
        for p, hole in zip(polys, holes):
            if hole: g.region(p)
        g.pol(True)

def copper(fn, func, with_traces):
    g = G(fn, func)
    for x, y, d, p, sq in pads:
        g.use(g.aperture("R", p, p) if sq else g.aperture("C", p)); g.flash(x, y)
    if with_traces:
        g.use(g.aperture("C", TRACE))
        for t in traces: g.line(t)
    g.save()

def mask(fn, func):
    g = G(fn, func)
    for x, y, d, p, sq in pads:
        q = p + 0.1
        g.use(g.aperture("R", q, q) if sq else g.aperture("C", q)); g.flash(x, y)
    g.save()

copper(f"{NAME}.GTL", "Copper,L1,Top", False)
copper(f"{NAME}.GBL", "Copper,L2,Bot", True)
mask(f"{NAME}.GTS", "Soldermask,Top")
mask(f"{NAME}.GBS", "Soldermask,Bot")

# top silkscreen
g = G(f"{NAME}.GTO", "Legend,Top")
g.use(g.aperture("C", 0.15))
for lbl, y in ROW.items(): text(g, lbl, 3.15, y, 0.9)
def body(y, x0, x1, hgt):
    g.line([(x0, y - hgt / 2), (x1, y - hgt / 2), (x1, y + hgt / 2), (x0, y + hgt / 2), (x0, y - hgt / 2)])
    g.line([(LX + 0.95, y), (x0, y)]); g.line([(x1, y), (RX - 0.95, y)])
body(ROW["IN"], 9.4, 15.76, 1.7);  text(g, "1k", 12.58, ROW["IN"], 0.9, "center")
body(ROW["3V3"], 9.4, 15.76, 1.7); text(g, "4.7k", 12.58, ROW["3V3"], 0.9, "center")
g.line([(LX + 1.15, ZY), (9.6, ZY)]); g.line([(15.56, ZY), (RX - 1.15, ZY)])
g.line([(9.6, ZY - 0.85), (15.56, ZY - 0.85), (15.56, ZY + 0.85), (9.6, ZY + 0.85), (9.6, ZY - 0.85)])
g.region([(14.5, ZY - 0.85), (15.3, ZY - 0.85), (15.3, ZY + 0.85), (14.5, ZY + 0.85)])  # cathode band
text(g, "3.6V", 12.0, ZY, 0.8, "center")
g.line([(0.6, ROW["GND"] - 1.3), (0.6, ROW["IN"] + 1.3)])  # header bracket
g.save()

# bottom silkscreen (mirrored)
g = G(f"{NAME}.GBO", "Legend,Bot")
text(g, "ST GAUGE BOX", 12.6, 5.55, 0.8, "center", mirror=True)
text(g, "FLEX IN v1  GPL-3", 12.6, 4.1, 0.65, "center", mirror=True)
g.save()

# board outline
g = G(f"{NAME}.GKO", "Profile,NP")
g.use(g.aperture("C", 0.1))
r = 1.0; pts = []
for cx, cy, a0 in [(W - r, r, -90), (W - r, H - r, 0), (r, H - r, 90), (r, r, 180)]:
    pts += [(cx + r * math.cos(math.radians(a0 + k * 10)), cy + r * math.sin(math.radians(a0 + k * 10))) for k in range(10)]
g.line(pts + [pts[0]]); g.save()

# Excellon drill (plated)
tools = sorted({d for _, _, d, _, _ in pads})
L = ["M48", "METRIC,TZ", "FMAT,2"] + [f"T{i+1}C{d:.3f}" for i, d in enumerate(tools)] + ["%"]
for i, d in enumerate(tools):
    L.append(f"T{i+1}")
    L += [f"X{x:.3f}Y{y:.3f}" for x, y, dd, _, _ in pads if dd == d]
L.append("M30")
open(os.path.join(OUT, f"{NAME}.DRL"), "w").write("\n".join(L) + "\n")

with zipfile.ZipFile(os.path.join(OUT, "..", f"{NAME}-gerbers.zip"), "w", zipfile.ZIP_DEFLATED) as z:
    for fn in sorted(os.listdir(OUT)): z.write(os.path.join(OUT, fn), fn)
print("ok", W, "x", H, "mm,", len(pads), "pads")
