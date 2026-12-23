from hh import *
W, D, T, H = 20.0, 14.0, .25, 3.5
def cutrects(r, holes):
    out = [r]
    for h in holes:
        nx = []
        for x0,y0,x1,y1 in out:
            if h[0]>=x1 or h[2]<=x0 or h[1]>=y1 or h[3]<=y0: nx.append((x0,y0,x1,y1)); continue
            a0,b0,a1,b1 = max(x0,h[0]),max(y0,h[1]),min(x1,h[2]),min(y1,h[3])
            nx += [q for q in ((x0,y0,a0,y1),(a1,y0,x1,y1),(a0,y0,a1,b0),(a0,b1,a1,y1)) if q[2]-q[0]>.015 and q[3]-q[1]>.015]
        out = nx
    return out
def floor(a, mats, s=1.0, holes=(), vary=.035):
    for i in range(round(W/s)):
        for j in range(round(D/s)):
            r = (-W/2+i*s, -D/2+j*s, -W/2+(i+1)*s, -D/2+(j+1)*s); t = 1+a.rng.uniform(-vary,vary)
            for q in cutrects(r, holes): a._slab(*q, mats[(i+j)%2], t, .008)
def medallion(a, gear=False):
    ring(a, 2.98, 3.15, -.016, .014, "Paint_Navy", 48)
    a.cyl(3.0, .02, (0,0,0), "Stone_Light", seg=48)
    for n, r0, r1, m in ((36, 2.5, 2.93, "Fabric_Oxblood"), (36, 2.02, 2.42, "Metal_Brass")):
        for i in range(n):
            t = 2*pi*i/n; w = .75*pi/n
            flat(a, [(r0*cos(t-w),r0*sin(t-w)),(r1*cos(t),r1*sin(t)),(r0*cos(t+w),r0*sin(t+w))], .01, .016, m)
    ring(a, 1.88, 1.96, 0, .019, "Paint_Navy", 40)
    if gear:
        for i in range(36):
            t = 360*i/36; a.box((.2,.27,.024), (3.2*cos(radians(t)),3.2*sin(radians(t)),.006), "Metal_Brass", 0, r=(0,0,t))
def rail(a, p, q, h=1.0, mat="Paint_White", bal="Metal_Brass", step=.3, posts=True, first=True):
    p, q = Vector(p), Vector(q); d = q-p; n = max(1, round(d.length/step))
    for i in range(0 if first else 1, n+1):
        c = p+d*i/n; end = posts and i in (0,n)
        if end: a.box((.11,.11,h+.08), c+Vector((0,0,(h+.08)/2-.01)), mat, .012)
        else: a.box((.04,.04,h-.01), c+Vector((0,0,(h-.01)/2-.01)), bal, 0)
    a.tube([p+Vector((0,0,h)), q+Vector((0,0,h))], .045, mat, seg=8)
    if abs(d.z) < .01: a.tube([p+Vector((0,0,.12)), q+Vector((0,0,.12))], .022, mat, seg=6)
def spiral(a, cx, cy, z0, z1, r, n, a0=0, turn=300, top=99, mat="Metal_Iron", hand="Metal_Brass", rail_=True, post=None):
    dz = (z1-z0)/n; st = turn/n
    a.cyl(.07, (post or z1+.1)-z0+.02, (cx,cy,((post or z1+.1)+z0)/2-.01), mat, seg=10)
    pts = []
    for i in range(n):
        t = a0+st*i; z = z0+dz*(i+1)-.02; w = st*.56
        flat(a, [(.03,-.05),(r*cos(radians(w)),-r*sin(radians(w))),(r,0),(r*cos(radians(w)),r*sin(radians(w))),(.03,.05)], z, .04, mat, (cx,cy), t)
        if rail_:
            x, y = cx+(r-.05)*cos(radians(t)), cy+(r-.05)*sin(radians(t))
            if z+.9 > top: continue
            a.box((.025,.025,.9), (x,y,z+.45), mat, 0); pts.append((x,y,z+.9))
    if rail_: a.tube(pts, .028, hand, seg=6)
