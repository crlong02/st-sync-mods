"""
ST gauge box enclosure v3 for the Autosport Labs ESP32-CAN-X2 Rev D.
v3 (2026-12-02): the board sits forward so the USB-C port's tip is flush with the outside
of the end wall (a normal cable plugs in with the lid on); a shallow pocket around the port
clears big cable overmolds; the X1 plug passes through a larger opening in the end wall;
the box is 8.7 mm shorter. Everything else as v2.
v2 (2026-12-01): screw-down lid on four external corner lugs with M3 heat-set inserts;
a hold-down pad under the lid that presses the flex perfboard through foam tape;
USB-C opening sized for a 12 x 8 mm cable overmold.
Generates base.stl and lid.stl. All dimensions in mm.

Frame: x = length (x=0 is the outer face of the CONNECTOR end wall),
       y = width (y measured from the outer face on the SV2 / USB-C side),
       z = up (z=0 is the underside of the floor, not counting the zip-tie feet).
PCB-relative "y" positions below are measured from the SV2 edge of the PCB,
matching Cory's caliper numbers (USB-C 4-14, X2 16-29, X1 30-41).
"""
from manifold3d import Manifold, set_circular_segments
import numpy as np, trimesh

set_circular_segments(64)

# ---------------- parameters ----------------
WALL = 2.0
FLOOR = 2.0
PCB_L, PCB_W, PCB_T = 73.0, 45.0, 1.6     # bare PCB (antenna overhang separate)
CLR = 0.5                                  # clearance around PCB
USB_OVERHANG = 3.0                         # USB-C sticks out past the PCB connector edge (measured)
PORT_TIP_INSET = 0.3                       # v3: USB-C tip this far inside the wall's outer face
CONN_GAP = USB_OVERHANG + PORT_TIP_INSET - WALL   # v3: PCB edge -> inner wall face (1.3; was 10)
ANT_GAP = 8.0                              # PCB antenna edge -> inner wall (antenna sticks out 7)
STUB = 3.0                                 # header stubs below the PCB
RAIL_H = STUB + 0.5                        # PCB sits on rails this tall
INT_H = 24.0                               # interior height (floor top -> lid underside)

INT_L = CONN_GAP + PCB_L + CLR + ANT_GAP   # 91.5
INT_W = PCB_W + 2 * CLR                    # 46
EXT_L = INT_L + 2 * WALL
EXT_W = INT_W + 2 * WALL
BASE_H = FLOOR + INT_H

PCB_X0 = WALL + CONN_GAP                   # connector edge of PCB
PCB_Y0 = WALL + CLR                        # SV2 edge of PCB
PCB_Z0 = FLOOR + RAIL_H                    # PCB underside
PCB_TOP = PCB_Z0 + PCB_T

LID_T = 2.0
LIP_H = 2.0
LIP_T = 1.2
LIP_CLR = 0.2

TIE_W, TIE_H = 5.5, 2.2                    # zip-tie tunnel (fits up to ~4.8 mm ties)
FOOT_H = 3.5
FOOT_LEN = 9.0
TIE_X = [22.0, EXT_L - 22.0]               # tie positions along the length

# v2: screw lugs (outside the long walls, near each end) for M3 heat-set inserts
LUG_OUT = 9.0                              # how far a lug sticks out from the wall (y)
LUG_LEN = 10.0                             # lug length along the box (x)
LUG_X = [1.0, EXT_L - 1.0 - LUG_LEN]       # lug start positions along x
INSERT_D = 4.2                             # heat-set insert hole (typical M3 x 5 mm OD insert)
INSERT_DEPTH = 7.0                         # deep enough for a 4-6 mm long insert plus melt room
SCREW_CLR_D = 3.4                          # M3 clearance hole in the lid tabs
LID_TAB_T = 3.0                            # lid tabs over the lugs are thicker than the plate

