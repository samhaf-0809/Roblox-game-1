"""Builds the Lava Lab kit: textured road, rocks and industrial props.

blender -b --factory-startup -P build.py -- <absolute out folder> [piece ...]
Each piece gets colour, normal and roughness/metal maps baked from procedural
materials, then goes into kit_<piece>.glb. sheet.png shows whatever was built.

1 unit is 1 stud, the ground is z = 0 and +Y is along the road (-Z in Roblox).
"""
import bpy, bmesh, math, os, random, sys
import numpy as np
from mathutils import Matrix, Vector, noise

args = sys.argv[sys.argv.index("--") + 1:]
OUT, ONLY = args[0], args[1:]
rad = math.radians
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.engine = "CYCLES"
scene.cycles.samples = 16
prefs = bpy.context.preferences.addons["cycles"].preferences
for kind in ("OPTIX", "CUDA"):
    try:
        prefs.compute_device_type = kind
        prefs.get_devices()
        for d in prefs.devices:
            d.use = d.type == kind
        scene.cycles.device = "GPU"
        break
    except Exception:
        pass

# ---------------------------------------------------------------- materials
def lin(hexa):
    return tuple(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in (int(hexa[i:i + 2], 16) / 255 for i in (0, 2, 4))) + (1,)

class Mat:
    """A small node builder. col, rough, metal, bump and alpha are sockets or numbers."""
    def __init__(self, name):
        self.m = bpy.data.materials.new(name)
        self.m.use_nodes = True
        self.t = self.m.node_tree
        self.t.nodes.clear()
        self.bsdf = self.n("ShaderNodeBsdfPrincipled")
        self.out = self.n("ShaderNodeOutputMaterial")
        self.emit = self.n("ShaderNodeEmission")
        self.pos = self.n("ShaderNodeNewGeometry").outputs["Position"]
        self.col, self.rough, self.metal, self.alpha, self.height, self.depth = (0.5, 0.5, 0.5, 1), 0.8, 0.0, 1.0, None, 0.1

    def n(self, kind, **props):
        node = self.t.nodes.new(kind)
        for k, v in props.items():
            setattr(node, k, v)
        return node

    def put(self, socket, value):
        if isinstance(value, bpy.types.NodeSocket):
            self.t.links.new(value, socket)
        elif value is not None:
            socket.default_value = value

    def noise(self, scale, detail=6, rough=0.6, squash=(1, 1, 1), seed=0.0):
        m = self.n("ShaderNodeMapping")
        self.put(m.inputs["Vector"], self.pos)
        m.inputs["Scale"].default_value = squash
        m.inputs["Location"].default_value = (seed * 7.1, seed * 3.3, seed * 5.7)
        t = self.n("ShaderNodeTexNoise")
        self.put(t.inputs["Vector"], m.outputs[0])
        t.inputs["Scale"].default_value, t.inputs["Detail"].default_value, t.inputs["Roughness"].default_value = scale, detail, rough
        return t.outputs[0]

    def cells(self, scale, feature="F1", squash=(1, 1, 1), warp=0.0):
        v = self.pos
        if warp:
            w = self.n("ShaderNodeVectorMath", operation="MULTIPLY_ADD")
            t = self.n("ShaderNodeTexNoise")
            self.put(t.inputs["Vector"], self.pos)
            t.inputs["Scale"].default_value = 0.35
            self.put(w.inputs[0], t.outputs[1])
            w.inputs[1].default_value = (warp, warp, warp)
            self.put(w.inputs[2], self.pos)
            v = w.outputs[0]
        m = self.n("ShaderNodeMapping")
        self.put(m.inputs["Vector"], v)
        m.inputs["Scale"].default_value = squash
        t = self.n("ShaderNodeTexVoronoi", feature=feature)
        self.put(t.inputs["Vector"], m.outputs[0])
        t.inputs["Scale"].default_value = scale
        return t.outputs[0]

    def ramp(self, value, a, b, low=0.0, high=1.0):
        r = self.n("ShaderNodeMapRange", interpolation_type="SMOOTHSTEP")
        self.put(r.inputs[0], value)
        for i, x in enumerate((a, b, low, high)):
            r.inputs[i + 1].default_value = x
        return r.outputs[0]

    def math(self, op, a, b=0.0):
        m = self.n("ShaderNodeMath", operation=op)
        self.put(m.inputs[0], a)
        self.put(m.inputs[1], b)
        return m.outputs[0]

    def mix(self, k, a, b):
        m = self.n("ShaderNodeMix", data_type="RGBA")
        self.put(m.inputs[0], k)
        self.put(m.inputs[6], lin(a) if isinstance(a, str) else a)
        self.put(m.inputs[7], lin(b) if isinstance(b, str) else b)
        return m.outputs[2]

    def edges(self, a=0.52, b=0.6):
        """Where corners stick out."""
        return self.ramp(self.n("ShaderNodeNewGeometry").outputs["Pointiness"], a, b)

    def xyz(self, axis):
        s = self.n("ShaderNodeSeparateXYZ")
        self.put(s.inputs[0], self.pos)
        return s.outputs[axis]

    def done(self):
        self.put(self.bsdf.inputs["Base Color"], self.col)
        self.put(self.bsdf.inputs["Roughness"], self.rough)
        self.put(self.bsdf.inputs["Metallic"], self.metal)
        if self.height is not None:
            b = self.n("ShaderNodeBump")
            b.inputs["Distance"].default_value = self.depth
            b.inputs["Strength"].default_value = 1
            self.put(b.inputs["Height"], self.height)
            self.put(self.bsdf.inputs["Normal"], b.outputs[0])
        self.show("shaded")
        return self

    def show(self, what):
        if what == "shaded":
            self.put(self.out.inputs[0], self.bsdf.outputs[0])
            return
        value = {"col": self.col, "rough": self.rough, "metal": self.metal, "alpha": self.alpha}[what]
        for link in list(self.emit.inputs[0].links):
            self.t.links.remove(link)
        self.put(self.emit.inputs[0], value if isinstance(value, (bpy.types.NodeSocket, tuple)) else (value, value, value, 1))
        self.put(self.out.inputs[0], self.emit.outputs[0])

