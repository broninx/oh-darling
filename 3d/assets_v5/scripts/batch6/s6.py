from b6 import *
def bounds(id):
    r = NOW[id]; return r["min_m"], r["max_m"]
def tree(id, zb, mats, tris=1500):
    """Round cut tree. Trunk at the origin, the leaf masses fill the box of the current model."""
    lo, hi = bounds(id); a = Asset(id, "nature", size=NOW[id]["size_m"], tris=tris); W, D, H = (hi[i]-(lo[i] if i < 2 else zb) for i in range(3))
    u, v = (0, 1) if W < D else (1, 0); S, L_ = min(W, D), max(W, D); mid = [(lo[i]+hi[i])/2 for i in range(2)]
    r0 = S*.43; c = [0, 0]; c[u] = mid[u]*.7; c[v] = max(lo[v]+r0, min(hi[v]-r0, 0)); far = 1 if hi[v]-c[v] > c[v]-lo[v] else -1; L = L_-2*r0; ext = max(.5, abs((hi[v] if far > 0 else lo[v])-c[v])-r0)
    P = lambda q, w: (q, w) if u == 0 else (w, q)
    a.tube([(0, 0, -.0), (.0, 0, .18), (.02, .01, 1.3), (c[0]*.4, c[1]*.4, zb+H*.45)], [.25, .16, .125, .09], "Bark", 8)
    for k in range(4): t = k*pi/2+.4; a.tube([(.10*cos(t), .10*sin(t), .16), (.34*cos(t), .34*sin(t), .0)], [.07, .03], "Bark", 4)
    tip = P(c[u], c[v]+far*ext*.75); a.tube([(.01, .01, zb*.72), (tip[0]*.5, tip[1]*.5, zb+.05), (tip[0], tip[1], zb+H*.35)], [.085, .07, .04], "Bark", 6)
    o = count(a); g = a.rng.uniform
    a.blob((2*r0, 2*r0, H*.86), (c[0], c[1], zb+H*.52), mats[0], 2, .07, 2.2, tone=1.0)
    rr = max(S*.62, L_-2*r0+.6 if L_ > 1.35*S else S*.62); q = P(mid[u]+g(-.1, .1)*S, (hi[v]-rr/2 if far > 0 else lo[v]+rr/2)); a.blob((*P(S*.70, rr*1.05), H*.58), (*q, zb+H*.33), mats[0], 2, .09, 2.3, tone=.93)
    q = P(c[u]+S*.12, c[v]-far*S*.10); a.blob((S*.58, S*.58, H*.45), (*q, zb+H*.80), mats[1], 2, .09, 2.3, tone=1.10)
    for s in (-1, 1): q = P(mid[u]+s*S*.33, c[v]+far*g(-.15, .2)*S); a.blob((S*.5, S*.5, H*.42), (*q, zb+H*g(.26, .42)), mats[(s+1)//2], 1, .06, tone=1.02 if s < 0 else .97)
    q = P(c[u]-S*.1, c[v]-far*S*.30); a.blob((S*.44, S*.44, H*.36), (*q, zb+H*.36), mats[0], 1, .06, tone=1.05)
    fit(a, o, (lo[0], lo[1], zb), hi)
    V = a.layers[""].v; a.layers[""].v = [(x, y, max(0, z)) for x, y, z in V]
    a.collide_box((.36, .36, zb)); a.done()
OL, GR = ("Leaf_Olive", "Leaf_Olive"), ("Leaf_Green", "Leaf_Olive")
for i, zb, m in ((1, 2.6, OL), (2, 2.7, GR), (3, 2.4, GR), (4, 2.9, OL), (5, 3.0, OL), (6, 2.7, GR), (7, 3.0, GR), (8, 3.1, OL)): tree(f"tree_{i}", zb-.25, m)
# ---------------------------------------------------------------- hill trees: background
def hill(id, zb, mats, kind):
    lo, hi = bounds(id); a = Asset(id, "nature", size=NOW[id]["size_m"], tris=400); W, D, H = hi[0]-lo[0], hi[1]-lo[1], hi[2]; g = a.rng.uniform
    a.tube([(0, 0, 0), (.05, .03, zb*.7), (.1, 0, zb+.8)], [.20, .13, .08], "Bark", 6); o = count(a)
    if kind == "fir":
        n = 4; z = zb
        for k in range(n):
            r = (1-k*.20)*W/2; h = (H-zb)*(.46 if k < n-1 else .36); m = 9; zz = zb+(H-zb)*(k*.215); jag = [1 if i % 2 else .74 for i in range(10)]
            loft(a, [[(r*.55*cos(2*pi*i/10), r*.55*sin(2*pi*i/10)*D/W, zz+.18) for i in range(10)], [(r*jag[i]*cos(2*pi*i/10+k*.5), r*jag[i]*sin(2*pi*i/10+k*.5)*D/W, zz+(0 if i % 2 else .14)) for i in range(10)], [(r*.42*cos(2*pi*i/10+k*.5), r*.42*sin(2*pi*i/10+k*.5)*D/W, zz+h*.55) for i in range(10)], [(.05*cos(2*pi*i/10), .05*sin(2*pi*i/10), zz+h) for i in range(10)]], mats[k % 2], tone=.92+.06*k)
        fit(a, o, (lo[0], lo[1], zb), hi)
    else:
        for x, y, z, s, h, t in ((0, .02, .50, .74, .80, 1), (.26, -.22, .30, .5, .5, .92), (-.26, .18, .34, .52, .52, 1.05), (-.02, .10, .82, .46, .4, 1.12)): a.blob((W*s, D*s, (H-zb)*h), ((lo[0]+hi[0])/2+x*W, (lo[1]+hi[1])/2+y*D, zb+(H-zb)*z), mats[t > 1], 1, .06, 1.9, tone=t*.95)
        fit(a, o, (lo[0], lo[1], zb), hi)
    a.layers[""].v = [(x, y, max(0, z)) for x, y, z in a.layers[""].v]; a.collide_box((.4, .4, zb)); a.done()
for i, zb, m, k in ((1, 2.0, ("Leaf_Green", "Leaf_Olive"), "r"), (2, 1.2, ("Leaf_Dark", "Leaf_Dark"), "fir"), (3, 2.5, ("Leaf_Olive", "Leaf_Olive"), "r"), (4, 1.5, ("Leaf_Dark", "Leaf_Green"), "fir"), (5, 2.2, ("Leaf_Olive", "Leaf_Dry"), "r"), (6, 2.2, ("Leaf_Green", "Leaf_Green"), "r")): hill(f"hill_tree_{i}", zb, m, k)
# ---------------------------------------------------------------- bushes
def bush(id, parts, mats, flower=None, tris=400):
    lo, hi = bounds(id); a = Asset(id, "nature", size=NOW[id]["size_m"], tris=tris); W, D, H = (hi[i]-lo[i] for i in range(3)); idx = []
    for k, (x, y, s, h, t) in enumerate(parts):
        o = count(a); a.blob((W*s, D*s, H*h*1.25), (x*W, y*D, H*h*.42), mats[k % len(mats)], 1, .045, 1.8, tone=t*.93); idx.append((o, count(a)))
    fit(a, 0, (lo[0], lo[1], -.12*H), hi); V = a.layers[""].v
    for k, (p, q) in enumerate(idx): V[p:q] = [(x, y, max(.0065*k, z)) for x, y, z in V[p:q]]
    if flower:
        t = BVHTree.FromPolygons(V, a.layers[""].f)
        for k in range(flower[1]):
            x, y = a.rng.uniform(lo[0], hi[0])*.62, a.rng.uniform(lo[1], hi[1])*.62; h = t.ray_cast(Vector((x, y, 9)), Vector((0, 0, -1)))[0]
            if h: a.lathe([(0, -.03), (.055, .012), (0, .035)], flower[0], h, 5)
    a.collide_box((W*.7, D*.7, H*.7)); a.done()
bush("bush_1", ((0, 0, .72, 1, 1), (.24, -.15, .5, .66, 1.1), (-.26, .12, .5, .7, .92)), ("Leaf_Green",), ("Flower_White", 5), 300)
bush("bush_2", ((0, .05, .68, 1, 1), (.28, -.18, .48, .62, 1.1), (-.27, -.1, .5, .7, .92), (.05, -.30, .42, .45, 1.05)), ("Leaf_Olive", "Leaf_Green"))
bush("bush_3", ((0, 0, .85, 1, 1), (.2, -.2, .6, .6, 1.12)), ("Leaf_Olive",), tris=200)
bush("bush_4", ((-.15, .1, .62, 1, 1), (.25, -.05, .55, .8, 1.08), (-.12, -.27, .46, .6, .94), (.18, .3, .4, .62, .9)), ("Leaf_Green",), ("Flower_Pink", 7))
bush("bush_5", ((0, 0, .85, 1, 1), (-.2, -.18, .6, .62, 1.1)), ("Leaf_Dark", "Leaf_Green"), tris=200)
a = Asset("grass_tuft", "nature", size=(.5, .5, .35), tris=200)
a.lathe([(0, 0), (.115, 0), (.06, .05), (0, .06)], "Leaf_Olive", seg=7, tone=.75)
for k in range(15): t = k*2.4; a.leaf((.05*cos(t)*(k % 3), .05*sin(t)*(k % 3), 0), .28+.10*(k % 3)/2, .045, "Leaf_Olive" if k % 3 else "Leaf_Dry", math.degrees(t), 78-6*(k % 3), 62, 3, tone=a.rng.uniform(.9, 1.15))
fit(a, 0, (-.25, -.25, 0), (.25, .25, .35)); a.done()
a = Asset("rock_group", "nature", size=(1.2, .9, .6), tris=400)
for k, (x, y, sx, sy, sz, t) in enumerate(((-.15, .08, .85, .7, .95, 1), (.33, -.12, .5, .5, .55, 1.08), (-.30, -.30, .36, .3, .3, .92))): a.blob((sx, sy, sz), (x, y, sz*.24), "Stone_Grey", 1, .22, 1.3, tone=t)
a.blob((.5, .42, .16), (-.12, .02, .60), "Leaf_Olive", 1, .15)
fit(a, 0, (-.6, -.45, -.09), (.6, .45, .6)); V = a.layers[""].v; n = len(V)//4; a.layers[""].v = [(x, y, max(z, .0065*(i//n))) for i, (x, y, z) in enumerate(V)]
a.collide_box((1, .7, .5)); a.done()
a = Asset("tree_stump", "nature", size=(.7, .7, .45), tris=400)
n = 14; w = [1+.12*sin(3*2*pi*i/n)+.06*cos(5*2*pi*i/n) for i in range(n)]
loft(a, [[(r*(1+(w[i]-1)*f)*cos(2*pi*i/n), r*(1+(w[i]-1)*f)*sin(2*pi*i/n), z) for i in range(n)] for r, f, z in ((.345, 1.6, 0), (.27, 1.2, .10), (.225, .8, .25), (.22, .6, .42))], "Bark")
a.lathe([(0, .41), (.195, .41), (.19, .445), (0, .45)], "Wood_Light", seg=14); 
for r in (.13, .06): a.lathe([(r, .44), (r+.02, .44), (r+.02, .456), (r, .456), (r, .44)], "Wood_Oak", seg=10)
a.blob((.16, .12, .06), (.20, -.17, .14), "Leaf_Olive", 1, .1); a.lathe([(0, 0), (.035, 0), (.03, .02), (0, .03)], "Fabric_Cream", (.05, -.25, .22), 6)
a.collide_box((.5, .5, .45)); a.done()
