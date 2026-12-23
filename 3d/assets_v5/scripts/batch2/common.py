import sys, math; sys.path.insert(0, "/home/user/v5/kit")
from od_kit import *
S2 = (-1, 1)
def leg(a, p0, p1, s, mat, taper=1, bevel=.006, tone=None):
    """Square leg from the floor point p0 to p1, flat on both ends. s = side at the bottom."""
    a.box((s, s, p1[2]-p0[2]), (p0[0], p0[1], (p0[2]+p1[2])/2), mat, bevel, taper=taper, shear=(p1[0]-p0[0], p1[1]-p0[1]), tone=tone)
def plan(a, poly, h, mat, z, bevel=0, tone=None, x=0, y=0):
    """Outline [(x, y)] seen from above, with thickness h, centre height z."""
    a.prism([(px, -py) for px, py in poly], h, mat, (x, y, z), bevel, r=(90, 0, 0), tone=tone)
def arc(w, sag, t, n=5):
    """Curved rail outline: ends in front, centre behind."""
    f = [(-w/2+w*i/n, sag*(1-(2*i/n-1)**2)) for i in range(n+1)]
    return f + [(x, y+t) for x, y in reversed(f)]
def remap(a, fn, n0):
    """Move the points that were added after n0 with fn(x, y, z)."""
    v = a.layers[a.cur].v; v[n0:] = [tuple(fn(*p)) for p in v[n0:]]
def count(a): return len(a.layers[a.cur].v)
def oval(a, prof, mat, loc, sx, sy, seg=18, tone=None, sq=2):
    """Lathe with an oval (sq=2) or rounded-square (sq=3..5) plan. The radius is multiplied by sx and sy."""
    n = count(a); a.lathe(prof, mat, loc, seg, tone=tone)
    def fn(x, y, z):
        x -= loc[0]; y -= loc[1]; r = math.hypot(x, y)
        if r < 1e-6: return (loc[0], loc[1], z)
        k = r/(abs(x)**sq+abs(y)**sq)**(1/sq)
        return (loc[0]+x*k*sx, loc[1]+y*k*sy, z)
    remap(a, fn, n)
def blade(a, base, side, length, width, mat, az, tilt, droop, fold=.2, tone=None):
    """Flat leaf with a free outline. side = [(t along, half width 0..1)], t rises."""
    bm = bmesh.new(); tmax = max(t for t, w in side); N = 12; pts = [Vector((0, 0, 0))]; ang = R(tilt)
    dirs = [ang-R(droop)*i/N for i in range(N+1)]
    for i in range(N): pts.append(pts[-1]+Vector((math.cos(dirs[i]), 0, math.sin(dirs[i])))*length/N)
    def at(t):
        t = max(0, min(1, t))*N; i = min(N-1, int(t)); return pts[i].lerp(pts[i+1], t-i)
    rows = []
    for t, w in side:
        p = at(t)
        if w < 1e-4: rows.append([bm.verts.new(p)])
        else: rows.append([bm.verts.new(p+Vector((0, w*width/2, w*width/2*fold))), bm.verts.new(p), bm.verts.new(p+Vector((0, -w*width/2, w*width/2*fold)))])
    for x, y in zip(rows, rows[1:]):
        if len(x) == 1 and len(y) == 1: continue
        if len(x) == 1: bm.faces.new((x[0], y[1], y[0])); bm.faces.new((x[0], y[2], y[1]))
        elif len(y) == 1: bm.faces.new((x[1], y[0], x[0])); bm.faces.new((x[2], y[0], x[1]))
        else: bm.faces.new((x[1], y[1], y[0], x[0])); bm.faces.new((x[2], y[2], y[1], x[1]))
    a._commit(bm, mat, base, (0, 0, az), tone, recalc=False)
def pot(a, r, h, mat="Terracotta", seg=14, z=0):
    """Pot with rim and soil. The soil surface is at z+h*.86."""
    a.lathe([(0, z), (r*.68, z), (r*.9, z+h*.74), (r, z+h*.74), (r, z+h), (r*.84, z+h), (r*.8, z+h*.82), (0, z+h*.82)], mat, seg=seg)
    a.lathe([(0, z+h*.80), (r*.83, z+h*.84), (0, z+h*.88)], "Soil", seg=8)
def frame(a, w, h, b, d, mat, x=0, z=0, y0=0, bevel=.004):
    """Picture frame, back at y0."""
    for s in S2:
        a.box((b, d, h), (x+s*(w/2-b/2), y0-d/2, z), mat, bevel)
        a.box((w-2*b+.008, d-.008, b), (x, y0-(d-.008)/2-.004, z+s*(h/2-b/2-.0005)), mat, 0)
# ONLY="id1 id2": finish only these assets (fast second run). Without it, all assets.
_only = os.environ.get("ONLY", "").split(); _done = Asset.done
Asset.done = lambda self, *a, **k: _done(self, *a, **k) if not _only or self.id in _only else None
# CHECK=1: size, triangle and mesh checks only (no colours, picture or export). Seconds, not minutes. Delivers nothing.
if os.environ.get("CHECK"):
    import od_kit, qa_check, export_asset
    od_kit.render = lambda *a, **k: None; od_kit.tool = lambda *a, **k: {"pass": True}; export_asset.run = lambda *a, **k: {"ok": True}
    od_kit.TMP = "/tmp/od_check"; Asset._paint = lambda s, me, L: None; _qa = qa_check.run
    def _run(**k):
        r = _qa(**k)
        if r.get("zfighting"):
            for nm in k["objects"]:
                me = bpy.data.objects[nm].data; me.calc_loop_triangles(); V = [v.co for v in me.vertices]; T = [tuple(t.vertices) for t in me.loop_triangles]
                tr = BVHTree.FromPolygons(V, T); N = [t.normal.copy() for t in me.loop_triangles]; out = set()
                for i, t in enumerate(T):
                    c = (V[t[0]]+V[t[1]]+V[t[2]])/3
                    for p in [c]+[c.lerp(V[j], .6) for j in t]:
                        for q, _, j, d in tr.find_nearest_range(p, .0012):
                            if j != i and not set(T[i]) & set(T[j]) and N[i].dot(N[j]) > .999: out.add((tuple(round(x, 3) for x in p), tuple(round(x, 1) for x in N[i])))
                print("ZF", nm, sorted(out)[:6])
        return r
    qa_check.run = _run; _d2 = _done
    Asset.done = lambda self, *a, **k: _d2(self, preview=False, keep=False) if not _only or self.id in _only else None
def spread(a, n0, z0):
    """Stretch the points after n0 (leaves, stems) so that the plant fills the target size and is centred. Nothing moves at z0."""
    v = a.layers[a.cur].v; q = v[n0:]; lo = [min(p[i] for p in q) for i in range(3)]; hi = [max(p[i] for p in q) for i in range(3)]
    k = [a.size[i]/(hi[i]-lo[i]) for i in (0, 1)]; c = [(lo[i]+hi[i])/2 for i in (0, 1)]; kz = (a.size[2]-z0)/(hi[2]-z0)
    # small radius stays, large radius stretches
    R0 = max(math.hypot(p[0]-c[0], p[1]-c[1]) for p in q)
    def fn(x, y, z):
        t = min(1, math.hypot(x, y)/(R0*.5)); f = lambda u, i: u*(1-t)+(u-c[i])*k[i]*t
        return (f(x, 0), f(y, 1), z0+(z-z0)*kz if z > z0 else z)
    v[n0:] = [fn(*p) for p in q]