MATS = {}
def material(fn):
    def get(*a):
        key = (fn.__name__, *a)
        if key not in MATS:
            m = Mat("_".join(map(str, key)))
            fn(m, *a)
            MATS[key] = m.done()
        return MATS[key]
    return get

@material
def concrete(m, tone="8A847D"):
    grime = m.ramp(m.noise(0.35, 5, 0.65, (1, 1, 0.35)), 0.42, 0.68)
    fine = m.noise(5, 5, 0.7)
    base = m.mix(m.ramp(fine, 0.3, 0.7), tone, "A39C93")
    m.col = m.mix(m.math("MULTIPLY", grime, 0.65), base, "4A4440")
    m.col = m.mix(m.math("MULTIPLY", m.ramp(m.xyz(2), 1.4, 0.1), 0.55), m.col, "3B3533")
    pits = m.ramp(m.cells(2.6), 0.05, 0.16)
    m.height = m.math("ADD", m.math("MULTIPLY", pits, 0.5), m.math("MULTIPLY", fine, 0.6))
    m.depth, m.rough = 0.06, m.ramp(grime, 0, 1, 0.9, 0.72)

@material
def painted(m, tone, worn=0.5):
    rust = m.math("ADD", m.noise(0.8, 8, 0.68), m.math("MULTIPLY", m.edges(), 0.16))
    rust = m.ramp(rust, 0.72 - worn * 0.25, 0.78 - worn * 0.25)
    streak = m.ramp(m.noise(1.6, 5, 0.6, (1, 1, 0.08)), 0.5, 0.75)
    scuff = m.noise(9, 6, 0.75)
    paint = m.mix(m.math("MULTIPLY", streak, 0.6), tone, "5A3A2A")
    paint = m.mix(m.ramp(scuff, 0.55, 0.8, 0, 0.35), paint, "1E1B1A")
    m.col = m.mix(rust, paint, m.mix(m.noise(3.2, 6, 0.7), "3E1F12", "9A5228"))
    m.rough = m.ramp(rust, 0, 1, 0.42, 0.92)
    m.metal = m.ramp(rust, 0, 1, 0.25, 0.1)
    m.height = m.math("ADD", m.math("MULTIPLY", rust, m.noise(7, 4)), m.math("MULTIPLY", scuff, 0.1))
    m.depth = 0.05

@material
def steel(m, tone="8B8F96"):
    n = m.noise(2.2, 6, 0.65)
    m.col = m.mix(m.ramp(n, 0.4, 0.7), tone, "54565C")
    m.col = m.mix(m.ramp(m.math("ADD", m.noise(1.1, 7, 0.7, (1, 1, 1), 3), m.math("MULTIPLY", m.edges(), 0.05)), 0.6, 0.68), m.col, "6B3C22")
    m.rough = m.ramp(n, 0.3, 0.75, 0.28, 0.62)
    m.metal = 0.9
    m.height, m.depth = m.noise(6, 3), 0.015

@material
def dark(m):
    m.col, m.rough, m.metal = lin("1D1C1F"), 0.6, 0.2

@material
def lamp(m):
    m.col, m.rough = lin("FFE3B8"), 0.3

@material
def rock(m, a="5C5150", b="7E6D66"):
    big, fine = m.noise(0.55, 8, 0.65), m.noise(3.5, 8, 0.7)
    m.col = m.mix(m.ramp(big, 0.35, 0.65), a, b)
    m.col = m.mix(m.ramp(fine, 0.5, 0.75, 0, 0.7), m.col, "2F292A")
    m.col = m.mix(m.edges(0.51, 0.58), m.col, "A08E84")
    m.rough = m.ramp(fine, 0.3, 0.7, 0.72, 0.95)
    m.height = m.math("ADD", fine, m.math("MULTIPLY", m.ramp(m.cells(1.1, "DISTANCE_TO_EDGE", warp=1.4), 0, 0.06), 0.35))
    m.depth = 0.16

