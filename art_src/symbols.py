"""Reel symbols (256 px) and trinkets (192 px)."""
import sys; from lib import *
def star(n, R, r, k=10):
    p = []
    for i in range(n*k):
        a = TAU*i/(n*k); t = (0.5+0.5*math.cos(n*a))**1.6; q = r+(R-r)*t; p.append((q*math.sin(a), q*math.cos(a)))
    return p
def herring(m):
    o = [ball((-.12, 0, 0), .7, m["silver"], (1, .42, .56)), ball((-.10, .02, .07), .69, m["blue"], (1, .42, .5))]
    o.append(plate([[(.36, 0), (.62, .16), (.92, .46), (.86, .2), (.74, 0), (.86, -.2), (.92, -.46), (.62, -.16)]], 0, .12, m["gold"], .04))
    o.append(plate([[(-.4, .3), (-.2, .62), (.0, .66), (.22, .54), (.3, .2)]], 0, .1, m["gold"], .03)); o.append(plate([[(-.22, -.3), (-.02, -.6), (.14, -.56), (.2, -.25)]], 0, .1, m["gold"], .03))
    o += [ball((-.54, -.24, .1), .15, m["white"]), ball((-.58, -.36, .1), .085, m["black"]), ball((-.61, -.43, .14), .025, m["white"], seg=10)]
    for i in range(3): o.append(tor((-.2+.22*i, -.24+.03*i, -.02), .2-.02*i, .024, m["teal"], (math.pi/2, .5, 0), (.5, 1, 1)))
    o.append(plate([[(-.2, .02), (.08, .1), (.12, -.12)]], -.33, .06, m["gold"], .02))
    o.append(tube([(-.8, -.1, -.1), (-.72, -.2, -.17), (-.6, -.25, -.13)], .022, m["black"])); group(o, (0, .22, 0), (.04, 0, 0), 1.12)
def starfish(m):
    o = [ball((0, 0, 0), .4, m["coral"], (1, .5, 1))]
    for i in range(5):
        a = TAU*i/5; d = Vector((math.sin(a), 0, math.cos(a))); w = Vector((math.cos(a), 0, -math.sin(a)))
        t = tube([d*q + w*(.07*math.sin(q*4)) for q in (0, .3, .6, .85, 1.02)], [.36, .34, .25, .17, .09], m["coral"]); t.scale = (1, .6, 1); o.append(t)
        for k in range(7): r = .1+.135*k; o.append(ball(d*r + w*(.07*math.sin(r*4)) + Vector((0, -.215+.018*k, 0)), .06-.005*k, m["cream"], seg=14))
        for k in range(4):
            for q in (-1, 1): r = .32+.15*k; o.append(ball(d*r + w*(q*(.17-.028*k)) + Vector((0, -.16+.015*k, 0)), .032, m["cream"], seg=10))
    group(o, (0, .12, 0), (0, 0, -.06), 1.02)
def nautilus(m):
    n = 60; k = .14
    for i in range(n):
        th = i/(n-1)*TAU*2; r = .66*math.exp(-k*th); a = .55+th
        ball((r*math.cos(a)-.06, -.02*th, r*math.sin(a)+.04), .46*r+.015, m["stripe"] if i % 6 in (1, 2) else m["shell"], (1, .8, 1), seg=28)
    a = .55; x, z = .66*math.cos(a)-.06, .66*math.sin(a)+.04
    for q in range(6): tube([(x-.12+.07*q, -.1, z+.05), (x+.02+.07*q, -.3, z+.3), (x+.22-.02*q, -.3, z+.42-.13*q), (x+.42-.04*q, -.25, z+.38-.17*q)], [.12, .08, .055, .02], m["peach"])
    ball((x+.02, -.28, z+.02), .13, m["white"]); ball((x+.04, -.39, z+.02), .07, m["black"])
