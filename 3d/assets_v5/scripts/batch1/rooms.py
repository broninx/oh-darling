from b1 import *
import sys
def win(side, at, w, z, h): return dict(side=side, at=at, w=w, h=h, z=z, kind="window")
def door(side, at, w=1.0, h=2.15): return dict(side=side, at=at, w=w, h=h)
def window(a, side, at, w, h, z, room, mat, bars):
    """Kit window with a 6 cm inside sill, so that wall_curtains_closed hangs free in front of it."""
    a.window(side, at, w, h, z, room, mat=mat, bars=bars, sill=False); X, Y = room[0]/2, room[1]/2
    if side == "n": a.box((w+.16, .09, .04), (at, Y-.015, z-.012), mat, .01)
    else: a.box((.09, w+.16, .04), (-X+.015, at, z-.012), mat, .01)
which = sys.argv[1:] or ["home_ground", "home_first", "mayor_interior", "pr_agent_interior", "contractor_interior"]
S = (9.4, 8.9)
if "home_ground" in which:
    W, D = 9.0, 8.5; a = Asset("home_ground", "rooms", size=(9.4, 8.9, 4.3), tris=14000); wall = "Plaster_White"
    ops = [win("n", -1.3, 2.0, .85, 1.35), win("n", 2.0, 1.2, 1.1, 1.1), door("s", -2.35)]
    parts = [(-3.25, -.30, -1.7, -.18), (-.2, -.30, .45, -.18), (.44, 1.96, .56, 4.25), (.44, -.64, .56, .36), (.44, -2.44, .56, -1.84), (.44, -4.25, .56, -3.59), (.56, -2.10, 4.5, -1.98)]
    a.room(W, D, h=3.0, openings=ops, partitions=parts, wall=wall)
    a.planks(-3.3, -4.25, .5, 4.25, "Wood_Oak", along="y"); a.planks(-4.5, -4.25, -3.3, .17, "Wood_Oak", along="y")
    a.tiles(.5, -4.25, 4.5, 4.25, ["Ceramic_White", "Plaster_Blue"], s=.5)
    window(a, "n", -1.3, 2.0, 1.35, .85, (W, D), mat="Wood_Walnut", bars=(2, 2)); window(a, "n", 2.0, 1.2, 1.1, 1.1, (W, D), mat="Wood_Walnut", bars=(2, 1))
    a.trim(W, D, 2.86, .07, .035, "Paint_White")
    # stairs: 13 steps to the north, then the landing
    n = 13; run = (3.15-.16)/n; ri = 2.9/n
    a.solid([(-4.51, .16+i*run, -.03, -3.32, 3.2, (i+1)*ri-.03) for i in range(n)]+[(-4.51, 3.15, -.03, -3.32, 4.26, 2.87)], [], lambda nn, c: "Plaster_White")
    for i in range(n): a.box((1.22, run+.03, .036), (-3.90, .16+(i+.5)*run-.015, (i+1)*ri-.016), "Wood_Oak", .006, tone=1.0+.05*(i % 2))
    a.box((1.22, 1.10, .036), (-3.90, 3.70, 2.886), "Wood_Oak", .006)
    ang = math.degrees(math.atan2(ri, run)); y0, y1 = .10, 3.12; zz = lambda y: (y-.16)/run*ri
    x = -3.285
    a.box((.05, math.hypot(y1-y0, zz(y1)-zz(y0))-.02, .20), (x+.0, (y0+y1)/2+.06, (zz(y0)+zz(y1))/2+.10), "Wood_Walnut", .008, r=(ang, 0, 0))    # string
    a.box((.07, math.hypot(y1-y0, zz(y1)-zz(y0)), .06), (x, (y0+y1)/2, (zz(y0)+zz(y1))/2+1.0), "Wood_Walnut", .01, r=(ang, 0, 0), tone=1.08)
    a.box((.10, .10, 1.12), (x, y0, .56), "Wood_Walnut", .01); a.cyl(.055, .05, (x, y0, 1.14), "Wood_Walnut", seg=8)
    a.box((.09, .09, 1.18), (x, y1, 3.24), "Wood_Walnut", .01)
    a.box((.07, 1.10, .06), (x, 3.68, 3.79), "Wood_Walnut", .01, tone=1.08)
    for k in range(1, 12): y = y0+(y1-y0)*k/12; a.box((.035, .035, .90), (x, y, zz(y)+.56), "Wood_Walnut", 0)
    for y in (3.4, 3.68, 3.96): a.box((.035, .035, .93), (x, y, 3.34), "Wood_Walnut", 0)
    a.box((.05, 1.10, .16), (x, 3.68, 2.83), "Wood_Walnut", .008)
    a.collide_room(W, D, 3.0, openings=ops, partitions=parts)
    for i in range(4): a.collide_box((1.2, 4.1-i*.75, .72), (-3.9, 4.26-(4.1-i*.75)/2, .36+.72*i))
    a.done()
