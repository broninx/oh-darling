#!/usr/bin/env python3
"""Refreshes the model review page. Run: python3 build.py   (options: --no-thumbs)
Reads assets_v5/ and keeps the current and the previous version of each model in store/. Writes site/ and prints the files to publish."""
import base64, gzip, hashlib, importlib.util, json, os, pathlib, re, shutil, struct, subprocess, sys, time, zlib
HERE = pathlib.Path(__file__).resolve().parent; PF = pathlib.Path("/mnt/project-files"); A = PF/"assets_v5"; OLD = PF/"map_editor/project/art/models/map_assets"
STORE = HERE/"store"; SITE = HERE/"site"; BUCKETS = 24
for d in (STORE/"cur", STORE/"prev", SITE/"pack"): d.mkdir(parents=True, exist_ok=True)
sf = STORE/"state.json"; state = json.loads(sf.read_text()) if sf.exists() else {"models": {}, "published": {}, "thumbs": {}}
def rd(p, n=6):
    # the shared folder sometimes fails for a moment
    for i in range(n):
        try: return pathlib.Path(p).read_bytes()
        except OSError:
            if i == n-1: raise
            time.sleep(1.5)
M = state["models"]; sha = lambda b: hashlib.sha256(b).hexdigest()[:12]
rows = json.loads(rd(A/"assets.json"))
def tris(b):
    n = struct.unpack("<I", b[12:16])[0]; g = json.loads(b[20:20+n]); t = 0
    for node in g.get("nodes", []):
        if "mesh" in node and not any(k in node.get("name", "") for k in ("-colonly", "-noimp", "-convcolonly")):
            for p in g["meshes"][node["mesh"]]["primitives"]: t += g["accessors"][p["indices"] if "indices" in p else p["attributes"]["POSITION"]]["count"]//3
    return t
def size(b):
    """Size in Blender axes, without collision and exterior parts. Only for models with no report."""
    n = struct.unpack("<I", b[12:16])[0]; g = json.loads(b[20:20+n]); lo, hi = [9e9]*3, [-9e9]*3
    for node in g.get("nodes", []):
        if "mesh" in node and "matrix" not in node and "rotation" not in node and not any(k in node.get("name", "") for k in ("-colonly", "-noimp")):
            T, S = node.get("translation", [0]*3), node.get("scale", [1]*3)
            for p in g["meshes"][node["mesh"]]["primitives"]:
                a = g["accessors"][p["attributes"]["POSITION"]]
                for i in range(3):
                    for v in (a["min"][i], a["max"][i]): lo[i] = min(lo[i], v*S[i]+T[i]); hi[i] = max(hi[i], v*S[i]+T[i])
    return [round(hi[i]-lo[i], 2) for i in (0, 2, 1)] if hi[0] > -9e8 else None
def put(id, b, kind, made):
    m = M.get(id); s = sha(b)
    if m and m["sha"] == s: return
    if m and m["kind"] == "new" and not m.get("pub"): (STORE/"cur"/f"{id}.glb").write_bytes(b); m |= {"sha": s, "made": int(made)}; return  # nobody saw it yet
    if m: shutil.copyfile(STORE/"cur"/f"{id}.glb", STORE/"prev"/f"{id}.glb")
    (STORE/"cur"/f"{id}.glb").write_bytes(b); M[id] = {"sha": s, "kind": kind, "ver": (m["ver"]+1 if m else (0 if kind == "old" else 1)), "made": int(made), "prev": m["sha"] if m else None}
if not M:  # first run: keep the old models of the town
    for p in sorted(OLD.rglob("*.glb")):
        j = p.with_suffix(".asset.json"); c = json.loads(j.read_text()).get("category", "") if j.exists() else ""
        put(p.stem, rd(p), "old", p.stat().st_mtime); M[p.stem]["cat"] = c.lower()
TOWN = {"id": "town_streets", "category": "town", "size_m": None, "tris_max": None, "places": ["town"], "batch": None, "note": "All streets of the town, at their real positions. Click each bad place to add a mark. Press O to show or hide the buildings."}
tw = STORE/"town.glb"; tr = subprocess.run(["node", str(HERE/"town.mjs"), str(PF/"map_editor/project"), str(A/"glb/buildings"), str(tw)], capture_output=True, text=True)
if tr.returncode == 0: put("town_streets", tw.read_bytes(), "new", time.time()); tw.unlink()
else: print("The town did not build, the last version stays:", tr.stderr[-600:])
for r in rows:
    p = A/"glb"/r["category"]/f"{r['id']}.glb"
    if p.exists():
        b = rd(p)
        if len(b) > 20 and struct.unpack("<I", b[8:12])[0] == len(b): put(r["id"], b, "new", p.stat().st_mtime)
        else: print("not complete yet, skipped:", p)
