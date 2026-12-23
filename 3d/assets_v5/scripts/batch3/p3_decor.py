from common import *
# ---- banyan_tree: trunk = main mesh, layer 'leaves'
a = Asset("banyan_tree", "bar", size=(3.8, 2.0, 3.3), tris=6000)
rr = random.Random(5); K = "Bark"
def wob(p, q, n, amp, r0, r1, seg=6, mat=K, tone=None):
    p, q = Vector(p), Vector(q); pts = []
    for i in range(n+1):
        t = i/n; w = 0 if i in (0, n) else amp
        pts.append(p.lerp(q, t)+Vector((rr.uniform(-w, w), rr.uniform(-w, w), 0)))
    a.tube(pts, [r0+(r1-r0)*i/n for i in range(n+1)], mat, seg, tone)
Y0 = .15
a.lathe([(0, 0), (.62, 0), (.48, .12), (.36, .45), (.30, 1.0), (.33, 1.5), (.42, 1.95), (.25, 2.25), (0, 2.3)], K, (0, Y0, 0), 12, tone=.9)
for k in range(13):                                                  # fused strands round the trunk
    t = 2*PI*k/13+rr.uniform(-.1, .1); tw = .7
    pts = [((.72+rr.uniform(-.1, .14))*C(t), Y0+.62*S(t), .05)]+[(q*C(t+tw*z), Y0+q*S(t+tw*z)*.95, z) for q, z in ((.46, .22), (.35, .7), (.31, 1.2), (.37, 1.7), (.50, 2.15))]
    a.tube(pts, [.05, .10, .085, .075, .085, .06], K, 6, tone=rr.uniform(.85, 1.18))
B = [((0, Y0, 1.8), (-.75, .05, 2.25), (-1.45, -.05, 2.42)), ((0, Y0, 1.8), (.8, .1, 2.2), (1.45, .0, 2.45)), ((0, Y0, 1.9), (-.35, -.3, 2.35), (-.75, -.45, 2.6)),
     ((0, Y0, 1.9), (.4, -.3, 2.4), (.7, -.45, 2.6)), ((0, Y0, 1.9), (.1, .5, 2.4), (.2, .6, 2.6)), ((0, Y0, 1.9), (0, .1, 2.4), (.0, .0, 2.8))]
for b in B: a.tube(b, [.24, .14, .07], K, 7)
for x, y, top, r in ((-1.42, -.05, 2.4, .05), (-1.18, .0, 2.35, .035), (-.92, .05, 2.3, .055), (1.40, .0, 2.42, .05), (1.12, .05, 2.33, .04), (.88, .1, 2.24, .055)):
    wob((x, y, top), (x*1.02+rr.uniform(-.05, .05), y+rr.uniform(-.08, .08), .02), 6, .035, r*.8, r*1.15, tone=rr.uniform(.9, 1.2))   # roots to the floor
for x, y, top, ln in ((-1.3, -.1, 2.4, .8), (-1.05, .02, 2.32, 1.1), (-.62, -.38, 2.5, .9), (.6, -.4, 2.5, .8), (1.26, .02, 2.38, 1.0), (.98, .08, 2.27, .7), (-.5, -.36, 2.45, .55), (.72, -.44, 2.6, 1.15)):
    wob((x, y, top), (x+rr.uniform(-.05, .05), y-.03, top-ln), 4, .03, .022, .010, 5, tone=1.15)        # free roots
a.layer("leaves")
M = [(-1.12, .02, 2.66, 1.50, 1.30, .62), (-.52, -.32, 2.78, 1.50, 1.25, .66), (.40, -.34, 2.86, 1.60, 1.25, .70), (1.12, .0, 2.68, 1.50, 1.35, .62), (-.45, .38, 2.92, 1.50, 1.15, .66), (.55, .38, 2.90, 1.50, 1.15, .70)]
for i, (x, y, z, sx, sy, sz) in enumerate(M):
    a.blob((sx, sy, sz), (x, y, z), ("Leaf_Dark", "Leaf_Green")[i % 2], sub=2, rough=.17, freq=2.2, tone=rr.uniform(.92, 1.1))
