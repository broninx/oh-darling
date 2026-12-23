from common import *
# ---------------- armchair_leather
a = Asset("armchair_leather", "seating", size=(.9, .88, .95), tris=1800); L = "Leather_Brown"; W = "Wood_Dark"
for x in S2:
    for y in S2: a.cyl(.026, .12, (x*.35, y*.33, .06), W, seg=8, top=.036)
a.box((.80, .78, .18), (0, .02, .20), L, bevel=.03, seg=1, tone=.95)
a.cushion((.56, .66, .19), (0, -.08, .37), L, puff=6, tone=1.08)
for s in S2:
    a.box((.13, .74, .34), (s*.36, -.02, .40), L, bevel=.02, tone=.96)
    a.cyl(.088, .78, (s*.362, -.03, .575), L, seg=12, r=(90, 0, 0), tone=1.03)
    a.cyl(.072, .03, (s*.362, -.418, .575), "Metal_Brass", seg=12, r=(90, 0, 0))
    a.cyl(.058, .04, (s*.362, -.420, .575), L, seg=12, r=(90, 0, 0), tone=.95)
a.box((.70, .012, .022), (0, -.372, .272), "Metal_Brass", 0)
a.at((0, .31, .62), rx=-8)
a.cushion((.66, .20, .60), (0, 0, 0), L, puff=6, tone=1.0)
for x, z in ((-.18, .13), (0, .13), (.18, .13), (-.09, -.02), (.09, -.02)):
    a.cyl(.024, .05, (x, -.088, z), L, seg=6, top=.014, r=(90, 0, 0), tone=.7)
a.cyl(.08, .69, (0, .02, .245), L, seg=12, r=(0, 90, 0), tone=1.04)
a.at()
a.socket("seat_1", (0, -.1, .46)); a.collide_box((.88, .84, .5)); a.collide_box((.8, .25, .9), (0, .3, .45)); a.done()
# ---------------- armchair_velvet
a = Asset("armchair_velvet", "seating", size=(.8, .78, .8), tris=1600); F = "Fabric_Plum"
for i in range(4):
    t = R(45+90*i); c, s = math.cos(t), math.sin(t); leg(a, (.31*c, .30*s, 0), (.25*c, .25*s, .17), .024, "Metal_Brass", taper=1.5, bevel=0)
a.lathe([(0, .14), (.30, .14), (.345, .18), (.345, .30), (0, .30)], F, seg=18, tone=.9)
a.lathe([(0, .27), (.29, .27), (.315, .33), (.305, .41), (.26, .445), (0, .455)], F, (0, -.03, 0), seg=18, tone=1.12)
# one closed shell: outer side, round top, channelled inner side
bm = bmesh.new(); n = 32; rows = []
for i in range(n+1):
    g = R(-32+244*i/n); k = max(0, math.sin(g)); top = .50+.30*k**1.3; ch = .016 if i % 4 == 0 else 0
    end = .012 if i in (0, n) else 0; c, q = math.cos(g), math.sin(g)*.99
    pr = [(.335, .17+end), (.392-end, .20+end), (.398-end, top-.07), (.375, top-.018-end), (.335, top-end-ch*.6), (.292+ch, top-.022-end), (.268+ch+end, top-.075), (.262+ch+end, .30), (.29, .20)]
    rows.append([bm.verts.new((r*c, r*q, z)) for r, z in pr])
for x, y in zip(rows, rows[1:]):
    m = len(x)
    for j in range(m): bm.faces.new((x[j], x[(j+1) % m], y[(j+1) % m], y[j]))
bm.faces.new(rows[0]); bm.faces.new(rows[-1]); a._commit(bm, F, tone=1.0)
a.at()
a.socket("seat_1", (0, -.08, .45)); a.collide_box((.76, .74, .46)); a.collide_box((.7, .2, .78), (0, .29, .39)); a.done()
# ---------------- sofas
def sofa(a, w, d, F, n, h=.85, arm=.17, armh=.36, seat=.44, feet="Wood_Walnut", backr=-10, bk=None):
    for x in S2:
        for y in S2: a.cyl(.02, .15, (x*(w/2-.10), y*(d/2-.12), .075), feet, seg=8, top=.03)
    a.box((w-.06, d-.12, .15), (0, .01, .205), F, bevel=.03, tone=.93)
    iw = w-2*arm+.02; cw = iw/n
    for i in range(n):
        x = -iw/2+cw*(i+.5)
        a.cushion((cw+.004, d-.22, .20), (x, -.075, .355), F, puff=6, tone=1.07 if i % 2 else 1.03)
        a.cushion((cw+.004, .23, h-.35), (x, d/2-.16, (h+.33)/2-.005), F, puff=5, r=(backr, 0, 0), tone=1.0 if i % 2 else .97)
