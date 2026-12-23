import sys; sys.path.insert(0, "/home/user/v5/kit")
from od_kit import *
C, S, PI = math.cos, math.sin, math.pi
def flat(a, poly, h, loc, mat, bevel=0, tone=None):
    """outline in (x,y), thickness h along Z, centred on loc"""
    a.prism([(x, -y) for x, y in poly], h, mat, loc, bevel, (90, 0, 0), tone)
def side(a, poly, w, mat, loc=(0, 0, 0), bevel=0, tone=None):
    """outline in (y,z), width w along X"""
    a.prism(poly, w, mat, loc, bevel, (0, 0, 90), tone)
def petal(L, W, ang=0, r0=0, o=(0, 0), k=.55):
    """petal outline, ang 0 = up, clockwise"""
    p = [(-W*.28, r0), (-W*.5, r0+L*k), (-W*.3, r0+L*.82), (0, r0+L), (W*.3, r0+L*.82), (W*.5, r0+L*k), (W*.28, r0)]
    t = R(-ang); return [(o[0]+x*C(t)-z*S(t), o[1]+x*S(t)+z*C(t)) for x, z in p]
def disc(r, n=24, o=(0, 0)): return [(o[0]+r*C(2*PI*(i+.5)/n), o[1]+r*S(2*PI*(i+.5)/n)) for i in range(n)]
def ring(a, r, rad, z, mat, n=16, seg=5, c=(0, 0), axis="z", tone=None):
    f = (lambda t: (c[0]+r*C(t), c[1]+r*S(t), z)) if axis == "z" else (lambda t: (c[0]+r*C(t), z, c[1]+r*S(t)))
    a.tube([f(2*PI*i/n) for i in range(n)], rad, mat, seg, tone, closed=True)
def bottle(a, x, y, z, r, h, mat, seg=6, cap=None, tone=None, label=None):
    z -= .004
    a.lathe([(0, 0), (r, 0), (r, h*.58), (r*.38, h*.76), (r*.38, h), (0, h)], mat, (x, y, z), seg, tone=tone)
    if cap: a.cyl(r*.5, h*.09, (x, y, z+h*.99), cap, 6)
    if label: a.lathe([(r*.9, h*.16), (r+.004, h*.16), (r+.004, h*.42), (r*.9, h*.42), (r*.9, h*.16)], label, (x, y, z), seg)
def jar(a, x, y, z, r, h, mat, lid="Wood_Oak", label="Paper", seg=8, tone=None):
    z -= .004
    a.lathe([(0, 0), (r, 0), (r, h*.8), (r*.8, h*.88), (0, h*.88)], mat, (x, y, z), seg, tone=tone)
    a.cyl(r*.86, h*.16, (x, y, z+h*.92), lid, seg)
    if label: a.box((r*1.1, .012, h*.34), (x, y-r*.96, z+h*.42), label, 0)
def loaf(a, x, y, z, L, W, H, rz=0, tone=None, cuts=3, mat="Bread", lod=2):
    """long bread with light cuts on top; z = underside"""
    old = a.xf; a.xf = old @ Matrix.Translation((x, y, z)) @ rot(z=rz)
    a.cushion((L, W, H), (0, 0, H/2-(.004 if lod == 2 else -.0)), mat, puff=2.6, cuts=lod, tone=tone)
    for i in range(cuts):
        u = (i-(cuts-1)/2)*L*.22
        a.box((L*.07, W*.62, .02), (u, 0, H-.012-abs(i-(cuts-1)/2)*H*.06), "Paper", 0, r=(0, 0, 28))
    if not cuts: a.box((L*.4, W*.4, .03), (0, 0, .008), mat, 0)          # contact below the round loaf
    a.xf = old
def bun(a, x, y, z, r, mat="Bread", tone=None, seg=7):
    a.lathe([(0, 0), (r*.85, 0), (r, r*.45), (r*.6, r*.95), (0, r*1.1)], mat, (x, y, z-.004), seg, tone=tone)
def sprig(a, base, tip, mat="Flower_Lavender", stem="Leaf_Olive", r=.016, f=.42, seg=5, sr=.006, tone=None):
    """lavender stem with a flower spike; f = part of the length that is flower"""
    b, t = Vector(base), Vector(tip); m = b.lerp(t, 1-f)
    a.tube([b, m.lerp(t, .15)], sr, stem, 4)
    a.tube([m, m.lerp(t, .28), m.lerp(t, .7), t], [r*.5, r, r*.85, r*.2], mat, seg, tone)
def roll(a, x, y, z, r, tone=None, mat="Bread"):
    a.lathe([(0, 0), (r, r*.3), (r*.7, r*.95), (0, r*1.1)], mat, (x, y, z-.004), 6, tone=tone)
_done = Asset.done
import od_kit
DRY = bool(os.environ.get("DRY"))
if DRY: od_kit.render = lambda *k, **q: None; od_kit.tool = lambda *k, **q: {"pass": True}
def zloc(a):
    """name the parts that share a plane"""
    F = []
    for n, L in a.layers.items():
        if n == "exterior": continue
        for f, p, m in zip(L.f, L.part, L.m):
            v = [Vector(L.v[i]) for i in f]; nn = Vector((0, 0, 0))
            for q, r in zip(v, v[1:]+v[:1]): nn += q.cross(r)
            if nn.length > 1e-7: nn.normalize(); F.append((nn, nn.dot(v[0]), v, p, m, [min(q[i] for q in v) for i in range(3)], [max(q[i] for q in v) for i in range(3)]))
    F.sort(key=lambda t: t[1]); seen = set()
    for i, A in enumerate(F):
        for B in F[i+1:]:
            if B[1]-A[1] > .0012: break
            if A[3] != B[3] and (A[3], B[3]) not in seen and A[0].dot(B[0]) > .99 and all(A[5][k] < B[6][k]+.0012 and B[5][k] < A[6][k]+.0012 for k in range(3)):
                seen.add((A[3], B[3])); print("Error-ZF", a.id, A[4], B[4], "n", [round(x, 1) for x in A[0]], "at", [round((max(A[5][k], B[5][k])+min(A[6][k], B[6][k]))/2, 3) for k in range(3)])
                if len(seen) > 7: return
def done(self, *k, **q):
    """skip a finished asset, unless its id is in ONLY"""
    only = os.environ.get("ONLY", "").split()
    if self.id not in only and os.path.exists(f"{OUT}/glb/{self.cat}/{self.id}.glb"): return
    if DRY: q["keep"] = False
    rep = _done(self, *k, **q)
    if any("z-fight" in e for e in rep["errors"]): zloc(self)
    return rep
Asset.done = done
