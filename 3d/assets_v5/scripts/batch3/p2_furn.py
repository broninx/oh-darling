from common import *
# ---- door_pub (double, front -Y)
a = Asset("door_pub", "doors", size=(1.3, .2, 2.3), tris=1200)
for s in (-1, 1): a.box((.10, .19, 2.2), (s*.595, 0, 1.105), "Wood_Dark", .012); a.box((.13, .20, .14), (s*.585, 0, .07), "Wood_Walnut", 0)
a.box((1.3, .20, .12), (0, 0, 2.24), "Wood_Dark", .012); a.box((1.1, .16, .03), (0, 0, .013), "Metal_Brass", .004)
a.layer("leaf")
for s in (-1, 1):
    c = s*.276
    a.box((.544, .05, 2.15), (c, 0, 1.107), "Wood_Oak", .008)
    for f in (-1, 1):
        a.box((.42, .03, .52), (c, f*.03, .40), "Wood_Walnut", .012 if f < 0 else 0)      # carved lower panel
        a.prism(petal(.36, .20, 0), .03, "Wood_Oak", (c, f*.047, .22), 0)
        x0, x1 = s*.03, s*.50                                                                            # glass, one half of a round window
        arc = [(x0, 1.0)]+[(x0+s*.45*S(R(t)), 1.45-.45*C(R(t))) for t in range(0, 181, 15)]
        a.prism(arc[1:], .02, "Paint_Teal", (0, f*.03, 0))
        for k, (an, L, W) in enumerate(((78, .36, .15), (52, .38, .16), (26, .42, .17))):
            a.prism(petal(L, W, s*an, .05, (s*.045, 1.24)), .016, "Paint_Pink", (0, f*(.041+.004*k), 0), tone=(.9, 1.0, 1.1)[k])
        a.prism([(s*.045, 1.22), (s*.045, 1.66), (s*.10, 1.52), (s*.115, 1.42), (s*.08, 1.25)], .04, "Paint_Pink", (0, f*.055, 0), tone=1.18)
        a.tube([(s*.06, f*.03, 1.0), (s*.06, f*.085, .98), (s*.06, f*.085, .76), (s*.06, f*.03, .74)], .013, "Metal_Brass", 5)
a.collide_box((1.3, .12, 2.3)); a.done()
# ---- table_cafe_round
a = Asset("table_cafe_round", "tables", size=(.72, .72, .75), tris=700)
a.cyl(.36, .035, (0, 0, .7325), "Paint_Teal", 24, bevel=.008)
a.lathe([(.352, .715), (.364, .715), (.364, .738), (.352, .738), (.352, .715)], "Metal_Brass", seg=24)
flat(a, disc(.20, 8), .01, (0, 0, .751), "Paint_Mustard")
a.lathe([(0, .02), (.05, .02), (.028, .08), (.024, .40), (.036, .42), (.024, .44), (.026, .66), (.10, .72), (0, .72)], "Metal_Iron", seg=10)
for k in range(3):
    t = R(90+120*k); a.tube([(.02*C(t), .02*S(t), .12), (.16*C(t), .16*S(t), .09), (.26*C(t), .26*S(t), .018)], [.02, .02, .018], "Metal_Iron", 6)
a.collide_box((.68, .68, .75)); a.socket("top_1", (0, 0, .76)); a.done()
# ---- table_pub_long
a = Asset("table_pub_long", "tables", size=(2.2, .85, .76), tris=900)
for i in range(4): a.box((2.2-.03*(i % 2), .208, .07), (0, -.318+i*.212, .725), "Wood_Oak", .012, tone=[.95, 1.07, .9, 1.02][i])
for s in (-1, 1):
    x = s*.82; a.box((.11, .72, .06), (x, 0, .665), "Wood_Walnut", .012); a.box((.13, .74, .08), (x, 0, .04), "Wood_Walnut", .015)
    for t in (-1, 1): a.box((.10, .11, .60), (x, t*.19, .36), "Wood_Walnut", .015, r=(t*9, 0, 0))
a.box((1.76, .07, .12), (0, 0, .30), "Wood_Walnut", .012)
for s in (-1, 1): a.box((.05, .10, .05), (s*.90, 0, .30), "Wood_Oak", .008)
a.collide_box((2.2, .85, .76)); a.socket("top_1", (0, 0, .76)); a.done()
# ---- chair_cafe
a = Asset("chair_cafe", "seating", size=(.44, .48, .88), tris=900)
W = "Wood_Walnut"
for s in (-1, 1):
    a.tube([(s*.185, -.20, 0), (s*.17, -.17, .43)], [.016, .02], W, 6)
    a.tube([(s*.185, .225, 0), (s*.165, .16, .44), (s*.19, .205, .72), (s*.17, .225, .82), (s*.09, .235, .865), (0, .238, .866)], .017, W, 6)
