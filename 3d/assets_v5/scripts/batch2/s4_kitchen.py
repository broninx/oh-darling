from common import *
SG, WH, B, O = "Paint_Sage", "Paint_White", "Metal_Brass", "Wood_Oak"
def door(a, x, z, w, h, y, knob=None, bar=False, mat=SG, tone=1.03):
    """Shaker door in front of the plane y (front to -Y)."""
    a.box((w-.012, .018, h-.012), (x, y-.006, z), mat, 0, tone=tone-.07); f = .055
    for s in S2:
        a.box((f, .016, h-.002), (x+s*(w/2-f/2-.0005), y-.018, z), mat, .003, tone=tone); a.box((w-2*f+.006, .013, f), (x, y-.017, z+s*(h/2-f/2-.002)), mat, 0, tone=tone)
    if bar: a.box((.12, .02, .018), (x, y-.034, z), B, 0)
    elif knob: a.lathe([(0, 0), (.009, 0), (.018, .018), (.012, .028), (0, .03)], B, (x+knob[0], y-.022, z+knob[1]), seg=8, r=(90, 0, 0))
def cab(a, w, doors=1, drawer=True, top=True, x=0, body=True):
    a.box((w-.02, .50, .11), (x, .03, .055), "Wood_Dark", 0)
    if body: a.box((w-.006, .57, .765), (x, .023, .4825), SG, 0, tone=.93)
    if top: a.box((w, .62, .04), (x, 0, .88), O, .006, tone=1.08)
    dh = .60 if drawer else .73; dw = (w-.03)/doors
    for i in range(doors):
        s = 1 if doors == 1 or i == 0 else -1; cx = x-(w-.03)/2+dw*(i+.5)
        door(a, cx, .12+dh/2, dw-.012, dh, -.262, knob=(s*(dw/2-.034), dh/2-.09))
    if drawer:
        a.box((w-.042, .022, .115), (x, -.271, .79), SG, .004, tone=1.05); a.box((.13, .02, .018), (x, -.289, .79), B, 0)
a = Asset("kitchen_counter", "kitchen", size=(.6, .62, .9), tris=500)
cab(a, .6); a.socket("top_1", (0, 0, .9)); a.collide_box((.6, .62, .9)); a.done()

a = Asset("kitchen_counter_corner", "kitchen", size=(.95, .95, .9), tris=500)
def L(o, b=0): return [(-.475+b, -.475+b), (.145-o, -.475+b), (.145-o, -.145+o), (.475-b, -.145+o), (.475-b, .475-b), (-.475+b, .475-b)]
plan(a, L(.09, .012), .11, "Wood_Dark", .055); plan(a, L(.048, .003), .765, SG, .4825, tone=.93); plan(a, L(0), .04, O, .88, bevel=.006, tone=1.08)
door(a, .283, .487, .33, .70, -.097, knob=(-.13, .26))
a.at((.097, -.312, 0), rz=90); door(a, .0, .485, .29, .70, 0, knob=(.11, .26)); a.at()
a.socket("top_1", (-.15, .15, .9)); a.collide_box((.95, .62, .9), (0, .165, .45)); a.collide_box((.62, .95, .9), (-.165, 0, .45)); a.done()

a = Asset("kitchen_sink", "kitchen", size=(.8, .62, 1.15), tris=900)
cab(a, .8, doors=2, drawer=False, top=False, body=False)
a.solid([(-.397, -.262, .10, .397, .308, .865)], [(-.25, -.3, .675, .25, .12, 1)], lambda n, c: SG)
a.solid([(-.4, -.31, .86, .4, .31, .9)], [(-.27, -.32, .8, .27, .13, 1)], lambda n, c: O)
a.solid([(-.274, -.322, .66, .274, .134, .912)], [(-.244, -.292, .69, .244, .104, 1)], lambda n, c: "Ceramic_White")
a.cyl(.026, .012, (0, -.09, .694), "Metal_Steel", seg=8)
a.cyl(.03, .03, (0, .20, .91), B, seg=10)
a.tube([(0, .20, .90), (0, .20, 1.08), (0, .175, 1.125), (0, .11, 1.138), (0, .05, 1.11), (0, .04, 1.05)], .013, B, seg=7)
for s in S2: a.cyl(.018, .06, (s*.10, .20, .925), B, seg=8); a.box((.07, .018, .018), (s*.11, .20, .96), B, .003)
a.socket("top_1", (.33, 0, .9)); a.collide_box((.8, .62, .9)); a.done()

