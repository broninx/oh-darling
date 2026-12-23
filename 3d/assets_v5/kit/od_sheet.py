"""python3 od_sheet.py OUT.jpg [ids or 'batch:3']   One picture of many previews, with names. Look at it before you deliver."""
import json, os, sys
from PIL import Image, ImageDraw
O = os.environ.get("OD_OUT", "/mnt/project-files/assets_v5"); T = os.environ.get("OD_TMP", "/tmp/od_v5")
rows = json.load(open("/mnt/project-files/assets_v5/assets.json")); want = sys.argv[2:]
sel = [r for r in rows if not want or r["id"] in want or f"batch:{r['batch']}" in want]
out = []
for r in sel:
    for p in (f"{T}/{r['id']}/{r['id']}.png", f"{O}/previews/{r['category']}/{r['id']}.png"):
        if os.path.exists(p): out.append((r["id"], p)); break
n = 6; s = 300; im = Image.new("RGB", (n*s, max(1, -(-len(out)//n))*(s+20)), "white"); d = ImageDraw.Draw(im)
for i, (k, p) in enumerate(out):
    x, y = i % n*s, i//n*(s+20); im.paste(Image.open(p).convert("RGB").resize((s, s)), (x, y+20)); d.text((x+6, y+4), k, fill="black")
im.save(sys.argv[1]); print(len(out), "of", len(sel), "assets have a preview. Missing:", [r["id"] for r in sel if r["id"] not in {k for k, _ in out}])