if "home_first" in which:
    W, D = 9.0, 8.5; a = Asset("home_first", "rooms", size=(9.4, 8.9, 3.25), tris=14000)
    ops = [win("n", 1.54, 2.12, .75, 1.6)]; hx = -3.3; hole = (-4.5, .17, hx, 3.15)
    parts = [(-4.5, -.81, -3.3, -.69), (-2.1, -.81, -1.66, -.69), (-1.66, 2.75, -1.54, 4.25), (-1.66, -4.25, -1.54, 1.55)]
    a.room(W, D, h=3.0, openings=ops, partitions=parts, wall="Plaster_White", floor_holes=[hole])
    a.planks(-1.6, -4.25, 4.5, 4.25, "Wood_Oak", along="x"); a.planks(hx, -.75, -1.6, 4.25, "Wood_Oak", along="y")
    a.planks(-4.5, -.75, hx, .17, "Wood_Oak", along="y"); a.planks(-4.5, 3.15, hx, 4.25, "Wood_Oak", along="y")
    a.tiles(-4.5, -4.25, -1.6, -.75, ["Ceramic_White", "Plaster_Blue"], s=.48)
    window(a, "n", 1.54, 2.12, 1.6, .75, (W, D), mat="Wood_Walnut", bars=(2, 2)); a.trim(W, D, 2.86, .07, .035, "Paint_White")
    a.box((1.24, 3.02, .02), (-3.90, 1.66, -.236), "Cut", 0)
    a.box((1.21, .25, .05), (-3.90, 3.03, -.18), "Wood_Oak", 0)
    R_ = "Wood_Walnut"; x = hx+.045
    a.box((.07, 3.02, .05), (x-.03, 1.66, -.005+.0), R_, .008); a.box((1.22, .07, .05), (-3.9, .15, -.005), R_, .008); a.box((1.22, .06, .04), (-3.9, 3.165, -.008), R_, .008)
    for y in (.13, 3.15): a.box((.10, .10, 1.06), (x, y, .53), R_, .01); a.box((.12, .12, .03), (x, y, 1.07), R_, .008)
    a.box((.07, 2.96, .055), (x, 1.64, .955), R_, .01, tone=1.08); a.box((1.20, .07, .055), (-3.90, .13, .955), R_, .01, tone=1.08)
    for k in range(1, 15): a.box((.032, .032, .95), (x, .13+3.02*k/15, .475), R_, 0)
    for k in range(1, 6): a.box((.032, .032, .95), (-4.5+1.24*k/6, .13, .475), R_, 0)
    a.collide_room(W, D, 3.0, openings=ops, partitions=parts); a.collide_box((.1, 3.1, 1.0), (x, 1.64, .5)); a.collide_box((1.24, .1, 1.0), (-3.9, .13, .5))
    a.done()
if "mayor_interior" in which:
    W, D = 10.0, 8.5; a = Asset("mayor_interior", "rooms", size=(10.4, 8.9, 3.45), tris=14000)
    ops = [win("n", -3, 1.6, .95, 1.6), win("n", 2, 1.6, .95, 1.6), win("w", -.3, 1.6, .95, 1.6), door("e", -2.4)]
    parts = [(-5, .94, -3.4, 1.06), (-2.4, .94, 1.4, 1.06), (2.4, .94, 5, 1.06), (-1.06, 1.06, -.94, 4.25), (-2.86, -4.25, -2.74, -2.9), (-5, -1.66, -2.74, -1.54)]
    a.room(W, D, h=3.2, openings=ops, partitions=parts, wall="Plaster_Cream", wainscot=("Paint_Navy", 1.1), skirt="Wood_Dark")
    n0 = len(a.tones)
    a.planks(-5, 1.0, -1.0, 4.25, "Wood_Walnut", along="y", w=.25, vary=.12); a.planks(-1.0, 1.0, 5, 4.25, "Wood_Walnut", along="y", w=.25, vary=.12)
    a.planks(-5, -1.6, 5, 1.0, "Wood_Walnut", along="x", w=.25, vary=.12); a.planks(-2.8, -4.25, 5, -1.6, "Wood_Walnut", along="x", w=.25, vary=.12)
    for i in range(n0, len(a.tones)): a.tones[i] *= .74          # dark walnut: the black-brown furniture stays visible on it
    a.tiles(-5, -4.25, -2.8, -1.6, ["Ceramic_White", "Stone_Dark"], s=.44)
    for s, at in (("n", -3), ("n", 2), ("w", -.3)): window(a, s, at, 1.6, 1.6, .95, (W, D), mat="Paint_White", bars=(2, 3))
    a.trim(W, D, 1.12, .06, .05, "Wood_Dark", ops); a.trim(W, D, 3.09, .12, .07, "Paint_White"); a.trim(W, D, 2.98, .025, .03, "Metal_Brass", bevel=0)
    for x in (-4.55, -1.45, -.55, 4.55): a.box((.24, .035, 1.74), (x, 4.238, 2.06), "Paint_White", .01)           # equal wall panels
    for y in (3.9, -3.9): a.box((.035, .24, 1.74), (-4.988, y, 2.06), "Paint_White", .01)
    a.collide_room(W, D, 3.2, openings=ops, partitions=parts); a.done()
