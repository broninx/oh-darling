from common import *
G, D, OL = "Leaf_Green", "Leaf_Dark", "Leaf_Olive"
MON = [(0, .34), (.07, .74), (.2, .97), (.255, .96), (.275, .45), (.31, .98), (.42, 1.0), (.45, .96), (.475, .36), (.51, .90), (.62, .78), (.65, .28), (.69, .64), (.82, .40), (1, 0)]
a = Asset("plant_monstera", "plants", size=(.95, .95, 1.15), tris=1600); pot(a, .17, .28); n0 = count(a)
L = [(0, .56, 25, .34), (40, .80, 25, .36), (85, .98, 40, .33), (130, .72, 25, .35), (175, .58, 20, .34), (215, .86, 30, .36), (255, .62, 20, .34), (300, .52, 22, .33), (335, 1.00, 45, .33), (285, .92, 35, .34)]
for i, (az, h, tl, ln) in enumerate(L):
    c, s = math.cos(R(az)), math.sin(R(az)); r = .12+.13*(1-(h-.5)/.55); p = (r*c, r*s, h)
    a.tube([(.05*c, .05*s, .23), (.05*c+.3*r*c, .05*s+.3*r*s, .23+(h-.23)*.6), (p[0]+.04*c*math.cos(R(tl)), p[1]+.04*s*math.cos(R(tl)), h+.04*math.sin(R(tl))-.002)], [.013, .011, .008], OL, seg=5)
    blade(a, p, MON, ln, .34, D if i % 3 == 0 else G, az, tl, 75, fold=.16, tone=.94+.03*(i % 5))
spread(a, n0, 0.24); a.collide_box((.36, .36, .9)); a.done()

a = Asset("plant_snake", "plants", size=(.3, .3, .75), tris=600); pot(a, .115, .19, "Ceramic_White", seg=14); n0 = count(a)
SN = [(0, .62), (.3, .95), (.6, 1), (.84, .7), (1, 0)]
for i in range(11):
    az = i*137.5; q = i/10; r = .015+.05*q; h = .60-.25*q+.03*(i % 2); c, s = math.cos(R(az)), math.sin(R(az))
    p = (r*c, r*s, .150); t = 88-16*q
    blade(a, p, SN, h, .062, D if i % 2 else G, az, t, -5+14*q, fold=.35, tone=1.0)
    blade(a, (p[0]+.004*c, p[1]+.004*s, p[2]), [(x, w*.62) for x, w in SN], h*.985, .062, OL, az, t-.4, -5+14*q, fold=.35, tone=1.05) if False else None
spread(a, n0, 0.15); a.collide_box((.24, .24, .6)); a.done()

FE = [(0, .2)]+[q for i in range(6) for q in ((.10+.14*i, 1-.11*i), (.165+.14*i, .42-.045*i))]+[(1, 0)]
a = Asset("plant_fern", "plants", size=(.65, .65, .5), tris=1400); pot(a, .13, .20, "Ceramic_Blue", seg=14); n0 = count(a)
for i in range(22):
    q = i/21; az = i*137.5; c, s = math.cos(R(az)), math.sin(R(az))
    blade(a, (.03*c, .03*s, .168), FE, .34+.09*q, .105, (G, OL, G, D)[i % 4], az, 88-34*q, 105+30*q, fold=.1, tone=.93+.04*(i % 4))
spread(a, n0, 0.168); a.collide_box((.28, .28, .4)); a.done()

a = Asset("plant_rubber_tree", "plants", size=(.8, .8, 1.6), tris=1500); pot(a, .19, .30, "Terracotta"); n0 = count(a)
RL = [(0, .15), (.15, .72), (.4, 1), (.68, .82), (.9, .3), (1, 0)]
def stem(pts, r0, r1, nl, z0, seed):
    P3 = [Vector(p) for p in pts]; a.tube(pts, [r0+(r1-r0)*i/(len(pts)-1) for i in range(len(pts))], "Bark", seg=6)
    for i in range(nl):
        t = z0+(1-z0)*i/(nl-1); u = t*(len(P3)-1); k = min(int(u), len(P3)-2); p = P3[k].lerp(P3[k+1], u-k); az = seed+i*137.5
        blade(a, p, RL, .30-.05*t+.012*(i % 3), .135, (D, G, D)[i % 3], az, 22+42*t, 45-15*t, fold=.22, tone=.95+.05*(i % 3))
stem([(0, 0, .242), (.02, .01, .7), (-.02, .0, 1.1), (0, .02, 1.36)], .022, .010, 15, .30, 0)
stem([(.03, -.01, .238), (.08, -.06, .6), (.12, -.10, .98)], .016, .009, 9, .42, 60)
stem([(-.03, .02, .234), (-.08, .07, .55), (-.11, .09, .80)], .015, .009, 8, .42, 200)
spread(a, n0, 0.245); a.collide_box((.4, .4, 1.4)); a.done()

