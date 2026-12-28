"""動きを、向き × コマの絵にする。"""
import math, os
import numpy as np
from multiprocessing import Pool
from dotkit import *
import hero, nature
from skins import TEX, DEFAULT

def frame(fn, clip_item, yaw, w=96, h=96, cy=None, zoom=1.0, foe=False, dot=1):
    """dot：1点の大きさ（本当の画面の px）。2 なら半分の細かさで描く。返す絵は、描いたままの大きさ。"""
    if dot > 1: w, h, cy, zoom = w // dot, h // dot, cy / dot, zoom / dot
    p, g, ms, fx = clip_item
    nature.YAW[0] = yaw
    sc = fn(p, dict(g))
    t = TEX.get(fn.__name__, {})
    for m in sc.mats:
        k = t.get(m["name"]) or (foe and DEFAULT.get(m["name"]))
        if k:
            m["tex"], m["alt"] = (k[0], k[1] if len(k) > 1 else {}), k[2] if len(k) > 2 else "rock"
            m["dith"] = 0.0 if k[0] in ("clump", "fur", "scale", "lava", "feather", "stone", "brick", "plank") else 0.08
    s = draw(sc, yaw, w=w, h=h, cy=h * 0.72 if cy is None else cy, outline=False, zoom=zoom, low=dot > 1)
    if "arc" in g:
        a0, a1, k = g["arc"]
        hero.arc(s, a0, a1, k, **{"o": (p.get("x", 0), p.get("y", 0) + 1, 12), **g.get("arco", {})})
    if "arc3" in g:      # かたむいた横ぶり。4つめの数が、右へ上がる傾き
        a0, a1, k, up = g["arc3"]
        hero.arc3(s, a0, a1, k, (p["x"], p["y"] + 1, 13.5), (0, 1, 0), (1, 0, up))
    if "chop" in g:      # たての振りおろし
        t = 0.5 if math.sin(2 * yaw) <= 0 else -0.5
        hero.arc3(s, *g["chop"], (p["x"], p["y"] + 3.0, 11.0), (0, 1, 0), (0, 0, 1), r=(12.0, 26.0), side=(t, 0, 0))
    if "varc" in g:
        varc(s, *g["varc"], **{"o": (p["x"] + 5, p["y"] + 4, 24), "r": (26.0, 54.0), **g.get("arco", {})})
    add_outline2(s, foe)
    if fx == "flash":
        a = s.rgb[..., 3] > 0
        s.rgb[a] = np.where((s.rgb[a][:, :3].sum(1) > 150)[:, None], np.array([255, 255, 255, 255], np.uint8), s.rgb[a])
    return s

def varc(s, a0, a1, o, r, cols=((250, 240, 255), (206, 150, 255), (120, 62, 190)), tilt=0.30):
    """たてに振りおろす剣の軌跡（紫）。角は真上が PI/2、前が 0。面を少しかたむけて、正面からも見えるようにする。"""
    h, w = s.full.shape
    tilt = -abs(tilt) if math.sin(2 * s.yaw) > 0 else abs(tilt)   # 真横から見て線にならない向きへ
    t, u = np.meshgrid(np.linspace(0, 1, 260), np.linspace(0, 1, 60))
    th = a0 + (a1 - a0) * t
    thick = (r[1] - r[0]) * t ** 0.8 * np.minimum(1, (1 - t) * 9 + 0.3)
    rad = r[1] - thick * u
    x = o[0] + tilt * rad * np.sin(th)
    y = o[1] + rad * np.cos(th)
    z = o[2] + rad * np.sin(th)
    X, Y, D = project((x, y, z), s.yaw, s.cx, s.cy)
    cols = np.array(cols, np.uint8)
    row = np.floor(thick * u / 2.2).astype(int)                      # 風の筋：帯のふちと尾を、筋ごとに ずらす
    j = np.modf(np.abs(np.sin(row * 12.9898 + 4.1) * 43758.5453))[0]
    uu = u + (j - 0.5) * 0.22
    k = np.where(uu < 0.40, 0, np.where(uu < 0.72, 1, 2))
    k = np.where(t < j * 0.62 * (u > 0.12), 9, k)
    for j in (2, 1, 0):
        m = (k == j) & (z > 0.5)
        xi, yi, d = np.floor(X[m]).astype(int), np.floor(Y[m]).astype(int), D[m]
        a = (xi >= 0) & (xi < w) & (yi >= 0) & (yi < h)
        xi, yi, d = xi[a], yi[a], d[a]
        v = ~(s.full[yi, xi] & (s.dep[yi, xi] > d))
        s.rgb[yi[v], xi[v]] = [*cols[j], 255]

def add_outline2(s, foe=False):
    fx = (s.rgb[..., 3] > 0) & ~s.full   # 演出にはふちを付けない
    keep = s.rgb.copy()
    s.rgb[fx, 3] = 0
    add_outline(s, foe=foe)
    s.rgb[fx] = keep[fx]

def _job(a):
    mod, name, item, yaw, w, h, cy, zoom, foe, dot = a
    import importlib
    fn = getattr(importlib.import_module(mod), name)
    r = frame(fn, item, yaw, w, h, cy, zoom, foe, dot).rgb
    return r if dot == 1 else r.repeat(dot, 0).repeat(dot, 1)

_pool = None
def bake(mod, name, clip, yaws, w=96, h=96, cy=None, zoom=1.0, foe=False, dot=1):
    global _pool
    if _pool is None:
        _pool = Pool(4)
    jobs = [(mod, name, it, y, w, h, cy, zoom, foe, dot) for y in yaws for it in clip]
    r = _pool.map(_job, jobs, chunksize=2)
    n = len(clip)
    return [r[i * n:(i + 1) * n] for i in range(len(yaws))]
