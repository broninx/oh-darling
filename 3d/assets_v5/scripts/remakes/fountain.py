"""Fountain with moving water. The water has 3 shape keys at 0, 120 and 240 degrees of a wave. Weights (1+cos)/2 make the wave travel. One 2 s loop."""
import sys, os; sys.path.insert(0, "/mnt/project-files/assets_v5/scripts/batch6")
from b6 import *
import od_kit, export_asset, bpy
from bpy_extras import anim_utils
a = Asset("fountain", "street", size=(4.9, 4.9, 1.9), tris=6100)
L, G, W, J = "Stone_Light", "Stone_Grey", "Water", "Ceramic_White"
a.lathe([(0, 0), (2.45, 0), (2.45, .10), (2.36, .13), (2.32, .40), (2.42, .44), (2.42, .52), (2.38, .55), (2.08, .55), (2.05, .52), (2.05, .18), (0, .18)], L, seg=28)
for k in range(14):
    t = 2*pi*k/14; a.box((.06, .34, .24), (2.345*cos(t), 2.345*sin(t), .265), G, .012, r=(0, 0, math.degrees(t)), tone=1.06)
a.lathe([(0, .17), (.62, .17), (.62, .36), (.5, .42), (.24, .5), (.18, .7), (.22, .84), (.3, .88), (.84, 1.02), (.92, 1.09), (.90, 1.13), (.84, 1.12), (.3, 1.03), (.16, 1.05), (.12, 1.2), (.11, 1.36), (.16, 1.42), (.42, 1.5), (.47, 1.55), (.45, 1.585), (.4, 1.57), (.12, 1.53), (.07, 1.6), (.09, 1.68), (0, 1.7)], L, seg=20)
a.lathe([(0, 1.68), (.05, 1.68), (.115, 1.77), (.06, 1.86), (0, 1.9)], "Metal_Brass", seg=8)
a.layer("water")
def pool(r0, r1, z, n, seg, tone): a.lathe([(r0, z-.02), (r1, z-.02)]+[(r1+(r0-r1)*i/n, z) for i in range(n+1)]+[(r0, z-.02)], W, seg=seg, tone=tone)
pool(.46, 2.07, .425, 10, 28, 1.0); pool(.13, .86, 1.095, 8, 20, 1.1); pool(.05, .42, 1.562, 4, 16, 1.15)
a.layer("jets"); JETS = []
def jet(ang, r0, z0, r1, z1, up, w0, w1, n):
    # an arc: first a little up from the edge, then a fall. s = distance along the jet
    pts, rad = [], []; H = z0-z1
    for i in range(n+1):
        t = i/n; r = r0+(r1-r0)*t; z = z0+up*4*t*(1-t)*.5-H*t*t; pts.append((r*cos(ang), r*sin(ang), z)); rad.append(w0+(w1-w0)*t)
    a.tube(pts, rad, J, 5, tone=1.0); s = [0]
    for p, q in zip(pts, pts[1:]): s.append(s[-1]+(Vector(q)-Vector(p)).length)
    JETS.append((pts, s)); x, y = r1*cos(ang), r1*sin(ang)
    a.lathe([(0, z1-.005), (w1*2.9, z1-.005), (w1*2.5, z1+w1*.9), (w1*1.3, z1+w1*.5), (0, z1+w1*.5)], J, (x, y, .022), 7, tone=1.0)
for k in range(8): jet(2*pi*(k+.5)/8, .84, 1.10, 1.22, .405, .16, .026, .036, 9)
for k in range(4): jet(2*pi*k/4+pi/8*3, .40, 1.565, .64, 1.078, .10, .018, .024, 7)
a.layer("ripples"); HIT = [(1.22*cos(2*pi*(k+.5)/8), 1.22*sin(2*pi*(k+.5)/8)) for k in range(8)]
for q in range(2):
    for x, y in HIT: a.lathe([(.085, .409), (.115+.004*q, .409+.001*q), (.10, .441+.001*q), (.085, .409)], J, (x, y, 0), 10, tone=1.0)
a.layer(""); a.collide_box((4.2, 4.2, .55)); a.collide_box((4.4, 2.6, .55)); a.collide_box((2.6, 4.4, .55)); a.collide_box((.9, .9, 1.8))
rep = a.done(keep=False)
if rep["errors"]: sys.exit(1)
# ---------------------------------------------------------------- the wave: complex amplitude of each vertex -> 3 keys
def pool_wave(v):
    r = math.hypot(v.x, v.y)
    for r0, r1, z, hit, amp, lam, fade in ((.46, 2.07, .425, 1.22, .012, .62, .9), (.13, .86, 1.095, .64, .011, .30, .5), (.05, .42, 1.562, .05, .007, .24, .5)):
        if abs(v.z-z) < .006 and r0-.02 < r < r1+.02:
            d = abs(r-hit); A = amp*math.exp(-d/fade)*min(1, max(0, (r1-r)/.12)+.15); return Vector((0, 0, A)), 2*pi*d/lam
    return None, 0
