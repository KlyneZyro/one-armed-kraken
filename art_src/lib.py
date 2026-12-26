"""Shared Blender helpers. 1 unit = 100 px, camera looks along +Y, Z is up."""
import bpy, math, os, random
from mathutils import Vector, Matrix
TAU = math.tau
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "game", "art")
SAMPLES = int(os.environ.get("SAMPLES", 40))

def reset(light="object"):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"; sc.cycles.device = "CPU"; sc.cycles.samples = SAMPLES
    sc.cycles.use_adaptive_sampling = True; sc.cycles.adaptive_threshold = 0.03
    sc.cycles.use_denoising = True; sc.cycles.max_bounces = 6
    sc.render.film_transparent = True
    sc.render.image_settings.file_format = "PNG"; sc.render.image_settings.color_mode = "RGBA"
    sc.view_settings.view_transform = "Standard"; sc.view_settings.look = "None"
    w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True
    nt = w.node_tree; bg = nt.nodes["Background"]
    tc = nt.nodes.new("ShaderNodeTexCoord"); sp = nt.nodes.new("ShaderNodeSeparateXYZ"); r = nt.nodes.new("ShaderNodeValToRGB")
    mr = nt.nodes.new("ShaderNodeMapRange"); mr.inputs[1].default_value = -1; mr.inputs[2].default_value = 1
    nt.links.new(tc.outputs["Generated"], sp.inputs[0]); nt.links.new(sp.outputs[2], mr.inputs[0]); nt.links.new(mr.outputs[0], r.inputs[0]); nt.links.new(r.outputs[0], bg.inputs[0])
    cr = r.color_ramp; cr.elements[0].color = (.01, .05, .08, 1); cr.elements[1].color = (.25, .5, .6, 1)
    for p, c in ((.42, (.02, .09, .12, 1)), (.5, (.12, .10, .08, 1)), (.60, (.95, .75, .5, 1)), (.66, (.10, .2, .25, 1))):
        e = cr.elements.new(p); e.color = c
    bg.inputs[1].default_value = .75
    return sc

def area(loc, target, size, energy, color):
    d = bpy.data.lights.new("a", "AREA"); d.size = size; d.energy = energy; d.color = color
    o = bpy.data.objects.new("a", d); bpy.context.collection.objects.link(o); o.location = loc
    o.rotation_euler = (Vector(target) - Vector(loc)).to_track_quat("-Z", "Y").to_euler(); return o

def lights(s=1.0):
    area((-4*s, -6*s, 6*s), (0, 0, 0), 3*s, 620*s*s, (1, .86, .68))
    area((6*s, -2*s, 2*s), (0, 0, 0), 3*s, 300*s*s, (.35, .85, 1))
    area((0, -5*s, -6*s), (0, 0, 0), 4*s, 110*s*s, (.45, .55, 1))

def camera(sc, w, h, tilt=0):
    c = bpy.data.cameras.new("c"); c.type = "ORTHO"; c.ortho_scale = max(w, h)/100; c.clip_end = 200
    o = bpy.data.objects.new("c", c); sc.collection.objects.link(o)
    a = math.radians(tilt); o.location = (0, -40*math.cos(a), 40*math.sin(a)); o.rotation_euler = (math.pi/2 - a, 0, 0)
    sc.camera = o; sc.render.resolution_x = w; sc.render.resolution_y = h

def render(sc, name, scale=100):
    sc.render.resolution_percentage = scale
    sc.render.filepath = os.path.join(OUT, name + ".png"); bpy.ops.render.render(write_still=True)

def mat(name, col, metal=0, rough=.4, emit=0, bump=0, bscale=8, wear=0, wearcol=(.03, .02, .015), sss=0, coat=0, alpha=1, trans=0):
    m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree; b = nt.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*col, 1); b.inputs["Metallic"].default_value = metal; b.inputs["Roughness"].default_value = rough
    b.inputs["Coat Weight"].default_value = coat; b.inputs["Transmission Weight"].default_value = trans; b.inputs["Alpha"].default_value = alpha
    if sss: b.inputs["Subsurface Weight"].default_value = sss; b.inputs["Subsurface Radius"].default_value = (.4, .15, .1)
    if emit: b.inputs["Emission Color"].default_value = (*col, 1); b.inputs["Emission Strength"].default_value = emit
    tc = nt.nodes.new("ShaderNodeTexCoord")
    if wear:
        n = nt.nodes.new("ShaderNodeTexNoise"); n.inputs["Scale"].default_value = 2.2; n.inputs["Detail"].default_value = 9; n.inputs["Roughness"].default_value = .7
        r = nt.nodes.new("ShaderNodeValToRGB"); r.color_ramp.elements[0].position = .5 - .02; r.color_ramp.elements[1].position = .72
        r.color_ramp.elements[0].color = (0, 0, 0, 1); r.color_ramp.elements[1].color = (wear, wear, wear, 1)
        mx = nt.nodes.new("ShaderNodeMix"); mx.data_type = "RGBA"; mx.inputs[6].default_value = (*col, 1); mx.inputs[7].default_value = (*wearcol, 1)
        nt.links.new(tc.outputs["Object"], n.inputs[0]); nt.links.new(n.outputs[0], r.inputs[0]); nt.links.new(r.outputs[0], mx.inputs[0]); nt.links.new(mx.outputs[2], b.inputs["Base Color"])
    if bump:
        n = nt.nodes.new("ShaderNodeTexNoise"); n.inputs["Scale"].default_value = bscale; n.inputs["Detail"].default_value = 5
        bp = nt.nodes.new("ShaderNodeBump"); bp.inputs["Strength"].default_value = bump; bp.inputs["Distance"].default_value = .05
        nt.links.new(tc.outputs["Object"], n.inputs[0]); nt.links.new(n.outputs[0], bp.inputs["Height"]); nt.links.new(bp.outputs[0], b.inputs["Normal"])
    return m