@material
def ember(m):
    crust = m.ramp(m.cells(0.9, "DISTANCE_TO_EDGE", warp=2.0), 0.02, 0.16)
    m.col = m.mix(crust, "FF6A1C", "2A1A18")
    m.rough = 0.9
    m.height, m.depth = crust, 0.3

@material
def asphalt(m, seed):
    grit = m.cells(9)
    speck = m.noise(14, 4, 0.8, seed=seed)
    wide = m.noise(0.12, 5, 0.6, seed=seed)
    base = m.mix(m.ramp(speck, 0.35, 0.75), "2C2B2E", "5B595B")
    base = m.mix(m.math("MULTIPLY", m.ramp(wide, 0.4, 0.65, 0, 0.6), m.ramp(m.math("ABSOLUTE", m.xyz(1)), 19.6, 14)), base, "474347")
    inside = m.ramp(m.math("ABSOLUTE", m.xyz(1)), 19.6, 14)
    # Darker, smoother lines where the tyres go.
    x = m.math("ABSOLUTE", m.xyz(0))
    track = None
    for at in (5.5, 11.5):
        t = m.ramp(m.math("ABSOLUTE", m.math("SUBTRACT", x, at)), 1.7, 0.6)
        track = t if track is None else m.math("MAXIMUM", track, t)
    track = m.math("MULTIPLY", track, m.mix(inside, (0.6,) * 3 + (1,), m.ramp(m.noise(0.5, 4, 0.6, (1, 0.12, 1), seed), 0.25, 0.6, 0.35, 0.9)))
    base = m.mix(track, base, "1D1C1F")
    # Worn edge lines.
    line = m.math("MULTIPLY", m.ramp(m.math("ABSOLUTE", m.math("SUBTRACT", x, 18.0)), 0.3, 0.22), m.ramp(m.noise(1.7, 7, 0.75, seed=seed + 2), 0.38, 0.52))
    base = m.mix(line, base, "B8B2A6")
    # Cracks fade out towards the ends of the tile, so tiles join.
    crack = m.ramp(m.cells(0.085, "DISTANCE_TO_EDGE", warp=5 + seed), 0.012, 0.002)
    crack = m.math("MULTIPLY", m.math("MULTIPLY", crack, inside), m.ramp(m.noise(0.1, 3, 0.5, seed=seed + 5), 0.4, 0.55))
    base = m.mix(crack, base, "0B0A0B")
    # Puddles: smooth, dark and see-through.
    # They dry up towards the ends rather than being cut off.
    wet = m.math("SUBTRACT", m.noise(0.085, 4, 0.5, (1, 0.7, 1), seed + 9), m.math("MULTIPLY", m.math("SUBTRACT", 1.0, inside), 0.3))
    pool, damp = m.ramp(wet, 0.52, 0.56), m.ramp(wet, 0.44, 0.54)
    base = m.mix(m.math("MULTIPLY", damp, 0.65), base, "121113")
    m.col = m.mix(pool, base, "17161A")
    m.rough = m.mix(pool, m.mix(damp, (0.88,) * 3 + (1,), (0.45,) * 3 + (1,)), (0.04,) * 3 + (1,))
    m.alpha = m.ramp(pool, 0.15, 0.9, 1.0, 0.38)
    dry = m.math("SUBTRACT", 1.0, pool)
    m.height = m.math("MULTIPLY", m.math("SUBTRACT", m.math("ADD", m.math("MULTIPLY", grit, 0.5), m.math("MULTIPLY", speck, 0.4)), crack), dry)
    m.depth = 0.12

# ------------------------------------------------------------------ helpers
PARTS = []
def add(bm, m, bevel=0.0, seg=2, smooth=True):
    me = bpy.data.meshes.new("part")
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new("part", me)
    scene.collection.objects.link(ob)
    me.materials.append(m.m)
    ob["smooth"] = smooth
    if bevel:
        b = ob.modifiers.new("Bevel", "BEVEL")
        b.width, b.segments, b.limit_method, b.angle_limit = bevel, seg, "ANGLE", rad(35)
    PARTS.append(ob)
    return ob

def box(size, at, m, bevel=0.0, rot=(0, 0, 0)):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1)
    bmesh.ops.scale(bm, vec=size, verts=bm.verts)
    ob = add(bm, m, min(bevel, min(size) * 0.4), 1)
    ob.location, ob.rotation_euler = at, [rad(a) for a in rot]
    return ob

def rod(a, b, r, m, verts=10, r2=None):
    a, b = Vector(a), Vector(b)
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=verts, radius1=r, radius2=r if r2 is None else r2, depth=(b - a).length)
    ob = add(bm, m)
    ob.matrix_world = Matrix.Translation((a + b) / 2) @ (b - a).to_track_quat("Z", "Y").to_matrix().to_4x4()
    return ob

