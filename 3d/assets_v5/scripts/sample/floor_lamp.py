import sys; sys.path.insert(0, "/home/user/v5/kit")
from od_kit import *
a = Asset("floor_lamp", "lighting", size=(.42, .42, 1.65), tris=800)
a.lathe([(0, 0), (.15, 0), (.155, .018), (.13, .035), (.03, .05), (0, .05)], "Metal_Brass", seg=16)
a.lathe([(0, .04), (.016, .04), (.014, .7), (.024, .72), (.014, .74), (.013, 1.36), (0, 1.36)], "Metal_Brass", seg=8)
a.lathe([(.205, 1.30), (.21, 1.30), (.145, 1.65), (.140, 1.65), (.205, 1.30)], "Fabric_Cream", seg=18)     # shade, open below
a.lathe([(0, 1.33), (.05, 1.37), (.055, 1.42), (.03, 1.47), (0, 1.48)], "Glow_Warm", seg=10)
a.box((.29, .014, .014), (0, 0, 1.63), "Metal_Brass", 0); a.box((.012, .012, .30), (0, 0, 1.49), "Metal_Brass", 0)
a.tube([(.05, 0, 1.36), (.055, 0, 1.18)], .006, "Metal_Brass", seg=5); a.box((.06, .012, .012), (.03, 0, 1.345), "Metal_Brass", 0)
a.socket("light_1", (0, 0, 1.42))
a.collide_box((.3, .3, 1.6))
a.done()
