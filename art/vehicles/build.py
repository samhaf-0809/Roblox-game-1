"""Builds the Pack the Van vehicles, renders them and exports one .glb each.

blender -b --factory-startup -P build.py -- <absolute out folder> [samples] [vehicle ...]
samples 0 only exports. game_<name>.glb is the one the game uses: its body is cut
into slices, so the bed can grow longer and its walls taller (see SLICE), and
game_meta.json says where every piece goes.

1 unit is 1 stud, the ground is z = 0 and the front is +Y (which lands on -Z in
Roblox). Every carry area is open at the top so cargo can be dropped in.
"""
import bpy, bmesh, json, math, os, sys
from mathutils import Vector, Matrix

args = sys.argv[sys.argv.index("--") + 1:]
OUT = args[0]
SAMPLES = int(args[1]) if len(args) > 1 else 48
ONLY = args[2:]
rad = math.radians

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene

# ---------------------------------------------------------------- materials
MATS = {}
def mat(name, hexa, rough=0.45, metal=0.0, glow=0.0, coat=0.0):
    if name in MATS:
        return MATS[name]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    lin = [(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4) for c in (int(hexa[i:i + 2], 16) / 255 for i in (0, 2, 4))]
    b.inputs["Base Color"].default_value = (*lin, 1)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    b.inputs["Coat Weight"].default_value = coat
    if glow:
        b.inputs["Emission Color"].default_value = (*lin, 1)
        b.inputs["Emission Strength"].default_value = glow
    m.diffuse_color = (*lin, 1)
    MATS[name] = m
    return m

TYRE = mat("Tyre", "2A2630", 0.85)
INK = mat("Ink", "33293F", 0.6)
CHROME = mat("Chrome", "D3DAE6", 0.25, 0.9)
STEEL = mat("Steel", "8D93A3", 0.45, 0.6)
CREAM = mat("Cream", "FFF1D6", 0.5)
GLASS = mat("Glass", "8FD3F2", 0.12, 0.0, 0.0, 0.6)
LAMP = mat("Lamp", "FFF3B8", 0.3, 0, 1.2)
TAIL = mat("Tail", "FF4638", 0.3, 0, 0.8)
AMBER = mat("Amber", "FFB02E", 0.3, 0, 0.8)
WOOD = mat("Wood", "C98A4F", 0.75)
WOOD2 = mat("WoodDark", "A56C3B", 0.8)
RUST = mat("Rust", "A9552C", 0.9)
SEAT = mat("Seat", "5B4636", 0.8)
TAPE = mat("Tape", "B9BDC6", 0.5)

# ------------------------------------------------------------------ helpers
COL = None      # the collection of the vehicle being built
GROUP = "Body"  # parts are joined per group and material

def finish(ob, m, bevel=0.0, seg=3):
    COL.objects.link(ob)
    ob.data.materials.append(m)
    ob["group"] = GROUP
    if bevel:
        b = ob.modifiers.new("Bevel", "BEVEL")
        b.width, b.segments, b.limit_method, b.angle_limit = bevel, seg, "ANGLE", rad(35)
        b.use_clamp_overlap = True
    return ob

def from_bmesh(name, bm):
    me = bpy.data.meshes.new(name)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    return bpy.data.objects.new(name, me)

def box(size, loc, m, bevel=0.1, rot=(0, 0, 0)):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1)
    bmesh.ops.scale(bm, vec=size, verts=bm.verts)
    ob = from_bmesh("box", bm)
    ob.location, ob.rotation_euler = loc, [rad(a) for a in rot]
    return finish(ob, m, min(bevel, min(size) * 0.45))

def rod(a, b, r, m, verts=14, bevel=0.0, r2=None):
    a, b = Vector(a), Vector(b)
    d = b - a
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=verts, radius1=r, radius2=r if r2 is None else r2, depth=d.length)
    ob = from_bmesh("rod", bm)
    ob.matrix_world = Matrix.Translation((a + b) / 2) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4()
    return finish(ob, m, bevel, 3)

def disc(loc, r, width, m, bevel=0.08, verts=36):
    x, y, z = loc
    return rod((x - width / 2, y, z), (x + width / 2, y, z), r, m, verts, bevel)

def ball(loc, r, m, scale=(1, 1, 1)):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=20, v_segments=12, radius=r)
    bmesh.ops.scale(bm, vec=scale, verts=bm.verts)
    ob = from_bmesh("ball", bm)
    ob.location = loc
    return finish(ob, m)

def ring(loc, r, thick, m, major=40, minor=10):
    bm = bmesh.new()
    rows = []
    for i in range(major):
        a = 2 * math.pi * i / major
        rows.append([bm.verts.new((thick * math.sin(b), (r + thick * math.cos(b)) * math.cos(a), (r + thick * math.cos(b)) * math.sin(a)))
                     for b in (2 * math.pi * j / minor for j in range(minor))])
    for i in range(major):
        for j in range(minor):
            p, q = rows[i], rows[(i + 1) % major]
            bm.faces.new((p[j], p[(j + 1) % minor], q[(j + 1) % minor], q[j]))
    ob = from_bmesh("ring", bm)
    ob.location = loc
    return finish(ob, m)

def side(points, width, m, bevel=0.2, x=0.0, lean=None):
    """A side view, given as (y, z) points, pushed out to a width. lean = (z0, z1, k)
    narrows it from full width at z0 to k of the width at z1."""
    bm = bmesh.new()
    def place(s, y, z):
        k = 1.0
        if lean:
            z0, z1, k1 = lean
            k = 1 + (k1 - 1) * min(1, max(0, (z - z0) / (z1 - z0)))
        return bm.verts.new((x + s * width / 2 * k, y, z))
    left = [place(-1, *p) for p in points]
    right = [place(1, *p) for p in points]
    bm.faces.new(left)
    bm.faces.new(right[::-1])
    n = len(points)
    for i in range(n):
        bm.faces.new((left[i], left[(i + 1) % n], right[(i + 1) % n], right[i]))
    return finish(from_bmesh("side", bm), m, bevel)

