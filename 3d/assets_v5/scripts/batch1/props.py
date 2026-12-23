from b1 import *
# --- pill organizer
a = Asset("pill_organizer", "decor", size=(.22, .08, .04), tris=300, ao=.25)
a.box((.22, .078, .026), (0, 0, .013), "Paint_White", .004)
for i in range(7):
    x = -.0915+.0305*i
    if i == 3:
        a.box((.025, .052, .003), (x, .0, .0265), "Fabric_Charcoal", 0); a.box((.027, .005, .034), (x, .032, .040), "Paint_Blue", 0, r=(-12, 0, 0), tone=1.15)
        a.box((.012, .010, .008), (x-.004, -.012, .031), "Paint_Red", 0, r=(0, 0, 20)); a.box((.012, .010, .008), (x+.004, .008, .031), "Paint_White", 0, r=(0, 0, -25))
    else: a.box((.027, .062, .008), (x, 0, .029), "Paint_Blue", .002 if 0 else 0, tone=1.0+.08*(i % 2))
a.done()
# --- answering machine
a = Asset("answering_machine", "decor", size=(.26, .2, .12), tris=400, ao=.3); K = "Paint_Black"
a.prism([(-.10, 0), (.10, 0), (.10, .072), (-.10, .038)], .26, K, bevel=.006, r=(0, 0, 90), tone=1.5)
def top(y): return .038+(y+.10)/.2*.034
rx = math.degrees(math.atan2(.034, .2))
def on(sx, sy, h, x, y, m, tone=None, up=0): a.box((sx, sy, h), (x, y, top(y)+h/2-.003+up), m, 0, r=(rx, 0, 0), tone=tone)
on(.11, .085, .010, .055, .035, "Glass_Dark", 1.3); on(.075, .03, .009, .055, .035, "Paper", up=.004)                  # tape window
for k in range(3): on(.028, .022, .012, .015+.036*k, -.055, "Paint_White", .95)
for y in (-.065, .065): on(.052, .05, .03, -.085, y, K, 1.3)
a.box((.042, .19, .026), (-.085, 0, .094), K, .008, r=(rx, 0, 0), tone=1.7)                                     # handset
a.layer("light"); a.cyl(.011, .014, (.118, -.055, top(-.055)+.003), "Paint_Red", seg=8, r=(rx, 0, 0), tone=1.2); a.layer("")
a.done()
# --- alarm clock
a = Asset("alarm_clock", "decor", size=(.12, .07, .15), tris=300, ao=.25)
a.cyl(.054, .046, (0, 0, .066), "Paint_Teal", seg=14, r=(90, 0, 0), bevel=0); a.cyl(.045, .008, (0, -.0245, .066), "Paint_White", seg=14, r=(90, 0, 0))
a.box((.006, .004, .032), (0, -.030, .078), "Paint_Black", 0); a.box((.022, .004, .007), (.0142, -.0305, .066), "Paint_Black", 0)
for s in (-1, 1):
    a.lathe([(0, 0), (.026, 0), (.021, .016), (0, .024)], "Metal_Brass", (s*.034, 0, .114), seg=8, r=(0, s*28, 0)); a.box((.013, .02, .03), (s*.034, 0, .013), "Metal_Brass", 0, r=(0, -s*22, 0))
a.tube([(-.03, 0, .13), (-.015, 0, .149), (.015, 0, .149), (.03, 0, .13)], .0045, "Metal_Brass", seg=4)
a.box((.024, .024, .024), (0, .03, .066), "Metal_Brass", 0)
a.done()
# --- suitcase
a = Asset("suitcase_open", "decor", size=(.75, .6, .5), tris=700); L = "Leather_Brown"
def tray(a, w, h, d, t=.02):
    """Shell in local axes: back plate in the xz plane at y=0, sides go to -Y."""
    a.box((w, t, h), (0, -t/2, h/2), L, .006)
    for s in (-1, 1): a.box((t, d, h-.008), (s*(w/2-t/2-.003), -d/2-.004, h/2), L, 0, tone=.95); a.box((w-.014, d-.006, t), (0, -d/2-.003, h/2+s*(h/2-t/2-.008)), L, 0, tone=1.03)
