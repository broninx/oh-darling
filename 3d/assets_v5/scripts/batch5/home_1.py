from bld import *
# Mayor
h = House("home_hs_n1", brick="Brick_Red", roof="Slate_Blue", eave=5.7, ridge=9.6); h.body()
h.door("f", 0, "Paint_Navy", canopy="porch"); h.windows_std([-2.7, 0, 2.7], shut="Paint_Navy", door_u=0, box="Flower_White", topbox=None, lit=(0, 2)); h.bricks(8)
h.roof((.0, .75), odd=6); a = h.a
a.box((.5, .5, .1), (0, 0, h.r+.25), "Metal_Brass", .02) if False else None
h.garden(2.0, "fence", 0); h.on("f")
for x in (-1.5, 1.5, -3.6, 3.6):
    a.box((.5, .5, .45), (x, -.75, .225), LS, .025); a.box((.4, .4, .5), (x, -.75, .66), "Leaf_Dark", .06, 2); a.box((.28, .28, .36), (x, -.75, 1.05), "Leaf_Dark", .05, 2)
h.solid_col(); a.done()
