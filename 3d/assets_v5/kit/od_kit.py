"""Oh Darling v5 asset kit (Blender 5.3 / bpy module). Read STYLE_GUIDE.md first.

    from od_kit import *
    a = Asset("side_table", "tables", size=(.45,.45,.55), tris=600)
    a.box((.45,.45,.04), (0,0,.53), "Wood_Walnut", bevel=.008)
    a.collide_box((.45,.45,.55))
    a.done()            # mesh, vertex colours, checks, .blend, .glb, .json, preview

Axes: metres, Z up, front to -Y. `loc` of each part is its CENTRE unless the docstring says other.
Parts must overlap by 4 mm or more (the mesh check fails on gaps and on two faces in one plane).
Bevels, sharp edges and weighted normals follow the hard-surface recipe of EL4CTEO/blender-skills.
The checks and the export call the tools of that pack (qa_check, export_asset, check_export)."""
import bpy, bmesh, json, math, os, random, re, shutil, subprocess, sys
from mathutils import Matrix, Vector, Euler, noise
from mathutils.bvhtree import BVHTree
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from od_palette import P, GLOW_STRENGTH

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.environ.get("OD_OUT", "/mnt/project-files/assets_v5")
SKILLS = os.environ.get("OD_SKILLS", "/home/user/el4cteo/blender-skills/skills")
TMP = os.environ.get("OD_TMP", "/tmp/od_v5")
CATEGORIES = ("rooms buildings doors seating tables storage beds lighting kitchen bathroom office archive bar shop "
              "decor plants street park market margins vehicles nature").split()
for s in ("blender-asset-qa", "blender-export-pipelines"):
    sys.path.insert(0, f"{SKILLS}/{s}/scripts")
R = math.radians


def lin(h):
    c = [int(h[i:i+2], 16)/255 for i in (0, 2, 4)]
    return [x/12.92 if x <= .04045 else ((x+.055)/1.055)**2.4 for x in c]


def material(name):
    """Palette material MI_OD_<name>: flat colour x vertex colour. Never make another material."""
    if name not in P:
        raise KeyError(f"'{name}' is not in od_palette.py")
    full = "MI_OD_" + name
    m = bpy.data.materials.get(full)
    if m:
        return m
    hexa, rough, metal, kind = P[name]
    col = (*lin(hexa), 1)
    m = bpy.data.materials.new(full)
    m.use_nodes = True
    m.diffuse_color = col
    nt = m.node_tree
    b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    m.use_backface_culling = kind != "leaf"
    if kind == "glow":
        b.inputs["Base Color"].default_value = col
        b.inputs["Emission Color"].default_value = col
        b.inputs["Emission Strength"].default_value = GLOW_STRENGTH.get(name, 1.6)
        return m
    vc = nt.nodes.new("ShaderNodeVertexColor"); vc.layer_name = "Col"
    mx = nt.nodes.new("ShaderNodeMix"); mx.data_type = "RGBA"; mx.blend_type = "MULTIPLY"
    mx.inputs[0].default_value = 1
    ca = [i for i in mx.inputs if i.type == "RGBA"]
    ca[1].default_value = col
    nt.links.new(vc.outputs["Color"], ca[0])
    nt.links.new([o for o in mx.outputs if o.type == "RGBA"][0], b.inputs["Base Color"])
    if kind == "glass":
        b.inputs["Alpha"].default_value = .32
        m.surface_render_method = "BLENDED"
    return m


def rot(x=0, y=0, z=0):
    return Euler((R(x), R(y), R(z))).to_matrix().to_4x4()


class Layer:
    def __init__(s):
        s.v, s.f, s.m, s.part, s.n = [], [], [], [], 0