a = Asset("kitchen_stove", "kitchen", size=(.6, .64, .92), tris=900); I = "Metal_Iron"
a.box((.56, .52, .10), (0, .03, .05), I, 0); a.box((.594, .575, .80), (0, .0325, .48), WH, .008)
a.box((.6, .60, .03), (0, .02, .885), I, .006)
a.box((.555, .03, .46), (0, -.262, .47), WH, .008, tone=1.05); a.box((.38, .012, .22), (0, -.276, .45), "Glass_Dark", 0)
a.box((.42, .024, .024), (0, -.308, .655), "Metal_Steel", .004)
for s in S2: a.box((.022, .04, .02), (s*.18, -.29, .655), "Metal_Steel", 0)
a.box((.555, .03, .11), (0, -.262, .165), WH, .006, tone=1.02); a.box((.16, .016, .018), (0, -.281, .175), "Metal_Steel", 0)
for i in range(5): a.cyl(.022, .035, (-.2+.1*i, -.265, .775), "Paint_Red" if i == 4 else I, seg=8, top=.018, r=(90, 0, 0))
for x in S2:
    for y in S2:
        r = .075 if x*y > 0 else .06
        a.cyl(r*.62, .014, (x*.145, .02+y*.14, .904), "Metal_Zinc", seg=10)
        a.box((.19, .014, .014), (x*.145, .02+y*.14, .913), I, 0); a.box((.014, .19, .0134), (x*.145, .02+y*.14, .9125), I, 0)
a.socket("top_1", (-.145, -.12, .92)); a.collide_box((.6, .62, .92)); a.done()

a = Asset("wall_kitchen_cabinet", "kitchen", size=(.8, .34, .7), tris=400, ground=False)
a.box((.79, .304, .672), (0, -.155, -.004), SG, 0, tone=.93); a.box((.8, .336, .026), (0, -.168, .337), O, .005, tone=1.05)
for s in S2: door(a, s*.197, -.008, .384, .65, -.306, knob=(-s*.155, -.24))
a.collide_box((.8, .34, .7), (0, -.17, 0)); a.done()

a = Asset("fridge", "kitchen", size=(.72, .7, 1.8), tris=700); C = "Paint_Blue"
for x in S2:
    for y in S2: a.box((.06, .06, .07), (x*.27, y*.2+.04, .035), "Metal_Iron", 0)
a.box((.72, .56, 1.74), (0, .07, .93), C, bevel=.065, seg=2, tone=.96)
a.layer("door"); a.box((.71, .13, 1.52), (0, -.27, 1.03), C, bevel=.055, seg=2, tone=1.04)
a.box((.036, .03, .26), (-.27, -.352, 1.06), "Metal_Steel", .008)
for s in S2: a.box((.03, .04, .03), (-.27, -.334, 1.06+s*.10), "Metal_Steel", 0)
a.box((.20, .018, .04), (.10, -.338, 1.56), "Metal_Steel", .004)
a.layer(); a.box((.60, .03, .10), (0, -.215, .19), "Metal_Steel", .006)
a.collide_box((.72, .68, 1.8)); a.done()

a = Asset("kettle", "kitchen", size=(.24, .17, .24), tris=400); C = "Paint_Red"
a.lathe([(0, 0), (.075, 0), (.084, .015), (.082, .06), (.06, .115), (.04, .13), (0, .13)], C, (.012, 0, 0), seg=14)
a.lathe([(0, .125), (.042, .128), (.03, .143), (0, .147)], C, (.012, 0, 0), seg=10, tone=1.1); a.lathe([(0, .14), (.013, .148), (.012, .168), (0, .172)], "Wood_Walnut", (.012, 0, 0), seg=6)
a.tube([(-.05, 0, .055), (-.085, 0, .085), (-.115, 0, .135)], [.02, .015, .011], C, seg=7)
a.tube([(-.045, 0, .10), (-.045, 0, .18), (-.02, 0, .222), (.045, 0, .222), (.072, 0, .18), (.072, 0, .09)], .0095, "Metal_Iron", seg=5); a.box((.075, .028, .026), (.012, 0, .224), "Wood_Walnut", .005)
a.collide_box((.2, .16, .22)); a.done()

a = Asset("dish_rack", "kitchen", size=(.42, .3, .22), tris=700)
a.box((.42, .30, .018), (0, 0, .009), "Metal_Zinc", .004)
for z, k in ((.035, 0), (.09, .006)):
    for s in S2: a.box((.396, .013, .013), (0, s*(.133+k), z), "Wood_Oak", 0); a.box((.013, .262, .010), (s*(.193+k*.3), 0, z-.0005), "Wood_Oak", 0)
for x in S2:
    for y in S2: a.box((.022, .024, .10), (x*.196, y*.136, .055), "Wood_Oak", 0)
