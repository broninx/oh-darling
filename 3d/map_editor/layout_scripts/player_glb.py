# Makes a small copy of the game's mc.glb for the walk mode: 3 clips, small pictures, no normal map.
import json,struct,io,sys
from PIL import Image
src,out=sys.argv[1:3]; b=open(src,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); B=b[28+n:]
j['animations']=[a for a in j['animations'] if a['name'] in('Man_Idle','Man_Walk','Man_Jog')]
for m in j['materials']: m.pop('normalTexture',None); m.pop('occlusionTexture',None); m.get('pbrMetallicRoughness',{}).pop('metallicRoughnessTexture',None)
tex=sorted({m['pbrMetallicRoughness']['baseColorTexture']['index'] for m in j['materials'] if 'baseColorTexture' in m.get('pbrMetallicRoughness',{})})
imgs=[]; 
for t in tex:
    im=j['images'][j['textures'][t]['source']]; v=j['bufferViews'][im['bufferView']]; o=v.get('byteOffset',0); p=Image.open(io.BytesIO(B[o:o+v['byteLength']])); alpha=p.mode in('RGBA','LA') and p.getchannel('A').getextrema()[0]<250
    s=256 if 'eye' in im['name'] or 'shoe' in im['name'] else 512; q=io.BytesIO(); p=p.convert('RGBA' if alpha else 'RGB'); p.thumbnail((s,s),Image.LANCZOS); p.save(q,'PNG' if alpha else 'JPEG',**({} if alpha else {'quality':85})); imgs.append((im['name'],'image/png' if alpha else 'image/jpeg',q.getvalue()))
samp=[j['textures'][t].get('sampler') for t in tex]
for m in j['materials']:
    t=m.get('pbrMetallicRoughness',{}).get('baseColorTexture'); 
    if t: t['index']=tex.index(t['index'])
used=set()
for m in j['meshes']:
    for p in m['primitives']:
        for k in list(p['attributes']):
            if k in('TANGENT','TEXCOORD_1','COLOR_0'): del p['attributes'][k]
        p.pop('targets',None); used|={p['indices'],*p['attributes'].values()}
used|={s['inverseBindMatrices'] for s in j['skins']}
for a in j['animations']:
    keep=[c for c in a['channels'] if c['target']['path']!='scale']; ns=[]
    for c in keep: ns.append(a['samplers'][c['sampler']]); c['sampler']=len(ns)-1
    a['channels']=keep; a['samplers']=ns
    for s in ns: used|={s['input'],s['output']}
C={5120:1,5121:1,5122:2,5123:2,5125:4,5126:4}; T={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
data=bytearray(); views=[]; acc=[]; new={}
def put(x):
    while len(data)%4: data.append(0)
    views.append({'buffer':0,'byteOffset':len(data),'byteLength':len(x)}); data.extend(x); return len(views)-1
for i in sorted(used):
    a=dict(j['accessors'][i]); v=j['bufferViews'][a['bufferView']]; e=C[a['componentType']]*T[a['type']]; o=v.get('byteOffset',0)+a.get('byteOffset',0); st=v.get('byteStride',e); a['bufferView']=put(b''.join(B[o+k*st:o+k*st+e] for k in range(a['count']))); a.pop('byteOffset',None); new[i]=len(acc); acc.append(a)
for m in j['meshes']:
    for p in m['primitives']: p['indices']=new[p['indices']]; p['attributes']={k:new[x] for k,x in p['attributes'].items()}
for s in j['skins']: s['inverseBindMatrices']=new[s['inverseBindMatrices']]
for a in j['animations']:
    for s in a['samplers']: s['input']=new[s['input']]; s['output']=new[s['output']]
j['images']=[{'name':n,'mimeType':t,'bufferView':put(x)} for n,t,x in imgs]; j['textures']=[{'source':i,**({'sampler':samp[i]} if samp[i] is not None else {})} for i in range(len(tex))]
j['accessors']=acc; j['bufferViews']=views; j['buffers']=[{'byteLength':len(data)}]
t=json.dumps(j,separators=(',',':')).encode(); t+=b' '*(-len(t)%4); data+=b'\0'*(-len(data)%4)
open(out,'wb').write(struct.pack('<III',0x46546c67,2,28+len(t)+len(data))+struct.pack('<II',len(t),0x4e4f534a)+t+struct.pack('<II',len(data),0x4e4942)+data)
print(len(data),[(a['name'],len(a['channels'])) for a in j['animations']],[(n,len(x)) for n,_,x in imgs], j.get('extensionsUsed'), [n.get('name') for n in j['nodes']][-8:])
