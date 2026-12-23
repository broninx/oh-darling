import json,math,struct,glob,os,hashlib,sys
import numpy as np
ROOT='/home/user/work/package'; ART=ROOT+'/art/models/map_assets'
FILES={os.path.basename(f)[:-4]:f for f in glob.glob(ART+'/**/*.glb',recursive=True)}
_m={}
def mesh(id):
    """triangles in Blender axes: visible (without _exterior), and the box"""
    if id in _m: return _m[id]
    b=open(FILES[id],'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); bn=b[28+n:]
    def acc(i):
        a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; t={5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1'}[a['componentType']]; k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
        off=v.get('byteOffset',0)+a.get('byteOffset',0); st=v.get('byteStride',0); sz=np.dtype(t).itemsize*k
        if st and st!=sz: return np.stack([np.frombuffer(bn,t,k,off+st*q) for q in range(a['count'])])
        return np.frombuffer(bn,t,a['count']*k,off).reshape(-1,k)
    T=[]; sock={}
    def mat(d):
        if 'matrix' in d: return np.array(d['matrix'],float).reshape(4,4).T
        M=np.eye(4); x,y,z,w=d.get('rotation',[0,0,0,1]); R=np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])
        M[:3,:3]=R*np.array(d.get('scale',[1,1,1])); M[:3,3]=d.get('translation',[0,0,0]); return M
    def walk(i,P):
        d=j['nodes'][i]; M=P@mat(d); nm=d.get('name','')
        if nm.startswith('SOCKET'): p=M[:3,3]; sock[nm]=(p[0],-p[2],p[1])
        if 'mesh' in d and 'colonly' not in nm and not nm.endswith('_exterior'):
            for p in j['meshes'][d['mesh']]['primitives']:
                v=acc(p['attributes']['POSITION']).astype(float); ix=acc(p['indices']).ravel().astype(int) if 'indices' in p else np.arange(len(v))
                v=(M@np.c_[v,np.ones(len(v))].T).T[:,:3]; v=np.c_[v[:,0],-v[:,2],v[:,1]]; T.append(v[ix].reshape(-1,3,3))
        for c in d.get('children',[]): walk(c,M)
    for r in j['scenes'][j.get('scene',0)]['nodes']: walk(r,np.eye(4))
    T=np.concatenate(T); _m[id]=(T,T.reshape(-1,3).min(0),T.reshape(-1,3).max(0),sock); return _m[id]
def top(o,x,y,below=99):
    T=mesh(o['asset'])[0]; a=math.radians(o['rotation'][2]); dx,dy=x-o['position'][0],y-o['position'][1]; s=o['scale']
    px,py=(dx*math.cos(a)+dy*math.sin(a))/s[0],(-dx*math.sin(a)+dy*math.cos(a))/s[1]
    A,B,C=T[:,0],T[:,1],T[:,2]; d=(B[:,0]-A[:,0])*(C[:,1]-A[:,1])-(C[:,0]-A[:,0])*(B[:,1]-A[:,1]); ok=np.abs(d)>1e-10; d=np.where(ok,d,1)
    u=((px-A[:,0])*(C[:,1]-A[:,1])-(C[:,0]-A[:,0])*(py-A[:,1]))/d; v=((B[:,0]-A[:,0])*(py-A[:,1])-(px-A[:,0])*(B[:,1]-A[:,1]))/d
    h=ok&(u>=-1e-6)&(v>=-1e-6)&(u+v<=1+1e-6); z=(A[:,2]+u*(B[:,2]-A[:,2])+v*(C[:,2]-A[:,2]))[h]+o['position'][2]; z=z[z<=below]
    return z.max() if len(z) else None
def nice(i):
    t=i.replace('wall_','').replace('ceiling_','').replace('_',' ').strip(); return t[0].upper()+t[1:]
