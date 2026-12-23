from common import *
L_, Wh, T = "Paint_Lavender", "Paint_White", "Wood_Light"
# ---- lavender_counter
a = Asset("lavender_counter", "shop", size=(1.8, .7, 1.0), tris=1000)
a.box((1.72, .60, .80), (0, .02, .46), Wh, .012); a.box((1.66, .54, .08), (0, .03, .04), L_, 0, tone=.8); a.box((1.8, .70, .05), (0, 0, .88), T, .014)
for i in range(3): a.box((.50, .02, .60), (-.56+i*.56, -.284, .47), L_, .008); [a.prism(petal(.12, .07, q, .0), .014, Wh, (-.56+i*.56, -.296-.0015*j, .44)) for j, q in enumerate((-45, 45, 0))]
a.box((.02, .48, .60), (.862, .02, .47), L_, .008)
a.cyl(.046, .50, (-.52, .14, .955), "Paper", 10, r=(0, 90, 0)); a.cyl(.012, .60, (-.52, .14, .955), "Metal_Zinc", 6, r=(0, 90, 0))
for s in (-1, 1): a.box((.02, .07, .09), (-.52+s*.285, .14, .945), T, .004)
a.box((.46, .36, .006), (-.52, -.08, .907), "Paper", 0, r=(0, 0, 0)); a.box((.45, .012, .055), (-.52, .10, .925), "Paper", 0)
for k, m in enumerate((L_, "Metal_Zinc")): a.cyl(.045, .035, (.02+k*.12, .16-.03*k, .92), m if k == 0 else "Fabric_Rose", 10); a.cyl(.055, .008, (.02+k*.12, .16-.03*k, .938), Wh, 10); a.cyl(.055, .008, (.02+k*.12, .16-.03*k, .909), Wh, 10)
a.box((.16, .11, .05), (-.50, -.10, .932), L_, .006, r=(0, 0, 12)); a.box((.165, .02, .054), (-.50, -.10, .9355), Wh, 0, r=(0, 0, 12))        # half-packed soap
a.collide_box((1.8, .7, .9)); a.socket("top_1", (.5, 0, .905)); a.done()
# ---- lavender_shelf
a = Asset("lavender_shelf", "shop", size=(1.6, .4, 2.0), tris=2200)
for s in (-1, 1): a.box((.05, .38, 1.95), (s*.765, .005, .975), Wh, .01)
a.box((1.512, .025, 1.9), (0, .18, .98), "Plaster_Lavender", 0); a.box((1.6, .40, .06), (0, 0, 1.97), T, .014); a.box((1.52, .37, .38), (0, .012, .21), Wh, .008)
for i in range(2): a.box((.70, .02, .29), (-.36+i*.72, -.178, .21), L_, .006); a.cyl(.018, .03, (-.36+i*.72, -.192, .21), T, 6, r=(90, 0, 0))
for z in (.40, .80, 1.19, 1.57): a.box((1.5, .35, .035), (0, .005, z), T, 0, tone=1.04)
S0, S1, S2, S3 = .4175, .8175, 1.2075, 1.5875
for i in range(6):                                                   # large boxes
    a.box((.18, .22, .20), (-.60+i*.24, -.01, S0+.098), (Wh, L_)[i % 2], .006); a.box((.186, .226, .03), (-.60+i*.24, -.01, S0+.12), (L_, Wh)[i % 2], 0)
