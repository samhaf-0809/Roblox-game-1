"""Renders the Pack the Van thumbnail picture (text.py adds the words).

blender -b --factory-startup -P scene.py -- <absolute out .png> [width] [samples]
The van is the game's own model. 1 unit is 1 stud, the van's front is +Y.
"""
import bpy, bmesh, math, os, random, sys
from mathutils import Vector, Matrix, Euler

args = sys.argv[sys.argv.index("--") + 1:]
OUT = args[0]
WIDTH = int(args[1]) if len(args) > 1 else 1920
SAMPLES = int(args[2]) if len(args) > 2 else 96
HERE = os.path.dirname(os.path.abspath(__file__))
rad = math.radians
random.seed(4)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene

def lin(h):
    return [(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4) for c in (int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))]

MATS = {}
def mat(name, h, rough=0.45, metal=0.0, glow=0.0, coat=0.0):
    if name not in MATS:
        m = bpy.data.materials.new(name)
        m.use_nodes = True
        b = m.node_tree.nodes["Principled BSDF"]
        b.inputs["Base Color"].default_value = (*lin(h), 1)
        b.inputs["Roughness"].default_value = rough
        b.inputs["Metallic"].default_value = metal
        b.inputs["Coat Weight"].default_value = coat
        if glow:
            b.inputs["Emission Color"].default_value = (*lin(h), 1)
            b.inputs["Emission Strength"].default_value = glow
        MATS[name] = m
    return MATS[name]

def add(bm, m, loc, rot=(0, 0, 0), parent=None, bevel=0.0, smooth=False):
    me = bpy.data.meshes.new("p")
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new("p", me)
    scene.collection.objects.link(ob)
    me.materials.append(m)
    ob.location, ob.rotation_euler, ob.parent = loc, [rad(a) for a in rot], parent
    if bevel:
        b = ob.modifiers.new("b", "BEVEL")
        b.width, b.segments, b.limit_method = bevel, 4, "ANGLE"
    for p in me.polygons:
        p.use_smooth = smooth
    return ob

def box(size, loc, m, bevel=0.1, rot=(0, 0, 0), parent=None):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1)
    bmesh.ops.scale(bm, vec=size, verts=bm.verts)
    return add(bm, m, loc, rot, parent, min(bevel, min(size) * 0.45))

def ball(r, loc, m, scale=(1, 1, 1), rot=(0, 0, 0), parent=None):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=48, v_segments=32, radius=r)
    bmesh.ops.scale(bm, vec=scale, verts=bm.verts)
    return add(bm, m, loc, rot, parent, 0, True)

def rod(r, h, loc, m, rot=(0, 0, 0), parent=None, r2=None, bevel=0.08):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=32, radius1=r, radius2=r if r2 is None else r2, depth=h)
    return add(bm, m, loc, rot, parent, bevel)

def empty(loc=(0, 0, 0), rot=(0, 0, 0), size=1, parent=None):
    o = bpy.data.objects.new("e", None)
    scene.collection.objects.link(o)
    o.location, o.rotation_euler, o.scale, o.parent = loc, [rad(a) for a in rot], (size,) * 3, parent
    return o

GOLD = mat("Gold", "FFAA00", 0.22, 0.8, 0.1, 0.5)
RED = mat("Red", "F0202C", 0.35, coat=0.5)
ORANGE = mat("Orange", "FF8A1A", 0.35, coat=0.4)
WHITE = mat("White", "FFFFFF", 0.3, 0, 0.25)
BLACK = mat("Black", "0B0A10", 0.2, coat=1)
SKIN = mat("Skin", "FFC93C", 0.4)
SHIRT = mat("Shirt", "FF5A2E", 0.5)
MOUTH = mat("Mouth", "5A0A14", 0.6)
HAIR = mat("Hair", "5B3218", 0.6)
PLANK = [mat("Plank%d" % i, h, 0.7) for i, h in enumerate(("C98A4F", "B4763E", "D79B60"))]
ROCK = [mat("Rock%d" % i, h, 0.9) for i, h in enumerate(("F08A45", "DE6E3A", "F6A35E"))]

# ---- the van and everything it carries
van = empty((0, 0, 9), (11, -9, 0))
before = set(bpy.data.objects)
bpy.ops.import_scene.gltf(filepath=os.path.join(HERE, "..", "vehicles", "out", "4_van.glb"))
for o in set(bpy.data.objects) - before:
    if o.parent is None:
        o.parent = van
    for slot in o.material_slots:
        if slot.material.name.startswith("VanBlue"):
            slot.material = mat("Paint", "0A6CFF", 0.4, 0, 0.12, 0.25)