a = Asset("sofa_two_seat", "seating", size=(1.7, .88, .85), tris=2000); F = "Fabric_Olive"
sofa(a, 1.7, .88, F, 2)
for s in S2: a.cushion((.18, .82, .44), (s*.758, -.01, .39), F, puff=5, tone=.95)
a.cushion((.42, .15, .36), (-.42, .10, .60), "Fabric_Cream", puff=3, r=(-20, 8, -12))
for i in S2: a.socket(f"seat_{1 if i < 0 else 2}", (i*.34, -.1, .45))
a.collide_box((1.68, .84, .46)); a.collide_box((1.6, .25, .84), (0, .3, .42)); a.done()
a = Asset("sofa_three_seat", "seating", size=(2.15, .92, .85), tris=2000); F = "Fabric_Navy"
sofa(a, 2.15, .92, F, 3, feet="Metal_Brass", backr=-7)
for s in S2:
    a.box((.16, .85, .42), (s*.99, -.01, .36), F, bevel=.035, seg=2, tone=.95)
for i in range(3): a.socket(f"seat_{i+1}", ((i-1)*.6, -.1, .45))
a.box((1.80, .10, .58), (0, .405, .46), F, bevel=.03, tone=.9)
a.collide_box((2.12, .86, .46)); a.collide_box((2.0, .25, .84), (0, .32, .42)); a.done()
a = Asset("sofa_old", "seating", size=(1.8, .9, .82), tris=1800); F = "Leather_Brown"
for x in S2:
    for y in S2: a.box((.07, .07, .10), (x*.76, y*.33, .05), "Wood_Dark", 0)
a.box((1.70, .78, .17), (0, .01, .165), F, bevel=.03, tone=.9)
for s in S2:
    a.cushion((.76, .68, .22), (s*.355, -.08, .325), F, puff=4.5, r=(0, -s*5, s*1.5), tone=1.06 if s > 0 else 1.0)
    a.cushion((.77, .25, .50), (s*.355, .27, .565), F, puff=4, r=(-12, s*3.5, 0), tone=.96 if s > 0 else 1.02)
    a.cushion((.23, .84, .44), (s*.79, -.02, .37), F, puff=3.6, tone=.94)
# folded blanket on the arm, in two layers
for k, (yy, wy, dz, m) in enumerate(((-.13, .36, 0, "Fabric_Ochre"), (-.13, .27, .022, "Fabric_Cream"))):
    q = .028; X = .128+k*.012; T = .585+dz; B = .30+k*.07
    a.prism([(-X, B), (-X, T-.05), (-X+.05, T), (X-.05, T), (X, T-.05), (X, B-.03), (X-q, B-.03), (X-q, T-.06), (X-.06, T-q), (-X+.06, T-q), (-X+q, T-.06), (-X+q, B)], wy, m, (.765, yy, .035), r=(0, 0, 3))
a.socket("seat_1", (-.36, -.1, .42)); a.socket("seat_2", (.36, -.1, .42))
a.collide_box((1.78, .86, .44)); a.collide_box((1.6, .25, .8), (0, .3, .4)); a.done()
# ---------------- stool
a = Asset("stool_wood", "seating", size=(.36, .36, .46), tris=400); W = "Wood_Oak"
a.lathe([(0, .415), (.165, .415), (.18, .428), (.18, .45), (.168, .46), (0, .454)], W, seg=16, tone=1.05)
for i in range(4):
    t = R(45+90*i); c, s = math.cos(t), math.sin(t); leg(a, (.19*c, .19*s, 0), (.12*c, .12*s, .425), .034, W, taper=1.1, bevel=0, tone=.95)
for z, ax in ((.17, 0), (.21, 1)):
    q = .117
    for s in S2: a.box((2*q, .022, .022) if ax == 0 else (.022, 2*q, .022), (0, s*q, z) if ax == 0 else (s*q, 0, z), W, 0, tone=.9)
