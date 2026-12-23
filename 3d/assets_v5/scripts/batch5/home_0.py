from bld import *
# MC
h = House("home_mc", brick="Brick_Ochre", roof="Slate_Brown", eave=5.6, ridge=10.0); h.body()
h.door("f", -1.7, "Paint_Blue"); h.windows_std([-1.7, 1.7], shut="Paint_Blue", door_u=-1.7, box="Leaf_Green"); h.bricks(); h.roof((.22, .55)); h.garden(2.3, "wall", -1.7); h.solid_col(); h.a.done()
