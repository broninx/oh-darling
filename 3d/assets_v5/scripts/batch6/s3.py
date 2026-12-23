from b6 import *
WL, WO = "Wood_Light", "Wood_Oak"
def stall(id, turn, A, B, goods, size, tris=2600):
    """Counter at the front (-Y), gable roof with stripes, 2.9 x 2.0 m before the turn."""
    a = Asset(id, "market", size=size, tris=tris); a.at((0, 0, 0), turn)
    for x in (-1.32, 1.32):
        for y, h in ((-.88, 2.10), (.88, 2.10)): a.box((.07, .07, h), (x, y, h/2+.008), WL, 0); a.box((.12, .12, .06), (x, y, .03), WL, 0, tone=.85)
        beam(a, (x, -.95, 2.09), (x, .95, 2.09), .05, .06, WL, 0); a.box((.038, .04, .46), (x, 0, 2.30), WL, 0)
    for y in (-.88, .88): a.box((2.7, .05, .07), (0, y, 2.05), WL, 0)
    n = 9; w = 2.9/n; sl = math.hypot(1.005, .47); an = math.degrees(math.atan2(.47, 1.005))
    for i in range(n):
        m = A if i % 2 == 0 else B; x = -1.45+w*(i+.5); e = .009*(i % 2)
        for s in (-1, 1):
            a.box((w+(.012 if i % 2 else 0)-(.005 if s > 0 else 0), sl, .025), (x if 0 < i < n-1 or i % 2 == 0 else x, s*.5, 2.335+e), m, 0, r=(-s*an, 0, 0), tone=1.0 if s < 0 else .97)
            a.prism([(-w/2+.004, 0), (w/2-.004, 0), (w/2-.004, -.13), (w*.25, -.185), (-w*.25, -.185), (-w/2+.004, -.13)], .02, m, (x, s*(1.0-e), 2.125), tone=.96)
    a.box((2.86, .07, .05), (0, 0, 2.567), A, .012)
    a.box((2.72, .95, .045), (0, -.42, .80), WO, .008); a.box((2.60, .02, .60), (0, -.86, .48), A, 0, tone=.97); a.box((2.62, .012, .06), (0, -.876, .66), B, 0)
    for x in (-1.24, 1.24): a.box((.03, .80, .58), (x, -.45, .49), A, 0, tone=.94); a.box((.06, .06, .78), (x, .0, .39), WO, 0)
    goods(a)
    a.collide_box((2.8, 1.0, 1.0), (0, -.42, .5))
    for x in (-1.32, 1.32): a.collide_box((.1, .1, 2.2), (x, .88, 1.1))
    a.done()
def tray(a, x, w=.60, d=.66, y=-.46, z=.86, tilt=13):
    c = sub(a, (x, y, z), rx=tilt); c.__enter__()
    a.box((w-.012, d-.012, .02), (0, 0, .035), WL, 0, tone=.85)
    for s in (-1, 1): a.box((.02, d, .12), (s*(w/2-.01), 0, .07), WL, 0); a.box((w-.03, .02, .10), (0, s*(d/2-.018), .064), WL, 0)
    return c
def g1(a):
    for x, m in ((-.98, "Paint_Red"), (-.33, "Paint_Orange"), (.33, "Leaf_Olive"), (.98, "Fabric_Plum")):
        c = tray(a, x); heap(a, .55, .61, .045, .085, m, 1); c.__exit__(None, None, None)
    a.box((.05, .02, .10), (-1.2, -.80, .87), WL, 0)
def g2(a):
    c = tray(a, -.98); [a.blob((.24, .24, .20), (-.14+.27*i, -.17+.30*j, .12), "Leaf_Green", 1, .12, tone=a.rng.uniform(.95, 1.25)) for i in range(2) for j in range(2)]; c.__exit__(None, None, None)
    c = tray(a, -.33)
    for i in range(7):
        x = -.23+.076*i; a.lathe([(0, 0), (.036, .03), (.03, .12), (0, .32)], "Paint_Orange", (x, .02+.02*(i % 2), .077), 6, (90, 0, a.rng.uniform(-6, 6)), a.rng.uniform(.92, 1.1)); a.lathe([(0, 0), (.035, .08), (0, .16)], "Leaf_Green", (x, .012+.02*(i % 2), .08), 4, (-80, 0, a.rng.uniform(-10, 10)))
    c.__exit__(None, None, None)
    c = tray(a, .33); heap(a, .55, .61, .045, .068, "Paint_Red", 1, sq=.85); c.__exit__(None, None, None)
    c = tray(a, .98); heap(a, .55, .61, .045, .076, "Wood_Light", 1, sq=.75, jit=.3); c.__exit__(None, None, None)