# v2: perfboard hold-down pad (from the lid). Board-relative position of the perfboard centre:
# in line with SV1-9 / SV2-12, about 32.6 mm from the PCB's connector edge, centred between the headers.
PERF_CX = 32.6                             # mm from the PCB connector edge (x)
PERF_CY = 22.5                             # mm from the PCB SV2 edge (y)
PAD_LX, PAD_LY = 14.0, 9.0                 # pad footprint (keep clear of the header rows)
PIN_TOP_ABOVE_PCB = 8.4                    # header pin tips above the PCB top (13 tip-to-tip - 3 stub - 1.6 PCB)
PARTS_ABOVE_PERF = 2.5                     # resistors/zener lying flat on the perfboard
FOAM_GAP = 2.0                             # space left for foam tape (use 3 mm foam: ~1 mm squeeze)


def box(x, y, z, sx, sy, sz):
    return Manifold.cube([sx, sy, sz]).translate([x, y, z])


def cyl_x(x0, length, y, z, d):
    """Cylinder along +x starting at x0."""
    return Manifold.cylinder(length, d / 2).rotate([0, 90, 0]).translate([x0, y, z])


def slot_x(x0, length, y, z, w, h):
    """Rounded slot (stadium) through a wall along +x, w wide (y) and h tall (z)."""
    if w >= h:
        r = h / 2
        a = cyl_x(x0, length, y - (w / 2 - r), z, h)
        b = cyl_x(x0, length, y + (w / 2 - r), z, h)
    else:
        r = w / 2
        a = cyl_x(x0, length, y, z - (h / 2 - r), w)
        b = cyl_x(x0, length, y, z + (h / 2 - r), w)
    return Manifold.batch_hull([a, b])


def pcb_y(rel):
    return PCB_Y0 + rel


# ---------------- base ----------------
shell = box(0, 0, 0, EXT_L, EXT_W, BASE_H) - box(WALL, WALL, FLOOR, INT_L, INT_W, INT_H + 1)

# PCB support rails (inboard of the header stub rows), PCB-relative y 10-13 and 32-35
rails = Manifold()
for ry in (10.0, 32.0):
    rails += box(PCB_X0 + 2, pcb_y(ry), FLOOR - 0.01, PCB_L - 4, 3.0, RAIL_H + 0.01)

# End stops: small teeth just past each PCB end so the board can't slide.
# Connector end under X2 (no plug there) and under X1; antenna end in line with the rails.
stops = Manifold()
TOOTH_TOP = PCB_TOP - 0.2
for ry in (18.0, 33.0):                     # connector end
    stops += box(PCB_X0 - 1.5, pcb_y(ry), FLOOR - 0.01, 1.5, 3.0, TOOTH_TOP - FLOOR + 0.01)
for ry in (10.0, 32.0):                     # antenna end
    stops += box(PCB_X0 + PCB_L + CLR, pcb_y(ry), FLOOR - 0.01, 1.5, 3.0, TOOTH_TOP - FLOOR + 0.01)

base = shell + rails + stops

# Connector-end openings (wall at x = 0..WALL)
cuts = Manifold()
# USB-C: port spans PCB y 4-14, sits on top of the PCB (~3.2 mm tall).
# Opening sized for a typical cable overmold so the plug can reach the port.
USB_OPEN_W, USB_OPEN_H = 13.0, 7.5           # v3: through-hole around the port and plug shell
USB_POCKET_W, USB_POCKET_H, USB_POCKET_D = 17.0, 12.0, 1.0   # v3: outside pocket so any overmold seats
# v1.2: measured port is mid-mounted: shell top 7.0 mm above the desk with the board on its
# 3 mm stubs -> port center ~2.4 mm above the PCB underside (0.8 mm above the PCB top).
USB_CZ = PCB_TOP + 1.6   # v3.1: port sits on the PCB top (photo of the v3 print), 3.2 mm tall
cuts += slot_x(-1, WALL + 2, pcb_y(9.0), USB_CZ, USB_OPEN_W, USB_OPEN_H)
cuts += slot_x(-1, USB_POCKET_D + 1, pcb_y(9.0), USB_CZ, USB_POCKET_W, USB_POCKET_H)
# v3: X1 plug + pigtail. With the board forward, the JST-PH plug body sits in the end wall,
# so the opening clears the whole plug (PCB y 29-42.5, from just under the PCB top to 8 mm above it).
X1_Y0, X1_Y1 = 29.0, 42.5
X1_Z0, X1_Z1 = PCB_TOP - 0.2, PCB_TOP + 8.0
cuts += box(-1, pcb_y(X1_Y0), X1_Z0, WALL + 2, X1_Y1 - X1_Y0, X1_Z1 - X1_Z0)
# Sensor signal wire (20 AWG) in, heading up to the perfboard: above X2.
cuts += cyl_x(-1, WALL + 2, pcb_y(22.5), PCB_TOP + 8.0, 3.2)

