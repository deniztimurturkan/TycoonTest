"""Rebuilds the props: python art/make_props.py  (needs Blender or the bpy module). 1 unit = 1 stud."""
import math, random
from pathlib import Path
import bpy, numpy as np
from mathutils import Vector

ART = Path(__file__).resolve().parent
TEX, FBX, PREVIEW = ART / "textures", ART / "fbx", ART / "previews"
for d in (TEX, FBX, PREVIEW):
    d.mkdir(exist_ok=True)
SIZE = 256
MATS = {}

PALETTE = {  # name: (hex, roughness, grain)
    "pastry": ("#D6963E", 0.45, 0.14), "pistachio": ("#80A444", 0.7, 0.22), "copper": ("#B8714A", 0.35, 0.06),
    "tea": ("#A8321E", 0.15, 0.04), "glass": ("#E9E2D2", 0.1, 0.02), "gold": ("#E8B834", 0.3, 0.05),
    "orange": ("#DE8738", 0.85, 0.2), "cream": ("#F5ECDC", 0.9, 0.08), "grey": ("#7A7E86", 0.85, 0.18),
    "dark": ("#342C28", 0.6, 0.05), "pink": ("#D9827C", 0.7, 0.05),
}

def noise(rng, cells):
    small = rng.random((cells, cells))
    x = np.linspace(0, cells, SIZE, endpoint=False)
    i = x.astype(int); f = x - i; j = (i + 1) % cells
    rows = small[i] * (1 - f)[:, None] + small[j] * f[:, None]
    return rows[:, i] * (1 - f) + rows[:, j] * f

def image(name, rgb, data=False):
    img = bpy.data.images.new(name, SIZE, SIZE, alpha=True)
    if data:
        img.colorspace_settings.name = "Non-Color"
    rgba = np.ones((SIZE, SIZE, 4), np.float32); rgba[..., :3] = rgb
    img.pixels.foreach_set(rgba.ravel())
    img.filepath_raw = str(TEX / f"{name}.png"); img.file_format = "PNG"; img.save()
    return img

def material(key):
    if key in MATS:
        return MATS[key]
    hexa, rough, grain = PALETTE[key]
    rng = np.random.default_rng(sum(map(ord, key)))
    height = 0.6 * noise(rng, 8) + 0.4 * noise(rng, 48)
    base = np.array([int(hexa[i:i + 2], 16) / 255 for i in (1, 3, 5)])
    colour = np.clip(base * (1 + (height - 0.5)[..., None] * grain * 2), 0, 1)
    dy, dx = np.gradient(height)
    n = np.dstack((-dx * 6, -dy * 6, np.ones_like(dx))); n /= np.linalg.norm(n, axis=2, keepdims=True)
    maps = (image(f"{key}_color", colour), image(f"{key}_normal", n * 0.5 + 0.5, True),
            image(f"{key}_rough", np.clip(rough + (height - 0.5) * 0.2, 0, 1)[..., None].repeat(3, 2), True))
    mat = bpy.data.materials.new(key); mat.use_nodes = True
    tree = mat.node_tree; bsdf = tree.nodes["Principled BSDF"]
    nodes = []
    for img in maps:
        node = tree.nodes.new("ShaderNodeTexImage"); node.image = img; nodes.append(node)
    normal = tree.nodes.new("ShaderNodeNormalMap")
    tree.links.new(nodes[0].outputs["Color"], bsdf.inputs["Base Color"])
    tree.links.new(nodes[1].outputs["Color"], normal.inputs["Color"])
    tree.links.new(normal.outputs["Normal"], bsdf.inputs["Normal"])
    tree.links.new(nodes[2].outputs["Color"], bsdf.inputs["Roughness"])
    MATS[key] = mat
    return mat

def finish(obj, key, bevel=0.0):
    obj.data.materials.append(material(key))
    if bevel:
        mod = obj.modifiers.new("bevel", "BEVEL"); mod.width = bevel; mod.segments = 3
        bpy.ops.object.modifier_apply(modifier=mod.name)
    bpy.ops.object.shade_smooth()
    return obj

def ball(key, at, scale, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=16 if max(scale) > 0.3 else 10, ring_count=10 if max(scale) > 0.3 else 6, location=at, rotation=rot)
    o = bpy.context.object; o.scale = scale
    return finish(o, key)

def box(key, at, scale, rot=0.0, bevel=0.12):
    bpy.ops.mesh.primitive_cube_add(size=1, location=at, rotation=(0, 0, rot))
    o = bpy.context.object; o.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return finish(o, key, bevel)

def cone(key, at, r1, r2, depth, rot=(0, 0, 0), verts=32, bevel=0.06):
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r1, radius2=r2, depth=depth, location=at, rotation=rot)
    return finish(bpy.context.object, key, bevel)

