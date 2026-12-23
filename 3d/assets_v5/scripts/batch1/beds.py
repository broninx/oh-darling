from b1 import *
# --- bed_double
a = Asset("bed_double", "beds", size=(1.75, 2.1, 1.05), tris=1600)
W = "Wood_Walnut"
for x in (-.82, .82): a.box((.08, .08, 1.05), (x, .99, .525), W, .01)
a.box((1.60, .045, .62), (0, .99, .66), W, .01, tone=1.05); a.box((1.70, .07, .06), (0, .99, .985), W, .01)
for x in (-.82, .82): a.box((.08, .08, .46), (x, -1.0, .23), W, .01)
a.box((1.60, .05, .22), (0, -1.0, .30), W, .01, tone=1.05)
for x in (-.83, .83): a.box((.045, 1.94, .2), (x, 0, .29), W, .01)
a.cushion((1.62, 1.86, .26), (0, .035, .41), "Fabric_Cream", puff=9, cuts=2, tone=1.02)
c = [(-.835, -.965), (.835, -.965), (.835, -.02), (.42, .36), (-.835, .36)]
poly(a, c, .36, .575, "Fabric_Olive", .03, tone=1.0)
poly(a, [(.83, -.03), (.41, .355), (.36, -.10)], .565, .605, "Fabric_Olive", .012, tone=1.18)   # corner folded back
a.box((1.24, .20, .035), (-.215, .25, .585), "Fabric_Cream", .012, tone=.97)
for s in (-1, 1): a.cushion((.66, .44, .2), (s*.39, .70, .60), "Fabric_Cream", puff=3, cuts=2, r=(16, 0, s*3), tone=1.06)
a.socket("seat_1", (.6, -.2, .58)); a.collide_box((1.72, 2.05, .58)); a.collide_box((1.72, .1, 1.05), (0, .99, .525)); a.done()
# --- padded
a = Asset("bed_double_padded", "beds", size=(1.8, 2.15, 1.25), tris=1800)
F = "Fabric_Rose"
a.box((1.80, .10, 1.10), (0, 1.02, .58), F, .03, tone=.92)
for i in range(5): a.cushion((.36, .16, .80), (-.70+i*.35, .955, .84), F, puff=5, cuts=2, tone=1.0+.03*(i % 2))
a.box((1.74, 2.02, .26), (0, -.045, .21), F, .03, tone=.95)
legs(a, .78, .92, .10, "Metal_Brass", .022, .026, 6)
a.cushion((1.66, 1.9, .24), (0, -.05, .42), "Fabric_Cream", puff=9, cuts=2)
cloth(a, 1.76, 1.42, .30, .575, 5, 5, "Fabric_Cream", loc=(0, -.33), wave=.02, tone=1.04)
cloth(a, 1.80, .5, .28, .612, 5, 2, "Fabric_Plum", loc=(0, -.66), wave=.012)
for s in (-1, 1):
    a.cushion((.64, .42, .2), (s*.40, .70, .64), "Fabric_Cream", puff=3, cuts=2, r=(28, 0, 0), tone=1.05)
    a.cushion((.44, .38, .17), (s*.33, .47, .67), F, puff=3, cuts=2, r=(32, 0, s*5), tone=1.08)
a.cushion((.38, .28, .16), (.03, .27, .67), "Fabric_Plum", puff=3, cuts=2, r=(34, 0, 4), tone=1.15)
a.collide_box((1.78, 2.1, .6)); a.collide_box((1.78, .15, 1.2), (0, 1.0, .6)); a.done()
# --- four poster
a = Asset("bed_four_poster", "beds", size=(1.9, 2.2, 2.1), tris=2000)
W = "Wood_Dark"
for x in (-.88, .88):
    for y in (-1.03, 1.03):
        a.box((.11, .11, .55), (x, y, .275), W, .012)
        a.lathe([(0, .54), (.05, .54), (.055, .60), (.034, .66), (.044, 1.2), (.034, 1.72), (.05, 1.78), (.05, 1.95), (0, 1.95)], W, (x, y, 0), seg=8)
        a.lathe([(0, 2.0), (.04, 2.0), (.045, 2.04), (.02, 2.09), (0, 2.1)], "Metal_Brass", (x, y, 0), seg=8)
for y in (-1.03, 1.03): a.box((1.86, .08, .08), (0, y, 1.97), W, .012)
for x in (-.88, .88): a.box((.07, 2.0, .07), (x, 0, 1.97), W, .012)
a.box((1.70, .06, .72), (0, 1.03, .78), W, .012, tone=1.1); a.box((1.40, .08, .40), (0, 1.03, .86), W, .012, tone=1.3)
a.box((1.70, .06, .26), (0, -1.03, .32), W, .012, tone=1.1)
for x in (-.88, .88): a.box((.06, 2.0, .24), (x, 0, .32), W, .012)
a.cushion((1.66, 1.90, .28), (0, .04, .48), "Fabric_Cream", puff=9, cuts=2)
cloth(a, 1.70, 1.475, .42, .655, 1, 1, "Fabric_Navy", loc=(0, -.243), wave=0, tone=1.12)
cloth(a, 1.705, .26, .43, .672, 1, 1, "Fabric_Cream", loc=(0, .39), wave=0, tone=1.0)
a.box((1.50, .03, .008), (0, -.75, .656), "Metal_Brass", 0)
for s in (-1, 1): a.cushion((.68, .42, .2), (s*.40, .76, .68), "Fabric_Cream", puff=3.4, cuts=2, r=(20, 0, 0), tone=1.06)
a.cushion((.50, .2, .18), (0, .53, .70), "Fabric_Navy", puff=4, cuts=2, tone=1.25)
a.collide_box((1.86, 2.16, .66)); a.collide_box((1.86, .1, 2.0), (0, 1.03, 1.0)); a.done()
# --- plain
a = Asset("bed_double_plain", "beds", size=(1.6, 2.05, .9), tris=1400)
W = "Wood_Light"
for x in (-.75, .75):
    a.box((.09, .09, .9), (x, .97, .45), W, .008, tone=.95); a.box((.09, .09, .48), (x, -.97, .24), W, .008, tone=.95)
    a.box((.05, 1.9, .16), (x, 0, .30), W, .008)
for i, z in enumerate((.56, .78)): a.box((1.46, .04, .15), (0, .97, z), W, .008, tone=1.05-.08*i, r=(0, .4-.8*i, 0))
a.box((1.46, .04, .18), (0, -.97, .32), W, .008, tone=1.03)
a.cushion((1.46, 1.80, .24), (0, .04, .40), "Fabric_Cream", puff=9, cuts=2, tone=.96)
def chk(i, j):
    i = min(max(i, 1), 9) % 2; j = min(max(j, 1), 8) % 2; return ["Fabric_Charcoal", "Fabric_Oxblood", "Fabric_Cream"][i+j]
cloth(a, 1.54, 1.36, .30, .55, 7, 6, matf=chk, loc=(.01, -.24), wave=.018, tone=1.0)
for s in (-1, 1): a.cushion((.58, .4, .18), (s*.34, .66, .56), "Fabric_Cream", puff=3, cuts=2, r=(14, 0, -s*4-2), tone=1.03)
a.collide_box((1.58, 2.0, .55)); a.collide_box((1.58, .1, .9), (0, .97, .45)); a.done()
