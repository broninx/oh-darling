"""Remake of 2026-12-23. The person: too simple, hard to recognise, the old one was better.
Source: the round mandalas in the old Neon Padma (third one: gold ring, two rings of petals, inner rosette)."""
from common import *
def ccw(p): return p if sum(a[0]*b[1]-b[0]*a[1] for a, b in zip(p, p[1:]+p[:1])) > 0 else p[::-1]
def inset(p, d):
    out = []
    for i in range(len(p)):
        a, b, c = (Vector(p[(i+k) % len(p)]) for k in (-1, 0, 1)); u, v = (b-a).normalized(), (c-b).normalized()
        n = Vector((-u.y, u.x))+Vector((-v.y, v.x)); n.normalize(); out.append(tuple(b+n*(d/max(.45, n.dot(Vector((-u.y, u.x)))))))
    return out
def shape(a, p, y0, y1, mat, width=0, inner=False, wall=True, tone=None):
    """Front face at y1 with side walls back to y0. width > 0: only a line along the outline."""
    p = ccw(list(p)); n = len(p); bm = bmesh.new(); mk = lambda q, y: [bm.verts.new((x, y, z)) for x, z in q]; f = mk(p, y1); b = mk(p, y0) if wall else None
    if width:
        g = mk(inset(p, width), y1); h = mk(inset(p, width), y0) if inner else None
        for i in range(n):
            j = (i+1) % n; bm.faces.new((f[i], f[j], g[j], g[i]))
            if inner: bm.faces.new((g[i], g[j], h[j], h[i]))
    else:
        for i in range(1, n-1): bm.faces.new((f[0], f[i], f[i+1]))
    if wall:
        for i in range(n): j = (i+1) % n; bm.faces.new((f[i], b[i], b[j], f[j]))
    a._commit(bm, mat, tone=tone, recalc=False)
def petals(a, n, r0, L, W, off, y0, y1, fill, neon, line=.0105):
    for k in range(n):
        p = petal(L, W, 360*k/n+off, r0, k=.5); d = .0022*(k % 3 if n % 2 else k % 2)      # no two neighbours in one plane
        a.layer(); shape(a, inset(ccw(p), .003), y0, y1-d+.0062, fill, wall=False, tone=(1, 1.1)[k % 2])
        a.layer("neon"); shape(a, p, y0, y1-d, neon, line)
def nring(a, r, y0, y1, mat, w=.013, n=24): a.layer("neon"); shape(a, disc(r, n), y0, y1, mat, w, inner=True)
a = Asset("wall_mandala_c", "decor", size=(.8, .08, .8), tris=2000, ground=False)
a.lathe([(0, 0), (.396, 0), (.4, .008), (.4, .030), (.384, .036), (.376, .026), (0, .026)], "Fabric_Plum", seg=28, r=(90, 0, 0), tone=.8)          # board with a raised edge
shape(a, disc(.379, 24), -.020, -.030, "Fabric_Oxblood")
nring(a, .374, -.028, -.0342, "Neon_Amber")
petals(a, 18, .243, .119, .083, 0, -.028, -.042, "Paint_Mustard", "Neon_Pink")
a.layer(); shape(a, disc(.236, 20), -.028, -.0333, "Paint_Orange")
nring(a, .243, -.028, -.0463, "Neon_Pink", .012)
petals(a, 9, .095, .193, .124, 10, -.034, -.0545, "Fabric_Cream", "Neon_Teal")
a.layer(); shape(a, disc(.118, 14), -.034, -.0625, "Paint_Mustard")
petals(a, 9, .028, .097, .062, 10, -.0605, -.0715, "Fabric_Oxblood", "Neon_Amber", .009)
a.layer(); shape(a, disc(.032, 9), -.0605, -.0795, "Fabric_Plum")
a.collide_box((.8, .08, .8), (0, -.04, 0)); a.done()
