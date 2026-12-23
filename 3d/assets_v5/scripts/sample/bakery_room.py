import sys; sys.path.insert(0, "/home/user/v5/kit")
from od_kit import *
W, D = 7.0, 8.0
a = Asset("bakery_interior", "rooms", size=(7.4, 8.4, 3.25), tris=14000)
ops = [dict(side="e", at=-2.2, w=1.0, h=2.15), dict(side="w", at=2.6, w=.95, h=2.1),
       dict(side="n", at=-1.4, w=1.6, h=1.3, z=1.0, kind="window"), dict(side="e", at=1.2, w=3.2, h=1.75, z=.55, kind="window")]
parts = [(-3.5, 1.15, -1.1, 1.27), (.1, 1.15, 1.3, 1.27)]
a.room(W, D, h=3.0, openings=ops, partitions=parts, wall="Plaster_Cream", wainscot=("Paint_Sage", 1.1))
a.tiles(-3.5, -4, 3.5, 1.15, ["Stone_Light", "Terracotta"], s=.5)
a.tiles(-3.5, 1.27, 3.5, 4, "Stone_Grey", s=.4)
for x0, x1 in ((-1.1, .1), (1.3, 3.5)): a.tiles(x0, 1.15, x1, 1.27, "Wood_Oak", s=1.2)
a.window("n", -1.4, 1.6, 1.3, 1.0, (W, D), mat="Paint_White", bars=(3, 2))
a.trim(W, D, 1.12, .06, .05, "Wood_Oak", ops)                      # dado rail
a.collide_room(W, D, 3.0, openings=ops, partitions=parts)
a.done()
