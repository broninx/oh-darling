from hh import *
OX="Fabric_Oxblood"; BR="Metal_Brass"; WD="Wood_Dark"; PW="Paint_White"; NV="Paint_Navy"; FN="Fabric_Navy"
def door_hall_double():
    a = Asset("door_hall_double","doors",(2,.25,2.7),1400)
    for s in (-1,1): a.box((.13,.21,2.5),(s*.935,0,1.25),WD,.012); a.box((.17,.25,.22),(s*.915,0,.11),WD,.015)
    a.box((2.0,.23,.2),(0,0,2.55),WD,.015); a.box((1.9,.19,.07),(0,0,2.665),BR,.01)
    sun(a,.10,(0,-.095,2.55),BR,n=8,d=.03)
    for s,n in ((-1,"leaf_l"),(1,"leaf_r")):
        a.layer(n); a.box((.432,.07,2.45),(s*.4385*1.0,0,1.235),OX,.01) if 0 else a.box((.868,.07,2.44),(s*.437,0,1.235),OX,.01)
        for z,h in ((.62,.8),(1.72,1.1)):
            a.box((.62,.09,h),(s*.437,0,z),BR,.008); a.box((.56,.11,h-.06),(s*.437,0,z),OX,.012,tone=.88)
        a.box((.035,.17,.42),(s*.075,-.015,1.15),BR,.008)
    a.layer(); a.socket("door_1",(0,0,0)); a.collide_box((2,.2,2.6)); a.done()
def door_hall_office():
    a = Asset("door_hall_office","doors",(1,.18,2.3),800)
    for s in (-1,1): a.box((.085,.17,2.24),(s*.4575,0,1.12),PW,.01)
    a.box((1.0,.18,.1),(0,0,2.25),PW,.01)
    a.layer("leaf"); 
    for s in (-1,1): a.box((.13,.06,2.18),(s*.348,0,1.105),NV,.008)
    a.box((.60,.055,.16),(0,0,2.11),NV,.006); a.box((.60,.055,.95),(0,0,.49),NV,.006)
    a.box((.42,.075,.62),(0,0,.5),NV,.01,tone=.85)
    a.box((.60,.02,1.1),(0,0,1.5),"Glass_Clear",0); a.box((.03,.045,1.1),(0,0,1.5),NV,0)
    a.box((.34,.03,.11),(0,-.03,1.15),BR,.006); a.box((.05,.12,.05),(.35,0,1.05),BR,.01)
    a.layer(); a.socket("door_1",(0,0,0)); a.collide_box((1,.17,2.25)); a.done()
def door_archive():
    a = Asset("door_archive","doors",(1.05,.2,2.1),800)
    for s in (-1,1): a.box((.09,.18,2.02),(s*.48,0,1.01),"Metal_Iron",.01)
    a.box((1.05,.2,.1),(0,0,2.05),"Metal_Iron",.012)
    a.layer("leaf")
    for i in range(5): a.box((.172,.07,1.98),((i-2)*.174,0,1.0),"Wood_Walnut",.01,tone=[.95,1.05,.9,1.02,.97][i])
    for z in (.3,1.05,1.75): a.box((.86,.10,.1),(0,0,z),"Metal_Iron",.008)
    for z in (.3,1.05,1.75):
        for x in (-.32,.3): a.cyl(.02,.13,(x,0,z),"Metal_Rust",seg=6,r=(90,0,0))
    a.box((.14,.12,.2),(.33,0,.98-.12),"Metal_Rust",.01); a.tube([(.33,-.05,.92),(.33,-.09,.92),(.33,-.09,.76),(.33,-.05,.76)],.014,"Metal_Iron",seg=6)
    a.box((.3,.09,.2),(0,0,1.48),"Metal_Iron",.008,tone=.7)
    for x in (-.08,0,.08): a.box((.02,.11,.2),(x,0,1.48),"Metal_Zinc",0)
    a.layer(); a.socket("door_1",(0,0,0)); a.collide_box((1.05,.18,2.1)); a.done()
