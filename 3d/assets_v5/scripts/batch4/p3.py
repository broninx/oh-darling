from hh import *
OX="Fabric_Oxblood"; BR="Metal_Brass"; WD="Wood_Dark"; WW="Wood_Walnut"; IR="Metal_Iron"; PP="Paper"; PW="Paint_White"; NV="Paint_Navy"; FN="Fabric_Navy"; SL="Stone_Light"
def printer_office():
    a = Asset("printer_office","office",(.6,.6,1.05),800); m="Plaster_Cream"
    a.box((.56,.5,.62),(0,.03,.33),m,.015); a.box((.5,.4,.03),(0,.03,.015),"Cut",0)
    for i in range(2): a.box((.5,.03,.2),(0,-.225,.2+i*.24),m,.008,tone=1.06); a.box((.16,.028,.025),(0,-.243,.25+i*.24),"Fabric_Charcoal",0)
    a.box((.6,.54,.2),(0,.03,.78),m,.02); a.box((.36,.05,.05),(-.05,-.23,.74),"Cut",0); a.box((.32,.2,.02),(-.05,-.2,.70),m,0,tone=.85); a.box((.22,.18,.03),(-.05,-.2,.72),PP,0)
    a.box((.56,.46,.09),(0,.06,.925),"Fabric_Charcoal",.015); a.box((.5,.28,.05),(0,.09,.99),m,.012); a.box((.22,.24,.04),(-.02,.1,1.028),PP,0,r=(0,0,3))
    a.box((.2,.1,.02),(.17,-.19,.885),NV,0,r=(12,0,0)); 
    for i in range(3): a.box((.026,.026,.02),(.12+i*.05,-.19,.898),("Paint_Green","Paper","Paint_Red")[i],0)
    a.collide_box((.6,.56,1)); a.done()
def water_cooler():
    a = Asset("water_cooler","office",(.34,.36,1.25),600)
    a.box((.32,.32,.84),(0,.015,.42),PW,.02); a.box((.24,.02,.2),(0,-.146,.62),"Cut",0); a.box((.22,.09,.02),(0,-.155,.52),"Metal_Zinc",0)
    for s in (-1,1): a.cyl(.016,.05,(s*.055,-.16,.68),"Paint_Blue" if s<0 else "Paint_Red",seg=6)
    a.box((.32,.32,.03),(0,.015,.85),PW,.01,tone=.92); 
    a.lathe([(0,.85),(.05,.85),(.06,.88),(.135,.95),(.14,1.06),(.13,1.08),(.14,1.1),(.14,1.2),(.12,1.24),(0,1.25)],"Paint_Blue",(0,.015,0),16,tone=1.1)
    a.box((.05,.06,.26),(.18-.005,.02,.55),PP,0) if 0 else None
    a.collide_box((.32,.34,1.2)); a.done()
def stamp_set():
    a = Asset("stamp_set","office",(.24,.12,.16),350)
    a.box((.24,.12,.025),(0,0,.0125),WW,.005); a.box((.1,.09,.02),(-.06,0,.033),OX,0)
    for x,r_,h in ((.035,.022,.0),(.09,.02,.0)):
        a.cyl(r_,.03,(x,0,.038),IR,seg=8); a.lathe([(0,.05),(.012,.05),(.01,.085),(.021,.115),(.019,.135),(0,.142)],WW,(x,0,0),8,tone=1.25)
    a.lathe([(0,.03),(.019,.03),(.019,.045),(.01,.055),(.01,.105),(.02,.13),(.016,.15),(0,.158)],BR,(-.07,.01,.0),8)
    a.done()
