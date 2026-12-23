from b1 import *
W = "Wood_Walnut"
def frame4(a, w, h, bar, d, mat, y=0, bevel=.008, tone=1.0):
    for s in (-1, 1): a.box((bar, d, h), (s*(w/2-bar/2), y-d/2, 0), mat, bevel, tone=tone)
    for s in (-1, 1): a.box((w-2*bar+.012, d-.006, bar), (0, y-d/2, s*(h/2-bar/2-.003)), mat, bevel, tone=tone*1.05)
# --- tall mirror
a = Asset("wall_mirror_tall", "decor", size=(.62, .06, 1.7), tris=300, ground=False)
frame4(a, .62, 1.70, .065, .06, W); a.box((.54, .02, 1.62), (0, -.017, 0), "Wood_Dark", 0)
a.layer("glass"); a.box((.51, .012, 1.59), (0, -.027, 0), "Mirror", 0); a.layer("")
a.collide_box((.62, .06, 1.7), (0, -.03, 0)); a.done()
# --- curtains
def fall(a, x0, x1, folds, amp, y, z0, z1, mat, rows=((0, 1), (1, 1)), tone=None, pts=4, th=.018, cx=None):
    """Heavy cloth. rows: (height 0..1, width factor). Folds are deep; closed solid sheet."""
    n = folds*pts; bm = bmesh.new(); G = []; cx = (x0+x1)/2 if cx is None else cx
    for t, k in rows:
        F, B = [], []
        for i in range(n+1):
            u = i/n; x = cx+(x0+(x1-x0)*u-cx)*k; s = math.sin(2*math.pi*folds*u+.6*math.sin(5*u)); yy = y+amp*s*(1.0 if t < .9 else .7)
            F.append(bm.verts.new((x, yy-th/2, z0+(z1-z0)*t))); B.append(bm.verts.new((x, yy+th/2, z0+(z1-z0)*t)))
        G.append(F+B[::-1])
    m = len(G[0])
    for p, q in zip(G, G[1:]):
        for i in range(m): bm.faces.new((p[i], p[(i+1) % m], q[(i+1) % m], q[i]))
    for g in (G[0], G[-1]):
        for i in range(n): bm.faces.new((g[i], g[i+1], g[m-2-i], g[m-1-i]))
    a._commit(bm, mat, tone=tone)
def rod(a, w, y, z, nr, xs):
    a.cyl(.018, w-.10, (0, y, z), "Metal_Iron", seg=8, r=(0, 90, 0), tone=1.3)
    for s in (-1, 1):
        a.lathe([(0, 0), (.02, 0), (.036, .025), (0, .055)], "Metal_Brass", (s*(w/2-.055), y, z), seg=6, r=(0, s*90, 0)); a.box((.03, -y+.01, .03), (s*(w/2-.17), y/2-.005+.0, z), "Metal_Iron", 0)
    for x in xs: a.cyl(.032, .014, (x, y, z), "Metal_Brass", seg=6, r=(0, 90, 0))
H = 2.45; zt = H/2-.036; Y = -.138; top = zt-.012; bot = -H/2
for id, op in (("wall_curtains_open", 1), ("wall_curtains_closed", 0)):
    a = Asset(id, "decor", size=(2.6, .2, 2.45), tris=900, ground=False, ao=.6); M = "Fabric_Olive"
    if op:
        for s in (-1, 1):
            o = s*1.17; i = s*.68
            fall(a, min(o, i), max(o, i), 4, .054, Y, bot, top, M, rows=((0, 1.0), (.45, .62), (.60, .84), (1, 1)), tone=.86, pts=4, cx=s*1.17)
            z = bot+(top-bot)*.45; a.box((.33, .122, .055), (s*1.02, Y, z), M, 0, tone=1.12)
        rod(a, 2.6, Y, zt, 0, [s*(.74+.17*k) for s in (-1, 1) for k in range(3)])
    else:
        fall(a, -1.18, .02, 7, .054, Y, bot, top, M, tone=.86); fall(a, -.02, 1.18, 7, .054, Y+.004, bot+.004, top+.004, M, tone=.90)
        rod(a, 2.6, Y, zt, 0, [-1.05+2.1*k/9 for k in range(10)])
    a.done()