def column_marble():
    a = Asset("column_marble","decor",(.55,.55,3.4),900)
    a.box((.55,.55,.14),(0,0,.07),"Stone_Light",.02)
    a.lathe([(0,.13),(.26,.13),(.27,.18),(.25,.23),(.215,.26),(.21,.32),(0,.32)],"Stone_Light",seg=20,tone=1.03)
    a.lathe([(0,.30),(.2,.30),(.195,1.2),(.165,3.04),(0,3.04)],"Stone_Light",seg=20,tone=1.0)
    for i in range(10):
        t=2*pi*(i+.5)/10; a.box((.02,.045,2.55),(.186*cos(t),.186*sin(t),1.68),"Stone_Light",0,r=(0,-.72,math.degrees(t)),tone=1.07)
    a.lathe([(0,3.0),(.18,3.0),(.19,3.03),(.18,3.06),(.18,3.1),(.25,3.24),(0,3.24)],BR,seg=20)
    a.box((.54,.54,.14),(0,0,3.29),"Stone_Light",.02); a.box((.46,.46,.06),(0,0,3.37),"Stone_Light",.01)
    a.collide_box((.5,.5,3.4)); a.done()
def desk_office():
    a = Asset("desk_office","office",(1.5,.75,.76),900)
    a.box((1.5,.75,.04),(0,0,.74),"Wood_Oak",.01)
    for s in (-1,1): a.box((.05,.68,.73),(s*.69,0,.365),PW,.01)
    a.box((1.36,.03,.5),(0,-.28,.46),PW,.006,tone=.94)
    a.box((.42,.56,.56),(.47,.03,.44),PW,.008,tone=.97)
    for i in range(3): drawer=a.box((.37,.03,.16),(.47,.32,.26+i*.175),PW,.006); a.box((.12,.03,.02),(.47,.34,.29+i*.175),NV,0)
    a.box((.5,.36,.012),(-.15,.14,.763),NV,0)
    a.collide_box((1.5,.75,.76)); a.done()
def desk_mayor():
    a = Asset("desk_mayor","office",(2.3,1.1,.8),1800)
    a.box((2.3,1.1,.06),(0,0,.77),WD,.018); a.box((2.2,1.0,.05),(0,0,.722),WD,.01,tone=1.15)
    a.box((1.7,.7,.012),(0,.02,.798),OX,0)
    for s in (-1,1):
        a.box((.62,.92,.64),(s*.74,0,.4),WD,.015); a.box((.68,.98,.09),(s*.74,0,.045),WD,.015,tone=1.1)
        for y in (-.42,.42): a.box((.09,.09,.6),(s*1.03,y,.4),WD,.02,tone=1.15)
        a.box((.42,.05,.44),(s*.72,-.455,.4),WD,.012,tone=1.25); a.box((.34,.06,.36),(s*.72,-.46,.4),OX,.01,tone=.85)
        sun(a,.12,(s*.72,-.495,.4),BR,n=8,d=.022)
        a.box((.05,.6,.44),(s*1.045,0,.4),WD,0,tone=1.25)
        for i in range(3): drawer_face(a,.5,.17,(s*.74,.465,.2+i*.195),WD) ; a.box((.12,.03,.025),(s*.74,.49,.2+i*.195),BR,0)
    a.box((.92,.06,.5),(0,-.3,.45),WD,.01); a.box((.7,.05,.34),(0,-.335,.45),WD,.012,tone=1.25); sun(a,.15,(0,-.36,.45),BR,n=12,d=.03)
    a.collide_box((2.3,1.1,.8)); a.done()
def desk_archivist():
    a = Asset("desk_archivist","office",(1.9,.9,1.2),1800)
    W_="Wood_Walnut"
    a.box((1.9,.9,.05),(0,0,.735),W_,.012); a.box((1.8,.8,.1),(0,0,.67),W_,.008,tone=.9)
    for s in (-1,1): a.box((.42,.76,.64),(s*.7,0,.35),W_,.012); a.box((.46,.8,.06),(s*.7,0,.03),W_,.01,tone=.85)
    for s in (-1,1):
        for i in range(3): a.box((.35,.03,.17),(s*.7,-.385,.18+i*.19),W_,.008,tone=1.12); a.box((.1,.03,.022),(s*.7,-.41,.18+i*.19),BR,0)
    a.box((.9,.03,.4),(0,.3,.45),W_,0)
    # raised back with small drawers
    a.box((1.84,.26,.44),(0,.3,.97),W_,.01,tone=.92); a.box((1.9,.31,.035),(0,.29,1.183),W_,.01)
    for i in range(8):
        for j in range(3):
            if i in (3,4) and j<2: continue
            o = .09 if (i,j)==(6,1) else 0
            a.box((.195,.03+o,.115),(-.77+i*.22,.17-o/2,.84+j*.135),W_,0,tone=a.rng.uniform(1.08,1.28)); a.box((.05,.02,.02),(-.77+i*.22,.147-o,.84+j*.135),BR,0)
    a.box((.42,.02,.25),(0,.168,.905),"Cut",0); a.box((.36,.12,.05),(0,.14,.80),"Paper",0,r=(0,0,4)); a.box((.3,.1,.05),(.02,.14,.848),"Cardboard",0,r=(0,0,-5))
    a.box((.7,.42,.012),(-.05,-.18,.762),"Fabric_Olive",0); paper(a,(-.12,-.2,.77),6)
    a.collide_box((1.9,.9,.76)); a.collide_box((1.9,.3,1.2),(0,.29,.6)); a.done()
