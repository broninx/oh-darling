from hh import *
OX="Fabric_Oxblood"; BR="Metal_Brass"; WD="Wood_Dark"; WW="Wood_Walnut"; WG="Wood_Grey"; ZN="Metal_Zinc"; IR="Metal_Iron"; CB="Cardboard"; PP="Paper"; PR="Paint_Red"
FOLD=["Cardboard","Paper","Fabric_Olive","Fabric_Blue","Leather_Brown","Cardboard"]
def cabinet(id, m, tone=1):
    a = Asset(id,"archive",(.48,.62,1.35),700)
    a.box((.48,.53,1.31),(0,.045,.685),m,.012,tone=tone); a.box((.45,.49,.05),(0,.05,.025),"Cut",0)
    for i in range(4):
        o = .085 if i==2 else 0; z=.2+i*.315
        if o:
            for s in (-1,1): a.box((.02,.12,.2),(s*.19,-.24,z-.02),m,0,tone=.8)
            a.box((.36,.09,.02),(0,-.25,z-.1),m,0,tone=.75)
            for k in range(3): a.box((.34,.018,.2+.02*(k%2)),(0,-.215-k*.026,z+.005),["Cardboard","Paper","Cardboard"][k],0)
        a.box((.43,.03,.29),(0,-.225-o,z),m,.008,tone=1.08); a.box((.14,.028,.028),(0,-.248-o,z-.02),BR if m==PR else IR,0); a.box((.12,.016,.05),(0,-.243-o,z+.07),PP,0)
    a.collide_box((.48,.56,1.35),(0,.03,.675)); a.done()
def filing_cabinet(): cabinet("filing_cabinet",ZN)
def filing_cabinet_red(): cabinet("filing_cabinet_red",PR)
def boxx(a, x, y, z, w, d, h, rz=0, lid=True, tone=None, label=True, m=CB):
    old=a.xf; a.xf=old @ Matrix.Translation((x,y,z)) @ rot(z=rz)
    a.box((w-.02,d-.02,h-.01),(0,0,(h-.01)/2),m,0,tone=tone)
    if lid: a.box((w,d,h*.28),(0,0,h*.86),m,0,tone=(tone or 1)*1.07)
    if label: a.box((w*.45,.012,h*.26),(0,-d/2+.007,h*.4),PP,0)
    a.xf=old
def frame(a, W, D, H, levels, back=True):
    for x in (-W/2+.02,W/2-.02):
        for y in (-D/2+.02,D/2-.02): a.box((.04,.04,H),(x,y,H/2),ZN,0)
    for z in levels:
        a.box((W-.01,D-.008,.03),(0,0,z),ZN,.006,tone=1.05)
    for x in (-W/2+.02,W/2-.02):
        n=2 if H>2 else 1
        for i in range(n):
            z0,z1=.2+i*(H-.35)/n,.2+(i+1)*(H-.35)/n; a.tube([(x,-D/2+.03,z0),(x,D/2-.03,z1)],.011,ZN,seg=4)
    if back: a.tube([(-W/2+.03,D/2-.012,.2),(W/2-.03,D/2-.012,H-.15)],.011,ZN,seg=4); a.tube([(W/2-.03,D/2-.022,.2),(-W/2+.03,D/2-.022,H-.15)],.011,ZN,seg=4)
def fill(a, W, D, z, hmax, x0=None, red=False):
    x=-W/2+.07; end=W/2-.07; r=a.rng; last=0
    while x < end-.1:
        k=r.random()
        if k<.42 and last!=1:
            n=r.randint(1,2)
            for i in range(n):
                w=.31
                if x+w>end: break
                h=min(.25,hmax-.05)*r.uniform(.85,1); boxx(a,x+w/2,r.uniform(-.03,0),z+.008,w-.015,D-.12,h,r.uniform(-3,3),tone=r.uniform(.86,1.1)); x+=w+.01
            last=1
        elif k<.86:
            w=min(r.uniform(.25,.5),end-x); books(a,x,x+w,-.03,z+.01,D-.2,min(.32,hmax-.03),FOLD,w=(.04,.075),gap=.05); x+=w+.03; last=2
        else: x+=r.uniform(.12,.25); last=0