# --- cafe curtain
a = Asset("wall_curtain_cafe", "decor", size=(1, .1, .45), tris=300, ground=False, ao=.45)
fall(a, -.46, .46, 6, .022, -.055, -.225, .19, "Fabric_Cream", pts=4, th=.014)
a.box((.93, .066, .035), (0, -.055, -.155), "Fabric_Blue", .008)
a.cyl(.012, 1.0, (0, -.055, .195), "Metal_Brass", seg=6, r=(0, 90, 0))
for s in (-1, 1): a.box((.024, .06, .024), (s*.475, -.03, .195), "Metal_Brass", 0)
a.done()
# --- calendar
a = Asset("wall_calendar", "decor", size=(.3, .02, .42), tris=200, ground=False)
a.box((.30, .010, .42), (0, -.005, 0), "Paper", 0, tone=1.05); a.box((.27, .008, .15), (0, -.011, .115), "Plaster_Blue", 0)
front(a, [(-.131, .045), (.131, .045), (.131, .09), (.03, .125), (-.04, .085), (-.131, .11)], -.013, .005, "Leaf_Olive")
a.box((.306, .014, .018), (0, -.011, .2035), "Metal_Iron", 0)
for i in range(5):
    z = .005-.043*i; a.box((.25, .005, .024), (0, -.0115, z), "Plaster_Grey", 0, tone=1.22)
for x in (-.075, -.0, .075): a.box((.012, .004, .20), (x, -.0140, -.081), "Paper", 0, tone=1.05)
a.tube([(x, -.0165, z) for x, z in disc(.0375, -.081, .031, 8, 1.15)], .0045, "Paint_Red", seg=3, closed=True)
a.done()
# --- fridge papers
a = Asset("wall_fridge_papers", "decor", size=(.55, .02, .5), tris=250, ground=False)
def sheet(x, z, w, h, ry, mat, y, tone=None): a.at((x, 0, z), ry=ry); a.box((w, .007, h), (0, -y-.0035, 0), mat, 0, tone=tone)
sheet(-.135, .08, .275, .32, -3, "Paper", 0, 1.08)                                                      # routine sheet
for i in range(4): a.box((.19, .004, .02), (.012, -.0085, .10-.05*i), "Plaster_Grey", 0, tone=.9); 
sheet(.138, .10, .265, .28, 4, "Paint_White", .004, 1.0); a.box((.20, .004, .05), (0, -.0125, .10), "Paint_Navy", 0); a.box((.15, .004, .07), (-.01, -.0125, -.0), "Plaster_Grey", 0)   # town hall letter
sheet(.02, -.13, .22, .23, -5, "Paint_Mustard", .008); front(a, disc(0, .02, .065, 8), -.0145, .004, "Paint_Orange"); a.box((.15, .004, .03), (0, -.0165, -.075), "Paint_Red", 0)   # harvest flyer
a.at()
for x, z, m in ((-.14, .215, "Paint_Red"), (.13, .22, "Paint_Teal"), (.03, -.045, "Paint_Red"), (-.21, -.055, "Paint_Teal")): a.cyl(.018, .014, (x, -.013, z), m, seg=6, r=(90, 0, 0))
a.done()
# --- coat rack
a = Asset("wall_coat_rack", "decor", size=(.8, .2, .75), tris=700, ground=False)
a.box((.80, .03, .12), (0, -.015, .30), W, .008); a.box((.80, .18, .025), (0, -.09, .3625), W, .006, tone=1.1)
for i in range(4):
    x = -.3+.2*i; a.tube([(x, -.025, .30), (x, -.085, .285), (x, -.105, .325)], .010, "Metal_Brass", seg=5); 
F = "Fabric_Blue"; x = -.1
a.prism([(x-.19, .16), (x-.07, .235), (x+.07, .235), (x+.19, .16), (x+.205, -.375), (x-.205, -.375)], .115, F, (0, -.085, 0), bevel=.03)
for s in (-1, 1): a.tube([(x+s*.15, -.095, .155), (x+s*.215, -.11, .02), (x+s*.225, -.12, -.26)], [.055, .052, .045], F, seg=7, tone=.93); a.box((.10, .03, .11), (x+s*.105, -.145, -.12), F, .008, tone=1.12)
for s in (-1, 1): a.box((.065, .035, .16), (x+s*.045, -.142, .175), F, .008, r=(0, -s*24, 0), tone=1.14)
a.box((.03, .012, .50), (x, -.144, -.09), F, 0, tone=.8)
for z in (.03, -.08, -.19): a.cyl(.014, .012, (x+.03, -.146, z), W, seg=6, r=(90, 0, 0))
a.done()
# --- tool board
a = Asset("wall_tool_board", "decor", size=(1.4, .09, .9), tris=1200, ground=False); L = "Wood_Light"
a.box((1.40, .025, .90), (0, -.0125, 0), L, .006)
for s in (-1, 1): a.box((1.392, .032, .04), (0, -.022, s*.425), L, .005, tone=.86)
G = [0]
def piece(p, y1, m, bevel=0):
    """Front face at y1, back hidden in the board, each at its own depth."""
    G[0] += 1; yb = -.003-.0013*G[0]; front(a, p, yb, yb-y1, m, bevel=bevel)