def M():
    return dict(
        brass=mat("brass", (.86, .52, .16), 1, .27, bump=.12, bscale=5, wear=.55, wearcol=(.16, .10, .04)),
        gold=mat("gold", (1, .62, .13), 1, .2, bump=.05), steel=mat("steel", (.42, .5, .55), 1, .33, bump=.25, bscale=6, wear=.6, wearcol=(.25, .08, .03)),
        red=mat("red", (.50, .035, .03), 0, .28, bump=.10, bscale=2.5, wear=.75, wearcol=(.10, .012, .015), coat=.7),
        dark=mat("dark", (.012, .02, .028), 0, .5), black=mat("black", (.005, .006, .008), 0, .3),
        plum=mat("plum", (.33, .035, .20), 0, .3, bump=.35, bscale=9, wear=.6, wearcol=(.10, .01, .12), sss=.15, coat=.6),
        peach=mat("peach", (.95, .42, .30), 0, .4, sss=.2, coat=.3), cream=mat("cream", (.88, .74, .52), 0, .45, bump=.2),
        coral=mat("coral", (.95, .16, .10), 0, .45, bump=.5, bscale=14, sss=.15), teal=mat("teal", (.02, .42, .42), 0, .28, coat=.6, bump=.08),
        silver=mat("silver", (.72, .84, .92), .85, .22, bump=.25, bscale=16), white=mat("white", (.92, .9, .86), 0, .22, coat=.6),
        pearl=mat("pearl", (.95, .86, .88), .15, .1, sss=.2, coat=1), wood=mat("wood", (.30, .13, .05), 0, .55, bump=.5, bscale=5, wear=.7),
        glow=mat("glow", (1, .55, .12), emit=6), rglow=mat("rglow", (1, .06, .03), emit=5), cglow=mat("cglow", (.1, .9, .85), emit=3),
        glass=mat("glass", (.55, .85, .8), 0, .04, alpha=.28, coat=1), shell=mat("shell", (.90, .50, .26), 0, .3, coat=.6), stripe=mat("stripe", (.46, .10, .05), 0, .3, coat=.6),
        grey=mat("grey", (.34, .36, .32), 0, .8, bump=1, bscale=7, wear=.8, wearcol=(.10, .13, .11)), ink=mat("ink", (.02, .02, .06), 0, .08, coat=1),
        bulb=mat("bulb", (.95, .62, .28), 0, .15, coat=1, emit=.25), cream2=mat("cream2", (.86, .76, .58), 0, .35, bump=.06, wear=.5, wearcol=(.38, .18, .07), coat=.5), green=mat("green", (.06, .32, .10), 0, .4, sss=.2), paper=mat("paper", (.82, .62, .36), 0, .7, bump=.3))

def link(o, m=None, smooth=True):
    if o.name not in bpy.context.scene.collection.all_objects: bpy.context.collection.objects.link(o)
    if m: o.data.materials.append(m)
    if smooth and o.type == "MESH":
        for p in o.data.polygons: p.use_smooth = True
    return o

def ball(loc, r, m, scale=(1, 1, 1), rot=(0, 0, 0), seg=48):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=seg//2, radius=r, location=loc, rotation=rot)
    o = bpy.context.object; o.scale = scale; return link(o, m)

def cyl(a, b, r, m, r2=None, seg=40, bev=.02):
    a, b = Vector(a), Vector(b); d = b - a
    bpy.ops.mesh.primitive_cone_add(vertices=seg, radius1=r, radius2=r if r2 is None else r2, depth=d.length, location=(a+b)/2)
    o = bpy.context.object; o.rotation_euler = d.to_track_quat("Z", "Y").to_euler(); link(o, m)
    bv = o.modifiers.new("b", "BEVEL"); bv.width = bev; bv.segments = 3; bv.limit_method = "ANGLE"; return o