def g3(a):
    a.box((2.4, .26, .03), (0, -.12, 1.06), WO, .006); [a.box((.03, .22, .24), (x, -.12, .94), WO, 0) for x in (-1.1, 0, 1.1)]
    for i in range(7): a.cushion((.27, .17, .15), (-1.0+.333*i, -.12, 1.135), "Bread", 3, 1, r=(0, 0, 90+a.rng.uniform(-8, 8)), tone=a.rng.uniform(.9, 1.12))
    for i in range(3):          # pies
        x = -.22+.30*i; a.lathe([(0, 0), (.10, 0), (.135, .05), (.14, .065), (.115, .07), (0, .09)], "Bread", (x, -.62, .82), 12, tone=1.15); a.lathe([(0, 0), (.09, 0), (0, .016)], ("Fabric_Oxblood", "Paint_Orange", "Fabric_Oxblood")[i], (x, -.62, .892), 8)
    c = tray(a, -.95, .62, .42, -.60, .84); [a.blob((.17, .17, .13), (-.2+.2*i, -.09+.18*j, .10), "Bread", 1, .06, tone=a.rng.uniform(.9, 1.1)) for i in range(3) for j in range(2)]; c.__exit__(None, None, None)
    a.lathe([(0, 0), (.15, 0), (.19, .24), (.17, .24), (.14, .1), (0, .1)], WL, (.98, -.62, .82), 12)
    for i in range(5): t = i*1.26; a.tube([(.98+.06*cos(t), -.62+.06*sin(t), .90), (.98+.13*cos(t), -.62+.13*sin(t), 1.32)], [.034, .026], "Bread", 6, tone=1+.05*(i % 3))
def jar(a, x, y, z, m, lid="Fabric_Cream", r=.045, h=.11): a.lathe([(0, 0), (r, 0), (r, h), (0, h)], m, (x, y, z), 6); a.lathe([(0, 0), (r*1.1, 0), (r*.9, .025), (0, .025)], lid, (x, y, z+h-.004), 6)
def g4(a):
    a.box((1.3, .24, .20), (-.66, -.13, .915), WO, .006)
    for i in range(7): jar(a, -1.2+.18*i, -.13, 1.013, "Paint_Mustard", WL)
    for i in range(7): jar(a, -1.2+.18*i, -.36, .82, "Paint_Mustard" if i < 4 else "Fabric_Oxblood", WL if i < 4 else "Fabric_Cream")
    for i in range(5): jar(a, -1.05+.19*i, -.58, .82, "Fabric_Oxblood")
    for x, y, r, h, m in ((.32, -.32, .19, .12, "Fabric_Ochre"), (.32, -.32, .165, .10, "Bread"), (.80, -.28, .21, .13, "Bread"), (.80, -.28, .15, .09, "Fabric_Cream")):
        z = .82+(.118 if r in (.165, .15) else 0)+(.01 if r == .15 else 0); a.cyl(r, h, (x, y, z+h/2), m, 14, bevel=.015)
    for i, (x, m) in enumerate(((.12, "Bread"), (.42, "Fabric_Cream"), (.98, "Fabric_Ochre"))): a.prism([(0, 0), (.24, -.0), (.22, .10), (.0, .10)], .12, m, (x, -.70+.03*i, .836 if i < 2 else .815), .006, r=(0, 0, 12-10*i))
    a.box((.42, .22, .022), (.22, -.70, .828), WL, .005); 
def g5(a):
    for i, (x, y, z, m) in enumerate(((-1.05, -.58, .82, "Flower_Red"), (-.62, -.58, .82, "Fabric_Cream"), (-.19, -.58, .82, "Flower_Red"))):
        a.lathe([(0, 0), (.10, 0), (.135, .22), (.12, .22), (.11, .15), (0, .15)], "Metal_Zinc", (x, y, z), 10); a.blob((.30, .30, .22), (x, y, z+.27), "Leaf_Green", 1, .1)
        for k in range(1, 7): t = k*2*pi/5; q = 0 if k == 6 else .115; r = .05; a.lathe([(0, -.02), (r, .012), (r*.5, .035), (0, .02)], m, (x+q*cos(t), y+q*sin(t), z+.325+(.05 if k == 6 else 0)), 5, (0, 0, k*20), a.rng.uniform(.93, 1.1))
    c = tray(a, .72, 1.05, .62, -.46)
    for i in range(5):
        for j in range(2):
            with sub(a, (-.42+.21*i, -.04+.27*(j-.5), .06), rz=a.rng.uniform(-6, 6)):
                for k in (-.6, .6): a.tube([(k*.012, -.12, .03), (k*.035, .06, .05), (k*.055, .15, .055)], [.010, .042, .018], "Flower_Lavender", 5, tone=1+.1*k) if k > 0 else a.tube([(k*.012, -.12, .036), (k*.035, .06, .057), (k*.055, .15, .062)], [.010, .042, .018], "Flower_Lavender", 5, tone=.94)
    c.__exit__(None, None, None)
    for x, y in ((-.95, -.18), (-.48, -.18)):
        a.lathe([(0, 0), (.09, 0), (.12, .2), (0, .2)], "Metal_Zinc", (x, y, .82), 9)
        for k in range(5): lavender(a, (x+.05*cos(k*1.21), y+.05*sin(k*1.21), 1.01), .36, .13, .036, "Leaf_Green")
stall("market_stall_1", -5, "Fabric_Oxblood", "Fabric_Cream", g1, (3.06, 2.245, 2.6))
stall("market_stall_2", 10, "Fabric_Olive", "Fabric_Cream", g2, (3.2, 2.47, 2.6))
stall("market_stall_3", 5, "Paint_Mustard", "Fabric_Cream", g3, (3.06, 2.245, 2.6))
stall("market_stall_4", 25, "Fabric_Blue", "Fabric_Cream", g4, (3.47, 3.04, 2.6))
stall("market_stall_5", 30, "Paint_Lavender", "Fabric_Cream", g5, (3.51, 3.18, 2.6))