sf.write_text(json.dumps(state))
spec = importlib.util.spec_from_file_location("od_palette", A/"kit/od_palette.py"); pal = importlib.util.module_from_spec(spec); spec.loader.exec_module(pal)
cats = list(dict.fromkeys(["town", "rooms", "buildings", *[r["category"] for r in rows], "characters"])); out = []; packs = {f"{i:02d}": {} for i in range(BUCKETS)}
R = {r["id"]: r for r in [TOWN, *rows]}; remap = {"plants": "nature", "square": "street", "interiors": "rooms", "": "decor"}
for id in [*R, *[i for i in M if i not in R]]:
    r, m = R.get(id), M.get(id); c = r["category"] if r else remap.get(M[id].get("cat", ""), M[id].get("cat", "") or "decor")
    a = {"id": id, "name": re.sub(r"^Pr ", "PR ", id.replace("_", " ").capitalize()), "cat": c, "places": r["places"] if r else ["town"], "kind": m["kind"] if m else "todo", "ver": m["ver"] if m else 0}
    if r: a |= {"size": r["size_m"], "max": r["tris_max"], "batch": r["batch"], "note": r["note"]}
    if m:
        b = (STORE/"cur"/f"{id}.glb").read_bytes(); k = f"{zlib.crc32(id.encode())%BUCKETS:02d}"; e = {"cur": base64.b64encode(gzip.compress(b, 9, mtime=0)).decode()}; a |= {"pack": k, "tris": tris(b), "made": m["made"]}
        z = size(b); rep = A/"reports"/c/f"{id}.json"
        if m["kind"] == "new" and rep.exists():
            q = json.loads(rd(rep)); a |= {"size": [round(v, 2) for v in q["size_m"]], "mats": q["materials"]}; w = q.get("warnings", [])+q.get("errors", [])
            if w: a["warn"] = w
        elif z: a["size"] = z
        pv = STORE/"prev"/f"{id}.glb"
        if pv.exists(): e["prev"] = base64.b64encode(gzip.compress(pv.read_bytes(), 9, mtime=0)).decode(); a["hasPrev"] = True
        packs[k][id] = e
    out.append(a)
ps = {}
for k, v in packs.items(): t = json.dumps(v).encode(); ps[k] = sha(t); (SITE/"pack"/f"{k}.json").write_bytes(t)
for a in out:
    if "pack" in a: a["pv"] = ps[a["pack"]]
(SITE/"catalog.json").write_text(json.dumps({"built": int(time.time()), "cats": cats, "palette": {k: v[0] for k, v in pal.P.items()}, "assets": out}, ensure_ascii=False).replace('}, {"id"', '},\n{"id"'))
T = state["thumbs"]; todo = [i for i in M if T.get(i, [""])[0] != M[i]["sha"]]
if todo and "--no-thumbs" not in sys.argv:
    (STORE/"todo.json").write_text(json.dumps(todo)); r = subprocess.run(["node", str(HERE/"thumbs.cjs"), str(SITE), str(STORE/"todo.json"), str(STORE/"done.json")]); 
    if r.returncode == 0:
        for i, d in json.loads((STORE/"done.json").read_text()).items(): T[i] = [M[i]["sha"], d]
(SITE/"thumbs.json").write_text(json.dumps({i: d[1] for i, d in T.items() if i in M}).replace('", "', '",\n"'))
sf.write_text(json.dumps(state)); new = {str(p.relative_to(SITE)): sha(p.read_bytes()) for p in SITE.rglob("*") if p.is_file()}
ch = [k for k, v in new.items() if state["published"].get(k) != v]; print(f"{sum(m['kind']=='new' for m in M.values())} new models, {sum(m['kind']=='old' for m in M.values())} old, {len(rows)} in the list. New pictures: {len(todo)}. Site {sum(p.stat().st_size for p in SITE.rglob('*') if p.is_file())/1e6:.1f} MB")
print("PUBLISH (then run: python3 build.py --published):" if "--published" not in sys.argv else "marked as published:"); print("\n".join(sorted(ch)))
if "--published" in sys.argv: state["published"] = new; [m.update(pub=True) for m in M.values()]; sf.write_text(json.dumps(state))