if "pr_agent_interior" in which:
    W, D = 8.0, 8.0; a = Asset("pr_agent_interior", "rooms", size=(8.4, 8.4, 3.25), tris=14000)
    ops = [win("n", -2.1, 1.7, .8, 1.55), win("n", 1.9, 1.7, .8, 1.55), door("s", -1.5)]
    parts = [(-4, .54, -1.6, .66), (-.6, .54, 1.2, .66), (2.2, .54, 4, .66), (-.26, .66, -.14, 4), (1.94, -4, 2.06, -2.9), (1.94, -1.94, 4, -1.82)]
    a.room(W, D, h=3.0, openings=ops, partitions=parts, wall="Plaster_Rose", skirt="Paint_White")
    a.planks(-4, -4, 2, .6, "Wood_Light", along="x"); a.planks(2, -1.88, 4, .6, "Wood_Light", along="x"); a.planks(-4, .6, -.2, 4, "Wood_Light", along="y"); a.planks(-.2, .6, 4, 4, "Wood_Light", along="y")
    a.tiles(2, -4, 4, -1.88, ["Ceramic_White", "Plaster_Rose"], s=.4)
    for x in (-2.1, 1.9): window(a, "n", x, 1.7, 1.55, .8, (W, D), mat="Paint_White", bars=(3, 1))
    a.trim(W, D, 2.90, .10, .06, "Paint_White"); a.trim(W, D, 2.45, .035, .03, "Metal_Brass", ops, bevel=0)
    for y in (-2.9, -1.5, -.1, 2.35):                                                                             # frame mouldings, west wall
        for dy, dz, sy, sz in ((-.5, 0, .04, 1.72), (.5, 0, .04, 1.72), (0, -.84, .97, .04), (0, .84, .97, .04)): a.box((.03, sy, sz), (-3.99, y+dy, 1.35+dz), "Paint_White", 0)
    a.collide_room(W, D, 3.0, openings=ops, partitions=parts); a.done()
if "contractor_interior" in which:
    W, D = 8.5, 8.0; a = Asset("contractor_interior", "rooms", size=(8.9, 8.4, 3.25), tris=14000); L = "Wood_Light"
    ops = [win("n", -2.1, 1.6, .9, 1.4), win("n", 2.1, 1.6, .9, 1.4), win("w", -1.6, 1.6, .9, 1.4), door("e", -1.5)]
    parts = [(-4.25, .74, -2.2, .86), (-1.2, .74, 1.2, .86), (-.06, .86, .06, 4), (2.2, .74, 4.25, .86)]
    a.room(W, D, h=3.0, openings=ops, partitions=parts, wall="Plaster_Olive", skirt=L)
    a.planks(-4.25, .8, 0, 4, "Wood_Oak", along="y", w=.24, vary=.12); a.tiles(0, .8, 4.25, 4, "Stone_Light", s=.4)
    a.tiles(-4.25, -4, -.9, .8, ["Stone_Light", "Terracotta"], s=.45)
    a.planks(-.9, -2.35, 4.25, .8, "Wood_Oak", along="x", w=.24, vary=.12); a.planks(-.9, -4, 1.6, -2.35, "Wood_Oak", along="x", w=.24, vary=.12); a.tiles(1.6, -4, 4.25, -2.35, "Stone_Grey", s=.82)
    for s, at in (("n", -2.1), ("n", 2.1), ("w", -1.6)): window(a, s, at, 1.6, 1.4, .9, (W, D), mat=L, bars=(2, 2))
    for x in (-4.0, 0, 4.0): a.box((.16, .06, 2.86), (x, 3.971, 1.56), L, .01, tone=.93)                        # raw wood posts and beam
    for y in (-3.7, .8, 3.7): a.box((.06, .16, 2.86), (-4.221, y, 1.56), L, .01, tone=.93)
    a.trim(W, D, 2.88, .18, .09, L)
    poly_ = [(.62, 1.35), (1.02, 1.25), (1.12, 1.75), (.98, 2.2), (.66, 2.1), (.52, 1.7)]; front(a, poly_, 4.004, .012, "Plaster_Grey", 1.12)      # patch, not painted yet
    a.collide_room(W, D, 3.0, openings=ops, partitions=parts); a.done()
