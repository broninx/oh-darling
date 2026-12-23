from bld import *
def nb(id, brick, roof, dcol, door, bays, shut, gkind, chim, trim="Paint_White", canopy="roof", box=None, eave=5.6, ridge=9.8, lit=()):
    h = House(id, brick=brick, roof=roof, trim=trim, eave=eave, ridge=ridge); h.body()
    h.door("f", bays[door], dcol, canopy=canopy); h.windows_std(bays, shut=shut, door_u=bays[door], box=box, lit=lit); h.bricks(9)
    h.roof(chim); h.garden(3.6 if id == "home_sr_2" else 2.0, gkind, bays[door]); h.solid_col(); h.a.done()
import sys
L = [("home_cl_2", "Brick_Red", "Slate_Brown", "Paint_Green", 0, [-1.8, 1.7], "Paint_Green", "wall", (.2, .6)),
 ("home_hs_s1", "Brick_Red", "Slate_Brown", "Paint_Mustard", 1, [-3.0, 0, 3.0], "Paint_Sage", "wall", (.3, .55), "Paint_White", "roof", "Flower_Yellow"),
 ("home_hs_s2", "Brick_Ochre", "Slate_Brown", "Paint_Red", 0, [-1.8, 1.7], "Fabric_Oxblood", "fence", (.25, .6)),
 ("home_sr_2", "Brick_Red", "Slate_Blue", "Paint_Teal", 0, [-2.2, 1.9], "Paint_Teal", "wall", (-.25, .6), "Plaster_Cream", "porch"),
 ("home_sr_e1", "Brick_Ochre", "Slate_Blue", "Paint_Navy", 1, [-2.1, 1.9], None, "hedge", (.25, .6), "Paint_White", "roof", "Flower_Red"),
 ("home_sr_e2", "Brick_Red", "Slate_Brown", "Paint_Black", 1, [-1.7, 1.6], "Paint_White", "fence", (-.2, .6), "Paint_White", "roof", "Flower_White")]
for a in L[int(sys.argv[1])::3]: nb(*a)