class Place:
    def __init__(s,id,floor): s.id=id; s.floor=floor; s.o=[]; s.off=(0,0); s.n={}; s.rooms=[]
    def add(s,asset,x,y,z=0,rz=0,name=None,scale=(1,1,1),**k):
        b=name or nice(asset); s.n[b]=s.n.get(b,0)+1; nm=b if s.n[b]==1 else f'{b}.{s.n[b]-1:03d}'
        o=dict(id=hashlib.sha1(f'{s.id}/{nm}'.encode()).hexdigest()[:8],name=nm,kind='asset',asset=asset,position=[round(x+s.off[0],3),round(y+s.off[1],3),round(z,3)],rotation=[0,0,(rz+180)%360-180],scale=list(scale)); s.o.append(o); return o
    def room(s,asset,x=0,name='Room'):
        s.off=(x,0); o=s.add(asset,0,0,name=name); s.rooms.append(o); return o
    def on(s,asset,x,y,rz=0,below=2.0,**k):
        """stands on the highest surface below this point"""
        X,Y=x+s.off[0],y+s.off[1]; z=[t for o in s.o if o['kind']=='asset' and not o['asset'].startswith(('ceiling_','wall_')) for t in [top(o,X,Y,below)] if t is not None]
        z=max(z); 
        if z<.1: print(f'  {s.id}: {asset} at {x},{y} stands on the floor')
        return s.add(asset,x,y,z,rz,**k)
    def exit(s,x,y,z=0,rz=0,to='town',name='Exit'):
        s.o.append(dict(id=hashlib.sha1(f'{s.id}/{name}/{to}'.encode()).hexdigest()[:8],name=name,kind='marker',marker='door',to=to,position=[round(x+s.off[0],3),round(y+s.off[1],3),z],rotation=[0,0,rz],scale=[.4,.4,.4]))
    def check(s):
        B=[]
        for o in s.o:
            if o['kind']!='asset' or o in s.rooms: continue
            T,lo,hi,_=mesh(o['asset']); a=math.radians(o['rotation'][2]); c=[(x*q[0]*math.cos(a)-y*q[1]*math.sin(a),x*q[0]*math.sin(a)+y*q[1]*math.cos(a)) for q in [o['scale']] for x in(lo[0],hi[0]) for y in(lo[1],hi[1])]
            p=o['position']; B.append((o,min(v[0] for v in c)+p[0],min(v[1] for v in c)+p[1],lo[2]+p[2],max(v[0] for v in c)+p[0],max(v[1] for v in c)+p[1],hi[2]+p[2]))
        e=.03
        for i,a in enumerate(B):
            for b in B[i+1:]:
                if any('rug' in q[0]['asset'] for q in(a,b)): continue
                d=[min(a[4+k],b[4+k])-max(a[1+k],b[1+k]) for k in range(3)]
                if all(v>e for v in d) and min(d[:2])>.06: print(f"  {s.id}: {a[0]['name']} x {b[0]['name']}  overlap {d[0]:.2f} {d[1]:.2f} {d[2]:.2f}")
            # walls: room triangles inside the box
            for r in s.rooms:
                R=mesh(r['asset'])[0]+np.array(r['position']); g=.05; m=(R.max(1)[:,0]>a[1]+g)&(R.min(1)[:,0]<a[4]-g)&(R.max(1)[:,1]>a[2]+g)&(R.min(1)[:,1]<a[5]-g)&(R.max(1)[:,2]>a[3]+.12)&(R.min(1)[:,2]<a[6]-.05)
                if m.any() and not a[0]['asset'].startswith('door_'): t=R[m]; print(f"  {s.id}: {a[0]['name']} is in the room mesh near {np.round(t.reshape(-1,3).min(0)-r['position'],2)} {np.round(t.reshape(-1,3).max(0)-r['position'],2)}")
    def save(s):
        s.check(); f=f'{ROOT}/data/maps/interiors/{s.id}.json'; m=json.load(open(f)); m['objects']=s.o; m['floor']=dict(zip(('width','depth','height'),s.floor)); h={k:v for k,v in m.items() if k!='objects'}
        t=json.dumps(h,indent=2,ensure_ascii=False)[:-2]; open(f,'w').write(t+',\n  "objects": [\n    '+',\n    '.join(json.dumps(o,ensure_ascii=False,separators=(',',':')) for o in s.o)+'\n  ]\n}\n'); print(s.id,len(s.o),'objects')
