import sys; sys.path.insert(0, "/home/user/v5/kit")
from od_kit import *
which = sys.argv[1]; bpy.ops.wm.read_factory_settings(use_empty=True)
CAT = {r["id"]: r["category"] for r in json.load(open(OUT+"/assets.json"))}
def p(id, x, y, z=0, rz=0): load(id, CAT[id], (x, y, z), rz)
if which == "pub":
    p("pub_interior", 0, 0); p("door_pub", 7.3, -4.8, 0, 90); p("banyan_tree", -3.25, 1.4, 0, 90)
    for y in (-3.35, -1.75, 4.5, 6.1): p("bar_back_shelf", -3.57, y, 0, 90)
    for i in range(5): p("bar_counter", -1.4, -2.2+1.6*i, 0, 90)
    p("bar_counter_end", -1.4, 5.45, 0, 90)
    for i in range(6): p("bar_stool", -.62, -2.3+1.35*i, 0, 20*i)
    for id, y in (("beer_taps", .2), ("coffee_machine", 3.2), ("cash_register", -2.4), ("cocktail_glasses", 1.3), ("tea_set", 4.4), ("bottle_group", -1.2), ("shrine_small", 5.4)): p(id, -1.42, y, 1.1, 90)
    p("lotus_lounge", 4.5, 3.4); p("floor_cushion", 3.2, 1.5); p("floor_cushion", 5.6, 1.3)
    for i, (x, y) in enumerate(((2.2, -1.0), (4.1, -.2), (5.9, -1.2), (3.6, -2.7), (5.7, -3.1))):
        p("table_cafe_round", x, y); q = 35*i
        for s in (0, 180): p("chair_cafe", x+.62*math.sin(R(q+s)), y-.62*math.cos(R(q+s)), 0, q+s+180)
    for id, x in (("wall_mandala_a", -2.3), ("wall_mandala_b", .5), ("wall_mandala_a", 3.3), ("wall_mandala_c", 5.95)): p(id, x, 9.2, 2.3)
    for x in (.5, 3.3, 5.6): p("bench_pub_padded", x, 8.86)
    p("table_pub_long", 1.8, -7.5); p("apothecary_cabinet", -2.37, -7.6, 0, 90)
    for i in range(3):
        for s in (-1, 1): p("bar_stool", 1.1+i*.7, -7.5+s*.7)
    p("tea_jars", 1.4, -7.5, .76, 8); p("guitar_corner", 5.8, -7.7, 0, 20); p("menu_board", 6.2, -6.1, 0, 60)
    for i, (x, y) in enumerate(((-.2, -2), (-.2, 1.5), (-.2, 5), (2.5, -7.3), (4.5, 3.2), (3.4, -1.2), (5.6, -2), (2, 7))): p("ceiling_glass_lamp_"+"abc"[i % 3], x, y, 3.5)
    render(sys.argv[2], centre=(.1, 0, 1.0), size=19.5, res=(1920, 1200), samples=24)
if which == "bakery":
    p("bakery_interior", 0, 0); p("door_shop_glass", 3.6, -2.2, 0, 90); p("bakery_counter", -1.3, -.3, 0, 0); p("cash_register", .35, -.3, .9) if 0 else None
    p("bakery_wall_shelf", -3.28, -1.9, 0, 90); p("bakery_oven", -.2, 3.42); p("dough_table", .3, 2.1); p("mixer_floor", -2.7, 3.4, 0, 20); p("flour_sacks", 2.8, 3.5, 0, -15); p("baker_rack", 1.5, 3.6)
    p("menu_board", 2.4, -3.3, 0, 50); p("cake_stand", -.7, -.05, 1.3); p("cash_register", -1.9, -.05, 1.3); p("bread_loaves", -1.3, .0, 1.3)
    render(sys.argv[2], centre=(0, 0, .9), size=9.0, res=(1400, 1000), samples=24)
if which == "lavender":
    p("lavender_interior", 0, 0); p("door_shop_glass", 3.6, -2.2, 0, 90); p("lavender_table_display", 0, -1.2); p("lavender_counter", -1.6, .7); p("lavender_shelf", -3.28, -.9, 0, 90); p("lavender_shelf", -3.28, -2.6, 0, 90)
    p("cash_register", -1.0, .7, .905); p("gift_boxes", 1.0, -3.5, 0, 10); p("flower_buckets", 2.7, -.6, 0, 80); p("flower_buckets", 2.7, .9, 0, 95); p("lavender_crate", 2.7, 2.6); p("lavender_crate", 2.0, 3.5, 0, 8); p("apothecary_cabinet", -.0, 3.75); p("lavender_bundle", -2.1, .6, .905); p("soap_stack", -.95, -3.5); p("ceiling_dried_flowers", -2.2, 2.9, 2.9, 0); p("tea_jars", -1.6, 3.6)
    render(sys.argv[2], centre=(0, 0, .9), size=9.0, res=(1400, 1000), samples=24)