def well(a, cx, cy, h0, r=1.08, gap=(150,215)):
    """Round stair hole with a rail. The hole in the floor is a square of half size h0."""
    for k in range(4):
        q = [(h0+.004,h0+.004)]+[(r*cos(t),r*sin(t)) for t in (pi/2*i/6 for i in range(7))]
        q = [(h0+.004,h0+.004),(h0+.004,-.0)]+q[1:]+[(0,h0+.004)]
        flat(a, q, -.03, .056, "Stone_Light", (cx,cy), 90*k)
    ring(a, r-.02, r+.10, -.03, .05, "Paint_White", 32, (cx,cy,0))
    a.box((2*h0+.02,2*h0+.02,.012), (cx,cy,-.236), "Cut", 0)
    spiral(a, cx, cy, -.24, -.01, r-.0, 7, a0=gap[1]-360+10, turn=200, rail_=False, post=.5)
    pts = []
    for i in range(17):
        t = radians(gap[1]+(360-gap[1]+gap[0])*i/16); x, y = cx+(r+.04)*cos(t), cy+(r+.04)*sin(t); pts.append((x,y,.98))
        a.box((.05,.05,.96), (x,y,.5), "Paint_White" if i in (0,16) else "Metal_Brass", 0)
    a.tube(pts, .045, "Paint_White", seg=7)
    a.collide_box((2.2,2.2,1), (cx,cy,.5))
def hall(id, tris, mats, ops, parts, west, north, pil_n, pil_w, holes=(), cx=None):
    a = Asset(id, "rooms", size=(20.5,14.6,3.75), tris=tris)
    win = [dict(side="w", at=y, w=1.2, h=1.95, z=1.15, kind="window") for y in west]+[dict(side="n", at=x, w=1.2, h=1.95, z=1.15, kind="window") for x in north]
    ops = ops+win
    a.room(W, D, h=H, t=T, openings=ops, partitions=parts, wall="Plaster_White", wainscot=("Paint_Navy", .88), skirt="Wood_Dark", floor_holes=holes)
    floor(a, mats, holes=holes)
    for y in west: a.window("w", y, 1.2, 1.95, 1.15, (W,D), t=T, bars=(2,3))
    for x in north: a.window("n", x, 1.2, 1.95, 1.15, (W,D), t=T, bars=(2,3))
    a.trim(W, D, .90, .06, .05, "Fabric_Oxblood", ops); a.trim(W, D, 3.36, .16, .09, "Paint_White", ops)
    for s, L in (("n",pil_n),("w",pil_w)):
        for p in L:
            a.at((p,D/2,0) if s=="n" else (-W/2,p,0), rz=0 if s=="n" else 90)
            a.box((.34,.13,3.18), (0,-.057,1.62), "Paint_White", .012); a.box((.44,.19,.262), (0,-.078,.119), "Paint_White", .015); a.box((.44,.18,.12), (0,-.074,3.2), "Metal_Brass", .015)
    a.at(); a.collide_room(W, D, H, t=T, openings=ops, partitions=parts)
    return a
