"""Batch 6 helpers. They only call the kit (Asset._commit), so that the checks and colours stay the same."""
import sys; sys.path.insert(0, "/home/user/v5/kit")
from od_kit import *
from contextlib import contextmanager
sin, cos, pi = math.sin, math.cos, math.pi

@contextmanager
def sub(a, loc=(0, 0, 0), rz=0, rx=0, ry=0):
    old = a.xf; a.xf = old @ Matrix.Translation(loc) @ rot(rx, ry, rz)
    try: yield
    finally: a.xf = old

def loft(a, rings, mat, tone=None, matf=None, closed=True, caps=True):
    """Skin over rings of points (same count in each)."""
    bm = bmesh.new(); vs = [[bm.verts.new(p) for p in r] for r in rings]; n = len(rings[0])
    for p, q in zip(vs, vs[1:]):
        for i in range(n if closed else n-1): bm.faces.new((p[i], p[(i+1) % n], q[(i+1) % n], q[i]))
    if caps: bm.faces.new(vs[0]); bm.faces.new(vs[-1])
    a._commit(bm, mat, tone=tone, matf=matf)

def sheet(a, f, nu, nv, mat, th=.02, tone=None, matf=None):
    """Closed thin cloth or metal sheet over f(u, v), u and v 0..1. Thickness goes to the back of the surface."""
    P = [[Vector(f(i/nu, j/nv)) for j in range(nv+1)] for i in range(nu+1)]; N = []
    for i in range(nu+1):
        N.append([])
        for j in range(nv+1):
            du = P[min(i+1, nu)][j]-P[max(i-1, 0)][j]; dv = P[i][min(j+1, nv)]-P[i][max(j-1, 0)]
            N[i].append(du.cross(dv).normalized())
    bm = bmesh.new(); T = [[bm.verts.new(p) for p in r] for r in P]; B = [[bm.verts.new(P[i][j]-N[i][j]*th) for j in range(nv+1)] for i in range(nu+1)]
    for i in range(nu):
        for j in range(nv):
            bm.faces.new((T[i][j], T[i+1][j], T[i+1][j+1], T[i][j+1])); bm.faces.new((B[i][j], B[i][j+1], B[i+1][j+1], B[i+1][j]))
    for i in range(nu):
        bm.faces.new((T[i][0], B[i][0], B[i+1][0], T[i+1][0])); bm.faces.new((T[i][nv], T[i+1][nv], B[i+1][nv], B[i][nv]))
    for j in range(nv):
        bm.faces.new((T[0][j], T[0][j+1], B[0][j+1], B[0][j])); bm.faces.new((T[nu][j], B[nu][j], B[nu][j+1], T[nu][j+1]))
    a._commit(bm, mat, tone=tone, matf=matf)

def ball(a, r, loc, mat, seg=6, sq=1, tone=None, tilt=None):
    """Small round fruit, 24 triangles with seg=6."""
    t = tilt if tilt is not None else (a.rng.uniform(-15, 15), a.rng.uniform(-15, 15), a.rng.uniform(0, 60))
    a.lathe([(0, -r*sq), (r*.88, -r*.48*sq), (r*.88, r*.48*sq), (0, r*sq)], mat, loc, seg, t, tone if tone is not None else a.rng.uniform(.88, 1.1))

def torus(a, R0, r, loc, mat, n=16, seg=6, rx=0, ry=0, rz=0, tone=None, sx=1):
    with sub(a, loc, rz, rx, ry): a.tube([(R0*cos(2*pi*i/n)*sx, R0*sin(2*pi*i/n), 0) for i in range(n)], r, mat, seg, tone, closed=True)

def bar(a, p, q, r, mat, seg=6, tone=None): a.tube([p, q], r, mat, seg, tone)

def beam(a, p, q, w, h, mat, bevel=.006, tone=None):
    """Square bar from p to q."""
    p, q = Vector(p), Vector(q); d = q-p; L = d.length
    old = a.xf; a.xf = old @ Matrix.Translation((p+q)/2) @ d.to_track_quat("X", "Z").to_matrix().to_4x4()
    a.box((L, w, h), (0, 0, 0), mat, bevel, tone=tone); a.xf = old

def tyre(a, R0, w, loc, r=(0, 0, 0), seg=14, tone=None):
    a.lathe([(R0*.55, -w*.38), (R0*.9, -w*.5), (R0, -w*.32), (R0, w*.32), (R0*.9, w*.5), (R0*.55, w*.38), (R0*.55, -w*.38)], "Rubber", loc, seg, r, tone)