def torus(key, at, major, minor, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_torus_add(major_radius=major, minor_radius=minor, location=at, rotation=rot,
                                     major_segments=32, minor_segments=8)
    return finish(bpy.context.object, key)

def baklava_tray():
    r = random.Random(3)
    cone("copper", (0, 0, 0.2), 2.7, 2.9, 0.4)
    torus("copper", (0, 0, 0.42), 2.85, 0.14)
    for ix in range(-2, 3):
        for iy in range(-2, 3):
            x, y = ix * 0.9, iy * 0.9
            if x * x + y * y > 5:
                continue
            turn = math.pi / 4 + r.uniform(-0.08, 0.08)
            for layer in range(3):
                box("pastry", (x, y, 0.52 + layer * 0.2), (0.66, 0.66, 0.17), turn, 0.05)
            ball("pistachio", (x, y, 1.08), (0.24, 0.24, 0.11))

def tea_glass():
    cone("glass", (0, 0, 0.1), 1.5, 1.7, 0.2)
    torus("gold", (0, 0, 0.2), 1.6, 0.08)
    for z, a, b in ((0.55, 0.5, 0.75), (1.05, 0.75, 0.48), (1.65, 0.48, 0.7), (2.25, 0.7, 0.85)):
        cone("tea", (0, 0, z), a, b, 0.62 if z > 1.5 else 0.52, bevel=0)
    torus("gold", (0, 0, 2.58), 0.85, 0.07)

def cat():  # faces +X, asleep loaf
    ball("orange", (0, 0, 0.85), (1.6, 1.1, 0.85))
    ball("orange", (1.45, 0, 1.35), (0.8, 0.85, 0.75))
    ball("cream", (2.05, 0, 1.15), (0.3, 0.45, 0.28))
    ball("pink", (2.35, 0, 1.24), (0.08, 0.12, 0.08))
    for side in (-1, 1):
        cone("orange", (1.4, side * 0.5, 2.1), 0.32, 0.02, 0.6, (-side * 0.3, 0, 0), 16, 0)
        torus("dark", (2.14, side * 0.34, 1.55), 0.15, 0.035, (0, math.pi / 2, 0))
        ball("cream", (1.5, side * 0.55, 0.28), (0.55, 0.3, 0.25))
    for i in range(9):
        a = math.pi * (0.95 + i * 0.09)
        ball("orange" if i < 7 else "cream", (math.cos(a) * 1.55, math.sin(a) * 1.2, 0.45), (0.36, 0.36, 0.34))

def wolf():  # faces -Y, sitting and very fluffy
    r = random.Random(7)
    ball("grey", (0, 0.5, 1.7), (1.8, 1.9, 1.7))
    ball("grey", (0, -0.2, 3.1), (1.35, 1.25, 1.6))
    for i in range(28):
        z = r.uniform(2.1, 3.8); x = r.uniform(-0.8, 0.8)
        ball("cream", (x, -1.1 - r.uniform(0, 0.25) + abs(x) * 0.3, z), (0.4, 0.35, 0.45))
    ball("grey", (0, -0.6, 4.9), (1.15, 1.05, 1.05))
    ball("cream", (0, -1.55, 4.62), (0.55, 0.75, 0.42))
    ball("dark", (0, -2.28, 4.74), (0.22, 0.18, 0.18))
    for side in (-1, 1):
        cone("grey", (side * 0.68, -0.45, 6.05), 0.45, 0.02, 1.15, (0, side * 0.25, 0), 16, 0)
        cone("pink", (side * 0.68, -0.68, 5.95), 0.22, 0.01, 0.7, (0, side * 0.25, 0), 16, 0)
        ball("gold", (side * 0.45, -1.55, 5.15), (0.16, 0.1, 0.19))
        ball("dark", (side * 0.45, -1.65, 5.15), (0.07, 0.05, 0.11))
        cone("grey", (side * 0.65, -1.2, 1.4), 0.4, 0.45, 2.4)
        ball("cream", (side * 0.65, -1.4, 0.3), (0.55, 0.7, 0.32))
    for i in range(10):
        t = i / 9
        ball("grey" if t < 0.65 else "cream", (1.2 + math.sin(t * 2.4) * 1.3, 1.6 - t * 2.4, 0.55 + t * 0.5),
             (0.7 - abs(t - 0.5) * 0.5,) * 3)

def aim(obj, target):
    obj.rotation_euler = (Vector(target) - obj.location).to_track_quat("-Z", "Y").to_euler()

def render(name, objects, front):
    pts = [o.matrix_world @ Vector(c) for o in objects for c in o.bound_box]
    lo = Vector(map(min, zip(*pts))); hi = Vector(map(max, zip(*pts)))
    mid = (lo + hi) / 2; span = max(hi - lo)
    scene = bpy.context.scene
    bpy.ops.object.camera_add(location=mid + Vector(front).normalized() * span * 2.4)
    cam = bpy.context.object; aim(cam, mid); cam.data.lens = 60; scene.camera = cam
    bpy.ops.object.light_add(type="SUN", location=(6, -4, 8)); sun = bpy.context.object; sun.data.energy = 3; aim(sun, mid)
    world = bpy.data.worlds.new("w"); scene.world = world; world.use_nodes = True
    bg = world.node_tree.nodes["Background"]; bg.inputs[0].default_value = (0.25, 0.35, 0.45, 1)
    scene.render.engine = "CYCLES"; scene.cycles.samples = 32
    scene.render.resolution_x = scene.render.resolution_y = 500
    scene.render.filepath = str(PREVIEW / f"{name}.png")
    bpy.ops.render.render(write_still=True)

for name, build, front in (("BaklavaTray", baklava_tray, (0.6, -1, 0.9)), ("TeaGlass", tea_glass, (0.3, -1, 0.4)),
                           ("Cat", cat, (1, -0.8, 0.55)), ("Wolf", wolf, (0.55, -1, 0.3))):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    MATS.clear()
    build()
    bpy.ops.object.select_all(action="SELECT")
    bpy.context.view_layer.objects.active = bpy.context.selected_objects[0]
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bpy.ops.object.join()
    obj = bpy.context.object; obj.name = name
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(island_margin=0.01)
    bpy.ops.object.mode_set(mode="OBJECT")
    obj.data.calc_loop_triangles()
    tris = len(obj.data.loop_triangles)
    print(f"TRIANGLES {name} {tris}")
    assert tris < 20000, name + " is over the mesh limit"
    bpy.ops.export_scene.fbx(filepath=str(FBX / f"{name}.fbx"), use_selection=True, path_mode="COPY",
                             embed_textures=True, axis_forward="-Z", axis_up="Y", apply_scale_options="FBX_SCALE_ALL")
    render(name, [obj], front)