# Antenna-end pin-poke holes for RESET (SV2 side) and BOOT (SV1 side) side buttons
for ry in (4.0, 40.0):
    cuts += cyl_x(EXT_L - WALL - 1, WALL + 2, pcb_y(ry), PCB_TOP + 1.0, 2.2)

base = base - cuts

# Zip-tie feet under the floor, each with a tunnel running across the width (y)
feet = Manifold()
tunnels = Manifold()
# Full-footprint bottom plate so the base prints flat with no supports;
# the tunnels are short 5.5 mm bridges.
feet += box(0, 0, -FOOT_H, EXT_L, EXT_W, FOOT_H + 0.01)
for tx in TIE_X:
    tunnels += box(tx - TIE_W / 2, -1, -FOOT_H + 0.6, TIE_W, EXT_W + 2, TIE_H)
base = (base + feet) - tunnels

# v2 screw lugs: full-height columns outside each long wall, from the bottom plate to the rim
lugs = Manifold()
holes = Manifold()
LUG_TOP = BASE_H - (LID_TAB_T - LID_T)        # thicker lid tabs sit on the lugs, plate sits on the rim
LUG_HOLES = []                               # (x, y) hole centres in base coordinates
for lx in LUG_X:
    for side in (0, 1):
        ly0 = -LUG_OUT if side == 0 else EXT_W
        lug = box(lx, ly0, -FOOT_H, LUG_LEN, LUG_OUT + 0.01 if side == 0 else LUG_OUT, LUG_TOP + FOOT_H)
        if side == 1:
            lug = box(lx, ly0 - 0.01, -FOOT_H, LUG_LEN, LUG_OUT + 0.01, LUG_TOP + FOOT_H)
        lugs += lug
        hx = lx + LUG_LEN / 2
        hy = ly0 + LUG_OUT / 2 if side == 0 else ly0 + LUG_OUT / 2
        LUG_HOLES.append((hx, hy))
        holes += Manifold.cylinder(INSERT_DEPTH + 1, INSERT_D / 2).translate([hx, hy, LUG_TOP - INSERT_DEPTH])
base = (base + lugs) - holes

# ---------------- lid ----------------
# Printed upside down: plate at z=0..LID_T, lip and posts pointing +z.
lid = box(0, 0, 0, EXT_L, EXT_W, LID_T)
# v2: tabs over the lugs (lid is mirrored in y when flipped onto the base)
for hx, hy in LUG_HOLES:
    ly = EXT_W - hy
    lid += box(hx - LUG_LEN / 2, ly - LUG_OUT / 2, 0, LUG_LEN, LUG_OUT, LID_TAB_T)
for hx, hy in LUG_HOLES:
    ly = EXT_W - hy
    lid -= Manifold.cylinder(LID_TAB_T + 2, SCREW_CLR_D / 2).translate([hx, ly, -1])
lo = WALL + LIP_CLR
lip_outer = box(lo, lo, LID_T - 0.01, EXT_L - 2 * lo, EXT_W - 2 * lo, LIP_H + 0.01)
lip_inner = box(lo + LIP_T, lo + LIP_T, LID_T - 1, EXT_L - 2 * (lo + LIP_T), EXT_W - 2 * (lo + LIP_T), LIP_H + 2)
lid += lip_outer - lip_inner

