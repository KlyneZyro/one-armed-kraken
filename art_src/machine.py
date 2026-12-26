"""The brass cabinet, tentacles, UI plates and logo."""
import sys, json; from lib import *
which = sys.argv[1:] or ["cabinet", "tentacle", "ui", "logo"]
def rivets(pts, y, r, m):
    for x, z in pts: ball((x, y, z), r, m, (1, .6, 1), seg=16)
def along(w, h, cx, cz, step):
    n, k = round(w/step), round(h/step); p = []
    for i in range(n+1): p += [(cx-w/2+w*i/n, cz+h/2), (cx-w/2+w*i/n, cz-h/2)]
    for i in range(1, k): p += [(cx-w/2, cz-h/2+h*i/k), (cx+w/2, cz-h/2+h*i/k)]
    return p
if "cabinet" in which:
    sc = reset(); m = M(); lights(1.7); camera(sc, 1080, 1060)
    # outline: shoulders + domed top around the porthole
    def outline(g=0):
        p = [(-4.55-g, -5.0-g), (4.55+g, -5.0-g), (4.55+g, 2.9)]
        p += [(3.95+(.6+g)*math.cos(math.radians(a)), 2.9+(.95+g)*math.sin(math.radians(a))) for a in range(8, 91, 8)]
        p += [(2.35, 3.88+g), (1.95, 3.95+g)]
        p += [((1.62+g)*math.cos(math.radians(a)), 3.72+(1.5+g)*math.sin(math.radians(a))) for a in range(18, 163, 6)]
        p += [(-x, z) for x, z in [(1.95, 3.95+g), (2.35, 3.88+g)]]
        p += [(-3.95-(.6+g)*math.cos(math.radians(a)), 2.9+(.95+g)*math.sin(math.radians(a))) for a in range(88, 7, -8)]
        return p + [(-4.55-g, 2.9)]
    win = rrect(0, -.10, 7.5, 5.4, .22); port = circ(0, 4.0, .98)
    plate([outline(), win, port], .3, .7, m["red"], .06)
    plate([outline(.12), outline(-.10)[::-1]], .02, .4, m["brass"], .07)
    # window frame, two steps
    plate([rrect(0, -.10, 8.42, 6.32, .5), rrect(0, -.10, 8.18, 6.08, .42)], -.12, .16, m["brass"], .05)
    plate([rrect(0, -.10, 8.2, 6.1, .42), rrect(0, -.10, 7.55, 5.45, .25)], -.08, .1, m["dark"], .02)
    plate([rrect(0, -.10, 7.78, 5.68, .3), win], -.14, .3, m["brass"], .07)
    bulbs = along(7.98, 5.88, 0, -.10, .46)
    # leave room for the shove buttons
    bulbs = [b for b in bulbs if not (abs(b[1]+3.04) < .05 and min(abs(b[0]-(i-2)*1.5) for i in range(5)) < .66) and not (b[1] > 2.7 and abs(b[0]) < 1.0)]
    for x, z in bulbs: tor((x, -.16, z), .085, .022, m["brass"]); ball((x, -.17, z), .078, m["bulb"] if "bulb" in m else m["paper"], seg=16)
    # reel dividers
    for i in range(4): cyl(((i-1.5)*1.5, -.02, -2.82), ((i-1.5)*1.5, -.02, 2.62), .035, m["brass"])
    # porthole
    tor((0, -.12, 4.0), 1.14, .2, m["brass"]); tor((0, -.26, 4.0), .99, .05, m["gold"])
    rivets([(1.16*math.cos(TAU*i/12+.26), 4.0+1.16*math.sin(TAU*i/12+.26)) for i in range(12)], -.32, .06, m["gold"])
    # shoulder gauges
    for q in (-1, 1):
        x = q*3.05; tube([(q*4.35, -.1, 2.55), (q*4.35, -.25, 3.3), (q*4.0, -.25, 3.55), (q*3.5, -.2, 3.55)], .075, m["brass"])
        tube([(q*2.6, -.1, 3.6), (q*2.1, -.25, 3.75), (q*1.7, -.25, 3.55), (q*1.2, -.1, 3.6)], .075, m["brass"])
        cyl((x, .05, 3.6), (x, -.28, 3.6), .66, m["brass"], .60, seg=72); cyl((x, -.2, 3.6), (x, -.31, 3.6), .5, m["paper"], seg=72, bev=.01); tor((x, -.3, 3.6), .54, .05, m["gold"])
    # side columns
    for q in (-1, 1):
        cyl((q*4.38, -.1, -4.7), (q*4.38, -.1, 2.7), .11, m["brass"])
        for z in (-4.6, -2.9, -.4, 1.9): cyl((q*4.38, -.1, z-.09), (q*4.38, -.1, z+.09), .17, m["brass"])
    # trinket berths, screen y 935
    for i in range(5):
        x = (i-2)*1.42; plate([rrect(x, -4.02, 1.3, 1.2, .2), rrect(x, -4.02, 1.1, 1.0, .13)], -.12, .2, m["brass"], .05); plate([rrect(x, -4.02, 1.14, 1.04, .13)], -.02, .06, m["dark"], .01)
        rivets([(x+a*.57, -4.02+b*.52) for a in (-1, 1) for b in (-1, 1)], -.25, .035, m["gold"])
    # foot
    box((0, -.05, -5.06), (9.7, .9, .36), m["brass"], .09)
    rivets([(-4.5+.5*i, -5.06) for i in range(19)], -.52, .05, m["gold"])
    # sea growth
    random.seed(11)
    for cx, cz, n, sp in ((-4.5, -4.5, 13, .5), (4.55, -4.75, 9, .42), (4.42, 2.75, 7, .32), (-4.5, .7, 5, .28), (-1.75, 4.55, 5, .22), (3.4, -4.95, 4, .3)):
        for _ in range(n): barnacle(m["grey"], m["black"], cx+random.gauss(0, sp*.6), -.42-random.random()*.1, cz+random.gauss(0, sp*.7), random.uniform(.08, .2), random.uniform(-.3, .3), random.uniform(-.4, .4))
    def coral(x, z, h, c):
        for _ in range(9):
            a = random.uniform(-.9, .9); l = h*random.uniform(.6, 1.1); tube([(x, -.45, z), (x+a*.3*l, -.55, z+l*.5), (x+a*.55*l+random.uniform(-.1, .1), -.5, z+l)], [.085, .06, .045], c); ball((x+a*.55*l, -.5, z+l), .06, c, seg=12)
    coral(-4.75, -5.0, 1.25, m["coral"]); coral(4.85, -5.05, .95, m["peach"]); coral(4.62, 3.0, .7, m["coral"])
    json.dump([[540+x*100, 530-z*100] for x, z in bulbs], open(os.path.join(OUT, "bulbs.json"), "w"))
    render(sc, "cabinet")