def star(a, r, z, mat, n=5, hub=.03, rise=.05):
    for i in range(n):
        t=360*i/n+18; x,y=cos(radians(t)),sin(radians(t))
        a.tube([(0,0,z+rise),(x*r*.6,y*r*.6,z+rise*.6),(x*r,y*r,z)],[.024,.02,.017],mat,seg=5); a.cyl(.026,.05,(x*r,y*r,.026),"Rubber",seg=8,r=(90,0,t))
def chair_office():
    a = Asset("chair_office","seating",(.6,.6,1),1100)
    star(a,.27,.055,"Metal_Iron",rise=.05); a.cyl(.03,.32,(0,0,.24),"Metal_Steel",seg=8)
    a.box((.3,.3,.03),(0,0,.39),"Metal_Iron",.006); a.cushion((.52,.5,.12),(0,-.02,.45),FN,puff=5)
    a.tube([(0,.15,.39),(0,.27,.42),(0,.285,.62)],.022,"Metal_Iron",seg=6)
    a.cushion((.48,.12,.46),(0,.235,.77),FN,puff=5,r=(-6,0,0),tone=1.06)
    for s in (-1,1): a.tube([(s*.2,0,.4),(s*.285,0,.42),(s*.285,0,.62)],.016,"Metal_Iron",seg=5); a.box((.05,.26,.035),(s*.275,-.01,.635),"Rubber",.01)
    a.socket("seat_1",(0,-.03,.5)); a.collide_box((.5,.5,.5)); a.collide_box((.46,.12,1),(0,.24,.5)); a.done()
def chair_mayor():
    a = Asset("chair_mayor","seating",(.8,.8,1.45),1500)
    for x in (-.34,.34):
        for y in (-.33,.33): a.box((.075,.075,.34),(x,y,.17),WD,.012); a.box((.09,.09,.05),(x,y,.025),BR,0)
    a.box((.76,.76,.1),(0,0,.33),WD,.015); a.cushion((.62,.64,.16),(0,-.04,.44),OX,puff=5)
    for s in (-1,1):
        a.box((.085,.085,1.0),(s*.345,.33,.85),WD,.012); ball(a,(.09,.09,.1),(s*.345,.33,1.38),BR,8,5)
        a.box((.09,.66,.06),(s*.35,-.03,.68),WD,.015); a.box((.075,.075,.3),(s*.35,-.32,.52),WD,.01); a.box((.075,.4,.045),(s*.35,-.05,.715),OX,0); ball(a,(.09,.07,.08),(s*.35,-.365,.68),BR,8,4)
    a.box((.64,.07,.86),(0,.345,.82),WD,.012); a.cushion((.58,.13,.74),(0,.29,.84),OX,puff=6)
    a.prism([(-.36,1.22),(.36,1.22),(.36,1.28),(.18,1.36),(0,1.4),(-.18,1.36),(-.36,1.28)],.085,WD,(0,.34,0),bevel=.008)
    sun(a,.125,(0,.285,1.315),BR,n=8,d=.03)
    a.socket("seat_1",(0,-.05,.5)); a.collide_box((.8,.78,.5)); a.collide_box((.8,.16,1.4),(0,.32,.7)); a.done()