def lathe(points, m, verts=32, at=(0, 0, 0)):
    bm = bmesh.new()
    rows = [[bm.verts.new((r * math.cos(2 * math.pi * i / verts), r * math.sin(2 * math.pi * i / verts), z)) for i in range(verts)] for r, z in points]
    for p, q in zip(rows, rows[1:]):
        for i in range(verts):
            bm.faces.new((p[i], p[(i + 1) % verts], q[(i + 1) % verts], q[i]))
    bm.faces.new(rows[-1])
    bm.faces.new(rows[0][::-1])
    ob = add(bm, m)
    ob.location = at
    return ob

def along(points, y0, y1, m, bevel=0.0, steps=1):
    """An (x, z) outline pushed out along the road."""
    bm = bmesh.new()
    rows = [[bm.verts.new((x, y0 + (y1 - y0) * s / steps, z)) for x, z in points] for s in range(steps + 1)]
    n = len(points)
    for p, q in zip(rows, rows[1:]):
        for i in range(n):
            bm.faces.new((p[i], p[(i + 1) % n], q[(i + 1) % n], q[i]))
    bm.faces.new(rows[0][::-1])
    bm.faces.new(rows[-1])
    return add(bm, m, bevel, 1)

def ibeam(a, b, wide, high, m, up=(0, 0, 1)):
    a, b = Vector(a), Vector(b)
    t = wide * 0.16
    w, h = wide / 2, high / 2
    pts = [(-w, -h), (w, -h), (w, -h + t), (t / 2, -h + t), (t / 2, h - t), (w, h - t), (w, h), (-w, h), (-w, h - t), (-t / 2, h - t), (-t / 2, -h + t), (-w, -h + t)]
    ob = along(pts, 0, (b - a).length, m)
    y = (b - a).normalized()
    x = y.cross(Vector(up)).normalized()
    z = x.cross(y)
    ob.matrix_world = Matrix.Translation(a) @ Matrix((x, y, z)).transposed().to_4x4()
    return ob

def bolts(places, r, m, axis=(0, 0, 1), long=0.12):
    for p in places:
        rod(p, Vector(p) + Vector(axis) * long, r, m, 6)

def crag(size, at, seed, subdiv=5, planes=16, m=None):
    """A boulder: a ball cut by random planes, then roughened."""
    rnd = random.Random(seed)
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=subdiv, radius=1)
    cuts = []
    for _ in range(planes):
        d = Vector((rnd.gauss(0, 1), rnd.gauss(0, 1), rnd.gauss(0, 0.8))).normalized()
        cuts.append((d, rnd.uniform(0.62, 0.92)))
    off = Vector((seed * 3.7, seed * 1.9, 0))
    for v in bm.verts:
        p = v.co.copy()
        for d, k in cuts:
            over = p.dot(d) - k
            if over > 0:
                p -= d * over * 0.94
        r = noise.fractal(p * 1.6 + off, 1.0, 2.0, 5) * 0.09 + abs(noise.noise(p * 3.2 + off)) * 0.07
        v.co = Vector((p.x * size[0], p.y * size[1], p.z * size[2])) * (1 + r)
    ob = add(bm, m or rock())
    ob.location = at
    ob.rotation_euler = (0, 0, rnd.uniform(0, 6))
    return ob

# ------------------------------------------------------------------- pieces
PIECES, SETUP = {}, {}
def piece(size=1024, tris=None):
    """tris: bake from the full mesh onto one reduced to this many triangles."""
    def wrap(fn):
        PIECES[fn.__name__] = fn
        SETUP[fn.__name__] = (size, tris)
        return fn
    return wrap

def tile(seed):
    bm = bmesh.new()
    bmesh.ops.create_grid(bm, x_segments=2, y_segments=2, size=1)
    bmesh.ops.scale(bm, vec=(19.4, 20, 1), verts=bm.verts)
    add(bm, asphalt(seed))

@piece(2048)
def roadA():
    tile(1.0)

@piece(2048)
def roadB():
    tile(4.0)

@piece(1024)
def barrier():
    c = concrete()
    along([(-1.3, 0), (1.3, 0), (1.3, 0.42), (0.78, 1.5), (0.5, 3.3), (-0.5, 3.3), (-0.78, 1.5), (-1.3, 0.42)], -6.93, 6.93, c, 0.09, 6)
    for y in (-4, 4):
        for s in (-1, 1):
            box((0.12, 1.7, 0.5), (s * 1.28, y, 0.25), dark())
            box((0.1, 0.5, 0.28), (s * 0.57, y, 2.9), painted("C98A1E", 0.3), 0.03, (0, s * 9, 0))
    for s in (-1, 1):
        box((0.5, 0.16, 2.2), (0, s * 6.9, 1.6), steel(), 0.04)
        rod((0, s * 6.95, 0.6), (0, s * 6.95, 3.45), 0.09, steel(), 8)