def tor(loc, R, r, m, rot=(math.pi/2, 0, 0), scale=(1, 1, 1)):
    bpy.ops.mesh.primitive_torus_add(major_radius=R, minor_radius=r, major_segments=72, minor_segments=20, location=loc, rotation=rot)
    o = bpy.context.object; o.scale = scale; return link(o, m)

def box(loc, size, m, bev=.04, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot); o = bpy.context.object; o.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True); link(o, m)
    b = o.modifiers.new("b", "BEVEL"); b.width = bev; b.segments = 4; return o

def plate(splines, y, depth, m, bev=.03):
    """Flat shape in the XZ plane. First spline is the outline, the rest are holes."""
    c = bpy.data.curves.new("p", "CURVE"); c.dimensions = "2D"; c.fill_mode = "BOTH"; c.extrude = max(depth/2 - bev, .001); c.bevel_depth = bev; c.bevel_resolution = 4
    for pts in splines:
        s = c.splines.new("POLY"); s.points.add(len(pts)-1); s.use_cyclic_u = True
        for i, p in enumerate(pts): s.points[i].co = (p[0], p[1], 0, 1)
    o = bpy.data.objects.new("p", c); o.rotation_euler = (math.pi/2, 0, 0); o.location = (0, y, 0); bpy.context.collection.objects.link(o); c.materials.append(m); return o

def tube(pts, rad, m, res=8):
    """Smooth tube through points; rad is a number or a list of radii."""
    c = bpy.data.curves.new("t", "CURVE"); c.dimensions = "3D"; c.bevel_depth = 1; c.bevel_resolution = res; c.use_fill_caps = True
    s = c.splines.new("NURBS"); s.points.add(len(pts)-1); s.use_endpoint_u = True; s.order_u = 4; c.resolution_u = 12
    for i, p in enumerate(pts): s.points[i].co = (*p, 1); s.points[i].radius = rad if isinstance(rad, (int, float)) else rad[i]
    o = bpy.data.objects.new("t", c); bpy.context.collection.objects.link(o); c.materials.append(m); return o

def circ(x, z, r, n=64, a0=0): return [(x + r*math.cos(a0+TAU*i/n), z + r*math.sin(a0+TAU*i/n)) for i in range(n)]

def rrect(x, z, w, h, r, n=10):
    p = []
    for cx, cz, a in ((x+w/2-r, z+h/2-r, 0), (x-w/2+r, z+h/2-r, 90), (x-w/2+r, z-h/2+r, 180), (x+w/2-r, z-h/2+r, 270)):
        for i in range(n+1): t = math.radians(a + 90*i/n); p.append((cx + r*math.cos(t), cz + r*math.sin(t)))
    return p

def lathe(profile, m, loc=(0, 0, 0), rot=(0, 0, 0), seg=64):
    me = bpy.data.meshes.new("l"); v = []; f = []
    for r, z in profile:
        for i in range(seg): v.append((r*math.cos(TAU*i/seg), r*math.sin(TAU*i/seg), z))
    for j in range(len(profile)-1):
        for i in range(seg): k = (i+1) % seg; f.append((j*seg+i, j*seg+k, (j+1)*seg+k, (j+1)*seg+i))
    me.from_pydata(v, [], f); me.validate(); o = bpy.data.objects.new("l", me); o.location = loc; o.rotation_euler = rot; return link(o, m)

def text(s, size, m, loc=(0, 0, 0), depth=.08, bev=.02, font=None, spacing=1):
    c = bpy.data.curves.new("x", "FONT"); c.body = s; c.size = size; c.extrude = depth; c.bevel_depth = bev; c.bevel_resolution = 3; c.align_x = "CENTER"; c.align_y = "CENTER"; c.space_character = spacing
    c.font = bpy.data.fonts.load(font or os.path.join(HERE, "BowlbyOneSC-Regular.ttf"))
    o = bpy.data.objects.new("x", c); o.rotation_euler = (math.pi/2, 0, 0); o.location = loc; bpy.context.collection.objects.link(o); c.materials.append(m); return o

def group(objs, rot=(0, 0, 0), loc=(0, 0, 0), scale=1):
    e = bpy.data.objects.new("g", None); bpy.context.collection.objects.link(e)
    for o in objs: o.parent = e
    e.rotation_euler = rot; e.location = loc; e.scale = (scale,)*3; return e

def barnacle(m, d, x, y, z, r, rx=0, rz=0):
    h = r*.95; o = [lathe([(r, 0), (r*.86, h*.5), (r*.5, h), (r*.38, h*.96), (r*.32, h*.5), (0, h*.45)], m, seg=14), ball((0, 0, h*.55), r*.3, d, (1, 1, .4), seg=12)]
    return group(o, (math.pi/2 + rx, 0, rz), (x, y, z))