def chair_archivist():
    a = Asset("chair_archivist","seating",(.58,.58,.95),1000)
    W_="Wood_Walnut"; star(a,.255,.055,W_,n=4,rise=.08)
    a.cyl(.032,.3,(0,0,.27),"Metal_Iron",seg=8); a.cyl(.13,.03,(0,0,.4),W_,seg=10)
    a.box((.5,.48,.045),(0,-.02,.43),W_,.015); a.cushion((.42,.4,.06),(0,-.03,.465),"Fabric_Olive",puff=5,cuts=2)
    for i in range(5):
        x=-.18+i*.09; a.box((.03,.022,.4),(x,.235,.65),W_,0,r=(-7,0,0))
    a.box((.5,.045,.13),(0,.262,.885),W_,.015,r=(-7,0,0))
    for s in (-1,1):
        a.tube([(s*.21,.215,.44),(s*.235,.268,.88)],.02,W_,seg=6); a.tube([(s*.225,.24,.66),(s*.27,.08,.665),(s*.27,-.14,.65)],.022,W_,seg=6); a.tube([(s*.27,-.1,.65),(s*.23,-.12,.44)],.017,W_,seg=6)
    a.socket("seat_1",(0,-.03,.49)); a.collide_box((.5,.5,.5)); a.collide_box((.46,.1,.95),(0,.25,.47)); a.done()
def chair_council():
    a = Asset("chair_council","seating",(.55,.55,.95),900)
    legs(a,.225,.22,.42,.045,WD)
    a.box((.52,.52,.06),(0,0,.4),WD,.01); a.cushion((.48,.47,.1),(0,-.02,.45),OX,puff=5)
    for s in (-1,1): a.box((.045,.045,.55),(s*.235,.245,.67),WD,.008)
    a.box((.52,.05,.07),(0,.245,.915),WD,.012); a.cushion((.42,.08,.36),(0,.225,.69),OX,puff=6,cuts=2); a.box((.44,.03,.38),(0,.255,.69),WD,.006)
    for s in (-1,1): a.box((.045,.44,.035),(s*.25,.01,.64),WD,0); a.box((.04,.04,.24),(s*.25,-.19,.52),WD,0)
    a.cyl(.03,.03,(0,.215,.918),BR,seg=8,r=(90,0,0))
    a.socket("seat_1",(0,-.03,.49)); a.collide_box((.52,.52,.5)); a.collide_box((.52,.08,.95),(0,.24,.475)); a.done()
def chair_wedding():
    a = Asset("chair_wedding","seating",(.45,.48,.95),800)
    legs(a,.19,.19,.43,.035,PW,taper=1); a.box((.44,.44,.04),(0,0,.43),PW,.01); a.cushion((.4,.4,.07),(0,-.01,.465),"Fabric_Cream",puff=5,cuts=2)
    for s in (-1,1): a.box((.035,.035,.5),(s*.195,.205,.7),PW,.006)
    a.box((.44,.045,.06),(0,.205,.92),PW,.012); a.box((.38,.03,.04),(0,.205,.56),PW,.006)
    for x in (-.1,0,.1): a.box((.025,.022,.34),(x,.205,.74),PW,0)
    a.box((.46,.065,.07),(0,.205,.80),"Fabric_Rose",.01)
    for s in (-1,1): a.prism([(0,.0),(s*.12,.065),(s*.12,-.055)],.035,"Fabric_Rose",(0,.245,.80)); a.box((.045,.02,.26),(s*.045,.245,.68),"Fabric_Rose",0,r=(0,s*-8,0))
    a.box((.05,.05,.05),(0,.245,.8),"Fabric_Rose",.01)
    a.socket("seat_1",(0,-.03,.49)); a.collide_box((.42,.44,.48)); a.collide_box((.42,.06,.95),(0,.2,.475)); a.done()
def bench_waiting():
    a = Asset("bench_waiting","seating",(1.8,.55,.85),900)
    W_="Wood_Walnut"
    for s in (-1,1):
        a.box((.06,.53,.05),(s*.8,-.005,.6),W_,.012); a.box((.06,.06,.6),(s*.8,-.22,.3),W_,.01); a.box((.06,.06,.85),(s*.8,.23,.425),W_,.01)
    for i in range(4): a.box((1.76,.115,.035),(0,-.21+i*.13,.44),W_,.008)
    a.box((1.6,.4,.06),(0,0,.4),W_,.008,tone=.85)
    for i in range(3): a.box((1.76,.03,.1),(0,.225,.56+i*.125),W_,.008)
    a.box((.05,.4,.38),(0,0,.19),W_,.008); a.box((1.8,.07,.03),(0,.225,.84),W_,.008)
    a.socket("seat_1",(-.45,-.03,.46)); a.socket("seat_2",(.45,-.03,.46)); a.collide_box((1.8,.5,.46)); a.collide_box((1.8,.08,.85),(0,.23,.425)); a.done()