LL = a.layers["leaves"]; tree = BVHTree.FromPolygons(LL.v, LL.f); n = 0; used = []
while n < 135:                                                       # large single leaves, on the real surface of the masses
    t, u = rr.uniform(0, 2*PI), rr.uniform(-.15, 1); k = math.sqrt(1-u*u); c = Vector((rr.uniform(-1.3, 1.3), rr.uniform(-.3, .35), 2.75)); d = Vector((k*C(t), k*S(t), u))
    h = tree.ray_cast(c+d*4, -d, 6)
    if h[0] is None or abs(h[0].x) > 1.74 or abs(h[0].y) > .76 or h[0].z > 3.20 or any((h[0]-q).length < .135 for q in used): continue
    used.append(h[0].copy())
    n += 1; a.leaf(h[0]-d*.015, rr.uniform(.20, .28), rr.uniform(.13, .17), rr.choice(("Leaf_Green", "Leaf_Olive", "Leaf_Olive")), az=math.degrees(t)+rr.uniform(-40, 40), tilt=rr.uniform(15, 40) if u > .3 else rr.uniform(-10, 20), droop=45, segs=3, tone=rr.uniform(.9, 1.25))
a.collide_box((1.2, 1.0, 2.2), (0, Y0, 1.1)); a.socket("light_1", (0, -.6, 2.2)); a.done()
# ---- apothecary_cabinet: 24 drawers
a = Asset("apothecary_cabinet", "storage", size=(1.6, .45, 2.1), tris=2000)
W = "Wood_Walnut"
a.box((1.56, .42, 1.62), (0, .012, .86), W, .012); a.box((1.6, .43, .10), (0, .005, .05), "Wood_Dark", .01); a.box((1.6, .45, .05), (0, 0, 1.685), "Wood_Oak", .014)
for r_ in range(6):
    for c_ in range(4):
        x, z = -.57+c_*.38, .235+r_*.255; op = (r_, c_) == (3, 1)
        y = -.205 if not op else -.215
        a.box((.35, .03, .225), (x, y, z), "Wood_Oak", 0, tone=[.9, 1.05, .97, 1.12, .93][(r_*3+c_*2) % 5])
        a.box((.10, .012, .05), (x, y-.017, z+.045), "Paper", 0)
        a.cyl(.02, .03, (x, y-.013, z-.03), "Metal_Brass", 6, r=(90, 0, 0)) if (r_+c_) % 1 == 0 else None
for x, r, h, m in ((-.62, .075, .22, "Paint_Teal"), (-.44, .06, .17, "Paper"), (.60, .07, .24, "Paint_Teal")): a.cyl(r, h, (x, .02, 1.705+h/2), m, 8, top=r*.92); a.cyl(r*.7, .04, (x, .02, 1.715+h), "Wood_Oak", 8)
a.cyl(.10, .14, (.12, .0, 1.775), "Wood_Dark", 9, top=.12)
for k in range(13):
    t = k*2.4; a.leaf((.12+.05*C(t), .05*S(t), 1.83), .13+.03*(k % 3), .08, "Leaf_Green", az=math.degrees(t), tilt=78-14*(k % 3), droop=50, tone=.9+.1*(k % 4))
a.box((.24, .17, .035), (-.20, -.02, 1.724), "Paint_Teal", .004, r=(0, 0, 5)); a.box((.21, .16, .035), (-.19, -.02, 1.755), "Paper", .004, r=(0, 0, -6))
a.collide_box((1.6, .45, 1.72)); a.done()
# ---- shrine_small
a = Asset("shrine_small", "decor", size=(.6, .4, .85), tris=1300)
W = "Wood_Walnut"
a.box((.60, .40, .06), (0, 0, .03), W, .012); a.box((.54, .34, .05), (0, .01, .08), "Wood_Oak", .01)
for s in (-1, 1): a.lathe([(0, .10), (.035, .10), (.035, .13), (.022, .15), (.022, .47), (.035, .49), (.035, .52), (0, .52)], W, (s*.21, -.10, 0), 8); a.box((.04, .22, .44), (s*.225, .05, .31), W, .006)
a.box((.46, .025, .432), (0, .149, .31), "Fabric_Oxblood", 0)
ar = [(-.27, .50), (-.27, .60), (-.20, .69), (-.10, .74), (0, .83), (.10, .74), (.20, .69), (.27, .60), (.27, .50), (.17, .50), (.13, .56), (.07, .60), (0, .64), (-.07, .60), (-.13, .56), (-.17, .50)]
a.prism(ar, .05, "Wood_Oak", (0, -.105, 0), .006); a.box((.50, .26, .04), (0, .034, .53), W, .008); a.prism([(-.24, .54), (-.22, .63), (0, .76), (.22, .63), (.24, .54)], .20, W, (0, .03, 0))
a.cyl(.022, .05, (0, -.105, .84), "Metal_Brass", 8, top=.006)
for k in range(7): a.prism(petal(.10, .055, k*360/7, .02), .014, "Metal_Brass", (0, .134-.0015*(k % 3)-.0015*(k == 6), .35))       # brass sun on the back
a.cyl(.05, .03, (0, .132, .35), "Metal_Brass", 12, r=(90, 0, 0))
a.lathe([(0, .10), (.05, .10), (.03, .12), (.065, .15), (.06, .155), (0, .135)], "Metal_Brass", (0, -.02, 0), 10); a.lathe([(0, .13), (.02, .15), (.014, .185), (0, .21)], "Glow_Warm", (0, -.02, 0), 6)
for i, x in enumerate((-.17, -.10, .10, .17)): a.lathe([(0, .10), (.035, .112), (.028, .14), (0, .15)], ("Flower_Yellow", "Flower_Red")[i % 2], (x, -.115+.01*(i % 2), 0), 8)
a.tube([(t*.20/3, -.137, .50-.055*(1-t*t/9)+.025) for t in range(-3, 4)], .007, "Flower_Yellow", 3)
for i in range(7):                                                   # flower garland along the arch
    t = (i-3)/3; a.lathe([(0, -.026), (.027, -.01), (.027, .01), (0, .026)], ("Flower_Yellow", "Flower_Red")[i % 2], (t*.20, -.14, .50-.055*(1-t*t)+.025), 5)
