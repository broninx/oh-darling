from common import *
# ---- bakery_counter
a = Asset("bakery_counter", "shop", size=(2.0, .8, 1.3), tris=1300)
O, Wh = "Wood_Oak", "Paint_White"
a.box((1.96, .74, .50), (0, .01, .33), Wh, .012); a.box((1.90, .68, .10), (0, .02, .05), "Wood_Walnut", 0); a.box((2.0, .80, .05), (0, 0, .60), O, .012)
for i in range(4): a.box((.42, .02, .34), (-.72+i*.48, -.365, .33), "Paint_Sage", 0)
a.box((.02, .5, .34), (.982, .0, .33), "Paint_Sage", .006)
a.box((2.0, .22, .045), (0, .29, 1.2775), O, 0); a.box((2.0, .05, .045), (0, -.375, 1.2775), O, 0)          # top of the glass case: wood at the back, glass in front
for s in (-1, 1): a.box((.05, .56, .043), (s*.973, -.08, 1.277), O, 0)
for x in (-.97, .97):
    for y in (-.37, .37): a.box((.04, .04, .66), (x, y, .94), O, 0)
a.box((1.90, .012, .64), (0, -.375, .94), "Glass_Clear", 0)
for s in (-1, 1): a.box((.012, .70, .64), (s*.975, 0, .94), "Glass_Clear", 0)
a.box((1.93, .60, .02), (0, .06, .93), Wh, 0)
for i in range(5): loaf(a, -.70+i*.16, -.02, .625, .40, .13, .11, 90, [1, .9, 1.1, .95, 1.05][i], 0, lod=1)
for i in range(3): roll(a, .28+i*.21, -.20, .625, .07, .9+.08*(i % 3)); roll(a, .28+i*.21, .02, .625, .07, 1.05-.06*(i % 3))
for i in range(3): a.cyl(.085, .055, (-.70+i*.22, -.10, .965), "Bread", 9, top=.10); a.cyl(.085, .02, (-.70+i*.22, -.10, .99), "Paint_Red", 9, tone=[1, .7, 1.1][i])
for i in range(4): a.box((.12, .16, .07), (.10+i*.2, -.10, .972), ("Paper", "Bread")[i % 2], .01, tone=1.0)
a.collide_box((2.0, .8, 1.3)); a.socket("top_1", (0, 0, 1.3)); a.done()
# ---- bakery_wall_shelf
def basket(a, x, y, z, w, d, h, rx=0):
    a.box((w*.86, d*.84, h), (x, y, z+h/2-.004), "Wood_Light", 0, taper=1.14, r=(rx, 0, 0), tone=.95); a.box((w, d, .03), (x, y, z+h-.008), "Wood_Light", .006, r=(rx, 0, 0), tone=1.12)
a = Asset("bakery_wall_shelf", "shop", size=(2.0, .4, 2.1), tris=2400)
for s in (-1, 1): a.box((.05, .38, 2.06), (s*.965, .005, 1.03), O, .01)
a.box((1.912, .025, 2.0), (0, .18, 1.03), "Paint_Sage", 0); a.box((2.0, .40, .06), (0, 0, 2.07), O, .015); a.box((1.92, .37, .40), (0, .012, .22), O, 0, tone=.9)
for i in range(3): a.box((.58, .02, .30), (-.62+i*.62, -.178, .22), "Wood_Walnut", 0); a.cyl(.016, .03, (-.62+i*.62, -.192, .28), "Metal_Brass", 6, r=(90, 0, 0))
for z in (.80, 1.22, 1.64): a.box((1.9, .35, .035), (0, .005, z), O, 0, tone=1.05)
for i in range(3): basket(a, -.62+i*.62, 0, .42, .54, .34, .13)
for i in range(3):
    for k in range(3 if i != 1 else 4):
        if i == 1: a.tube([(-.13+k*.065, .02, .50), (-.15+k*.07, .0, .76)], [.032, .026], "Bread", 6, tone=.9+.07*(k % 3))      # baguettes
        else: loaf(a, -.62+i*.62-.15+k*.15, 0, .52, .27, .15, .13, 90, .92+.08*k, 0, lod=1)
