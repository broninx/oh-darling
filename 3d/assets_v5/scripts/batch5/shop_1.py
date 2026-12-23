from bld import *
# --- coffee
h = House("coffee", brick="Brick_Ochre", roof="Slate_Brown", eave=6.2, ridge=11.2, storey=3.3); h.body()
h.shop("Paint_Green", ("Paint_Green", "Fabric_Cream"), door_u=0, lit=True); h.windows_std([-3.0, 0, 3.0]); h.bricks(9, lo=3.9); h.roof((.22, .6)); a = h.a
h.on("f", 2.6, 3.02, .24); a.lathe([(0, -.16), (.13, -.16), (.2, .1), (.17, .1), (0, .04)], "Ceramic_White", seg=12); a.tube([(.17, 0, .05), (.29, 0, .03), (.26, 0, -.08), (.14, 0, -.1)], .025, "Ceramic_White", 6)
h.home(); h.solid_col(); a.done()
# --- grocery
h = House("store_b", brick="Brick_Ochre", roof="Slate_Blue", eave=5.6, ridge=8.9, storey=3.2, W=7.0, D=6.6); h.body()
h.shop("Paint_Mustard", ("Paint_Mustard", "Fabric_Cream"), h=2.65); h.windows_std([-1.9, 1.9]); h.bricks(8, lo=3.8); h.roof((.2, .6)); a = h.a
h.on("f")
for i, m in enumerate(("Paint_Red", "Paint_Orange", "Leaf_Green", "Paint_Mustard")):
    x = -.35+i*.82; a.box((.76, .55, .1), (x, -.62, .62), "Wood_Oak", .012, r=(16, 0, 0)); a.box((.7, .4, .58), (x, -.6, .28), "Wood_Walnut", .01)
    for j in range(6): a.blob((.2, .2, .18), (x-.23+.23*(j % 3), -.5-.22*(j//3), .72-.065*(j//3)), m, 1, .06)
h.home(); h.solid_col(); a.done()