if "tentacle" in which:
    sc = reset(); m = M(); lights(1.2); camera(sc, 1100, 170); random.seed(2)
    rr = lambda t: .66*(1-t)**.85+.05
    o = tube([(-5.4+10.7*i/14, 0, .06*math.sin(i*1.3)) for i in range(15)], [rr(i/14) for i in range(15)], m["plum"], 12)
    t = .015
    while t < .97:
        r = rr(t); x = -5.4+10.7*t
        lathe([(0, .02), (r*.16, .02), (r*.22, .10*r), (r*.30, .13*r), (r*.34, .02), (r*.3, -.15*r)], m["peach"], (x, -r*.80, -r*.52), (math.pi/2+.55, 0, 0), 28); t += .034*(1-t)**.6+.008
    render(sc, "tentacle")
if "ui" in which:
    sc = reset(); m = M(); lights(1); camera(sc, 360, 110)   # enamel rule plate
    plate([rrect(0, 0, 3.5, 1.0, .14)], .05, .12, m["brass"], .05); plate([rrect(0, 0, 3.32, .82, .09)], -.03, .1, m["cream2"] if "cream2" in m else m["paper"], .03)
    rivets([(a*1.55, b*.3) for a in (-1, 1) for b in (-1, 1)], -.12, .05, m["steel"]); render(sc, "plate")
    sc = reset(); m = M(); lights(1); camera(sc, 300, 300)   # 9-patch panel
    plate([rrect(0, 0, 2.92, 2.92, .3), rrect(0, 0, 2.6, 2.6, .18)], 0, .22, m["brass"], .07); plate([rrect(0, 0, 2.7, 2.7, .2)], .12, .06, m["dark"], .01)
    rivets([(a*1.3, b*1.3) for a in (-1, 1) for b in (-1, 1)], -.16, .07, m["gold"]); render(sc, "panel")
    for n, k in (("btn_red", "red"), ("btn_teal", "teal")):
        sc = reset(); m = M(); lights(1); camera(sc, 320, 120)
        plate([rrect(0, 0, 3.08, 1.08, .34), rrect(0, 0, 2.8, .8, .24)], .05, .2, m["brass"], .06); plate([rrect(0, 0, 2.78, .78, .22)], -.05, .3, m[k], .12); render(sc, n)
    sc = reset(); m = M(); lights(1); camera(sc, 84, 84)
    cyl((0, .1, 0), (0, -.1, 0), .38, m["brass"], .34); plate([[(-.2, -.10), (.2, -.10), (0, .2)]], -.12, .12, m["red"], .03); render(sc, "arrow")
    sc = reset(); m = M(); lights(1); camera(sc, 130, 130)   # lever knob socket
    cyl((0, .2, 0), (0, -.2, 0), .56, m["brass"], .46); tor((0, -.2, 0), .4, .07, m["gold"]); cyl((0, -.15, 0), (0, -.24, 0), .34, m["dark"]); rivets([(.5*math.cos(TAU*i/6), .5*math.sin(TAU*i/6)) for i in range(6)], -.12, .04, m["steel"]); render(sc, "socket")
    sc = reset(); m = M(); lights(1); camera(sc, 90, 90); ball((0, 0, 0), .4, m["red"]); render(sc, "knob")
