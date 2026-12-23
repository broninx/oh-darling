from bld import *
h = House("town_hall", W=20.6, D=14.2, eave=12.6, brick="Brick_Red", roof="Paint_Navy", centre=(0, 2.7), rz=0, plinth=.92); a = h.a; W, D = h.W, h.D; Z0 = .92; F = 3.85
a.max_mats = 20; h.home()
a.box((W, D, 12.6), (0, 0, 6.3), "Brick_Red", 0, tone=1); a.box((W+.3, D+.3, Z0), (0, 0, Z0/2), "Stone_Grey", .04)
for k in (1, 2): a.box((W+.24, D+.24, .24), (0, 0, Z0+F*k), LS, .03)
a.box((W+.4, D+.4, .3), (0, 0, 12.15), LS, .03); a.box((W+1.0, D+1.0, .32), (0, 0, 12.6), LS, .05); a.box((W+.7, D+.7, .2), (0, 0, 12.4), "Paint_White", .03)
n = 22; hh = (12.0-Z0)/n
for sx in (-1, 1):
    for sy in (-1, 1):
        for i in range(n):
            q = (.95, .6) if i % 2 else (.6, .95); a.box((*q, hh-.07), (sx*(W/2-q[0]/2+.06), sy*(D/2-q[1]/2+.06), Z0+hh*(i+.5)), LS, 0)
us = {"f": (-9.0, -7.1, -5.2, 5.2, 7.1, 9.0), "b": (-8.6, -5.2, -1.75, 1.75, 5.2, 8.6), "l": (-5.4, -2.7, 0, 2.7, 5.4)}; us["r"] = us["l"]
for sd, L in us.items():
    for u in L:
        for k in range(3): h.win(sd, u, Z0+F*k+1.0, 1.15, 2.05, lit=a.rng.random() < .4, lite=True, bars=(2, 3), frame="Paint_White")
for u in (-2.6, 0, 2.6): h.win("f", u, Z0+2*F+1.0, 1.15, 2.05, lit=True, lite=True, bars=(2, 3))
# roof: hipped, exact rows
rows = 9; h.home(); w0, d0, w1, d1 = W+.8, D+.8, 11.5, 6.2; z0, z1 = 12.74, 15.9
for i in range(rows):
    t, t2 = i/rows, (i+1)/rows; g = lambda A, B, t: A+(B-A)*t
    frus(a, g(w0, w1, t)+.12, g(d0, d1, t)+.12, g(w0, w1, t2)+.05, g(d0, d1, t2)+.05, g(z0, z1, t)-.02, g(z0, z1, t2), "Paint_Navy", tone=1+(.06 if i % 2 else -.05))
for _ in range(46):                            # loose tone tiles on the front and side slopes
    i = a.rng.randrange(1, rows-1); t = (i+.5)/rows; sd = a.rng.choice("flrb"); ln, off = (g(w0, w1, t), g(d0, d1, t)/2) if sd in "fb" else (g(d0, d1, t), g(w0, w1, t)/2)
    run = ((d0-d1) if sd in "fb" else (w0-w1))/2; an = math.degrees(math.atan2(z1-z0, run))
    h.home(); a.xf = h.B @ rot(z={"f": 0, "b": 180, "l": -90, "r": 90}[sd]) @ Matrix.Translation((a.rng.uniform(-ln/2+.8, ln/2-.8), -off-.03, g(z0, z1, t)+.02)); a.box((a.rng.uniform(.4, .9), .34, .09), (0, 0, 0), "Paint_Navy", 0, r=(an, 0, 0), tone=a.rng.choice((.8, 1.16, 1.24)))
h.home(); a.box((w1+.25, d1+.25, .2), (0, 0, z1+.02), "Paint_White", .03)
for u in (-6.6, 6.6):                          # dormers
    h.on("f", u, 12.9, -1.5); a.box((1.5, 2.2, 1.5), (0, .3, .75), "Paint_White", .03); a.box((.9, .06, .95), (0, -.81, .8), "Glow_Window", 0); a.box((.05, .1, .95), (0, -.82, .8), "Paint_White", 0); a.box((.9, .09, .05), (0, -.82, .82), "Paint_White", 0); a.prism([(-.95, 1.45), (.95, 1.45), (0, 2.1)], 2.5, "Paint_Navy", (0, .3, 0), .03)