def archive_shelf():
    a = Asset("archive_shelf","archive",(2,.55,2.2),2600,seed=5); L=(.1,.53,.96,1.39,1.82); frame(a,2,.55,2.2,L+(2.17,))
    for z in L: fill(a,2,.55,z,.38)
    a.collide_box((2,.55,2.2)); a.done()
def archive_shelf_empty():
    a = Asset("archive_shelf_empty","archive",(2,.55,2.2),700); frame(a,2,.55,2.2,(.1,.53,.96,1.39,1.82,2.17))
    boxx(a,.55,-.02,.545,.3,.4,.22,8); a.collide_box((2,.55,2.2)); a.done()
def archive_shelf_small():
    a = Asset("archive_shelf_small","archive",(1.2,.45,1.5),1500,seed=3); L=(.1,.55,1.0); frame(a,1.2,.45,1.5,L+(1.47,))
    for z in L: fill(a,1.2,.45,z,.4)
    a.collide_box((1.2,.45,1.5)); a.done()
def card_catalog():
    a = Asset("card_catalog","archive",(1.4,.5,1.35),2200)
    a.box((1.36,.36,.89),(0,.055,.875),WW,.012); a.box((1.4,.42,.04),(0,.04,1.33),WW,.01,tone=1.1); a.box((1.4,.41,.05),(0,.04,.44),WW,.01,tone=.9)
    for x in (-.64,.64):
        for y in (-.12,.2): a.box((.06,.06,.42),(x,y,.21),WW,.008,taper=1)
    a.box((1.3,.03,.05),(0,-.12,.14),WW,0); a.box((1.24,.3,.03),(0,.04,.14),WW,0)
    for i in range(8):
        for j in range(5):
            o={(5,3):.06,(2,1):.045}.get((i,j),0); x=-.581+i*.166; z=.545+j*.164
            a.box((.154,.03+o,.15),(x,-.155-o/2,z),WW,0,tone=a.rng.uniform(1.05,1.32)); a.box((.075,.014,.04),(x,-.172-o,z+.025),PP,0); a.box((.04,.028,.02),(x,-.178-o,z-.03),BR,0)
            if o: a.box((.12,o,.02),(x,-.168-o/2+.01,z+.078),PP,0)
    a.collide_box((1.4,.46,1.35),(0,.02,.675)); a.done()
def bx(id, tris, h=.27, red=False, open_=False):
    a = Asset(id,"archive",(.32,.42,h),tris); m=CB
    if not open_:
        a.box((.3,.4,.25),(0,0,.125),m,.006); a.box((.32,.42,.085),(0,0,.2275),m,.008,tone=1.08)
        for s in (-1,1): a.box((.012,.1,.035),(s*.15,0,.13),"Cut",0)
        a.box((.17,.014,.09),(0,-.199,.11),PR if red else PP,0)
        if red: a.box((.10,.012,.03),(0,-.205,.11),PP,0); a.box((.14,.16,.012),(.0,-.02,.268),PR,0,r=(0,0,-6))
    else:
        for s in (-1,1): a.box((.015,.4,.25),(s*.1425,0,.125),m,0); a.box((.29,.015,.25),(0,s*.1925,.125),m,0)
        a.box((.28,.38,.02),(0,0,.012),m,0); a.box((.26,.36,.12),(0,0,.075),PP,0,tone=.85)
        for i in range(7): a.box((.245,.022,.235+.03*(i%3==1)),(0,-.14+i*.045,.135),["Paper","Cardboard","Paper","Fabric_Blue","Paper","Cardboard","Paper"][i],0,r=(-6,0,a.rng.uniform(-2,2)))
        a.box((.2,.014,.29),(.02,.165,.19),PP,0,r=(-8,0,2)); a.box((.16,.014,.08),(0,-.199,.12),PP,0)
    a.collide_box((.32,.42,h)); a.done()
def archive_box(): bx("archive_box",250)
def archive_box_open(): bx("archive_box_open",400,.34,open_=True)
def archive_box_17(): bx("archive_box_17",300,red=True)
def paper_stack():
    a = Asset("paper_stack","archive",(.3,.35,.18),300); z=0
    for i,(h,m) in enumerate(((.03,PP),(.022,CB),(.035,PP),(.02,PP),(.02,"Fabric_Blue"),(.035,PP),(.018,PP))):
        a.box((.235,.305,h+.002),((i%3-1)*.01,(i%2-.5)*.01,z+h/2),m,0,r=(0,0,(0,7,-5,4,-9,3,12)[i]),tone=(1,1,.94,1.05,1,.97,1.06)[i]); z+=h-.0002
    a.collide_box((.28,.33,.18)); a.done()