def cut(ob, cutter):
    """Removes one shape from another, before the bevel so edges stay soft."""
    for c in list(cutter.users_collection):
        c.objects.unlink(cutter)
    scene.collection.objects.link(cutter)
    cutter.modifiers.clear()
    cutter.hide_render = True
    cutter["cutter"] = 1
    b = ob.modifiers.new("Cut", "BOOLEAN")
    b.operation, b.object, b.solver = "DIFFERENCE", cutter, "EXACT"
    ob.modifiers.move(len(ob.modifiers) - 1, max(0, len(ob.modifiers) - 2))
    return ob

def pane(y1, z1, y2, z2, width, m=None, thick=0.1, lift=0.02, bevel=0.04):
    """A flat sheet along the line from (y1, z1) to (y2, z2), such as a windscreen."""
    dy, dz = y2 - y1, z2 - z1
    length = math.hypot(dy, dz)
    ny, nz = dz / length, -dy / length
    if nz < 0:
        ny, nz = -ny, -nz
    return box((width, length, thick), (0, (y1 + y2) / 2 + ny * lift, (z1 + z2) / 2 + nz * lift), m or GLASS, bevel, (math.degrees(math.atan2(dz, dy)), 0, 0))

def wheel(name, x, y, r, width, hub, spokes=5, hub_r=0.6, tilt=0):
    global GROUP
    GROUP = name
    out = 1 if x > 0 else -1
    disc((x, y, r), r, width, TYRE, 0.16 * r)
    disc((x + out * 0.05, y, r), r * hub_r, width, hub, 0.06)
    for i in range(spokes):
        a = 2 * math.pi * i / spokes
        ball((x + out * (width / 2 + 0.05), y + math.cos(a) * r * hub_r * 0.62, r + math.sin(a) * r * hub_r * 0.62), r * 0.075, INK, (0.6, 1, 1))
    ball((x + out * (width / 2 + 0.04), y, r), r * 0.17, INK, (0.7, 1, 1))
    GROUP = "Body"

def open_cab(shell, inside, width, lean, windows, screen):
    """Hollows a cab and cuts its windows out, so you can see who is driving."""
    cut(shell, side(inside, width - 1.1, INK, 0, 0, lean))
    if windows:
        cut(shell, side(windows, width + 4, INK, 0))
    y1, z1, y2, z2, w = screen
    cut(shell, pane(y1, z1, y2, z2, w - 0.3, INK, 2.2, 0, 0))

def side_glass(points, width, lean=None):
    """The two side windows as thin sheets, with nothing between them."""
    ob = side(points, width, GLASS, 0, 0, lean)
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if abs(f.normal.x) < 0.5], context="FACES")
    bm.to_mesh(ob.data)
    bm.free()
    return ob

def arches(ob, spots, r, width):
    for y, z in spots:
        cut(ob, disc((0, y, z), r, width, INK, 0))

