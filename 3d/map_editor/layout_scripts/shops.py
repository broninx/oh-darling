from lib import *
S=lambda a: math.sin(math.radians(a)); C=lambda a: math.cos(math.radians(a))
def pub():
    P=Place('neon_padma',(18,22,3.6)); p=P.add; P.room('pub_interior')
    p('door_pub',7.3,-4.8,0,90,name='Front door'); P.exit(6.5,-4.8,rz=90)
    p('banyan_tree',-3.25,1.4,0,90)
    for y in (-3.35,-1.75,4.5,6.1): p('bar_back_shelf',-3.57,y,0,90)
    for i in range(5): p('bar_counter',-1.4,-2.2+1.6*i,0,90)
    p('bar_counter_end',-1.4,5.45,0,90)
    for i in range(6): p('bar_stool',-.62,-2.3+1.35*i,0,20*i)
    for id,y in (('beer_taps',.2),('coffee_machine',3.2),('cash_register',-2.4),('cocktail_glasses',1.3),('tea_set',4.4),('bottle_group',-1.2),('shrine_small',5.4)): p(id,-1.42,y,1.1,90)
    p('lotus_lounge',4.5,3.4); p('floor_cushion',3.2,1.5,0,15); p('floor_cushion',5.6,1.3,0,-20)
    for i,(x,y) in enumerate(((2.2,-1.0),(4.1,-.2),(5.9,-1.2),(3.6,-2.7),(5.7,-3.1))):
        p('table_cafe_round',x,y); q=35*i
        for s in (0,180): p('chair_cafe',x+.66*S(q+s),y-.66*C(q+s),0,q+s+180)
        if i in (0,2,3): P.on(('mug','cocktail_glasses','plate_meal')[i%3],x+.1,y+.05,30*i)
    for id,x in (('wall_mandala_a',-2.3),('wall_mandala_b',.5),('wall_mandala_a',3.3),('wall_mandala_c',5.95)): p(id,x,9.2,2.3)
    for x in (.5,3.3,5.6): p('bench_pub_padded',x,8.86); p('table_cafe_round',x,8.05); p('chair_cafe',x,7.35,0,180)
    p('plant_monstera',-1.4,8.5); p('plant_fern',6.85,8.0) if 0 else p('plant_snake',6.95,-.1)
    p('table_pub_long',1.8,-7.5); p('apothecary_cabinet',-2.37,-7.6,0,90)
    for i in range(3):
        for s in (-1,1): p('bar_stool',1.1+i*.7,-7.5+s*.7,0,25*i)
    P.on('tea_jars',1.4,-7.5,8); P.on('tea_set',2.2,-7.45,-12); p('guitar_corner',5.8,-7.7,0,20); p('armchair_velvet',4.3,-8.4,0,160); p('menu_board',6.4,-6.15,0,60); p('wall_painting_landscape',9,9) if 0 else None
    for i,(x,y) in enumerate(((-.2,-2),(-.2,1.5),(-.2,5),(2.5,-7.3),(4.5,3.2),(3.4,-1.2),(5.6,-2),(2,7))): p('ceiling_glass_lamp_'+'abc'[i%3],x,y,3.5)
    # toilets
    p('toilet',-6.0,-8.86,0,180); p('sink_bathroom',-6.96,-7.0,0,90); p('toilet',-3.7,-8.86,0,180); p('sink_bathroom',-4.5,-7.2,0,90)
    # store and kitchen
    p('fridge',-6.83,1.4,0,90); p('kitchen_counter',-6.89,4.7,0,90); p('kitchen_counter',-6.89,4.1,0,90); p('kitchen_sink',-6.89,3.4,0,90); p('kitchen_counter',-6.89,2.7,0,90); p('kitchen_stove',-6.88,2.1,0,90); P.on('kettle',-6.8,2.2,70); P.on('tea_jars',-6.95,4.4,90)
    p('flour_sacks',-6.8,-3.4,0,80); p('moving_box',-6.85,-.6,0,85); P.on('moving_box',-6.85,-.6,100); p('moving_box',-6.8,-1.4,0,95); p('bottle_group',-4.4,-2.5,0,90); p('apothecary_cabinet',-6.95,7.6,0,90)
    P.save()