a.at((0, .165, 0), rx=0); a.at((0, -.285, .0)); 
a.box((.75, .42, .02), (0, .21, .010), L, .006)
for y in (.012, .408): a.box((.746, .02, .17), (0, y, .090), L, .006, tone=1.04)
for s in (-1, 1): a.box((.02, .40, .168), (s*.361, .21, .089), L, .006, tone=.95)
a.box((.70, .38, .05), (0, .21, .04), "Fabric_Cream", 0)
a.box((.31, .30, .07), (-.18, .21, .095), "Fabric_Blue", .012, r=(0, 0, 3)); a.box((.29, .27, .045), (-.17, .205, .148), "Fabric_Cream", .012, r=(0, 0, -4))
a.box((.29, .20, .10), (.17, .27, .11), "Fabric_Olive", .012, r=(0, 0, -3)); a.cushion((.27, .12, .10), (.17, .10, .115), "Fabric_Oxblood", puff=3.5, cuts=1, r=(0, 0, 5))
a.tube([(-.07, -.004, .10), (-.06, -.022, .10), (.06, -.022, .10), (.07, -.004, .10)], .011, "Metal_Brass", seg=5)
a.at((0, .145, .165), rx=-20); tray(a, .75, .345, .085); a.box((.70, .012, .30), (0, -.024, .172), "Fabric_Cream", 0, tone=.92)
for x in (-.18, .18): a.box((.03, .008, .292), (x, -.031, .172), "Metal_Brass", 0)
a.at(); a.collide_box((.75, .6, .3)); a.done()
# --- award shelf
a = Asset("wall_award_shelf", "decor", size=(1.2, .3, .45), tris=1000, ground=False); B = "Metal_Brass"
z0 = -.115
a.box((1.20, .30, .035), (0, -.15, z0-.0175), "Wood_Dark", .008, tone=1.25); a.box((1.14, .02, .07), (0, -.01, z0-.065), "Wood_Dark", 0)
for s in (-1, 1): a.prism([(-.02, -.02), (-.02, -.11), (-.05, -.11), (-.24, -.045), (-.24, -.02)], .03, "Wood_Dark", (s*.45, 0, z0), r=(0, 0, 90), bevel=0)
def cup(x, k):
    a.box((.09, .09, .045), (x, -.15, z0+.020), "Wood_Dark", 0, tone=1.5)
    a.lathe([(0, .035), (.035, .035), (.012, .06), (.012, .11*k), (.045, .15*k), (.058, .25*k), (.050, .25*k), (0, .19*k)], B, (x, -.15, z0), seg=10)
    for s in (-1, 1): a.tube([(x+s*.047, -.15, z0+.235*k), (x+s*.085, -.15, z0+.21*k), (x+s*.045, -.15, z0+.155*k)], .007, B, seg=4)
for s in (-1, 1): cup(s*.50, 1.32); cup(s*.32, 1.0)
a.box((.24, .13, .05), (0, -.15, z0+.022), "Wood_Dark", 0, tone=1.5)          # pig, side view: looks to the right
pz = z0+.045
a.blob((.17, .095, .10), (-.008, -.15, pz+.075), B, sub=1, rough=.0); a.blob((.075, .075, .075), (.075, -.15, pz+.09), B, sub=1, rough=0)
a.cyl(.017, .03, (.115, -.15, pz+.085), B, seg=6, r=(0, 90, 0))
for x in (-.055, .04):
    for y in (-.176, -.124): a.box((.022, .022, .05), (x, y, pz+.02), B, 0)
for y in (-.170, -.130): a.box((.022, .018, .03), (.068, y, pz+.13), B, 0, r=(0, 20, 0))
a.done()
# --- portrait
a = Asset("wall_mayor_portrait", "decor", size=(.9, .07, 1.15), tris=500, ground=False)
for s in (-1, 1):
    a.box((.09, .07, 1.15), (s*.405, -.035, 0), B, .012); a.box((.736, .066, .09), (0, -.0335, s*.53), B, .012, tone=1.05)
    a.box((.02, .05, .97), (s*.352, -.025, 0), "Wood_Dark", 0); a.box((.70, .042, .02), (0, -.026, s*.477), "Wood_Dark", 0)