# ----------------------------------------------------------------- vehicles
def bicycle():
    paint = mat("BikeMint", "56C7A6", 0.4, 0, 0, 0.4)
    global GROUP
    R = 1.85
    front, back = 3.3, -1.9
    for name, y in (("WheelFront", front), ("WheelBack", back)):
        GROUP = name
        ring((0, y, R + 0.2), R, 0.2, TYRE)
        ring((0, y, R + 0.2), R - 0.24, 0.09, CHROME, 40, 8)
        for i in range(12):
            a = 2 * math.pi * i / 12
            rod((0.08 * (-1) ** i, y, R + 0.2), (0, y + math.cos(a) * (R - 0.25), R + 0.2 + math.sin(a) * (R - 0.25)), 0.03, CHROME, 6)
        disc((0, y, R + 0.2), 0.2, 0.5, STEEL, 0.04, 16)
    GROUP = "Body"
    hub = R + 0.2
    crank, saddle, head, neck = (0, 0.35, 1.75), (0, -0.55, 4.5), (0, 2.45, 4.6), (0, 2.62, 3.9)
    for a, b, r in ((crank, saddle, .17), (crank, neck, .2), ((0, -0.42, 4.1), head, .17)):
        rod(a, b, r, paint)
    for x in (-0.27, 0.27):
        rod((x, back, hub), (x * 0.6, -0.42, 4.05), 0.09, paint)
        rod((x, back, hub), (x * 0.6, 0.35, 1.75), 0.1, paint)
        rod((x, front, hub), (x, 2.72, 3.75), 0.11, CHROME)
    rod((-0.27, 2.72, 3.75), (0.27, 2.72, 3.75), 0.13, CHROME)
    rod((0, 2.72, 3.7), (0, 2.28, 5.3), 0.13, CHROME)
    # Bars, grips, bell.
    rod((-0.85, 2.3, 5.45), (0.85, 2.3, 5.45), 0.1, CHROME)
    for s in (-1, 1):
        rod((s * 0.85, 2.3, 5.45), (s * 1.45, 1.55, 5.6), 0.1, CHROME)
        rod((s * 1.38, 1.65, 5.58), (s * 1.62, 1.1, 5.66), 0.16, SEAT, 12, 0.04)
        rod((s * 0.2, 0.35, 1.75), (s * 0.45, 0.35 + s * 0.6, 1.75 - s * 0.35), 0.08, STEEL)
        box((0.6, 0.45, 0.16), (s * 0.72, 0.35 + s * 0.62, 1.75 - s * 0.36), INK, 0.05)
    ball((0.55, 2.22, 5.62), 0.2, CHROME, (1, 1, 0.7))
    disc((0.18, 0.35, 1.75), 0.55, 0.08, STEEL, 0.02, 24)
    box((0.06, 2.3, 0.06), (0.22, -0.78, 2.35), INK, 0.01, (-3, 0, 0))
    box((0.06, 2.3, 0.06), (0.22, -0.78, 1.55), INK, 0.01, (-14, 0, 0))
    # Saddle, patched with tape.
    side([(-1.35, 4.5), (-1.3, 4.85), (-0.5, 4.8), (0.3, 4.72), (0.32, 4.55), (-0.4, 4.45)], 0.85, SEAT, 0.14)
    box((0.9, 0.3, 0.12), (0, -0.85, 4.83), TAPE, 0.03, (0, 0, 14))
    # Basket on the front: a wire box that is never quite straight.
    def rail(a, b, r=0.055, m=WOOD):
        t = Matrix.Translation((0, 3.75, 4.35)) @ Matrix.Rotation(rad(5), 4, "Y")
        rod(t @ Vector(a), t @ Vector(b), r, m, 8)
    for z, w, d in ((0, .75, .55), (0.55, .87, .67), (1.1, 1.0, .8)):
        for a, b in (((-w, -d, z), (w, -d, z)), ((w, -d, z), (w, d, z)), ((w, d, z), (-w, d, z)), ((-w, d, z), (-w, -d, z))):
            rail(a, b, 0.09 if z == 1.1 else 0.055)
    for i in range(6):
        f = -1 + 2 * i / 5
        for s in (-1, 1):
            rail((f * .75, s * .55, 0), (f * 1.0, s * .8, 1.1))
            rail((s * .75, f * .55, 0), (s * 1.0, f * .8, 1.1))
        rail((f * .75, -.55, 0), (f * .75, .55, 0))
    rod((0, 2.5, 4.6), (0, 3.3, 4.5), 0.08, STEEL)
    ball((0, 3.05, 4.0), 0.24, LAMP)
    # Trailer: a crate on two borrowed wheels, tied on with a bent bar.
    rod((0, back - 0.1, 2.9), (0, -4.0, 2.75), 0.1, STEEL)
    rod((0, -0.5, 3.6), (0, back - 0.1, 2.9), 0.1, STEEL)
    rod((0, -4.0, 2.75), (0, -5.2, 2.7), 0.1, STEEL)
    for i in range(5):
        box((1.04, 8.4, 0.16), (-2.16 + i * 1.08, -8.8, 2.82), WOOD if i % 2 else WOOD2, 0.04)
    for i, z in enumerate((3.25, 3.9, 4.55)):
        for s in (-1, 1):
            box((0.16, 8.5, 0.52), (s * 2.72, -8.8, z), WOOD if (i + s) % 2 else WOOD2, 0.04, (0.7 * s * (i - 1), 0, 0))
        for y in (-13.0, -4.6):
            box((5.34, 0.16, 0.52), (0, y, z), WOOD2 if i % 2 else WOOD, 0.04, (0, 1.6 * (i - 1), 0))
    for x in (-2.54, 2.54):
        for y in (-12.82, -4.78):
            box((0.3, 0.3, 2.25), (x, y, 3.85), WOOD2, 0.05)
    box((1.3, 0.1, 0.5), (0.5, -13.11, 3.9), TAPE, 0.03, (0, 20, 0))
    ball((-1.6, -13.05, 2.78), 0.2, TAIL, (1, 0.5, 1))
    rod((-3.1, -8.9, 1.4), (3.1, -8.9, 1.4), 0.12, STEEL)
    for x in (-2.2, 2.2):
        box((0.25, 0.7, 1.4), (x, -8.9, 2.1), STEEL, 0.05)
    wheel("WheelTrailerL", -3.1, -8.9, 1.4, 0.45, AMBER, 5, 0.5)
    wheel("WheelTrailerR", 3.1, -8.9, 1.4, 0.45, CHROME, 5, 0.6)
    # A flag, because nobody can see this thing coming.
    rod((2.5, -12.8, 4.85), (2.5, -13.05, 8.2), 0.05, CREAM, 8)
    side([(-13.05, 8.2), (-12.98, 7.3), (-14.4, 7.55)], 0.06, mat("Flag", "FF8A33"), 0, 2.5)

