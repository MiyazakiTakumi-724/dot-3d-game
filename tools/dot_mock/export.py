"""ゲーム本体で使う絵を作る（2026-12-29）。人・敵・ぬし・木などを、向き16 × コマの絵に焼いて、art/sprites/<名前>.png と .json にする。
  python3 export.py                 全部（40分ほど。前に焼いたコマは使い回す）
  python3 export.py goblin king     その名前だけ
  python3 export.py hero:walk,idle  その動きだけ焼き直す
  python3 export.py --fresh goblin  前に焼いたコマを捨てて焼き直す
絵は、色の番号の絵（白黒の PNG。1点が1つの番号、0 は何もない）と、番号ごとの色の表（json の pal）に分けてある。
json の skins は、色の入れかえ（鉄球や杖の玉の色、よそおい）。ゲームの側は scripts/render/dir_sheet.gd が読む。"""
import sys, os, json, math, time, pickle, importlib
import numpy as np
from PIL import Image
from multiprocessing import Pool
import bake, dotkit, game_cast
from atlas import pack

N = 16
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.normpath(HERE + "/../../art/sprites")
CACHE = os.environ.get("BAKE_CACHE", "/tmp/bake")
HITS = ("slam", "hit", "throw", "bolt", "loose", "burst")

def _job(a):
    mod, name, item, yaw, w, h, cy, zoom, foe, keys = a
    real = {}
    fn = getattr(importlib.import_module(mod), name)
    s = bake.frame(fn, item, yaw, w, h, cy, zoom, foe, keys, real)
    im = s.rgb
    a = np.argwhere(im[..., 3] > 0)
    if len(a) == 0:
        return None, False, real
    cut = bool(im[0, :, 3].any() or im[-1, :, 3].any() or im[:, 0, 3].any() or im[:, -1, 3].any())
    (y0, x0), (y1, x1) = a.min(0), a.max(0) + 1
    # 足もとの高さで、体が左右にどこまであるか（描く順を決めるのに使う）
    low = np.argwhere((im[max(0, int(cy) - 6):, :, 3] > 0).any(0))
    gl, gr = (int(w / 2 - low.min()), int(low.max() + 1 - w / 2)) if len(low) else (0, 0)
    return (im[y0:y1, x0:x1].copy(), int(x0 - w / 2), int(y0 - cy), gl, gr), cut, real

def cut_of(ms, fx):
    """攻撃の動きを、構え・当てる・振り抜くに分ける：[当てる姿の始め, 当たる瞬間]"""
    hit = [i for i, f in enumerate(fx) if f in HITS]
    if not hit:
        return None
    h = hit[0]; w = h
    while w > 0 and ms[w - 1] <= 75: w -= 1
    return [w, h]

def bake_clip(pool, name, c, clip, fresh):
    f = f"{CACHE}/{name}/{clip}.pkl"
    if os.path.exists(f) and not fresh:
        return pickle.load(open(f, "rb"))
    fr = c["clips"][clip]()
    keys = list(c.get("keys", ()))
    jobs = [(c["mod"], c["fn"], it, i / N * math.tau, c["w"], c["h"], c["cy"], c["zoom"], c["foe"], keys) for i in range(N) for it in fr]
    r = pool.map(_job, jobs, chunksize=2)
    n = sum(x[1] for x in r)
    if n: print("  はみ出し", name, clip, n, flush=True)
    real = {}
    for x in r: real.update(x[2])
    out = dict(ims=[x[0] for x in r], ms=[int(x[2]) for x in fr], fx=[x[3] or "" for x in fr], real=real)
    os.makedirs(os.path.dirname(f), exist_ok=True)
    pickle.dump(out, open(f, "wb"))
    return out