# ---------------------------------------------------------------- ground
def ground():
    ops = [dict(side="s", at=0, w=1.96, h=2.68), dict(side="n", at=0, w=.96, h=2.28, z=1.05, kind="door")]
    parts = [(-10,-2.03,-3.74,-1.91),(-3.86,-4.17,-3.74,-1.91),(-3.86,-7,-3.74,-5.88),(-10,1.56,-7.99,1.68),(-6.3,1.56,-4.54,1.68),(-4.66,1.56,-4.54,7),
             (3.84,-2.03,10,-1.91),(3.84,-4.17,3.96,-1.91),(3.84,-7,3.96,-5.88),(4.54,1.56,4.66,7),(4.54,1.56,6.49,1.68),(8.08,1.56,10,1.68)]
    h0 = 1.12; c = (-8.2,5.1); hole = (c[0]-h0,c[1]-h0,c[0]+h0,c[1]+h0)
    a = hall("hall_ground", 24000, ["Stone_Light","Stone_Grey"], ops, parts, [-4.5,-.2,4.3], [-6.9,-3.1,3.1,7.2], [-9.4,-5.3,5.3,9.5], [-6.6,-2.6,2.2,6.6], [hole])
    n, M = a.sockets[1]; a.sockets[1] = (n, Matrix.Translation((0,0,1.05)) @ M)
    medallion(a); well(a, *c, h0)
    y0, st, rs = 3.45, .3, .175
    prof = lambda e: [(y0-e,-.01-e/3)]+[p for i in range(6) for p in ((y0+i*st-e, (i+1)*rs+e),(y0+(i+1)*st-e if i<5 else 7.02-e/3, (i+1)*rs+e))]+[(7.02-e/3,-.01-e/3)]
    a.prism(prof(0), 3.4, "Stone_Light", r=(0,0,90)); a.prism(prof(.015), 1.7, "Fabric_Oxblood", r=(0,0,90))
    for x in (-1.6,1.6):
        rail(a, (x,y0+.06,.17), (x,y0+5*st+.05,1.05), .85, step=.3); rail(a, (x,y0+5*st+.05,1.05), (x,6.9,1.05), .85, step=.4, first=False)
    a.box((2.0,4.6,.024), (0,-4.68,.010), "Fabric_Oxblood", 0)
    for x in (-.94,.94): a.box((.06,4.5,.03), (x,-4.7,.018), "Metal_Brass", 0)
    a.collide_box((3.4,1.5,.6), (0,4.2,.3)); a.collide_box((3.4,2.05,1.05), (0,5.97,.525))
    a.done()
def first():
    ops = [dict(side="n", at=0, w=.96, h=2.28)]
    parts = [(-10,.94,-3.54,1.06),(-3.66,-7,-3.54,-4.07),(-3.66,-2.2,-3.54,1.06),(-10,2.44,-8.22,2.56),(-6.45,2.44,-4.34,2.56),(-4.46,2.44,-4.34,7),
             (3.64,-7,3.76,-5.5),(3.64,-3.8,3.76,-1.54),(3.64,-1.66,9.85,-1.54),(4.34,-.06,4.46,7),(4.34,-.06,5.48,.06),(7.23,-.06,10,.06)]
    a = hall("hall_first", 22000, ["Paint_Navy","Stone_Light"], ops, parts, [-5.0,-1.4,4.8], [-7.2,-2.7,2.7,6.4], [-9.3,-5.3,5.2,9.6], [-6.7,-3.2,.35,6.6])
    medallion(a); spiral(a, 8.5, 5.5, 0, 3.3, .98, 15, a0=-130, turn=330, top=3.6)
    ring(a, .98, 1.06, -.01, .03, "Metal_Brass", 28, (8.5,5.5,0)); a.collide_box((1.9,1.9,3), (8.5,5.5,1.5))
    a.done()