def saloon():
    paint = mat("SaloonSand", "D9BE7C", 0.5, 0, 0, 0.3)
    door = mat("SaloonDoor", "6FA8C9", 0.5, 0, 0, 0.3)
    W = 8.2
    low = side([(-11.5, 1.5), (-11.8, 2.5), (-11.6, 4.35), (-4.5, 4.35), (3.6, 4.35), (8.2, 3.95), (8.8, 3.2), (8.7, 1.5)], W, paint, 0.28)
    spots = ((-8.3, 1.55), (5.6, 1.55))
    arches(low, spots, 1.95, W + 1)
    cut(low, box((W - 1.3, 6.1, 3.4), (0, -8.1, 4.4), INK, 0))
    cut(low, box((W - 1.3, 7.0, 3.4), (0, -0.8, 4.2), INK, 0))
    box((W - 1.5, 18.6, 1.0), (0, -1.6, 1.9), INK, 0.1)
    box((W - 1.2, 6.2, 0.35), (0, -8.1, 2.875), WOOD2, 0.03)
    lean = (4.2, 7.0, 0.82)
    cab = side([(-4.9, 4.2), (-3.5, 6.9), (1.1, 7.0), (3.7, 4.2)], W - 0.5, paint, 0.25, 0, lean)
    open_cab(cab, [(-4.4, 4.1), (-3.2, 6.55), (0.9, 6.65), (3.2, 4.1)], W - 0.5, lean, None, (3.38, 4.75, 1.38, 6.6, W - 1.9))
    for w in ([(-3.9, 4.65), (-3.0, 6.35), (-1.35, 6.4), (-1.35, 4.65)], [(-0.75, 4.65), (-0.75, 6.4), (0.9, 6.45), (2.6, 4.65)]):
        cut(cab, side(w, W + 4, INK, 0))
    cut(cab, pane(-4.65, 4.85, -3.68, 6.45, W - 2.2, INK, 1.4, 0, 0))
    # Windows sit just proud of the body.
    side_glass([(-4.0, 4.55), (-3.05, 6.45), (-1.25, 6.5), (-1.25, 4.55)], W - 0.46, lean)
    side_glass([(-0.85, 4.55), (-0.85, 6.5), (0.95, 6.55), (2.75, 4.55)], W - 0.46, lean)
    pane(3.38, 4.55, 1.38, 6.7, W - 1.9)
    pane(-4.65, 4.7, -3.68, 6.55, W - 1.9)
    # Odd door on one side only, and rust creeping up from the sills.
    side([(-0.95, 1.95), (-0.95, 4.2), (3.0, 4.2), (3.0, 1.95)], 0.2, door, 0.06, W / 2)
    side([(-0.95, 1.95), (-0.95, 4.2), (3.0, 4.2), (3.0, 1.95)], 0.14, paint, 0.05, -W / 2)
    for s in (-1, 1):
        box((0.12, 0.75, 0.2), (s * (W / 2 + 0.14), -0.3, 3.6), CHROME, 0.04)
        box((0.14, 6.6, 0.4), (s * (W / 2), 0, 1.7), RUST, 0.05)
        box((0.7, 0.35, 0.55), (s * (W / 2 + 0.15), 3.1, 4.8), INK, 0.1)
    box((0.1, 1.3, 0.8), (W / 2 + 0.02, -10.95, 2.75), RUST, 0.04, (24, 0, 0))
    box((0.1, 1.0, 0.7), (-W / 2 - 0.02, 7.5, 2.9), RUST, 0.04, (-18, 0, 0))
    # Face: one lamp shines, the other is taped over.
    box((3.6, 0.2, 0.9), (0, 8.75, 2.95), INK, 0.08)
    for i in range(4):
        box((3.4, 0.12, 0.08), (0, 8.87, 2.65 + i * 0.2), CHROME, 0.02)
    for s in (-1, 1):
        rod((s * 2.75, 8.4, 2.98), (s * 2.75, 8.95, 2.98), 0.62, CHROME, 28, 0.08)
        rod((s * 2.75, 8.6, 2.98), (s * 2.75, 9.05, 2.98), 0.48, LAMP if s < 0 else INK, 28, 0.08)
    box((1.3, 0.08, 0.24), (2.75, 9.08, 2.98), TAPE, 0.02, (0, 42, 0))
    box((1.3, 0.08, 0.24), (2.75, 9.1, 2.98), TAPE, 0.02, (0, -42, 0))
    box((W + 0.3, 0.55, 0.55), (0, 8.95, 1.75), CHROME, 0.16, (0, 3.5, 0))
    box((W + 0.3, 0.55, 0.55), (0, -11.85, 1.8), CHROME, 0.16)
    box((1.9, 0.1, 0.65), (0.2, -12.16, 1.85), CREAM, 0.04, (0, -9, 0))
    for s in (-1, 1):
        box((1.1, 0.25, 0.75), (s * 3.2, -11.72, 3.1), TAIL, 0.08)
    rod((-2.2, -11.0, 1.1), (-2.2, -12.4, 0.85), 0.2, RUST, 16, 0.03)
    # The boot no longer shuts.
    global GROUP
    GROUP = "Fix"
    box((W - 1.2, 3.0, 0.28), (0, -5.55, 5.75), paint, 0.12, (-72, 0, 0))
    rod((2.9, -5.0, 4.3), (2.9, -5.6, 5.4), 0.07, STEEL, 8)
    GROUP = "Body"
    # Roof rack, with rails to keep things on it.
    for s in (-1, 1):
        for z in (7.55, 8.35):
            rod((s * 3.4, -4.0, z), (s * 3.4, 1.7, z), 0.13, STEEL)
        for y in (-3.6, -1.15, 1.3):
            rod((s * 2.8, y, 6.85), (s * 3.3, y, 7.5), 0.1, STEEL)
            rod((s * 3.4, y, 7.55), (s * 3.4, y, 8.35), 0.1, STEEL)
    for y in (-4.0, 1.7):
        rod((-3.4, y, 8.35), (3.4, y, 8.35), 0.13, STEEL)
    for i in range(6):
        rod((-3.4, -4.0 + i * 1.14, 7.55), (3.4, -4.0 + i * 1.14, 7.55), 0.1, STEEL)
    for i, (n, x, y) in enumerate((("WheelFL", -1, 5.6), ("WheelFR", 1, 5.6), ("WheelBL", -1, -8.3), ("WheelBR", 1, -8.3))):
        wheel(n, x * (W / 2 - 0.1), y, 1.55, 1.05, INK if i == 1 else CHROME, 5, 0.58)

