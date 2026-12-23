"""Batch 4 helpers on top of od_kit."""
import sys; sys.path.insert(0, "/home/user/v5/kit")
from od_kit import *
from math import sin, cos, pi, radians, sqrt
def flat(a, poly, z, h, mat, c=(0,0), rz=0, bevel=0, tone=None):
    """Outline [(x,y)] lying flat, centre height z, thickness h."""
    a.prism([(x,-y) for x,y in poly], h, mat, (c[0],c[1],z), bevel, (90,0,rz), tone)
def arc(a, r0, r1, a0, a1, z0, z1, mat, n=8, c=(0,0), tone=None):
    """Curved block, angles in degrees."""
    bm = bmesh.new(); rows = []
    for i in range(n+1):
        t = radians(a0+(a1-a0)*i/n)
        rows.append([bm.verts.new((c[0]+r*cos(t), c[1]+r*sin(t), z)) for r,z in ((r0,z0),(r1,z0),(r1,z1),(r0,z1))])
    for p,q in zip(rows, rows[1:]):
        for k in range(4): bm.faces.new((p[k],p[(k+1)%4],q[(k+1)%4],q[k]))
    bm.faces.new(rows[0]); bm.faces.new(rows[-1])
    a._commit(bm, mat, tone=tone)
def ring(a, r0, r1, z0, z1, mat, seg=24, loc=(0,0,0), r=(0,0,0), tone=None):
    a.lathe([(r0,z0),(r1,z0),(r1,z1),(r0,z1),(r0,z0)], mat, loc, seg, r, tone)
def ball(a, size, loc, mat, seg=10, rings=5, r=(0,0,0), tone=None):
    pr = [(sin(pi*i/rings)*.5 if 0<i<rings else 0, -cos(pi*i/rings)*.5) for i in range(rings+1)]
    old = a.xf; a.xf = old @ Matrix.Translation(loc) @ rot(*r) @ Matrix.Diagonal((*size,1))
    a.lathe(pr, mat, (0,0,0), seg, tone=tone); a.xf = old
def legs(a, x, y, h, s, mat, z0=0, bevel=.006, taper=1):
    for i in (-1,1):
        for j in (-1,1): a.box((s,s,h), (i*x,j*y,z0+h/2), mat, bevel, taper=taper)
def books(a, x0, x1, y, z, d, hmax, mats, w=(.03,.06), gap=.15):
    x = x0; k = 0
    while x < x1-.03:
        if a.rng.random() < gap and k: x += a.rng.uniform(.05,.12); k = 0; continue
        ww = min(a.rng.uniform(*w), x1-x); hh = hmax*a.rng.uniform(.72,1)
        a.box((ww-.002, d*a.rng.uniform(.85,1), hh), (x+ww/2, y, z+hh/2-.004), a.rng.choice(mats), 0, tone=a.rng.uniform(.88,1.1)); x += ww; k += 1
def sun(a, r, loc, mat, n=12, d=.03, rr=(0,0,0), core=.45):
    """Upright sun: disc and rays, front to -Y."""
    old = a.xf; a.xf = old @ Matrix.Translation(loc) @ rot(*rr)
    a.cyl(r*core, d*1.5, (0,0,0), mat, seg=16, r=(90,0,0), bevel=min(.008,d*.3))
    for i in range(n):
        t = 2*pi*i/n; L = 1 if i%2==0 else .78; w = .55*pi/n
        a.prism([(r*core*.9*cos(t-w),r*core*.9*sin(t-w)),(r*L*cos(t),r*L*sin(t)),(r*core*.9*cos(t+w),r*core*.9*sin(t+w))], d, mat)
    a.xf = old
def paper(a, loc, rz=0, s=(.21,.29), h=.012, tone=None): a.box((*s,h), loc, "Paper", 0, r=(0,0,rz), tone=tone)
def drawer_face(a, w, h, loc, mat, knob="Metal_Brass", kw=.1, bevel=.006, d=.03):
    a.box((w,d,h), loc, mat, bevel); a.box((kw,.03,.022), (loc[0],loc[1]-d/2-.01,loc[2]), knob, 0)
_Base = Asset
class Asset(_Base):
    """Before the checks: find faces of two parts that lie in one plane and push the smaller face 2.5 mm in."""
    def _sep(self):
        for it in range(8):
            V, T, own = [], [], []
            for n, L in self.layers.items():
                if n == "exterior": continue
                o = len(V); V += [Vector(v) for v in L.v]
                for fi, f in enumerate(L.f):
                    a0 = V[o+f[0]]; nn = Vector((0,0,0))
                    for i in range(1, len(f)-1): nn += (V[o+f[i]]-a0).cross(V[o+f[i+1]]-a0)
                    if nn.length < 1e-10: continue
                    ar = nn.length/2; nn.normalize()
                    tris = [(f[0],f[i],f[i+1]) for i in range(1,len(f)-1)] if len(f) <= 4 else [tuple(f[k] for k in t) for t in __import__("mathutils").geometry.tessellate_polygon([[V[o+k] for k in f]])]
                    for t in tris: T.append(tuple(o+k for k in t)); own.append((n, fi, L.part[fi], nn, ar))
            tree = BVHTree.FromPolygons(V, T); mv = {}
            W = ((.34,.33,.33),(.8,.1,.1),(.1,.8,.1),(.1,.1,.8),(.48,.48,.04),(.04,.48,.48),(.48,.04,.48),(.94,.03,.03),(.03,.94,.03),(.03,.03,.94))
            for i, t in enumerate(T):
                A = own[i]; a,b,c = (V[k] for k in t)
                for w in W:
                    p = a*w[0]+b*w[1]+c*w[2]
                    for h in tree.find_nearest_range(p, .0016):
                        B = own[h[2]]
                        if B[2] != A[2] and B[3].dot(A[3]) > .9985: 
                            s = A if (A[4],A[2]) < (B[4],B[2]) else B; mv[(s[0],s[1])] = s[3]
            if not mv: return
            done = {}
            for (n, fi), nn in mv.items():
                L = self.layers[n]
                for k in L.f[fi]:
                    q = done.setdefault((n,k), [])
                    if any(abs(nn.dot(m)) > .9 for m in q): continue
                    q.append(nn); L.v[k] = tuple(Vector(L.v[k])-nn*.0025)
    def done(self, **k):
        self._sep()
        if self.wall:      # wall assets: origin at the middle of the back
            zs = [v[2] for L in self.layers.values() for v in L.v]; m = (min(zs)+max(zs))/2; M = Matrix.Translation((0,0,-m))
            for L in self.layers.values(): L.v = [(x,y,z-m) for x,y,z in L.v]
            self.cols = [(s,M@q) for s,q in self.cols]; self.sockets = [(n,M@q) for n,q in self.sockets]
        return super().done(**k)
def run(g, fn):
    A = sys.argv[1:]; ALL = [k for k,v in g.items() if callable(v) and getattr(v,"__code__",None) and v.__code__.co_argcount==0 and v.__code__.co_filename.endswith(fn)]
    if A and "/" in A[0]: n, m = map(int, A[0].split("/")); ALL = ALL[n::m]
    elif A: ALL = [k for k in ALL if k in A]
    for k in ALL:
        try: g[k]()
        except Exception as e: import traceback; traceback.print_exc(); print("Error in", k, e)
