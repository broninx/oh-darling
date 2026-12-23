from b6 import *
RU, WG, ZN, PW, CB = "Metal_Rust", "Wood_Grey", "Metal_Zinc", "Wood_Walnut", "Cardboard"
# ---------------------------------------------------------------- the inside of Roger's shelter
W, D, H = 5.0, 4.0, 2.65
a = Asset("shelter_interior", "rooms", size=(5.4, 4.4, 2.9), tris=12000)
ops = [dict(side="s", at=.6, w=.90, h=1.98), dict(side="n", at=1.75, w=.70, h=.5, z=1.3, kind="window")]
a.room(W, D, h=H, openings=ops, wall=WG, outer="Stone_Dark", skirt=None, sub="Soil")
g = a.rng.uniform; X, Y = W/2, D/2
def panel(kind, w, h, tone):
    """Wall piece, front to -Y, back at y = 0, bottom centre at the origin."""
    if kind == "planks":
        n = max(1, round(w/.15)); q = w/n; m = a.rng.choice((WG, WG, PW, CB))
        for i in range(n): hh = h-g(0, .10)*(h > 1.2); a.box((q-.008, .03+.006*(i % 2), hh), (-w/2+q*(i+.5), -.013, hh/2), m, 0, tone=tone*g(.84, 1.10))
        if h > .8:
            for z in (h*.22, h*.74): a.box((w-.03, .022, .07), (0, -.038, z), m, 0, r=(0, g(-1.5, 1.5), 0), tone=tone*.8)
    elif kind == "sheet":
        m = a.rng.choice((ZN, ZN, RU)); hh = h-g(0, .06); a.box((w, .02, hh), (0, -.008, hh/2), m, 0, tone=tone*.92); n = max(2, round(w/.11))
        for i in range(n): a.box((.05, .022, hh-.012), (-w/2+w*(i+.5)/n, -.022, hh/2), m, 0, tone=tone*g(.98, 1.08))
    elif kind == "door":
        m = a.rng.choice(("Paint_Teal", "Fabric_Cream")); hh = min(h, 2.02); a.box((w, .04, hh), (0, -.018, hh/2), m, .006, tone=tone*.92)
        for z in ([.45, 1.35] if hh > 1.5 else [.45]): a.box((w*.68, .016, min(.62, hh*.6)), (0, -.040, z+.03), m, 0, tone=tone*.80)
        if hh > 1.5: ball(a, .03, (w*.40, -.055, 1.0), RU, 6); h > 2.1 and a.box((w+.02, .032, h-hh-.02), (0, -.015, hh+(h-hh)/2), WG, 0, tone=.85)
    else: a.box((w, .024, h), (0, -.010, h/2), CB if kind == "card" else "Tarp_Blue", 0, tone=tone)
def clad(place, L0, L1, h, seq):
    p, i = L0, 0
    while p < L1-.05:
        k, w = seq[i % len(seq)]; w = min(w, L1-p); w = L1-p if L1-p-w < .2 else w
        with place(p+w/2): panel(k, w-.006, h, g(.92, 1.06))
        p += w; i += 1