def pickup():
    paint = mat("PickupOrange", "FF7A30", 0.35, 0, 0, 0.6)
    dark = mat("PickupDark", "CE541C", 0.4)
    W = 8.8
    low = side([(-10.4, 2.1), (-10.5, 5.1), (3.6, 5.1), (8.6, 4.9), (9.6, 4.3), (9.8, 2.1)], W, paint, 0.3)
    spots = ((-6.3, 2.0), (6.3, 2.0))
    arches(low, spots, 2.4, W + 1)
    cut(low, box((W - 1.1, 10.6, 4), (0, -4.7, 5.35), INK, 0))
    box((W - 1.6, 18.6, 1.3), (0, -0.2, 2.6), INK, 0.1)
    for i in range(6):
        box((1.18, 10.4, 0.2), (-3.1 + i * 1.24, -4.7, 3.45), WOOD if i % 2 else WOOD2, 0.03)
    lean = (5.0, 8.3, 0.88)
    cab = side([(0.75, 4.95), (0.85, 8.2), (3.4, 8.3), (5.9, 4.95)], W - 0.4, paint, 0.3, 0, lean)
    cut(low, box((W - 1.4, 3.9, 4), (0, 3.2, 5.6), INK, 0))
    open_cab(cab, [(1.25, 4.8), (1.3, 7.8), (3.2, 7.85), (5.3, 4.8)], W - 0.4, lean, [(1.55, 5.45), (1.6, 7.5), (3.15, 7.55), (4.7, 5.45)], (5.55, 5.6, 3.68, 7.85, W - 2.1))
    cut(cab, box((5.1, 1.6, 1.6), (0, 0.9, 6.6), INK, 0))
    side_glass([(1.4, 5.35), (1.45, 7.6), (3.2, 7.65), (4.9, 5.35)], W - 0.36, lean)
    pane(5.55, 5.4, 3.68, 7.95, W - 2.1)
    box((5.4, 0.12, 1.9), (0, 0.74, 6.6), GLASS, 0.05)
    box((W - 0.9, 2.5, 0.25), (0, 2.1, 8.4), CREAM, 0.1)
    for i in range(5):
        rod((-2.4 + i * 1.2, 3.15, 8.68), (-2.4 + i * 1.2, 3.35, 8.68), 0.24, AMBER, 16, 0.05)
    # Chunky arch lips, stripe, side steps.
    for s in (-1, 1):
        for y, z in spots:
            lip = rod((s * (W / 2 - 0.2), y, z), (s * (W / 2 + 0.35), y, z), 2.65, INK, 36, 0.1)
            cut(lip, disc((0, y, z), 2.35, W + 4, INK, 0))
            cut(lip, box((W + 4, 8, 3), (0, y, z - 1.62), INK, 0))
        box((0.1, 6.0, 0.4), (s * (W / 2 + 0.02), -0.0, 3.9), CREAM, 0.03)
        box((0.8, 6.4, 0.3), (s * (W / 2 + 0.2), 0, 1.75), STEEL, 0.08)
        box((0.14, 0.95, 0.24), (s * (W / 2 + 0.05), 1.7, 4.6), CHROME, 0.05)
        box((1.0, 0.45, 1.0), (s * (W / 2 + 0.35), 5.0, 5.9), INK, 0.14)
        box((0.5, 10.6, 0.22), (s * (W / 2 - 0.28), -5.0, 5.16), INK, 0.06)
        box((1.5, 0.3, 1.1), (s * 3.2, 9.72, 3.85), LAMP, 0.14)
        box((0.8, 0.25, 1.3), (s * 3.75, -10.5, 3.9), TAIL, 0.1)
    box((4.4, 0.25, 1.1), (0, 9.72, 3.85), INK, 0.1)
    for i in range(3):
        box((4.2, 0.14, 0.12), (0, 9.86, 3.5 + i * 0.34), CHROME, 0.03)
    box((W + 0.5, 0.9, 0.9), (0, 9.95, 2.35), STEEL, 0.24)
    box((W + 0.3, 0.8, 0.7), (0, -10.7, 2.4), STEEL, 0.2)
    box((5.6, 0.16, 1.0), (0, -10.5, 4.1), dark, 0.06)
    box((2.2, 0.1, 0.7), (0, -10.62, 3.95), CREAM, 0.04)
    for n, x, y in (("WheelFL", -1, 6.3), ("WheelFR", 1, 6.3), ("WheelBL", -1, -6.3), ("WheelBR", 1, -6.3)):
        wheel(n, x * (W / 2 + 0.2), y, 2.05, 1.5, CREAM, 6, 0.52)

def van():
    paint = mat("VanBlue", "3F9BFF", 0.35, 0, 0, 0.6)
    W = 9.6
    low = side([(-11.6, 2.0), (-11.7, 9.2), (3.4, 9.3), (6.9, 5.9), (10.2, 5.0), (10.7, 4.1), (10.6, 2.0)], W, paint, 0.4)
    spots = ((-7.2, 1.95), (7.2, 1.95))
    arches(low, spots, 2.45, W + 1)
    # The whole roof is gone behind the cab, so things drop straight in.
    cut(low, box((W - 1.1, 13.2, 8), (0, -4.55, 7.2), INK, 0))
    box((W - 1.5, 20.4, 1.3), (0, -0.4, 2.45), INK, 0.1)
    for i in range(7):
        box((1.14, 13.0, 0.24), (-3.6 + i * 1.2, -4.55, 3.33), WOOD if i % 2 else WOOD2, 0.03)
    # Front cab glass.
    open_cab(low, [(2.55, 3.6), (2.55, 8.75), (3.3, 8.75), (6.3, 5.6), (6.3, 3.6)], W, None, [(2.95, 6.0), (2.95, 8.3), (3.25, 8.3), (5.7, 6.0)], (6.62, 6.3, 3.72, 8.8, W - 1.5))
    side_glass([(2.8, 5.9), (2.8, 8.4), (3.3, 8.4), (5.9, 5.9)], W + 0.05)
    pane(6.62, 6.12, 3.72, 8.95, W - 1.5, None, 0.12, 0.04)
    # Cream swoosh and rim.
    for s in (-1, 1):
        side([(-11.3, 5.0), (-11.3, 5.95), (1.0, 5.4), (6.5, 4.6), (6.5, 4.1), (0.5, 4.6)], 0.12, CREAM, 0.03, s * (W / 2 + 0.02))
        box((0.75, 13.6, 0.35), (s * (W / 2 - 0.28), -4.7, 9.25), INK, 0.1)
        box((0.1, 0.12, 4.6), (s * (W / 2 + 0.02), 2.2, 6.0), INK, 0.02)
        box((0.16, 1.0, 0.26), (s * (W / 2 + 0.06), 3.0, 5.1), CHROME, 0.05)
        box((1.0, 0.5, 1.3), (s * (W / 2 + 0.4), 6.3, 6.6), INK, 0.16)
        side([(8.8, 3.9), (9.2, 4.9), (10.4, 4.6), (10.75, 3.9)], 1.9, LAMP, 0.12, s * 3.75)
        box((0.7, 0.25, 2.2), (s * 4.25, -11.65, 4.85), TAIL, 0.1)
        for z in (3.4, 5.5):
            box((0.3, 0.3, 0.8), (s * 4.55, -11.75, z), STEEL, 0.06)
        box((0.7, 8.6, 0.35), (s * (W / 2 + 0.05), 0, 1.75), INK, 0.1)
    box((W - 0.4, 0.75, 0.35), (0, -11.35, 9.25), INK, 0.1)
    box((W - 0.4, 0.75, 0.35), (0, 2.05, 9.3), INK, 0.1)
    box((0.12, 0.16, 5.6), (0, -11.7, 6.0), INK, 0.03)
    for s in (-1, 1):
        box((0.22, 0.2, 1.0), (s * 0.6, -11.8, 5.4), CHROME, 0.05)
    box((4.4, 0.25, 0.9), (0, 10.68, 3.7), INK, 0.12)
    ball((0, 10.75, 4.45), 0.36, CHROME, (1, 0.4, 1))
    box((W + 0.4, 0.95, 1.0), (0, 10.6, 2.35), INK, 0.28)
    box((W + 0.3, 0.8, 0.8), (0, -11.8, 2.3), INK, 0.22)
    box((2.2, 0.1, 0.7), (0, 11.12, 2.4), CREAM, 0.04)
    box((2.2, 0.1, 0.7), (0, -12.24, 2.4), CREAM, 0.04)
    for n, x, y in (("WheelFL", -1, 7.2), ("WheelFR", 1, 7.2), ("WheelBL", -1, -7.2), ("WheelBR", 1, -7.2)):
        wheel(n, x * (W / 2 + 0.15), y, 1.95, 1.4, CHROME, 6, 0.55)

