from bld import *
# Head contractor
h = House("home_sr_1", brick="Brick_Red", roof="Slate_Brown", trim="Wood_Light", eave=5.6, ridge=9.8); h.body()
h.door("f", -1.6, "Paint_Mustard", canopy="porch"); h.windows_std([-1.6, 1.7], door_u=-1.6, shut="Paint_Green"); h.bricks(12); h.roof((.25, .6), odd=20); a = h.a
h.garden(2.0, "fence", -1.6); h.on("b", 1.6)          # one repair in progress, behind the house
for x in (-1.1, 1.1):
    for y in (-.35, -1.15): a.tube([(x, y, 0), (x, y, 4.3)], .035, "Metal_Steel", 6)
    a.tube([(x, -.35, .3), (x, -1.15, 1.9)], .025, "Metal_Steel", 5); a.box((.06, .85, .06), (x, -.75, 2.2), "Metal_Steel", 0)
for y in (-.55, -.95): a.box((2.5, .36, .05), (0, y, 2.25), "Wood_Light", .01)
for z in (1.0, 3.2): a.tube([(-1.15, -1.15, z), (1.15, -1.15, z)], .025, "Metal_Steel", 5)
for i in range(4): a.box((2.2, .22, .07), (2.0-.05*i, -1.9, .035+.068*i), "Wood_Light", .008, r=(0, 0, 3*i-4))
h.solid_col(); a.done()
