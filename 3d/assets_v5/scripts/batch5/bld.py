import sys; sys.path.insert(0, "/home/user/v5/kit")
from od_kit import *
FR = json.load(open("/mnt/project-files/assets_v5/reference/building_fronts.json"))
SZ = {r["id"]: r for r in json.load(open("/mnt/project-files/assets_v5/assets.json"))}
LS = "Stone_Light"

class House:
    def __init__(s, id, W=None, D=None, eave=5.6, ridge=9.9, brick="Brick_Red", roof="Slate_Blue", trim="Paint_White", centre=None, rz=None, storey=2.95, plinth=.35):
        r = SZ[id]; f = FR.get(id, {})
        s.a = a = Asset(id, "buildings", size=tuple(r["size_m"]), tris=r["tris_max"], ao=.3, max_mats=18)
        s.W = W or f["house_width_with_roof"]-.7; s.D = D or f["house_depth_with_roof"]-.8
        s.e, s.r, s.brick, s.roofm, s.trim, s.st, s.pl = eave, ridge, brick, roof, trim, storey, plinth
        c = centre or f["house_centre"]; s.B = Matrix.Translation((*c, 0)) @ rot(z=f["rz_for_kit"] if rz is None else rz)
        s.occ = {k: [] for k in "fblr"}; s.home()
    def home(s): s.a.xf = s.B.copy()
    def on(s, side, u=0, z=0, out=0):
        """wall-local frame: x = along the wall, -y = out of the wall"""
        d = s.D/2 if side in "fb" else s.W/2
        s.a.xf = s.B @ rot(z={"f": 0, "b": 180, "l": -90, "r": 90}[side]) @ Matrix.Translation((u, -d-out, z)); return s.a
    def wid(s, side): return s.W if side in "fb" else s.D
    def body(s):
        a, W, D, e, r = s.a, s.W, s.D, s.e, s.r; s.home()
        k = (r-e)/(D/2)
        a.prism([(-D/2, .02), (D/2, .02), (D/2, e), (0, r-.02), (-D/2, e)], W, s.brick, r=(0, 0, 90), tone=1)
        a.box((W+.12, D+.12, s.pl), (0, 0, s.pl/2), "Stone_Grey", .03)
        a.box((W+.10, D+.10, .16), (0, 0, s.st+.08), LS, .025)
        a.box((W+.16, D+.16, .2), (0, 0, e-.12), LS, .03)
        n = int((e-s.pl-.25)/.42); h = (e-s.pl-.25)/n
        for sx in (-1, 1):
            for sy in (-1, 1):
                for i in range(n):
                    q = (.62, .4) if i % 2 else (.4, .62); z = s.pl+h*(i+.5)
                    if abs(z-s.st-.08) < .2: continue
                    a.box((q[0], q[1], h-.05), (sx*(W/2-q[0]/2+.035), sy*(D/2-q[1]/2+.035), z), LS, 0)
    def bricks(s, per=13, lo=None, sides="fblr"):
        for sd in sides:
            w = s.wid(sd)/2-1.05; got = 0; tr = 0
            while got < per and tr < 300:
                tr += 1; rows = s.a.rng.randint(1, 3); u = s.a.rng.uniform(-w, w)
                zm = s.e-.5 if sd in "fb" else s.e+(s.r-s.e)*(1-abs(u)/(s.D/2))*.75
                z = s.a.rng.uniform(lo or s.pl+.2, zm)
                if abs(z-s.st-.1) < .5 or abs(z-s.e) < .55 or any(abs(u-o[0]) < o[2]/2+.55 and abs(z-o[1]) < o[3]/2+.42 for o in s.occ[sd]): continue
                s.occ[sd].append((u, z, .5, .3)); got += 1; a = s.on(sd, u, z)
                t = s.a.rng.choice((.8, .87, 1.12, 1.2))
                for i in range(rows): a.box((s.a.rng.choice((.36, .5, .68)), .04, .115), (s.a.rng.uniform(-.16, .16), .006, (i-(rows-1)/2)*.15), s.brick, 0, tone=t*s.a.rng.uniform(.96, 1.04))
        s.home()
    def win(s, sd, u, z, w=1.05, h=1.5, shut=None, box=None, lit=False, bars=(2, 2), lintel=True, frame=None, lite=False):
        """z = lower edge"""
        s.occ[sd].append((u, z+h/2, w+(1.3 if shut else .3), h+.5)); a = s.on(sd, u, z); f = .09; m = frame or s.trim
        a.box((w-.04, .05, h-.04), (0, -.005, h/2), "Glow_Window" if lit else "Glass_Dark", 0)
        bv = 0 if lite else .015
        for x in (-1, 1): a.box((f, .14, h-.04), (x*(w/2-f/2), -.03, h/2), m, bv)
        a.box((w-.1, .13, f), (0, -.03, h-f/2), m, bv); a.box((w-.1, .13, f), (0, -.03, f/2), m, bv)
        for i in range(1, bars[0]): a.box((.045, .10, h-.12), (-w/2+w*i/bars[0], -.02, h/2), m, 0)
        for i in range(1, bars[1]): a.box((w-.12, .088, .045), (0, -.02, h*i/bars[1]), m, 0)
        a.box((w+.24, .24, .09), (0, -.06, -.04), LS, bv)
        if lintel: a.box((w+.3, .14, .2), (0, -.02, h+.095), LS, bv); a.box((.2, .19, .27), (0, -.022, h+.115), LS, bv)
        if shut:
            for x in (-1, 1):
                a.box((.44, .07, h), (x*(w/2+.25), -.03, h/2), shut, .015)
                for zz in (.28, .72): a.box((.30, .04, h*.32), (x*(w/2+.25), -.06, h*zz), shut, 0, tone=.86)
        if box: s.flowers(w*.95, .0, -.14, box)
    def flowers(s, w, u, y, mat, z=.0):
        a = s.a; a.box((w, .22, .2), (u, y-.05, z+.09), "Terracotta" if mat != "Flower_White" else s.trim, .015)
        n = max(3, int(w/.28))
        for i in range(n): a.blob((.34, .28, .27), (u-w/2+w*(i+.5)/n, y-.05, z+.25), mat if i % 2 else "Leaf_Green", sub=1)
    def door(s, sd="f", u=0, mat="Paint_Navy", w=1.0, h=2.15, z=None, canopy="roof", steps=True, sock=True, light=True, frame=None):
        a = s.a; z = s.pl if z is None else z; m = frame or s.trim
        s.occ[sd].append((u, z+h/2, w+.9, h+1.6)); s.on(sd, u, z)
        for x in (-1, 1): a.box((.14, .2, h+.1), (x*(w/2+.06), -.04, h/2), m, .015)
        a.box((w+.3, .22, .16), (0, -.04, h+.1), m, .015)
        a.layer("door"); a.box((w-.02, .09, h), (0, -.02, h/2), mat, .01, tone=1)
        for x in (-1, 1):
            for zz, hh in ((.5, .6), (1.18, .5)): a.box((w*.33, .05, hh), (x*w*.22, -.055, zz), mat, .015, tone=1.13)
        a.box((w*.72, .05, .3), (0, -.052, h-.28), "Glow_Window" if light else "Glass_Dark", 0)
        a.cyl(.045, .07, (w*.38, -.09, 1.02), "Metal_Brass", seg=8, r=(90, 0, 0)); a.layer("")
        if steps:
            n = max(1, round(z/.17))
            for i in range(n):
                hh = z*(n-i)/n-.007; a.box((w+.5+.3*i, .36*(i+1)+.12, hh-.004*i), (0, -(.36*(i+1))/2+.05-.006*i, hh/2-z), LS, .02)
        if canopy == "roof":
            a.box((w+.9, 1.0, .1), (0, -.42, h+.62), s.roofm, .02, r=(22, 0, 0)); a.box((w+.7, .1, .14), (0, -.82, h+.36), m, .015)
            for x in (-1, 1): a.tube([(x*(w/2+.25), -.03, h-.05), (x*(w/2+.25), -.42, h+.12), (x*(w/2+.25), -.8, h+.34)], .035, m, 6)
        if canopy == "porch":
            for x in (-1, 1):
                a.box((.18, .18, h+.42+z), (x*(w/2+.42), -1.15, (h+.42-z)/2), m, .02); a.box((.28, .28, .22), (x*(w/2+.42), -1.15, .102-z), LS, .02)
            a.box((w+1.3, 1.5, .18), (0, -.7, h+.5), m, .025); a.prism([(-w/2-.75, h+.58), (w/2+.75, h+.58), (0, h+1.15)], 1.6, s.roofm, (0, -.72, 0), .02)
            a.prism([(-w/2-.45, h+.64), (w/2+.45, h+.64), (0, h+1.02)], .06, m, (0, -1.52, 0))
        if light:
            a.box((.13, .24, .24), (w/2+.36, -.09, h-.25), "Glow_Warm", .02); a.box((.19, .22, .05), (w/2+.36, -.10, h-.10), "Metal_Iron", .01)
        if sock: a.socket("door_1", (0, 0, 0))
        s.home()
    def roof(s, chim=(.25, .6), rows=None, over=.35, odd=14, barge=None):
        a, W, D, e, r = s.a, s.W, s.D, s.e, s.r; s.home(); ang = math.atan2(r-e, D/2); L = math.hypot(r-e, D/2)+over
        rows = rows or round(L/.62); st = L/rows; T = W+2*over; up = .13
        for sy in (-1, 1):
            F = s.B @ rot(z=0 if sy < 0 else 180) @ Matrix.Translation((0, -D/2-over*math.cos(ang), e-over*math.sin(ang)+up)) @ rot(x=math.degrees(ang))
            a.xf = F; a.box((T-.1, L-.02, .12), (0, L/2, -.07), "Wood_Dark", 0, tone=.9)
            for i in range(rows):
                p = -T/2+.006*(i % 2); T1 = T/2-.006*(i % 2); base = a.rng.uniform(.94, 1.05)
                while p < T1-.01:
                    q = min(T1, p+a.rng.uniform(1.0, 2.6)); q = T1 if T1-q < .7 else q
                    a.box((q-p-.012, st+.10, .055), ((p+q)/2, st*(i+.5), .028+a.rng.uniform(0, .02)), s.roofm, 0, r=(-3.2, 0, 0), tone=base*a.rng.uniform(.9, 1.08)); p = q
            used = []
            for _ in range(odd):
                i = a.rng.randrange(rows); x = a.rng.uniform(-T/2+.5, T/2-.5)
                if any(abs(x-X) < .7 and abs(i-I) < 2 for X, I in used): continue
                used.append((x, i)); a.box((a.rng.uniform(.3, .5), st*.9, .05), (x, st*(i+.45), .075), s.roofm, 0, r=(-3.2, 0, 0), tone=a.rng.choice((.78, .85, 1.16, 1.25)))
            for sx in (-1, 1): a.box((.09, L+.03, .3), (sx*(T/2+.02), L/2, -.05), barge or s.trim, .015)
            a.tube([(-T/2, -.03, -.03), (T/2, -.03, -.03)], .075, "Metal_Iron", 6)
        s.home(); n = round(T/.55)
        for i in range(n): a.prism([(-.2, -.12), (.2, -.12), (.07, .06), (-.07, .06)], T/n-.015, s.roofm, (-T/2+T/n*(i+.5), 0, r+up+.09), 0, r=(0, 0, 90), tone=a.rng.uniform(.82, .95))
        if chim:
            x, t = chim[0]*W, chim[1]; zt = r+t+.35; a.box((.85, .7, zt-e-.8), (x, .55, (zt+e+.8)/2), s.brick, .015); a.box((1.05, .9, .16), (x, .55, zt), LS, .025)
            for dx in (-.2, .2): a.cyl(.13, .42, (x+dx, .55, zt+.26), "Terracotta", seg=10, top=.1)
        for x in (-1, 1): a.tube([(x*(W/2-.1), -D/2-.12, .12), (x*(W/2-.1), -D/2-.12, e-.3), (x*(W/2-.1), -D/2-.28, e-.1)], .05, "Metal_Iron", 6)
    def garden(s, dist=2.2, kind="wall", gate=0, w=None, path=True, cap=LS):
        a = s.a; s.on("f", 0, 0); w = (w or s.W)/2; y = -dist
        segs = [(-w, gate-.75), (gate+.75, w)]
        if path:
            a.box((1.0, dist-.1, .03), (gate, y+dist/2-.02, .012), "Stone_Grey", 0)
            n = max(2, round(dist/.5))
            for i in range(n): a.box((1.15, dist/n-.04, .06), (gate+a.rng.uniform(-.03, .03), y+dist/n*(i+.5)-.1, .02), LS, .015)
        for p, q in segs:
            if q-p < .5: continue
            c, L = (p+q)/2, q-p
            if kind == "wall": a.box((L, .26, .62), (c, y, .31), s.brick, .01); a.box((L+.06, .36, .1), (c, y, .66), cap, .02)
            elif kind == "hedge": a.box((L, .55, .85), (c, y, .425), "Leaf_Dark", .07, seg=2)
            else:
                for zz in (.3, .75): a.box((L, .05, .08), (c, y+.03, zz), s.trim, .01)
                n = round(L/.27)
                for i in range(n): a.prism([(-.05, .04), (.05, .04), (.05, .9), (0, .98), (-.05, .9)], .035, s.trim, (p+L*(i+.5)/n, y-.01, 0))
        for g in (gate-.75, gate+.75): a.box((.36, .4, 1.0), (g, y, .494), LS if kind == "wall" else s.trim, .025); a.box((.46, .5, .1), (g, y, 1.04), LS, .02)
        for p, q in segs:
            if q-p > .5: a.collide_box((q-p, .4, 1), ((p+q)/2, y, .5))
        s.home()
    def shop(s, front, awn=("Fabric_Oxblood", "Fabric_Cream"), door_u=None, lit=False, h=2.75, doorm=None):
        """ground floor shop front on the front side"""
        a = s.a; W = s.W-1.1; du = -W/2+.85 if door_u is None else door_u; s.occ["f"].append((0, 1.6, s.W, 3.6)); a = s.on("f")
        a.box((W, .22, h), (0, -.04, h/2+.02), front, .02); a.box((W+.2, .34, .5), (0, -.06, h+.2), front, .025, tone=1.1); a.box((W+.34, .44, .1), (0, -.07, h+.49), LS, .02)
        rest = [(-W/2+.1, du-.75), (du+.75, W/2-.1)]
        for p, q in rest:
            if q-p < .6: continue
            n = max(1, round((q-p)/1.9)); c = (q-p)/n
            for i in range(n):
                u = p+c*(i+.5); a.box((c-.22, .06, h-1.0), (u, -.145, h/2+.28), "Glow_Window" if lit else "Glass_Dark", 0)
                for x in (-1, 1): a.box((.07, .1, h-.94), (u+x*(c/2-.13), -.165, h/2+.28), front, .01, tone=1.15)
                for zz in (.81, h-.24): a.box((c-.22, .1, .07), (u, -.165, zz), front, .01, tone=1.15)
                a.box((c-.36, .06, .42), (u, -.15, .43), front, .02, tone=.85); a.box((.04, .08, .5), (u, -.16, h-.52), front, 0, tone=1.15); a.box((c-.3, .075, .05), (u, -.16, h-.78), front, 0, tone=1.15)
        s.door("f", du, doorm or front, z=.12, canopy=None, light=False, frame=front); s.on("f", out=.12)
        n = round(W/.42); st = W/n
        for i in range(n):
            m = awn[i % 2]; x = -W/2+st*(i+.5); a.box((st-.006, 1.5, .05), (x, -.72, h+.02), m, 0, r=(24, 0, 0), tone=1); a.box((st-.012, .045, .24), (x, -1.4, h-.38), m, .01, tone=.96)
        for x in (-W/2, W/2): a.tube([(x, 0, h-.35), (x, -1.38, h-.3)], .025, "Metal_Iron", 6)
        s.home(); return a
    def solid_col(s):
        s.home(); s.a.collide_box((s.W, s.D, s.e)); s.a.collide_box((s.W, s.D*.5, s.r-s.e), (0, 0, (s.r+s.e)/2))
    def windows_std(s, bays, zg=1.0, shut=None, box=None, door_u=None, side=2, lit=(), up=True, w=1.05, back=3, topbox=None):
        z2 = s.st+.75
        for i, u in enumerate(bays):
            if up: s.win("f", u, z2, w, 1.4, shut, topbox)
            if door_u is None or abs(u-door_u) > 1.3:
                if s.occ["f"] and any(o[2] > s.W-.2 for o in s.occ["f"]): continue
                s.win("f", u, zg, w+.15, 1.55, shut, box, lit=i in lit)
        for sd in "lr":
            for k in range(side):
                u = (k-(side-1)/2)*s.D*.36; s.win(sd, u, zg, .95, 1.5); s.win(sd, u, z2, .95, 1.35)
            s.win(sd, 0, s.e+.75, .8, 1.1)
        for k in range(back):
            u = (k-(back-1)/2)*s.W/(back+.2); s.win("b", u, z2, .95, 1.35)
            if k: s.win("b", u, zg, .95, 1.5)
        u = -(back-1)/2*s.W/(back+.2); a = s.on("b", u, .1)
        a.box((.95, .1, 2.2), (0, -.02, 1.1), "Paint_Green", .015); a.box((1.2, .16, .12), (0, -.03, 2.24), s.trim, .015); s.occ["b"].append((u, 1.2, 1.3, 2.6)); s.home()

def frus(a, w0, d0, w1, d1, z0, z1, mat, tone=None):
    bm = bmesh.new(); q = ((-.5, -.5), (.5, -.5), (.5, .5), (-.5, .5))
    A = [bm.verts.new((x*w0, y*d0, z0)) for x, y in q]; B = [bm.verts.new((x*w1, y*d1, z1)) for x, y in q]
    bm.faces.new(A); bm.faces.new(B)
    for i in range(4): bm.faces.new((A[i], A[(i+1) % 4], B[(i+1) % 4], B[i]))
    a._commit(bm, mat, tone=tone)