north = lambda q: sub(a, (q, Y+.004, .0)); west = lambda q: sub(a, (-X-.004, q, 0), 90)
clad(north, -X+.04, 1.36, H-.04, [("planks", .62), ("sheet", .78), ("door", .80), ("planks", .47), ("sheet", .66), ("planks", .53)])
clad(north, 2.14, X, H-.04, [("sheet", .4)])
with sub(a, (1.75, Y+.004, 0)): panel("planks", .76, 1.24, 1)
with sub(a, (1.75, Y+.004, 1.86)): panel("sheet", .76, H-.04-1.86, .95)
clad(west, -Y, Y-.04, H-.04, [("sheet", .74), ("planks", .62), ("card", .66), ("door", .82), ("sheet", .55), ("planks", .61)])
south = lambda q: sub(a, (q, -Y-.196, -.02)); east = lambda q: sub(a, (X+.196, q, -.02), 90)
clad(south, -X-.18, .13, .98, [("planks", .75), ("door", .85), ("sheet", .64), ("planks", .6)]); clad(south, 1.07, X+.18, .98, [("sheet", .8), ("planks", .83)])
clad(east, -Y-.18, Y+.18, .98, [("sheet", .92), ("planks", .74), ("tarp", .52), ("sheet", .70), ("door", .80), ("planks", .72)])
for x, y, h in ((-X+.05, Y-.05, H-.02), (X-.05, Y-.055, H-.06), (-X+.055, -Y+.05, H-.05)): a.box((.10, .10, h), (x, y, h/2+.008), PW, .012, r=(0, 0, 4))       # rough posts
for x in (.6-.45-.03, .6+.45+.03): a.box((.07, .24, 1.03), (x, -Y-.10, .515), PW, .008)
a.box((.90, .212, .03), (.6, -Y-.1, -.012), PW, 0)
a.window("n", 1.75, .70, .5, 1.3, (W, D), mat=PW, bars=(2, 1), sill=True)
a.box((.30, .02, .05), (1.62, Y-.045, 1.62), "Fabric_Cream", 0, r=(0, 38, 0)); a.box((.30, .023, .05), (1.62, Y-.045, 1.62), "Fabric_Cream", 0, r=(0, -40, 0))
# floor: mud, planks, cardboard, carpets
s = .5
for i in range(10):
    for j in range(8): a._slab(-X+i*s, -Y+j*s, -X+(i+1)*s, -Y+(j+1)*s, "Soil", g(.92, 1.2), 0)
def flat(x, y, w, d, z, m, r=0, tone=None): a.box((w, d, .016), (x, y, z), m, 0, r=(0, 0, r), tone=tone)
for i in range(9): flat(-2.18+g(-.03, .03)+.0, 0, .0, 0, 0, WG) if False else a.box((.21, g(3.2, 3.7), .022), (-2.307+.225*i, g(-.08, .08), .003+.0022*(i % 3)), (WG, PW, WG, CB)[i % 4], 0, r=(0, 0, g(-.8, .8)), tone=g(.85, 1.1))
flat(1.35, .95, 1.5, 1.2, .004, CB, 4); flat(1.5, -.55, 1.3, 1.1, .0065, CB, -7, .88); flat(.55, -1.45, .95, .8, .009, CB, 3, 1.08); flat(1.6, .35, .9, .7, .0125, CB, 12, .95)
flat(-.05, -.12, 1.9, 1.35, .018, "Fabric_Oxblood", -9, .95)
with sub(a, (-.05, -.12, .0225), -9):
    for q in (-.83, .83): a.box((.06, 1.25, .016), (q, 0, 0), CB, 0, tone=1.2)
    for q in (-.56, .56): a.box((1.58, .05, .016), (0, q, 0), CB, 0, tone=1.2)
    a.box((.5, .34, .016), (.25, .05, .001), "Paint_Teal", 0, r=(0, 0, 14))
a.layer("exterior")
for i, (x, w, m) in enumerate(((-1.9, 1.3, ZN), (-.7, 1.25, RU), (.5, 1.3, ZN), (1.75, 1.4, "Tarp_Blue"))): a.box((w, 4.7, .03), (x, -.02, 2.825+.012*(i % 2)), m, 0, r=(0, 0, (1, -1.5, 1, -1)[i]), tone=.95)
for x, y in ((-1.2, .8), (.9, -.9), (1.8, 1.0)): tyre(a, .3, .18, (x, y, 2.93), seg=12)
a.layer(""); a.collide_room(W, D, H, openings=ops); a.done()
# ---------------------------------------------------------------- bed: head to -X
a = Asset("shelter_bed", "beds", size=(2, 1.1, .5), tris=1200)
for x in (-.50, .49):
    for y in (-.46, 0, .46): a.box((.94, .09, .08), (x, y, .045), WG, 0, tone=.8)
    for k in range(5): a.box((.15, 1.06, .022), (x-.40+.2*k, 0, .0965), WG, 0, tone=g(.9, 1.1) if False else .95+.04*(k % 3))
