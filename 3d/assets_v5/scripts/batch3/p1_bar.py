from common import *
# ---- bar_counter
def counter_len(a, x0, x1):
    L, c = x1-x0, (x0+x1)/2
    a.box((L, .53, 1.03), (c, .075, .525), "Wood_Walnut", .01)
    a.box((L-.012, .56, .10), (c, .075, .05), "Wood_Dark", .008)
    a.box((L, .75, .07), (c, 0, 1.065), "Wood_Oak", .015, tone=1.06)
    a.box((L-.012, .06, .05), (c, -.20, .985), "Metal_Brass", .008)
a = Asset("bar_counter", "bar", size=(1.6, .75, 1.1), tris=1000)
counter_len(a, -.8, .8)
for i in range(5):
    for j in range(2):
        a.box((.285, .04, .36), (-.632+i*.316, -.20, .33+j*.40), "Paint_Teal", .012, tone=[.88, 1.06, .96, 1.12, .92][(i+2*j) % 5])
for x in (-.53, .53):
    a.box((.03, .16, .03), (x, -.25, .19), "Metal_Brass", .005)
a.tube([(-.8, -.33, .19), (.8, -.33, .19)], .022, "Metal_Brass", 8)
a.box((.10, .10, .012), (.42, -.2, 1.105), "Fabric_Plum", 0, r=(0, 0, 12))                      # coaster
a.collide_box((1.6, .7, 1.1)); a.socket("top_1", (0, 0, 1.1)); a.done()
# ---- bar_counter_end
a = Asset("bar_counter_end", "bar", size=(.9, .75, 1.1), tris=900)
def dee(r, x0, cx, cy, n=9):
    return [(x0, cy+r), (x0, cy-r)]+[(cx+r*S(PI*i/(n-1)), cy-r*C(PI*i/(n-1))) for i in range(n)]
flat(a, dee(.265, -.45, .05, .075), 1.03, (0, 0, .525), "Wood_Walnut")
flat(a, dee(.28, -.444, .05, .075), .10, (0, 0, .05), "Wood_Dark")
flat(a, dee(.375, -.4525, .075, 0, 13), .07, (0, 0, 1.065), "Wood_Oak", .012, tone=1.06)
flat(a, dee(.295, -.444, .05, .075), .05, (0, 0, .985), "Metal_Brass")
for j in range(2):
    a.box((.285, .04, .36), (-.292, -.20, .33+j*.4), "Paint_Teal", .012, tone=[1.0, .9][j])
    a.box((.15, .04, .36), (-.04, -.20, .33+j*.4), "Paint_Teal", .012, tone=[.9, 1.08][j])
    for i in range(6):
        t = R(20+i*28); a.box((.118, .04, .36), (.05+.275*S(t), .075-.275*C(t), .33+j*.4+.004*(i % 2)), "Paint_Teal", 0, r=(0, 0, math.degrees(t)), tone=[.94, 1.08, 1.0, .88, 1.1, .96][(i+3*j) % 6])
a.tube([(-.45, -.33, .19)]+[(.02+.405*S(R(t)), .075-.405*C(R(t)), .19) for t in range(0, 121, 20)], .022, "Metal_Brass", 7)
for t in (0, 50, 105): a.box((.03, .16, .03), (.03+.315*S(R(t)), .075-.315*C(R(t)), .19), "Metal_Brass", .005, r=(0, 0, t))
a.collide_box((.88, .7, 1.1)); a.done()
# ---- bar_back_shelf
a = Asset("bar_back_shelf", "bar", size=(1.6, .45, 2.3), tris=2000)
W = "Wood_Walnut"
a.box((1.588, .43, .84), (0, .01, .46), W, .01); a.box((1.575, .38, .08), (0, .02, .04), W, 0, tone=.7)
a.box((1.6, .45, .05), (0, 0, .90), "Wood_Oak", .012, tone=1.05)
for i, m in enumerate(("Paint_Teal", "Fabric_Plum", "Paint_Teal")):
    x = (i-1)*.515; a.box((.47, .03, .66), (x, -.21, .48), m, .01); a.cyl(.02, .03, (x+.17, -.235, .52), "Paint_Mustard", 6, r=(90, 0, 0))
