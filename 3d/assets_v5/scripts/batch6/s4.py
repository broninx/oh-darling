from b6 import *
WL, WO = "Wood_Light", "Wood_Oak"
a = Asset("crate_apples", "market", size=(.6, .4, .32), tris=700)
crate(a, .6, .4, .24, bevel=0); a.box((.54, .34, .12), (0, 0, .11), "Paint_Red", 0, tone=.6); heap(a, .54, .34, .155, .067, "Paint_Red", 1, jit=.15); a.leaf((.1, .05, .225), .09, .05, "Leaf_Green", 40, 30, 40, 2); ball(a, .062, (.02, .0, .245), "Paint_Red"); a.collide_box((.6, .4, .3)); a.done()
a = Asset("crate_vegetables", "market", size=(.6, .4, .34), tris=900)
crate(a, .6, .4, .24); a.box((.54, .34, .12), (0, 0, .11), "Soil", 0)
for x, y in ((-.19, -.07), (-.17, .10)): a.blob((.2, .19, .17), (x, y, .235), "Leaf_Green", 1, .1, tone=1.25)
for i in range(4): a.lathe([(0, 0), (.032, .03), (.026, .12), (0, .235)], "Paint_Orange", (-.02+.062*i, .055, .20+.015*(i % 2)), 6, (86, 0, (-4, 3, -2, 5)[i])); a.lathe([(0, 0), (.035, .07), (0, .12)], "Leaf_Olive", (-.02+.062*i, .05, .20+.015*(i % 2)), 4, (-75, 0, 6*i))
for x, y in ((.21, -.10), (.23, .01), (.21, .11)): ball(a, .055, (x, y, .215), "Fabric_Plum", 7, .9)
a.collide_box((.6, .4, .3)); a.done()
a = Asset("crate_pumpkins", "market", size=(.8, .6, .45), tris=700)
crate(a, .8, .6, .24, bevel=0); a.box((.74, .54, .08), (0, 0, .09), "Leaf_Dry", 0)
def pumpkin(a, r, loc, tone=1, mat="Paint_Orange", n=12):
    pr = ((.30, -.62), (.80, -.52), (1, -.05), (.86, .45), (.42, .66), (.12, .54)); rings = [[(r*k*(1 if i % 2 else .90)*cos(2*pi*i/n), r*k*(1 if i % 2 else .90)*sin(2*pi*i/n), r*z) for i in range(n)] for k, z in pr]
    with sub(a, loc, a.rng.uniform(0, 90), a.rng.uniform(-8, 8)): loft(a, rings, mat, tone); a.tube([(0, 0, r*.50), (.0, 0, r*.78), (r*.12, 0, r*.98)], [r*.12, r*.08, r*.09], "Leaf_Olive", 5)
pumpkin(a, .19, (-.18, .05, .255)); pumpkin(a, .165, (.17, -.10, .22), .92); pumpkin(a, .14, (.19, .15, .20), 1.08)
a.collide_box((.8, .6, .4)); a.done()
a = Asset("cheese_wheels", "market", size=(.5, .4, .3), tris=400)
a.box((.5, .4, .03), (0, 0, .015), WL, .006); a.cyl(.165, .12, (-.06, .02, .085), "Paint_Mustard", 16, bevel=.018); a.cyl(.12, .10, (-.05, .03, .19), "Bread", 14, bevel=.015); a.prism([(0, 0), (.13, 0), (.13, .06), (0, .06)], .08, "Fabric_Cream", (-.09, .03, .236), .006, r=(0, 0, 25))
for y, t in ((-.10, 1), (.03, 1.06)): loft(a, [[(.12, y-.05, z), (.235, y-.02, z), (.235, y+.06, z), (.12, y+.06, z)] for z in (.025, .115)], "Paint_Mustard", t)
a.collide_box((.5, .4, .28)); a.done()
a = Asset("honey_jars", "market", size=(.45, .25, .2), tris=500)
a.box((.45, .25, .02), (0, 0, .01), WO, .004)
for x, y, r, h in ((-.16, .05, .05, .15), (-.04, .06, .05, .15), (.08, .05, .05, .15), (-.10, -.065, .042, .10), (.01, -.065, .042, .10), (.12, -.06, .042, .10)):
    a.lathe([(0, 0), (r, 0), (r, h*.72), (r*.75, h*.84), (0, h*.84)], "Paint_Mustard", (x, y, .016), 6); a.lathe([(0, 0), (r*.98, 0), (r*.8, .024), (0, .03)], "Fabric_Cream", (x, y, .014+h*.8+.0), 6, tone=1.02); y > 0 or a.box((r*1.1, .006, h*.3), (x, y-r*.98, .016+h*.36), "Paper", 0)
a.cyl(.009, .13, (.19, .02, .026), WL, 5, r=(90, 0, 15)); ball(a, .024, (.175, -.055, .038), WL, 6); a.box((.10, .006, .10), (.0, .0, .0), WO, 0) if False else None
V = a.layers[""].v; k = .2/max(v[2] for v in V); a.layers[""].v = [(x, y, z*k) for x, y, z in V]
a.collide_box((.45, .25, .18)); a.done()
a = Asset("hay_bale", "market", size=(1, .5, .45), tris=400)
a.box((.98, .47, .43), (0, 0, .222), "Leaf_Dry", .03, 2, tone=1.12)
for x in (-.25, .25): a.box((.025, .50, .45), (x, 0, .225), "Wood_Walnut", .008)
for i in range(11):
    s = a.rng.choice((0, 1, 2)); x, y, z = a.rng.uniform(-.42, .42), a.rng.uniform(-.18, .18), a.rng.uniform(.08, .36); az = a.rng.uniform(-25, 25)
    a.box((.16, .014, .012), ((x, y, .434+.0012*i) if s == 0 else (x, -.234-.0006*i, z) if s == 1 else (x, .234+.0006*i, z)), "Leaf_Dry", 0, r=(0, az if s else 0, 0 if s else az), tone=a.rng.choice((.82, 1.3)))