def tool(polys, y=-.027):
    """polys: (points, material, thickness). First a larger painted shape, then the tool."""
    for i, (p, m, d) in enumerate(polys):
        cx = sum(q[0] for q in p)/len(p); cz = sum(q[1] for q in p)/len(p); ex = max(q[0] for q in p)-min(q[0] for q in p); ez = max(q[1] for q in p)-min(q[1] for q in p)
        piece([(cx+(X-cx)*(1+.044/ex), cz+(Z-cz)*(1+.044/ez)) for X, Z in p], -.0285-.0014*i, "Paint_White")
        if m: piece(p, -.050-d-.003*i, m, .005)
def rect(x0, z0, x1, z1): return [(x0, z0), (x1, z0), (x1, z1), (x0, z1)]
tool([(rect(-.56, -.26, -.515, .20), "Wood_Oak", .0), ([(-.65, .19), (-.475, .19), (-.475, .25), (-.60, .27), (-.65, .24)], "Metal_Iron", .012)])       # hammer
tool([([(-.33, .12), (.10, .02), (.12, .09), (-.33, .30)], "Metal_Steel", -.012), ([(-.40, .10), (-.32, .08), (-.30, .32), (-.40, .30)], "Paint_Red", .008)])   # saw
tool([(rect(-.34, -.20, .22, -.12), "Paint_Mustard", .01)]); front(a, rect(-.10, -.18, -.02, -.14), -.056, .012, "Leaf_Green")                          # level
tool([(rect(.335, -.25, .385, .14), "Metal_Iron", .0), ([(.31, .13), (.41, .13), (.44, .22), (.40, .28), (.385, .20), (.335, .20), (.32, .28), (.28, .22)], "Metal_Iron", .006)])   # wrench
tool([(rect(.555, .02, .60, .24), None, 0), (rect(.565, -.20, .59, .03), None, 0)])                    # the screwdriver is not here
for x, z in ((-.5375, .15), (-.2, .24), (-.06, -.105), (.36, .10), (.5775, .20)): a.box((.02, .049, .02), (x, -.049, z), "Metal_Iron", 0)
a.done()
# --- corkboard
a = Asset("wall_corkboard_dirt", "decor", size=(1.2, .06, .85), tris=700, ground=False)
frame4(a, 1.2, .85, .045, .045, "Paint_White", bevel=0); a.box((1.13, .02, .78), (0, -.012, 0), "Cardboard", 0)
pins = []
def pin(x, z): pins.append((x, z)); a.cyl(.012, .022, (x, -.043, z), "Paint_Red", seg=6, r=(90, 0, 0))
for i, (x, z, w, h, ry, m, ph) in enumerate([(-.38, .20, .20, .24, -5, "Paper", 1), (.02, .22, .24, .20, 3, "Paper", 1), (.40, .16, .19, .23, 6, "Paper", 1), (-.42, -.16, .22, .19, 4, "Paint_Mustard", 0),
       (-.08, -.12, .20, .25, -4, "Paper", 1), (.26, -.20, .16, .16, 7, "Fabric_Rose", 0), (.46, -.19, .14, .19, -5, "Paper", 0)]):
    a.at((x, 0, z), ry=ry); a.box((w, .008, h), (0, -.024, 0), m, 0, tone=1.06)
    if ph:
        a.box((w-.035, .006, h-.07), (0, -.029, .015), "Fabric_Charcoal", 0, tone=1.3); front(a, [(-.055, -.055), (.055, -.055), (.04, -.005), (-.04, -.005)], -.030, .005, "Fabric_Rose" if i != 1 else "Paper"); front(a, disc(0, .025, .028, 7), -.0305, .006, "Plaster_Rose", 1.15)
    else:
        for k in range(3): a.box((w*.68, .004, .014), (0, -.029, h*.22-.045*k), "Fabric_Charcoal", 0, tone=1.4)
    a.at(); pin(x, z+h/2-.022)
for i, j in ((0, 1), (1, 2), (0, 4), (4, 2), (3, 4), (4, 6), (1, 5)):
    (x, z), (u, v) = pins[i], pins[j]; a.tube([(x, -.048-.0004*i, z), (u, -.050+.0004*j, v)], .0045, "Paint_Red", seg=4)
a.done()