def build(pool, name, c, fresh=()):
    t = time.time()
    ims, clips, real = [], {}, {}
    for clip in c["clips"]:
        b = bake_clip(pool, name, c, clip, fresh is True or clip in fresh)
        clips[clip] = dict(ms=b["ms"], fx=b["fx"], at=len(ims)); ims += b["ims"]; real.update(b["real"])
        cut = c.get("cut", {}).get(clip) or cut_of(b["ms"], b["fx"])
        if cut: clips[clip]["cut"] = cut
        clips[clip]["loop"] = game_cast.loop_from(name, clip, len(b["ms"]))
    # 色の番号
    code = lambda a: (a[..., 0].astype(np.uint32) << 16) | (a[..., 1].astype(np.uint32) << 8) | a[..., 2]
    cols = np.unique(np.concatenate([np.unique(code(i[0][i[0][..., 3] > 0])) for i in ims if i]))
    if len(cols) > 255: raise SystemExit(f"{name}：色が {len(cols)} 色（255 まで）")
    num = []
    for i in ims:
        if i is None: num.append(None); continue
        a = i[0]; v = np.searchsorted(cols, code(a)) + 1
        v[a[..., 3] == 0] = 0
        num.append(v.astype(np.uint8))
    sheet, rects = pack_index(num, 2048 if c["w"] >= 230 else 1024)
    keys = list(c.get("keys", ()))
    pal, tags = ["000000"], {}
    for j, v in enumerate(cols):
        rgb = (int(v) >> 16, int(v) >> 8 & 255, int(v) & 255)
        if rgb in real:
            tags.setdefault(keys[rgb[0]], [0] * 7)[rgb[2] - 240] = j + 1
            rgb = real[rgb]
        pal.append("%02x%02x%02x" % rgb)
    J = dict(pal=pal, clips={}, skins={})
    for sk, mats in c.get("skins", {}).items():
        d = {}
        for m, base in mats.items():
            base = base if isinstance(base, (tuple, list)) else (base, 1.0)
            ra = dotkit.ramp(*base); ed = dotkit.outline_color({"ramp": ra}, foe=c["foe"])
            for k, i in enumerate(tags.get(m, [0] * 7)):
                if i: d[str(i)] = "%02x%02x%02x" % tuple((ra + [ed])[k])
        J["skins"][sk] = d
    for k, m in clips.items():
        n = len(m["ms"]) * N; r = []
        for i in range(m["at"], m["at"] + n):
            r += [0] * 8 if ims[i] is None else [*rects[i], *ims[i][1:]]
        J["clips"][k] = {**{a: b for a, b in m.items() if a != "at"}, "r": r}
    os.makedirs(OUT, exist_ok=True)
    Image.fromarray(sheet, "L").save(f"{OUT}/{name}.png", optimize=True)
    json.dump(J, open(f"{OUT}/{name}.json", "w"), separators=(",", ":"))
    print(name, sheet.shape, len(ims), "枚", len(cols), "色", os.path.getsize(f"{OUT}/{name}.png") // 1024, "KB", round(time.time() - t, 1), "s", flush=True)

def pack_index(ims, width):
    """左上からつめる。同じ絵は1つだけ。返すのは [x, y, w, h]。"""
    seen, order, who = {}, [], []
    for a in ims:
        if a is None: who.append(-1); continue
        k = (a.shape, a.tobytes())
        if k not in seen: seen[k] = len(order); order.append(a)
        who.append(seen[k])
    pos = [None] * len(order); x = y = rowh = 0
    for i in sorted(range(len(order)), key=lambda i: (-order[i].shape[0], -order[i].shape[1], i)):
        h, w = order[i].shape
        if x + w > width: x, y, rowh = 0, y + rowh, 0
        pos[i] = [x, y, w, h]; x += w; rowh = max(rowh, h)
    sheet = np.zeros((y + rowh, width), np.uint8)
    for (x, y, w, h), c in zip(pos, order): sheet[y:y + h, x:x + w] = c
    return sheet, [None if i < 0 else pos[i] for i in who]

if __name__ == "__main__":
    CAST = game_cast.CAST
    fresh = "--fresh" in sys.argv
    names = [a for a in sys.argv[1:] if not a.startswith("--")] or list(CAST)
    with Pool(int(os.environ.get("JOBS", 4))) as pool:
        for a in names:
            n, _, cl = a.partition(":")
            build(pool, n, CAST[n], True if fresh else tuple(cl.split(",")) if cl else ())