def folder_open():
    a = Asset("folder_open","office",(.45,.32,.03),200)
    for s in (-1,1): a.box((.226,.32,.01),(s*.112,0,.007+(.002 if s>0 else 0)),CB,.003,r=(0,-s*1.2,0),tone=1+s*.03)
    a.box((.19,.27,.013),(.112,0,.018),PP,0,r=(0,-1.2,3)); a.box((.19,.27,.008),(-.115,-.005,.016),PP,0,r=(0,1.2,-4),tone=.95)
    a.box((.07,.09,.004),(-.15,.07,.0215),"Fabric_Charcoal",0,r=(0,1.2,-4))
    for i in range(4): a.box((.13,.012,.004),(.112,.07-i*.035,.0255),"Fabric_Charcoal",0,r=(0,-1.2,3))
    a.box((.06,.05,.004),(.15,-.08,.0265),PR,0,r=(0,-1.2,3)); a.done()
def name_list():
    a = Asset("name_list","office",(.23,.32,.02),150)
    a.box((.23,.32,.009),(0,0,.0045),WW,0); a.box((.2,.28,.007),(0,-.01,.0105),PP,0)
    for i in range(7): a.box((.12 if i%3 else .09,.014,.003),(.0,.085-i*.031,.0145),"Fabric_Charcoal" if i!=4 else PR,0)
    a.box((.09,.03,.012),(0,.14,.0135),IR,0); a.done()
def archive_table():
    a = Asset("archive_table","archive",(2,1,.76),900)
    for i in range(5): a.box((2.0-(.02 if i%2 else 0),.198,.05),(0,(i-2)*.2,.735),WW,.01,tone=(1,1.1,.93,1.06,.97)[i])
    legs(a,.88,.4,.72,.09,WW,bevel=.012)
    for s in (-1,1): a.box((1.76,.03,.11),(0,s*.4,.66),WW,0,tone=.9); a.box((.04,.8,.09),(s*.88,0,.2),WW,.006); a.box((.03,.76,.11),(s*.88,0,.66),WW,0,tone=.9)
    a.box((1.76,.07,.05),(0,0,.2),WW,.008)
    a.box((.3,.16,.012),(-.6,.2,.763),WG,0,r=(0,0,12)); a.box((.36,.03,.10),(.3,-.412,.66),WW,0,tone=1.2); a.box((.09,.02,.025),(.3,-.43,.66),IR,0)
    a.collide_box((2,1,.76)); a.done()
def archive_trolley():
    a = Asset("archive_trolley","archive",(.9,.5,1),1100,seed=4)
    for x in (-.4,.4):
        for y in (-.21,.21): a.box((.035,.035,.86),(x,y,.52),IR,0); a.cyl(.05,.035,(x,y,.05),"Rubber",seg=10,r=(90,0,0)); a.box((.03,.05,.06),(x,y,.085),IR,0)
        a.tube([(x,-.21,.93),(x*1.05,-.19,.985),(x*1.05,.19,.985),(x,.21,.93)],.015,IR,seg=6)
    for z in (.17,.55): a.box((.86,.46,.03),(0,0,z),WG,.006); a.box((.84,.02,.09),(0,.215,z+.05),WG,0)
    a.box((.86,.5,.025),(0,0,.88),WG,.006)
    M=["Fabric_Oxblood","Fabric_Olive","Leather_Brown","Cardboard","Leather_Brown"]
    books(a,-.36,.3,0,.18,.3,.27,M,w=(.04,.07)); books(a,-.3,.36,0,.56,.3,.27,M,w=(.04,.07))
    for i in range(3): a.box((.24,.3,.04),(-.15+.01*i,0,.91+i*.036),M[i+1],0,r=(0,0,(5,-8,14)[i]))
    a.collide_box((.9,.5,1)); a.done()
