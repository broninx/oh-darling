from common import *
def quad(a, p, mat, z, h=.02, tone=None):
    """flat tile with 4 or more corners (counter-clockwise), top at z"""
    bm = bmesh.new(); hi = [bm.verts.new((x, y, z)) for x, y in p]; lo = [bm.verts.new((x, y, z-h)) for x, y in p]
    bm.faces.new(hi); n = len(p)
    for i in range(n): bm.faces.new((lo[i], lo[(i+1) % n], hi[(i+1) % n], hi[i]))
    a._commit(bm, mat, tone=tone)
# ---- pub_interior: plan of reference/plan_pub_interior.json
W, D, H = 14.4, 18.4, 3.6
a = Asset("pub_interior", "rooms", size=(14.8, 18.8, 3.95), tris=20000)
ops = [dict(side="e", at=-4.8, w=1.26, h=2.28), dict(side="w", at=-7.5, w=.7, h=.7, z=1.7, kind="window"), dict(side="w", at=3.0, w=1.2, h=.8, z=1.9, kind="window"),
       dict(side="e", at=1.6, w=2.6, h=1.75, z=.55, kind="window"), dict(side="e", at=6.4, w=2.2, h=1.75, z=.55, kind="window"), dict(side="s", at=2.6, w=2.6, h=1.75, z=.55, kind="window")]
parts = [(-4.0, -4.42, -3.8, 7.35), (-4.0, 8.3, -3.8, 9.2),                     # wall behind the bar, gap = way to the store
         (-7.2, -4.42, -2.6, -4.26),                                             # south wall of the store
         (-7.2, -5.96, -6.45, -5.84), (-5.5, -5.96, -4.15, -5.84), (-3.2, -5.96, -2.6, -5.84), (-4.86, -9.2, -4.74, -5.96), (-2.72, -9.2, -2.6, -5.96)]   # WC
a.room(W, D, h=H, openings=ops, partitions=parts, wall="Plaster_Ochre", wainscot=("Paint_Teal", 1.2), skirt="Wood_Walnut")
F = "Wood_Walnut"
a.planks(-2.6, -9.2, 7.2, -4.26, F, w=.27, length=2.4, vary=.12); a.planks(-7.2, -5.84, -2.6, -4.42, F, w=.27, length=2.4, vary=.12); a.planks(-3.8, -4.26, 7.2, 9.2, F, w=.27, length=2.4, vary=.12)
for x0, x1 in ((-7.2, -4.86), (-4.74, -2.72)): a.tiles(x0, -9.2, x1, -5.96, ["Ceramic_White", "Ceramic_Blue"], s=.4)
for x0, x1 in ((-6.45, -5.5), (-4.15, -3.2)): a.tiles(x0, -5.96, x1, -5.84, "Wood_Oak", s=1.2)
a.tiles(-7.2, -4.26, -4.0, 9.2, "Stone_Grey", s=.6); a.tiles(-4.0, 7.35, -3.8, 8.3, "Wood_Oak", s=1.2)
a.window("w", -7.5, .7, .7, 1.7, (W, D), mat="Wood_Oak", bars=(1, 2)); a.window("w", 3.0, 1.2, .8, 1.9, (W, D), mat="Wood_Oak", bars=(3, 1))
a.trim(W, D, 1.22, .07, .055, "Wood_Oak", ops); a.trim(W, D, H-.16, .14, .07, "Wood_Oak", ops)
for x in (-3.72, -.9, 1.9, 4.7): a.box((.16, .09, H-.34), (x, D/2-.04, H/2-.04), "Wood_Oak", .012)          # posts between the mandalas
for y in (-2.5, .5, 5.5): a.box((.09, .16, H-.34), (-W/2+.04, y, H/2-.04), "Wood_Oak", .012)
# mosaic path: Catmull-Rom line through the plan points
P_ = [Vector(p) for p in ((8.6, -4.8), (7.12, -4.8), (4.6, -4.55), (2.2, -4.1), (.75, -2.5), (.35, 0), (.45, 2.6), (1.15, 5.1), (2.7, 6.65), (4.7, 6.95), (6.5, 6.3), (7.6, 5.6))]
line = []
for p0, p1, p2, p3 in zip(P_, P_[1:], P_[2:], P_[3:]):
    n = max(2, round((p2-p1).length/.05))
    for i in range(n):
        t = i/n; line.append(.5*(2*p1+(p2-p0)*t+(2*p0-5*p1+4*p2-p3)*t*t+(3*p1-p0-3*p2+p3)*t*t*t))
pts = [line[0]]; acc = 0
for p, q in zip(line, line[1:]):
    acc += (q-p).length
    if acc >= .30: pts.append(q); acc = 0
nr = []
for i, p in enumerate(pts):
    d = (pts[min(i+1, len(pts)-1)]-pts[max(i-1, 0)]).normalized(); nr.append(Vector((-d.y, d.x)))
rr = random.Random(3); cols = ["Paint_Teal"]*5+["Ceramic_Blue"]*3+["Paint_Mustard", "Terracotta"]
for i in range(len(pts)-1):
    for j in range(3):
        u0, u1 = -.36+j*.24+.012, -.36+(j+1)*.24-.012; s0, s1 = .05, .95; b = .03*((i+j) % 2)
        A_, B_, na, nb = pts[i], pts[i+1], nr[i], nr[i+1]
        def pt(s, u): q = A_.lerp(B_, s)+na.lerp(nb, s)*u; return (q.x, q.y)
        quad(a, [pt(s0, u0), pt(s1, u0+b), pt(s1, u1), pt(s0, u1-b)], rr.choice(cols), .008, tone=rr.uniform(.85, 1.15))
    for s in (-1, 1):                                                  # white border stones
        c = pts[i].lerp(pts[i+1], .5)+nr[i]*s*.43
        quad(a, [(c.x+.085*C(R(72*k+20*i)), c.y+.065*S(R(72*k+20*i))) for k in range(5)], "Ceramic_White", .014, .03, tone=rr.uniform(.88, 1.0))