a.cushion((1.92, .98, .20), (0, 0, .19), "Fabric_Cream", 8, 2, tone=.86); a.cushion((.42, .66, .15), (-.70, .02, .33), "Fabric_Cream", 3, 2, r=(0, 6, 5), tone=.98)
N3 = lambda x, y, o: noise.noise((x*3+o, y*3, o))
edge = lambda v, d: -d*max(0, abs(2*v-1)-.82)/.18
sheet(a, lambda u, v: (-.30+1.24*u, -.56+1.08*v, .329+.035*N3(u*1.5, v*1.5, 1)+edge(v, .13)), 5, 6, "Fabric_Olive", .03)
sheet(a, lambda u, v: (.02+.80*u+.10*v, -.581+.866*v, .391+.043*N3(u*1.6, v*1.6, 5)+(-.17*max(0, .2-v)/.2)-.02*u), 4, 5, "Fabric_Oxblood", .035)
a.cushion((.40, .56, .11), (.74, .16, .39), "Fabric_Blue", 5, 1, r=(3, -2, 12)); a.cushion((.38, .54, .07), (.75, .15, .46), "Fabric_Blue", 5, 1, r=(3, -2, 9), tone=1.12)
a.socket("seat_1", (.1, -.45, .4)); a.collide_box((2, 1.05, .4)); a.done()
# ---------------------------------------------------------------- armchair
a = Asset("shelter_armchair", "seating", size=(1, 1, .95), tris=1200)
F = "Fabric_Olive"
a.box((.84, .80, .16), (0, .02, .22), F, .03, tone=.85); a.cushion((.62, .68, .20), (.01, -.10, .37), F, 5, 2, r=(0, 2, 2), tone=1.08)
a.cushion((.78, .26, .68), (0, .35, .61), F, 5, 2, r=(-10, 2, 0))
for s in (-1, 1): a.cushion((.20, .86, .36), (s*.40, -.03, .42), F, 5, 2, r=(0, s*3, 0), tone=.94)
for x, y in ((-.36, -.32), (-.36, .36), (.36, .36)): a.cyl(.03, .16, (x, y, .08), PW, 7, top=.036)
for z in (.036, .108): a.box((.20, .10, .078), (.34, -.31, z), "Brick_Red", .006, r=(0, 0, 12 if z > .05 else 5), tone=.9+z)
a.blob((.15, .14, .07), (-.40, -.30, .585), "Fabric_Cream", 1, .15); a.box((.17, .02, .12), (.17, .236, .72), "Fabric_Ochre", 0, r=(-10, 8, 0)); a.box((.012, .02, .15), (-.13, .238, .74), "Fabric_Cream", 0, r=(-10, 30, 0))
sheet(a, lambda u, v: (.30+.23*u, -.36+.50*v, .618+.02*sin(v*9)-.20*max(0, u-.75)*2), 4, 3, "Fabric_Oxblood", .025)
fit(a, 0, (-.49, -.49, 0), (.49, .49, .95)); a.socket("seat_1", (0, -.1, .47)); a.collide_box((.95, .9, .5)); a.collide_box((.8, .28, .9), (0, .34, .45)); a.done()
# ---------------------------------------------------------------- crate table, shelf
a = Asset("shelter_crate_table", "tables", size=(.7, .6, .48), tris=600)
a.box((.58, .48, .40), (0, 0, .215), "Wood_Dark", 0)
for s in (-1, 1):
    for z in (.08, .21, .34): a.box((.64, .025, .105), (0, s*.255, z), WG, 0, tone=.9+.1*((z*100) % 2)); a.box((.025, .488, .105), (s*.305, 0, z), WG, 0)
    for x in (-.285, .285): a.box((.05, .022, .42), (x, s*.274, .21), WG, 0, tone=.8)
