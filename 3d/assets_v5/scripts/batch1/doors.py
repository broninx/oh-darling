from b1 import *
def frame(a, mat, w=.95, h=2.1, d=.14, W=.99, H=2.125, t=.04):
    """Jambs in the hole + casing on both faces."""
    for s in (-1, 1): a.box((t, d-.024, h-.02), (s*(w/2-t/2), 0, h/2), mat, 0)
    a.box((w-2*t+.01, d-.036, t), (0, 0, h-t/2), mat, 0)
    c = .075
    for y in (-1, 1):
        for s in (-1, 1): a.box((c, .02, H), (s*(W/2-c/2), y*(d/2-.01), H/2), mat, 0, tone=1.04)
        a.box((W-2*c+.012, .018, c), (0, y*(d/2-.01), H-c/2), mat, .006, tone=1.06)
def bevel_panel(a, x0, z0, x1, z1, y, d, mat, tone, i=.018):
    """Raised panel with a sloped edge, 12 triangles."""
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
    for v in bm.verts:
        o = v.co.y > 0; k = i if o else 0
        v.co = Vector(((x0+x1)/2+math.copysign((x1-x0)/2-k, v.co.x), y+(d if o else 0), (z0+z1)/2+math.copysign((z1-z0)/2-k, v.co.z)))
    if d < 0: bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
    a._commit(bm, mat, tone=tone, recalc=False)
def leaf(a, mat, panels, w, h, zc=.008, knobm="Metal_Brass", tone=1.0, t=.045, kx=1):
    a.layer("leaf"); a.box((w, t, h), (0, 0, zc+h/2), mat, .005, tone=tone)
    for x0, z0, x1, z1 in panels:
        for y in (-1, 1): bevel_panel(a, x0, z0, x1, z1, y*(t/2-.004), y*.018, mat, tone*1.09)
    for y in (-1, 1):
        a.cyl(.028, .012, (kx*(w/2-.065), y*(t/2+.004), 1.0), knobm, seg=10, r=(90, 0, 0)); a.lathe([(0, 0), (.012, 0), (.012, .015), (.028, .025), (.026, .042), (0, .048)], knobm, (kx*(w/2-.065), y*(t/2), 1.0), seg=8, r=(90 if y < 0 else -90, 0, 0))
    a.layer("")
g = .362
P4 = [(-.30, .16, -.035, .86), (.035, .16, .30, .86), (-.30, 1.0+.10, -.035, 1.93), (.035, 1.10, .30, 1.93)]
P2 = [(-.29, .18, .29, .86), (-.29, 1.10, .29, 1.92)]
for id, m, ps in (("door_inside_white", "Paint_White", P4), ("door_inside_wood", "Wood_Walnut", P2)):
    a = Asset(id, "doors", size=(.94, .14, 2.1), tris=700); frame(a, m); leaf(a, m, ps, .862, 2.048); a.collide_box((.95, .08, 2.1)); a.done()
# --- front door
a = Asset("door_front_home", "doors", size=(1, .18, 2.2), tris=900)
frame(a, "Wood_Walnut", w=1.0, h=2.15, d=.208, W=1.04, H=2.2, t=.045)
M = "Paint_Navy"
leaf(a, M, [(-.33, .16, -.04, .82), (.04, .16, .33, .82), (-.33, 1.14, -.04, 1.50), (.04, 1.14, .33, 1.50)], .90, 2.09, t=.055)
a.layer("leaf")
for y in (-1, 1):
    a.box((.66, .02, .26), (0, y*.029, 1.78), "Wood_Walnut", 0); a.box((.56, .012, .17), (0, y*.036, 1.78), "Glass_Dark", 0)
    for x in (-.1, .1): a.box((.025, .012, .19), (x, y*.040, 1.78), "Wood_Walnut", 0)
    a.box((.28, .014, .07), (0, y*.031, .96), "Metal_Brass", .005)
a.box((.09, .03, .13), (.385, .036, 1.22), "Metal_Brass", .006)                                   # lock, inside (+Y)
a.box((.20, .018, .03), (.29, .039, 1.42), "Metal_Brass", 0)
a.tube([(.36, .045, 1.42), (.30, .055, 1.36), (.24, .055, 1.34), (.20, .045, 1.40)], .008, "Metal_Brass", seg=5)
a.layer(""); a.box((.95, .12, .02), (0, 0, .006), "Stone_Grey", 0)
a.collide_box((1, .1, 2.15)); a.done()
# --- railing
a = Asset("stair_railing", "decor", size=(1, .08, .95), tris=500); W = "Wood_Walnut"
a.box((1.0, .08, .05), (0, 0, .925), W, 0, tone=1.08); a.box((1.0, .045, .03), (0, 0, .888), W, 0); a.box((1.0, .06, .05), (0, 0, .025), W, 0)
for i in range(5): a.lathe([(0, .045), (.022, .045), (.022, .16), (.013, .20), (.024, .46), (.013, .72), (.02, .78), (.02, .88), (0, .88)], "Wood_Walnut", (-.4+.2*i, 0, 0), seg=6)
a.collide_box((1, .08, .95)); a.done()