a = Asset("plant_succulent", "plants", size=(.16, .16, .16), tris=350); pot(a, .058, .085, "Terracotta", seg=10); n0 = count(a)
SU = [(0, .5), (.55, 1), (.85, .6), (1, 0)]
for k, (n, tl, ln) in enumerate(((8, 18, .072), (7, 42, .062), (5, 66, .05))):
    for i in range(n): blade(a, (.012*math.cos(R(360/n*i+25*k)), .012*math.sin(R(360/n*i+25*k)), .072+.004*k+.002*(i % 3)), SU, ln, .042, "Paint_Sage" if k < 2 else G, 360/n*i+25*k, tl+2.5*(i % 2)+(i == n-1), -35, fold=.45, tone=.92+.08*k)
spread(a, n0, 0.072); a.done()

IV = [(0, .55), (.12, 1), (.35, .62), (.5, .72), (1, 0)]
a = Asset("plant_ivy_pot", "plants", size=(.35, .35, .45), tris=900, ground=False)
a.at((0, .055, 0)); pot(a, .095, .15, "Ceramic_White", seg=12); a.at(); n0 = count(a)
for i in range(9):
    az = i*137.5; c, s = math.cos(R(az)), math.sin(R(az)); blade(a, (.02*c, .055+.02*s, .125), IV, .12, .095, (G, OL, D)[i % 3], az, 60-3*i, 70, fold=.15)
for j, (x, dx, lo) in enumerate(((-.06, -.085, -.13), (0, .01, -.24), (.06, .085, -.17))):
    pts = [(x*.6, .03, .125), (x, -.04, .158), (x+dx*.4, -.095, .10), (x+dx*.7, -.115, -.01), (x+dx, -.112, lo)]
    a.tube(pts, .0055, OL, seg=4); V3 = [Vector(p) for p in pts]; n = 9 if j == 1 else 7
    for i in range(n):
        u = 1+2.98*i/(n-1); k = min(int(u), 3); p = V3[k].lerp(V3[k+1], u-k); side = 1 if i % 2 else -1
        blade(a, p, IV, .078, .078, (G, OL, D, G)[(i+j) % 4], -90+side*58, 12, 95, fold=.12, tone=.94+.04*(i % 4))
a.done()

a = Asset("plant_wilted", "plants", size=(.5, .5, .55), tris=700); pot(a, .13, .20, "Terracotta", seg=14); n0 = count(a); Y = "Leaf_Dry"
WL = [(0, .2), (.2, .8), (.5, 1), (.8, .5), (1, 0)]
for i, (az, h, o) in enumerate(((20, .52, .15), (110, .42, .14), (190, .47, .16), (265, .35, .15), (320, .44, .13))):
    c, s = math.cos(R(az)), math.sin(R(az)); q = lambda r, z: (r*c, r*s, z)
    pts = [q(.03, .165), q(.05, h*.75), q(.05+o*.35, h), q(.05+o*.7, h-.03), q(.05+o*.85, h-.11)]
    a.tube(pts, [.009, .008, .007, .006, .006], "Bark" if i % 2 else OL, seg=5)
    blade(a, pts[4], WL, .17, .10, Y if i != 0 else OL, az, -62, 35, fold=.4); blade(a, pts[2], WL, .15, .085, Y if i % 2 else OL, az+75, -25, 60, fold=.4)
    if i % 2 == 0: blade(a, pts[3], WL, .14, .085, Y, az-60, -35, 50, fold=.4)
for az in (-75, -20, 200): blade(a, (.085*math.cos(R(az)), .085*math.sin(R(az)), .012), WL, .15, .07, Y, az, 6, 8, fold=.2)
spread(a, n0, 0.165); a.collide_box((.28, .28, .4)); a.done()

a = Asset("plant_bench", "plants", size=(1.1, .32, .45), tris=400); W = "Wood_Oak"
for i in range(3): a.box((1.1-.006*(i % 2), .100, .032), (0, -.110+.110*i, .434), W, .005, tone=1.0+.05*(i % 2))
for x in S2:
    a.box((.04, .27, .04), (x*.44, 0, .402), W, 0, tone=.9)
    for y in S2: leg(a, (x*.475, y*.125, 0), (x*.44, y*.11, .40), .036, W, bevel=0, tone=.95)
    a.box((.026, .22, .03), (x*.463, 0, .14), W, 0, tone=.88)
a.box((.93, .026, .034), (0, 0, .145), W, 0, tone=.9)
for i in range(3): a.socket(f"top_{i+1}", (-.35+.35*i, 0, .45))
a.collide_box((1.1, .32, .45)); a.done()
