from lib import *
S=lambda a: math.sin(math.radians(a)); C=lambda a: math.cos(math.radians(a))
def offices():
    P=Place('town_hall_offices',(72,20,3.5)); p=P.add
    P.room('hall_ground',-23,'Ground floor')
    p('door_hall_double',0,-7.125,name='Front door'); P.exit(0,-6.3); p('door_hall_office',0,7.125,1.05,180)
    for x,y in ((-3.46,1.03),(3.46,1.03),(-1.44,3.06),(1.44,3.06)): p('column_marble',x,y)
    for s in (-1,1): p('flag_stand',s*1.6,-6.3); p('topiary_pot',s*2.9,-6.35); p('rope_post',s*1.35,-3.2) if 0 else None
    p('ceiling_chandelier',0,0,3.5); p('wall_mayor_portrait',-2.1,6.99,2.1) if 0 else p('bust_mayor',2.6,4.6,0,-15); p('bust_mayor',-2.6,4.6,0,15) if 0 else p('plant_rubber_tree',-2.7,5.9)
    p('bench_waiting',-9.68,-.2,0,90); p('bench_waiting',9.68,-.2,0,-90)
    # office of smiles
    p('reception_counter',-7.6,-5.2,0,180); p('chair_office',-8.2,-6.1); p('chair_office',-6.9,-6.1); P.on('computer_old',-8.2,-5.35,0); P.on('stamp_set',-6.9,-5.4); P.on('paper_stack',-7.55,-5.42,10)
    for i in range(4): p('rope_post',-9.1+1.3*i,-3.75)
    for i in range(3): p('rope_section',-8.45+1.3*i,-3.75)
    p('bench_waiting',-7.3,-2.36); p('notice_board_smiles',-4.6,-6.55,0,180) if 0 else p('notice_board_smiles',-4.9,-2.45); p('water_cooler',-9.7,-2.9,0,90)
    # room with the round stairs
    p('bench_waiting',-6.0,6.5); p('filing_cabinet',-4.98,4.0,0,-90); p('filing_cabinet_red',-4.98,3.45,0,-90); p('filing_cabinet',-4.98,2.9,0,-90); p('plant_snake',-9.6,2.2)
    # wedding room
    p('wedding_arch',7.2,6.45); p('throne_wedding',6.7,5.55); p('throne_wedding',7.75,5.55)
    for y in (4.1,3.2): [p('chair_wedding',x,y,0,180) for x in (5.5,6.15,8.3,8.95)]
    p('camera_tripod',5.2,5.5,0,55); p('balloon_group',9.3,6.2); p('plant_monstera',9.3,2.3)
    # town model room
    p('town_model',7.2,-4.5); p('rope_post',5.0,-2.75); p('rope_post',5.0,-6.3); p('drafting_table',9.0,-2.65) if 0 else p('plan_rolls',4.4,-6.55); p('flag_stand',9.55,-2.5); p('flag_stand',9.55,-6.5); p('council_podium',5.6,-6.45,0,0) if 0 else None
    P.room('hall_first',0,'First floor')
    p('door_hall_office',0,7.125,0,180); p('ceiling_chandelier',0,0,3.5); p('wall_medallion_sun',1.4,7,2.4); p('wall_mayor_portrait',-1.35,7,2.1)
    for s in (-1,1): p('bench_waiting',s*2.75,6.65); p('topiary_pot',s*1.35,6.45)
    # open office
    for i,(x,y) in enumerate((x,y) for y in (-6.0,-3.9,-1.8) for x in (-8.3,-5.6)):
        p('desk_office',x,y); p('chair_office',x+.05*(-1)**i,y+.75,0,(-1)**i*8); P.on('computer_old' if i!=3 else 'typewriter',x-.05,y+.02,180); P.on(('paper_stack','mug','folder_open','desk_set','telephone','stamp_set')[i],x+.5,y+.05,180+6*i)
    p('waste_bin',-6.95,-5.9); p('waste_bin',-6.95,-1.7); p('printer_office',-9.5,-.1,0,90); [p(a,x,.6) for a,x in (('filing_cabinet',-8.6),('filing_cabinet',-8.1),('filing_cabinet_red',-7.6),('filing_cabinet',-7.1))]; p('water_cooler',-4.0,.7); p('plant_monstera',-4.25,-6.4) ; p('wall_clock',-10,-3.2,2.5,90)
    # meeting room
    p('meeting_table_oval',-7.3,4.95); [p('chair_office',x,y,0,r) for y,r in ((6.15,0),(3.75,180)) for x in (-8.4,-7.3,-6.2)]; p('plant_rubber_tree',-5.0,6.45); [P.on('name_list',x,5.3,0) for x in (-8.2,-6.4)]; P.on('telephone',-7.3,4.95)
    # office of the PR agent
    p('desk_office',7.3,-4.6); p('armchair_velvet',7.3,-3.75); P.on('computer_old',7.2,-4.6,180); P.on('telephone',7.85,-4.6,170); p('balloon_group',9.3,-2.4); p('camera_tripod',5.0,-2.4,0,-35); p('ring_light',6.0,-2.3); p('notice_board_smiles',9.2,-6.4,0,180); p('chair_council',6.9,-5.65,0,180); p('chair_council',7.75,-5.65,0,180); p('gift_boxes',4.25,-6.5,0,20); p('plant_snake',9.6,-4.6)
    # planning room
    for x in (5.4,7.2): p('drafting_table',x,3.0); p('stool_wood',x,2.15)
    p('plan_rolls',9.6,.5); p('plan_rolls',9.1,.45); p('map_cabinet',5.3,6.3); P.on('model_house',5.3,6.3); p('filing_cabinet',4.8,4.6,0,90); p('waste_bin',6.3,3.2)
    P.room('hall_second',23,'Second floor')
    # council
    cx,cy=-4.9,0.
    for t in (112.5,157.5,202.5,247.5):
        p('council_desk_curved',cx+3.136*C(t),cy+3.136*S(t),0,t-90)
        for d in (-10,10): p('chair_council',cx+4.05*C(t+d),cy+4.05*S(t+d),0,t+d-90); P.on('name_list',cx+3.32*C(t+d),cy+3.32*S(t+d),t+d-90)
    p('council_podium',-4.0,0,0,-90); p('ceiling_chandelier',0,0,3.5); p('wall_clock_hall_giant',0,6.94,2.0); p('wall_mayor_portrait',-10,3.35,2.1,90); p('wall_medallion_sun',-10,-3.35,2.3,90)
    p('flag_stand',-2.2,-6.1); p('flag_stand',2.5,-6.1); p('topiary_pot',-2.3,6.4) ; p('topiary_pot',2.3,6.4); p('bench_waiting',-5.95,6.5)
    # Mayor's office
    p('rug_persian',6.4,3.1); p('desk_mayor',6.4,2.9); p('chair_mayor',6.4,3.95); P.on('desk_set',6.4,2.75); P.on('telephone',5.6,3.0,180); P.on('stamp_set',7.15,2.95,170); p('chair_council',5.9,1.75,0,180); p('chair_council',6.9,1.75,0,180); p('trophy_cabinet',3.34,4.6,0,90); p('bust_mayor',9.5,.9,0,-90); p('topiary_pot',3.6,6.4); p('topiary_pot',9.45,3.2)
    # dressing room
    p('wardrobe_rail_suits',5.4,-2.6); p('wardrobe_rail_suits',9.55,-4.5,0,-90); p('wall_mirror_triple',6.2,-6.98,.96,180); p('armchair_leather',4.3,-5.6,0,60); p('plant_snake',9.6,-2.5); p('side_table',4.1,-4.6)
    P.save()