class Asset:
    def __init__(self, id, category, size, tris, seed=None, ao=.35, ground=True, max_mats=None):
        """size: target (x,y,z) in metres, checked to 6 % (buildings, nature, park: 15 %). tris: limit. ground: origin at floor (False for wall_/ceiling_)."""
        if not re.fullmatch(r"[a-z][a-z0-9_]*", id): raise ValueError(id)
        if category not in CATEGORIES: raise ValueError(category)
        bpy.ops.wm.read_factory_settings(use_empty=True)
        s = bpy.context.scene.unit_settings; s.system = "METRIC"; s.scale_length = 1
        self.id, self.cat, self.size, self.limit = id, category, size, tris
        self.ao, self.ground = ao, ground; self.max_mats = max_mats or (14 if category in ("rooms", "buildings") else 8)
        self.tol = .15 if category in ("buildings", "nature", "park") else .06
        self.wall = id.startswith("wall_"); self.ceil = id.startswith("ceiling_")
        self.rng = random.Random(seed if seed is not None else id)
        self.layers = {"": Layer()}; self.cur = ""; self.cols = []; self.sockets = []
        self.xf = Matrix(); self.tones = []

    # ---- state -------------------------------------------------------
    def layer(self, name=""):
        """'' = main mesh. 'exterior' = the parts that hide when the player is inside. Other names = a moving or
        clickable part, e.g. 'lid'. Export name: <id>_<name>."""
        self.layers.setdefault(name, Layer()); self.cur = name; return self

    def at(self, loc=(0, 0, 0), rz=0, rx=0, ry=0):
        """Move/turn all parts that follow. a.at() resets."""
        self.xf = Matrix.Translation(loc) @ rot(rx, ry, rz); return self

    def _commit(self, bm, mat, loc=(0, 0, 0), r=(0, 0, 0), tone=None, recalc=True, matf=None):
        material(mat) if mat else None
        M = self.xf @ Matrix.Translation(loc) @ rot(*r)
        if recalc: bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.verts.index_update(); L = self.layers[self.cur]; o = len(L.v)
        L.v += [tuple(M @ v.co) for v in bm.verts]
        for f in bm.faces:
            L.f.append([v.index+o for v in f.verts]); L.m.append(matf(f) if matf else mat); L.part.append(len(self.tones))
        self.tones.append(tone if tone is not None else 1 + self.rng.uniform(-.045, .045))
        bm.free()

    # ---- shapes ------------------------------------------------------
    def box(self, size, loc, mat, bevel=.01, seg=1, r=(0, 0, 0), taper=1, tone=None, shear=(0, 0)):
        """Box. bevel=0 for hidden or tiny parts (12 tris), seg=1 gives 44 tris. taper: scale of the top face."""
        bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
        for v in bm.verts:
            t = taper if v.co.z > 0 else 1
            v.co = Vector((v.co.x*size[0]*t + (shear[0] if v.co.z > 0 else 0), v.co.y*size[1]*t + (shear[1] if v.co.z > 0 else 0), v.co.z*size[2]))
        if bevel:
            bevel = min(bevel, min(size)*.45*min(1, taper))
            bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel, segments=seg, profile=.5, affect="EDGES")
        self._commit(bm, mat, loc, r, tone)

    def cyl(self, rad, h, loc, mat, seg=14, top=None, bevel=0, r=(0, 0, 0), tone=None):
        """Cylinder or cone (top = top radius), axis Z. r=(90,0,0) lays it along Y, r=(0,90,0) along X."""
        top = rad if top is None else top
        if bevel: pr = [(0, -h/2), (rad-bevel, -h/2), (rad, -h/2+bevel), (top, h/2-bevel), (top-bevel, h/2), (0, h/2)]
        else: pr = [(0, -h/2), (rad, -h/2), (top, h/2), (0, h/2)]
        self.lathe(pr, mat, loc, seg, r, tone)

    def lathe(self, profile, mat, loc=(0, 0, 0), seg=16, r=(0, 0, 0), tone=None):
        """Turn a list of (radius, z) round Z. Start and end at radius 0 for a closed part. `loc` = profile origin."""
        bm = bmesh.new(); rings = []
        loop = profile[0] == profile[-1] and profile[0][0] > 1e-6      # same first and last point: a closed ring
        for rad, z in (profile[:-1] if loop else profile):
            if rad <= 1e-6: rings.append([bm.verts.new((0, 0, z))])
            else: rings.append([bm.verts.new((rad*math.cos(2*math.pi*(i+.5)/seg), rad*math.sin(2*math.pi*(i+.5)/seg), z)) for i in range(seg)])
        if loop: rings.append(rings[0])
        for a, b in zip(rings, rings[1:]):
            if len(a) == 1 and len(b) == 1: continue
            for i in range(seg):
                j = (i+1) % seg
                if len(a) == 1: bm.faces.new((a[0], b[j], b[i]))
                elif len(b) == 1: bm.faces.new((a[i], a[j], b[0]))
                else: bm.faces.new((a[i], a[j], b[j], b[i]))
        self._commit(bm, mat, loc, r, tone)

    def tube(self, pts, rad, mat, seg=7, tone=None, closed=False):
        """Round bar along points. rad: number, or one radius for each point."""
        pts = [Vector(p) for p in pts]; n = len(pts); rad = rad if isinstance(rad, (list, tuple)) else [rad]*n
        bm = bmesh.new(); rings = []; up = None
        for i, p in enumerate(pts):
            a = pts[(i-1) % n] if closed or i else p; b = pts[(i+1) % n] if closed or i < n-1 else p
            t = (b-a).normalized()
            if up is None: up = t.orthogonal().normalized()
            up = (up - t*up.dot(t)).normalized(); w = t.cross(up)
            rings.append([bm.verts.new(p + (up*math.cos(2*math.pi*k/seg) + w*math.sin(2*math.pi*k/seg))*rad[i]) for k in range(seg)])
        pairs = list(zip(rings, rings[1:])) + ([(rings[-1], rings[0])] if closed else [])
        for a, b in pairs:
            for k in range(seg): bm.faces.new((a[k], a[(k+1) % seg], b[(k+1) % seg], b[k]))
        if not closed: bm.faces.new(rings[0]); bm.faces.new(rings[-1])
        self._commit(bm, mat, tone=tone)

    def prism(self, poly, depth, mat, loc=(0, 0, 0), bevel=0, r=(0, 0, 0), tone=None):
        """Outline [(x, z), ...] in the front plane, extruded along Y (centred). For signs, brackets, gables, chair sides."""
        bm = bmesh.new()
        f = bm.faces.new([bm.verts.new((x, -depth/2, z)) for x, z in poly])
        g = bmesh.ops.extrude_face_region(bm, geom=[f])["geom"]
        bmesh.ops.translate(bm, vec=(0, depth, 0), verts=[v for v in g if isinstance(v, bmesh.types.BMVert)])
        if bevel: bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel, segments=1, profile=.5, affect="EDGES")
        self._commit(bm, mat, loc, r, tone)

    def cushion(self, size, loc, mat, puff=4.5, cuts=3, r=(0, 0, 0), tone=None):
        """Soft block. puff: 3 = pillow, 4.5 = seat, 8 = mattress. cuts=3: 192 tris, cuts=2: 108."""
        bm = bmesh.new(); bmesh.ops.create_cube(bm, size=2)
        bmesh.ops.subdivide_edges(bm, edges=list(bm.edges), cuts=cuts, use_grid_fill=True)
        for v in bm.verts:
            q = Vector(math.copysign(abs(math.sin(c*math.pi/2))**.9, c) for c in v.co)
            n = sum(abs(c)**puff for c in q)**(1/puff)
            v.co = Vector(q[i]/n*size[i]/2 for i in range(3))
        self._commit(bm, mat, loc, r, tone)

    def blob(self, size, loc, mat, sub=2, rough=.18, freq=1.6, r=(0, 0, 0), tone=None):
        """Lumpy ball for canopies, bushes, dough, stones. sub=1: 80 tris, 2: 320, 3: 1280."""
        bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1)
        off = Vector((self.rng.uniform(-50, 50), self.rng.uniform(-50, 50), 0))
        for v in bm.verts:
            k = 1 + rough*noise.noise(v.co*freq+off)*2
            v.co = Vector(v.co[i]*k*size[i]/2 for i in range(3))
        self._commit(bm, mat, loc, r, tone)

    def text(self, body, size, depth, mat, loc=(0, 0, 0), r=(0, 0, 0), tone=None):
        """3D letters, front to -Y, centred on loc. For large signs only. About 60 to 150 tris for each letter."""
        cu = bpy.data.curves.new("t", "FONT"); cu.body = body; cu.size = size; cu.extrude = depth/2; cu.resolution_u = 2
        cu.align_x = "CENTER"; cu.align_y = "CENTER"; ob = bpy.data.objects.new("t", cu); bpy.context.scene.collection.objects.link(ob)
        me = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get())); bm = bmesh.new(); bm.from_mesh(me)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4); bmesh.ops.rotate(bm, verts=bm.verts, matrix=Matrix.Rotation(R(90), 3, "X"))
        bpy.data.objects.remove(ob); bpy.data.curves.remove(cu); bpy.data.meshes.remove(me); self._commit(bm, mat, loc, r, tone)

    def leaf(self, base, length, width, mat, az=0, tilt=45, droop=40, segs=3, tone=None, fold=.25):
        """One folded leaf from `base`. az: compass angle, tilt: start angle above the floor, droop: total bend. 4*segs-2 tris."""
        bm = bmesh.new(); p = Vector((0, 0, 0)); rows = []; a = R(tilt); st = length/segs
        for i in range(segs+1):
            t = i/segs; w = width/2*math.sin(math.pi*(.12+.88*t))**.8 if i < segs else 0
            rows.append([p.copy()] if w < 1e-4 else [p+Vector((0, w, w*fold)), p.copy(), p+Vector((0, -w, w*fold))])
            p = p + Vector((math.cos(a), 0, math.sin(a)))*st; a -= R(droop)/segs
        vs = [[bm.verts.new(q) for q in row] for row in rows]
        for x, y in zip(vs, vs[1:]):
            if len(y) == 1: bm.faces.new((x[1], x[0], y[0])); bm.faces.new((x[2], x[1], y[0]))
            else: bm.faces.new((x[1], x[0], y[0], y[1])); bm.faces.new((x[2], x[1], y[1], y[2]))
        self._commit(bm, mat, base, (0, 0, az), tone, recalc=False)

    def solid(self, boxes, holes, matf, extra=(), step=1.5):
        """One closed mesh from the union of axis boxes minus hole boxes. A box is (x0,y0,z0,x1,y1,z1).
        matf(normal, centre) -> material name. Use it for all walls of a floor. No overlaps, no hidden faces."""
        ax = []
        for i in range(3):
            c = sorted({round(b[i+k], 4) for b in list(boxes)+list(holes) for k in (0, 3)} | {round(e[1], 4) for e in extra if e[0] == i})
            out = [c[0]]
            for v in c[1:]:
                n = max(1, math.ceil((v-out[-1])/step)); o = out[-1]
                out += [round(o+(v-o)*k/n, 4) for k in range(1, n+1)]
            ax.append(out)
        X, Y, Z = ax
        def inside(bs, x, y, z): return any(b[0] < x < b[3] and b[1] < y < b[4] and b[2] < z < b[5] for b in bs)
        full = {(i, j, k) for i in range(len(X)-1) for j in range(len(Y)-1) for k in range(len(Z)-1)
                if inside(boxes, (X[i]+X[i+1])/2, (Y[j]+Y[j+1])/2, (Z[k]+Z[k+1])/2)
                and not inside(holes, (X[i]+X[i+1])/2, (Y[j]+Y[j+1])/2, (Z[k]+Z[k+1])/2)}
        bm = bmesh.new(); vs = {}
        def V(i, j, k):
            if (i, j, k) not in vs: vs[i, j, k] = bm.verts.new((X[i], Y[j], Z[k]))
            return vs[i, j, k]
        D = {(-1, 0, 0): ((0,0,0),(0,0,1),(0,1,1),(0,1,0)), (1, 0, 0): ((1,0,0),(1,1,0),(1,1,1),(1,0,1)),
             (0, -1, 0): ((0,0,0),(1,0,0),(1,0,1),(0,0,1)), (0, 1, 0): ((0,1,0),(0,1,1),(1,1,1),(1,1,0)),
             (0, 0, -1): ((0,0,0),(0,1,0),(1,1,0),(1,0,0)), (0, 0, 1): ((0,0,1),(1,0,1),(1,1,1),(0,1,1))}
        names = {}
        for (i, j, k) in full:
            for d, q in D.items():
                if (i+d[0], j+d[1], k+d[2]) not in full:
                    f = bm.faces.new([V(i+a, j+b, k+c) for a, b, c in q])
                    names[f] = matf(Vector(d), f.calc_center_median())
        for n in set(names.values()): material(n)
        self._commit(bm, None, tone=1, recalc=False, matf=lambda f: names[f])

    # ---- floors ------------------------------------------------------
    def _slab(self, x0, y0, x1, y1, mat, tone, gap, h=.03):
        bm = bmesh.new(); g = gap/2
        lo = [bm.verts.new((x, y, -h)) for x, y in ((x0+g, y0+g), (x1-g, y0+g), (x1-g, y1-g), (x0+g, y1-g))]
        hi = [bm.verts.new((v.co.x, v.co.y, 0)) for v in lo]
        bm.faces.new(hi)
        for i in range(4): bm.faces.new((lo[i], lo[(i+1) % 4], hi[(i+1) % 4], hi[i]))
        self._commit(bm, mat, tone=tone, recalc=False)

    def planks(self, x0, y0, x1, y1, mat, w=.2, length=2.0, along="x", vary=.09, gap=.008):
        """Plank floor, top at z=0. Put a sub-floor (room() does it) with its top at z=-0.02 below."""
        L0, L1, W0, W1 = (x0, x1, y0, y1) if along == "x" else (y0, y1, x0, x1)
        n = max(1, round((W1-W0)/w)); w = (W1-W0)/n
        for i in range(n):
            p = L0 - self.rng.uniform(.1, .9)*length
            while p < L1-1e-4:
                q = p+length*self.rng.uniform(.8, 1.15); a, b = max(p, L0), min(q, L1)
                if L1-b < .25: b = L1; q = L1
                if b-a > .02:
                    t = 1+self.rng.uniform(-vary, vary); c = W0+i*w
                    self._slab(*((a, c, b, c+w) if along == "x" else (c, a, c+w, b)), mat, t, gap)
                p = q

    def tiles(self, x0, y0, x1, y1, mats, s=.5, vary=.05, gap=.008):
        """Tile floor, top at z=0. mats: one name, or two names for a checker."""
        nx, ny = max(1, round((x1-x0)/s)), max(1, round((y1-y0)/s)); a, b = (x1-x0)/nx, (y1-y0)/ny
        mats = [mats] if isinstance(mats, str) else mats
        for i in range(nx):
            for j in range(ny):
                self._slab(x0+i*a, y0+j*b, x0+(i+1)*a, y0+(j+1)*b, mats[(i+j) % len(mats)], 1+self.rng.uniform(-vary, vary), gap)

    # ---- rooms -------------------------------------------------------
    def room(self, w, d, h=3.0, low=1.0, t=.2, openings=(), partitions=(), wall="Plaster_Cream", outer="Stone_Dark",
             skirt="Wood_Walnut", floor_holes=(), sub="Stone_Dark", wainscot=None):
        """Room walls + sub-floor + hidden upper part, by the cutaway rule. INSIDE size w (x) by d (y), centre at 0,0.
        North (+y) and west (-x): full height h. South and east: low, and their upper part + roof go to layer 'exterior'.
        openings: dicts side='n'|'w'|'s'|'e', at=<centre along the wall>, w, h, z=0 (sill), kind='door'|'window'.
        partitions: (x0, y0, x1, y1) boxes, height low. wainscot: (material, height) band on the full walls.
        Add the finish floor with planks() / tiles(). Windows get no glass here: use the window helper or window()."""
        X, Y = w/2, d/2
        zmin = -.25
        full = [(-X-t, Y, zmin, X+t, Y+t, h), (-X-t, -Y-t, zmin, -X, Y+t, h)]
        lows = [(-X-t, -Y-t, zmin, X+t, -Y, low), (X, -Y-t, zmin, X+t, Y+t, low)]
        # the corner posts of the low walls stop at the full walls
        parts = [(*p[:2], zmin, *p[2:], low) for p in partitions]
        holes = []; nd = 0
        for o in openings:
            z = o.get("z", 0); a, b = o["at"]-o["w"]/2, o["at"]+o["w"]/2; z1 = z+o["h"]
            bx = {"n": (a, Y-.01, z, b, Y+t+.01, z1), "s": (a, -Y-t-.01, z, b, -Y+.01, z1),
                  "w": (-X-t-.01, a, z, -X+.01, b, z1), "e": (X-.01, a, z, X+t+.01, b, z1)}[o["side"]]
            holes.append(bx)
            if o.get("kind", "door") == "door":
                nd += 1; c = o["at"]
                self.socket(f"door_{nd}", {"n": (c, Y+t/2, 0), "s": (c, -Y-t/2, 0), "w": (-X-t/2, c, 0), "e": (X+t/2, c, 0)}[o["side"]],
                            {"n": 180, "s": 0, "w": -90, "e": 90}[o["side"]])
        base = (-X-t, -Y-t, zmin, X+t, Y+t, -.02)
        e = 1e-3
        def matf(n, c):
            if n.z > .5:
                if abs(c.z+.02) < e: return sub
                if abs(c.z-h) < e or abs(c.z-low) < e and (c.x > X or c.y < -Y or any(p[0]-e < c.x < p[2]+e and p[1]-e < c.y < p[3]+e for p in partitions)): return "Cut"
                return wall
            if c.z < 0 and (abs(c.x) > X+t-e or abs(c.y) > Y+t-e): return outer
            if n.z < -.5 and c.z < 0: return outer
            inside = abs(c.x) < X+e and abs(c.y) < Y+e
            if wainscot and inside and c.z < wainscot[1]: return wainscot[0]
            return wall
        holes2 = [(-X, -Y, -.02, X, Y, 0)]          # keeps a face row at z=0
        fh = [(*f[:2], zmin-1, *f[2:], 0) for f in floor_holes]
        ex = [(2, 0)] + ([(2, wainscot[1])] if wainscot else [])
        keep = self.cur; self.layer("")
        self.solid(full+lows+parts+[base], [q for q in holes]+fh, matf, extra=ex)
        if skirt: self.trim(w, d, .06, .13, .03, skirt, openings)
        self.layer("exterior")
        up = [(-X-t, -Y-t, low+.002, X+t, -Y, h), (X, -Y-t, low+.002, X+t, Y+t, h), (-X-t, -Y-t, h+.002, X+t, Y+t, h+.15)]
        up = [(-X+.0, -Y-t, low+.002, X+t, -Y, h+.002), (X, -Y, low+.002, X+t, Y, h+.002), up[2]]
        self.solid(up, holes, lambda n, c: wall)
        self.layer(keep)

    def trim(self, w, d, z, h, depth, mat, openings=(), bevel=.008):
        """Horizontal strip on the two full walls (skirting, dado rail, cornice, picture rail), centre height z. Cut at openings."""
        X, Y = w/2, d/2
        for side, L in (("n", X), ("w", Y)):
            cuts = sorted((o["at"]-o["w"]/2-.09, o["at"]+o["w"]/2+.09) for o in openings
                          if o["side"] == side and o.get("z", 0)-.09 < z+h/2 and o.get("z", 0)+o["h"]+.09 > z-h/2)
            p = -L+(depth-.006 if side == "n" else -.004)
            for a, b in cuts+[(L+.004 if side == "n" else L+.004, L)]:
                if a-p > .05:
                    c, ln = (p+a)/2, a-p
                    if side == "n": self.box((ln, depth, h), (c, Y-depth/2+.006, z), mat, bevel=bevel)
                    else: self.box((depth, ln, h), (-X+depth/2-.006, c, z), mat, bevel=bevel)
                p = b

    def window(self, side, at, w, h, z, room, t=.2, mat="Paint_White", bars=(2, 2), glass="Glass_Clear", sill=True):
        """Window frame, bars, glass and inside sill for a room() opening. room = (w, d) of the inside."""
        X, Y = room[0]/2, room[1]/2
        old = self.xf
        self.xf = old @ {"n": Matrix.Translation((at, Y+t/2, z)), "s": Matrix.Translation((at, -Y-t/2, z)) @ rot(z=180),
                   "w": Matrix.Translation((-X-t/2, at, z)) @ rot(z=90), "e": Matrix.Translation((X+t/2, at, z)) @ rot(z=-90)}[side]
        f = .06; g = .006
        for x in (-1, 1): self.box((f, t+.04, h+2*g), (x*(w/2-f/2+g), 0, h/2), mat, .008)
        for zz in (f/2-g, h-f/2+g): self.box((w-2*f+3*g, t+.03, f), (0, 0, zz), mat, .008)
        for i in range(1, bars[0]): self.box((.035, .05, h-2*f+3*g), (-w/2+w*i/bars[0], 0, h/2), mat, .005)
        for i in range(1, bars[1]): self.box((w-2*f+3*g, .042, .035), (0, 0, h*i/bars[1]), mat, .005)
        self.box((w-2*f+2*g, .012, h-2*f+2*g), (0, 0, h/2), glass, 0)
        if sill: self.box((w+.16, .16, .04), (0, -t/2-.05, -.012), mat, .01)
        self.xf = old

    # ---- extras ------------------------------------------------------
    def socket(self, name, loc, rz=0):
        """Named point: door_1 (door position), light_1 (lamp bulb), seat_1 (hip point), top_1 (place for props)."""
        self.sockets.append((name, self.xf @ Matrix.Translation(loc) @ rot(z=rz)))

    def collide_box(self, size, loc=None, rz=0):
        """Collision box. Default loc: on the floor, centred. Call it 1 to 6 times. Walls of room(): use collide_room()."""
        loc = loc or (0, 0, size[2]/2)
        self.cols.append((size, self.xf @ Matrix.Translation(loc) @ rot(z=rz)))

    def collide_room(self, w, d, h=3.0, t=.2, openings=(), partitions=(), low=1.0):
        """Floor and wall boxes for room(). Doors stay open. South and east boxes are only `low` high (mouse clicks)."""
        X, Y = w/2, d/2
        self.collide_box((w+2*t, d+2*t, .2), (0, 0, -.1))
        for side, L in (("n", X), ("s", X), ("w", Y), ("e", Y)):
            hh = h if side in "nw" else low
            cuts = sorted((o["at"]-o["w"]/2, o["at"]+o["w"]/2) for o in openings if o["side"] == side and o.get("kind", "door") == "door")
            p = -L-t
            for a, b in cuts+[(L+t, 0)]:
                if a-p > .02:
                    c, ln = (a+p)/2, a-p
                    self.collide_box((ln, t, hh) if side in "ns" else (t, ln, hh), {"n": (c, Y+t/2, hh/2), "s": (c, -Y-t/2, hh/2), "w": (-X-t/2, c, hh/2), "e": (X+t/2, c, hh/2)}[side])
                p = b
        for x0, y0, x1, y1 in partitions: self.collide_box((x1-x0, y1-y0, low), ((x0+x1)/2, (y0+y1)/2, low/2))

    # ---- finish ------------------------------------------------------
    def _unfight(self, L):
        """Two parts with a face in the same plane: move the smaller part 2 to 4 mm along the normal. Up to 10 rounds."""
        from mathutils.geometry import intersect_point_tri
        T, own = [], []
        for f, p in zip(L.f, L.part):
            if len(f) < 5: tr = [(f[0], f[k], f[k+1]) for k in range(1, len(f)-1)]
            else: tr = [tuple(f[i] for i in t) for t in __import__("mathutils").geometry.tessellate_polygon([[Vector(L.v[i]) for i in f]])]
            T += tr; own += [p]*len(tr)
        pv = {}
        for t, p in zip(T, own): pv.setdefault(p, set()).update(t)
        ext = {p: max(max(L.v[i][k] for i in v)-min(L.v[i][k] for i in v) for k in range(3)) for p, v in pv.items()}
        rg = random.Random(7); moved = 0
        for _ in range(10):
            V = [Vector(v) for v in L.v]; bv = BVHTree.FromPolygons(V, T); N = []
            for t in T:
                n = (V[t[1]]-V[t[0]]).cross(V[t[2]]-V[t[0]]); N.append(n.normalized() if n.length > 1e-10 else None)
            pairs = {}
            for i, t in enumerate(T):
                if N[i] is None: continue
                A = [V[k] for k in t]; c = (A[0]+A[1]+A[2])/3
                for p in [c]+[c.lerp(q, .6) for q in A]:
                    for _co, _n, j, _d in bv.find_nearest_range(p, .0013):
                        if own[j] == own[i] or N[j] is None or abs(N[i].dot(N[j])) < .998 or N[i].dot(N[j]) < 0: continue
                        k = (min(own[i], own[j]), max(own[i], own[j]))
                        if k not in pairs and intersect_point_tri(p-N[j]*N[j].dot(p-V[T[j][0]]), *[V[q] for q in T[j]]): pairs[k] = N[i]
            if not pairs: break
            done = set()
            for (p, q), n in pairs.items():
                m = p if ext[p] < ext[q] else q
                if m in done or p in done and q in done: continue
                done.add(m); d = n*rg.uniform(.002, .004)*(1 if n.z > -.5 else -1); moved += 1
                for i in pv[m]: L.v[i] = tuple(Vector(L.v[i])+d)
        return moved

    def _mesh(self, name, L):
        mats = sorted(set(L.m)); me = bpy.data.meshes.new(name); me.from_pydata(L.v, [], L.f)
        for m in mats: me.materials.append(material(m))
        idx = {m: i for i, m in enumerate(mats)}
        me.polygons.foreach_set("material_index", [idx[m] for m in L.m])
        me.polygons.foreach_set("use_smooth", [True]*len(L.f))
        me.update(); me.set_sharp_from_angle(angle=R(48))
        ob = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(ob)
        wn = ob.modifiers.new("WN", "WEIGHTED_NORMAL"); wn.keep_sharp = True; wn.weight = 80
        dg = bpy.context.evaluated_depsgraph_get(); new = bpy.data.meshes.new_from_object(ob.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg)
        ob.modifiers.clear(); ob.data = new; bpy.data.meshes.remove(me); new.name = name
        self._paint(new, L); return ob

    def _paint(self, me, L):
        """Vertex colours: tone of each part x soft contact shade x floor gradient. White = no change."""
        lay = self.layers[""] if self.cur != "exterior" else L
        tree = BVHTree.FromPolygons(L.v, L.f)
        dirs = []; g = math.pi*(3-5**.5)
        for i in range(14):
            z = (i+.5)/14; r = math.sqrt(1-z*z); dirs.append(Vector((math.cos(g*i)*r, math.sin(g*i)*r, z)))
        zs = [v[2] for v in L.v]; z0, z1 = min(zs), max(zs); H = max(z1-z0, .01); reach = min(.6, max(.12, .35*max(self.size)))
        col = me.color_attributes.new("Col", "BYTE_COLOR", "CORNER"); buf = []; cache = {}
        for p in me.polygons:
            n = p.normal; q = n.to_track_quat("Z", "Y"); t = self.tones[L.part[p.index]]; c = p.center
            for li in p.loop_indices:
                vi = me.loops[li].vertex_index; key = (vi, round(n.x, 1), round(n.y, 1), round(n.z, 1))
                if key not in cache:
                    co = me.vertices[vi].co; o = co + (c-co)*min(.12, .02/max((c-co).length, 1e-6)) + n*.006; hit = 0
                    for d in dirs:
                        h = tree.ray_cast(o, q @ d, reach)
                        if h[0] is not None: hit += 1-h[3]/reach
                        elif self.ground and self.cat not in ("rooms",):
                            w = q @ d
                            if w.z < -.05 and -o.z/w.z < reach: hit += 1-(-o.z/w.z)/reach
                    cache[key] = 1-self.ao*min(1, 1.6*hit/len(dirs))
                k = cache[key]; gr = .93+.07*((me.vertices[vi].co.z-z0)/H); v = t*k*gr
                warm = 1-k     # shade goes a little to blue-violet, light goes a little to ochre
                buf += [min(1, v*(1.02-.10*warm)), min(1, v*(1.0-.08*warm)), min(1, v*(.975+.06*warm)), 1]
        col.data.foreach_set("color", buf); me.color_attributes.active_color = col
        me.color_attributes.render_color_index = me.color_attributes.active_color_index

    def done(self, preview=True, keep=True):
        """Build, check, save, export and render one preview. Prints one JSON line. If a check fails, it prints
        NOT DELIVERED, copies nothing to the shared folder, and the script continues with the next asset."""
        self.at(); sc = bpy.context.scene; obs = []
        for n, L in self.layers.items():
            if L.f and self.cat != "rooms": self._unfight(L)
            if L.f: self.cur = n; obs.append(self._mesh(self.id+("_"+n if n else ""), L))
        root = obs[0]
        for o in obs[1:]: o.parent = root
        if self.cols:
            bm = bmesh.new()
            for size, M in self.cols: bmesh.ops.create_cube(bm, size=1, matrix=M @ Matrix.Diagonal((*size, 1)))
            me = bpy.data.meshes.new(self.id+"-colonly"); bm.to_mesh(me); bm.free(); me.materials.append(material("Cut"))
            c = bpy.data.objects.new(self.id+"-colonly", me); sc.collection.objects.link(c); c.parent = root; c.hide_render = True
            c.display_type = "WIRE"
        for n, M in self.sockets:
            e = bpy.data.objects.new("SOCKET_"+n, None); sc.collection.objects.link(e); e.matrix_world = M; e.parent = root; e.empty_display_size = .15
        bpy.context.view_layer.update()
        # checks
        import qa_check, export_asset
        err = []; core = [o for o in obs if o.name != self.id+"_exterior"]
        pts = [Vector(v) for o in core for v in (x.co for x in o.data.vertices)]
        lo = [min(p[i] for p in pts) for i in range(3)]; hi = [max(p[i] for p in pts) for i in range(3)]
        dim = [round(hi[i]-lo[i], 3) for i in range(3)]
        for i in range(3):
            if abs(dim[i]-self.size[i]) > max(self.tol*self.size[i], .03): err.append(f"size {'xyz'[i]} is {dim[i]}, target {self.size[i]}")
        if self.wall and abs(hi[1]) > .012: err.append(f"wall asset: the back must be at y=0, it is at {hi[1]:.3f}")
        elif self.ceil and abs(hi[2]) > .012: err.append(f"ceiling asset: the top must be at z=0, it is at {hi[2]:.3f}")
        elif not (self.wall or self.ceil) and self.cat not in ("rooms",) and abs(lo[2]) > .012 and self.ground: err.append(f"lowest point must be at z=0, it is at {lo[2]:.3f}")
        mid = [(lo[i]+hi[i])/2 for i in range(3)]
        if self.cat not in ("rooms", "buildings", "nature"):
            for i in ((0, 2) if self.wall else (0, 1)):
                if abs(mid[i]) > max(.06*self.size[i], .03): err.append(f"origin: the centre in {'xyz'[i]} is {mid[i]:.3f}, it must be 0")
        tris = {o.name: sum(len(p.vertices)-2 for p in o.data.polygons) for o in obs}; tot = sum(tris.values())
        if tot > self.limit: err.append(f"{tot} triangles, limit {self.limit}")
        mats = sorted({m for L in self.layers.values() for m in L.m})
        if len(mats) > self.max_mats: err.append(f"{len(mats)} materials, limit {self.max_mats}")
        qa = qa_check.run(objects=[o.name for o in core], profile="game", uv=False)
        ext = [o.name for o in obs if o not in core]
        q2 = qa_check.run(objects=ext, profile="game", uv=False) if ext else {"errors": []}
        err += [f"qa: {e}" for e in qa["errors"]+q2["errors"]]
        # files: local first, then the shared folder
        loc = f"{TMP}/{self.id}"; os.makedirs(loc, exist_ok=True); names = [o.name for o in sc.objects]
        blend, glb = f"{loc}/{self.id}.blend", f"{loc}/{self.id}.glb"
        rep = dict(id=self.id, category=self.cat, size_m=dim, tris=tot, meshes=tris, materials=mats, sockets=[n for n, _ in self.sockets],
                   warnings=qa.get("warnings", []), errors=err)
        if preview:
            render(f"{loc}/{self.id}.png", frame=core, res=(560, 560), samples=20)
        bpy.ops.wm.save_as_mainfile(filepath=blend, compress=True)
        for o in sc.objects: o.hide_render = False
        ex = export_asset.run(preset="godot", objects=names, out=glb, no_anim=True)
        if not ex["ok"]: err.append(f"export: {ex}")
        else:
            r = tool("check_export", ["--file", glb, "--source-objects", *[o.name for o in sc.objects if o.type == "MESH"], "--require", "materials"], blend)
            if not r.get("pass"): err.append(f"check_export: {r.get('errors') or r.get('error') or r}")
        json.dump(rep, open(f"{loc}/{self.id}.json", "w"), indent=1)
        if keep and not err:
            for sub, fn in ((f"glb/{self.cat}", glb), (f"blend/{self.cat}", blend), (f"previews/{self.cat}", f"{loc}/{self.id}.png"), (f"reports/{self.cat}", f"{loc}/{self.id}.json")):
                if os.path.exists(fn): os.makedirs(f"{OUT}/{sub}", exist_ok=True); shutil.copyfile(fn, f"{OUT}/{sub}/{os.path.basename(fn)}")
        print("OD " + json.dumps(rep), flush=True)
        if err: print(f"NOT DELIVERED {self.id}: " + " | ".join(err), flush=True)
        return rep