# The giant golden chicken: the game's own bird, with a face you can read.
hen = empty((0, -4.6, 13.2), (-9, 7, 12), 3.7, van)
ball(1.45, (0, -0.1, 0), GOLD, (1.12, 1.05, 1), parent=hen)
ball(0.98, (0, 0.62, 1.75), GOLD, parent=hen)
for i, (y, z, s) in enumerate(((1.0, 2.75, 0.36), (0.5, 2.95, 0.46), (0.0, 2.72, 0.36))):
    ball(s, (0, y, z), RED, (0.5, 1, 1.1), parent=hen)
rod(0.42, 0.75, (0, 1.75, 1.78), ORANGE, (-78, 0, 0), hen, 0.06)
rod(0.36, 0.6, (0, 1.6, 1.28), ORANGE, (-128, 0, 0), hen, 0.06)
ball(0.3, (0, 1.5, 1.55), MOUTH, (1, 0.6, 0.8), parent=hen)
ball(0.26, (0, 1.42, 0.92), RED, (0.8, 0.6, 1.3), parent=hen)
for s in (-1, 1):
    ball(0.44, (s * 0.5, 1.26, 2.12), WHITE, (1, 0.6, 1.15), parent=hen)
    ball(0.15, (s * 0.5, 1.55, 2.12), BLACK, (1, 0.5, 1), parent=hen)
    box((0.62, 0.16, 0.16), (s * 0.56, 1.38, 2.78), BLACK, 0.06, (0, s * 24, 0), hen)
    for k in range(4):      # wings flung out and up
        ball(0.5, (s * (1.45 + k * 0.36), -0.1, 0.35 + k * 0.42), GOLD, (1.25, 0.42, 0.62 - k * 0.05), (0, -s * (28 + k * 12), 0), hen)
for k in range(3):
    ball(0.6, (0, -1.4 - k * 0.12, 0.7 + k * 0.4), GOLD, (0.35, 1, 0.7), (40 + k * 12, 0, 0), hen)

# The driver, hanging out of the window.
guy = empty((6.6, 5.0, 7.4), (4, 22, -24), 1.45, van)
rod(0.95, 1.7, (0, 0, 1.0), SKIN, parent=guy, bevel=0.3)
box((2.2, 1.5, 1.7), (-0.5, -0.1, -0.8), SHIRT, 0.2, parent=guy)
for s in (-1, 1):
    ball(0.27, (s * 0.38, 0.86, 1.3), WHITE, (1, 0.5, 1.2), parent=guy)
    ball(0.11, (s * 0.38, 1.0, 1.3), BLACK, (1, 0.5, 1), parent=guy)
ball(0.4, (0, 0.8, 0.62), MOUTH, (1, 0.5, 1.05), parent=guy)
for a in range(9):
    ball(0.5, (math.cos(a * 0.7) * 0.72, -0.15 + math.sin(a * 0.7) * 0.68, 1.9), HAIR, (1, 1, 0.75), parent=guy)
box((0.7, 0.75, 2.4), (1.1, 0.3, 0.5), SKIN, 0.2, (8, 34, 0), guy)

# ---- one bundle of dynamite in the air
bomb = empty((13.6, 2, 25.2), (8, 24, 20), 1.45)
for x in (-0.62, 0.62):
    for y in (-0.62, 0.62):
        rod(0.6, 2.9, (x, y, 0), RED, parent=bomb)
box((2.65, 2.65, 0.55), (0, 0, 0), BLACK, 0.08, parent=bomb)
rod(0.1, 1.0, (0, 0, 1.9), HAIR, parent=bomb, bevel=0)
ball(0.42, (0, 0, 2.5), mat("Spark", "FFF0A0", glow=14), parent=bomb)
for k in range(10):
    d = Vector((random.uniform(-1, 1), random.uniform(-1, 1), random.uniform(-0.3, 1))).normalized()
    ball(0.1, Vector((0, 0, 2.5)) + d * random.uniform(0.6, 1.1), MATS["Spark"], parent=bomb)

# ---- the broken bridge it came off
for i in range(16):
    y = -15 - i * 2.1
    broken = i < 3
    box((17 if not broken else random.uniform(8, 14), 1.9, 0.6), (random.uniform(-2, 2) if broken else 0, y, 3.4 - (2 - i) * 0.9 * broken), PLANK[i % 3], 0.1,
        (random.uniform(-22, 8) if broken else 0, random.uniform(-16, 16) if broken else random.uniform(-1.5, 1.5), random.uniform(-14, 14) if broken else random.uniform(-2, 2)))