def archive():
    P=Place('town_hall_archive',(23,17,3.95)); p=P.add; P.room('hall_archive')
    for r,y in enumerate((2.5,-.1,-2.7)):
        for c in range(4): p('archive_shelf_empty' if c==(2,2,2)[r]-(r==1) else 'archive_shelf',-4+2*c,y)
    p('archive_ladder',4.0,1.2,0,-60); p('archive_trolley',4.0,-2.9,0,10); p('archive_table',7.2,-.6); P.on('folder_open',6.8,-.6,12); P.on('desk_lamp',7.95,-.4,0); P.on('telephone',7.5,-.35,-10); P.on('books_stack',6.4,-.35); p('chair_archivist',7.1,-1.5,0,175)
    p('card_catalog',9.7,1.3,0,-90); p('map_cabinet',1.6,-6.4,0,180); P.on('plan_rolls',9,9) if 0 else P.on('folder_open',1.6,-6.4,20); p('desk_archivist',7.0,-6.4,0,180); p('chair_archivist',7.0,-5.55,0,10); P.on('typewriter',6.9,-6.15,180); P.on('mug',7.6,-6.05); P.on('desk_lamp',6.25,-6.15,190); p('waste_bin',5.7,-6.6)
    for i in range(5): p('filing_cabinet',9.66,-6.2+.5*i,0,-90)
    # cage
    p('cage_wall',7.2,3.2); p('cage_wall',9.08,3.2,0,0,scale=(.88,1,1)); p('archive_shelf_small',9.72,4.6,0,-90); p('archive_shelf',6.8,6.68); p('archive_box_17',7.5,5.3,0,8); p('archive_box',8.0,5.1,0,-6); p('archive_box',6.9,5.4,0,4); P.on('archive_box_open',6.9,5.4,-8); p('paper_stack',8.05,5.75,0,20); P.on('name_list',7.5,5.3,15)
    p('wall_corkboard_archive',2.45,7,1.75) ; p('wall_pipes',-1.25,7,2.25); p('bench_waiting',-2.8,-6.68,0,180); p('archive_box',-5.8,-6.6,0,7); p('archive_box',-5.35,-6.65,0,-5); P.on('archive_box',-5.8,-6.6,-6); p('moving_box',-6.4,-6.6); p('archive_shelf_small',-4.7,6.7) ; p('wall_clock',-10,1.2,2.9,90)
    P.on('archive_box',-9.5,2.5,85,below=1.7); P.on('books_stack',-9.5,3.1,85,below=1.7); P.on('bookcase_low',-9.8,1.0,90,below=1.7)
    P.exit(-9.0,4.0,round(max(t for o in P.rooms for t in [top(o,-9.0+P.off[0],4.0+P.off[1])] if t is not None),3),to='town_hall_offices')
    P.save()
if __name__=='__main__': offices(); archive()