def anchor(m):
    s = m["steel"]; o = [cyl((0, 0, -.8), (0, 0, .6), .1, s), tor((0, 0, .78), .2, .06, s), cyl((-.42, 0, .42), (.42, 0, .42), .075, s), ball((-.44, 0, .42), .11, s), ball((.44, 0, .42), .11, s)]
    arc = [(.8*math.sin(a), 0, -.05-.8*math.cos(a)) for a in [(-1.25+2.5*i/10) for i in range(11)]]; o.append(tube(arc, [.06, .08, .1, .12, .13, .13, .13, .12, .1, .08, .06], s))
    for q in (-1, 1): o.append(plate([[(q*.95, .02), (q*.52, -.12), (q*.86, -.48)][::q]], 0, .14, s, .04))
    o.append(tube([(-.2, -.1, .8), (-.35, -.2, .4), (.2, -.22, .1), (.12, -.22, -.3), (-.25, -.2, -.5), (-.1, -.2, -.85)], .045, m["cream"])); group(o, (0, .18, 0))
def doubloon(m):
    g = m["gold"]; o = [cyl((0, .1, 0), (0, -.08, 0), .92, g, seg=72, bev=.03), tor((0, -.09, 0), .84, .05, g)]
    o += [ball((0, -.1, .14), .36, g, (1, .4, .95)), box((0, -.13, -.2), (.34, .16, .22), g, .05), ball((-.14, -.24, .1), .1, m["dark"], (1, .4, 1.1)), ball((.14, -.24, .1), .1, m["dark"], (1, .4, 1.1))]
    for i in range(4): a = TAU*i/6; o.append(tube([(.16*(i-1.5), -.1, -.3), (.2*(i-1.5), -.14, -.48), (.28*(i-1.5)+.05, -.12, -.6)], [.06, .05, .03], g))
    for i in range(24): a = TAU*i/24; o.append(ball((.7*math.cos(a), -.09, .7*math.sin(a)), .03, g, seg=10))
    group(o, (0, 0, .3))
def lantern(m):
    b = m["brass"]; o = [cyl((0, 0, -.85), (0, 0, -.62), .5, b), cyl((0, 0, .42), (0, 0, .62), .5, b, .3), cyl((0, 0, .6), (0, 0, .74), .2, b), tor((0, 0, .86), .17, .045, b), ball((0, 0, -.1), .33, m["glow"], (1, 1, 1.35)), cyl((0, 0, -.62), (0, 0, .42), .42, m["glass"])]
    for i in range(6): a = TAU*i/6+.3; o.append(cyl((.45*math.cos(a), .45*math.sin(a), -.65), (.45*math.cos(a), .45*math.sin(a), .45), .04, b))
    o.append(tor((0, 0, -.1), .46, .035, b, (0, 0, 0))); group(o, (.12, .08, 0), scale=1.05)
def pearl(m):
    def shell(fl):
        rs = []
        for i in range(9):
            a = math.radians(-68+17*i); q = .92-.12*abs(i-4)/4
            rs.append(tube([(0, 0, 0), (.45*math.sin(a), .16, .45*q*math.cos(a)), (.92*math.sin(a), .05, q*math.cos(a))], [.08, .17, .15], m["coral"] if i % 2 else m["cream"]))
        rs.append(ball((0, .12, .4), .5, m["peach"], (1.45, .25, .85))); return rs
    group(shell(1), (-.12, 0, 0), (0, .3, -.12), .98); group(shell(-1), (math.pi/2+.35, 0, 0), (0, .3, -.3), .98)
    ball((0, -.35, -.02), .36, m["pearl"]); tor((0, -.3, -.3), .3, .07, m["peach"], (0, 0, 0))
def barn(m):
    random.seed(4); o = []
    for x, z, r in ((0, .08, .56), (-.58, -.25, .4), (.56, -.3, .44), (-.42, .5, .33), (.5, .42, .32), (.02, -.62, .38), (-.86, .2, .2), (.9, .08, .2)): o.append(barnacle(m["grey"], m["black"], x, random.uniform(-.1, .1), z, r, -z*.3, x*.4))