for s in (-1, 1): a.box((.06, .30, 1.36), (s*.763, .07, 1.60), W, .01)
a.box((1.5, .03, 1.34), (0, .20, 1.58), "Mirror", 0)
a.box((1.6, .36, .07), (0, .04, 2.265), "Wood_Oak", .015)
for z in (1.33, 1.74): a.box((1.5, .27, .035), (0, .07, z), "Wood_Oak", .006)
g = ["Glass_Amber", "Paint_Teal", "Fabric_Plum", "Paint_Mustard"]
rr = a.rng
def row(z, xs, hmin, hmax):
    for k, x in enumerate(xs):
        h = rr.uniform(hmin, hmax); m = g[int(x*7+z*5) % 4] if k % 3 else g[(k+int(z*10)) % 4]
        bottle(a, x, .05+rr.uniform(-.03, .03), z, rr.uniform(.038, .052), h, m, 6)
row(.925, [-.65, -.53, -.42, -.15, -.04, .07], .27, .34)
row(1.3475, [-.62, -.5, -.39, .02, .13, .25, .56], .24, .32)
row(1.7575, [-.28, -.17, -.05, .3, .41, .52, .64], .26, .36)
for x in (.42, .54, .66): a.cyl(.04, .10, (x, 0, .972), "Paint_Mustard", 8, top=.047, tone=1.1)      # clean cups
a.layer("neon"); a.box((1.44, .025, .025), (0, .165, 2.222), "Glow_Warm", 0); a.box((1.44, .02, .02), (0, .172, 1.712), "Glow_Warm", 0)
a.collide_box((1.6, .45, 2.3)); a.socket("light_1", (0, -.1, 2.1)); a.done()
# ---- bar_stool
a = Asset("bar_stool", "seating", size=(.4, .4, .78), tris=700)
for k in range(4):
    t = R(45+90*k); a.tube([(.18*S(t)*1.02, .18*C(t)*1.02, 0), (.11*S(t), .11*C(t), .70)], [.017, .015], "Metal_Iron", 6)
ring(a, .158, .012, .24, "Metal_Brass", 16, 5)
a.cyl(.185, .035, (0, 0, .695), "Wood_Oak", 18, bevel=.008)
a.lathe([(0, .705), (.185, .705), (.198, .735), (.185, .768), (.12, .78), (0, .78)], "Fabric_Plum", seg=18)
a.box((.36, .03, .03), (0, 0, .665), "Metal_Iron", 0, r=(0, 0, 45)); a.box((.36, .03, .027), (0, 0, .666), "Metal_Iron", 0, r=(0, 0, -45))
a.collide_box((.38, .38, .78)); a.socket("seat_1", (0, 0, .78)); a.done()
# ---- beer_taps
a = Asset("beer_taps", "bar", size=(.6, .22, .45), tris=600)
B = "Metal_Brass"
a.box((.56, .20, .025), (0, -.01, .0125), "Metal_Iron", .006)
for x in (-.2, .2): a.cyl(.026, .23, (x, .03, .13), B, 8); a.cyl(.042, .025, (x, .03, .033), B, 8)
a.cyl(.036, .58, (0, .03, .25), B, 8, r=(0, 90, 0), bevel=.008)
for x, m in ((-.19, "Paint_Teal"), (0, "Paint_Red"), (.19, "Paint_Mustard")):
    a.tube([(x, .02, .25), (x, -.075, .25), (x, -.09, .17)], .014, B, 6)
    a.cyl(.012, .06, (x, .03, .30), B, 6); a.box((.05, .035, .13), (x, .03, .385), m, .01, taper=1.25)
