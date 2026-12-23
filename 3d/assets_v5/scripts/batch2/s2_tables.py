from common import *
W = "Wood_Walnut"; O = "Wood_Oak"
a = Asset("table_dining_round", "tables", size=(1, 1, .76), tris=700)
a.lathe([(0, .722), (.47, .722), (.5, .735), (.5, .752), (.49, .76), (0, .76)], O, seg=24, tone=1.05)
a.lathe([(0, .685), (.20, .69), (.20, .728), (0, .728)], O, seg=12, tone=.88)
a.lathe([(0, .10), (.075, .10), (.085, .16), (.05, .22), (.045, .40), (.065, .52), (.045, .60), (.09, .695), (0, .695)], O, seg=12)
for i in range(4):
    a.at((0, 0, 0), rz=45+90*i)
    a.prism([(.02, .17), (.10, .175), (.24, .075), (.36, .045), (.36, 0), (.31, 0), (.20, .03), (.02, .11)], .055, O, tone=.95)
a.at(); a.socket("top_1", (0, 0, .76)); a.collide_box((.9, .9, .06), (0, 0, .73)); a.collide_box((.4, .4, .7)); a.done()

a = Asset("table_dining_long", "tables", size=(1.9, .95, .76), tris=800)
for i, t in enumerate((1.05, .98, 1.08, 1.0)): a.box((1.9-.006*(i % 2), .2395, .04), (0, -.356+.2373*i, .74-.0005*(i % 2)), W, .008, tone=t)
for x in S2:
    for y in S2: leg(a, (x*.86, y*.39, 0), (x*.85, y*.385, .73), .058, W, taper=1.35, bevel=.008, tone=.92)
    a.box((.035, .74, .084), (x*.85, 0, .679), W, 0, tone=.88)
for y in S2: a.box((1.68, .03, .09), (0, y*.385, .68), W, 0, tone=.88)
a.socket("top_1", (0, 0, .76)); a.collide_box((1.9, .95, .1), (0, 0, .71)); a.collide_box((1.75, .8, .7)); a.done()

a = Asset("coffee_table", "tables", size=(1.1, .6, .42), tris=600)
plan(a, [(-.55, -.22), (-.47, -.3), (.47, -.3), (.55, -.22), (.55, .22), (.47, .3), (-.47, .3), (-.55, .22)], .038, W, .401, bevel=.008, tone=1.06)
a.box((.92, .44, .05), (0, 0, .362), W, 0, tone=.88)
for x in S2:
    for y in S2: leg(a, (x*.47, y*.235, 0), (x*.40, y*.18, .36), .03, W, taper=1.5, bevel=.005)
for i in range(5): a.box((.88, .055, .018), (0, -.15+.075*i, .158), O, .004)
for x in S2: a.box((.034, .40, .026), (x*.428, 0, .142), W, 0, tone=.9)
a.socket("top_1", (0, 0, .42)); a.collide_box((1.08, .58, .42)); a.done()

a = Asset("coffee_table_glass", "tables", size=(1.1, .65, .4), tris=500); B = "Metal_Brass"
for y in S2: a.box((1.1, .028, .03), (0, y*.311, .385), B, .004); a.box((1.05, .02, .02), (0, y*.311, .09), B, 0)
for x in S2:
    a.box((.028, .60, .026), (x*.536, 0, .383), B, 0); a.box((.02, .60, .018), (x*.534, 0, .091), B, 0)
    for y in S2: a.box((.026, .026, .374), (x*.535, y*.310, .187), B, 0)
a.box((1.05, .602, .012), (0, 0, .386), "Glass_Clear", 0); a.box((1.05, .60, .016), (0, 0, .092), "Wood_Dark", 0)
a.socket("top_1", (0, 0, .4)); a.collide_box((1.1, .65, .4)); a.done()

a = Asset("side_table", "tables", size=(.42, .42, .52), tris=400)
a.lathe([(0, .49), (.195, .49), (.21, .50), (.21, .512), (.202, .52), (0, .52)], W, seg=18, tone=1.07)
a.lathe([(0, .19), (.155, .19), (.155, .21), (0, .21)], W, seg=12, tone=.95)
for i in range(3):
    t = R(-90+120*i); c, s = math.cos(t), math.sin(t); leg(a, (.19*c, .19*s, 0), (.10*c, .10*s, .50), .026, W, taper=1.2, bevel=0, tone=.93)
