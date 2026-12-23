from common import *
B, WN = "Metal_Brass", "Wood_Walnut"
a = Asset("books_stack", "decor", size=(.26, .2, .2), tris=300); z = 0
for i, (w, d, h, m, rz) in enumerate(((.245, .18, .045, "Fabric_Navy", 2), (.23, .165, .036, "Fabric_Oxblood", -4), (.215, .16, .044, "Fabric_Olive", 6), (.19, .14, .032, "Fabric_Ochre", -8), (.175, .125, .04, "Fabric_Teal", 5))):
    a.at((.004*(i % 2), .003*(i % 3), z), rz=rz); t = .008
    # cover = C shape, open to the right side; pages between
    a.prism([(-w/2, 0), (w/2, 0), (w/2, t), (-w/2+t, t), (-w/2+t, h-t), (w/2, h-t), (w/2, h), (-w/2, h)], d, m)
    a.box((w-.014, d-.012, h-2*t+.004), (-.002, 0, h/2), "Paper", 0); z += h-.0015
a.at(); a.done()

a = Asset("books_row", "decor", size=(.6, .2, .27), tris=350); x = -.3
C = ["Fabric_Navy", "Fabric_Oxblood", "Fabric_Olive", "Fabric_Ochre", "Fabric_Teal", "Leather_Brown"]
for i, (t, h, d, c) in enumerate(((.052, .25, .17, 0), (.042, .235, .165, 0), (.055, .262, .18, 1), (.036, .21, .15, 3), (.046, .24, .17, 2), (.06, .268, .185, 5), (.04, .225, .16, 4), (.044, .245, .17, 1), (.05, .215, .16, 2))):
    t *= 1.06; y = -.10+d/2+.004*(i % 3); a.box((t, d, h), (x+t/2, y, h/2), C[c], 0); a.box((t-.014, d-.012, .01), (x+t/2, y+.003, h), "Paper", 0)
    if i % 2 == 0: a.box((t+.0024, .01, .024), (x+t/2, y-d/2+.0025, h*.78), "Fabric_Ochre" if c != 3 else "Fabric_Cream", 0)
    x += t-.0005
for i, (t, h, d, c, g) in enumerate(((.042, .235, .165, 3, -13), (.036, .22, .155, 0, -15.5))):
    a.at((x+.0525+.0475*i, 0, .0), ry=g); a.box((t, d, h), (t/2, -.10+d/2+.006*i, h/2), C[c], 0); a.box((t-.014, d-.012, .01), (t/2, -.097+d/2+.006*i, h), "Paper", 0)
a.at(); a.done()

a = Asset("cushion_loose", "decor", size=(.42, .16, .42), tris=250)
# pillow: pointed corners, thin edge, full middle
bm = bmesh.new(); n = 7; sides = []
def pil(i, j, sg):
    u, v = -1+2*i/n, -1+2*j/n; k = 1-.07*(1-abs(v)**2)*abs(u)**3; m = 1-.07*(1-abs(u)**2)*abs(v)**3
    return (.21*u*k, sg*.082*((1-u*u)*(1-v*v))**.42, .21*v*m)
F = {(i, j): bm.verts.new(pil(i, j, -1)) for i in range(n+1) for j in range(n+1)}
K = {q: F[q] if q[0] in (0, n) or q[1] in (0, n) else bm.verts.new(pil(*q, 1)) for q in F}
for i in range(n):
    for j in range(n):
        for D, o in ((F, 1), (K, -1)): bm.faces.new([D[i, j], D[i+1, j], D[i+1, j+1], D[i, j+1]][::o])
a._commit(bm, "Fabric_Ochre", (0, 0, .21)); a.done()

a = Asset("television_old", "decor", size=(.7, .48, .75), tris=700); I = "Metal_Iron"
for x in S2:
    for y in S2: leg(a, (x*.29, y*.18, 0), (x*.23, y*.14, .24), .026, WN, taper=1.3, bevel=0)
