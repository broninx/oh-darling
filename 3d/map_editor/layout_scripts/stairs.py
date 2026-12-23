# Stairs in the collision of two rooms: ramps in place of high blocks. Changes only positions in the "-colonly" mesh.
import json,struct,sys,numpy as np
JOBS={'hall_archive':[((-9.7,-7.7),(-4.65,-3.15),.7,.02,.75),((-9.7,-7.7),(-3.2,-1.7),1.4,.73,1.5)],'hall_ground':[((-1.7,1.7),(3.45,4.95),.6,.02,1.05)]} # x, y, old top, new top at the low end, at the high end
for root in sys.argv[1:]:
    for r,boxes in JOBS.items():
        f=f'{root}/rooms/{r}.glb'; b=bytearray(open(f,'rb').read()); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); nd=[x for x in j['nodes'] if 'colonly' in x.get('name','')][0]; c=0
        for p in j['meshes'][nd['mesh']]['primitives']:
            a=j['accessors'][p['attributes']['POSITION']]; v=j['bufferViews'][a['bufferView']]; o=28+n+v.get('byteOffset',0)+a.get('byteOffset',0); s=v.get('byteStride',12)
            for i in range(a['count']):
                x,z,my=struct.unpack_from('<3f',b,o+i*s); y=-my
                for (x0,x1),(y0,y1),top,lo,hi in boxes:
                    if abs(z-top)<.01 and min(abs(x-x0),abs(x-x1))<.01:
                        for e,h in ((y0,lo),(y1,hi)):
                            if abs(y-e)<.012: struct.pack_into('<f',b,o+i*s+4,h); c+=1
        open(f,'wb').write(b); print(f,c)
