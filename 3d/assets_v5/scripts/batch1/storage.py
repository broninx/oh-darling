from b1 import *
W = "Wood_Walnut"
def panel_door(a, w, h, mat, hinge, inner=None, tone=1.0, kn=True):
    """Door leaf in local axes: hinge at x=0, goes to +x if hinge=1, to -x if -1. Front face at y=-.03."""
    a.box((w, .03, h), (hinge*w/2, -.015, h/2), mat, .006, tone=tone)
    a.box((w-.14, .016, h-.18), (hinge*w/2, -.034, h/2), inner or mat, .006 if not inner else 0, tone=tone*1.07 if not inner else None)
    if kn: a.cyl(.012, .034, (hinge*(w-.035), -.044, h*.5), "Metal_Brass", seg=8, top=.017, r=(90, 0, 0))
# --- wardrobe
a = Asset("wardrobe", "storage", size=(1.3, .6, 2.05), tris=900)
a.box((1.24, .48, 1.84), (0, .045, 1.05), W, .01, tone=.95); a.box((1.16, .46, .14), (0, .035, .07), "Wood_Dark", .008)
a.box((1.30, .57, .07), (0, .01, 2.0), W, .012, tone=1.08); a.box((1.27, .54, .04), (0, .02, .14), W, .008, tone=1.05)
a.box((1.12, .012, 1.68), (0, -.197, 1.06), "Cut", 0)
a.at((-.60, -.202, .19)); panel_door(a, .592, 1.74, W, 1)
a.at((.60, -.202, .19), rz=5.5); panel_door(a, .592, 1.74, W, -1, tone=1.03)
a.at(); a.box((.05, .02, .55), (.06, -.208, 1.35), "Fabric_Blue", .006)      # a sleeve in the gap
a.collide_box((1.28, .56, 2.04)); a.done()
# --- wardrobe_mirror
a = Asset("wardrobe_mirror", "storage", size=(1.5, .6, 2.1), tris=1000); P_ = "Paint_White"
a.box((1.44, .52, 1.88), (0, .03, 1.06), P_, .01, tone=.97); a.box((1.40, .48, .14), (0, .03, .07), P_, .008, tone=.88)
a.box((1.50, .59, .06), (0, 0, 2.02), P_, .012); a.box((1.40, .52, .05), (0, 0, 2.07), P_, .012, tone=1.04)
for s in (-1, 1):
    a.at((s*.70, -.226, .18)); panel_door(a, .694, 1.76, P_, -s, inner="Mirror", kn=False)
    for x in (.055, .639): a.box((.02, .022, 1.60), (-s*x, -.036, .88), "Metal_Brass", 0)
    for z in (.085, 1.675): a.box((.60, .016, .02), (-s*.347, -.036, z), "Metal_Brass", 0)
    a.cyl(.012, .2, (-s*.665, -.05, .85), "Metal_Brass", seg=6); a.box((.014, .04, .014), (-s*.665, -.035, .92), "Metal_Brass", 0); a.box((.014, .04, .014), (-s*.665, -.035, .78), "Metal_Brass", 0)
a.at(); a.collide_box((1.48, .58, 2.08)); a.done()
# --- dresser
a = Asset("dresser", "storage", size=(1.3, .48, .88), tris=900)
a.box((1.24, .36, .70), (0, .045, .49), W, .01, tone=.95); a.box((1.30, .44, .045), (0, .02, .857), W, .01, tone=1.08)
legs(a, .55, .14, .17, "Wood_Dark", .018, .028, 6, oy=.045)
for c in (-1, 1):
    for r in range(3):
        o = .085 if (c, r) == (1, 2) else 0; z = .265+r*.222; x = c*.303
        a.box((.585, .03, .205), (x, -.15-o, z), W, .008, tone=1.03+.03*((r+c) % 2)); a.box((.16, .022, .018), (x, -.173-o, z+.02), "Metal_Brass", 0)
        if o:
            for s in (-1, 1): a.box((.02, .14, .15), (x+s*.27, -.14, z), "Wood_Light", 0)
            a.box((.53, .14, .12), (x, -.138, z), "Wood_Light", 0); a.cushion((.40, .10, .12), (x-.03, -.172, z+.068), "Fabric_Cream", puff=5, cuts=1)
