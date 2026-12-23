import json,sys,math; sys.path.insert(0,'/home/user/work/layout')
from lib import mesh
import numpy as np
d=json.load(open('/mnt/project-files/assets_v5/reference/building_fronts.json')); out={}
for k in list(d)+['neon_padma','town_hall']:
    T,lo,hi,s=mesh(k); f={'neon_padma':8,'town_hall':270}.get(k,d.get(k,{}).get('front_deg'))
    
    V=np.asarray(T).reshape(-1,3); a=math.radians(f); u=np.array([math.cos(a),math.sin(a)]); l=np.array([-u[1],u[0]])
    P=V[:,:2]@u; L=V[:,:2]@l; low=V[:,2]<2.7; g=V[:,2]<.5; w=(V[:,2]>3)&(V[:,2]<4.5)
    D=np.array(s['SOCKET_door_1'][:2]); 
    out[k]=dict(front=f,F=float(P[low].max()),B=float(P[w].min()),wallF=float(P[w].max()),l0=float(L[w].min()),l1=float(L[w].max()),door=[float(D@u),float(D@l)],doorz=float(s['SOCKET_door_1'][2]),h=float(hi[2]))
json.dump(out,open('/home/user/work/layout/frames.json','w'),indent=0)
for k,v in out.items(): print(k,{a:(round(b,1) if not isinstance(b,list) else [round(c,1) for c in b]) for a,b in v.items()})