a.socket("light_1", (0, -.05, .2)); a.collide_box((.6, .4, .85)); a.done()
# ---- mandalas: painted wood, layer 'neon' = the light lines
def mandala(id, R0, tris, base, build):
    a = Asset(id, "decor", size=(R0*2, .08, R0*2), tris=tris, ground=False)
    a.cyl(R0, .03, (0, -.015, 0), base, 28, r=(90, 0, 0)); build(a, R0); a.collide_box((R0*2, .08, R0*2), (0, -.04, 0)); a.done()
def pets(a, n, L, W, r0, y, mat, off=0, d=.016, tones=(1, 1.12)):
    for k in range(n): a.prism(petal(L, W, 360*k/n+off, r0), d, mat, (0, y-.0015*(k % 2), 0), tone=tones[k % 2])
def nring(a, r, mat, y=-.062, rad=.009, n=20): ring(a, r, rad, y, mat, n, 4, axis="y")
def spokes(a, n, r0, r1, mat, off=0, y=-.062):
    for k in range(n):
        t = 2*PI*k/n+R(off); a.tube([(r0*S(t), y, r0*C(t)), (r1*S(t), y, r1*C(t))], .009, mat, 4)
def loops(a, n, L, W, r0, mat, off=0, y=-.062):
    for k in range(n):
        p = petal(L, W, 360*k/n+off, r0); a.tube([(x, y, z) for x, z in (p[0], p[1], p[3], p[5], p[6])], .009, mat, 3)
def A_(a, R0):
    ring(a, R0-.035, .034, -.034, "Metal_Brass", 24, 4, axis="y")
    pets(a, 12, .20, .26, .37, -.036, "Fabric_Plum"); pets(a, 12, .20, .19, .20, -.042, "Paint_Mustard", 15); pets(a, 6, .17, .13, .05, -.049, "Paint_Pink")
    a.cyl(.085, .03, (0, -.05, 0), "Paint_Mustard", 14, r=(90, 0, 0))
    a.layer("neon"); nring(a, R0-.035, "Neon_Teal", -.066, .009, 18); loops(a, 12, .19, .18, .38, "Neon_Pink", 0, -.047); nring(a, .20, "Neon_Amber", -.056, .009, 16); nring(a, .085, "Neon_Teal", -.066, .009, 12)
mandala("wall_mandala_a", .65, 1800, "Paint_Teal", A_)
def B_(a, R0):
    ring(a, R0-.03, .029, -.03, "Paint_Mustard", 24, 4, axis="y")
    pets(a, 8, .30, .27, .14, -.037, "Paint_Orange"); pets(a, 8, .22, .15, .18, -.045, "Paint_Teal", 0); pets(a, 8, .13, .09, .28, -.040, "Fabric_Cream", 22.5)
    a.cyl(.15, .03, (0, -.0475, 0), "Fabric_Plum", 16, r=(90, 0, 0)); a.cyl(.07, .03, (0, -.056, 0), "Paint_Mustard", 10, r=(90, 0, 0))
    a.layer("neon"); nring(a, R0-.03, "Neon_Pink", -.062, .010); loops(a, 8, .29, .24, .15, "Neon_Amber", 0, -.049); nring(a, .15, "Neon_Violet", -.063, .009, 18)