def drum(a, R0, h, loc, mat, r=(0, 0, 0), seg=14, tone=None, open_top=False):
    pr = [(0, 0), (R0, 0)]
    for z in (.33, .66): pr += [(R0, h*z-.03), (R0+.018, h*z), (R0, h*z+.03)]
    pr += [(R0, h-.03), (R0+.015, h-.015), (R0+.015, h)]
    pr += [(R0-.03, h), (R0-.03, h*.55), (0, h*.55)] if open_top else [(R0-.025, h), (R0-.03, h-.025), (0, h-.025)]
    a.lathe(pr, mat, loc, seg, r, tone)

def bottle(a, loc, mat, h=.3, r=.04, rr=(0, 0, 0), seg=7):
    a.lathe([(0, 0), (r, 0), (r, h*.6), (r*.4, h*.76), (r*.4, h), (0, h)], mat, loc, seg, rr)

def crate(a, w, d, h, mat="Wood_Light", t=.02, slats=2, bevel=.004):
    """Open slat crate, on the floor at 0,0."""
    a.box((w-.02, d-.02, t), (0, 0, t/2), mat, 0, tone=.85)
    for x in (-1, 1):
        for y in (-1, 1): a.box((.035, .035, h-.01), (x*(w/2-t-.012), y*(d/2-t-.012), h/2-.003), mat, 0, tone=.9)
    sh = h/slats
    for i in range(slats):
        z = sh*(i+.5)
        for s in (-1, 1):
            a.box((w, t, sh*.78), (0, s*(d/2-t/2), z), mat, bevel); a.box((t, d-2*t+.008, sh*.78-.01), (s*(w/2-t/2-.005), 0, z), mat, bevel)

def heap(a, w, d, z, r, mat, layers=2, sq=1, jit=.12):
    """Heap of round fruit in a rectangle w x d, on height z."""
    for k in range(layers):
        ww, dd = w-2*r-k*r*1.7, d-2*r-k*r*1.7
        if ww < 0 or dd < 0: break
        nx, ny = max(1, int(ww/(2*r)+.5)+1), max(1, int(dd/(2*r)+.5)+1)
        for i in range(nx):
            for j in range(ny):
                m = mat if isinstance(mat, str) else a.rng.choice(mat)
                ball(a, r*a.rng.uniform(.92, 1.08), (-ww/2+ww*i/max(1, nx-1)+a.rng.uniform(-jit, jit)*r, -dd/2+dd*j/max(1, ny-1)+a.rng.uniform(-jit, jit)*r, z+r*.9*sq+k*r*1.35), m, sq=sq)

def tiny_flower(a, base, h, head, r=.035, stem="Leaf_Green", lean=0):
    x, y, z = base; q = (x+a.rng.uniform(-lean, lean), y+a.rng.uniform(-lean, lean), z+h)
    a.tube([base, q], .007, stem, 3); a.lathe([(0, -r*.5), (r, r*.15), (r*.55, r*.55), (0, r*.35)], head, q, 6, (a.rng.uniform(-20, 20), a.rng.uniform(-20, 20), a.rng.uniform(0, 60)))

def lavender(a, base, h, lean=.05, r=.022, stem="Leaf_Olive"):
    x, y, z = base; dx, dy = a.rng.uniform(-lean, lean), a.rng.uniform(-lean, lean)
    a.tube([base, (x+dx*.6, y+dy*.6, z+h*.6)], .006, stem, 3)
    a.tube([(x+dx*.55, y+dy*.55, z+h*.55), (x+dx*.8, y+dy*.8, z+h*.8), (x+dx, y+dy, z+h)], [r*.6, r, r*.25], "Flower_Lavender", 5)

def sack(a, size, loc, mat, rz=0, tone=None, knot=True):
    """Full rubbish bag with a knot."""
    w, d, h = size; o = a.rng.uniform(0, 99); n = 9; rings = []
    for t, k in ((0, .62), (.12, .92), (.38, 1), (.62, .82), (.80, .45), (.87, .16), (1, .27)):
        rings.append([(w/2*k*cos(2*pi*i/n)*(1+.16*noise.noise((cos(2*pi*i/n)*1.5+o, sin(2*pi*i/n)*1.5, t*2))), d/2*k*sin(2*pi*i/n)*(1+.16*noise.noise((sin(2*pi*i/n)*1.7, o, t*2+i))), t*h) for i in range(n)])
    with sub(a, loc, rz): loft(a, rings, mat, tone)

def fit(a, start, lo, hi, floor=None, layer=None):
    """Scale all points since index `start` into the box lo..hi. floor: cut lower points flat."""
    V = a.layers[layer if layer is not None else a.cur].v; q = V[start:]
    m = [min(p[i] for p in q) for i in range(3)]; M = [max(p[i] for p in q) for i in range(3)]
    V[start:] = [tuple(lo[i]+(p[i]-m[i])/(M[i]-m[i])*(hi[i]-lo[i]) for i in range(3)) for p in q]

def count(a): return len(a.layers[a.cur].v)
NOW = {r["id"]: r for r in json.load(open("/mnt/project-files/assets_v5/current_ids.json"))}