@piece(1024)
def container():
    tone = painted("8E3B26", 0.42)
    along([(-3.5, 0.3), (3.5, 0.3), (3.5, 0.9), (-3.5, 0.9)], -8.5, 8.5, tone)
    for s in (-1, 1):
        # Corrugated sides, from a zigzag seen from above.
        bm = bmesh.new()
        line, y, k = [], -8.1, 0
        while y < 8.1:
            for dy, dx in ((0, 0), (0.42, 0), (0.56, 0.28), (0.98, 0.28)):
                line.append((s * (3.45 - dx), y + dy))
            y += 1.12
        low = [bm.verts.new((a, b, 0.6)) for a, b in line]
        high = [bm.verts.new((a, b, 7.2)) for a, b in line]
        for i in range(len(line) - 1):
            bm.faces.new((low[i], low[i + 1], high[i + 1], high[i]))
        add(bm, tone, smooth=False)
        for z in (0.55, 7.25):
            box((0.4, 17, 0.5), (s * 3.4, 0, z), tone, 0.06)
    box((6.8, 16.6, 0.2), (0, 0, 7.3), tone)
    for a in (-1, 1):
        for b in (-1, 1):
            box((0.5, 0.5, 7), (a * 3.35, b * 8.3, 3.9), tone, 0.05)
            for z in (0.4, 7.4):
                box((0.62, 0.62, 0.55), (a * 3.35, b * 8.3, z), steel(), 0.06)
    box((6.4, 0.2, 6.4), (0, -8.2, 3.9), tone)
    for s in (-1, 1):
        box((3.05, 0.16, 6.3), (s * 1.56, 8.3, 3.9), tone, 0.05)
        for x in (0.6, 2.2):
            rod((s * x, 8.52, 0.7), (s * x, 8.52, 7.1), 0.09, steel(), 8)
            box((0.7, 0.16, 0.14), (s * x, 8.6, 3.2), steel())
        for z in (1.6, 3.9, 6.2):
            box((0.3, 0.3, 0.5), (s * 3.1, 8.42, z), steel(), 0.04)

@piece(512)
def barrel():
    prof = [(1.25, 0), (1.4, 0.05), (1.4, 0.2), (1.34, 0.28), (1.34, 1.3), (1.44, 1.4), (1.34, 1.5), (1.34, 2.5), (1.44, 2.6), (1.34, 2.7), (1.34, 3.72), (1.4, 3.8), (1.4, 3.95), (1.28, 4), (1.24, 3.88), (0.02, 3.88)]
    lathe(prof, painted("B0761C", 0.45), 24)
    rod((0.7, 0, 3.86), (0.7, 0, 4.02), 0.2, steel(), 10)
    rod((-0.8, 0.3, 3.86), (-0.8, 0.3, 3.98), 0.11, steel(), 8)

@piece(1024)
def tank():
    p = painted("8C867C", 0.5)
    lathe([(6.6, 0), (6.6, 0.8), (6.2, 0.9)], concrete(), 36)
    lathe([(5.7, 0.8), (5.7, 14.6), (5.5, 15.1), (4, 16), (1.8, 16.6), (0.05, 16.7)], p, 40)
    for z in (1.3, 4.6, 8, 11.4, 14.5):
        lathe([(5.72, z - 0.16), (5.92, z - 0.12), (5.92, z + 0.12), (5.72, z + 0.16)], steel(), 40)
    lathe([(1.1, 16.4), (1.1, 17.2), (1.25, 17.25), (1.25, 17.5), (0.1, 17.6)], steel(), 16)
    for s in (-0.8, 0.8):
        rod((-6.4, s, 0.9), (-6.4, s, 17.6), 0.1, steel(), 6)
        rod((-6.4, s, 17.6), (-4.6, s, 17.6), 0.1, steel(), 6)
    for i in range(16):
        rod((-6.4, -0.8, 1.6 + i), (-6.4, 0.8, 1.6 + i), 0.07, steel(), 6)
    for z in (5, 8, 11, 14, 17):
        pts = [(-6.4 + -1.5 * math.sin(math.pi * k / 6), -0.95 * math.cos(math.pi * k / 6), z) for k in range(7)]
        for a, b in zip(pts, pts[1:]):
            rod(a, b, 0.05, steel(), 5)
    pipe = painted("8A3A22", 0.5)
    rod((0, 5.4, 2.4), (0, 8, 2.4), 0.5, pipe, 14)
    rod((0, 7.9, 2.9), (0, 7.9, 0), 0.5, pipe, 14)
    rod((0, 6.2, 2.4), (0, 6.5, 2.4), 0.8, steel(), 14)
    rod((0, 7, 2.9), (0, 7, 3.7), 0.12, steel(), 6)
    rod((0, 7, 3.7), (0, 7, 3.82), 0.6, painted("A8281C", 0.3), 14)