def throne_wedding():
    a = Asset("throne_wedding","seating",(.75,.7,1.4),1300)
    for x in (-.31,.31):
        for y in (-.29,.29): a.cyl(.025,.32,(x,y,.16),BR,seg=8,top=.04)
    a.box((.72,.68,.08),(0,0,.32),PW,.02); a.cushion((.6,.58,.15),(0,-.03,.42),"Fabric_Rose",puff=5)
    q=[(-.33,.35),(.33,.35),(.35,.95),(.3,1.2),(.17,1.31),(0,1.35),(-.17,1.31),(-.3,1.2),(-.35,.95)]
    a.prism(q,.07,PW,(0,.3,0),bevel=.012); a.prism([(x*.8,.42+(z-.35)*.86) for x,z in q],.05,"Fabric_Rose",(0,.26,0),bevel=.012,tone=1.05)
    for s in (-1,1):
        a.tube([(s*.33,.28,.72),(s*.345,.0,.7),(s*.34,-.24,.66),(s*.335,-.3,.6)],.035,PW,seg=8); a.tube([(s*.335,-.27,.63),(s*.33,-.29,.34)],.028,PW,seg=6)
        ball(a,(.075,.075,.075),(s*.335,-.305,.6),BR,8,4)
    ball(a,(.09,.06,.09),(0,.29,1.355),BR,8,5)
    for i in range(3): ball(a,(.03,.03,.03),((i-1)*.12,.232,.95),BR,6,4)
    a.socket("seat_1",(0,-.05,.49)); a.collide_box((.72,.68,.48)); a.collide_box((.7,.1,1.35),(0,.3,.67)); a.done()
def council_desk_curved():
    # list asks 1.5 m in y; a 45 degree segment with inside radius 3.0 can only be about 0.8 m deep
    a = Asset("council_desk_curved","office",(2.6,.75,.95),1200)
    R1=3.5; c=(0,-(3*cos(radians(22.5))+R1)/2); g=90
    arc(a,3.0,R1,g-22.5,g+22.5,.79,.84,WD,10,c); arc(a,3.05,3.1,g-22.45,g+22.45,.05,.8,"Wood_Walnut",10,c); arc(a,3.03,3.13,g-22.4,g+22.4,0,.09,WD,10,c)
    arc(a,3.0,3.07,g-22.4,g+22.4,.83,.94,"Wood_Walnut",10,c); arc(a,2.985,3.085,g-22.5,g+22.5,.925,.955,BR,10,c)
    for t in (g-22.1,g,g+22.1): a.box((.42,.05,.77),(c[0]+3.27*cos(radians(t)),c[1]+3.27*sin(radians(t)),.41),WD,.006,r=(0,0,t))
    for k in (-1,1):
        t=g+k*11.2; a.box((.03,.86,.42),(c[0]+3.045*cos(radians(t)),c[1]+3.045*sin(radians(t)),.45),OX,.008,r=(0,0,t))
        a.box((.2,.28,.012),(c[0]+3.3*cos(radians(t)),c[1]+3.3*sin(radians(t)),.843),"Paper",0,r=(0,0,t+3*k))
        a.tube([(c[0]+3.13*cos(radians(t)),c[1]+3.13*sin(radians(t)),.83),(c[0]+3.2*cos(radians(t)),c[1]+3.2*sin(radians(t)),1.0-.06)],.012,"Metal_Iron",seg=5)
    for k in (-1,0,1): a.collide_box((.95,.52,.9),(c[0]+3.25*cos(radians(g+k*15)),c[1]+3.25*sin(radians(g+k*15)),.45),rz=k*15)
    a.done()