def wild(m):
    ball((0, .1, 0), .9, m["plum"], (1, .5, .92)); ball((0, -.18, 0), .62, m["white"], (1, .6, 1)); ball((0, -.36, 0), .46, m["glow2"], (1, .5, 1)); ball((0, -.5, 0), .3, m["black"], (.36, .5, 1.05))
    ball((-.2, -.62, .24), .08, m["white"], seg=16)
    for i in range(8): a = TAU*i/8+.2; tube([(.72*math.cos(a), 0, .68*math.sin(a)), (.95*math.cos(a), -.1, .9*math.sin(a)), (1.08*math.cos(a+.3), -.05, 1.02*math.sin(a+.3))], [.17, .11, .03], m["plum"])
def mine(m):
    ball((0, 0, 0), .62, m["steel"]); tor((0, 0, 0), .63, .05, m["brass"], (0, .35, 0))
    for v in ((0, -.5, 1), (0, -.5, -1), (1, -.5, 0), (-1, -.5, 0), (.72, -.35, .72), (-.72, -.35, .72), (.72, -.35, -.72), (-.72, -.35, -.72)):
        d = Vector(v).normalized(); cyl(d*.56, d*.92, .1, m["steel"], .07); ball(d*.94, .09, m["red"], seg=16)
    ball((0, -.62, 0), .17, m["rglow"], (1, .5, 1)); tor((0, -.6, 0), .2, .04, m["brass"])
SY = dict(herring=herring, starfish=starfish, nautilus=nautilus, anchor=anchor, doubloon=doubloon, lantern=lantern, pearl=pearl, barnacle=barn, eye=wild, mine=mine)

# ---- trinkets
def hook(m): tube([(0, 0, .75), (0, 0, .2), (0, 0, -.3), (.1, 0, -.75), (.6, 0, -.7), (.68, 0, -.2), (.6, 0, .0)], [.09, .09, .1, .11, .1, .07, .01], m["steel"]); tor((0, 0, .85), .14, .05, m["steel"]); tube([(0, 0, .95), (-.3, -.1, .9), (-.5, 0, .5), (-.75, 0, .6)], .05, m["cream"])
def pump(m): cyl((0, 0, -.85), (0, 0, .35), .32, m["teal"]); cyl((0, 0, -.9), (0, 0, -.75), .5, m["brass"]); cyl((0, 0, .3), (0, 0, .45), .38, m["brass"]); tube([(0, -.2, 0), (.5, -.2, .05), (.72, -.2, -.1), (.72, -.2, -.35)], .12, m["brass"]); cyl((0, 0, .4), (0, 0, .7), .07, m["steel"]); cyl((-.8, 0, .95), (.25, 0, .6), .08, m["wood"])
def bolts(m):
    for x, z, a in ((-.35, .2, .3), (.4, -.2, -.5)): group([plate([circ(0, .5, .36, 6)], 0, .3, m["steel"], .05), cyl((0, 0, .35), (0, 0, -.7), .15, m["steel"])]+[tor((0, 0, .15-.13*i), .16, .035, m["brass"], (0, 0, 0)) for i in range(6)], (0, a, 0), (x, 0, z), .95)
