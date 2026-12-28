"""全部の人と敵の、向き × コマの絵を、1人1枚の絵（色数の少ない PNG）と場所の表にまとめる。
  python3 atlas.py /tmp/mock/page/a [名前 ...]"""
import sys, os, json, math, time
import numpy as np
from PIL import Image
import bake, clips, nature

N = 16
def pack(imgs, width=1024):
    """左上からつめる。同じ絵は1つだけ。"""
    seen, order, rects = {}, [], []
    for im, cx, cy in imgs:
        a = np.argwhere(im[..., 3] > 0)
        if len(a) == 0:
            rects.append(None); continue
        (y0, x0), (y1, x1) = a.min(0), a.max(0) + 1
        c = im[y0:y1, x0:x1]
        k = (c.shape, c.tobytes())
        if k not in seen:
            seen[k] = len(order); order.append(c)
        rects.append((seen[k], x0 - cx, y0 - cy))
    pos = [None] * len(order); x = y = rowh = 0
    for i in sorted(range(len(order)), key=lambda i: -order[i].shape[0]):
        h, w = order[i].shape[:2]
        if x + w > width: x, y, rowh = 0, y + rowh, 0
        pos[i] = (x, y, w, h); x += w; rowh = max(rowh, h)
    sheet = np.zeros((y + rowh, width, 4), np.uint8)
    for (x, y, w, h), c in zip(pos, order): sheet[y:y + h, x:x + w] = c
    return sheet, [None if r is None else [*pos[r[0]], int(r[1]), int(r[2])] for r in rects]

def build(name, c, out):
    t = time.time()
    yaws = [i / N * math.tau for i in range(N)]
    imgs, meta = [], {}
    cy = c["cy"]
    for clip, fn in c["clips"].items():
        fr = fn()
        r = bake.bake(c["mod"], c["fn"], fr, yaws, c["w"], c["h"], cy, c["zoom"], c["foe"], c.get("dot", 1))
        meta[clip] = {"ms": [f[2] for f in fr], "fx": [f[3] for f in fr], "at": len(imgs)}
        for row in r:
            imgs += [(im, c["w"] / 2, cy) for im in row]
    cut = sum(bool(im[0, :, 3].any() or im[-1, :, 3].any() or im[:, 0, 3].any() or im[:, -1, 3].any()) for im, _, _ in imgs)
    if cut: print("  はみ出し", name, cut, flush=True)
    sheet, rects = pack(imgs, 2048 if c["w"] >= 230 else 1024)
    im = Image.fromarray(sheet, "RGBA")
    im.save(f"{out}/{name}.png")
    for m in meta.values():
        n = len(m["ms"])
        m["r"] = rects[m["at"]:m["at"] + n * N]; del m["at"]
    print(name, sheet.shape, len(imgs), os.path.getsize(f"{out}/{name}.png") // 1024, "KB", round(time.time() - t, 1), "s", flush=True)
    return meta

NAT = dict(foe=False, zoom=1.0, mod="nature", h=100, w=90, cy=78)
CAST = {**clips.CAST,
        "tree": dict(NAT, fn="tree", clips=dict(idle=nature.SWAY), zoom=1.12), "pine": dict(NAT, fn="pine", clips=dict(idle=nature.SWAY), zoom=1.12),
        "bush": dict(NAT, fn="bush", clips=dict(idle=nature.SWAY)), "rock": dict(NAT, fn="rock", clips=dict(idle=lambda: nature.SWAY(1))),
        "fire": dict(NAT, fn="fire", clips=dict(idle=nature.FIRE))}
if __name__ == "__main__":
    out = sys.argv[1]; os.makedirs(out, exist_ok=True)
    f = out + "/atlas.json"
    J = json.load(open(f)) if os.path.exists(f) else {}
    for k in sys.argv[2:] or CAST:
        J[k] = build(k, CAST[k], out)
        json.dump(J, open(f, "w"), separators=(",", ":"))