for i in range(3): a.lathe([(0, 0), (.065, 0), (.10, .016), (.10, .024), (.062, .010), (0, .010)], "Ceramic_White" if i != 1 else "Ceramic_Blue", (-.145+.075*i, 0, .128), seg=14, r=(0, 78, 0))
for i in range(4): a.box((.010, .275, .010), (-.1065+.075*i, 0, .0375+.0015*(i%2)), "Wood_Oak", 0)
a.lathe([(0, .09), (.032, .09), (.042, .02), (.042, 0), (.034, 0), (.026, .078), (0, .078)], "Paint_Mustard", (.135, -.05, .026), seg=10)
a.box((.03, .012, .045), (.178, -.05, .07), "Paint_Mustard", 0)
a.collide_box((.42, .3, .2)); a.done()

a = Asset("pots_set", "kitchen", size=(.55, .3, .28), tris=600); C = "Paint_Teal"
def lid(r, z, x, y, m): a.lathe([(0, z-.01), (r+.003, z-.006), (r+.003, z+.004), (r*.5, z+.02), (0, z+.024)], m, (x, y, 0), seg=12); a.lathe([(0, z+.015), (.012, z+.02), (.02, z+.045), (0, z+.052)], "Wood_Oak", (x, y, 0), seg=6)
a.lathe([(0, 0), (.115, 0), (.125, .015), (.125, .218), (0, .218)], C, (-.115, .022, 0), seg=12); lid(.125, .222, -.115, .022, C)
for s in S2: a.box((.04, .08, .022), (-.115+s*.133, .022, .175), C, 0, tone=.9)
a.lathe([(0, 0), (.080, 0), (.086, .012), (.086, .10), (0, .10)], "Metal_Copper", (.105, .064, 0), seg=12); lid(.086, .104, .105, .064, "Metal_Copper")
a.box((.10, .026, .018), (.225, .064, .08), "Wood_Oak", 0)
a.lathe([(0, 0), (.065, 0), (.088, .038), (.083, .038), (.062, .008), (0, .008)], "Metal_Iron", (.075, -.068, .0025), seg=12); a.box((.13, .024, .016), (.21, -.068, .0355), "Metal_Iron", 0)
a.collide_box((.5, .28, .24)); a.done()

a = Asset("mug", "kitchen", size=(.12, .09, .1), tris=250); C = "Ceramic_Blue"
a.lathe([(0, 0), (.036, 0), (.042, .008), (.044, .1), (.037, .1), (.035, .082), (0, .082)], C, (-.013, 0, 0), seg=12); a.lathe([(0, .08), (.036, .0845), (0, .0855)], "Leather_Brown", (-.013, 0, 0), seg=8)
a.tube([(.024, 0, .078), (.048, 0, .078), (.053, 0, .05), (.044, 0, .026), (.022, 0, .024)], .0075, C, seg=5)
a.done()

a = Asset("plate_meal", "kitchen", size=(.26, .26, .05), tris=350)
a.lathe([(0, 0), (.075, 0), (.13, .016), (.13, .022), (.085, .012), (0, .010)], "Ceramic_White", seg=18)
a.cushion((.105, .075, .04), (-.03, -.03, .027), "Bread", puff=3, cuts=1, r=(0, 0, 20))
for i, (x, y) in enumerate(((.045, -.035), (.062, .0), (.035, -.005))): a.box((.034, .022, .02), (x, y, .02), "Paint_Orange", .004, r=(0, 0, 40*i))
a.blob((.085, .06, .035), (-.005, .05, .022), "Leaf_Green", sub=1)
a.done()

a = Asset("watering_can", "decor", size=(.36, .16, .26), tris=450); C = "Metal_Zinc"
a.lathe([(0, 0), (.075, 0), (.08, .01), (.07, .15), (.06, .165), (.05, .165), (.055, .145), (0, .14)], C, (.045, 0, 0), seg=14)
a.tube([(-.015, 0, .035), (-.09, 0, .10), (-.15, 0, .19)], [.02, .014, .011], C, seg=6)
a.lathe([(0, 0), (.012, 0), (.03, .028), (0, .034)], "Metal_Brass", (-.143, 0, .182), seg=8, r=(0, -42, 0))
a.tube([(.0, 0, .155), (.0, 0, .215), (.045, 0, .25), (.11, 0, .235), (.165, 0, .16), (.155, 0, .09), (.105, 0, .05)], .0095, C, seg=5)
a.box((.105, .018, .014), (-.04, 0, .135), C, 0, r=(0, 8, 0))
a.collide_box((.3, .15, .24)); a.done()