# Hold-down posts: stop 0.3 mm above the PCB top surface at four corner zones
# clear of the headers (headers span ~11-62 mm along each long edge), USB-C, X1 and the buttons.
# In lid coordinates, the lid is mirrored in y when flipped onto the base, so compute in base
# coordinates first and mirror.
post_len = BASE_H - (PCB_TOP + 0.3)        # from lid underside down to just above the PCB
posts_base_xy = [
    (PCB_X0 + 3.0, pcb_y(0.6)),   # connector end, SV2 corner (beside USB-C)
    (PCB_X0 + 3.0, pcb_y(41.5)),  # connector end, SV1 corner (beside X1)
    (PCB_X0 + 63.0, pcb_y(0.6)),  # antenna end, SV2 side, between header end and RESET
    (PCB_X0 + 63.0, pcb_y(41.5)), # antenna end, SV1 side, between header end and BOOT
]
for bx, by in posts_base_xy:
    ly = EXT_W - (by + 3.0)                # mirror y for the flipped lid (post is 3.0 wide)
    lid += box(bx, ly, LID_T - 0.01, 3.0, 3.0, post_len + 0.01)

# v2: perfboard hold-down pad, from the lid underside down to FOAM_GAP above the parts
perf_parts_top = PCB_TOP + PIN_TOP_ABOVE_PCB - 0.3 + PARTS_ABOVE_PERF   # perfboard just under the pin tips
pad_len = BASE_H - (perf_parts_top + FOAM_GAP)
pad_bx = PCB_X0 + PERF_CX - PAD_LX / 2
pad_by = pcb_y(PERF_CY) - PAD_LY / 2
pad_ly = EXT_W - (pad_by + PAD_LY)            # mirrored for the flipped lid
lid += box(pad_bx, pad_ly, LID_T - 0.01, PAD_LX, PAD_LY, pad_len + 0.01)

# Zip-tie grooves across the lid top (z=0 face when printed), lined up with the feet
for tx in TIE_X:
    lid -= box(tx - TIE_W / 2, -1, -0.01, TIE_W, EXT_W + 2, 0.8)


def save(m, path):
    mesh = m.to_mesh()
    v = np.asarray(mesh.vert_properties)[:, :3]
    f = np.asarray(mesh.tri_verts)
    t = trimesh.Trimesh(vertices=v, faces=f, process=True)
    # v3.1: the v3 print showed the board's real layout is the mirror of the model's PCB y frame
    # (USB-C ended up behind the X1 opening and vice versa), so mirror every part about the box centreline.
    M = np.diag([1.0, -1.0, 1.0, 1.0]); M[1, 3] = EXT_W
    t.apply_transform(M)
    t.export(path)
    print(path, "watertight:", t.is_watertight, "volume cm3: %.1f" % (t.volume / 1000), "bounds:",
          np.round(t.bounds, 2).tolist())


import os
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "out")
os.makedirs(OUT, exist_ok=True)
save(base, os.path.join(OUT, "base_v3_1.stl"))
# Flip the lid so its plate is on the bed (top face down) -> already plate at z=0, posts up. Good for printing.
save(lid, os.path.join(OUT, "lid_v3_1.stl"))

print("EXT %.1f x %.1f, base height %.1f (+%.1f feet), lid %.1f" % (EXT_L, EXT_W, BASE_H, FOOT_H, LID_T))
print("PCB top z=%.2f, post length %.2f" % (PCB_TOP, post_len))
print("pad: %.1f long, bottom at z=%.2f (parts top est. %.2f, foam gap %.1f)" % (pad_len, BASE_H - pad_len, perf_parts_top, FOAM_GAP))
print("PCB connector edge x=%.2f, USB-C tip x=%.2f (outer face x=0)" % (PCB_X0, PCB_X0 - USB_OVERHANG))
print("lug holes:", [(round(x, 1), round(y, 1)) for x, y in LUG_HOLES])