# round mosaic below the lounge
cx, cy = 4.5, 3.4; tc = ["Fabric_Plum", "Paint_Mustard", "Terracotta", "Ceramic_White", "Paint_Teal"]
quad(a, disc(.38, 20, (cx, cy)), "Paint_Mustard", .008)
for r_, (r0, r1, n) in enumerate(((.40, .75, 10), (.77, 1.12, 15), (1.14, 1.49, 20), (1.51, 1.86, 25), (1.88, 2.02, 32))):
    for k in range(n):
        t0, t1 = 2*PI*(k+.03)/n, 2*PI*(k+.97)/n; m = "Ceramic_White" if r_ == 4 else tc[(k+r_*2) % (5 if n % 5 == 0 else 3)]
        quad(a, [(cx+r*C(t), cy+r*S(t)) for r, t in ((r0, t0), (r1, t0), (r1, t1), (r0, t1))], m, .008, tone=rr.uniform(.88, 1.12))
a.collide_room(W, D, H, openings=ops, partitions=parts); a.done()
# ---- lavender_interior
W, D = 7.0, 8.0
a = Asset("lavender_interior", "rooms", size=(7.4, 8.4, 3.25), tris=14000)
ops = [dict(side="e", at=-2.2, w=1.0, h=2.15), dict(side="n", at=-1.8, w=1.3, h=1.3, z=1.05, kind="window"), dict(side="n", at=1.8, w=1.3, h=1.3, z=1.05, kind="window"), dict(side="e", at=1.0, w=2.6, h=1.75, z=.55, kind="window")]
parts = [(-3.5, 1.6, .6, 1.72), (1.6, 1.6, 3.5, 1.72)]
a.room(W, D, h=3.0, openings=ops, partitions=parts, wall="Plaster_Cream", wainscot=("Plaster_Lavender", 1.1), skirt="Paint_White")
a.planks(-3.5, -4, 3.5, 1.6, "Wood_Light", w=.2, length=1.8, along="y", vary=.07)
a.tiles(-3.5, 1.72, 3.5, 4, ["Ceramic_White", "Stone_Light"], s=.4); a.tiles(.6, 1.6, 1.6, 1.72, "Wood_Oak", s=1.2)
for x in (-1.8, 1.8): a.window("n", x, 1.3, 1.3, 1.05, (W, D), mat="Paint_White", bars=(2, 2))
a.trim(W, D, 1.12, .06, .05, "Paint_White", ops); a.trim(W, D, 2.9, .10, .06, "Paint_White", ops)
for y in (-3.2, -1.6, 0.0): a.box((.012, .9, 1.25), (-W/2+.004, y, 2.0), "Plaster_Lavender", 0, tone=1.12)          # painted wall fields
flat(a, disc(.95, 28, (0, -1.2)), .02, (0, 0, .002), "Paint_Lavender"); flat(a, disc(.80, 28, (0, -1.2)), .02, (0, 0, .005), "Plaster_Cream"); flat(a, disc(.66, 28, (0, -1.2)), .02, (0, 0, .008), "Paint_Lavender", tone=1.08)   # painted circle in the floor, place of the round table
a.collide_room(W, D, 3.0, openings=ops, partitions=parts); a.done()
# ---- door_shop_glass
a = Asset("door_shop_glass", "doors", size=(1.0, .2, 2.2), tris=1000)
G = "Paint_Green"
for s in (-1, 1): a.box((.06, .20, 2.15), (s*.47, 0, 1.075), G, .01)
a.box((1.0, .19, .06), (0, 0, 2.165), G, .01); a.box((.90, .16, .025), (0, 0, .011), "Metal_Brass", 0)
a.tube([(.18, -.07, 2.14), (.18, -.055, 2.06), (.11, -.055, 2.05)], .009, "Metal_Brass", 5); a.lathe([(0, -.075), (.042, -.07), (.03, -.02), (0, 0)], "Metal_Brass", (.11, -.055, 2.05), 8)      # bell
a.layer("leaf")
for s in (-1, 1): a.box((.09, .05, 2.09), (s*.387, 0, 1.075), G, .008, tone=1.1)
a.box((.70, .046, .34), (0, 0, .20), G, .008, tone=1.1); a.box((.70, .046, .10), (0, 0, 2.065), G, .008, tone=1.1); a.box((.70, .04, .04), (0, 0, 1.55), G, 0, tone=1.1)
a.box((.70, .012, 1.68), (0, 0, 1.19), "Glass_Clear", 0); a.box((.52, .012, .20), (0, -.024, .20), G, .004, tone=.85)
for f in (-1, 1): a.tube([(-.375, f*.02, 1.18), (-.375, f*.075, 1.17), (-.375, f*.075, .92), (-.375, f*.02, .91)], .013, "Metal_Brass", 6)
a.box((.30, .014, .15), (.02, -.016, 1.36), "Paint_White", .003); a.box((.21, .008, .035), (.02, -.025, 1.375), "Paint_Red", 0); a.box((.13, .008, .02), (.02, -.025, 1.325), "Paint_Red", 0)      # sign
a.tube([(-.10, -.016, 1.42), (.02, -.014, 1.535), (.14, -.016, 1.42)], .006, "Metal_Brass", 4)
a.collide_box((1.0, .12, 2.2)); a.done()
