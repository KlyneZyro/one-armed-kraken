"""Sea floor with a wreck (opaque) + kelp/rock foreground (alpha)."""
import sys; from lib import *
from mathutils import noise
sc = reset(); sc.cycles.samples = 48; sc.render.film_transparent = True
bgn = sc.world.node_tree; 
for l in list(bgn.links): bgn.links.remove(l)
FOG = (.010, .12, .14); bgn.nodes["Background"].inputs[0].default_value = (*FOG, 1); bgn.nodes["Background"].inputs[1].default_value = .35
def fmat(name, col, k=.05, emit=0):
    m = mat(name, col, 0, .8, bump=.8, bscale=1.2, wear=.6, wearcol=(.01, .05, .05), emit=emit); nt = m.node_tree; out = nt.nodes["Material Output"]; b = nt.nodes["Principled BSDF"]
    cd = nt.nodes.new("ShaderNodeCameraData"); mt = nt.nodes.new("ShaderNodeMath"); mt.operation = "MULTIPLY"; mt.inputs[1].default_value = -k; ex = nt.nodes.new("ShaderNodeMath"); ex.operation = "EXPONENT"
    e = nt.nodes.new("ShaderNodeEmission"); e.inputs[0].default_value = (*FOG, 1); mx = nt.nodes.new("ShaderNodeMixShader")
    nt.links.new(cd.outputs["View Distance"], mt.inputs[0]); nt.links.new(mt.outputs[0], ex.inputs[0]); nt.links.new(ex.outputs[0], mx.inputs[0]); nt.links.new(e.outputs[0], mx.inputs[1]); nt.links.new(b.outputs[0], mx.inputs[2]); nt.links.new(mx.outputs[0], out.inputs[0]); return m
sand = fmat("sand", (.16, .30, .26)); rock = fmat("rock", (.06, .12, .12)); hullm = fmat("hull", (.14, .10, .07), .036); win = fmat("win", (1, .42, .08), .012, 3); sail = fmat("sail", (.25, .30, .26), .036); cor = fmat("cor", (.95, .10, .08), .028)
def grid(nx, ny, x0, x1, y0, y1, h, m):
    v = [(x0+(x1-x0)*i/nx, y0+(y1-y0)*j/ny) for j in range(ny+1) for i in range(nx+1)]; me = bpy.data.meshes.new("g")
    me.from_pydata([(x, y, h(x, y)) for x, y in v], [], [(j*(nx+1)+i, j*(nx+1)+i+1, (j+1)*(nx+1)+i+1, (j+1)*(nx+1)+i) for j in range(ny) for i in range(nx)]); return link(bpy.data.objects.new("g", me), m)
def H(x, y): return noise.fractal(Vector((x*.06, y*.06, 1)), 1, 2, 5)*2.2 + max(0, abs(x)-14)*.16 + .05*math.sin(x*1.5+y*.8)
grid(220, 160, -60, 60, 0, 80, H, sand)
random.seed(5)
for _ in range(70):
    x, y = random.uniform(-45, 45), random.uniform(8, 60)
    if abs(x) < 10 and y < 25: continue
    r = random.uniform(.6, 3.2)*(1+abs(x)/40); o = ball((x, y, H(x, y)), r, rock, (1, 1, random.uniform(.6, 1.6)), seg=32)
    for vv in o.data.vertices: vv.co *= 1+.45*noise.fractal(vv.co*.9/r+Vector((x, y, 0)), 1, 2, 4)
# wreck
def hull():
    n, k = 40, 14; v = []; f = []
    for i in range(n+1):
        t = i/n; L = -13+26*t; beam = 3.3*math.sin(math.pi*min(1, t*.86+.14))**.6; keel = -1.6*math.sin(math.pi*(t*.9+.05)); top = 2.2+2.6*(2*t-1)**2+(1.6 if t < .24 else 0)
        for j in range(k+1): a = -math.pi/2+math.pi*j/k; q = abs(math.sin(a)); v.append((L+(.9*t**4)*q*2, beam*math.sin(a), keel+(top-keel)*q**1.7))
    for i in range(n):
        for j in range(k):
            if 22 < i < 27 and j < 5 and j > 1: continue
            f.append((i*(k+1)+j, i*(k+1)+j+1, (i+1)*(k+1)+j+1, (i+1)*(k+1)+j))
    me = bpy.data.meshes.new("h"); me.from_pydata(v, [], f); return link(bpy.data.objects.new("h", me), hullm)
P = [hull()]
for x, h, tl in ((-6, 13, .05), (1.5, 16, -.04), (8, 9, .16)):
    P.append(cyl((x, 0, 0), (x+tl*h, 0, h), .32, hullm, .18))
    for q in (.55, .8): P.append(cyl((x+tl*h*q-3.6*(1.2-q), -.3, h*q+.35), (x+tl*h*q+3.6*(1.2-q), -.3, h*q-.3), .13, hullm))
P.append(cyl((12, 0, 4), (18, 0, 7), .25, hullm, .1))
P.append(grid(12, 12, 0, 1, 0, 1, lambda x, y: 0, sail)); s = P[-1]
for vv in s.data.vertices:
    x, y = vv.co.x, vv.co.y; low = 4.6+2.4*abs(math.sin(x*9+1))*(1-y); vv.co = Vector((-1.2+4.4*x, -.6-1.0*math.sin(math.pi*y), low+(9.0-low)*y))
for i in range(5): P.append(box((-11.6+1.15*i, -2.55-.12*i, 3.1-.12*i), (.42, .5, .6), win, .05))
for a, b, z in ((-6, 1.5, 12), (1.5, 8, 9), (8, 17, 8)):  # rigging
    P.append(tube([(a, 0, z), ((a+b)/2, 0, z-2.4), (b, 0, z-1.5)], .035, hullm, 3))
g = group(P, (.16, -.12, .42), (3.5, 40, 1.2), 1.12)
for _ in range(26):
    x = random.choice((-1, 1))*random.uniform(9, 26); y = random.uniform(11, 30)
    for _ in range(7): a, b, h = random.uniform(-1, 1), random.uniform(-1, 1), random.uniform(.8, 2.2); tube([(x, y, H(x, y)), (x+a*.5*h, y+b*.3, H(x, y)+h*.55), (x+a*h*.8, y+b*.5, H(x, y)+h)], [.2, .13, .09], cor, 4)
area((-10, 25, 40), (2, 38, 0), 16, 26000, (.45, 1, .9)); area((25, 10, 25), (0, 30, 0), 12, 5000, (.3, .7, 1)); area((-6, 26, 2), (-6, 38, 4), 4, 1500, (1, .55, .2))
c = bpy.data.cameras.new("c"); c.lens = 26; o = bpy.data.objects.new("c", c); sc.collection.objects.link(o); o.location = (0, -6, 6.2); o.rotation_euler = (math.radians(88.5), 0, 0); sc.camera = o
sc.render.resolution_x, sc.render.resolution_y = 1920, 1080; sc.render.image_settings.color_mode = "RGBA"; render(sc, "backdrop")