def second():
    parts = [(2.96,2.59,3.08,7),(2.96,-7,3.08,-5.48),(3.30,-2.06,3.42,.92),(3.30,-2.06,7.03,-1.94),(8.5,-2.06,10,-1.94),(-2.74,-7,-2.62,-4.58)]
    h0 = 1.12; c = (8.5,5.5); hole = (c[0]-h0,c[1]-h0,c[0]+h0,c[1]+h0)
    a = hall("hall_second", 22000, ["Plaster_Ochre","Stone_Light"], [], parts, [-4.7,0,4.7], [-7.6,-4.4,4.5,6.4], [-9.3,-6.0,-2.6,2.5,9.7], [-6.5,-2.35,2.35,6.6], [hole])
    medallion(a, True); well(a, *c, h0, gap=(190,255))
    L = sqrt(.34**2+1.76**2); g = math.degrees(math.atan2(.34,1.76))
    a.box((.12,L,1.17), (3.19,-2.92,.36), "Paint_Navy", 0, r=(0,0,-g), tone=1); a.box((.126,L-.01,.1), (3.19,-2.92,.935), "Plaster_White", 0, r=(0,0,-g), tone=1); a.box((.132,L,.03), (3.19,-2.92,.993), "Cut", 0, r=(0,0,-g), tone=1)
    a.collide_box((.12,L,1), (3.19,-2.92,.5), -g)
    # clock wall: navy field with brass frame, 3 m
    a.box((3.3,.06,2.6), (0,6.975,1.98), "Paint_Navy", .01)
    for s in (-1,1): a.box((.09,.09,2.7), (s*1.66,6.965,1.98), "Metal_Brass", .012)
    for z in (.72,3.25): a.box((3.4,.1,.09), (0,6.96,z), "Metal_Brass", .012)
    rail(a, (-2.5,-6.8,0), (2.84,-6.8,0), 1.12, step=.3); a.collide_box((5.4,.12,1.1), (.17,-6.8,.55))
    a.box((2.9,1.3,.14), (0,6.353,.085), "Stone_Light", .02); a.box((3.3,1.6,.08), (0,6.197,.035), "Stone_Grey", .02)
    a.done()