def bakery():
    P=Place('bakery',(12,12,3)); p=P.add; P.room('bakery_interior')
    p('door_shop_glass',3.6,-2.2,0,90,name='Front door'); p('door_inside_wood',-3.6,2.6,0,-90,name='Back door'); P.exit(2.8,-2.2,rz=90)
    p('bakery_counter',-1.3,-.3); p('bakery_wall_shelf',-3.28,-1.9,0,90); p('bakery_oven',-.2,3.42); p('dough_table',.5,2.0); p('mixer_floor',-2.7,3.4,0,20); p('flour_sacks',2.8,3.5,0,-15); p('baker_rack',1.35,3.68); p('stool_wood',1.7,2.0)
    p('menu_board',2.4,-3.3,0,50); P.on('cake_stand',-.7,-.15); P.on('cash_register',-1.9,-.1); P.on('bread_loaves',-1.3,-.15); p('wall_clock',2.6,4,2.1); p('wall_calendar',.95,4,1.75) if 0 else p('wall_calendar',2.05,4,1.6)
    p('bread_basket',-3.15,-.35,0,90) if 0 else p('table_cafe_round',2.9,.2); p('chair_cafe',2.9,.86); P.on('mug',2.95,.2); P.on('bread_basket',2.75,.35,0) if 0 else None
    p('wall_curtain_cafe',-1.85,4,1.25); p('wall_curtain_cafe',-.95,4,1.25); p('plant_snake',3.2,-3.7); p('waste_bin',-3.2,-3.75); p('stool_wood',-2.7,-3.6)
    p('bakery_wall_shelf',9,9) if 0 else p('kitchen_sink',-3.19,1.68,0,0) if 0 else None
    if 'crate_apples' in FILES: p('crate_apples',2.9,2.6,0,95)
    P.save()
def lavender():
    P=Place('lavender_co',(12,12,3)); p=P.add; P.room('lavender_interior')
    p('door_shop_glass',3.6,-2.2,0,90,name='Front door'); P.exit(2.8,-2.2,rz=90)
    p('lavender_table_display',0,-1.2); p('lavender_counter',-1.6,.7); p('lavender_shelf',-3.28,-.9,0,90); p('lavender_shelf',-3.28,-2.6,0,90); p('stool_wood',-1.5,1.25)
    P.on('cash_register',-1.0,.7); p('gift_boxes',1.0,-3.6,0,10); p('flower_buckets',3.15,-.45,0,88); p('flower_buckets',3.15,.75,0,92); p('lavender_crate',2.7,2.4); p('lavender_crate',2.0,3.6,0,8); P.on('lavender_crate',2.7,2.4,6) if 0 else None
    p('apothecary_cabinet',0,3.73); P.on('lavender_bundle',-2.2,.65); P.on('soap_stack',-1.65,.7,8); p('table_dining_round',-2.0,2.8); P.on('lavender_bundle',-2.15,2.8,30); P.on('tea_jars',-1.85,3.05,10); P.on('watering_can',-1.8,2.6,40); p('ceiling_dried_flowers',-2.0,2.8,2.95); p('ceiling_dried_flowers',2.4,2.7,2.95,0)
    p('wall_painting_small',-3.5,-3.75,1.7,90) if 0 else None; p('plant_fern',3.05,-3.6); p('menu_board',9,9) if 0 else None; p('lavender_shelf',9,9) if 0 else None; p('table_dining_round',2.0,-.0) if 0 else None
    p('lavender_crate',-.6,-3.65,0,-6); p('plant_ivy_pot',.8,3.85,2.1) if 0 else None
    P.save()
def shelter():
    P=Place('roger_shelter',(9,8,2.65)); p=P.add; P.room('shelter_interior')
    p('shelter_bed',-1.42,1.36,0,180); p('shelter_armchair',1.8,.8,0,-60); p('shelter_shelf',.55,1.75); p('shelter_crate_table',-2.05,.45,0,8); P.on('shelter_lantern',-1.95,.5); p('junk_pile',1.8,-1.2); p('moving_box',-2.1,-.95,0,85); P.on('moving_box',-2.1,-.95,95); p('trash_bags',-1.95,-1.72,0,15) if 0 else p('moving_box',-2.0,-1.6,0,100)
    p('shelter_papers',.1,-.1,.01,20); p('candle_group',.75,1.1,0,30); p('candle_group',-.9,.55); p('wall_shelter_evidence',-2.5,-.75,1.6,90); p('tire_stack',-.95,-1.68); p('paper_stack',-1.0,-.6,0,20); p('bottle_group',1.15,1.75,0,15) if 0 else None; p('plant_wilted',-.3,1.75) if 0 else None
    s=mesh('shelter_interior')[3]; print(s)
    for n,q in s.items(): p('shelter_door',*q,name='Front door'); P.exit(q[0],q[1]+.6)
    P.save()
if __name__=='__main__':
    pub(); bakery(); lavender()
    if len(sys.argv)>1: shelter()