mandala("wall_mandala_b", .5, 1500, "Fabric_Plum", B_)
def C_(a, R0):
    ring(a, R0-.025, .025, -.026, "Paint_Teal", 24, 5, axis="y")
    for k, (r, m) in enumerate(((.28, "Paint_Pink"), (.19, "Paint_Teal"))):
        for q in (0, 45): a.prism([(r*S(R(q+90*i)), r*C(R(q+90*i))) for i in range(4)], .016, m, (0, -.034-.012*k-.003*(q > 0), 0), tone=1+.1*(q > 0))
    pets(a, 6, .11, .08, .03, -.057, "Fabric_Cream", 0); a.cyl(.05, .02, (0, -.062, 0), "Paint_Orange", 10, r=(90, 0, 0))
    a.layer("neon"); nring(a, R0-.025, "Neon_Violet", -.053, .009, 24)
    for q in (0, 45):
        a.tube([(.28*S(R(q+90*i)), -.049-.003*(q > 0), .28*C(R(q+90*i))) for i in range(4)], .009, "Neon_Teal", 4, closed=True)
    nring(a, .16, "Neon_Amber", -.063, .009, 16)
mandala("wall_mandala_c", .4, 1200, "Paint_Mustard", C_)
# ---- ceiling lamps
def lamp(id, d, h, tris, body):
    a = Asset(id, "lighting", size=(d, d, h), tris=tris, ground=False)
    a.lathe([(0, 0), (.055, 0), (.05, -.03), (0, -.035)], "Metal_Brass", seg=10); body(a); a.done()
def la(a):
    a.tube([(0, 0, -.02), (0, 0, -.68)], .008, "Fabric_Charcoal", 5)
    a.lathe([(0, -.66), (.03, -.66), (.055, -.73), (0, -.73)], "Metal_Brass", seg=10)
    a.lathe([(.05, -.725), (.10, -.80), (.155, -.92), (.13, -1.02), (.05, -1.08), (0, -1.09)], "Glass_Amber", seg=12)
    a.tube([(0, 0, -.72), (0, 0, -.82)], .016, "Metal_Brass", 6); a.lathe([(0, -.80), (.045, -.84), (.06, -.90), (.04, -.96), (0, -.97)], "Glow_Warm", seg=8)
    ring(a, .150, .010, -.915, "Metal_Brass", 16, 4); a.cyl(.016, .03, (0, 0, -1.088), "Metal_Brass", 6); a.socket("light_1", (0, 0, -.9))
lamp("ceiling_glass_lamp_a", .32, 1.1, 600, la)
def lb(a):
    a.tube([(0, 0, -.02), (0, 0, -.50)], .008, "Fabric_Charcoal", 5)
    a.lathe([(0, -.46), (.025, -.48), (.03, -.52), (.11, -.58), (.115, -.60), (0, -.60)], "Metal_Brass", seg=12)
    col = ["Neon_Teal", "Neon_Amber", "Neon_Pink", "Neon_Amber"]
    for k in range(12):                                             # glass panels
        t0, t1 = R(30*k), R(30*k+30); bm = bmesh.new()
        rows = [[bm.verts.new((r*C(t), r*S(t), z)) for t in (t0, t1)] for r, z in ((.10, -.595), (.185, -.67), (.185, -.73), (.09, -.83))]
        for p, q in zip(rows, rows[1:]): bm.faces.new((p[0], q[0], q[1], p[1]))
        a._commit(bm, col[k % 4], recalc=False)
        a.tube([(r*C(t0), r*S(t0), z) for r, z in ((.102, -.59), (.19, -.67), (.19, -.73), (.09, -.835))], .008, "Metal_Brass", 4)
    a.cyl(.095, .02, (0, 0, -.835), "Metal_Brass", 12); a.lathe([(0, -.90), (.012, -.89), (.03, -.86), (.02, -.84), (0, -.84)], "Metal_Brass", seg=8); a.socket("light_1", (0, 0, -.72))
lamp("ceiling_glass_lamp_b", .4, .9, 700, lb)
def lc(a):
    a.tube([(0, 0, -.02), (0, 0, -1.15)], .008, "Fabric_Charcoal", 5); a.cyl(.04, .05, (0, 0, -1.16), "Metal_Brass", 8, top=.022)
    a.lathe([(0, -1.175), (.05, -1.18), (.10, -1.22), (.12, -1.28), (.10, -1.34), (.05, -1.385), (0, -1.40)], "Neon_Violet", seg=14)
    ring(a, .117, .007, -1.28, "Metal_Brass", 14, 4); a.socket("light_1", (0, 0, -1.28))
lamp("ceiling_glass_lamp_c", .24, 1.4, 500, lc)