def archive():
    H = 3.95
    a = Asset("hall_archive", "rooms", size=(20.5,14.6,4.2), tris=22000)
    ops = [dict(side="n", at=x, w=1.1, h=.7, z=2.65, kind="window") for x in (-5.2,-1.25,2.6)]
    parts = [(4.94,3.2,5.06,7)]
    a.room(W, D, h=H, t=T, openings=ops, partitions=parts, wall="Plaster_Grey", wainscot=("Plaster_Olive", 1.3), skirt="Stone_Dark")
    y = -7.0; rg = a.rng
    while y < 6.99:
        h = rg.uniform(.75,1.15); y1 = y+h if 7-(y+h) > .7 else 7.0; x = -10.0
        while x < 9.99:
            w = rg.uniform(.7,1.5); x1 = x+w if 10-(x+w) > .6 else 10.0
            a._slab(x, y, x1, y1, "Stone_Dark" if rg.random() < .13 else "Stone_Grey", rg.uniform(.86,1.08), .014); x = x1
        y = y1
    for x in (-5.2,-1.25,2.6): a.window("n", x, 1.1, .7, 2.65, (W,D), t=T, mat="Metal_Iron", bars=(3,1))
    a.trim(W, D, 1.31, .05, .035, "Wood_Grey", ops)
    # stone piers, damp marks, open brick
    for s, L in (("n",(-7.0,-3.2,.7,4.2,8.6)),("w",(-6.4,-.2))):
        for p in L:
            a.at((p,7,0) if s=="n" else (-10,p,0), rz=0 if s=="n" else 90)
            a.box((.6,.26,3.84), (0,-.119,1.935), "Stone_Grey", .025, taper=.97); a.box((.74,.34,.3), (0,-.155,.142), "Stone_Dark", .03)
    def patch(s, p, z, w, h, mat, tone):
        a.at((p,6.993,z) if s=="n" else (-9.993,p,z), rz=0 if s=="n" else 90)
        q = [(w/2*cos(t)*rg.uniform(.75,1.1), h/2*sin(t)*rg.uniform(.75,1.1)) for t in (2*pi*i/11 for i in range(11))]
        a.prism(q, .016, mat, tone=tone)
    for s,p,z,w,h,m,t in (("n",-3.9+1.6,1.9,1.5,.9,"Plaster_Grey",.84),("n",6.4,2.4,2.2,1.3,"Plaster_Grey",.84),("n",2.0,.55,1.7,.9,"Plaster_Olive",.8),("n",7.0,.5,1.9,.8,"Plaster_Olive",.8),
                          ("w",-3.6,2.9,2.2,1.2,"Plaster_Grey",.84),("w",2.2,3.0,2.4,1.1,"Plaster_Grey",.85),("w",-5.4,.6,1.3,.9,"Plaster_Olive",.8)): patch(s,p,z,w,h,m,t)
    for s,p,z in (("n",6.6,2.3),("w",-3.3,3.0),("n",-1.9,1.85)):
        a.at((p,7,z) if s=="n" else (-10,p,z), rz=0 if s=="n" else 90)
        for r_ in range(5):
            for k in range(-2,3):
                if abs(k)+abs(r_-2) < 3+rg.randint(-1,0): a.box((.23,.06,.075), (k*.25+(r_%2)*.12,-.012,(r_-2)*.09), "Brick_Ochre", 0, tone=rg.uniform(.8,1.08))
    a.at()
    # gallery: deck x -10..-7.2, y -1.7..6.95, top z 1.5
    z = 1.5; x1 = -7.2; X = -7.32
    a.box((2.74,8.66,.12), (-8.6,2.63,z-.075), "Wood_Dark", 0)
    a.at((0,0,z+.012)); a.planks(-9.995, -1.72, x1, 6.99, "Wood_Walnut", w=.24, length=9, along="x", vary=.12); a.at()
    a.box((.16,8.68,.26), (X,2.63,z-.165), "Wood_Dark", .015)
    ys = (-1.6,.52,2.64,4.76,6.88)
    for y in ys:
        a.box((.22,.22,z-.1), (X,min(y,6.86),(z-.1)/2+.004), "Wood_Walnut", .02); a.box((.32,.32,.16), (X,min(y,6.83),.075), "Stone_Dark", .02)
        for s in (-1,1):
            if -1.6 < y+s*.5 < 6.9: a.tube([(X,y,z-.75),(X,y+s*.5,z-.2)], .045, "Wood_Walnut", seg=4)
    for y0,y1_ in zip(ys, ys[1:]): rail(a, (X,y0,z), (X,y1_,z), .95, "Wood_Walnut", "Wood_Walnut", .27, first=y0==ys[0])
    # stairs up to the gallery, y -4.65..-1.7
    n = 8; st = 2.95/n; rs = (z+.012)/n; y0 = -4.65
    prof = [(y0,-.01)]+[p for i in range(n) for p in ((y0+i*st,(i+1)*rs-(.004 if i==n-1 else 0)),(y0+(i+1)*st,(i+1)*rs-(.004 if i==n-1 else 0)))]+[(y0+n*st,-.01)]
    a.prism(prof, 2.0, "Stone_Grey", (-8.7,0,0), r=(0,0,90), tone=.93)
    for i in range(n-1): a.box((1.3,st*.8,.03), (-8.7+rg.uniform(-.05,.05),y0+(i+.5)*st-.021,(i+1)*rs+.006), "Wood_Grey", 0, r=(0,0,rg.uniform(-2,2)))
    for x in (-9.62,-7.78): rail(a, (x,y0+.13,rs-.01), (x,y0+(n-.52)*st,n*rs-.12), .9, "Wood_Walnut", "Metal_Iron", st)
    spiral(a, -8.65, 5.5, z+.01, 3.9, .98, 11, a0=-100, turn=290, post=3.93, top=4.0)
    a.collide_room(W, D, H, t=T, openings=ops, partitions=parts)
    a.collide_box((2.8,8.7,.2), (-8.6,2.63,1.4)); a.collide_box((.12,8.7,1), (X,2.63,2)); a.collide_box((2,1.5,.7), (-8.7,-3.9,.35)); a.collide_box((2,1.5,1.4), (-8.7,-2.45,.7)); a.collide_box((1.9,1.9,2.4), (-8.65,5.5,2.7))
    a.done()
run(globals(),"rooms.py")