def archive_ladder():
    a = Asset("archive_ladder","archive",(.5,.9,2.2),700)
    # A-shape: steps on the front, support behind
    for s in (-1,1):
        a.box((.035,.07,2.22),(s*.215,-.19,1.1),WW,.006,r=(-11.5,0,0),tone=1.05); a.box((.03,.045,2.13),(s*.19,.215,1.055),WW,.005,r=(11.5,0,0),tone=.92)
    for i in range(7):
        z=.25+i*.28; y=-.19-(1.1-z)*math.tan(radians(11.5)); a.box((.42,.12,.03),(0,y,z),WW,.006,tone=1.1)
    a.box((.48,.24,.035),(0,.02,2.17),WW,.01)
    a.box((.38,.03,.05),(0,.337,.45),WW,0); a.box((.38,.03,.05),(0,.172,1.27),WW,0)
    for s in (-1,1): a.tube([(s*.2,-.27,.8),(s*.19,.285,.8)],.009,IR,seg=5)
    a.collide_box((.5,.88,2.2)); a.done()
def map_cabinet():
    a = Asset("map_cabinet","archive",(1.2,.9,.95),1000)
    a.box((1.16,.8,.86),(0,.03,.5),WW,.012); a.box((1.2,.87,.04),(0,.015,.93),WW,.01,tone=1.1); a.box((1.2,.85,.1),(0,.02,.05),WW,.01,tone=.85)
    for i in range(7):
        o=.05 if i==4 else 0; z=.175+i*.107
        a.box((1.08,.03+o,.095),(0,-.38-o/2,z),WW,0,tone=a.rng.uniform(1.08,1.25))
        for s in (-1,1): a.box((.1,.024,.022),(s*.32,-.402-o,z),BR,0)
        a.box((.09,.012,.035),(0,-.398-o,z),PP,0)
    a.box((.62,.44,.012),(-.12,.05,.953),PP,0,r=(0,0,5)); a.cyl(.028,.6,(.3,.1,.972),PP,seg=8,r=(90,0,-20),tone=.92)
    a.collide_box((1.2,.86,.95)); a.done()
def wall_corkboard_archive():
    a = Asset("wall_corkboard_archive","archive",(1.6,.08,1.1),900,ground=False)
    a.box((1.54,.03,1.04),(0,-.017,.55),CB,0,tone=.85)
    for s in (-1,1): a.box((.05,.05,1.1),(s*.775,-.025,.55),WW,.008)
    for z in (.025,1.075): a.box((1.54,.048,.05),(0,-.025,z),WW,.008)
    pins=[]
    for x,z,w,h,m,t in ((-.55,.78,.2,.27,PP,4),(-.22,.62,.24,.18,PP,-5),(.12,.84,.2,.26,PP,3),(.5,.76,.26,.2,"Fabric_Blue",-3),(-.5,.32,.26,.2,PP,-4),(-.08,.26,.18,.25,"Fabric_Ochre",5),(.28,.4,.2,.27,PP,-3),(.58,.3,.18,.24,PP,6)):
        a.box((w,.014,h),(x,-.036,z),m,0,r=(0,t,0)); a.box((w*.7,.012,h*.35),(x,-.040,z+h*.14),"Fabric_Charcoal" if m==PP and w<.22 else m,0,r=(0,t,0),tone=.8)
        q=(x,-.058,z+h*.42); pins.append(q); a.cyl(.015,.035,(q[0],-.055,q[2]),PR,seg=6,r=(90,0,0))
    for i,j in ((0,1),(1,2),(2,3),(1,5),(5,6),(6,7),(4,1)): a.tube([pins[i],pins[j]],.006,PR,seg=4)
    a.done()
def wall_pipes():
    a = Asset("wall_pipes","archive",(3,.25,.6),700,ground=False)
    a.tube([(-1.5,-.10,.46),(1.5,-.10,.46)],.07,"Metal_Rust",seg=10); a.tube([(-1.5,-.075,.2),(-.2,-.075,.2),(-.12,-.075,.16),(-.12,-.075,.0)],.042,ZN,seg=8); a.tube([(.2,-.07,.0),(.2,-.07,.24),(.26,-.07,.29),(1.5,-.07,.29)],.03,"Metal_Copper",seg=8)
    for x in (-1.0,0.35,1.15): a.cyl(.09,.07,(x,-.10,.46),IR,seg=10,r=(0,90,0)); a.box((.05,.11,.05),(x,-.054,.52),IR,0)
    for x,z in ((-.8,.2),(.9,.29)): a.box((.05,.08,.09),(x,-.039,z),IR,0)
    ring(a,.05,.075,-.012,.012,PR,12,(-.3,-.225,.46),(90,0,0)); a.cyl(.016,.12,(-.3,-.18,.46),IR,seg=6,r=(90,0,0)); a.box((.12,.016,.02),(-.3,-.225,.46),PR,0); a.box((.02,.016,.12),(-.3,-.225,.46),PR,0)
    a.cyl(.085,.1,(-.3,-.1,.46),IR,seg=10,r=(0,90,0)); a.box((.05,.05,.05),(-.3,-.075,.56),IR,0)
    a.collide_box((3,.2,.6),(0,-.1,.3)); a.done()
