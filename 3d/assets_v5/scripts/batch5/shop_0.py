from bld import *
# --- bakery
h = House("bakery", brick="Brick_Red", roof="Slate_Brown", eave=6.0, ridge=10.2, storey=3.3); h.body()
h.shop("Plaster_Cream", ("Fabric_Oxblood", "Fabric_Cream"), lit=True, doorm="Fabric_Oxblood"); h.windows_std([-2.7, 0, 2.7], topbox="Flower_Red"); h.bricks(9, lo=3.9); h.roof((.2, .6)); a = h.a
h.on("f", 2.2, 3.05, .24)                 # bread emblem on the fascia
for i, x in enumerate((-.42, 0, .42)): a.blob((.5, .2, .3), (x, -.03, 0), "Bread", 1, .06, tone=1+.06*i)
h.on("f", 4.0, 3.75); a.box((.07, 1.0, .07), (0, -.45, .35), "Metal_Iron", .01); a.cyl(.36, .09, (0, -.62, -.12), "Fabric_Oxblood", 18, bevel=.02, r=(0, 90, 0)); a.box((.03, .03, .2), (0, -.62, .27), "Metal_Iron", 0)
for i in (-1, 1): a.tube([(i*.055, -.80, -.2), (i*.055, -.7, -.02), (i*.055, -.54, -.02), (i*.055, -.44, -.2)], .06, "Bread", 6)
h.home(); h.solid_col(); a.done()
# --- Lavender & Co
h = House("store_a", brick="Brick_Ochre", roof="Slate_Blue", eave=6.0, ridge=10.2, storey=3.3); h.body()
h.a.max_mats = 20; h.shop("Paint_Lavender", ("Fabric_Cream", "Paint_Lavender")); h.windows_std([-2.4, 0, 2.4], topbox="Flower_Lavender"); h.bricks(9, lo=3.9); h.roof((-.2, .6)); a = h.a
h.on("f")
for k, y in enumerate((-.62, -.95)): a.box((2.6, .36, .06), (1.7, y, .62-.3*k), "Wood_Light", .01); [a.box((.07, .3, .62-.3*k), (1.7+x, y, .31-.15*k), "Wood_Light", 0) for x in (-1.2, 1.2)]
for k, y in enumerate((-.62, -.95)):
    for i in range(5): x = .65+i*.52; z = .65-.3*k; a.cyl(.11, .18, (x, y, z+.085), "Metal_Zinc", 8, top=.14); a.blob((.34, .32, .42), (x, y, z+.32), "Flower_Lavender" if (i+k) % 4 else "Flower_White", 1, .2)
h.on("r", 0, 0); [a.box((5.2, .05, .08), (.5, -2.85, z), "Paint_White", .01) for z in (.3, .75)]
n = 19
for i in range(n): a.prism([(-.05, .0), (.05, 0), (.05, .9), (0, .98), (-.05, .9)], .035, "Paint_White", (-2.05+5.1*i/(n-1), -2.89, 0))
for i in range(3): a.box((4.6, .5, .16), (.5, -.9-.7*i, .08), "Soil", .03); [a.blob((.5, .5, .5), (-1.5+.57*j, -.9-.7*i, .34), "Flower_Lavender", 1, .15) for j in range(8)]
h.home(); h.solid_col(); a.done()