def jet_wave(v):
    best = min(((Vector(p)-v).length, j, i) for j, (P, s) in enumerate(JETS) for i, p in enumerate(P)); _, j, i = best; P, s = JETS[j]; end = Vector(P[-1])
    f = v-end; flat = math.hypot(f.x, f.y); low = v.z < end.z+.075 and flat > .045
    if low or (v.z < end.z+.06 and i == len(P)-1): # splash: goes up and out when a wave arrives
        if v.z < end.z+.022: return None, 0
        o = Vector((f.x, f.y, 0)); return o*.28+Vector((0, 0, .026)), 2*pi*s[-1]/.42
    d = v-Vector(P[i]); return d*.42, 2*pi*s[i]/.42
sc = bpy.context.scene; sc.render.fps, sc.render.fps_base = 30, 1; sc.frame_start, sc.frame_end = 0, 60
act = bpy.data.actions.new("water-loop"); act.use_fake_user = True
for name, wave, turns in (("fountain_water", pool_wave, 1), ("fountain_jets", jet_wave, 4)):
    ob = bpy.data.objects[name]; ob.shape_key_add(name="Basis", from_mix=False); W_ = [wave(v.co.copy()) for v in ob.data.vertices]
    for q in range(3):
        k = ob.shape_key_add(name=f"wave_{q+1}", from_mix=False); k.slider_min, k.slider_max = 0, 1
        for v, (d, ph) in zip(ob.data.vertices, W_):
            if d is not None: k.data[v.index].co = v.co+d*(4/3)*math.cos(ph-2*pi*q/3)
    keys = ob.data.shape_keys; ad = keys.animation_data_create(); ad.action = act; ad.action_slot = act.slots.new("KEY", name)
    bag = anim_utils.action_ensure_channelbag_for_slot(act, ad.action_slot)
    for q in range(3):
        c = bag.fcurves.ensure(f'key_blocks["wave_{q+1}"].value', index=0); step = 5 if turns == 1 else 1
        for f in range(0, 61, step): c.keyframe_points.insert(f, .5+.5*math.cos(2*pi*turns*f/60-2*pi*q/3)).interpolation = "LINEAR"
        c.update()
# rings that grow around each jet: set A and set B, half a turn apart. A ring goes under the water before it starts again.
ob = bpy.data.objects["fountain_ripples"]; ob.shape_key_add(name="Basis", from_mix=False); me = ob.data
import bmesh as _b; bm = _b.new(); bm.from_mesh(me); bm.verts.ensure_lookup_table(); part = [0]*len(bm.verts); seen = set(); n = 0
for v in bm.verts:
    if v.index in seen: continue
    st = [v]; seen.add(v.index)
    while st:
        u = st.pop(); part[u.index] = n
        for e in u.link_edges:
            w = e.other_vert(u)
            if w.index not in seen: seen.add(w.index); st.append(w)
    n += 1
bm.free(); assert n == 16, n
mid = [sum((v.co for v in me.vertices if part[v.index] == i), Vector())/part.count(i) for i in range(n)]; done_ = {}; setof = [None]*n
for i in range(n): k_ = (round(mid[i].x, 1), round(mid[i].y, 1)); setof[i] = done_.get(k_, 0); done_[k_] = setof[i]+1
for q in range(2):
    g, d = ob.shape_key_add(name=f"grow_{q+1}", from_mix=False), ob.shape_key_add(name=f"sink_{q+1}", from_mix=False); g.slider_max = d.slider_max = 1
    for v in me.vertices:
        if setof[part[v.index]] != q: continue
        f = v.co-mid[part[v.index]]; f.z = 0; g.data[v.index].co = v.co+f.normalized()*.36; d.data[v.index].co = v.co-Vector((0, 0, .055))
keys = me.shape_keys; ad = keys.animation_data_create(); ad.action = act; ad.action_slot = act.slots.new("KEY", "fountain_ripples"); bag = anim_utils.action_ensure_channelbag_for_slot(act, ad.action_slot)
for q in range(2):
    grow, sink = bag.fcurves.ensure(f'key_blocks["grow_{q+1}"].value', index=0), bag.fcurves.ensure(f'key_blocks["sink_{q+1}"].value', index=0)
    for f in range(61):
        t = ((f+15*q) % 30)/30; grow.keyframe_points.insert(f, min(1, t/.9)).interpolation = "LINEAR"; sink.keyframe_points.insert(f, 1 if t < .02 else max(0, min(1, (t-.55)/.35))).interpolation = "LINEAR"
    grow.update(); sink.update()
loc = f"{od_kit.TMP}/fountain"; blend, glb = f"{loc}/fountain.blend", f"{loc}/fountain.glb"; bpy.ops.wm.save_as_mainfile(filepath=blend, compress=True)
ex = export_asset.run(preset="godot", objects=[o.name for o in sc.objects], out=glb); r = tool("check_export", ["--file", glb, "--source-objects", *[o.name for o in sc.objects if o.type == "MESH"], "--require", "materials", "morphs", "animation"], blend)
print("EXPORT", ex.get("ok"), ex.get("warnings"), json.dumps(ex)[:900]); print("CHECK", r.get("pass"), r.get("errors"))
if r.get("pass"):
    for sub_, fn in (("glb/street", glb), ("blend/street", blend), ("previews/street", f"{loc}/fountain.png"), ("reports/street", f"{loc}/fountain.json")): os.makedirs(f"{od_kit.OUT}/{sub_}", exist_ok=True); shutil.copyfile(fn, f"{od_kit.OUT}/{sub_}/{os.path.basename(fn)}")