a.box((.62, .42, .03), (0, 0, .245), WN, .006, tone=.9)
a.box((.70, .40, .46), (0, -.02, .485), WN, bevel=.02, tone=1.05); a.box((.46, .10, .32), (0, .20, .48), I, .02, taper=.95)
a.box((.655, .02, .415), (0, -.216, .485), "Fabric_Cream", .004, tone=.93)
a.box((.47, .024, .365), (-.075, -.224, .485), I, .01); a.cushion((.43, .06, .325), (-.075, -.228, .485), "Glass_Dark", puff=6, cuts=2)
for z in (.62, .55): a.cyl(.026, .03, (.245, -.234, z), B if z > .6 else I, seg=8, top=.022, r=(90, 0, 0))
for i in range(4): a.box((.10, .012, .012), (.245, -.228, .46-.03*i), I, 0)
a.box((.10, .07, .022), (-.05, .05, .72), I, .004)
for s in S2: a.tube([(-.05+s*.025, .05, .72), (-.05+s*.14, .05, .755)], .006, "Metal_Steel", seg=4)
a.collide_box((.7, .44, .72)); a.done()

a = Asset("radio_old", "decor", size=(.36, .16, .24), tris=350)
a.prism([(-.18, .008), (.18, .008), (.18, .15), (.165, .19), (.13, .205), (-.13, .205), (-.165, .19), (-.18, .15)], .14, WN, (0, .005, 0), bevel=.006)
for s in S2: a.box((.04, .12, .014), (s*.13, .005, .007), "Rubber", 0)
a.box((.16, .012, .13), (-.075, -.066, .105), "Fabric_Cream", 0)
for i in range(3): a.box((.156, .012, .010), (-.075, -.070, .072+.033*i), WN, 0, tone=.85)
a.box((.125, .012, .05), (.092, -.067, .145), "Flower_Yellow", 0); a.box((.008, .012, .046), (.105, -.070, .145), "Paint_Red", 0)
for s in S2: a.cyl(.020, .03, (.092+s*.034, -.072, .075), B, seg=8, top=.017, r=(90, 0, 0))
a.tube([(-.10, .005, .20), (-.09, .005, .235), (.09, .005, .235), (.10, .005, .20)], .008, B, seg=5)
a.collide_box((.36, .15, .22)); a.done()

a = Asset("telephone", "decor", size=(.24, .2, .14), tris=500); K = "Paint_Black"
a.prism([(-.10, 0), (.10, 0), (.10, .022), (.045, .09), (-.045, .09), (-.10, .055)][::1], .18, K, (0, 0, 0), bevel=.006, r=(0, 0, 90)) if False else None
a.at(rz=90); a.prism([(-.095, 0), (.095, 0), (.095, .085), (.035, .092), (-.085, .035), (-.095, .025)], .19, K, bevel=.006); a.at()
a.at((0, -.032, .0655), rx=25); a.cyl(.056, .018, (0, 0, 0), "Fabric_Cream", seg=14, tone=1.05); a.cyl(.045, .012, (0, 0, .010), K, seg=12, tone=1.3); a.cyl(.02, .010, (0, 0, .016), B, seg=8); a.at()
for s in S2: a.box((.024, .055, .03), (s*.05, .06, .098), K, .004)
a.layer("handset"); a.tube([(-.085, .06, .118), (-.05, .06, .130), (.05, .06, .130), (.085, .06, .118)], [.013, .012, .012, .013], K, seg=7, tone=1.1)
for s in S2: a.lathe([(0, 0), (.024, 0), (.027, .012), (.02, .034), (0, .038)], K, (s*.092, .06, .092), seg=10, tone=1.1)
a.layer(); a.collide_box((.22, .19, .13)); a.done()

a = Asset("wall_clock", "decor", size=(.34, .06, .34), tris=400, ground=False)
a.lathe([(0, 0), (.165, 0), (.17, .01), (.17, .055), (.145, .055), (.14, .03), (0, .03)], WN, seg=16, r=(90, 0, 0))
a.lathe([(0, .02), (.142, .034), (0, .0345)], "Paper", seg=12, r=(90, 0, 0))
for i in range(12):
    g = R(30*i); l = .03 if i % 3 == 0 else .016; a.box((.011 if i % 3 == 0 else .008, .006, l), (.118*math.sin(g), -.0355, .118*math.cos(g)), "Paint_Black", 0, r=(0, 30*i, 0))