def truck():
    paint = mat("TruckRed", "EE4540", 0.32, 0, 0, 0.7)
    dark = mat("TruckDark", "B92B32", 0.4)
    W = 11.4
    # Frame.
    for s in (-1, 1):
        box((0.9, 30.5, 1.0), (s * 2.2, -1.2, 3.1), INK, 0.1)
    # Bonneted cab.
    bonnet = side([(8.6, 2.4), (8.6, 7.0), (14.0, 6.6), (14.8, 5.8), (14.9, 2.4)], W - 3.4, paint, 0.4)
    cab = side([(3.3, 2.6), (3.3, 11.2), (7.4, 11.3), (8.9, 7.0), (9.0, 2.6)], W - 0.8, paint, 0.4, 0, (7.0, 11.3, 0.92))
    open_cab(cab, [(3.8, 5.1), (3.8, 10.8), (7.1, 10.85), (8.45, 7.0), (8.45, 5.1)], W - 0.8, (7.0, 11.3, 0.92), [(4.45, 7.35), (4.45, 10.15), (7.0, 10.2), (8.0, 7.35)], (8.78, 7.55, 7.55, 10.7, W - 2.3))
    for ob in (bonnet, cab):
        cut(ob, disc((0, 11.3, 2.3), 2.7, W + 4, INK, 0))
    side_glass([(4.3, 7.2), (4.3, 10.3), (7.1, 10.35), (8.2, 7.2)], W - 0.76, (7.0, 11.3, 0.92))
    pane(8.78, 7.35, 7.55, 10.85, W - 2.3, None, 0.12, 0.05)
    box((W - 1.4, 3.6, 0.3), (0, 5.4, 11.4), CREAM, 0.12)
    for i in range(5):
        ball((-3.6 + i * 1.8, 6.7, 11.7), 0.3, AMBER)
    # Mudguards over the front wheels.
    for s in (-1, 1):
        x = s * (W / 2 - 1.05)
        guard = rod((x - 1.0, 11.3, 2.3), (x + 1.0, 11.3, 2.3), 3.1, dark, 40, 0.14)
        cut(guard, disc((0, 11.3, 2.3), 2.65, W + 6, INK, 0))
        cut(guard, box((W + 6, 9, 4), (0, 11.3, 0.75), INK, 0))
        rod((s * 3.4, 14.5, 5.0), (s * 3.4, 15.05, 5.0), 0.75, CHROME, 28, 0.1)
        rod((s * 3.4, 14.7, 5.0), (s * 3.4, 15.15, 5.0), 0.58, LAMP, 28, 0.08)
        # Exhaust stacks.
        rod((s * 4.9, 2.6, 3.0), (s * 4.9, 2.6, 13.2), 0.42, CHROME, 24, 0.05)
        rod((s * 4.9, 2.6, 5.0), (s * 4.9, 2.6, 9.6), 0.62, STEEL, 24, 0.08)
        rod((s * 4.9, 2.6, 13.1), (s * 4.9, 2.2, 13.9), 0.42, CHROME, 24, 0.05)
        box((1.0, 0.5, 2.2), (s * (W / 2 + 0.3), 8.2, 8.7), INK, 0.16)
        box((0.16, 1.1, 0.28), (s * (W / 2 - 0.36), 4.5, 6.3), CHROME, 0.05)
        box((0.1, 5.2, 0.5), (s * (W / 2 - 0.38), 6.1, 5.4), CREAM, 0.03)
        # Fuel tank and step.
        rod((s * 4.6, 3.2, 2.7), (s * 4.6, 7.4, 2.7), 1.05, CHROME, 28, 0.14)
        for y in (4.2, 6.4):
            rod((s * 4.6, y - 0.12, 2.7), (s * 4.6, y + 0.12, 2.7), 1.1, INK, 28, 0.02)
    box((5.2, 0.3, 3.2), (0, 14.85, 4.6), CHROME, 0.12)
    for i in range(7):
        box((0.34, 0.2, 2.8), (-2.1 + i * 0.7, 15.0, 4.6), INK, 0.05)
    box((W - 0.4, 1.0, 1.2), (0, 15.3, 2.4), CHROME, 0.3)
    box((2.3, 0.1, 0.75), (0, 15.83, 2.4), CREAM, 0.04)
    # Flat bed with tall slatted sides.
    box((W, 18.4, 0.7), (0, -7.4, 4.6), dark, 0.12)
    for i in range(8):
        box((1.3, 18.1, 0.14), (-4.62 + i * 1.32, -7.4, 5.0), WOOD if i % 2 else WOOD2, 0.03)
    for i in range(4):
        z = 5.7 + i * 1.25
        for s in (-1, 1):
            box((0.3, 18.2, 0.95), (s * (W / 2 - 0.2), -7.4, z), WOOD if i % 2 else WOOD2, 0.07)
        for y in (-16.35, 1.65):
            box((W - 0.7, 0.3, 0.95), (0, y, z), WOOD2 if i % 2 else WOOD, 0.07)
    for i in range(5):
        for s in (-1, 1):
            box((0.32, 0.6, 5.6), (s * (W / 2 + 0.06), -15.9 + i * 4.35, 7.5), paint, 0.08)
    for x in (-3.4, 0, 3.4):
        box((0.6, 0.32, 5.6), (x, -16.56, 7.5), paint, 0.08)
    box((W, 0.5, 0.8), (0, -16.5, 4.5), INK, 0.1)
    for s in (-1, 1):
        box((1.5, 0.25, 0.6), (s * 4.4, -16.8, 4.5), TAIL, 0.08)
        box((2.0, 0.14, 2.2), (s * (W / 2 - 1.2), -15.6, 2.3), INK, 0.04)
        for y in (-13.5, -9.4, -5):
            ball((s * (W / 2 + 0.02), y, 4.6), 0.18, AMBER)
    for y in (-12.4, -7.6, 11.3):
        rod((-4, y, 2.3), (4, y, 2.3), 0.35, STEEL)
    for n, y in (("F", 11.3), ("M", -7.6), ("B", -12.4)):
        for l, s in (("L", -1), ("R", 1)):
            wheel("Wheel" + n + l, s * (W / 2 - 1.05), y, 2.3, 1.9, CHROME, 8, 0.56)