a.lathe([(0, .415), (.20, .415), (.215, .43), (.20, .45), (0, .45)], W, (0, -.015, 0), 16)
a.cyl(.175, .025, (0, -.015, .455), "Fabric_Ochre", 16, bevel=.008)
a.tube([(-.10, .15, .44), (-.115, .20, .62), (-.06, .225, .745), (0, .228, .765), (.06, .225, .745), (.115, .20, .62), (.10, .15, .44)], .013, W, 6)
for q in (-1, 1): a.tube([(q*.177, -.185, .22), (q*.176, .195, .22)], .011, W, 5)
a.tube([(-.177, 0, .22), (.177, 0, .22)], .011, W, 5)
a.collide_box((.42, .44, .46)); a.collide_box((.4, .06, .42), (0, .2, .66)); a.socket("seat_1", (0, -.03, .465)); a.done()
# ---- bench_pub_padded
a = Asset("bench_pub_padded", "seating", size=(1.8, .6, 1.0), tris=900)
a.box((1.72, .48, .30), (0, .04, .19), "Wood_Walnut", .012); a.box((1.6, .42, .06), (0, .05, .03), "Wood_Dark", 0)
a.box((1.74, .07, .63), (0, .255, .645), "Wood_Walnut", .012)
a.box((1.8, .10, .05), (0, .25, .975), "Wood_Oak", .014)
for s in (-1, 1): a.box((.06, .58, .60), (s*.87, .01, .30), "Wood_Oak", .014)
for i in (-1, 0, 1):
    a.cushion((.575, .55, .15), (i*.555, -.02, .40), "Fabric_Plum", puff=6, cuts=2, tone=[1.0, 1.1, .95][i+1])
    a.cushion((.56, .13, .42), (i*.555, .19, .68), "Fabric_Plum", puff=6, cuts=2, r=(-6, 0, 0), tone=[1.08, .96, 1.04][i+1])
a.collide_box((1.8, .6, .46)); a.collide_box((1.8, .15, 1.0), (0, .22, .5))
for i in (-1, 0, 1): a.socket(f"seat_{i+2}", (i*.555, -.05, .47))
a.done()
# ---- lotus_lounge
a = Asset("lotus_lounge", "seating", size=(2.6, 2.6, .95), tris=3000)
def sector(r0, r1, z0, z1, a0, a1, mat, n, tone=None, b=.02):
    p = [(r1*C(R(a0+(a1-a0)*i/n)), r1*S(R(a0+(a1-a0)*i/n))) for i in range(n+1)]+[(r0*C(R(a1-(a1-a0)*i/n)), r0*S(R(a1-(a1-a0)*i/n))) for i in range(n+1)]
    flat(a, p, z1-z0, (0, 0, (z0+z1)/2), mat, b, tone)
sector(.50, 1.00, .013, .26, -32, 212, "Wood_Walnut", 18, b=0)
for k in range(6): sector(.45, 1.04, .24, .45, -36+k*42+.6, -36+(k+1)*42-.6, "Fabric_Teal", 4, tone=[1, 1.12, .95, 1.08, .98, 1.1][k], b=.035)
def lp(az, r, z, L, W, lean, mat, tone):                     # thick upright petal
    old = a.xf; a.xf = Matrix.Translation((r*C(R(az)), r*S(R(az)), z)) @ rot(z=az-90) @ rot(x=-lean)
    bm = bmesh.new(); rows = []
    for i in range(5):
        t = i/4; w = W/2*(.62, .95, 1.0, .72, .10)[i]; y = .10*(t-.4)**2*2; z_ = L*t
        rows.append([bm.verts.new(q) for q in ((-w, y-.05, z_), (0, y+.03, z_), (w, y-.05, z_), (w*.9, y+.035-.03, z_), (0, y+.11, z_), (-w*.9, y+.035-.03, z_))])
    for p, q in zip(rows, rows[1:]):
        for i in range(6): j = (i+1) % 6; bm.faces.new((p[i], p[j], q[j], q[i]))
    bm.faces.new(rows[0]); bm.faces.new(rows[-1]); a._commit(bm, mat, tone=tone); a.xf = old
flat(a, disc(1.29, 32), .012, (0, 0, .006), "Fabric_Ochre"); flat(a, disc(1.20, 32), .012, (0, 0, .010), "Fabric_Plum", tone=1.15); flat(a, disc(.62, 24), .012, (0, 0, .014), "Fabric_Ochre")
for k in range(9): lp(-26+k*29, 1.06, .02, .80-.05*abs(k-4), .54, 5, "Fabric_Plum", .95+.1*(k % 2))
for k in range(8): lp(-11.5+k*29, 1.0, .30, .63-.05*abs(k-3.5), .46, 6, "Fabric_Rose", 1.0+.12*(k % 2))
for az, m in ((20, "Fabric_Ochre"), (105, "Fabric_Cream"), (165, "Fabric_Ochre")):
    a.cushion((.40, .15, .36), (.83*C(R(az)), .83*S(R(az)), .60), m, puff=3, cuts=2, r=(-16, 5, az-90))
