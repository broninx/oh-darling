from bld import *
def shed(id, L, Dp, wall, roof, door):
    r = SZ[id]; a = Asset(id, "buildings", size=tuple(r["size_m"]), tris=3000); B = rot(z=90); a.xf = B.copy(); e, rg = 1.85, 2.42
    a.prism([(-Dp/2, .03), (Dp/2, .03), (Dp/2, e), (0, rg-.02), (-Dp/2, e)], L, wall, r=(0, 0, 90), tone=.85); a.box((L+.12, Dp+.12, .14), (0, 0, .07), "Stone_Grey", .02)
    for sd in range(4):
        w, d = (L, Dp) if sd % 2 == 0 else (Dp, L); a.xf = B @ rot(z=90*sd) @ Matrix.Translation((0, -d/2, 0)); n = round(w/.3)
        for i in range(n):
            u = -w/2+w/n*(i+.5); top = e if sd % 2 == 0 else e+(rg-e)*(1-abs(u)/(w/2))-.03; a.box((w/n-.02, .05, top-.12), (u, -.015, (top+.12)/2), wall, 0, tone=a.rng.uniform(.9, 1.1))
    a.xf = B @ Matrix.Translation((0, -Dp/2, 0)); a.layer("door"); a.box((1.0, .08, 1.65), (-L*.15, -.07, .96), door, .012); a.layer("")
    for x in (-.55, .55): a.box((.09, .11, 1.66), (-L*.15+x, -.06, .96), "Paint_White", .01)
    a.box((1.2, .13, .1), (-L*.15, -.06, 1.83), "Paint_White", .01); a.box((.8, .06, .6), (L*.25, -.05, 1.25), "Glass_Dark", 0)
    for x in (-.4, 0, .4): a.box((.06, .1, .64), (L*.25+x, -.06, 1.25), "Paint_White", 0)
    for z in (.95, 1.55): a.box((.9, .11, .07), (L*.25, -.06, z), "Paint_White", 0)
    ang = math.degrees(math.atan2(rg-e, Dp/2)); S = math.hypot(rg-e, Dp/2)+.28
    for sy in (0, 180):
        a.xf = B @ rot(z=sy) @ Matrix.Translation((0, 0, rg+.05)) @ rot(x=ang); a.box((L+.42, S, .07), (0, -S/2+.02, 0), roof, .01)
        for i in range(9): a.box((.05, S-.04, .05), (-(L+.3)/2+(L+.3)*i/8, -S/2+.01, .05), roof, 0, tone=.85)
    a.xf = B.copy(); a.prism([(-.16, -.05), (.16, -.05), (0, .07)], L+.46, roof, (0, 0, rg+.12), r=(0, 0, 90), tone=.8); a.collide_box((L, Dp, 2.4)); a.socket("door_1", (-L*.15, -Dp/2, 0)); a.done()
shed("shed", 5.2, 4.2, "Paint_Green", "Metal_Zinc", "Paint_White"); shed("shed_2", 6.1, 4.1, "Wood_Oak", "Slate_Brown", "Paint_Teal")
# --- Roger's shelter
a = Asset("roger_shelter", "buildings", size=(9.8, 9.1, 2.9), tris=12000, max_mats=22); rg = a.rng; C = Matrix.Translation((-.35, .22, 0)); w, d = 5.3, 4.3; U = rg.uniform
def mud(cx, cy, sx, sy, z, m, n=16):
    P = [(cx+sx*math.cos(6.283*i/n)*U(.86, 1.0), cy+sy*math.sin(6.283*i/n)*U(.86, 1.0)) for i in range(n)]; bm = bmesh.new(); A = [bm.verts.new((x, y, 0)) for x, y in P]; Bv = [bm.verts.new((cx+(x-cx)*.93, cy+(y-cy)*.93, z)) for x, y in P]; bm.faces.new(A); bm.faces.new(Bv)
    [bm.faces.new((A[i], A[(i+1) % n], Bv[(i+1) % n], Bv[i])) for i in range(n)]; a._commit(bm, m)
