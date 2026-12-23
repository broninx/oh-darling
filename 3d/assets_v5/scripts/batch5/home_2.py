from bld import *
# PR agent
h = House("home_cl_1", brick="Brick_Ochre", roof="Slate_Blue", eave=5.7, ridge=9.7); h.body()
h.door("f", 2.1, "Fabric_Rose", canopy="porch"); h.windows_std([-2.4, 0, 2.1], shut="Paint_White", door_u=2.1, box="Flower_Pink", topbox="Flower_Pink"); h.bricks(9); h.roof((-.28, .6)); a = h.a
h.garden(2.1, "hedge", 2.1); h.on("f")
a.lathe([(0, 0), (.24, 0), (.3, .5), (.26, .55), (.24, .5), (0, .5)], "Terracotta", (.9, -.75, 0), 12)
a.blob((.75, .75, .75), (.9, -.75, .85), "Flower_Pink", 2, .22, 3); h.solid_col(); a.done()