def tool(name, args, blend=None):
    """Run a tool of the skill pack in a new process, with the bpy module (there is no Blender program here)."""
    p = subprocess.run([sys.executable, f"{HERE}/od_tool.py", name, blend or "-", "--", *map(str, args)], capture_output=True, text=True)
    for l in reversed(p.stdout.splitlines()):
        if l.startswith("@@JSON@@"): return json.loads(l[8:])
    return {"ok": False, "error": (p.stdout+p.stderr)[-600:]}


def render(path, frame=None, centre=None, size=None, res=(1920, 1080), samples=32, night=False, painted=False):
    """Picture from the game camera: orthographic, pitch 40, yaw 45, from the south-east.
    frame=[objects] fits them. Or centre=(x,y,z) and size = view height in metres:
    13.6 outside, 11.6 large room, 9.5 medium room, 7.5 small room (the Godot camera presets)."""
    sc = bpy.context.scene; cam = bpy.data.objects.get("OD_Cam")
    tmp = []
    q = Euler((R(50), 0, R(45))); M = q.to_matrix()
    if frame:
        pts = [M.transposed() @ (o.matrix_world @ v.co) for o in frame for v in o.data.vertices]
        lo = Vector(min(p[i] for p in pts) for i in range(3)); hi = Vector(max(p[i] for p in pts) for i in range(3))
        centre = M @ ((lo+hi)/2); size = max(hi.y-lo.y, (hi.x-lo.x)*res[1]/res[0])*1.12
    cd = bpy.data.cameras.new("OD_Cam"); cd.type = "ORTHO"; cd.sensor_fit = "VERTICAL"; cd.ortho_scale = size; cd.clip_end = 400
    cam = bpy.data.objects.new("OD_Cam", cd); cam.rotation_euler = q; cam.location = Vector(centre)+M @ Vector((0, 0, 120)); tmp.append(cam)
    def sun(e, col, rx, rz, ang):
        l = bpy.data.lights.new("OD_Sun", "SUN"); l.energy = e; l.color = col; l.angle = R(ang); o = bpy.data.objects.new("OD_Sun", l)
        o.rotation_euler = (R(rx), 0, R(rz)); tmp.append(o)
    if night: sun(.35, (.55, .68, 1), 40, -30, 4)
    else: sun(3.1, (1, .93, .80), 48, -28, 3)
    w = bpy.data.worlds.new("OD_World"); w.use_nodes = True; bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs[0].default_value = (.62, .72, .86, 1); bg.inputs[1].default_value = .08 if night else .62
    if not any(o.name == "OD_Floor" for o in sc.objects) and frame and frame[0].name not in ("",):
        z = min((o.matrix_world @ v.co).z for o in frame for v in o.data.vertices)
        me = bpy.data.meshes.new("OD_Floor"); k = 200; me.from_pydata([(-k, -k, z-.003), (k, -k, z-.003), (k, k, z-.003), (-k, k, z-.003)], [], [(0, 1, 2, 3)])
        fl = bpy.data.objects.new("OD_Floor", me); fm = bpy.data.materials.new("OD_Floor"); fm.use_nodes = True
        next(n for n in fm.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = (.30, .29, .26, 1); me.materials.append(fm); tmp.append(fl)
    for o in tmp: sc.collection.objects.link(o)
    hid = [o for o in sc.objects if (o.name.endswith("_exterior") or "-colonly" in o.name) and not o.hide_render]
    for o in hid: o.hide_render = True
    sc.camera = cam; ow = sc.world; sc.world = w; r = sc.render; r.engine = "CYCLES"; sc.cycles.device = "CPU"; sc.cycles.samples = samples; sc.cycles.use_denoising = True
    r.resolution_x, r.resolution_y = res; r.resolution_percentage = 100; r.filepath = path; sc.view_settings.view_transform = "Standard"; r.image_settings.file_format = "PNG"
    bpy.ops.render.render(write_still=True)
    sc.world = ow
    for o in hid: o.hide_render = False
    for o in tmp:
        d = o.data; mm = list(d.materials) if hasattr(d, "materials") else []; bpy.data.objects.remove(o)
        (bpy.data.cameras if isinstance(d, bpy.types.Camera) else bpy.data.lights if isinstance(d, bpy.types.Light) else bpy.data.meshes).remove(d)
        for m in mm: bpy.data.materials.remove(m)
    bpy.data.worlds.remove(w)
    if painted: paint(path)


def paint(path, radius=5):
    """Simple brush filter (Kuwahara) to predict the look below the Godot painterly shader. Only for pictures."""
    import numpy as np
    from PIL import Image
    im = np.asarray(Image.open(path).convert("RGB")).astype("f4")/255; r = radius
    H, W, _ = im.shape; pad = np.pad(im, ((r+1, r), (r+1, r), (0, 0)), "edge"); lum = pad.mean(2, keepdims=True)
    I = np.cumsum(np.cumsum(np.concatenate([pad, lum*lum, lum], 2, dtype="f8"), 0), 1); n = r+1
    def box(dy, dx):
        y0, x0 = np.arange(H)+dy, np.arange(W)+dx
        return (I[np.ix_(y0+n, x0+n)]-I[np.ix_(y0, x0+n)]-I[np.ix_(y0+n, x0)]+I[np.ix_(y0, x0)])/n/n
    S = np.stack([box(dy, dx) for dy in (0, r) for dx in (0, r)]); var = S[..., 3]-S[..., 4]**2
    w = 1/(1e-5+np.clip(var, 0, None))**2; out = (S[..., :3]*w[..., None]).sum(0)/w.sum(0)[..., None]
    Image.fromarray((np.clip(out, 0, 1)*255).astype("u1")).save(path)


def load(id, category, loc=(0, 0, 0), rz=0, hide_exterior=True):
    """Put a finished asset in a test scene (from the shared folder)."""
    before = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f"{OUT}/glb/{category}/{id}.glb")
    new = [o for o in bpy.data.objects if o not in before]
    e = bpy.data.objects.new("inst_"+id, None); bpy.context.scene.collection.objects.link(e)
    for o in new:
        if o.parent is None: o.parent = e
        if "-colonly" in o.name or hide_exterior and "_exterior" in o.name: o.hide_render = True
    e.location = loc; e.rotation_euler = (0, 0, R(rz)); bpy.context.view_layer.update(); return new