a.layer("hands"); a.box((.014, .005, .085), (0, -.0405, .032), "Paint_Black", 0); a.box((.009, .004, .12), (0, -.0445, .048), "Paint_Red", 0); a.cyl(.012, .016, (0, -.0415, 0), B, seg=6, r=(90, 0, 0))
a.done()

a = Asset("wall_painting_landscape", "decor", size=(.9, .05, .65), tris=400, ground=False)
frame(a, .9, .65, .06, .045, B); a.box((.80, .02, .55), (0, -.011, 0), "Paint_Blue", 0, tone=1.1)
def pc(poly, y, m, tone=None): a.prism([(x*(1.04-y*1.1), z*(1.04-y*1.1)) for x, z in poly], .008, m, (0, -y, 0), tone=tone)
W2, H2 = .392, .268
pc([(-W2, .02), (W2, .06), (W2, .155), (.18, .12), (-.10, .14), (-W2, .10)], .0205, "Fabric_Cream")
a.cyl(.05, .008, (.17, -.0185, .165), "Flower_Yellow", seg=12, r=(90, 0, 0))
pc([(-W2, -.10), (W2, -.10), (W2, .06), (.24, .11), (.10, .03), (-.07, .125), (-.22, .05), (-W2, .09)], .025, "Slate_Blue", 1.15)
pc([(-W2, -H2), (W2, -H2), (W2, .01), (.15, -.045), (-.1, .0), (-W2, -.05)], .0295, "Leaf_Olive")
pc([(-W2, -H2), (.05, -H2), (-.02, -.15), (-.20, -.09), (-W2, -.11)], .034, "Leaf_Dark")
pc([(.08, -H2), (.27, -H2), (.13, -.13), (.16, -.055), (.13, -.055), (.07, -.13)], .034, "Fabric_Ochre", 1.1)
for x, h in ((-.27, .20), (-.20, .15)): pc([(x-.035, -.12), (x+.035, -.12), (x+.02, -.12+h*.7), (x, -.12+h), (x-.02, -.12+h*.7)], .0385, "Leaf_Dark", 1.25)
a.done()

a = Asset("wall_painting_small", "decor", size=(.38, .04, .5), tris=300, ground=False)
frame(a, .38, .5, .04, .036, WN, bevel=0); a.box((.32, .016, .44), (0, -.0105, 0), "Plaster_Ochre", 0)
def pc(poly, y, m, tone=None): a.prism([(x*(1.04-y*1.1), z*(1.04-y*1.1)) for x, z in poly], .008, m, (0, -y, 0), tone=tone)
pc([(-.151, -.211), (.151, -.211), (.151, -.10), (-.151, -.08)], .0165, "Fabric_Navy")
pc([(-.05, -.14), (.05, -.14), (.065, -.06), (.03, .0), (-.03, .0), (-.065, -.06)], .021, "Fabric_Cream")
for x, z, x1 in ((-.075, .12, -.01), (.0, .155, 0), (.075, .10, .01)): pc([(x1-.006, -.01-.03*abs(x)), (x1+.006, -.01-.03*abs(x)), (x+.006, z), (x-.006, z)], .0165+.03*abs(x), "Leaf_Dark")
for i, (x, z, r, m) in enumerate(((-.075, .115, .038, "Fabric_Oxblood"), (.0, .150, .042, "Paint_Red"), (.075, .10, .036, "Fabric_Oxblood"))): a.cyl(r, .008, (x, -.0215-.0001*i, z), m, seg=8, r=(90, 0, 0)); a.cyl(r*.35, .008, (x, -.0255, z), "Flower_Yellow", seg=6, r=(90, 0, 0))
a.done()