mud(0, 0, 4.9, 4.55, .07, "Soil", 22); mud(-2.6, -2.7, 1.5, 1.1, .085, "Leaf_Dry", 11); mud(2.9, 2.6, 1.4, 1.2, .09, "Leaf_Olive", 11); mud(3.3, -2.0, 1.0, .9, .1, "Leaf_Dry", 9)
a.xf = C.copy(); a.box((w-.25, d-.25, 2.0), (0, 0, 1.02), "Wood_Dark", 0)
M = ["Wood_Grey", "Metal_Zinc", "Metal_Rust", "Wood_Walnut", "Wood_Grey", "Paint_Blue", "Metal_Zinc", "Wood_Oak"]
for sd in range(4):
    W, D = (w, d) if sd % 2 == 0 else (d, w); F = C @ rot(z=90*sd) @ Matrix.Translation((0, -D/2, 0)); p = -W/2
    while p < W/2-.05:
        q = min(W/2, p+rg.choice((.24, .3, .75, .95))); q = W/2 if W/2-q < .2 else q; m = rg.choice(M); u = (p+q)/2; ww = q-p
        if sd == 0 and .15 < u+ww/2 and u-ww/2 < 1.25: p = max(q, .2); 
        if sd == 0 and .15 < q and p < 1.2: p = 1.22; continue
        a.xf = F; hh = U(1.95, 2.25); lean = U(-2.5, 2.5)
        if m.startswith("Metal"):
            a.box((ww+.04, .05, hh), (u, U(-.02, .03), hh/2+.03), m, 0, r=(U(-1.5, 1.5), lean, 0))
            for k in range(int(ww/.16)): a.box((.06, .05, hh-.05), (u-ww/2+.1+.16*k, -.035, hh/2+.03), m, 0, r=(0, lean, 0), tone=1.13)
        else: a.box((ww-.01, .07, hh), (u, U(-.03, .03), hh/2+.03), m, .012, r=(U(-1.5, 1.5), lean, 0))
        p = q
a.xf = C @ Matrix.Translation((.68, -d/2, 0)); a.layer("door"); a.box((.95, .07, 1.95), (0, -.05, 1.05), "Paint_Green", .015, r=(0, 1.5, 0)); a.box((.66, .05, .55), (.0, -.08, 1.55), "Paint_White", .01, r=(0, 1.5, 0)); a.box((.6, .05, .5), (0, -.08, .6), "Wood_Oak", .01, r=(0, -7, 0)); a.layer(""); a.socket("door_1", (0, 0, 0))
for x in (-.55, .58): a.box((.12, .16, 2.15), (x, -.04, 1.1), "Wood_Walnut", .015, r=(0, U(-1, 1), 0))
a.box((1.4, .2, .13), (0, -.05, 2.14), "Wood_Walnut", .015, r=(0, -3, 0))
a.xf = C @ Matrix.Translation((-1.45, -d/2, 1.3)); a.box((.95, .06, .7), (0, -.09, 0), "Glow_Warm", 0, r=(0, 3, 0)); a.box((1.1, .1, .09), (0, -.12, .36), "Wood_Oak", .01, r=(0, 3, 0)); a.box((1.1, .1, .09), (0, -.12, -.36), "Wood_Oak", .01, r=(0, 3, 0)); a.box((.09, .1, .8), (.02, -.115, 0), "Wood_Oak", 0, r=(0, 3, 0)); [a.box((.09, .11, .8), (x, -.11, 0), "Wood_Oak", 0, r=(0, 3, 0)) for x in (-.5, .5)]
a.xf = C @ Matrix.Translation((0, 0, 2.3)) @ rot(x=7)          # roof: sheets and a tarp
a.box((w+.3, d+.35, .1), (0, 0, -.02), "Wood_Dark", 0); p = -w/2-.3; i = 0
while p < w/2+.2:
    ww = U(.75, 1.05); m = rg.choice(("Metal_Zinc", "Metal_Rust", "Metal_Zinc", "Wood_Grey")); z = .05+.022*(i % 2); r3 = U(-2, 2); L = d+U(.5, .8); a.box((ww, L, .05), (p+ww/2, U(-.08, .08), z), m, 0, r=(0, 0, r3))
    if m.startswith("Metal"): [a.box((.06, L-.06, .05), (p+.1+.17*k, 0, z+.035), m, 0, r=(0, 0, r3), tone=1.14) for k in range(int((ww-.06)/.17))]
    p += ww-.06; i += 1