a.collide_box((.6, .22, .45)); a.done()
# ---- coffee_machine
a = Asset("coffee_machine", "bar", size=(.75, .5, .52), tris=1000)
Cu, St, I = "Metal_Copper", "Metal_Steel", "Metal_Iron"
for x in (-.32, .32):
    for y in (-.19, .19): a.cyl(.022, .05, (x, y, .025), I, 6)
a.box((.74, .50, .07), (0, 0, .07), St, .012); a.box((.60, .20, .012), (0, -.13, .108), I, 0)
a.box((.70, .24, .30), (0, .12, .24), Cu, .02, tone=.95)
side(a, [(-.24, .30), (.245, .30), (.245, .44), (-.18, .44), (-.24, .40)], .74, Cu, bevel=.012, tone=1.08)
a.box((.70, .40, .02), (0, .03, .445), St, 0)
for x in (-.17, .17):
    a.cyl(.045, .06, (x, -.14, .28), St, 10); a.cyl(.05, .03, (x, -.14, .245), I, 10)
    a.tube([(x, -.16, .245), (x+.02, -.245, .24)], .014, "Wood_Dark", 6)
    a.cyl(.026, .05, (x, -.14, .135), "Ceramic_White", 8, top=.036)
for x in (-.06, .06): a.cyl(.03, .02, (x, -.245, .37), "Paint_White", 10, r=(90, 0, 0))
for s in (-1, 1): a.tube([(s*.33, -.19, .33), (s*.345, -.22, .22), (s*.33, -.2, .15)], .01, St, 5)
for i in range(5): a.cyl(.032, .055, (-.26+i*.085, .02+.05*(i % 2), .48), "Ceramic_White", 7, top=.04)
a.cyl(.036, .06, (.24, .06, .48), Cu, 8, top=.03)
a.collide_box((.74, .5, .5)); a.done()
# ---- cash_register
a = Asset("cash_register", "shop", size=(.38, .4, .36), tris=700)
a.box((.38, .39, .09), (0, .005, .045), "Wood_Walnut", .01)
a.box((.32, .02, .055), (0, -.19, .047), "Wood_Oak", .005); a.cyl(.014, .02, (0, -.20, .047), B, 6, r=(90, 0, 0))
side(a, [(-.17, .085), (.18, .085), (.18, .27), (.05, .27), (-.17, .14)], .34, "Metal_Brass", bevel=.01, tone=.92)
for j in range(3):
    for i in range(5): a.cyl(.019, .03, (-.12+.06*i, -.125+j*.057, .175+j*.034), "Paint_White" if (i+j) % 4 else "Paint_Red", 6, r=(30, 0, 0))