for i, x in enumerate((-.72, -.38, -.06)): loaf(a, x, -.01, .8175, .30, .22, .16, [0, 6, -5][i], [1, .88, 1.08][i], 3, lod=1)
basket(a, .55, 0, .8175, .56, .32, .12)
for k in range(8): roll(a, .37+.12*(k % 4), -.07+.14*(k//4), .925, .062, .9+.06*(k % 4))
basket(a, -.60, 0, 1.2375, .56, .32, .12)
for k in range(4): loaf(a, -.78+.12*k, 0, 1.335, .26, .115, .10, 90, 1.1-.06*k, 0, lod=1)
for i, x in enumerate((.02, .34, .68)): a.cyl(.135, .10, (x, 0, 1.284), "Bread", 10, bevel=.03, tone=[.95, 1.1, .88][i]); a.box((.20, .02, .01), (x, 0, 1.334), "Paper", 0, r=(0, 0, 40)); a.box((.20, .02, .013), (x, 0, 1.334), "Paper", 0, r=(0, 0, -50))
for i, x in enumerate((-.75, -.50, .52)): jar(a, x, 0, 1.6575, .085, .24, ("Paper", "Bread", "Paper")[i], label=None, seg=7)
loaf(a, -.08, 0, 1.6575, .34, .20, .16, 4, 1.05, 3, lod=1); loaf(a, .80, 0, 1.6575, .24, .20, .15, 0, .9, 0, lod=1)
a.collide_box((2.0, .4, 2.1)); a.done()
# ---- bakery_oven
a = Asset("bakery_oven", "kitchen", size=(1.5, 1.1, 1.9), tris=1400)
Bk, I = "Brick_Red", "Paint_Black"
a.box((1.46, 1.02, 1.31), (0, .04, .67), Bk, .025); a.box((1.5, 1.07, .10), (0, .005, .05), "Stone_Light", .015, tone=.75); a.box((1.5, 1.08, .08), (0, .01, 1.35), "Stone_Light", .02)
a.box((.80, .62, .44), (0, .16, 1.60), Bk, .025, taper=.72, tone=1.05); a.box((.50, .40, .10), (0, .16, 1.85), "Stone_Light", .02)
arch = lambda r, zb, zs, n=8: [(-r, zb), (r, zb)]+[(r*C(PI*i/n), zs+r*S(PI*i/n)) for i in range(n+1)]
a.prism(arch(.36, .70, .86), .02, "Paint_Black", (0, -.475, 0))
for i in range(9):
    t = R(i*22.5); a.box((.10, .10, .16), (.42*C(t), -.485-.004*(i % 2), .86+.42*S(t)), "Brick_Ochre", .012, r=(0, 90-i*22.5, 0), tone=[.95, 1.1][i % 2])
for s in (-1, 1): a.box((.10, .10, .17), (s*.42, -.481, .765), "Brick_Ochre", .012)
a.box((1.0, .16, .06), (0, -.468, .665), "Stone_Light", .012)
a.prism(arch(.24, .14, .30, 6), .03, "Paint_Black", (-.30, -.47, 0))                                                # wood store
for q, (x, z) in enumerate(((-.40, .20), (-.28, .20), (-.18, .20), (-.34, .30), (-.22, .31))): a.cyl(.055, .10+.005*q, (x, -.49, z), "Bark", 7, r=(90, 0, 0)); a.cyl(.042, .02, (x, -.546-.0015*q, z), "Wood_Light", 7, r=(90, 0, 0))
a.box((.42, .03, .30), (.38, -.475, .32), I, .012); a.tube([(.25, -.48, .36), (.25, -.515, .36), (.25, -.515, .26), (.25, -.48, .26)], .012, "Wood_Light", 5)
rr = random.Random(2)
for i in range(9):                                                   # loose bricks
    if i < 5: a.box((.20, .02, .065), (rr.choice((-.6, .6))+rr.uniform(-.02, .02), -.479, .20+i*.23), Bk, 0, tone=rr.choice((.8, 1.2)))
    else: a.box((.02, .20, .065), (.735, rr.uniform(-.35, .4), .22+(i-5)*.28), Bk, 0, tone=rr.choice((.8, 1.2)))
a.layer("fire"); a.box((.52, .026, .04), (0, -.488, .715), "Glow_Warm", 0)
for x, h, w in ((-.14, .20, .16), (.0, .30, .20), (.14, .22, .16)): a.prism([(x-w/2, .71+x*.02), (x+w/2, .71+x*.02), (x+w*.42, .71+h*.4), (x+.01, .71+h), (x-w*.45, .71+h*.45)], .016+.006*(x == 0), "Neon_Amber" if x else "Glow_Warm", (0, -.488, 0))
a.collide_box((1.5, 1.1, 1.4)); a.socket("light_1", (0, -.6, .9)); a.done()
# ---- dough_table
a = Asset("dough_table", "kitchen", size=(1.6, .8, .9), tris=900)
a.box((1.6, .80, .06), (0, 0, .80), O, .014, tone=1.08); a.box((1.44, .64, .10), (0, 0, .73), "Wood_Walnut", .008); a.box((1.44, .60, .035), (0, 0, .22), "Wood_Walnut", .006)
for x in (-.70, .70):
    for y in (-.31, .31): a.box((.075, .075, .77), (x, y, .385), "Wood_Walnut", .01)
flat(a, [(-.42, -.20), (-.10, -.30), (.25, -.24), (.40, -.02), (.22, .20), (-.15, .22), (-.45, .08)], .008, (0, 0, .832), "Paint_White", tone=1.1)   # flour
a.lathe([(0, 0), (.15, 0), (.19, .025), (.15, .06), (.06, .075), (0, .075)], "Paper", (-.12, -.04, .832), 12); a.blob((.17, .15, .10), (.45, .20, .87), "Paper", sub=1, rough=.08)
a.cyl(.032, .36, (.14, -.10, .865), "Wood_Light", 8, r=(0, 90, 62))
a.tube([(.14-.25*C(R(62)), -.10-.25*S(R(62)), .865), (.14+.25*C(R(62)), -.10+.25*S(R(62)), .865)], .013, "Wood_Walnut", 6)
a.lathe([(0, .826), (.09, .826), (.15, .90), (.14, .90), (.08, .845), (0, .845)], "Ceramic_Blue", (-.58, .16, 0), 12); a.cyl(.105, .02, (-.58, .16, .868), "Paint_White", 10, top=.122)
a.lathe([(0, 0), (.13, 0), (.19, .13), (.18, .13), (0, .10)], "Metal_Copper", (-.35, 0, .234), 12); a.cushion((.40, .30, .22), (.28, 0, .34), "Paper", puff=4, cuts=2, r=(0, 0, 8))
a.collide_box((1.6, .8, .85)); a.done()
# ---- flour_sacks
a = Asset("flour_sacks", "shop", size=(.9, .6, .7), tris=600)
def sack(x, y, w, d, h, rz, tone, tie=True):
    old = a.xf; a.xf = Matrix.Translation((x, y, 0)) @ rot(z=rz)
    a.cushion((w, d, h+.03), (0, 0, h/2-.0), "Fabric_Cream", puff=3.0, cuts=2, tone=tone)
    if tie: a.lathe([(0, h-.05), (.07, h-.05), (.035, h), (.075, h+.07), (0, h+.05)], "Fabric_Cream", (0, 0, 0), 7, tone=tone*1.05); a.cyl(.043, .02, (0, 0, h), "Leather_Brown", 7)
    a.box((w*.42, .012, h*.26), (0, -d*.488, h*.45), "Paint_Red", 0)
    a.xf = old
sack(-.21, .07, .44, .36, .62, 8, 1.0); sack(.23, .10, .42, .36, .55, -10, .93)
a.xf = Matrix.Translation((.06, -.13, .0)); a.cushion((.44, .34, .32), (0, 0, .15), "Fabric_Cream", puff=3.0, cuts=2, r=(0, 0, 5), tone=1.05); a.lathe([(0, .26), (.13, .26), (.155, .34), (.135, .345), (.11, .31), (0, .335)], "Fabric_Cream", (0, .0, 0), 9, tone=.95); a.cyl(.12, .03, (0, 0, .32), "Paint_White", 9, top=.09, tone=1.1)
a.at(); a.collide_box((.88, .56, .6)); a.done()
# ---- bread_basket
a = Asset("bread_basket", "shop", size=(.5, .36, .3), tris=900)
a.box((.42, .29, .15), (0, 0, .075), "Wood_Light", .012, taper=1.12, tone=.9)
for z, k in ((.03, 0), (.075, .02), (.12, .04)): a.box((.435+k, .305+k*.7, .022), (0, 0, z), "Wood_Light", .006, tone=1.12)
a.box((.50, .36, .03), (0, 0, .155), "Wood_Walnut", .01); a.box((.43, .29, .02), (0, 0, .165), "Fabric_Cream", 0); a.box((.20, .012, .10), (.06, -.176, .125), "Fabric_Cream", 0, r=(-6, 0, 8))
loaf(a, -.12, .0, .165, .27, .14, .13, 82, .95); loaf(a, .03, .0, .165, .28, .14, .135, 96, 1.1); loaf(a, .16, .01, .165, .26, .13, .12, 88, .88)
a.collide_box((.5, .36, .3)); a.done()
# ---- bread_loaves
a = Asset("bread_loaves", "shop", size=(.55, .35, .16), tris=700)
a.box((.54, .33, .022), (0, 0, .011), "Wood_Walnut", .006); loaf(a, -.09, .07, .02, .34, .15, .13, 5, 1.05); a.cyl(.095, .10, (.165, .06, .066), "Bread", 12, bevel=.03, tone=.9); a.box((.14, .018, .012), (.165, .06, .116), "Paper", 0, r=(0, 0, 40)); a.box((.14, .018, .015), (.165, .06, .116), "Paper", 0, r=(0, 0, -50))
loaf(a, .0, -.095, .02, .46, .10, .09, -3, 1.0, 4)
a.collide_box((.54, .34, .15)); a.done()
# ---- cake_stand
a = Asset("cake_stand", "shop", size=(.3, .3, .36), tris=600)
a.lathe([(0, 0), (.075, 0), (.07, .012), (.018, .035), (.018, .085), (.05, .10), (.148, .108), (.15, .12), (0, .12)], "Ceramic_White", seg=16)
a.cyl(.09, .05, (0, 0, .143), "Bread", 14, top=.108); a.cyl(.092, .02, (0, 0, .163), "Paint_Red", 14)
for q in (0, 60, 120): a.box((.20, .018, .012), (0, 0, .175), "Bread", 0, r=(0, 0, q+10), tone=1.15+q*.0005)
a.lathe([(.128, .118), (.128, .24), (.105, .29), (.05, .318), (0, .325), (0, .318), (.047, .311), (.10, .284), (.122, .238), (.122, .118), (.128, .118)][:-1], "Glass_Clear", seg=12)
a.lathe([(0, .315), (.008, .32), (.02, .34), (.012, .355), (0, .36)], "Metal_Brass", seg=8)
a.collide_box((.3, .3, .36)); a.done()
# ---- baker_rack
a = Asset("baker_rack", "shop", size=(.7, .55, 1.7), tris=1300)
Z = "Metal_Zinc"
for x in (-.32, .32):
    for y in (-.24, .24): a.box((.03, .03, 1.58), (x, y, .86), Z, 0); a.cyl(.04, .036, (x, y, .04), "Rubber", 6, r=(0, 90, 0)); a.box((.02, .02, .06), (x, y, .07), Z, 0)
    a.box((.034, .52, .034), (x, 0, 1.66), Z, 0); a.box((.026, .52, .03), (x, 0, .13), Z, 0)
a.box((.66, .034, .038), (0, .24, 1.664), Z, 0); a.box((.66, .034, .038), (0, -.24, 1.664), Z, 0)
for i, z in enumerate((.30, .56, .82, 1.08, 1.34)):
    for x in (-.31, .31): a.box((.022, .50, .022), (x, 0, z-.016), Z, 0)
    a.box((.60, .50, .02), (0, -.01-.03*(i == 2), z), "Metal_Iron", 0, tone=1.3)
    for k in range(5 if i % 2 == 0 else 4):
        y = -.13-.03*(i == 2)
        if i == 4: a.cyl(.05, .045, (-.22+k*.11, y, z+.03), "Bread", 7, top=.06, tone=.92+.06*(k % 3)); a.box((.066, .066, .012), (-.22+k*.11, y, z+.053), "Paint_Red", 0, r=(0, 0, 45))
        elif i % 2 == 0: roll(a, -.23+k*.115, y, z+.01, .055, .88+.08*(k % 3))
        else: a.cushion((.11, .24, .09), (-.21+k*.14, y+.02, z+.05), "Bread", puff=2.6, cuts=1, tone=.9+.08*(k % 3))
a.collide_box((.7, .55, 1.7)); a.done()
# ---- mixer_floor
a = Asset("mixer_floor", "kitchen", size=(.55, .75, 1.25), tris=1000)
E_ = "Paint_Sage"
a.box((.54, .74, .07), (0, 0, .035), E_, .02, tone=.8); a.box((.28, .22, .95), (0, .245, .52), E_, .035, seg=2); a.box((.30, .66, .26), (0, .03, 1.10), E_, .06, seg=2, tone=1.06)
a.cyl(.09, .06, (0, -.12, .955), "Metal_Steel", 12); a.tube([(0, -.12, .94), (0, -.12, .80), (.05, -.12, .74), (.06, -.12, .66), (-.03, -.12, .62)], .017, "Metal_Steel", 6)
a.lathe([(0, .30), (.12, .30), (.19, .40), (.215, .68), (.23, .69), (.215, .70), (.20, .69), (.17, .42), (0, .36)], "Metal_Steel", (0, -.12, 0), 16); a.cyl(.19, .06, (0, -.12, .55), "Paper", 12, top=.196)
for s in (-1, 1): a.tube([(s*.10, .16, .52), (s*.235, .10, .52), (s*.235, -.12, .52)], .018, E_, 6, tone=.85)
a.cyl(.10, .06, (0, -.12, .28), E_, 10, tone=.8); a.box((.10, .40, .06), (0, .04, .27), E_, 0, tone=.8)
a.box((.012, .14, .20), (.142, .25, .78), "Paint_White", 0)
for z, m in ((.83, "Paint_Red"), (.78, "Paint_Green"), (.73, "Paint_Black")): a.cyl(.018, .016, (.150, .25, z), m, 6, r=(0, 90, 0))
a.tube([(.14, .16, 1.08), (.225, .16, 1.10), (.24, .10, 1.18)], .012, "Metal_Steel", 5); a.cyl(.025, .03, (.24, .095, 1.185), "Paint_Black", 8)
a.box((.31, .012, .05), (0, -.298, 1.10), "Metal_Brass", 0)
a.collide_box((.5, .74, 1.2)); a.done()