for k in range(4): a.box((.70, .142, .03), (.0+.006*(k % 2), -.222+.148*k, .435+.004*(k % 2)), "Wood_Oak", 0, r=(0, 0, (.6, -.8, .4, -.5)[k]), tone=(1, .9, 1.06, .95)[k])
a.lathe([(0, 0), (.036, 0), (.04, .034), (.032, .034), (.028, .012), (0, .012)], "Ceramic_White", (-.2, -.12, .449), 8); a.box((.2, .14, .008), (.16, .06, .455), "Paper", 0, r=(0, 0, 18)); a.lathe([(.034, 0), (.044, 0), (.044, .006), (.034, .006), (.034, 0)], PW, (.12, .08, .457), 9)
a.socket("top_1", (0, 0, .46)); a.collide_box((.68, .58, .45)); a.done()
a = Asset("shelter_shelf", "storage", size=(1.5, .3, 1.35), tris=1800)
for k, z in enumerate((.36, .74, 1.11)):
    a.box((1.5 if k == 1 else 1.46, .28, .032), (.012*(k-1), 0, z), (WG, PW, WG)[k], .005, r=(0, (.5, -.6, .4)[k], 0))
    b, e = (0, .345) if k == 0 else ((.376, .725) if k == 1 else (.756, 1.095)); n = 5; h = (e-b)/n
    for s in (-1, 1):
        for q in range(n): a.box((.20+.014*(q % 2), .24-.012*(q % 2), h+.006), (s*.60+.008*((q*7) % 3-1), 0, b+h*(q+.5)), a.rng.choice(("Brick_Red", "Brick_Red", "Stone_Grey")) , 0, tone=a.rng.uniform(.85, 1.1))
def row(z, n, x0, x1):
    for i in range(n):
        x = x0+(x1-x0)*i/(n-1)+a.rng.uniform(-.012, .012); y = a.rng.uniform(-.06, .05); k = a.rng.random()
        if k < .55: bottle(a, (x, y, z), a.rng.choice(("Leaf_Dark", "Leaf_Dark", PW, "Paper")), a.rng.uniform(.17, .24), a.rng.uniform(.028, .036), seg=6)
        else: a.cyl(.036, .10, (x, y, z+.05), a.rng.choice((ZN, "Paint_Red", ZN)), 7, r=(0, 0, 20))
row(.373, 7, -.42, .30); row(.753, 6, -.38, .40); row(1.123, 5, -.10, .62)
a.box((.20, .14, .10), (.38, .01, .425), PW, 0, r=(0, 0, 9)); a.box((.26, .15, .16), (-.45, 0, 1.206), ZN, 0, r=(0, 0, -6)); a.cyl(.05, .012, (-.50, -.078, 1.206), PW, 9, r=(90, 0, -6)); a.box((.06, .01, .06), (-.385, -.082, 1.206), "Paper", 0, r=(0, 0, -6)); bar(a, (-.36, .04, 1.27), (-.30, .04, 1.355), .008, ZN, 4)
a.collide_box((1.45, .28, 1.2)); a.done()
# ---------------------------------------------------------------- lantern, candles
a = Asset("shelter_lantern", "lighting", size=(.2, .2, .38), tris=500)
I = "Metal_Iron"
a.lathe([(0, 0), (.088, 0), (.088, .02), (.075, .055), (.045, .07), (0, .07)], I, seg=10); a.lathe([(.052, .065), (.066, .12), (.058, .19), (.045, .215), (0, .215)], "Glass_Amber", seg=8); a.lathe([(0, .06), (.022, .085), (.026, .115), (.010, .16), (0, .175)], "Glow_Warm", seg=7)
a.lathe([(0, .21), (.06, .21), (.068, .222), (.035, .255), (.03, .285), (0, .29)], I, seg=10)
for s in (-1, 1): a.tube([(s*.075, 0, .04), (s*.092, 0, .10), (s*.092, 0, .18), (s*.04, 0, .25)], .008, I, 5)
a.tube([(.095*cos(t), 0, .20+.175*sin(t)) for t in [pi*k/6 for k in range(7)]], .0065, I, 4); a.box((.02, .012, .012), (0, -.088, .035), "Metal_Brass", 0)
for q in (.10, .185): torus(a, .088 if q < .15 else .064, .006, (0, 0, q), I, 8, 3)
a.socket("light_1", (0, 0, .13)); a.collide_box((.18, .18, .3)); a.done()
a = Asset("candle_group", "lighting", size=(.4, .35, .28), tris=500)
a.lathe([(0, 0), (.165, 0), (.185, .018), (.17, .022), (.15, .012), (0, .012)], ZN, seg=14)
for k, (x, y, r, h) in enumerate(((-.02, .05, .036, .19), (.075, -.01, .032, .13), (-.09, -.03, .034, .10), (.0, -.09, .030, .07), (.095, .085, .028, .085))):
    a.lathe([(0, 0), (r*1.45, 0), (r*1.05, .014), (r, h), (0, h-.008)], "Fabric_Cream", (x, y, .009), 8); a.lathe([(0, 0), (.012, .016), (.009, .035), (0, .06)], "Glow_Warm", (x, y, h-.010), 5)