@piece(512)
def lamppost():
    s = steel()
    lathe([(1, 0), (1, 1), (0.85, 1.12)], concrete(), 16)
    box((1.2, 1.2, 0.16), (0, 0, 1.2), s, 0.03)
    bolts([(a * 0.45, b * 0.45, 1.28) for a in (-1, 1) for b in (-1, 1)], 0.09, s)
    rod((0, 0, 1.2), (0, 0, 16.6), 0.32, s, 12, 0.2)
    pts = [(0, 0, 16.6), (0.5, 0, 17.6), (1.5, 0, 18.3), (3, 0, 18.7), (6, 0, 18.9)]
    for a, b in zip(pts, pts[1:]):
        rod(a, b, 0.17, s, 10)
    box((0.5, 0.3, 1.4), (0.3, 0, 3.4), s, 0.03)
    along([(5.1, 18.8), (5.4, 19.15), (7.6, 19.05), (8.3, 18.75), (8.1, 18.62), (5.2, 18.62)], -0.65, 0.65, dark(), 0.05)

@piece(1024)
def pipes():
    p, q = painted("93806E", 0.55), painted("A67A1E", 0.45)
    s = steel()
    rod((0, -15, 4.6), (0, 15, 4.6), 1.3, p, 24)
    rod((2.6, -15, 4), (2.6, 15, 4), 0.62, q, 16)
    for y in (-14.75, 14.75):
        rod((0, y - 0.25, 4.6), (0, y + 0.25, 4.6), 1.75, s, 24)
        rod((2.6, y - 0.18, 4), (2.6, y + 0.18, 4), 0.9, s, 16)
    for y in (-14.4, 14.4):
        for k in range(8):
            a = 2 * math.pi * k / 8
            d = 1 if y < 0 else -1
            rod((1.52 * math.cos(a), y, 4.6 + 1.52 * math.sin(a)), (1.52 * math.cos(a), y + d * 0.2, 4.6 + 1.52 * math.sin(a)), 0.13, s, 6)
    for y in (0,):
        for x in (-1.8, 3.6):
            ibeam((x, y, 0), (x, y, 5.7), 0.6, 0.6, s, (0, 1, 0))
            box((1.2, 1.2, 0.2), (x, y, 0.1), s)
        ibeam((-2.2, y, 3), (4, y, 3), 0.6, 0.5, s)
        lathe([(1.36, -0.25), (1.42, -0.25), (1.42, 0.25), (1.36, 0.25)], s, 24, (0, 0, 0)).matrix_world = Matrix.Translation((0, y, 4.6)) @ Matrix.Rotation(rad(90), 4, "X")

@piece(1024)
def pier():
    s = painted("7A4A34", 0.62)
    for x in (-9, 9):
        ibeam((x, 0, -27), (x, 0, -2.6), 1.6, 1.8, s, (0, 1, 0))
        box((2.6, 2.6, 0.4), (x, 0, -3), s, 0.05)
        for z in (-9, -17):
            box((1.9, 2.2, 1.4), (x, 0, z), s, 0.05)
    ibeam((-11, 0, -2.6), (11, 0, -2.6), 1.3, 1.8, s)
    for a, b in ((-9, 9), (9, -9)):
        ibeam((a, 0.2 if a < 0 else -0.2, -9), (b, 0.2 if a < 0 else -0.2, -17), 0.7, 0.8, s)
        ibeam((a, 0.2 if a < 0 else -0.2, -17), (b, 0.2 if a < 0 else -0.2, -26), 0.7, 0.8, s)
        ibeam((a, 0, -9), (a * 0.25, 0, -3.4), 0.6, 0.7, s)
    box((2.4, 2.4, 0.5), (0, 0, -13), s, 0.05)

@piece(512)
def girder():
    s = painted("7A4A34", 0.62)
    ibeam((0, -5, -1.9), (0, 5, -1.9), 1.2, 2.4, s)
    for y in (-4.6, -1.5, 1.6, 4.6):
        box((1.1, 0.14, 2.1), (0, y, -1.9), s)
    bolts([(0.12, -4 + k * 1.1, z) for k in range(8) for z in (-1.2, -2.6)], 0.11, steel(), (1, 0, 0), 0.1)
    box((1.2, 10, 0.3), (0, 0, -0.42), steel(), 0.04)
    box((0.3, 10, 0.18), (0.45, 0, -0.02), painted("C98A1E", 0.4), 0.03)

@piece(1024)
def gantry():
    s = steel()
    half = 23.6
    for x in (-half, half):
        box((4, 4, 1.8), (x, 0, 0.9), concrete(), 0.15)
        box((3, 3, 0.2), (x, 0, 1.85), s)
        for a in (-1, 1):
            for b in (-1, 1):
                rod((x + a, b, 1.8), (x + a, b, 21), 0.2, s, 8)
        for k in range(6):
            z = 2 + k * 3.15
            d = 1 if k % 2 else -1
            for b in (-1, 1):
                rod((x - d, b, z), (x + d, b, z + 3.15), 0.11, s, 6)
                rod((x + b, -d, z), (x + b, d, z + 3.15), 0.11, s, 6)
                rod((x - 1, b, z), (x + 1, b, z), 0.11, s, 6)
    for z in (13.8, 20.8):
        for b in (-1, 1):
            rod((-half - 1, b, z), (half + 1, b, z), 0.2, s, 8)
    n = 14
    for k in range(n):
        x0, x1 = -half + 2 * half * k / n, -half + 2 * half * (k + 1) / n
        z0, z1 = (13.8, 20.8) if k % 2 else (20.8, 13.8)
        rod((x0, 1, z0), (x1, 1, z1), 0.12, s, 6)
        rod((x0, -1, 20.8), (x1, 1, 20.8), 0.1, s, 6)
    along([(-half + 1.6, 14), (half - 1.6, 14), (half - 1.6, 20.6), (-half + 1.6, 20.6)], -1.35, -1.1, dark(), 0.05)
    for x in (-half + 1.6, half - 1.6):
        box((0.35, 0.5, 6.9), (x, -1.3, 17.3), s, 0.04)
    for x in (-15, -5, 5, 15):
        rod((x, -1, 20.8), (x, -3.4, 22), 0.09, s, 6)
        box((1.8, 0.9, 0.5), (x, -3.5, 21.9), dark(), 0.06, (-35, 0, 0))