def cage_wall():
    a = Asset("cage_wall","archive",(2,.08,2.3),900)
    for s in (-1,1): a.box((.05,.05,2.3),(s*.975,0,1.15),IR,.008); a.box((.1,.08,.04),(s*.945,0,.02),IR,0)
    for z in (.12,1.15,2.275): a.box((1.93,.045,.05),(0,0,z),IR,.006)
    for i in range(23): a.box((.013,.013,2.16),(-.88+i*.08,-.006,1.19),ZN,0)
    for i in range(26): a.box((1.92,.012,.012),(0,.005,.2+i*.08),ZN,0)
    a.box((.3,.02,.2),(.45,-.022,1.55),PR,0) ; a.box((.2,.02,.05),(.45,-.03,1.55),PP,0)
    a.collide_box((2,.08,2.3)); a.done()
def typewriter():
    a = Asset("typewriter","office",(.38,.36,.24),900); m="Fabric_Charcoal"; m="Paint_Green"
    a.box((.34,.34,.05),(0,0,.03),m,.012); a.box((.34,.17,.11),(0,.075,.1),m,.02,taper=.92); a.box((.26,.1,.02),(0,.0,.155),"Cut",0,r=(14,0,0))
    for j in range(4):
        for i in range(8-(j==0)*3): a.box((.024,.022,.016),((i-(7-(j==0)*3)/2)*.033+(j%2)*.008,-.142+j*.036,.062+j*.011),"Paper",0)
    for j in range(4): a.box((.29,.034,.012+j*.011),(0,-.142+j*.036,.052+j*.0055),m,0,tone=.8)
    a.cyl(.026,.36,(0,.1,.175),"Rubber",seg=10,r=(0,90,0))
    for s in (-1,1): a.cyl(.032,.03,(s*.175,.1,.175),IR,seg=10,r=(0,90,0))
    a.box((.21,.012,.13),(0,.125,.18),PP,0,r=(-14,0,0)); a.tube([(-.165,.1,.195),(-.18,.03,.2)],.007,ZN,seg=5)
    a.done()
def computer_old():
    a = Asset("computer_old","office",(.48,.52,.45),900); m="Fabric_Cream"; m="Plaster_Cream"
    a.box((.42,.3,.09),(0,.1,.045),m,.01); a.box((.14,.02,.02),(.1,-.052,.055),"Cut",0); a.box((.2,.2,.03),(0,.1,.1),m,0,tone=.85)
    a.box((.40,.06,.33),(0,-.005,.275),m,.015); a.box((.38,.2,.31),(0,.12,.275),m,.02,r=(0,0,0),tone=.96); a.box((.28,.1,.22),(0,.215,.27),m,.02,tone=.9)
    a.box((.33,.02,.25),(0,-.031,.285),"Cut",0); a.box((.03,.016,.015),(.15,-.037,.13),"Paint_Green",0)
    a.box((.47,.17,.028),(0,-.172,.014),m,.006,tone=1.03)
    for j in range(3): a.box((.36,.034,.014),(-.035,-.215+j*.043,.032),m,0,tone=.82)
    a.box((.06,.12,.014),(.19,-.172,.032),m,0,tone=.82)
    for i in range(4): a.box((.26,.03,.012),(0,.1+i*.04,.43),"Cut",0) if i<2 else None
    a.box((.05,.05,.02),(0,.1,.44),m,0)
    a.layer("screen"); a.box((.30,.012,.22),(0,-.039,.285),"Screen_Blue",0); a.layer(); a.done()
run(globals(),"p2.py")