a = Asset("wall_photo_group", "decor", size=(.95, .04, .65), tris=500, ground=False)
F5 = ((-.325, .07, .30, .38, WN, "Paint_Blue"), (.0, .165, .29, .32, B, "Fabric_Ochre"), (.33, .125, .29, .24, WN, "Paint_Blue"), (.02, -.17, .33, .25, B, "Fabric_Ochre"), (.34, -.17, .24, .30, WN, "Fabric_Ochre"))
for i, (x, z, w, h, m, c) in enumerate(F5):
    a.box((w, .022, h), (x, -.0115, z), m, 0); a.box((w-.05, .008, h-.05), (x, -.0215, z), "Paper", 0); a.box((w-.12, .008, h-.12), (x, -.026, z), c, 0)
    b = z-h/2+.0615
    if i == 2: a.prism([(x-.075, b), (x+.075, b), (x+.075, b+.03), (x+.03, b+.07), (x-.02, b+.03), (x-.075, b+.055)], .008, "Leaf_Dark", (0, -.030, 0))
    else:
        for dx, k in (((-.035, 1), (.035, .85)) if i in (0, 3) else ((0, 1),)):
            a.prism([(x+dx-.032, b-.003*(dx > 0)), (x+dx+.032, b-.003*(dx > 0)), (x+dx+.024, b+.055*k), (x+dx-.024, b+.055*k)], .008, "Fabric_Charcoal" if dx <= 0 else "Leaf_Dark", (0, -.030-.0035*(dx > 0), 0)); a.cyl(.02, .008, (x+dx, -.0315-.0035*(dx > 0), b+.072*k), "Fabric_Cream", seg=8, r=(90, 0, 0), tone=.9)
a.done()

a = Asset("fireplace", "decor", size=(1.5, .45, 1.2), tris=1200); S, SD = "Stone_Light", "Stone_Dark"
a.box((1.5, .45, .07), (0, 0, .035), "Stone_Grey", .015)
a.solid([(-.62, -.13, .05, .62, .22, 1.08)], [(-.36, -.2, .04, .36, .16, .72)], lambda n, c: SD if abs(c.x) < .361 and c.y > -.129 and c.z < .721 else S)
for s in S2:
    a.box((.20, .10, .90), (s*.51, -.155, .51), S, .012, tone=1.05); a.box((.24, .13, .10), (s*.51, -.155, .115), S, .012, tone=.96); a.box((.24, .13, .08), (s*.51, -.155, .93), S, .012, tone=.96)
    a.box((.11, .02, .55), (s*.51, -.205, .54), S, .006, tone=.93)
a.box((.84, .06, .17), (0, -.145, .845), S, .01, tone=1.02); a.box((.15, .045, .20), (0, -.17, .836), S, .01, taper=1.25, tone=1.07)
a.box((1.36, .39, .09), (0, .01, 1.09), S, .015, tone=.97); a.box((1.48, .43, .07), (0, .008, 1.165), "Wood_Dark", .015)
for i, (y, z, rz, l) in enumerate(((-.03, .135, 4, .46), (.09, .135, -5, .44), (.03, .215, 9, .40))): a.at((0, y, z), rz=rz); a.cyl(.048, l, (0, 0, 0), "Bark", seg=7, r=(0, 90, 0)); a.at()
for s in S2: a.box((.026, .24, .03), (s*.16, .03, .081), "Metal_Iron", 0); a.box((.022, .022, .20), (s*.16, -.085, .170), "Metal_Iron", 0)
a.layer("fire")
for x, y, h, r, m in ((0, .03, .34, .085, "Neon_Amber"), (-.11, .04, .24, .065, "Neon_Amber"), (.11, .03, .27, .07, "Neon_Amber"), (.0, -.035, .22, .05, "Glow_Warm"), (-.08, -.02, .15, .042, "Glow_Warm"), (.09, -.03, .17, .045, "Glow_Warm")):
    a.lathe([(0, 0), (r*.75, h*.06), (r, h*.25), (r*.5, h*.62), (0, h)], m, (x, y, .20), seg=7)
a.layer(); a.socket("light_1", (0, -.05, .4)); a.collide_box((1.5, .45, .07)); a.collide_box((1.3, .4, 1.2), (0, .02, .6)); a.done()

a = Asset("waste_bin", "decor", size=(.28, .28, .34), tris=250); C = "Metal_Zinc"
a.lathe([(0, 0), (.105, 0), (.132, .325), (.14, .328), (.14, .34), (.126, .34), (.115, .20), (0, .20)], C, seg=12)
a.cushion((.12, .11, .10), (-.03, .03, .245), "Paper", puff=2.4, cuts=1, r=(20, 15, 30)); a.box((.09, .08, .07), (.045, -.03, .235), "Paper", .02, r=(25, 30, 10), tone=.93)
a.collide_box((.26, .26, .34)); a.done()
