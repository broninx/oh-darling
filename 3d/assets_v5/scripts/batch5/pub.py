from bld import *
h = House("neon_padma", W=18.4, D=14.7, eave=7.2, ridge=12.2, brick="Brick_Red", roof="Slate_Blue", storey=3.75, rz=98.1, centre=(0, 0), trim="Wood_Oak"); a = h.a; h.body()
a.max_mats = 20
def bays(sd, n, skip=()):                     # timber ground floor with amber windows
    w = h.wid(sd)-1.4; c = w/n; h.occ[sd].append((0, 1.8, w+2, 4.2)); h.on(sd)
    a.box((w+.2, .14, 3.2), (0, -.03, 1.62), "Paint_Teal", .02); a.box((w+.5, .4, .5), (0, -.08, 3.42), "Paint_Teal", .03, tone=1.12); a.box((w+.7, .5, .1), (0, -.1, 3.72), "Wood_Oak", .02)
    for i in range(n+1): a.box((.26, .3, 3.2), (-w/2+c*i, -.1, 1.6), "Wood_Oak", .025); a.box((.36, .4, .3), (-w/2+c*i, -.1, .145), "Wood_Walnut", .02); a.box((.36, .36, .18), (-w/2+c*i, -.105, 3.08), "Wood_Walnut", .02)
    for i in range(n):
        if i in skip: continue
        u = -w/2+c*(i+.5); g = c-.36; a.box((g, .06, 1.95), (u, -.1, 1.95), "Glow_Window", 0); a.box((g, .1, .75), (u, -.09, .55), "Wood_Oak", .02, tone=.9)
        for x in (-g/4, g/4): a.box((g*.38, .05, .45), (u+x, -.145, .56), "Wood_Walnut", .015)
        for z in (.99, 2.4, 2.93): a.box((g, .13, .07), (u, -.12, z), "Wood_Walnut", 0)
        for x in (-g/6, g/6): a.box((.05, .11, 1.9), (u+x, -.12, 1.95), "Wood_Walnut", 0)
        for k, m in enumerate(("Glass_Amber", "Paint_Teal", "Fabric_Plum")): a.box((g/3-.07, .03, .42), (u+(k-1)*g/3, -.14, 2.665), m if m != "Glass_Amber" else "Paint_Orange", 0)
bays("f", 7, (3,)); bays("l", 5); bays("r", 5); bays("b", 7)
h.occ["f"] = h.occ["f"][:1]; h.door("f", 0, "Wood_Walnut", w=1.5, h=2.35, z=.34, canopy=None, frame="Wood_Oak", light=False)
h.on("f")
for x in (-1.25, 1.25): a.box((.2, .22, .34), (x, -.38, 2.45), "Glow_Warm", .03); a.box((.28, .3, .06), (x, -.38, 2.65), "Metal_Iron", .01); a.box((.06, .3, .06), (x, -.2, 2.69), "Metal_Iron", 0)
a.max_mats = 22; a.layer("neon"); a.box((6.3, .264, .85), (0, -.2385, 3.433), "Wood_Dark", .02); a.text("THE NEON PADMA", .62, .06, "Neon_Pink", (0, -.40, 3.42))
for k in range(9):                             # lotus above the door
    t = (k-4)*20; L = 1.15-.06*abs(k-4); m = "Neon_Pink" if k % 2 == 0 else "Neon_Violet"
    a.at(); h.on("f", 0, 4.35, .106); a.xf = a.xf @ rot(y=t); a.tube([(0, 0, .1), (-.16, 0, L*.5), (0, 0, L), (.16, 0, L*.5)], .032, m, 5, closed=True)
h.on("f", 0, 4.3, .12); a.tube([(-.85, 0, .06), (-.4, 0, -.08), (.4, 0, -.08), (.85, 0, .06)], .035, "Neon_Teal", 5)
a.layer(""); h.on("f", 0, 4.75); a.box((2.7, .14, 1.55), (0, 0, .05), "Wood_Dark", .03)
h.occ["f"].append((0, 4.9, 3.2, 2))
for u in (-7.4, -4.9, -2.6, 2.6, 4.9, 7.4): h.win("f", u, 4.75, 1.05, 1.5, lit=u in (-4.9, 2.6), shut="Paint_Teal", lite=True)
for u in (-6.5, -2.2, 2.2, 6.5): h.win("b", u, 4.75, 1.05, 1.5, lite=True)
for sd in "lr":
    for u in (-4.4, 0, 4.4): h.win(sd, u, 4.75, 1.05, 1.5, lit=u == 0, shut="Paint_Teal", lite=True)
    for u in (-1.6, 1.6): h.win(sd, u, 8.1, .9, 1.25, lite=True)
h.bricks(12, lo=4.3); h.roof((-.18, .7), odd=30)
h.on("f")
for x in (-8.2, -5.2, 5.2, 8.2):
    a.lathe([(0, 0), (.3, 0), (.38, .55), (.33, .6), (.3, .52), (0, .52)], "Terracotta", (x, -.75, 0), 12)
    for k in range(7): a.leaf((x, -.75, .5), a.rng.uniform(.7, 1.0), .24, "Leaf_Green" if k % 2 else "Leaf_Olive", az=k*51+10, tilt=70, droop=70)
h.solid_col(); a.done()