def desk_set():
    a = Asset("desk_set","office",(.5,.3,.14),500)
    a.box((.5,.3,.012),(0,0,.006),FN,0); a.box((.24,.045,.045),(0,-.11,.032),BR,.006,r=(12,0,0)); a.box((.17,.045,.014),(0,-.118,.034),WD,0,r=(12,0,0))
    a.cyl(.032,.075,(-.18,.07,.045),BR,seg=10)
    for i,(m,t) in enumerate((("Paint_Navy",12),("Paint_Red",-14),("Wood_Light",4))): a.box((.012,.012,.12),(-.18+(i-1)*.012,.07,.078),m,0,r=(t/2,t,0))
    a.box((.2,.18,.02),(.12,.04,.02),WD,.004)
    for s in (-1,1): a.box((.012,.18,.04),(.12+s*.1,.04,.03),WD,0); a.box((.2,.012,.04),(.12,.04+s*.09,.03),WD,0)
    a.box((.16,.13,.02),(.12,.04,.036),PP,0,r=(0,0,4)); a.done()
def town_model():
    a = Asset("town_model","office",(3.6,2.6,1.1),6000,max_mats=14); g=a.rng
    a.box((3.6,2.6,.1),(0,0,.70),WD,.02); a.box((3.3,2.3,.1),(0,0,.62),WD,.01)
    for x in (-1.5,1.5):
        for y in (-1.0,1.0): a.box((.16,.16,.6),(x,y,.3),WD,.015); a.box((.2,.2,.06),(x,y,.03),BR,.01)
    a.box((3.0,.08,.08),(0,0,.2),WD,.01)
    for x in (-1.5,1.5): a.box((.08,2.0,.08),(x,0,.2),WD,.01)
    a.box((3.42,2.42,.04),(0,0,.755),"Leaf_Green",0); Z=.775
    for s in (-1,1): a.box((3.6,.07,.07),(0,s*1.265,.765),BR,.01); a.box((.07,2.5,.07),(s*1.765,0,.765),BR,.01)
    for q in (((3.4,.16),(0,-.35)),((3.4,.14),(0,.62)),((.16,2.4),(-.9,0)),((.16,2.4),(.75,0))): a.box((*q[0],.016),(*q[1],Z+.002+(.004 if q[0][0]<1 else 0)),SL,0)
    # square with fountain, bigger market
    a.cyl(.42,.022,(-.07,.13,Z+.007),SL,seg=24,tone=1.06); ring(a,.09,.13,0,.05,"Stone_Grey",14,(-.07,.13,Z+.01)); a.cyl(.1,.03,(-.07,.13,Z+.025),"Paint_Blue",seg=12); a.cyl(.02,.1,(-.07,.13,Z+.06),"Stone_Grey",seg=6)
    def house(x,y,rz,w,d,h,wall,roof):
        a.at((x,y,Z),rz=rz); a.box((w,d,h),(0,0,h/2-.004),wall,0)
        a.prism([(-w/2-.02,h-.01),(w/2+.02,h-.01),(0,h+w*.5)],d+.04,roof); a.box((.03,.03,.09),(w*.22,d*.2,h+w*.32),"Brick_Red",0); a.box((.045,.014,.07),(0,-d/2-.004,.032),NV,0)
        for s in (-1,1): a.box((.035,.012,.04),(s*w*.3,-d/2-.003,h*.65),"Glow_Window",0)
        a.at()
    P=[(-1.5,-.85,0),(-1.2,-.85,0),(-.6,-.72,0),(-.28,-.72,0),(.1,-.72,0),(.45,-.72,0),(1.1,-.72,0),(1.45,-.72,0),(-1.5,.9,0),(-1.2,.9,0),(-.55,.92,0),(1.05,.92,0),(1.4,.92,0),(1.45,.12,90)]
    for i,(x,y,rz) in enumerate(P): house(x,y,rz,.22,.26+.04*(i%2),.16+.03*(i%3),("Brick_Red","Plaster_Cream","Plaster_Cream")[i%3],("Slate_Blue","Slate_Blue","Brick_Red")[i%3])
    # town hall: the largest building
    a.box((.7,.32,.21),(.1,.98,Z+.1),"Plaster_Cream",.006); a.box((.76,.38,.035),(.1,.98,Z+.215),SL,.006); a.prism([(-.2,0),(.2,0),(0,.09)],.1,SL,(.1,.80,Z+.225))
    for k in range(5): a.box((.03,.03,.2),(-.04+k*.07,.79,Z+.1),SL,0)
    a.box((.16,.16,.13),(.1,1.0,Z+.28),"Plaster_Cream",.006); a.cyl(.045,.02,(.1,.918,Z+.29),BR,seg=12,r=(90,0,0)); a.cyl(.125,.05,(.1,1.0,Z+.365),"Slate_Blue",seg=4,top=.02)
    # market: too large on purpose, 6 striped stalls
    for i in range(6):
        x=-1.52+(i%3)*.21; y=-.1+(i//3)*.33; a.box((.17,.2,.1),(x,y,Z+.045),"Wood_Light",0)
        for s in (-1,1): a.box((.012,.012,.2),(x+s*.075,y-.09,Z+.1),"Wood_Light",0); a.box((.012,.012,.23),(x+s*.075,y+.09,Z+.11),"Wood_Light",0)
        for k in range(4): a.box((.05,.26,.016),(x-.075+k*.05,y,Z+.215),(OX,"Plaster_Cream")[k%2],0,r=(8,0,0))
    # park with trees
    for i in range(9):
        x,y=1.0+(i%3)*.13+g.uniform(-.02,.02),-.1+(i//3)*.2+g.uniform(-.02,.02); a.cyl(.012,.08,(x,y,Z+.035),"Wood_Light",seg=5); a.blob((.13,.13,.16),(x,y,Z+.13),"Leaf_Green",sub=1,rough=.1,tone=g.uniform(1.1,1.35)) if i%2 else a.cyl(.065,.18,(x,y,Z+.14),"Leaf_Green",seg=7,top=.008,tone=g.uniform(.85,1.0))
    for x,y in ((-.62,.38),(-.62,-.12),(.5,.38),(.5,-.12),(-1.65,.45),(.6,1.05),(-1.62,-1.1),(1.62,-1.1),(.95,-1.1),(-.75,-1.1)): a.cyl(.012,.07,(x,y,Z+.03),"Wood_Light",seg=5); a.cyl(.06,.16,(x,y,Z+.13),"Leaf_Green",seg=7,top=.008,tone=1.1)
    a.collide_box((3.6,2.6,.8)); a.done()
def drafting_table():
    a = Asset("drafting_table","office",(1.4,.95,1.15),900)
    for s in (-1,1): a.box((.07,.8,.06),(s*.5,.03,.03),WW,.01); a.box((.07,.09,.8),(s*.5,.05,.42),WW,.01); a.box((.05,.34,.05),(s*.5,.03,.78),IR,0,r=(28,0,0))
    a.box((1.0,.05,.07),(0,.05,.3),WW,.008)
    old=a.xf; a.xf=Matrix.Translation((0,0,.87)) @ rot(x=30)
    a.box((1.4,1.0,.045),(0,0,0),"Wood_Light",.01); a.box((1.15,.78,.012),(0,.03,.024),"Paint_Blue",0,tone=.8)
    for w,h,x,y in ((.8,.014,0,.28),(.8,.014,0,-.18),(.014,.46,-.4,.05),(.014,.46,.4,.05),(.014,.3,.05,.13),(.4,.014,.22,-.02),(.36,.014,-.2,.06)): a.box((w,h,.010),(x,y,.0305),PP,0)
    a.box((1.36,.05,.02),(0,-.3,.045),PW,0); a.box((1.4,.035,.05),(0,-.485,.035),"Wood_Light",0); a.box((.05,.05,.03),(-.62,-.3,.035),BR,0)
    a.xf=old; a.collide_box((1.35,.9,1)); a.done()
def plan_rolls():
    a = Asset("plan_rolls","office",(.4,.4,.95),500)
    a.lathe([(0,0),(.16,0),(.195,.38),(.2,.40),(.18,.40),(.165,.33),(0,.33)],NV,(0,0,0),14)
    for i,(x,y,L,rx,ry,m) in enumerate(((0,.02,.85,2,-3,PP),(.075,.05,.72,-5,6,PP),(-.08,.04,.78,-4,-7,"Paint_Blue"),(.04,-.08,.66,7,4,PP),(-.05,-.07,.6,6,-6,PP),(.1,-.03,.56,4,8,"Cardboard"))):
        z=.09+L/2; a.cyl(.038,L,(x,y,z),m,seg=8,r=(rx,ry,0),tone=1.05-.03*i); a.cyl(.022,.01,(x+math.sin(radians(ry))*L/2*1.0,y-math.sin(radians(rx))*L/2,z+L/2*cos(radians(max(abs(rx),abs(ry))))),"Cut",seg=7,r=(rx,ry,0))
    a.collide_box((.36,.36,.9)); a.done()
def flag_stand():
    a = Asset("flag_stand","decor",(.5,.5,2.3),600)
    a.lathe([(0,0),(.24,0),(.25,.02),(.22,.05),(.07,.08),(.04,.14),(0,.14)],BR,(0,0,0),16); a.cyl(.018,2.08,(0,0,1.12),WD,seg=8)
    ball(a,(.06,.06,.06),(0,0,2.17),BR,8,4); a.prism([(-.035,2.18),(0,2.3),(.035,2.18)],.03,BR)
    # flag that hangs from the pole in folds
    def cloth(z0f, z1f, t, mat, n=8):
        bm=bmesh.new(); rows=[]
        for j in range(n+1):
            x=-.02+.265*j/n; y=(.018 if j%2 else -.022)*(.35 if j==0 else 1)
            rows.append([bm.verts.new((x,y+dy,z)) for dy,z in ((-t,z0f(j/n)),(t,z0f(j/n)),(t,z1f(j/n)),(-t,z1f(j/n)))])
        for p,q in zip(rows,rows[1:]):
            for k in range(4): bm.faces.new((p[k],p[(k+1)%4],q[(k+1)%4],q[k]))
        bm.faces.new(rows[0]); bm.faces.new(rows[-1]); a._commit(bm,mat)
    top=lambda u:2.1-.42*u**1.4; bot=lambda u:1.12-.36*u**.8
    cloth(bot,top,.014,OX); cloth(lambda u:bot(u)-.03,lambda u:bot(u)+.06,.022,BR); cloth(lambda u:top(u)-.17,lambda u:top(u)-.12,.02,BR)
    a.collide_box((.45,.45,2.2)); a.done()
def topiary_pot():
    a = Asset("topiary_pot","plants",(.7,.7,1.5),900)
    a.box((.5,.5,.34),(0,0,.19),SL,.02,taper=1.12); a.box((.62,.62,.07),(0,0,.36),SL,.015); a.box((.54,.54,.05),(0,0,.025),SL,.01); a.box((.5,.5,.02),(0,0,.395),"Soil",0)
    a.cyl(.03,.95,(0,0,.85),"Bark",seg=8)
    for s,z in ((.7,.68),(.52,1.04),(.34,1.33)): a.box((s,s,s*.62 if s>.5 else .34),(0,0,z),"Leaf_Dark" if 0 else "Leaf_Green",.055,seg=3,tone=.9+.12*(z-.6))
    a.collide_box((.7,.7,1.5)); a.done()
def bust_mayor():
    a = Asset("bust_mayor","decor",(.45,.4,1.7),1500)
    a.box((.45,.4,.1),(0,0,.05),SL,.015); a.box((.36,.32,.98),(0,0,.57),SL,.015,taper=.94,tone=.96); a.box((.44,.39,.07),(0,0,1.075),SL,.012); a.box((.2,.02,.09),(0,-.165,.8),BR,.004)
    M=dict(tone=1.0); W_="Plaster_White"
    a.cyl(.075,.1,(0,.01,1.15),W_,seg=12,top=.06); a.cushion((.42,.24,.26),(0,.01,1.28),W_,puff=3.2); a.cyl(.055,.14,(0,.0,1.42),W_,seg=10)
    a.prism([(-.07,1.4),(0,1.27),(.07,1.4)],.05,W_,(0,-.095,0),tone=1.06); a.box((.04,.05,.12),(0,-.115,1.30),W_,.01,tone=.85)
    ball(a,(.19,.215,.27),(0,-.01,1.555),W_,14,8); a.box((.13,.1,.06),(0,-.045,1.455),W_,.02)
    a.box((.032,.05,.075),(0,-.118,1.545),W_,.01,taper=.6)
    for q in (-1,1): a.box((.055,.03,.016),(q*.04,-.103,1.592),W_,.004,r=(0,q*-6,0)); a.box((.034,.02,.018),(q*.04,-.102,1.568),W_,0,tone=.72); a.box((.022,.05,.07),(q*.095,.01,1.55),W_,.008)
    a.box((.075,.03,.016),(0,-.108,1.492),W_,.004,tone=.78)
    a.cushion((.205,.19,.12),(0,.035,1.645),W_,puff=2.6,cuts=2,tone=.9)
    for q in (-1,1): a.box((.02,.09,.1),(q*.092,.05,1.60),W_,.008,tone=.9)
    a.collide_box((.44,.38,1.65)); a.done()
def wall_medallion_sun():
    a = Asset("wall_medallion_sun","decor",(1,.1,1),900,ground=False); z=.5
    a.at((0,0,z)); a.cyl(.4,.04,(0,-.02,0),NV,seg=28,r=(90,0,0)); ring(a,.36,.415,-.03,.03,BR,28,(0,-.03,0),(90,0,0))
    for i in range(16):
        t=2*pi*(i+.5)/16 if 0 else 2*pi*i/16; L=.5 if i%2==0 else .33; w=.11 if i%2==0 else .09
        a.prism([(.12*cos(t-w*2.2),.12*sin(t-w*2.2)),(L*cos(t),L*sin(t)),(.12*cos(t+w*2.2),.12*sin(t+w*2.2))],.03,BR,(0,-.055 if i%2==0 else -.048,0))
    a.lathe([(0,0),(.16,0),(.155,.03),(.1,.048),(0,.05)],BR,(0,-.05,0),20,(90,0,0),1.05)
    a.at(); a.done()
def wall_clock_hall_giant():
    a = Asset("wall_clock_hall_giant","decor",(2.4,.3,2.4),2000,ground=False); a.at((0,0,1.2))
    a.cyl(1.12,.16,(0,-.08,0),WD,seg=40,r=(90,0,0)); ring(a,1.0,1.2,-.12,.10,BR,40,(0,-.12,0),(90,0,0)); a.cyl(1.02,.03,(0,-.17,0),"Plaster_Cream",seg=40,r=(90,0,0)); ring(a,.66,.70,-.01,.01,OX,32,(0,-.185,0),(90,0,0))
    for i in range(12):
        t=30*i; b=i%3==0; a.box((.075 if b else .045,.03,.2 if b else .13),(.86*sin(radians(t)),-.19,.86*cos(radians(t))),NV,0,r=(0,t,0))
    for i in range(16):
        t=2*pi*i/16; L=.56 if i%2==0 else .42; a.prism([(.2*cos(t-.17),.2*sin(t-.17)),(L*cos(t),L*sin(t)),(.2*cos(t+.17),.2*sin(t+.17))],.02,"Plaster_Ochre" if i%2 else BR,(0,-.188 if i%2 else -.191,0))
    a.cyl(.23,.03,(0,-.19,0),BR,seg=20,r=(90,0,0))
    a.layer("hands"); 
    for t,L,w in ((-55,.55,.085),(60,.82,.06)):
        T=radians(t); d=(sin(T),cos(T)); y=-.225 if L<.6 else -.245
        a.box((w,.02,L+.15),(d[0]*(L-.15)/2,y,d[1]*(L-.15)/2),NV,0,r=(0,t,0)); a.box((w*1.9,.02,w*1.9),(d[0]*L*.72,y,d[1]*L*.72),NV,0,r=(0,t+45,0))
    a.cyl(.075,.09,(0,-.245,0),BR,seg=14,r=(90,0,0)); a.layer(); a.at(); a.done()
def wedding_arch():
    a = Asset("wedding_arch","decor",(2.2,.6,2.3),3000,seed=2); g=a.rng
    pts=lambda y,r=.92:[(-r,y,.02),(-r,y,1.25)]+[(-r*cos(pi*i/10),y,1.25+.92*sin(pi*i/10)) for i in range(1,10)]+[(r,y,1.25),(r,y,.02)]
    for y in (-.2,.2): a.tube(pts(y),.024,PW,seg=6)
    for z in (.3,.65,1.0):
        for s in (-1,1): a.box((.025,.4,.025),(s*.92,0,z),PW,0); 
    for i in range(1,10): a.box((.025,.4,.025),(-.92*cos(pi*i/10),0,1.25+.92*sin(pi*i/10)),PW,0,r=(0,-90+18*i,0)) if i%2 else None
    for s in (-1,1): a.box((.3,.58,.05),(s*.92,0,.025),PW,.01)
    C=["Flower_White","Flower_Pink","Flower_White","Leaf_Green","Flower_Pink"]
    P=[(-.92,0,z) for z in (.12,.35,.6,.85,1.1)]+[(-.92*cos(pi*i/14),0,1.25+.92*sin(pi*i/14)) for i in range(15)]+[(.92,0,z) for z in (1.1,.85,.6,.35,.12)]
    a.tube(P,[.12*(1.12 if i%2 else .88) for i in range(len(P))],"Leaf_Green",seg=8)
    for i,(x,_,z) in enumerate(P[1:-1]):
        s=.17+.04*(i%3==0); side=1 if i%2 else -1; d=.045*side; L=sqrt(x*x+max(0,z-1.25)**2) or 1
        a.blob((s,s,s),(x*(1+d),-.115,z+d*max(0,z-1.25)),C[i%2],sub=1,rough=.09,tone=g.uniform(.95,1.05))
        if i%4==1: a.blob((.1,.1,.1),(x*(1-1.7*d),-.08,z-1.7*d*max(0,z-1.25)-.05),"Flower_White" if i%2 else "Flower_Pink",sub=1,rough=.08)
    a.cushion((.3,.5,.24),(-.92,0,.14),"Leaf_Green",puff=3,cuts=2); a.cushion((.3,.5,.24),(.92,0,.14),"Leaf_Green",puff=3,cuts=2)
    for s in (-1,1): a.collide_box((.3,.5,2),(s*.92,0,1))
    a.done()
def wardrobe_rail_suits():
    a = Asset("wardrobe_rail_suits","storage",(1.8,.6,1.75),1600)
    for s in (-1,1):
        a.box((.05,.6,.05),(s*.86,0,.09),BR,.01); a.box((.04,.04,1.62),(s*.86,0,.9),BR,0)
        for y in (-.24,.24): a.cyl(.035,.03,(s*.86,y,.036),"Rubber",seg=8,r=(90,0,0))
    a.box((1.74,.04,.04),(0,0,.09),BR,0); a.tube([(-.88,0,1.725),(.88,0,1.725)],.02,BR,seg=7)
    J=[(-.05,1.55),(.05,1.55),(.2,1.49),(.245,1.40),(.25,.86),(.17,.86),(.17,.72),(-.17,.72),(-.17,.86),(-.25,.86),(-.245,1.40),(-.2,1.49)]
    for i in range(12):
        x=-.715+i*.13; a.prism(J,.075,FN,(x,0,0),r=(0,0,90),bevel=.0,tone=1.0+.035*(i%2))
        a.box((.012,.012,.17),(x,0,1.635),BR,0); a.box((.05,.28,.34),(x,0,.58),FN,0,tone=.85)
        a.prism([(-.055,1.535),(.055,1.535),(0,1.25)],.082,"Fabric_Cream",(x,0,0),r=(0,0,90)); a.prism([(-.016,1.52),(.016,1.52),(.022,1.33),(0,1.29),(-.022,1.33)],.09,OX,(x,0,0),r=(0,0,90))
    a.collide_box((1.8,.56,1.7)); a.done()
def wall_mirror_triple():
    a = Asset("wall_mirror_triple","decor",(1.8,.35,1.9),600,ground=False)
    def pan(x,y,w,h,rz,c=False):
        a.at((x,y,0),rz=rz); a.box((w,.05,h),(0,0,h/2),WD,.012); a.box((w-.05,.06,h-.05),(0,0,h/2),BR,.006); a.box((w-.1,.075,h-.12),(0,0,h/2),"Mirror",0); a.at()
    pan(0,-.03,.78,1.82,0); pan(-.625,-.18,.55,1.7,33); pan(.625,-.18,.55,1.7,-33)
    a.prism([(-.3,1.8),(.3,1.8),(.18,1.86),(0,1.9),(-.18,1.86)],.05,BR,(0,-.03,0)); a.box((.7,.03,.1),(0,-.0155,.9),WD,0)
    a.collide_box((1.7,.3,1.8),(0,-.15,.9)); a.done()
def trophy_cabinet():
    a = Asset("trophy_cabinet","storage",(1.4,.45,1.9),1500); y0=.0
    a.box((1.36,.42,.5),(0,.01,.3),WD,.012); a.box((1.4,.45,.08),(0,0,.04),WD,.012); a.box((1.38,.44,.04),(0,0,.56),WD,.01,tone=1.15)
    for s in (-1,1): a.box((.62,.03,.36),(s*.33,-.2,.31),WD,.01,tone=1.2); a.box((.03,.03,.1),(s*.05,-.225,.33),BR,0); a.box((.05,.4,1.26),(s*.655,.01,1.2),WD,.008)
    a.box((1.3,.03,1.26),(0,.195,1.2),OX,0,tone=.9); a.box((1.4,.45,.07),(0,0,1.855),WD,.015); a.box((1.44-.06,.43,.04),(0,0,1.81),BR,0)
    for z in (.98,1.4): a.box((1.28,.33,.02),(0,.02,z),"Glass_Clear" if 0 else WD,0)
    a.box((.03,.03,1.26),(0,-.19,1.2),WD,0)
    def cup(x,z,k):
        a.box((.09*k,.09*k,.05*k),(x,0,z+.025*k-.004),"Stone_Dark",0); a.lathe([(0,.04),(.028,.04),(.012,.075),(.012,.1),(.05,.13),(.065,.22),(.055,.22),(0,.15)],BR,(x,0,z),8) if k==1 else a.lathe([(0,.04*k),(.028*k,.04*k),(.012*k,.075*k),(.012*k,.1*k),(.05*k,.13*k),(.065*k,.22*k),(.055*k,.22*k),(0,.15*k)],BR,(x,0,z),8)
        for s in (-1,1): a.tube([(x+s*.058*k,0,z+.2*k),(x+s*.09*k,0,z+.18*k),(x+s*.05*k,0,z+.13*k)],.007,BR,seg=4)
    for x,k in ((-.4,1.4),(.3,1.55)): cup(x,.58,k)
    for x,k in ((-.3,1.2),(.12,1.5),(.46,1.15)): cup(x,.99,k)
    for x,k in ((-.36,1.5),(.34,1.35)): cup(x,1.41,k)
    a.collide_box((1.4,.45,1.9)); a.done()
def balloon_group():
    a = Asset("balloon_group","decor",(.8,.8,1.9),1000)
    a.box((.16,.16,.1),(0,0,.05),OX,.015); 
    for i,(x,y,z,m) in enumerate(((.0,.02,1.73,OX),(.25,-.13,1.5,"Plaster_Cream"),(-.26,-.12,1.52,NV),(.13,.27,1.46,NV),(-.19,.25,1.42,BR and "Paint_Mustard"),(.0,-.28,1.24,OX),(.27,.12,1.2,"Plaster_Cream"))):
        ball(a,(.26,.26,.32),(x,y,z),m,10,6); a.cyl(.022,.03,(x,y,z-.165),m,seg=5,top=.008); a.tube([(x*.05,y*.05,.09),(x*.55,y*.55,.75),(x,y,z-.165)],.0065,"Fabric_Cream",seg=3)
    a.collide_box((.3,.3,1.8)); a.done()
def camera_tripod():
    a = Asset("camera_tripod","office",(.7,.7,1.5),700)
    for i in range(3):
        t=radians(-90+120*i); x,y=cos(t),sin(t); a.tube([(x*.04,y*.04,1.14),(x*.36,y*.36,.02)],[.02,.014],IR,seg=6); a.cyl(.022,.03,(x*.36,y*.36,.015),"Rubber",seg=6); a.tube([(0,0,.62),(x*.2,y*.2,.6)],.009,"Metal_Zinc",seg=4)
    a.cyl(.02,.62,(0,0,.9),"Metal_Zinc",seg=8); a.cyl(.05,.06,(0,0,1.16),IR,seg=10); a.box((.1,.12,.04),(0,0,1.2),IR,.006); a.tube([(0,.04,1.19),(.05,.3,1.05)],.012,IR,seg=5)
    a.box((.17,.27,.19),(0,.02,1.31),"Fabric_Charcoal",.015); a.cyl(.062,.12,(0,-.15,1.32),IR,seg=12,r=(90,0,0)); a.cyl(.074,.05,(0,-.215,1.32),IR,seg=12,r=(90,0,0)); a.cyl(.052,.012,(0,-.241,1.32),"Glass_Dark",seg=12,r=(90,0,0))
    a.box((.05,.19,.04),(0,.02,1.47),IR,.008); 
    for y in (-.05,.09): a.box((.03,.03,.07),(0,y,1.43),IR,0)
    a.box((.02,.1,.08),(.09,.05,1.32),"Metal_Zinc",0); a.cyl(.012,.03,(.06,-.115,1.38),"Paint_Red",seg=6,r=(90,0,0))
    a.collide_box((.6,.6,1.5)); a.done()
def ring_light():
    a = Asset("ring_light","lighting",(.6,.5,1.7),600); a.at((0,.08,0))
    for i in range(3):
        t=radians(-90+120*i); x,y=cos(t),sin(t); a.tube([(0,0,.3),(x*.325,y*.325,.02)],.013,IR,seg=5); a.cyl(.02,.03,(x*.325,y*.325,.015),"Rubber",seg=6)
    a.cyl(.016,1.0,(0,0,.62),IR,seg=7); a.cyl(.024,.06,(0,0,.75),"Metal_Zinc",seg=8); a.box((.05,.07,.05),(0,0,1.115),IR,.006)
    ring(a,.195,.285,-.02,.02,PW,18,(0,.015,1.405),(90,0,0)); ring(a,.205,.275,-.014,.014,"Glow_Warm",18,(0,-.008,1.405),(90,0,0))
    a.box((.08,.02,.15),(0,-.005,1.405),"Fabric_Charcoal",.004); a.tube([(0,0,1.33),(0,0.01,1.19)],.01,IR,seg=5)
    a.socket("light_1",(0,-.05,1.405)); a.collide_box((.5,.45,1.6)); a.done()
def notice_board_smiles():
    a = Asset("notice_board_smiles","office",(1.2,.5,1.7),600)
    for s in (-1,1): a.box((.05,.05,1.64),(s*.56,0,.83),WD,0); a.box((.07,.5,.05),(s*.56,0,.025),WD,.01)
    a.box((1.1,.04,1.03),(0,0,1.125),"Fabric_Navy",0); a.box((1.2,.07,.06),(0,0,1.655),WD,.012); a.box((1.12,.06,.05),(0,0,.61),WD,.008)
    for x,z,w,h,m,t in ((-.32,1.28,.34,.44,"Paint_Mustard",0),(.12,1.34,.32,.4,PP,2),(.0,.84,.3,.32,OX,-2),(.4,.95,.24,.34,PP,0),(-.36,.82,.26,.26,PP,3)):
        a.box((w,.012,h),(x,-.024,z),m,0,r=(0,t,0)); k=min(w,h)*.36; fc="Fabric_Charcoal" if m!=OX else "Paper"
        if w<.25: 
            for j in range(3): a.box((.15,.01,.02),(x,-.030,z+.09-j*.05),fc,0)
            continue
        for s in (-1,1): a.cyl(k*.16,.01,(x+s*k*.42,-.031,z+k*.35),fc,seg=4,r=(90,0,0))
        q=[(k*.8*cos(u),k*.75*sin(u)) for u in (pi+pi*i/4 for i in range(5))]; a.prism(q+[(p[0]*.72,p[1]*.72+.004) for p in reversed(q)],.012,fc,(x,-.031,z+k*.05))
    a.collide_box((1.2,.45,1.65)); a.done()
run(globals(),"p3.py")