# clock tower
h.home(); T = 5.0; a.box((T+.6, T+.6, .5), (0, 0, 16.2), LS, .05); a.box((T, T, 4.4), (0, 0, 18.4), "Brick_Red", 0, tone=1)
for sx in (-1, 1):
    for sy in (-1, 1):
        for i in range(9):
            q = (.75, .5) if i % 2 else (.5, .75); a.box((*q, .4), (sx*(T/2-q[0]/2+.06), sy*(T/2-q[1]/2+.06), 16.7+.455*i), LS, .02)
a.box((T+.5, T+.5, .25), (0, 0, 20.62), "Paint_White", .03); a.box((T+.9, T+.9, .3), (0, 0, 20.86), LS, .05)
for k in range(4):
    a.xf = h.B @ rot(z=90*k) @ Matrix.Translation((0, -T/2, 18.55)); a.cyl(1.65, .2, (0, 0, 0), "Metal_Brass", 32, bevel=.04, r=(90, 0, 0)); a.cyl(1.45, .06, (0, -.10, 0), "Glow_Window", 32, r=(90, 0, 0))
    for m in range(12): an = R(30*m); a.box((.09, .05, .26 if m % 3 else .4), (math.sin(an)*1.2, -.14, math.cos(an)*1.2), "Paint_Black", 0, r=(0, 30*m, 0))
    a.layer("hands"); a.box((.12, .04, .8), (0, -.18, .3), "Paint_Black", .01); a.box((.08, .04, 1.15), (0, -.225, .5), "Paint_Black", .01); a.cyl(.11, .15, (0, -.20, 0), "Metal_Brass", 10, r=(90, 0, 0)); a.layer("")
h.home(); a.cyl(2.35, .3, (0, 0, 21.1), LS, 24, bevel=.05); a.cyl(1.45, 1.6, (0, 0, 21.9), "Paint_Navy", 20)
for k in range(10): an = R(36*k); a.cyl(.16, 1.45, (1.85*math.cos(an), 1.85*math.sin(an), 21.92), "Paint_White", 8, top=.13); a.box((.42, .42, .12), (1.85*math.cos(an), 1.85*math.sin(an), 21.28), LS, 0, r=(0, 0, 36*k))
a.cyl(2.25, .28, (0, 0, 22.75), "Paint_White", 24, bevel=.05)
a.lathe([(0, 22.8), (1.98, 22.8), (2.0, 23.0), (1.86, 23.6), (1.45, 24.15), (.8, 24.55), (.28, 24.7), (.26, 25.0), (.34, 25.05), (.2, 25.2), (.05, 25.3), (.04, 25.8), (0, 25.82)], "Metal_Brass", seg=20, tone=1.1)
for k in range(10): an = 36*k; a.xf = h.B @ rot(z=an); a.tube([(2.0, 0, 23.0), (1.87, 0, 23.6), (1.46, 0, 24.16), (.8, 0, 24.56)], .05, "Metal_Brass", 5, tone=.85)
# portico
h.on("f"); PW, PD = 9.0, 3.3
a.box((PW+.4, PD, Z0-.02), (0, -PD/2+.05, (Z0-.02)/2), LS, .03)
for i in range(5): hz = Z0*(5-i)/6; a.box((PW-1.2-.01*i, .38*(i+1)+.03*i, hz), (0, -PD-.19*(i+1)+.04+.015*i, hz/2), LS, .025)
for x in (-1, 1): a.box((.75, 2.1, Z0+.25), (x*(PW/2-.35), -PD-.95, (Z0+.25)/2), LS, .03)
a.box((1.9, PD-.1, .03), (0, -PD/2, Z0-.005), "Fabric_Oxblood", 0)
for i in range(5): hz = Z0*(5-i)/6; a.box((1.9, .38, .03), (0, -PD-.38*i-.15, hz+.008), "Fabric_Oxblood", 0); a.box((1.9, .03, Z0/6), (0, -PD-.38*i+.025, hz+Z0/12-.0), "Fabric_Oxblood", 0)
CH = 6.6
for x in (-3.9, -2.35, -1.2, 1.2, 2.35, 3.9):
    a.box((.86, .86, .22), (x, -PD+.55, Z0+.1), LS, .02); a.lathe([(0, 0), (.36, 0), (.38, .1), (.32, .2), (.33, 2.2), (.27, CH-.35), (.36, CH-.2), (.38, CH-.1), (0, CH-.1)], "Paint_White", (x, -PD+.55, Z0+.2), 14); a.box((.86, .86, .2), (x, -PD+.55, Z0+CH+.18), "Paint_White", .02)