for i in range(5): a.box((.05, .012, .012), (.488*(1 if i % 2 else -1), -.17+.08*i, .1+.06*i), "Leaf_Dry", 0, r=(0, 20*(i-2), 10), tone=1.3)
a.collide_box((1, .5, .45)); a.done()
# ---------------------------------------------------------------- hand cart: handles to +X
a = Asset("hand_cart", "market", size=(1.7, .9, 1), tris=1400)
P = "Paint_Green"
for y in (-.27, .27): a.tube([(-.72, y, .50), (.35, y, .50), (.62, y, .66), (.85, y, .72)], .024, WO, 6)
bar(a, (.845, -.30, .72), (.845, .30, .72), .022, "Leather_Brown", 7)
a.box((1.06, .64, .03), (-.25, 0, .535), WO, 0)
for s in (-1, 1):
    for z in (.62, .74): a.box((1.10, .022, .10), (-.25, s*.33, z), P, 0, tone=1 if z < .7 else 1.07)
    for x in (-.74, .24): a.box((.04, .05, .32), (x, s*.335, .66), WO, 0)
for z in (.62, .74): a.box((.022, .65, .096), (-.788, 0, z), P, 0); a.box((.022, .65, .096), (.288, 0, z), P, 0)
for s in (-1, 1):
    c = (-.25, s*.41, .36); torus(a, .335, .024, c, "Metal_Iron", 16, 5, rx=90); torus(a, .30, .024, c, WL, 16, 4, rx=90)
    for k in range(4): t = pi*k/4+.2; bar(a, (c[0]+.3*cos(t), c[1], .36+.3*sin(t)), (c[0]-.3*cos(t), c[1], .36-.3*sin(t)), .014, WL, 4)
    a.cyl(.05, .07, c, "Metal_Iron", 8, r=(90, 0, 0)); a.box((.06, .04, .2), (-.25, s*.29, .43), WO, 0); beam(a, (.40, s*.27, .53), (.42, s*.27, 0), .045, .045, WO, 0)
bar(a, (-.25, -.434, .36), (-.25, .434, .36), .018, "Metal_Iron", 6)
sack(a, (.42, .40, .46), (-.52, .06, .545), "Fabric_Cream", 20); sack(a, (.36, .36, .40), (-.14, -.10, .545), "Cardboard", 60)
for x, y in ((.12, .12), (.13, -.02), (.02, .20)): ball(a, .07, (x, y, .598), "Paint_Orange", 6, .8)
V = a.layers[""].v; z0 = min(v[2] for v in V); a.layers[""].v = [(x, y, max(0, z)) for x, y, z in V]
a.collide_box((1.2, .8, .8), (-.25, 0, .4)); a.done()
# ---------------------------------------------------------------- truffle stand
a = Asset("truffle_stand", "market", size=(1.4, .8, 1.7), tris=1600)
D, B, V_ = "Wood_Dark", "Metal_Brass", "Fabric_Oxblood"
a.box((1.4, .8, .08), (0, 0, .04), D, .012); a.box((1.30, .70, .78), (0, 0, .46), D, .012); a.box((1.4, .8, .05), (0, 0, .87), "Stone_Light", .012)
for x in (-.42, 0, .42): a.box((.36, .02, .56), (x, -.352, .46), D, 0, tone=1.25); a.box((.30, .016, .012), (x, -.362, .70), B, 0); a.box((.30, .016, .012), (x, -.362, .22), B, 0)
torus(a, .09, .012, (0, -.366, .46), B, 10, 5, rx=90); ball(a, .06, (0, -.366, .46), "Paint_Black", 8)
for k, x in enumerate((-.42, 0, .42)):
    h = .10 if k == 1 else .03
    a.lathe([(0, 0), (.15, 0), (.15, h), (0, h)], V_, (x, -.10, .89), 14); a.lathe([(.15, h-.012), (.162, h-.012), (.162, h+.008), (.15, h+.008), (.15, h-.012)], B, (x, -.10, .89), 14)
    for q in range(3 if k == 1 else 2): t = q*2.2+k; a.blob((.10, .09, .08), (x+.055*cos(t), -.10+.055*sin(t), .89+h+.03), "Paint_Black", 1, .22, 2.4, tone=1.25)
    a.lathe([(.135, h-.0), (.135, h+.13), (.09, h+.215), (0, h+.245)], "Glass_Clear", (x, -.10, .89), 12); ball(a, .02, (x, -.10, .89+h+.255), B, 6)
    a.box((.11, .02, .06), (x, -.34, .925), "Paper", 0, r=(-20, 0, 0)); a.box((.07, .012, .012), (x, -.352, .925), D, 0, r=(-20, 0, 0))
for x in (-.63, .63): bar(a, (x, .33, .88), (x, .33, 1.52), .018, B, 7)
a.box((1.36, .05, .24), (0, .33, 1.54), V_, .01); a.box((1.4, .06, .03), (0, .33, 1.665), B, .006); a.box((1.4, .06, .03), (0, .33, 1.42), B, .006); ball(a, .07, (0, .30, 1.54), "Paint_Black", 8); a.box((.30, .012, .03), (-.34, .302, 1.54), B, 0); a.box((.30, .012, .03), (.34, .302, 1.54), B, 0); a.box((.10, .06, .02), (0, .33, 1.684), B, 0)
a.collide_box((1.4, .8, 1.1)); a.done()
