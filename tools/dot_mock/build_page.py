"""ページの部品を1か所に集める： python3 build_page.py /tmp/mock/bg /tmp/mock/a /tmp/mock/page"""
import sys, json, os, glob, shutil
from PIL import Image
bg, atlas, out = sys.argv[1:4]
here = os.path.dirname(os.path.abspath(__file__))
for d in ("a", "bg"): os.makedirs(f"{out}/{d}", exist_ok=True)
sc = json.load(open(here + "/scenes.json"))
for k, s in sc.items():
    s.update(json.load(open(f"{bg}/{k}.json")))
json.dump(sc, open(f"{out}/scenes.json", "w"), separators=(",", ":"))
shutil.copy(here + "/page.html", out + "/index.html"); shutil.copy(here + "/mock.js", out + "/mock.js")
# 古い物から順に重ねる（atlas は , で区切って、いくつでも）
J = {}
for d in atlas.split(","):
    J.update(json.load(open(d + "/atlas.json")))
    for f in glob.glob(d + "/*.png"): shutil.copy(f, out + "/a/")
# 踏みこみの長さ（画面の点）。ページで、影と立つ所を合わせるのに使う
sys.path.insert(0, here)
import clips
for k in list(J):
    if k in ("hero_a", "hero_c"): del J[k]; os.path.exists(f"{out}/a/{k}.png") and os.remove(f"{out}/a/{k}.png"); continue
    if k not in clips.CAST: continue
    for c, fn in clips.CAST[k]["clips"].items():
        ys = [round(float(p.get("y", 0)) * clips.CAST[k]["zoom"], 1) for p, *_ in fn()]
        if c in J[k] and max(map(abs, ys)) >= 1: J[k][c]["y"] = ys
json.dump(J, open(out + "/a/atlas.json", "w"), separators=(",", ":"))
if "--bg" in sys.argv:
    for f in glob.glob(f"{out}/bg/*"): os.remove(f)
    for k in sc:
        for o in ("", "old_"):
            for s in range(4):      # 8つの向きを縦につなぐ
                im = Image.new("RGB", (640, 360 * 8))
                for i in range(8): im.paste(Image.open(f"{bg}/{k}_{o}{s * 8 + i:02d}.png").convert("RGB"), (0, 360 * i))
                im.save(f"{out}/bg/{k}_{o}{s}.webp", quality=90, method=4)
print(sum(os.path.getsize(p) for p in glob.glob(out + "/**/*", recursive=True) if os.path.isfile(p)) // 1024, "KB")