fit(a, 0, (-.2, -.175, 0), (.2, .175, .28)); a.socket("light_1", (0, 0, .3)); a.done()
# ---------------------------------------------------------------- papers on the floor
a = Asset("shelter_papers", "decor", size=(1.3, 1.1, .04), tris=350)
P = [(0, 0, .30, .22, 12), (.19, .12, .22, .30, -20), (-.20, .10, .21, .29, 34), (-.13, -.17, .29, .21, -8), (.20, -.16, .21, .29, 50), (.40, -.05, .28, .2, 5), (-.41, .02, .2, .28, 14), (.03, .30, .28, .20, -30), (-.36, .29, .21, .28, 60), (.44, .28, .20, .27, 25), (-.42, -.29, .20, .28, -38), (.03, -.39, .28, .2, 18), (.37, -.33, .2, .27, -15)]
for i, (x, y, w, d, r) in enumerate(P):
    z = .003*i+.005; b = .0011*i; m = CB if i in (4, 8) else "Paper"
    a.box((w, d, z-b), (x, y, (z+b)/2), m, 0, r=(0, 0, r), tone=.88+.04*(i % 4))
    with sub(a, (x, y, z), r):
        if i > 4:
            for q in (-.03, .03): a.box((w*(.66 if q > 0 else .5), .018, .004), (0, q, -.0001), "Wood_Dark" if i % 2 else "Paint_Navy", 0)
