import sys; sys.path.insert(0, "/home/user/v5/kit")
from od_kit import *
a = Asset("armchair_reading", "seating", size=(.86, .88, .96), tris=2000)
F, W = "Fabric_Ochre", "Wood_Walnut"
for x in (-.34, .34):
    a.cyl(.02, .17, (x, -.31, .085), W, seg=8, top=.03)
    a.cyl(.02, .17, (x, .31, .085), W, seg=8, top=.03)
a.box((.80, .74, .14), (0, .01, .22), F, bevel=.03, seg=2)                       # frame
a.cushion((.58, .66, .20), (0, -.07, .37), F, puff=5, tone=1.06)                  # seat
a.cushion((.62, .24, .66), (0, .30, .62), F, puff=5, r=(-10, 0, 0), tone=1.0)      # back
for s in (-1, 1):
    a.cushion((.17, .78, .42), (s*.345, -.02, .40), F, puff=5, tone=.95)            # arms
    a.cushion((.15, .22, .34), (s*.30, .27, .72), F, puff=4, r=(-10, 0, s*14), tone=.97)  # wings
a.cushion((.40, .13, .30), (.03, .10, .58), "Fabric_Cream", puff=3, cuts=2, r=(-18, 6, 4))
a.socket("seat_1", (0, -.1, .46))
a.collide_box((.84, .84, .5)); a.collide_box((.8, .25, .9), (0, .3, .45))
a.done()