def council_podium():
    a = Asset("council_podium","office",(.8,.6,1.15),800)
    a.box((.8,.6,.08),(0,0,.04),WD,.012); a.box((.62,.42,.86),(0,0,.48),"Wood_Walnut",.012); a.box((.7,.5,.05),(0,0,.9),WD,.012)
    a.box((.72,.48,.04),(0,.0,.97),WD,.01,r=(12,0,0)); a.box((.6,.04,.04),(0,.2,1.03),WD,0) if 0 else None
    a.box((.3,.24,.012),(.02,.02,.997),"Paper",0,r=(12,0,3))
    sun(a,.18,(0,-.22,.5),BR,n=12,d=.03)
    for s in (-1,1): a.box((.06,.05,.84),(s*.28,-.2,.49),WD,.01)
    a.tube([(-.24,-.12,.95),(-.24,-.14,1.05),(-.22,-.06,1.1)],.011,"Metal_Iron",seg=5); a.cyl(.022,.07,(-.215,-.04,1.115),"Metal_Iron",seg=8,r=(65,0,0))
    a.collide_box((.75,.55,1)); a.done()
def meeting_table_oval():
    a = Asset("meeting_table_oval","office",(3.4,1.6,.76),1200)
    def ov(w,d,n=28): return [(math.copysign(abs(cos(t))**.75,cos(t))*w/2,math.copysign(abs(sin(t))**.75,sin(t))*d/2) for t in (2*pi*(i+.5)/n for i in range(n))]
    flat(a,ov(3.4,1.6),.735,.05,"Wood_Walnut",bevel=.012); flat(a,ov(3.2,1.42),.69,.06,WD); flat(a,ov(2.3,.62),.757,.012,NV)
    for s in (-1,1):
        a.box((.16,.6,.56),(s*.85,0,.39),WD,.015); a.box((.2,1.0,.1),(s*.85,0,.06),WD,.02); a.box((.21,.24,.24),(s*.85,0,.4),BR,.01)
        for y in (-.45,.45): a.box((.14,.1,.03),(s*.85,y,.015),BR,0)
    a.box((1.6,.08,.12),(0,0,.3),WD,.01)
    a.lathe([(0,.76),(.13,.76),(.2,.80),(.21,.815),(.12,.785),(0,.78)],BR,seg=14) if 0 else None
    a.collide_box((3.2,1.45,.76)); a.done()
def reception_counter():
    a = Asset("reception_counter","office",(3,.75,1.1),1300)
    a.box((3.0,.75,.05),(0,0,.9),"Stone_Light",.012); a.box((2.92,.62,.84),(0,.02,.46),WD,.01); a.box((2.96,.68,.1),(0,.02,.05),WD,.01,tone=.85)
    for i in range(4):
        x=-1.08+i*.72; a.box((.58,.05,.54),(x,-.3,.5),"Wood_Walnut",.012); a.cyl(.085,.03,(x,-.325,.5),BR,seg=14,r=(90,0,0))
    # low brass bars, 4 windows
    a.box((2.9,.04,.03),(0,-.12,.94),BR,0); a.box((2.96,.045,.035),(0,-.12,1.083),BR,.006)
    for i in range(5): a.box((.05,.05,.19),(-1.44+i*.72,-.12,1.0),BR,.006)
    for i in range(4):
        for k in range(-3,4):
            if abs(k)>=2 or i==1: a.box((.016,.016,.16),(-1.08+i*.72+k*.09,-.12,1.0),BR,0)
    a.box((.22,.16,.03),(.38,.16,.935),"Paper",0,r=(0,0,5)); a.box((.05,.05,.07),(-.35,.14,.955),OX,.01)
    a.collide_box((3,.7,.95)); a.done()
def rope_post():
    a = Asset("rope_post","office",(.32,.32,1),400)
    a.lathe([(0,0),(.155,0),(.16,.02),(.14,.04),(.04,.065),(.024,.09),(.022,.84),(.04,.86),(.04,.92),(.022,.94),(0,.94)],BR,seg=16)
    ball(a,(.085,.085,.085),(0,0,.96),BR,10,5); a.collide_box((.3,.3,1)); a.done()
def rope_section():
    a = Asset("rope_section","office",(1.2,.06,.35),300,ground=False)
    pts=[(-.57+1.14*i/8,0,.62+.24*(2*i/8-1)**2) for i in range(9)]
    a.tube(pts,.029,OX,seg=8)
    for s in (-1,1): a.cyl(.03,.07,(s*.565,0,.862),BR,seg=8,r=(0,90+s*35,0)); a.tube([(s*.575,0,.87),(s*.59,0,.91),(s*.575,0,.935)],.01,BR,seg=5)
    a.done()
run(globals(),"p1.py")