VEHICLES = [("1_bicycle", bicycle), ("2_saloon", saloon), ("3_pickup", pickup), ("4_van", van), ("5_truck", truck)]

# How the game may stretch each body. Between y1 and y2 it gets longer and
# everything behind moves back; behind yw it gets taller between z1 and z2.
# Inside those bands nothing may change shape: no arches, lamps or bevels.
SLICE = {
    "1_bicycle": dict(yw=-4.4, y1=-5.0, y2=-7.0, z1=3.0, z2=4.7),
    "2_saloon": dict(yw=-5.1, y1=-5.1, y2=-6.2, z1=3.55, z2=4.0),
    "3_pickup": dict(yw=0.5, y1=0.5, y2=-3.4, z1=4.67, z2=4.78),
    "4_van": dict(yw=1.9, y1=1.9, y2=-4.6, z1=6.0, z2=8.85),
    "5_truck": dict(yw=1.9, y1=1.2, y2=-2.4, z1=5.2, z2=9.9),
}

# ----------------------------------------------------------- build and bake
def settle(col, name):
    """Applies the modifiers and joins parts, one mesh per group and material."""
    bpy.context.view_layer.update()
    deps = bpy.context.evaluated_depsgraph_get()
    groups = {}
    for ob in list(col.objects):
        me = bpy.data.meshes.new_from_object(ob.evaluated_get(deps))
        me.transform(ob.matrix_world)
        groups.setdefault((ob["group"], ob.data.materials[0].name), []).append(me)
        bpy.data.objects.remove(ob)
    for ob in list(scene.objects):
        if ob.get("cutter"):
            bpy.data.objects.remove(ob)
    root = bpy.data.objects.new(name, None)
    col.objects.link(root)
    tris = 0
    for (group, material), meshes in groups.items():
        bm = bmesh.new()
        for me in meshes:
            bm.from_mesh(me)
        me = bpy.data.meshes.new(f"{group}_{material}")
        for f in bm.faces:
            f.material_index = 0
            f.smooth = True
        bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
        for e in bm.edges:
            e.smooth = len(e.link_faces) == 2 and e.calc_face_angle(0) < rad(40)
        bm.to_mesh(me)
        bm.free()
        me.materials.append(MATS[material])
        ob = bpy.data.objects.new(me.name, me)
        col.objects.link(ob)
        ob.parent = root
        tris += sum(len(p.vertices) - 2 for p in me.polygons)
    # Give every wheel one shared centre.
    for group in {g for g, _ in groups if g.startswith("Wheel")}:
        parts = [o for o in col.objects if o.type == "MESH" and o.name.startswith(group + "_")]
        pts = [v.co for o in parts for v in o.data.vertices]
        mid = Vector([(min(p[i] for p in pts) + max(p[i] for p in pts)) / 2 for i in range(3)])
        for o in parts:
            o.data.transform(Matrix.Translation(-mid))
            o.location = mid
    pts = [o.location + v.co for o in col.objects if o.type == "MESH" for v in o.data.vertices]
    lo = Vector([min(p[i] for p in pts) for i in range(3)])
    hi = Vector([max(p[i] for p in pts) for i in range(3)])
    print(f"BUILT {name} tris {tris} meshes {len(col.objects) - 1} size {tuple(round(v, 1) for v in hi - lo)} lowest {lo.z:.2f}", flush=True)
    return root, lo, hi

built = []
for name, make in VEHICLES:
    if ONLY and name not in ONLY and name[2:] not in ONLY:
        continue
    COL = bpy.data.collections.new(name)
    scene.collection.children.link(COL)
    GROUP = "Body"
    make()
    built.append((name, COL, *settle(COL, name)))

# ------------------------------------------------------------------- export
for name, col, root, lo, hi in built:
    bpy.ops.object.select_all(action="DESELECT")
    for o in col.objects:
        o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + ".glb"), use_selection=True, export_yup=True)

def clip(bm, axis, low, high):
    """Keeps only what lies between two planes across an axis."""
    way = [0, 0, 0]
    way[axis] = 1
    for at, sign in ((low, -1), (high, 1)):
        if at is not None:
            bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], dist=1e-5, plane_co=[at * w for w in way], plane_no=[sign * w for w in way], clear_outer=True)

def extent(points):
    lo = [min(p[i] for p in points) for i in range(3)]
    hi = [max(p[i] for p in points) for i in range(3)]
    # Blender (x, y, z) is Roblox (x, z, -y).
    size = (hi[0] - lo[0], hi[2] - lo[2], hi[1] - lo[1])
    mid = ((hi[0] + lo[0]) / 2, (hi[2] + lo[2]) / 2, -(hi[1] + lo[1]) / 2)
    return [round(v, 4) for v in size], [round(v, 4) for v in mid]