a.collide_box((1.28, .46, .88)); a.done()
# --- bookcases
def case(a, w, d, h, zs, mat, mid=()):
    for s in (-1, 1): a.box((.035, d, h-.03), (s*(w/2-.0175), 0, (h-.03)/2), mat, .006, tone=.97)
    a.box((w-.05, .02, h-.06), (0, d/2-.02, h/2), mat, 0, tone=.8); a.box((w, d+.004, .035), (0, -.002, h-.0175), mat, .008, tone=1.08)
    for z in zs: a.box((w-.05, d-.03, .03), (0, -.008, z), mat, 0, tone=1.02)
    a.box((w-.05, .02, .06), (0, -d/2+.03, .035), mat, 0, tone=.9)
    for x, z0, z1 in mid: a.box((.03, d-.034, z1-z0), (x, -.006, (z0+z1)/2), mat, 0, tone=.96)
a = Asset("bookcase_low", "storage", size=(1.4, .35, .9), tris=1000)
case(a, 1.4, .35, .9, (.075, .48), W, [(0, .08, .87)])
for x0, x1 in ((-.66, -.02), (.02, .66)):
    for z, h in ((.09, .36), (.495, .34)): books(a, x0, x1, z, h, .02, .23)
a.collide_box((1.4, .35, .9)); a.done()
a = Asset("bookcase_tall", "storage", size=(1, .35, 2.1), tris=1800)
Z = (.075, .47, .87, 1.27, 1.67); case(a, 1.0, .35, 2.1, Z, W)
for i, z in enumerate(Z):
    x0, x1 = -.46, .46
    if i == 1: x1 = .02
    if i == 3: x0 = 0
    books(a, x0, x1, z+.015, .35, .02, .23, fill=1.6)
a.lathe([(0, 0), (.045, 0), (.075, .06), (.07, .12), (.03, .16), (.035, .19), (0, .19)], "Ceramic_Blue", (-.22, 0, 1.281), seg=12)
for k in range(3): a.box((.24-.02*k, .17, .035), (.24, .0, .50+.0345*k), BK[k], 0, r=(0, 0, 5*k-4))
a.collide_box((1, .35, 2.1)); a.done()
# --- shoe bench
a = Asset("shoe_bench", "storage", size=(.9, .36, .45), tris=700)
for x in (-.42, .42): a.box((.045, .34, .37), (x, 0, .185), W, .006)
a.box((.90, .36, .035), (0, 0, .375), W, .008, tone=1.05); a.box((.86, .33, .07), (0, 0, .415), "Fabric_Olive", .025, seg=2)
for y in (-.11, 0, .11): a.box((.82, .07, .025), (0, y, .11), W, 0, tone=1.1)
def shoe(x, y, z, mat, rz):
    a.at((x, y, z), rz=rz-90)
    a.prism([(-.12, .02), (.13, .02), (.14, .05), (.05, .085), (.0, .13), (-.11, .14), (-.125, .08)], .085, mat, bevel=.012)
    a.prism([(-.13, -.004), (.128, -.004), (.137, .024), (-.13, .024)], .095, "Rubber"); a.at()
for i, m in enumerate(("Leather_Brown", "Fabric_Cream")):
    for k in (0, 1): shoe(-.27+i*.36+k*.125, .0-.02*k*i, .124, m, (3, -4, 5, 16)[i*2+k])
a.socket("seat_1", (0, 0, .45)); a.collide_box((.9, .36, .45)); a.done()
# --- moving box
a = Asset("moving_box", "storage", size=(.5, .4, .38), tris=250); C = "Cardboard"
for s in (-1, 1):
    a.box((.476, .015, .29), (0, s*.19, .145), C, 0); a.box((.015, .37, .281), (s*.2375, 0, .1455), C, 0, tone=.94)
a.box((.466, .372, .02), (0, 0, .018), C, 0)
a.box((.48, .195, .012), (0, -.097, .294), C, 0, tone=1.06)                          # closed flap
a.box((.48, .012, .11), (0, .205, .335), C, 0, r=(-14, 0, 0), tone=1.1)               # flap up
a.box((.012, .19, .09), (.250, .095, .255), C, 0, r=(0, -8, 0), tone=1.05)           # side flap down
a.box((.07, .008, .12), (0, -.198, .24), "Paper", 0); a.box((.07, .178, .008), (0, -.1, .300), "Paper", 0)
a.box((.13, .008, .07), (.13, -.198, .10), "Paint_White", 0)
a.box((.20, .13, .14), (-.10, .09, .16), "Fabric_Blue", 0, r=(0, 0, 8)); a.cushion((.17, .15, .17), (.12, .10, .20), "Paper", puff=3, cuts=1)
a.box((.44, .34, .10), (0, 0, .07), "Cut", 0)
a.collide_box((.5, .4, .3)); a.done()
