"""Shared helpers of batch 1 (homes)."""
import sys; sys.path.insert(0, "/home/user/v5/kit")
from od_kit import *
import atexit

def poly(a, pts, z0, z1, mat, bevel=0, tone=None):
    """Outline in plan (x,y), from z0 to z1."""
    bm = bmesh.new(); f = bm.faces.new([bm.verts.new((x, y, z0)) for x, y in pts])
    g = bmesh.ops.extrude_face_region(bm, geom=[f])["geom"]
    bmesh.ops.translate(bm, vec=(0, 0, z1-z0), verts=[v for v in g if isinstance(v, bmesh.types.BMVert)])
    if bevel: bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel, segments=1, profile=.5, affect="EDGES")
    a._commit(bm, mat, tone=tone)

def front(a, pts, y, d, mat, tone=None, bevel=0):
    """Outline (x,z); back at y, sticks out by d to -Y."""
    a.prism(pts, d, mat, (0, y-d/2, 0), bevel=bevel, tone=tone)

def disc(cx, cz, r, n=12, sx=1, sz=1, ph=0):
    return [(cx+sx*r*math.cos(2*math.pi*(i+ph)/n), cz+sz*r*math.sin(2*math.pi*(i+ph)/n)) for i in range(n)]

def cloth(a, w, d, z0, z1, nx, ny, mat=None, matf=None, loc=(0, 0), wave=.012, soft=.045, tone=None, hem=.0):
    """Soft cover: top at z1, sides down to z0, rounded edge. matf(i, j) -> material for a check pattern."""
    def axis(s, n): h = s/2; return [-h-hem, -h, -h+soft]+[-h+soft+(s-2*soft)*k/n for k in range(1, n)]+[h-soft, h, h+hem]
    X, Y = axis(w, nx), axis(d, ny)
    def zz(i, n): return z0 if i in (0, n-1) else z1-soft*.7 if i in (1, n-2) else z1
    bm = bmesh.new(); V = {}
    for i, x in enumerate(X):
        for j, y in enumerate(Y):
            z = min(zz(i, len(X)), zz(j, len(Y)))
            if z == z1: z += wave*(math.sin(i*2.3+j*1.1)+math.cos(j*1.9-i*.7))*.5
            V[i, j] = bm.verts.new((x, y, z))
    tag = {}
    for i in range(len(X)-1):
        for j in range(len(Y)-1):
            f = bm.faces.new((V[i, j], V[i+1, j], V[i+1, j+1], V[i, j+1])); f.material_index = (i*50+j) % 30000
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
    if matf:
        for i in range(len(X)): 
            for j in range(len(Y)): material(matf(i, j))
    a._commit(bm, mat, (*loc, 0), tone=tone, matf=(lambda f: matf(f.material_index//50, f.material_index % 50)) if matf else None)

def legs(a, x, y, h, mat, r=.02, top=.028, seg=8, oy=0):
    for sx in (-1, 1):
        for sy in (-1, 1): a.cyl(r, h, (sx*x, oy+sy*y, h/2), mat, seg=seg, top=top)

def knob(a, x, y, z, mat="Metal_Brass", r=.017):
    a.cyl(r*.7, .032, (x, y-.014, z), mat, seg=8, top=r, r=(90, 0, 0))

BK = ["Fabric_Oxblood", "Fabric_Navy", "Fabric_Cream", "Fabric_Olive", "Fabric_Ochre"]
def books(a, x0, x1, z, hmax, y, depth, fill=1.0, mats=BK):
    """Groups of 3 to 6 blocks with gaps. y = centre."""
    R_ = a.rng; x = x0+.01
    while x < x1-.05:
        for k in range(R_.randint(3, 6)):
            w = R_.uniform(.028, .05); 
            if x+w > x1-.005: return
            h = hmax*R_.uniform(.68, .95); dd = depth*R_.uniform(.8, 1)
            a.box((w, dd, h), (x+w/2, y+(depth-dd)/2, z+h/2-.004), R_.choice(mats), 0, tone=R_.uniform(.88, 1.1)); x += w+.002
        x += R_.uniform(.03, .14)/fill

# Rebuild only some ids: OD_ONLY="a,b" python3 script.py. On z-fighting, print the places.
_done = Asset.done
def _d(self, **k):
    o = os.environ.get("OD_ONLY")
    if o and self.id not in o.split(","): return
    r = _done(self, **k)
    if any("z-fight" in e for e in r["errors"]): _where(self)
    return r
Asset.done = _d
def _where(self):
    seen = {}
    for n, L in self.layers.items():
        for f, p in zip(L.f, L.part):
            v = [Vector(L.v[i]) for i in f]; nn = Vector((0, 0, 0))
            for i in range(1, len(v)-1): nn += (v[i]-v[0]).cross(v[i+1]-v[0])
            if nn.length < 1e-6: continue
            nn.normalize(); key = (round(nn.x, 1), round(nn.y, 1), round(nn.z, 1))
            seen.setdefault(key, []).append((nn.dot(v[0]), p, v, f"{n}:{p}"))
    out = set()
    for k, fs in seen.items():
        ax = max(range(3), key=lambda i: abs(k[i])); o = [i for i in range(3) if i != ax]; fs.sort(key=lambda q: q[0])
        for i, A in enumerate(fs):
            for B in fs[i+1:]:
                if B[0]-A[0] > .0012: break
                if A[3] == B[3]: continue
                if all(min(max(q[j] for q in A[2]), max(q[j] for q in B[2]))-max(min(q[j] for q in A[2]), min(q[j] for q in B[2])) > .002 for j in o):
                    c = [round(sum(q[j] for q in A[2])/len(A[2]), 3) for j in range(3)]; out.add((A[3], B[3], k, tuple(c)))
    print("NOT DELIVERED (places)", self.id, sorted(out)[:8], flush=True)