meta = {}
for name, col, root, lo, hi in built:
    cutting = SLICE[name]
    short = name[2:]
    out = bpy.data.collections.new("game_" + name)
    scene.collection.children.link(out)
    parts, wheels, seen = [], {}, {}
    def add(label, me, where):
        ob = bpy.data.objects.new(f"{short}_{label}", me)
        out.objects.link(ob)
        ob.location = where
        return ob
    for o in [o for o in col.objects if o.type == "MESH"]:
        group, material = o.name.split("_")[0], o.data.materials[0].name
        if group.startswith("Wheel"):
            size, mid = extent([v.co for v in o.data.vertices])
            kind = (group[-1], material, len(o.data.vertices), *[round(v, 2) for v in size])
            if kind not in seen:
                seen[kind] = f"{group}_{material}"
                add(seen[kind], o.data.copy(), o.location)
            place = extent([o.location, o.location])[1]
            wheels.setdefault(group, dict(at=place, parts=[]))["parts"].append(dict(mesh=f"{short}_{seen[kind]}", mat=material, size=size, at=mid))
            continue
        c = cutting
        zones = [("Front", c["yw"], None, None)] if group == "Body" else [("Front", None, None, None)]
        if group == "Body":
            for long, back, front in (("Head", c["y1"], c["yw"]), ("Mid", c["y2"], c["y1"]), ("Rear", None, c["y2"])):
                if front != back:
                    zones += [(long + "Low", back, front, (None, c["z1"])), (long + "Wall", back, front, (c["z1"], c["z2"])), (long + "Cap", back, front, (c["z2"], None))]
        for label, back, front, tall in zones:
            bm = bmesh.new()
            bm.from_mesh(o.data)
            clip(bm, 1, back, front)
            if tall:
                clip(bm, 2, *tall)
            if len(bm.faces) == 0:
                bm.free()
                continue
            me = bpy.data.meshes.new(f"{label}_{material}")
            bmesh.ops.triangulate(bm, faces=bm.faces)
            bm.to_mesh(me)
            bm.free()
            me.materials.append(MATS[material])
            if group == "Fix":
                label = "Fix"
            size, mid = extent([v.co for v in me.vertices])
            add(f"{label}_{material}", me, (0, 0, 0))
            parts.append(dict(mesh=f"{short}_{label}_{material}", zone="Front" if label == "Fix" else label, mat=material, size=size, at=mid))
    meta[short] = dict(front=round(hi.y, 3), back=round(lo.y, 3), slice=cutting, parts=parts, wheels=wheels)
    bpy.ops.object.select_all(action="DESELECT")
    for o in out.objects:
        o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, f"game_{short}.glb"), use_selection=True, export_yup=True)
    print("GAME", short, "meshes", len(out.objects), "tris", sum(len(o.data.polygons) for o in out.objects), "front", meta[short]["front"], "back", meta[short]["back"], flush=True)
    for o in list(out.objects):
        bpy.data.objects.remove(o)
if not ONLY:
    with open(os.path.join(OUT, "game_meta.json"), "w") as f:
        json.dump(meta, f, separators=(",", ":"))
if SAMPLES == 0:
    sys.exit()

# ------------------------------------------------------------------- studio
bpy.ops.mesh.primitive_plane_add(size=600)
floor = bpy.context.object
floor.data.materials.append(mat("Floor", "F6C9A0", 0.9))
world = bpy.data.worlds.new("World")
scene.world = world
world.use_nodes = True
world.node_tree.nodes["Background"].inputs[0].default_value = (0.80, 0.88, 1, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 0.55

def lamp(kind, energy, rot, size, color=(1, 1, 1)):
    d = bpy.data.lights.new("L", kind)
    d.energy, d.color = energy, color
    if kind == "SUN":
        d.angle = rad(size)
    o = bpy.data.objects.new("L", d)
    o.rotation_euler = [rad(a) for a in rot]
    scene.collection.objects.link(o)
lamp("SUN", 3.4, (48, 0, 38), 6, (1, 0.95, 0.86))
lamp("SUN", 0.7, (60, 0, -130), 30, (0.8, 0.88, 1))

cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
scene.collection.objects.link(cam)
scene.camera = cam
cam.data.lens = 60

scene.render.engine = "CYCLES"
prefs = bpy.context.preferences.addons["cycles"].preferences
prefs.compute_device_type = "OPTIX"
prefs.get_devices()
for d in prefs.devices:
    d.use = d.type == "OPTIX"
cy = scene.cycles
cy.device, cy.samples, cy.use_denoising, cy.max_bounces = "GPU", SAMPLES, True, 6
scene.view_settings.view_transform = "Standard"
scene.render.image_settings.file_format = "PNG"

def frame(objs, azimuth, height, margin):
    """Points the camera from an angle and backs off until everything fits."""
    pts = [o.matrix_world @ Vector(c) for o in objs for c in o.bound_box]
    lo = Vector([min(p[i] for p in pts) for i in range(3)])
    hi = Vector([max(p[i] for p in pts) for i in range(3)])
    mid = (lo + hi) / 2
    a, h = rad(azimuth), rad(height)
    way = Vector((math.sin(a) * math.cos(h), math.cos(a) * math.cos(h), math.sin(h)))
    q = (-way).to_track_quat("-Z", "Y")
    cam.rotation_euler = q.to_euler()
    tan_x = cam.data.sensor_width / 2 / cam.data.lens
    tan_y = tan_x * scene.render.resolution_y / scene.render.resolution_x
    inv = q.inverted()
    dist = 0
    for p in pts:
        v = inv @ (p - mid)
        dist = max(dist, abs(v.x) / tan_x + v.z, abs(v.y) / tan_y + v.z)
    cam.location = mid + way * dist * margin

def shoot(name, w, h):
    scene.render.resolution_x, scene.render.resolution_y = w, h

for name, col, root, lo, hi in built:
    for other in built:
        other[1].hide_render = other[0] != name
    objs = [o for o in col.objects if o.type == "MESH"]
    bpy.context.view_layer.update()
    for view, az, up in (("front", 38, 20), ("back", 142, 30)):
        shoot(name, 1000, 750)
        frame(objs, az, up, 1.08)
        scene.render.filepath = os.path.join(OUT, f"{name}_{view}.png")
        bpy.ops.render.render(write_still=True)
        print("SHOT", name, view, flush=True)

if len(built) == len(VEHICLES):
    x = 0
    objs = []
    for i, (name, col, root, lo, hi) in enumerate(built):
        col.hide_render = False
        x += hi.x - lo.x
        root.location.x = -(x - (hi.x - lo.x) / 2)
        root.location.y = -hi.y
        x += 4
        objs += [o for o in col.objects if o.type == "MESH"]
    bpy.context.view_layer.update()
    shoot("lineup", 1920, 900)
    frame(objs, 24, 20, 1.04)
    scene.render.filepath = os.path.join(OUT, "lineup.png")
    bpy.ops.render.render(write_still=True)
    print("SHOT lineup", flush=True)

bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "vehicles.blend"))
print("ALLDONE", flush=True)