V = a.layers[""].v; a.layers[""].v = [(x*1.1, y*1.1, z) for x, y, z in V]; a.done()
# ---------------------------------------------------------------- the proof wall
a = Asset("wall_shelter_evidence", "decor", size=(1.4, .08, 1), tris=1000, ground=False)
a.box((1.4, .03, 1.0), (0, -.015, 0), CB, .005); a.box((1.34, .012, .05), (.0, -.033, .46), WG, 0, r=(0, 1, 0)); a.box((1.30, .012, .05), (0, -.033, -.46), WG, 0, r=(0, -1, 0))
def pin(x, z, m="Paint_Red"): ball(a, .018, (x, -.056, z), m, 5, tone=1)
def sh(x, z, w, h, r, m="Paper", y=-.034, tone=1): a.box((w, .010, h), (x, y, z), m, 0, r=(0, r, 0), tone=tone)
sh(-.30, .10, .62, .52, 2, y=-.0345); [sh(x, z, w, h, r, m, -.041) for x, z, w, h, r, m in ((-.44, .20, .20, .16, 5, "Paint_Sage"), (-.16, .17, .16, .20, -4, "Paint_Sage"), (-.36, -.02, .26, .12, 3, "Paint_Sage"), (-.12, -.04, .12, .12, 0, "Fabric_Charcoal"))]
for x, z, r in ((.20, .30, -6), (.50, .26, 7), (.58, -.02, -4), (.16, -.30, 5), (-.50, -.31, -7), (-.18, -.33, 4)): sh(x, z, .20, .17, r); sh(x, z+.012, .15, .105, r, "Fabric_Charcoal", -.0405)
for x, z, r in ((.20, .30, -6), (.58, -.02, -4), (-.50, -.31, -7)): sh(x, z-.004, .045, .06, r, "Paper", -.047); 
sh(.47, -.33, .24, .20, -5); [sh(.47, -.28-.045*q, .17, .014, -5, "Fabric_Charcoal", -.0405) for q in range(3)]
with sub(a, (.27, -.05, .0)): # the pig
    k = "Paint_Pink"; a.lathe([(0, 0), (.085, 0), (.085, .014), (0, .018)], k, (0, -.034, 0), 12, (90, 0, 0)); a.lathe([(0, 0), (.05, 0), (.05, .014), (0, .018)], k, (.095, -.0375, .025), 10, (90, 0, 0), .92); [a.box((.026, .012, .06), (x, -.036, -.09), k, 0) for x in (-.045, .04)]; a.lathe([(0, 0), (.018, 0), (.018, .01), (0, .01)], "Paint_Red", (.128, -.044, .02), 6, (90, 0, 0)); a.prism([(-.02, 0), (.02, 0), (.005, .04)], .012, k, (.085, -.038, .065))
L = ((-.44, .20), (.20, .36), (.50, .33), (.27, -.03), (-.12, -.04), (-.50, -.24), (-.18, -.26), (.27, -.03), (.58, .05), (.47, -.25))
for i, (p, q) in enumerate(zip(L, L[1:])): bar(a, (p[0], -.057-.0008*i, p[1]), (q[0], -.056-.0008*i, q[1]), .0055, "Paint_Red", 4, 1)
for p in dict.fromkeys(L): pin(*p, "Paint_Red" if p != (.27, -.03) else "Paint_Sage")
a.done()
# ---------------------------------------------------------------- door: a car door and planks
a = Asset("shelter_door", "doors", size=(.95, .15, 2), tris=700)
for x in (-.445, .445): a.box((.06, .13, 1.99), (x*.989, 0, .995), PW, .008)
a.box((.95, .115, .07), (0, 0, 1.962), PW, .008)
a.layer("leaf")
for i in range(5): a.box((.158, .03, 1.86+.012*(i % 2)), (-.33+.165*i, .02, .955), (WG, "Wood_Oak", WG, WG, PW)[i], 0, tone=(1, .9, .88, 1.1, 1)[i])
a.prism([(-.40, .30), (.40, .30), (.40, 1.02), (.34, 1.05), (-.40, 1.05)], .06, "Paint_Teal", (0, -.022, 0), .012)
a.prism([(-.37, 1.04), (.36, 1.04), (.16, 1.46), (-.32, 1.46)], .035, "Paint_Teal", (0, -.018, 0), .005, tone=.95); a.prism([(-.31, 1.075), (.27, 1.075), (.115, 1.415), (-.27, 1.415)], .02, "Glass_Dark", (0, -.030, 0))
a.box((.78, .016, .03), (0, -.053, .74), ZN, 0); a.box((.15, .03, .03), (.27, -.060, .90), ZN, .004); a.box((.22, .012, .15), (-.18, -.051, .47), RU, 0, r=(0, 8, 0))
a.box((.80, .025, .09), (0, -.004, 1.68), PW, 0, r=(0, -4, 0)); a.box((.80, .025, .08), (0, -.004, .16), PW, 0, r=(0, 2, 0))
a.layer(""); a.collide_box((.95, .12, 2)); a.done()