for s in (-1, 1):
    for i in range(5):
        box((0.9, 0.9, 6), (s * 8.4, -17 - i * 8, 5.6), PLANK[1], 0.12)
    box((0.5, 34, 0.5), (s * 8.4, -34, 7.8), PLANK[2], 0.1)
for i in range(9):      # splinters
    box((random.uniform(1.5, 4), 0.7, 0.35), (random.uniform(-11, 12), random.uniform(-14, 2), random.uniform(-1, 5)), PLANK[i % 3], 0.05,
        [random.uniform(-80, 80) for _ in range(3)])

# ---- canyon
def mesa(x, y, w, h, base=-60):
    z = base
    for k in range(7):
        t = (h - base) / 7
        g = w * (1 - 0.055 * k) * random.uniform(0.93, 1.05)
        box((g, g * 0.9, t + 0.5), (x + random.uniform(-2, 2), y, z + t / 2), ROCK[k % 3], 1.2, (0, 0, random.uniform(-5, 5)))
        z += t
mesa(20, -70, 46, 3)
mesa(-20, -72, 44, 3)
for x, y, w, h in ((-170, -45, 40, 14), (-215, -95, 50, 30), (-150, -130, 34, 5), (-260, -20, 60, 22), (95, -150, 52, 26), (48, -210, 40, 18), (-62, -190, 46, 24), (-125, -150, 56, 34), (-5, -260, 60, 10), (150, -230, 60, 44), (-190, -260, 70, 46)):
    mesa(x, y, w, h)
box((1200, 1200, 2), (0, -300, -61), ROCK[1], 0)

# ---- the blast behind it
FIRE = [mat("Fire0", "FFF3B0", glow=7), mat("Fire1", "FFB020", glow=4.5), mat("Fire2", "FF5A14", glow=3), mat("Smoke", "5B4650", 0.95)]
for i in range(70):
    d = Vector((random.gauss(0, 1), random.gauss(0, 0.6), random.gauss(0.2, 0.9)))
    k = min(3, int(d.length * 1.6))
    ball(random.uniform(2.0, 4.2) * (1 if k < 3 else 1.15), Vector((9, -44, 13)) + d * 6.5, FIRE[k])

# ---- light
w = bpy.data.worlds.new("W")
scene.world = w
w.use_nodes = True
n, l = w.node_tree.nodes, w.node_tree.links
tc, sep, ramp = n.new("ShaderNodeTexCoord"), n.new("ShaderNodeSeparateXYZ"), n.new("ShaderNodeValToRGB")
l.new(tc.outputs["Generated"], sep.inputs[0])
l.new(sep.outputs["Z"], ramp.inputs[0])
e = ramp.color_ramp.elements
e[0].position, e[0].color = 0.0, (*lin("BFEBFF"), 1)
e[1].position, e[1].color = 0.45, (*lin("1E8CFF"), 1)
l.new(ramp.outputs[0], n["Background"].inputs[0])
n["Background"].inputs[1].default_value = 0.95
def sun(energy, way, size, color):
    d = bpy.data.lights.new("L", "SUN")
    d.energy, d.angle, d.color = energy, rad(size), color
    o = bpy.data.objects.new("L", d)
    o.rotation_euler = Vector(way).to_track_quat("Z", "Y").to_euler()
    scene.collection.objects.link(o)
sun(3.6, (-0.35, 0.8, 0.9), 4, (1, 0.95, 0.85))     # from in front
sun(1.7, (0.6, -0.9, 0.5), 8, (1, 0.72, 0.4))       # rim, from the blast

cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
scene.collection.objects.link(cam)
scene.camera = cam
cam.data.lens = 36
cam.location = (27, 43, 13)
aim = Vector((-5.5, 2, 19.5))
q = (aim - cam.location).to_track_quat("-Z", "Y")
cam.rotation_euler = (q.to_matrix() @ Matrix.Rotation(rad(-5), 3, "Z")).to_euler()

scene.render.engine = "CYCLES"
bpy.context.preferences.addons["cycles"].preferences.compute_device_type = "OPTIX"
p = bpy.context.preferences.addons["cycles"].preferences
p.get_devices()
for d in p.devices:
    d.use = d.type == "OPTIX"
cy = scene.cycles
cy.device, cy.samples, cy.use_denoising, cy.max_bounces = "GPU", SAMPLES, True, 6
scene.view_settings.view_transform = "Standard"
scene.view_settings.look = "Medium High Contrast"
scene.render.resolution_x, scene.render.resolution_y = WIDTH, WIDTH * 9 // 16
scene.render.image_settings.file_format = "PNG"
scene.render.filepath = OUT
bpy.ops.render.render(write_still=True)
print("ALLDONE", flush=True)