a.box((.74, .018, 1.0), (0, -.012, 0), "Paint_Teal", 0, tone=.75)
front(a, [(-.34, -.48), (.34, -.48), (.32, -.20), (.20, -.09), (.08, -.05), (-.08, -.05), (-.20, -.09), (-.32, -.20)], -.020, .006, "Paint_Navy", .9)
front(a, [(-.10, -.055), (0, -.36), (.10, -.055)], -.0225, .006, "Paint_White")
front(a, [(-.022, -.08), (0, -.095), (.022, -.08), (.03, -.30), (0, -.345), (-.03, -.30)], -.0265, .005, "Fabric_Oxblood", 1.1)
front(a, [(-.055, -.09), (.055, -.09), (.065, .06), (-.065, .06)], -.024, .006, "Plaster_Rose", .88)
front(a, disc(0, .13, .15, 12, .84, 1.12), -.0255, .009, "Plaster_Rose", 1.12)
front(a, [(.01, -.02), (.09, .03), (.125, .13), (.12, .24), (.04, .24)], -.0275, .0085, "Plaster_Rose", .97)       # shade side
front(a, [(-.14, .12), (-.115, .20), (-.04, .235), (.06, .215), (.115, .19), (.14, .11), (.155, .22), (.12, .30), (.03, .335), (-.07, .325), (-.145, .27), (-.155, .19)], -.030, .009, "Metal_Zinc", 1.35)
for s in (-1, 1): a.box((.045, .005, .014), (s*.055, -.0350, .16), "Wood_Dark", 0)
front(a, [(-.06, .035), (0, .022), (.06, .035), (.035, .008), (-.035, .008)], -.0325, .005, "Paint_White")            # smile
a.done()
# --- model house
a = Asset("model_house", "decor", size=(.6, .5, .45), tris=700); L = "Wood_Light"
a.box((.60, .50, .025), (0, 0, .0125), "Wood_Oak", 0)
X0, X1, Y0, Y1, t, H_ = -.22, .20, -.15, .15, .018, .25
a.solid([(X0, Y0, .02, X1, Y0+t, H_), (X0, Y1-t, .02, X1, Y1, H_), (X0, Y0, .02, X0+t, Y1, H_), (X1-t, Y0, .02, X1, Y1, H_), (X0, Y0, .02, X1, Y1, .035)],
        [(-.15, Y0-1, .10, -.06, Y0+.1, .19), (.02, Y0-1, .035, .10, Y0+.1, .19), (X1-.1, -.05, .10, X1+1, .05, .19)], lambda n, c: "Paint_White" if c.x > X1-.001 or c.y < Y0+.001 else L)
rise = .165; hy = .175; ang = math.degrees(math.atan2(rise, hy)); ln = math.hypot(rise, hy)
for x in (X0+.009, X1-.009): a.prism([(-.15, -.004), (.15, -.004), (0, .142)], .018, L, (x, 0, H_), r=(0, 0, 90))
a.box((X1-X0+.05, .018, .022), (-.01, 0, H_+.142), L, 0)
def slope(x, w, s, th, up, m, tone=None): a.box((w, ln, th), (x, s*hy/2, H_+.148-rise/2+up), m, 0, r=(-s*ang, 0, 0), tone=tone)
slope(-.01, .46, 1, .014, .012, "Paint_Red"); slope(-.13, .22, -1, .014, .012, "Paint_Red", 1.08)
for x in (.03, .09, .15, .20): slope(x, .014, -1, .018, .004, L)
a.box((.055, .055, .11), (-.12, .07, H_+.13), "Brick_Red", 0)
a.box((.13, .012, .10), (.245, -.12, .075), "Paint_White", 0, r=(0, 0, 0)) if 0 else a.box((.15, .09, .012), (.215, -.195, .030), "Paint_Red", 0, r=(0, 0, 12))
a.box((.13, .02, .014), (-.12, -.20, .031), L, 0, r=(0, 0, -15)); a.box((.13, .02, .014), (-.10, -.215, .032), L, 0, r=(0, 0, 9), tone=1.12)
a.cyl(.026, .05, (.25, .05, .048), "Paint_Mustard", seg=8); a.cyl(.021, .006, (.25, .05, .073), "Paint_White", seg=8)
a.collide_box((.6, .5, .42)); a.done()