a.lathe([(0, .012), (.16, .012), (.10, .10), (.10, .26), (.30, .33), (.31, .37), (0, .37)], "Wood_Walnut", seg=16)     # small centre table
a.lathe([(0, .36), (.05, .37), (.075, .42), (0, .425)], "Fabric_Ochre", seg=10); a.lathe([(0, .41), (.022, .42), (.018, .47), (0, .50)], "Glow_Warm", seg=6)
for az in (0, 60, 120, 180): a.collide_box((.75, .7, .9 if az in (60, 120) else .5), (.85*C(R(az)), .85*S(R(az)), .45 if az in (60, 120) else .25), rz=az-90)
for i, az in enumerate((-15, 48, 90, 132, 195)): a.socket(f"seat_{i+1}", (.72*C(R(az)), .72*S(R(az)), .45), rz=az-90)
a.done()
# ---- floor_cushion
a = Asset("floor_cushion", "seating", size=(.6, .6, .2), tris=350)
a.lathe([(0, 0), (.22, 0), (.285, .045), (.30, .10), (.27, .16), (.15, .195), (.03, .18), (0, .18)], "Fabric_Ochre", seg=16)
ring(a, .297, .012, .10, "Fabric_Plum", 15, 4)
a.cyl(.032, .025, (0, 0, .185), "Fabric_Plum", 8)
a.socket("seat_1", (0, 0, .19)); a.collide_box((.55, .55, .2)); a.done()
# ---- menu_board
a = Asset("menu_board", "shop", size=(.65, .55, 1.1), tris=400)
for s in (-1, 1):
    old = a.xf; a.xf = Matrix.Translation((0, s*.245, 0)) @ rot(x=s*13)
    for x in (-.295-.002*s, .295+.002*s): a.box((.055, .035, 1.11), (x, 0, .555), "Wood_Oak", .006)
    for z in (.14, 1.08): a.box((.55+.004*s, .03, .055), (0, 0, z), "Wood_Oak", 0)
    a.box((.565+.004*s, .018, .92), (0, 0, .61), "Paint_Black", 0)
    if s == -1:
        for i, (w, x, m) in enumerate(((.34, 0, "Paint_Mustard"), (.40, -.02, "Paint_White"), (.30, -.07, "Paint_White"), (.36, -.04, "Paint_White"), (.24, -.10, "Paint_White"))):
            a.box((w, .012, .045 if i == 0 else .026), (x, -.011, .95-i*.115-(.02 if i else 0)), m, 0)
        a.prism([(-.09, .21), (.05, .21), (.08, .32), (-.12, .32)], .012, "Paint_Pink", (.12, -.011, 0))       # cup drawing
    a.xf = old
a.box((.576, .06, .03), (0, 0, 1.072), "Metal_Brass", 0)
a.collide_box((.65, .55, 1.1)); a.done()
# ---- guitar_corner
a = Asset("guitar_corner", "decor", size=(.9, .8, 1.15), tris=1300)
a.box((.88, .78, .015), (0, 0, .0075), "Fabric_Plum", 0); a.box((.76, .66, .012), (0, 0, .013), "Fabric_Ochre", 0)
a.box((.42, .26, .40), (.20, .16, .235), "Paint_Black", .02); a.box((.36, .02, .25), (.20, .03, .19), "Paint_Black", .005, tone=1.5)
a.box((.38, .02, .055), (.20, .03, .375), "Metal_Brass", .004)
for i in range(4): a.cyl(.014, .02, (.08+i*.08, .017, .375), "Paint_White", 6, r=(90, 0, 0))
a.tube([(.10, .16, .43), (.10, .16, .47), (.30, .16, .47), (.30, .16, .43)], .012, "Metal_Brass", 5)
old = a.xf; a.xf = Matrix.Translation((-.20, -.02, .14)) @ rot(z=10) @ rot(x=-14)
half = [(0, 0), (.10, .01), (.165, .06), (.18, .13), (.155, .20), (.115, .25), (.12, .30), (.135, .35), (.12, .41), (.06, .45), (0, .455)]
body = half+[(-x, z) for x, z in reversed(half[1:-1])]
a.prism(body, .095, "Wood_Oak", bevel=.008, tone=1.15); a.prism([(x*.94, z*.96+.01) for x, z in body], .02, "Wood_Light", (0, -.046, 0))
a.cyl(.05, .012, (0, -.056, .30), "Wood_Dark", 12, r=(90, 0, 0)); a.box((.12, .02, .025), (0, -.06, .12), "Wood_Dark", 0)
a.box((.05, .035, .50), (0, -.045, .64), "Wood_Dark", .006); a.box((.075, .03, .13), (0, -.036, .94), "Wood_Dark", .008)
for s in (-1, 1):
    for z in (.905, .965): a.box((.03, .018, .022), (s*.046, -.036, z), "Metal_Brass", 0)
a.box((.012, .008, .75), (0, -.066, .50), "Paint_White", 0)
a.xf = old
for s in (-1, 1): a.tube([(-.20+s*.15, -.16, .02), (-.20+s*.10, .0, .16), (-.21, .15, .36)], .013, "Paint_Black", 5)
a.tube([(-.21, .15, .37), (-.21, .30, .02)], .013, "Paint_Black", 5)
for s in (-1, 1): a.tube([(-.20+s*.10, .02, .15), (-.20+s*.10, -.12, .13), (-.20+s*.10, -.125, .17)], .012, "Paint_Black", 5)
a.collide_box((.8, .6, .9)); a.done()