def legs(m): box((-.05, 0, .25), (.55, .5, 1.05), m["wood"], .12); box((.18, -.02, -.5), (1.05, .55, .5), m["wood"], .2); box((.18, -.02, -.8), (1.15, .6, .12), m["black"], .04); box((-.05, 0, .78), (.66, .6, .22), m["red"], .08); box((.05, -.3, -.38), (.32, .1, .26), m["gold"], .04)
def compass(m): cyl((0, .1, 0), (0, -.12, 0), .85, m["brass"], seg=72); cyl((0, -.05, 0), (0, -.14, 0), .7, m["paper"], seg=72); group([plate([[(0, .6), (-.14, 0), (.14, 0)]], -.2, .06, m["red"], .02), plate([[(0, -.6), (.14, 0), (-.14, 0)]], -.2, .06, m["steel"], .02)], (0, .6, 0)); ball((0, -.22, 0), .08, m["gold"]); tube([(-.5, -.2, .5), (-.2, -.2, .2), (-.3, -.2, -.05), (.15, -.2, -.3), (.1, -.2, -.6)], .018, m["black"]); tor((0, 0, .95), .13, .05, m["brass"])
def helmet(m):
    b = m["brass"]; ball((0, 0, .1), .72, b); cyl((0, 0, -.8), (0, 0, -.5), .85, b, .6); cyl((0, -.5, .12), (0, -.76, .12), .4, b); cyl((0, -.7, .12), (0, -.79, .12), .3, m["ink"]); tor((0, -.76, .12), .34, .07, b)
    for q in (-1, 1): cyl((q*.55, -.2, .15), (q*.8, -.3, .15), .22, b); ball((q*.78, -.3, .15), .15, m["ink"], (.4, 1, 1))
    for i in range(3): cyl((-.3, -.8, .02+.1*i), (.3, -.8, .02+.1*i), .02, b)
def ring(m): tor((0, 0, -.2), .55, .1, m["gold"], (math.pi/2+.25, 0, 0)); ball((0, -.1, .5), .36, m["ink"]); 
def bottle(m): group([lathe([(0, -.9), (.36, -.88), (.4, -.8), (.4, .1), (.34, .3), (.14, .5), (.13, .8), (.18, .82), (.18, .88)], m["glass"]), cyl((0, 0, .75), (0, 0, 1.02), .12, m["wood"]), cyl((-.1, 0, -.6), (.1, 0, .25), .2, m["paper"]), tor((0, 0, -.18), .21, .03, m["red"], (.1, .23, 0))], (0, .5, 0))
def bell(m): lathe([(0, .6), (.25, .58), (.38, .35), (.44, -.1), (.62, -.45), (.8, -.55), (.8, -.62), (.6, -.6)], m["gold"]); ball((0, -.1, -.68), .17, m["steel"]); tor((0, 0, .75), .16, .05, m["gold"]); tor((0, 0, -.2), .48, .03, m["brass"], (0, 0, 0)); tube([(0, -.2, -.8), (.1, -.2, -.95), (0, -.1, -1.05)], .04, m["cream"])
def tmap(m): group([box((0, 0, 0), (1.35, .05, 1.0), m["paper"], .02), cyl((-.72, -.03, -.55), (-.72, -.03, .55), .12, m["paper"]), cyl((.72, -.03, -.55), (.72, -.03, .55), .12, m["paper"]), plate([[(.2, .3), (.28, .38), (.38, .28), (.48, .38), (.56, .3), (.46, .2), (.56, .1), (.48, .02), (.38, .12), (.28, .02), (.2, .1), (.3, .2)]], -.06, .04, m["red"], .01)]+[ball((-.45+.13*i, -.05, -.3+.28*math.sin(i*.9)+.04*i), .04, m["stripe"], seg=10) for i in range(5)], (0, .15, .1))
def light(m):
    for i in range(4): cyl((0, 0, -.9+.34*i), (0, 0, -.56+.34*i), .45-.06*i, m["white"] if i % 2 else m["red"], .39-.06*i, bev=.005)
    cyl((0, 0, .44), (0, 0, .52), .32, m["dark"]); cyl((0, 0, .52), (0, 0, .78), .18, m["glow"]); cyl((0, 0, .78), (0, 0, 1.0), .28, m["red"], .02); cyl((0, .0, -1), (0, 0, -.88), .7, m["grey"])
def cannon(m):
    for x, z in ((-.42, -.4), (.42, -.4), (0, .3)): ball((x, 0, z), .44, m["ball"])