if "logo" in which:
    sc = reset(); m = M(); lights(1.3); camera(sc, 1000, 440, 6)
    g2 = mat("g2", (1, .60, .16), .8, .42, bump=.05); r2 = mat("r2", (.72, .04, .03), 0, .3, coat=.8, bump=.05); edge = mat("edge", (.09, .01, .03), 0, .4, coat=.4)
    text("ONE-ARMED", 1.45, g2, (0, 0, 1.3), .16, .035); text("KRAKEN", 2.45, r2, (0, 0, -.5), .22, .05)
    text("KRAKEN", 2.45, g2, (0, .22, -.5), .05, .055)
    render(sc, "logo")
    from PIL import Image, ImageFilter  # dark keyline and drop shadow, cleaner than a fat bevel
    f = os.path.join(OUT, "logo.png"); im = Image.open(f).convert("RGBA"); a = im.getchannel("A"); k = a
    for _ in range(4): k = k.filter(ImageFilter.MaxFilter(5))
    k = k.filter(ImageFilter.GaussianBlur(1.2)); base = Image.new("RGBA", im.size, (38, 8, 22, 0)); base.putalpha(k)
    sh = Image.new("RGBA", im.size, (0, 0, 0, 0)); sh.putalpha(k.transform(k.size, Image.AFFINE, (1, 0, 0, 0, 1, -10)).filter(ImageFilter.GaussianBlur(7)).point(lambda v: v*.6)); sh.alpha_composite(base); sh.alpha_composite(im); sh.save(f)