a.socket("top_1", (0, 0, .52)); a.collide_box((.38, .38, .52)); a.done()

a = Asset("console_table", "tables", size=(1, .35, .8), tris=700)
a.box((1, .35, .03), (0, 0, .785), W, .008, tone=1.07); a.box((.92, .30, .13), (0, .005, .71), W, 0, tone=.92)
for s in S2:
    a.box((.43, .02, .10), (s*.227, -.150, .71), W, .005, tone=1.05); a.lathe([(0, 0), (.013, 0), (.02, .02), (0, .028)], "Metal_Brass", (s*.227, -.157, .71), seg=8, r=(90, 0, 0))
    for y in S2: leg(a, (s*.445, y*.128, 0), (s*.44, y*.125, .66), .026, W, taper=1.5, bevel=0)
a.box((.90, .27, .022), (0, 0, .16), W, .005)
a.socket("top_1", (0, 0, .8)); a.collide_box((1, .35, .8)); a.done()

def disc(a, r, z, mat, seg=28, tone=None): a.lathe([(0, z-.012 if z > .012 else 0), (r, z-.012 if z > .012 else 0), (r-.004, z), (0, z)], mat, seg=seg, tone=tone)
a = Asset("rug_round", "decor", size=(1.8, 1.8, .02), tris=400)
disc(a, .9, .010, "Fabric_Cream"); disc(a, .74, .0145, "Fabric_Blue"); disc(a, .50, .019, "Fabric_Cream", tone=1.02)
a.done()
a = Asset("rug_rectangle", "decor", size=(2.4, 1.7, .02), tris=500)
a.box((2.28, 1.7, .010), (0, 0, .005), "Fabric_Olive", 0); a.box((2.0, 1.42, .010), (0, 0, .0095), "Fabric_Cream", 0)
for s in S2: a.box((.09, 1.30, .010), (s*.80, 0, .0138), "Fabric_Ochre", 0); a.box((.035, 1.30, .010), (s*.68, 0, .0136), "Fabric_Olive", 0)
a.box((.9, .8, .009), (0, 0, .0138), "Fabric_Blue", 0, tone=1.05)
for s in S2:
    for i in range(14): a.box((.075, .055, .006), (s*(1.165+a.rng.uniform(-.004, .004)), -.79+.1215*i, .004), "Fabric_Cream", 0, r=(0, 0, a.rng.uniform(-4, 4)))
a.done()
a = Asset("rug_persian", "decor", size=(2.8, 2, .02), tris=900)
X, N, C, G = "Fabric_Oxblood", "Fabric_Navy", "Fabric_Cream", "Fabric_Ochre"
a.box((2.8, 2, .008), (0, 0, .004), X, 0, tone=.9)
def lay(w, d, z, m, tone=None): a.box((w, d, .008), (0, 0, z-.004), m, 0, tone=tone)
lay(2.66, 1.86, .0125, G); lay(2.58, 1.78, .0165, N); lay(2.12, 1.32, .0205, C); lay(2.04, 1.24, .0245, X, 1.05)
for i in range(8):
    x = -1.085+.31*i
    for s in S2: plan(a, [(x-.10, s*.775), (x, s*.70), (x+.10, s*.775), (x, s*.85)][::1], .008, G if i % 2 else X, .017)
for i in range(4):
    y = -.465+.31*i
    for s in S2: plan(a, [(s*1.175-.07, y), (s*1.175, y-.10), (s*1.175+.07, y), (s*1.175, y+.10)], .008, X if i % 2 else G, .017)
for sx in S2:
    for sy in S2: plan(a, [(sx*1.0, sy*.60), (sx*.55, sy*.60), (sx*.66, sy*.46), (sx*.84, sy*.40), (sx*.90, sy*.28), (sx*1.0, sy*.20)], .008, N, .0245)
def star(rx, ry, k, n=8): return [((rx if i % 2 == 0 else rx*k)*math.cos(math.pi*i/n), (ry if i % 2 == 0 else ry*k)*math.sin(math.pi*i/n)) for i in range(2*n)]
plan(a, star(.62, .46, .82), .008, N, .0245); plan(a, star(.50, .36, .80), .008, C, .0285); plan(a, star(.36, .25, .72, 6), .008, X, .0325); plan(a, star(.14, .10, .7, 4), .008, G, .0365)
for s in S2: plan(a, [(s*.60, 0), (s*.72, .07), (s*.86, 0), (s*.72, -.07)], .008, G, .0285)
a.done()