a.box((2.5, 2.7, .07), (-1.15, .5, .135), "Tarp_Blue", .02, r=(1.5, 0, 7)); a.box((.9, .7, .05), (-.7, -.1, .185), "Tarp_Green", .01, r=(1.5, 0, -14))
def tire(x, y, z, r=(0, 0, 0), s=1): a.lathe([(.17*s, -.09), (.3*s, -.1), (.345*s, -.05), (.345*s, .05), (.3*s, .1), (.17*s, .09), (.17*s, -.09)], "Rubber", (x, y, z), 14, r)
tire(-1.9, 1.3, .25, (3, 2, 0)); tire(-.4, -.75, .24, (2, 0, 0), .9); tire(1.5, 1.2, .2, (2, 1, 0))
a.cyl(.09, .75, (2.1, .9, .4), "Metal_Rust", 8); a.lathe([(0, 0), (.2, 0), (0, .18)], "Metal_Rust", (2.1, .9, .74), 8)
a.xf = Matrix()
for x, y, m, r in ((3.3, .4, "Paint_Mustard", 0), (3.95, .15, "Paint_Red", 0), (3.55, -.4, "Tarp_Blue", 0)):
    a.cyl(.29, .85, (x, y, .48), m, 14, bevel=.02); [a.cyl(.305, .05, (x, y, z), m, 14, tone=.85) for z in (.3, .66)]
a.box((.8, .6, .5), (-3.7, .7, .3), "Wood_Oak", .015, r=(0, 0, 12)); a.box((.6, .5, .4), (-3.65, .7, .74), "Cardboard", .01, r=(0, 0, -9)); tire(-3.8, -.6, .16); tire(-3.75, -.55, .35, (3, 0, 0)); tire(-3.5, 2.1, .4, (80, 0, 25))
for k in range(5): a.box((1.7, .16, .05), (2.2+.03*k, -3.1+.17*k, .11+.012*(k % 2)), "Wood_Grey", 0, r=(0, 0, U(-4, 4)))
a.box((.7, .5, .75), (-1.9, -2.7, .42), "Paint_White", .03, r=(0, 0, 14)); a.box((.5, .06, .5), (-1.84, -2.96, .46), "Metal_Iron", .02, r=(0, 0, 14))
a.cyl(.2, .3, (1.9, -2.35, .2), "Metal_Zinc", 10, top=.24); [a.leaf((1.9, -2.35, .3), .5, .14, "Leaf_Dry", az=k*70, tilt=65) for k in range(5)]
a.tube([(-.4, -2.75, .05), (-.42, -2.72, 1.5), (-.38, -2.72, 2.4)], .05, "Wood_Walnut", 6); a.tube([(-.4, -2.72, 2.1), (.15, -2.75, 2.15)], .03, "Wood_Walnut", 5); a.box((.17, .17, .26), (.1, -2.75, 1.93), "Glow_Warm", .03); a.box((.22, .22, .05), (.1, -2.75, 2.08), "Metal_Iron", .01); a.socket("light_1", (.1, -2.75, 1.93))
for x, y, z in ((1.2, -2.6, .22), (1.35, -2.5, .16), (1.12, -2.45, .13)): a.cyl(.05, z, (x, y, z/2+.05), "Paint_White", 7); a.cyl(.02, .06, (x, y, z+.075), "Glow_Warm", 5, top=.004)
a.xf = C.copy(); a.collide_box((w, d, 2.5)); a.xf = Matrix(); a.collide_box((1.3, 1.2, .9), (3.6, 0, .45)); a.collide_box((.9, 3.2, .9), (-3.7, .7, .45)); a.done()