zt = Z0+CH+.25; a.box((PW+.2, PD+.1, .62), (0, -PD/2+.02, zt+.3), "Paint_White", .03); a.box((PW+.7, PD+.4, .2), (0, -PD/2-.05, zt+.68), LS, .03)
a.prism([(-PW/2-.1, zt+.76), (PW/2+.1, zt+.76), (0, zt+2.5)], PD+.05, "Paint_White", (0, -PD/2+.02, 0), .02)
an = math.degrees(math.atan2(1.74, PW/2+.1)); L = math.hypot(1.74, PW/2+.1)+.45
for x in (-1, 1): a.box((L, PD+.55, .16), (x*(PW/4+.12), -PD/2-.06, zt+1.72), "Paint_Navy", .02, r=(0, x*an, 0), tone=1+.03*x)
a.cyl(.55, .16, (0, -PD-.05, zt+1.38), "Metal_Brass", 20, bevel=.03, r=(90, 0, 0)); a.cyl(.36, .1, (0, -PD-.14, zt+1.38), "Fabric_Oxblood", 16, r=(90, 0, 0))
for k in range(12): a.box((.07, .08, .22), (.68*math.sin(R(30*k)), -PD-.03, zt+1.38+.68*math.cos(R(30*k))), "Metal_Brass", 0, r=(0, 30*k, 0))
h.occ["f"] = []; h.door("f", 0, "Fabric_Oxblood", w=2.2, h=3.2, z=Z0, canopy=None, steps=False, light=False, frame="Paint_White"); h.on("f", 0, Z0); a.layer("door"); a.box((.05, .06, 3.1), (0, -.06, 1.58), "Metal_Brass", 0); a.layer("")
for x in (-2.35, 2.35): h.win("f", x, Z0+1.0, 1.1, 2.3, lit=True, lite=True); h.win("f", x, Z0+F+1.0, 1.1, 2.0, lit=False, lite=True)
# exact garden: 3 cones on each side, flags
h.on("f")
for s in (-1, 1):
    a.box((4.9, 1.0, .5), (s*7.4, -1.5, .25), LS, .03); a.box((4.6, .74, .06), (s*7.4, -1.5, .49), "Soil", 0)
    for k in range(3):
        x = s*(5.9+1.5*k); a.cyl(.42, .75, (x, -1.5, .86), "Leaf_Dark", 12, top=.33, bevel=.03); a.cyl(.33, .65, (x, -1.5, 1.5), "Leaf_Dark", 12, top=.22, bevel=.03, tone=1.1); a.cyl(.22, .6, (x, -1.5, 2.05), "Leaf_Dark", 12, top=.05, tone=1.2)
    a.cyl(.06, 5.2, (s*5.6, -4.2, 2.6), "Metal_Brass", 8); a.cyl(.25, .16, (s*5.6, -4.2, .08), LS, 12); a.box((1.3, .04, .85), (s*5.6+.68, -4.2, 4.6), "Fabric_Oxblood", 0, r=(0, 4, 0)); a.box((.3, .06, .3), (s*5.6+.68, -4.2, 4.6), "Metal_Brass", 0, r=(0, 45, 0))
h.home(); a.collide_box((W, D, 13)); a.collide_box((T, T, 9), (0, 0, 17)); h.on("f"); a.collide_box((PW+.4, PD, Z0), (0, -PD/2, Z0/2)); [a.collide_box((.8, .8, 7), (x, -PD+.55, 4.4)) for x in (-3.9, -2.0, 2.0, 3.9)]
[a.collide_box((4.9, 1.0, 2), (s*7.4, -1.5, 1)) for s in (-1, 1)]; [a.collide_box((PW-1.4, .38, Z0*(5-i)/6), (0, -PD-.38*i-.19, Z0*(5-i)/12)) for i in range(5)]
a.done()