a.socket("seat_1", (0, 0, .46)); a.collide_box((.32, .32, .46)); a.done()
# ---------------- chair_dining
a = Asset("chair_dining", "seating", size=(.45, .48, .9), tris=900); W = "Wood_Walnut"
for s in S2:
    leg(a, (s*.195, -.205, 0), (s*.185, -.19, .43), .032, W, taper=1.25)
    leg(a, (s*.185, .19, 0), (s*.18, .165, .45), .034, W, taper=1.1, tone=.97)
    leg(a, (s*.18, .165, .44), (s*.19, .205, .80), .036, W, taper=.85, tone=.97)
    a.box((.022, .33, .05), (s*.18, -.01, .395), W, 0, tone=.9)
    a.box((.02, .35, .02), (s*.188, -.005, .19), W, 0, tone=.9)
a.box((.35, .022, .05), (0, -.188, .395), W, 0, tone=.9); a.box((.35, .022, .05), (0, .165, .395), W, 0, tone=.9)
a.box((.43, .42, .034), (0, -.015, .437), W, bevel=.012, tone=1.08)
plan(a, arc(.45, .035, .03, 6), .11, W, .842, bevel=.006, tone=1.05, y=.178)
for x in (-.095, 0, .095): leg(a, (x, .172, .45), (x*1.05, .214+.006*(x == 0), .80), .026, W, bevel=0, tone=1.0)
a.socket("seat_1", (0, -.03, .46)); a.collide_box((.43, .44, .46)); a.collide_box((.43, .06, .9), (0, .19, .45)); a.done()
# ---------------- chair_dining_padded
a = Asset("chair_dining_padded", "seating", size=(.5, .55, 1), tris=1000); W = "Wood_Dark"; F = "Fabric_Cream"
for s in S2:
    leg(a, (s*.20, -.235, 0), (s*.215, -.225, .42), .03, W, taper=1.4)
    leg(a, (s*.20, .245, 0), (s*.205, .20, .45), .034, W, taper=1.15)
    leg(a, (s*.205, .20, .44), (s*.215, .245, .965), .038, W, taper=.85)
a.box((.47, .47, .06), (0, -.012, .405), W, bevel=.01)
a.cushion((.46, .46, .11), (0, -.02, .455), F, puff=7, tone=1.04)
a.box((.486, .046, .06), (0, .245, .967), W, bevel=.012, r=(-5, 0, 0))
a.box((.40, .024, .04), (0, .213, .56), W, 0)
a.cushion((.41, .085, .42), (0, .218, .755), F, puff=7, r=(-5, 0, 0), tone=1.0)
a.socket("seat_1", (0, -.03, .5)); a.collide_box((.47, .5, .5)); a.collide_box((.47, .08, 1), (0, .22, .5)); a.done()
# ---------------- chair_desk
a = Asset("chair_desk", "seating", size=(.6, .6, 1), tris=1100); F = "Fabric_Blue"; M = "Metal_Iron"
for i in range(5):
    a.at((0, 0, 0), rz=-90+72*i)
    a.box((.26, .04, .035), (.14, 0, .085+.0015*i), M, .004, taper=.8)
    a.cyl(.032, .034, (.262, 0, .032), "Rubber", seg=8, r=(90, 0, 0)); a.box((.024, .024, .04), (.262, 0, .068), M, 0)
a.at()
a.cyl(.045, .10, (0, 0, .11), M, seg=10); a.cyl(.024, .26, (0, 0, .26), "Metal_Steel", seg=8)
a.box((.26, .26, .03), (0, 0, .395), M, .006)
a.cushion((.50, .49, .11), (0, -.02, .455), F, puff=6, tone=1.05)
a.box((.055, .03, .34), (0, .262, .54), M, .006, r=(-6, 0, 0)); a.box((.046, .20, .026), (0, .18, .387), M, .005)
a.cushion((.44, .10, .36), (0, .235, .815), F, puff=5, r=(-6, 0, 0), tone=.98)
a.socket("seat_1", (0, -.02, .5)); a.collide_box((.5, .5, .5)); a.collide_box((.44, .1, .98), (0, .24, .49)); a.done()