for i in range(9):                                                   # soaps, 3 high
    for j in range(3): a.box((.115, .17, .055), (-.62+i*.155, -.04, S1+.0255+.0555*j), ("Paint_Lavender", "Paper", "Fabric_Rose")[(i//3)], 0, tone=[1, .9, 1.1][j])
for i in range(9): bottle(a, -.62+i*.155, -.03, S2, .043, .22, ("Glass_Amber", "Paint_Lavender", "Paint_Sage")[i//3], 6, "Wood_Light")
for i in range(8):                                                   # candles
    if i == 5: continue
    a.cyl(.05, .10+.04*(i % 2), (-.61+i*.174, -.03, S3+.046+.02*(i % 2)), (Wh, L_)[i % 2], 8); a.box((.012, .012, .03), (-.61+i*.174, -.03, S3+.105+.04*(i % 2)), "Wood_Light", 0)
a.collide_box((1.6, .4, 2.0)); a.done()
# ---- lavender_table_display
a = Asset("lavender_table_display", "shop", size=(1.2, 1.2, 1.1), tris=1800)
a.lathe([(0, .02), (.30, .02), (.28, .06), (.09, .10), (.07, .40), (.12, .60), (0, .62)], Wh, seg=10); a.cyl(.60, .05, (0, 0, .625), T, 24, bevel=.012)
a.cyl(.29, .02, (0, 0, .013), Wh, 14)
a.cyl(.07, .15, (0, 0, .72), Wh, 10); a.cyl(.36, .025, (0, 0, .79), Wh, 20); a.cyl(.05, .12, (0, 0, .86), Wh, 8); a.cyl(.20, .025, (0, 0, .92), Wh, 16)
for k in range(14):
    t = 2*PI*k/14; x, y = .485*C(t), .485*S(t)
    if k % 2: a.box((.12, .085, .055), (x, y, .673), L_, 0, r=(0, 0, math.degrees(t)+90)); a.box((.125, .02, .06), (x, y, .673), Wh, 0, r=(0, 0, math.degrees(t)+90))
    else: a.cyl(.045, .10, (x, y, .696), ("Fabric_Rose", "Paper")[k//2 % 2], 8); a.box((.01, .01, .03), (x, y, .755), T, 0)
for k in range(7): t = 2*PI*(k+.5)/7; bottle(a, .28*C(t), .28*S(t), .8025, .036, .15, ("Paper", L_)[k % 2], 6)
a.lathe([(0, .93), (.07, .93), (.10, 1.0), (.09, 1.0), (0, .98)], "Metal_Zinc", seg=10)
for k in range(7): t = k*2.4; q = .02+.012*(k % 3); sprig(a, (q*C(t), q*S(t), .975), (2.6*q*C(t), 2.6*q*S(t), 1.12-.015*(k % 3)), "Flower_Lavender", r=.017, f=.62)
a.collide_box((1.15, 1.15, .65)); a.collide_box((.7, .7, .3), (0, 0, .8)); a.done()
# ---- lavender_bundle
a = Asset("lavender_bundle", "shop", size=(.25, .2, .45), tris=700)
for k in range(12):
    t = k*2.4+.7; q = .30+.70*math.sqrt((k+.5)/12); x, y = q*C(t), q*S(t)
    sprig(a, (-x*.055, -y*.05, .006), (x*.148, y*.112, .445-.05*q*q-.012*(k % 3)), "Flower_Lavender", r=.021, f=.46, sr=.008+.0008*(k % 4), tone=.88+.06*(k % 5))
a.lathe([(0, .135), (.035, .135), (.039, .155), (.035, .175), (0, .175)], "Fabric_Cream", seg=9)
a.box((.05, .012, .03), (.028, -.035, .155), "Fabric_Cream", 0, r=(0, 25, 10)); a.box((.05, .012, .03), (-.028, -.035, .155), "Fabric_Cream", 0, r=(0, -25, -10))
a.collide_box((.22, .18, .44)); a.done()
# ---- lavender_crate
a = Asset("lavender_crate", "shop", size=(.6, .4, .5), tris=1400)
for z in (.055, .145, .235):
    for s in (-1, 1): a.box((.60, .022, .07), (0, s*.186, z), T, 0, tone=[.92, 1.05, .98][int(z*11) % 3]); a.box((.022, .37, .07), (s*.286, 0, z+.002), T, 0, tone=[1.0, .93, 1.07][int(z*11) % 3])
for x in (-.26, .26):
    for y in (-.16, .16): a.box((.035, .035, .276), (x, y, .1405), "Wood_Oak", 0)
a.box((.56, .36, .02), (0, 0, .02), T, 0); a.box((.55, .348, .16), (0, 0, .105), "Leaf_Olive", 0, tone=.7)
rr = random.Random(4)
for k in range(24):
    i, j = k % 6, k//6; x, y = -.21+i*.084+rr.uniform(-.015, .015), -.115+j*.077+rr.uniform(-.012, .012)
    sprig(a, (x*.9, y*.9, .16), (x*1.18+rr.uniform(-.015, .015), y*1.25+rr.uniform(-.015, .015), rr.uniform(.42, .50)), "Flower_Lavender", r=.027, f=.60, sr=.007+.0007*(k % 5), tone=rr.uniform(.85, 1.15))
a.collide_box((.6, .4, .3)); a.done()
# ---- ceiling_dried_flowers
a = Asset("ceiling_dried_flowers", "decor", size=(1.2, .4, .7), tris=1500, ground=False)
for x in (-.42, .42): a.tube([(x, 0, -.004), (x, 0, -.17)], .007, "Fabric_Cream", 5); a.cyl(.03, .015, (x, 0, -.0075), "Metal_Brass", 8)
a.cyl(.018, 1.2, (0, 0, -.17), "Wood_Oak", 8, r=(0, 90, 0))
for i, (x, m, ln) in enumerate(((-.46, "Flower_Lavender", .48), (-.23, "Flower_Pink", .42), (.0, "Flower_Lavender", .51), (.23, "Flower_Yellow", .40), (.46, "Flower_Lavender", .46))):
    a.lathe([(0, -.165), (.024, -.165), (.03, -.20), (.024, -.24), (0, -.24)], "Fabric_Cream", (x, 0, 0), 5)
    for k in range(5):
        t = 2*PI*k/5+i*.6; sprig(a, (x+.01*C(t), .012*S(t), -.19), (x+.085*C(t), .20*S(t), -.17-ln-.02*(k % 2)), m, stem="Leaf_Dry", r=.030, f=.55, sr=.008+.0008*k, tone=.88+.06*k)
a.done()
# ---- soap_stack
a = Asset("soap_stack", "shop", size=(.35, .25, .16), tris=350)
for (x, y, z, r_, m, t) in ((-.095, .045, 0, 3, L_, 1), (.07, .05, 0, -4, "Paper", 1), (-.09, -.07, 0, -3, "Fabric_Rose", 1), (.08, -.07, 0, 5, L_, .88), (-.05, -.01, .0515, 12, "Paper", .95), (.0, -.005, .103, -14, L_, 1.1)):
    a.box((.155, .10, .055), (x, y, z+.0275), m, .008, r=(0, 0, r_), tone=t)
for (x, y, z, r_) in ((-.05, -.01, .0515, 12), (.0, -.005, .103, -14), (.08, -.07, 0, 5)): a.box((.03, .106, .056), (x, y, z+.0275+.0025), Wh, 0, r=(0, 0, r_))
a.collide_box((.33, .24, .15)); a.done()
# ---- flower_buckets
a = Asset("flower_buckets", "shop", size=(.9, .5, .75), tris=1800)
rr = random.Random(8)
def bucket(x, y, r, h, n=10): a.lathe([(0, 0), (r*.74, 0), (r*.97, h-.02), (r*1.03, h-.015), (r*1.03, h), (r*.93, h), (r*.86, h-.06), (0, h-.05)], "Metal_Zinc", (x, y, 0), n); a.lathe([(r*.80, h*.42), (r*.885, h*.42), (r*.905, h*.50), (r*.82, h*.50), (r*.80, h*.42)], "Metal_Zinc", (x, y, 0), n, tone=.8)
def flower(x, y, z0, tx, ty, tz, m, r, tone):
    a.tube([(x, y, z0), (tx, ty, tz)], .007, "Leaf_Green", 3); a.lathe([(0, -r*.5), (r*.8, -r*.15), (r, r*.35), (r*.45, r*.55), (0, r*.4)], m, (tx, ty, tz), 5, r=((y-ty)*60, (tx-x)*60, 0), tone=tone)
bucket(-.29, .03, .15, .32); bucket(.03, .09, .15, .36); bucket(.30, -.06, .14, .28)
for k in range(9): t, q = k*2.4, .035+.065*math.sqrt(k/11); sprig(a, (-.29+q*C(t), .03+q*S(t), .25), (-.29+1.35*q*C(t), .03+1.7*q*S(t), .70-.6*q-.02*(k % 2)), "Flower_Lavender", r=.026, f=.55, tone=rr.uniform(.88, 1.15))
for k in range(8): t, q = k*2.4, .10*math.sqrt(k/9); flower(.03+q*C(t), .09+q*S(t), .30, .03+1.45*q*C(t), .09+1.4*q*S(t), .69-1.3*q, "Flower_Pink", .054, rr.uniform(.88, 1.15))
for k in range(8): t, q = k*2.4+1, .09*math.sqrt(k/9); flower(.30+q*C(t), -.06+q*S(t), .22, .30+1.35*q*C(t), -.06+1.45*q*S(t), .54-1.2*q, "Flower_Yellow", .050, rr.uniform(.9, 1.12))
for x, y, z, r in ((.03, .09, .33, .06), (.30, -.06, .25, .055)):
    for k in range(8): t = 2*PI*k/8+.2; a.leaf((x+r*C(t), y+r*S(t), z-.03), .15, .065, "Leaf_Green", az=math.degrees(t), tilt=62, droop=75, segs=3, tone=rr.uniform(.85, 1.15))
a.collide_box((.88, .45, .4)); a.done()
# ---- gift_boxes
a = Asset("gift_boxes", "shop", size=(.5, .4, .35), tris=350)
def gift(x, y, z, w, d, h, rz, m, rb):
    old = a.xf; a.xf = Matrix.Translation((x, y, z)) @ rot(z=rz)
    a.box((w, d, h), (0, 0, h/2), m, .006); a.box((w+.012, d+.012, h*.26), (0, 0, h*.86), m, 0, tone=1.12)
    a.box((.03, d+.018, h+.004), (0, 0, h/2+.003), rb, 0); a.box((w+.018, .03, h+.001), (0, 0, h/2+.0045), rb, 0)
    for s in (-1, 1): a.box((.07, .03, .022), (s*.032, 0, h+.018), rb, 0, r=(0, -s*24, 18))
    a.xf = old
gift(-.10, .055, 0, .27, .27, .17, 4, Wh, L_); gift(.135, -.075, 0, .19, .23, .12, -7, L_, Wh); gift(-.09, .055, .172, .18, .17, .13, 16, "Fabric_Rose", Wh)
a.collide_box((.48, .36, .3)); a.done()