@piece(1024, 700)
def rockA():
    crag((4.6, 3.9, 4), (0, 0, 1.7), 3)

@piece(1024, 700)
def rockB():
    crag((3.4, 5.2, 6.4), (0, 0, 2.6), 8, 5, 20)

@piece(1024, 1500)
def rocks():
    rnd = random.Random(4)
    crag((3.8, 3.3, 3.6), (0, 0, 1.2), 21)
    for i in range(7):
        a, r = i * 0.95, rnd.uniform(3.6, 6.4)
        k = rnd.uniform(0.7, 1.9)
        crag((k, k * 0.9, k), (r * math.cos(a), r * math.sin(a), k * 0.35), 30 + i, 4)

@piece(1024, 1900)
def ventring():
    rnd = random.Random(9)
    for i in range(11):
        a = 2 * math.pi * i / 11
        k = rnd.uniform(1.5, 2.5)
        crag((k, k * 1.1, k * 1.05), (4.4 * math.cos(a), 4.4 * math.sin(a), 0.4), 50 + i, 4)
    bm = bmesh.new()
    bmesh.ops.create_circle(bm, cap_ends=True, segments=24, radius=4)
    add(bm, ember()).location = (0, 0, 0.35)

@piece(1024)
def basalt():
    rnd = random.Random(2)
    r = 1.45
    for q in range(-3, 4):
        for s in range(-3, 4):
            x, y = r * 1.74 * (q + s / 2), r * 1.51 * s
            d = math.hypot(x, y)
            if d > 6.2 or rnd.random() < 0.12:
                continue
            h = max(0.8, 10.5 - d * 1.35 + rnd.uniform(-1.4, 1.4))
            ob = lathe([(r * 1.02, -1.5), (r * 0.97, h * 0.4), (r * 0.99, h * 0.7), (r * 0.94, h - 0.15), (r * 0.8, h)], rock("4C4546", "6E6260"), 6, (x, y, 0))
            ob["smooth"] = False
            ob.rotation_euler = (rnd.uniform(-0.03, 0.03), rnd.uniform(-0.03, 0.03), rad(30))

# ------------------------------------------------------------------- baking
def join(name):
    bpy.ops.object.select_all(action="DESELECT")
    for ob in PARTS:
        ob.select_set(True)
        for p in ob.data.polygons:
            p.use_smooth = bool(ob["smooth"])
    bpy.context.view_layer.objects.active = PARTS[0]
    bpy.ops.object.convert(target="MESH")
    bpy.ops.object.join()
    ob = bpy.context.object
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    ob.name = ob.data.name = name
    PARTS.clear()
    return ob

def image(name, size, data=False):
    img = bpy.data.images.new(name, size, size, alpha=True, float_buffer=False)
    if data:
        img.colorspace_settings.name = "Non-Color"
    return img

def bake(ob, img, kind, high=None):
    for slot in ob.material_slots:
        t = slot.material.node_tree
        node = t.nodes.get("BAKE") or t.nodes.new("ShaderNodeTexImage")
        node.name, node.image = "BAKE", img
        t.nodes.active = node
    bpy.ops.object.select_all(action="DESELECT")
    if high:
        high.select_set(True)
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    extra = dict(use_selected_to_active=True, cage_extrusion=0.5, max_ray_distance=1.4) if high else {}
    bpy.ops.object.bake(type=kind, margin=6, use_clear=True, **extra)

def pixels(img):
    a = np.empty(len(img.pixels), np.float32)
    img.pixels.foreach_get(a)
    return a.reshape(-1, 4)