a.box((.30, .10, .09), (0, .11, .31), "Metal_Brass", .015); a.box((.22, .012, .05), (0, .058, .312), "Paint_White", 0)
for x in (-.05, .03): a.box((.03, .01, .03), (x, .053, .312), "Paint_Black", 0)
a.tube([(.165, .05, .17), (.182, .05, .17), (.182, -.02, .25)], .009, "Metal_Iron", 5); a.cyl(.016, .03, (.178, -.025, .255), "Wood_Dark", 6)
a.collide_box((.38, .4, .36)); a.done()
# ---- cocktail_glasses
a = Asset("cocktail_glasses", "bar", size=(.4, .26, .2), tris=600)
G = "Glass_Clear"
def stem(x, y, h, r): a.lathe([(0, 0), (r, 0), (r*.9, .01), (.008, .018), (.008, h), (0, h)], G, (x, y, 0), 10)
stem(-.135, -.06, .10, .05); a.lathe([(0, .095), (.065, .165), (.06, .165), (0, .102)], G, (-.135, -.06, 0), 12); a.lathe([(0, .104), (.05, .153), (0, .153)], "Paint_Pink", (-.135, -.06, 0), 10)
a.blob((.03, .03, .03), (-.12, -.05, .16), "Paint_Red", sub=1, rough=0)
a.lathe([(0, 0), (.042, 0), (.046, .15), (.041, .15), (.038, .012), (0, .012)], G, (.01, .07, 0), 10); a.cyl(.0385, .11, (.01, .07, .066), "Paint_Orange", 10, top=.041)
a.tube([(.02, .07, .10), (.045, .08, .20)], .006, "Paint_Teal", 5); a.cyl(.026, .012, (-.03, .06, .15), "Paint_Mustard", 8, r=(90, 0, 20))
stem(.135, -.06, .07, .045); a.lathe([(0, .065), (.045, .085), (.062, .13), (.057, .13), (.04, .09), (0, .072)], G, (.135, -.06, 0), 12); a.lathe([(0, .074), (.038, .09), (.052, .118), (0, .118)], "Paint_Teal", (.135, -.06, 0), 10)
a.leaf((.14, -.06, .115), .07, .035, "Leaf_Green", az=60, tilt=60, segs=2)
a.collide_box((.4, .26, .2)); a.done()
# ---- bottle_group
a = Asset("bottle_group", "bar", size=(.42, .2, .34), tris=600)
bottle(a, -.165, .03, .004, .042, .30, "Glass_Green", 7, "Wood_Light", label="Paper")
bottle(a, -.06, .055, .004, .040, .335, "Glass_Amber", 8, "Metal_Brass")
bottle(a, -.055, -.055, .004, .048, .21, "Fabric_Plum", 7, "Wood_Light", label="Paper")
bottle(a, .055, .0, .004, .044, .29, "Glass_Amber", 8, "Wood_Light", label="Paper")
bottle(a, .158, .02, .004, .050, .25, "Glass_Green", 7, "Metal_Brass", tone=1.1)
a.collide_box((.42, .2, .3)); a.done()
# ---- tea_jars
a = Asset("tea_jars", "shop", size=(.6, .2, .26), tris=600)
a.box((.60, .19, .03), (0, 0, .015), "Wood_Walnut", .006)
for x, r, h, m in ((-.215, .068, .22, "Paint_Teal"), (-.065, .07, .17, "Paint_Mustard"), (.08, .066, .225, "Fabric_Plum"), (.22, .07, .185, "Paint_Sage")): jar(a, x, 0, .03, r, h, m, seg=10)
a.collide_box((.6, .2, .26)); a.done()
# ---- tea_set
a = Asset("tea_set", "kitchen", size=(.4, .3, .2), tris=700)
a.box((.36, .29, .018), (0, 0, .012), "Wood_Walnut", .005)
for s in (-1, 1): a.box((.35, .018, .03), (0, s*.138, .021), "Wood_Walnut", 0); a.box((.035, .30, .034), (s*.182, 0, .017), "Wood_Oak", .008)
a.lathe([(0, .018), (.05, .018), (.075, .06), (.07, .105), (.04, .135), (0, .14)], "Ceramic_Blue", (-.06, .035, 0), 12)
a.lathe([(0, .13), (.042, .132), (.03, .155), (.012, .16), (.018, .18), (0, .19)], "Ceramic_White", (-.06, .035, 0), 10)
a.tube([(.005, .035, .06), (.045, .035, .08), (.065, .035, .125)], [.018, .013, .010], "Ceramic_Blue", 6)
a.tube([(-.125, .035, .11), (-.165, .035, .11), (-.168, .035, .07), (-.13, .035, .05)], .009, "Metal_Brass", 5)
for x, y in ((.105, .055), (.06, -.075)):
    a.cyl(.05, .012, (x, y, .025), "Ceramic_White", 10, top=.055); a.cyl(.024, .045, (x, y, .05), "Ceramic_Blue", 10, top=.036); a.cyl(.030, .004, (x, y, .0735), "Paint_Orange", 8)
a.collide_box((.4, .3, .2)); a.done()