def crown(m):
    lathe([(.62, -.5), (.66, -.5), (.68, -.1), (.64, -.1)], m["gold"], rot=(.2, 0, 0))
    for i in range(7): a = TAU*i/7-1.57; x, y = .64*math.cos(a), .64*math.sin(a); tube([(x, y, -.2), (x*1.1, y*1.1, .2), (x*1.0+.08, y*1.05, .5), (x*1.2, y*1.15, .75)], [.13, .11, .08, .05], m["coral"]); ball((x*1.2, y*1.15, .78), .09, m["pearl"], seg=20)
def ship(m): lathe([(0, -.8), (.5, -.78), (.55, -.68), (.55, .3), (.45, .5), (.18, .64), (.16, .95), (.22, .97)], m["glass"], rot=(0, 1.35, 0), loc=(-.05, 0, -.1)); plate([[(-.5, 0), (.4, 0), (.3, -.24), (-.4, -.24)]], 0, .22, m["wood"], .04); m["glass"].node_tree.nodes["Principled BSDF"].inputs["Alpha"].default_value = .14; cyl((-.05, 0, 0), (-.05, 0, .48), .025, m["wood"]); plate([[(-.38, .06), (.26, .06), (.18, .42), (-.3, .42)]], -.05, .04, m["cream"], .01); cyl((.8, 0, .1), (1.05, 0, .15), .15, m["wood"])
def roger(m):
    cyl((-.75, 0, -1), (-.75, 0, .95), .05, m["wood"]); ball((-.75, 0, .98), .09, m["gold"]); plate([[(-.7, .85), (-.2, .92), (.3, .8), (.85, .88), (.8, .3), (.84, -.2), (.3, -.28), (-.2, -.18), (-.7, -.25)]], 0, .05, m["ball"], .015)
    ball((.08, -.06, .42), .25, m["white"], (1, .3, .9)); box((.08, -.07, .16), (.22, .1, .16), m["white"], .03); ball((-.02, -.14, .4), .07, m["black"], (1, .5, 1)); ball((.18, -.14, .4), .07, m["black"], (1, .5, 1)); cyl((-.3, -.05, .0), (.46, -.05, -.12), .04, m["white"]); cyl((-.3, -.05, -.12), (.46, -.05, .0), .04, m["white"])
def inkpot(m): lathe([(0, -.75), (.62, -.72), (.7, -.6), (.66, -.1), (.4, .15), (.26, .2), (.26, .38), (.34, .42)], m["glass"]); lathe([(0, -.7), (.58, -.68), (.62, -.55), (.6, -.25), (0, -.25)], m["ink"]); cyl((0, 0, .36), (0, 0, .46), .34, m["brass"]); tube([(0, 0, .2), (.1, -.1, .6), (.4, 0, .75), (.5, 0, .45), (.3, -.1, .4)], [.16, .14, .1, .07, .03], m["plum"]); tube([(-.05, 0, .2), (-.2, -.1, .6), (-.5, 0, .7), (-.55, 0, .95)], [.14, .11, .07, .02], m["plum"])
TR = dict(hook=hook, pump=pump, bolts=bolts, sealegs=legs, compass=compass, helmet=helmet, ring=ring, bottle=bottle, bell=bell, map=tmap, lighthouse=light, cannonballs=cannon, crown=crown, shipbottle=ship, roger=roger, inkpot=inkpot)
names = sys.argv[1:]
for n, f in {**{"sym_"+k: v for k, v in SY.items()}, **{"tr_"+k: v for k, v in TR.items()}}.items():
    if names and not any(n.startswith(q) for q in names): continue
    sc = reset(); m = M(); m["ball"] = mat("ball", (.03, .035, .045), .6, .35, bump=.3); m["blue"] = mat("blue", (.03, .22, .5), .35, .25, bump=.25, bscale=16, coat=.5); m["glow2"] = mat("g2", (1, .5, .05), 0, .3, emit=.35, bump=.4, bscale=12, coat=1)
    lights(); q = 246 if n[0] == "s" else 216; camera(sc, q, q, 10); f(m); render(sc, n, 104 if n[0] == "s" else 100)