def build(name):
    size, tris = SETUP[name]
    PIECES[name]()
    ob = join(name)
    high = None
    if tris:
        high = ob
        high.name = name + "_high"
        ob = high.copy()
        ob.data = high.data.copy()
        ob.name = ob.data.name = name
        scene.collection.objects.link(ob)
        bpy.context.view_layer.objects.active = ob
        d = ob.modifiers.new("Less", "DECIMATE")
        d.ratio = tris / sum(len(p.vertices) - 2 for p in ob.data.polygons)
        bpy.ops.object.select_all(action="DESELECT")
        ob.select_set(True)
        bpy.ops.object.modifier_apply(modifier="Less")
    else:
        bpy.context.view_layer.objects.active = ob
        ob.select_set(True)
        bpy.ops.object.shade_auto_smooth(angle=rad(40))
        bpy.ops.object.convert(target="MESH")
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.quads_convert_to_tris()
    if name.startswith("road"):
        bpy.ops.object.mode_set(mode="OBJECT")
        uv = ob.data.uv_layers.new(name="UVMap")
        for loop in ob.data.loops:
            v = ob.data.vertices[loop.vertex_index].co
            uv.data[loop.index].uv = (v.x / 38.8 + 0.5, v.y / 40 + 0.5)
    else:
        bpy.ops.uv.smart_project(angle_limit=rad(60), island_margin=0.004)
        bpy.ops.object.mode_set(mode="OBJECT")
    used = {s.material.name for s in ob.material_slots}
    mats = [m for m in MATS.values() if m.m.name in used]
    maps = {}
    for what in ("col", "rough", "metal", "alpha"):
        if what == "alpha" and not name.startswith("road"):
            continue
        for m in mats:
            m.show(what)
        maps[what] = image(name + what, size, what != "col")
        bake(ob, maps[what], "EMIT", high)
    for m in mats:
        m.show("shaded")
    normal = image(name + "_normal", size, True)
    bake(ob, normal, "NORMAL", high)
    ao = image(name + "ao", size, True)
    bake(ob, ao, "AO", high)
    col, shade = pixels(maps["col"]), pixels(ao)
    if not name.startswith("road"):
        col[:, :3] *= 0.4 + 0.6 * shade[:, :1]
    col[:, 3] = pixels(maps["alpha"])[:, 0] if "alpha" in maps else 1
    color = image(name + "_color", size)
    color.alpha_mode = "STRAIGHT"
    color.pixels.foreach_set(np.clip(col, 0, 1).ravel())
    orm = np.ones_like(col)
    orm[:, 1], orm[:, 2] = pixels(maps["rough"])[:, 0], pixels(maps["metal"])[:, 0]
    rm = image(name + "_orm", size, True)
    rm.pixels.foreach_set(np.clip(orm, 0, 1).ravel())
    for img in (color, rm, normal):
        img.filepath_raw = os.path.join(OUT, img.name + ".png")
        img.file_format = "PNG"
        img.save()
    # A plain material the exporter understands.
    m = bpy.data.materials.new(name + "_baked")
    m.use_nodes = True
    t = m.node_tree
    b = t.nodes["Principled BSDF"]
    def tex(img):
        n = t.nodes.new("ShaderNodeTexImage")
        n.image = img
        return n
    c = tex(color)
    t.links.new(c.outputs[0], b.inputs["Base Color"])
    if "alpha" in maps:
        t.links.new(c.outputs[1], b.inputs["Alpha"])
    s = t.nodes.new("ShaderNodeSeparateColor")
    t.links.new(tex(rm).outputs[0], s.inputs[0])
    t.links.new(s.outputs[1], b.inputs["Roughness"])
    t.links.new(s.outputs[2], b.inputs["Metallic"])
    nm = t.nodes.new("ShaderNodeNormalMap")
    t.links.new(tex(normal).outputs[0], nm.inputs["Color"])
    t.links.new(nm.outputs[0], b.inputs["Normal"])
    ob.data.materials.clear()
    ob.data.materials.append(m)
    for p in ob.data.polygons:
        p.material_index = 0
    if high:
        bpy.data.objects.remove(high)
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, f"kit_{name}.glb"), use_selection=True, export_yup=True, export_tangents=True, export_image_format="AUTO")
    print("PIECE", name, "tris", len(ob.data.polygons), "size", [round(x, 2) for x in ob.dimensions], flush=True)
    return ob

built = [build(n) for n in (ONLY or PIECES)]

# -------------------------------------------------------------------- sheet
x = 0
for i, ob in enumerate(built):
    w = max(ob.dimensions.x, 8)
    ob.location = (x + w / 2, 0, 27 if ob.name == "pier" else 3 if ob.name == "girder" else 0)
    x += w + 5
world = bpy.data.worlds.new("World")
scene.world = world
world.use_nodes = True
world.node_tree.nodes["Background"].inputs[0].default_value = (0.55, 0.5, 0.55, 1)
sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
sun.data.energy, sun.rotation_euler = 3.5, (rad(50), 0, rad(35))
scene.collection.objects.link(sun)
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
scene.collection.objects.link(cam)
scene.camera = cam
cam.data.type = "ORTHO"
cam.data.ortho_scale = x + 4
cam.location, cam.rotation_euler = (x / 2, -150, 72), (rad(66), 0, 0)
scene.render.resolution_x, scene.render.resolution_y = 1900, max(260, min(1000, int(1900 * 46 / (x + 4))))
scene.cycles.samples = 32
scene.cycles.use_denoising = True
scene.render.filepath = os.path.join(OUT, "sheet_" + (ONLY[0] if ONLY else "all") + ".png")
bpy.ops.render.render(write_still=True)
