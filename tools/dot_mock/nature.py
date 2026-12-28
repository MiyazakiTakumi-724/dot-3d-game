"""木・茂み・岩・たき火（モック）。葉は大きなかたまりごとに6段の色で塗る。"""
import math, random
from dotkit import *
TAU = math.tau
LEAF = ["#1d3b3a", "#23573f", "#2f7a42", "#4da04a", "#84c252", "#c4e070"]
PINE = ["#16303c", "#1b4644", "#23634c", "#358052", "#5da35a", "#a3cc72"]
STONE = ["#33344e", "#4b4e6a", "#6c7088", "#959aa8", "#bfc3c4", "#e8e8dc"]
def rp(l): return [hex2rgb(c) for c in l]

def _crown(sc, blobs, mat, seed=0, dab=True):
    rnd = random.Random(seed)
    for x, y, z, r in blobs:
        sc.group(line=1.5, tone=1, k=1.6)
        sc.ell((x, y, z), (r, r, r * 0.86), mat)
        if dab:      # ふちの こぶ：葉のかたまりの でこぼこ
            for i in range(7):
                a = i / 7 * TAU + rnd.random()
                e = rnd.uniform(-0.35, 0.55)
                sc.ell((x + r * 0.80 * math.cos(a) * math.cos(e), y + r * 0.80 * math.sin(a) * math.cos(e), z + r * 0.72 * math.sin(e)), r * 0.34, mat)

def tree(p, g):
    sc = Scene()
    w = p.get("w", 0)
    sc.mat("leaf", "#4da04a", ramp_=rp(LEAF), hair=True); sc.mat("bark", "#7a4f35")
    sc.group(line=1.2, tone=0, k=1.2)
    sc.curve([(0, 0, 0), (0.6, 0, 10), (0.2, 0, 22)], [4.4, 3.0, 2.8], "bark")
    for a in (0.4, 2.3, 4.1, 5.4):
        sc.limb((0, 0, 3.0), (6.4 * math.cos(a), 6.4 * math.sin(a), 0.2), 2.4, 0.9, "bark")
    sc.limb((0.4, 0, 16), (7, 2, 25), 1.8, 1.4, "bark"); sc.limb((0.4, 0, 16), (-6, -2, 25), 1.8, 1.4, "bark")
    B = [(0, 0, 33, 11.5), (10.5, 3, 29, 8.0), (-10.5, 2, 29.5, 8.2), (2, 11, 28, 7.8), (-3, -11, 29, 7.8), (6, -8, 35, 7.6), (-7, 7, 37, 7.6), (8, 5, 38, 7.4), (-5.5, -5, 40, 7.6), (1.0, 0, 47.5, 8.4)]
    _crown(sc, [(x + w * (z - 20) / 26, y, z, r) for x, y, z, r in B], "leaf", 3)
    return sc

def pine(p, g):
    sc = Scene()
    w = p.get("w", 0)
    sc.mat("leaf", "#358052", ramp_=rp(PINE), hair=True); sc.mat("bark", "#6b4632")
    sc.group(line=1.2, tone=0)
    sc.limb((0, 0, 0), (0, 0, 14), 3.2, 2.6, "bark")
    for i, (z, r, h) in enumerate(((8, 14.5, 15), (18, 12.4, 14), (28, 9.8, 13), (37, 7.0, 13))):
        sc.group(line=1.4, tone=0)
        d = w * (z - 6) / 30
        # えだの段：かさの形に、ふちの こぶを並べる
        sc.k = 1.4
        sc.limb((d, 0, z + 2.0), (d * 1.4, 0, z + h), r * 0.74, 1.2, "leaf")
        n = 7 if i < 2 else 6 if i == 2 else 5
        for j in range(n):
            a = (j + 0.5 * (i % 2)) / n * TAU
            sc.limb((d + r * 0.45 * math.cos(a), r * 0.45 * math.sin(a), z + 4.0), (d + r * 0.92 * math.cos(a), r * 0.92 * math.sin(a), z - 0.6), r * 0.30, r * 0.13 + 0.5, "leaf")
        sc.cut((0, 0, -1), (0, 0, z - 2.0))
    return sc

def bush(p, g):
    sc = Scene()
    w = p.get("w", 0)
    sc.mat("leaf", "#4da04a", ramp_=rp(LEAF), hair=True); sc.mat("berry", "#e2504c", glow=True)
    B = [(0, 0, 6, 7.0), (6.2, 2, 4.6, 5.0), (-6.2, 1, 4.8, 5.2), (1, 6, 4.4, 4.8), (-1, -5.5, 5.2, 5.0), (0.6, 0.6, 9.6, 5.0)]
    _crown(sc, [(x + w * z / 12, y, z, r) for x, y, z, r in B], "leaf", 5)
    sc.group(line=9, tone=2)
    for a, z in ((0.3, 8), (1.5, 5.4), (2.4, 9.5), (3.6, 7), (4.6, 5), (5.5, 9.6), (0.9, 11.6), (3.0, 12.4)):
        r = 8.8 if z < 9 else 5.4
        sc.ell((r * math.cos(a) + w * z / 12, r * math.sin(a), z), 1.05, "berry")
    return sc

def rock(p, g):
    sc = Scene()
    sc.mat("stone", "#959aa8", ramp_=rp(STONE)); sc.mat("moss", "#4da04a", ramp_=rp(LEAF))
    def slab(c, r, seed, moss=False):
        rnd = random.Random(seed)
        sc.group(line=1.3, tone=0)
        sc.ell(c, r, "stone")
        for i in range(9):      # 平らに けずる
            a = i / 9 * TAU + rnd.random() * 0.4
            e = rnd.uniform(0.0, 0.9)
            n = v3(math.cos(a) * math.cos(e), math.sin(a) * math.cos(e), math.sin(e))
            q = v3(*c) + n * v3(*r) * rnd.uniform(0.70, 0.84)
            sc.cut(n, q)
        sc.cut((0, 0, 1), (c[0], c[1], c[2] + r[2] * 0.80)); sc.cut((0, 0, -1), (0, 0, 0))
    slab((-1.0, -0.5, 6.0), (10.0, 9.0, 10.5), 4)
    slab((7.0, 4.0, 2.6), (5.6, 5.2, 5.4), 9)
    slab((-7.2, 5.0, 1.8), (3.8, 3.6, 3.8), 2)
    return sc

def fire(p, g):
    sc = Scene()
    f = p.get("f", 0) / 6 * TAU
    sc.mat("stone", "#959aa8", ramp_=rp(STONE)); sc.mat("log", "#7a4a30")
    for n, c in (("f1", "#e0522c"), ("f2", "#ff9a2e"), ("f3", "#ffe27a"), ("sp", "#ffc04a")):
        sc.mat(n, c, ramp_=[hex2rgb(c)] * 6)
    for i in range(8):
        a = i / 8 * TAU
        sc.group(line=1.0, tone=0)
        sc.ell((8.4 * math.cos(a), 8.4 * math.sin(a), 1.6), (2.9, 2.6, 2.3), "stone", R=rz(a))
    for a in (0.5, 2.0, 3.6, 5.2):
        sc.group(line=1.0, tone=0)
        sc.limb((6.0 * math.cos(a), 6.0 * math.sin(a), 1.8), (-1.6 * math.cos(a), -1.6 * math.sin(a), 5.0), 1.5, 1.3, "log")
    s = math.sin
    for m, r, h, fw in (("f1", 5.2, 21, -3.0), ("f2", 3.7, 15.5, 0.6), ("f3", 2.1, 9.5, 3.6)):
        sc.group(line=9, tone=2, k=1.6)
        hh = h * (1 + 0.16 * s(f + r))
        # 向きによらず、いつも手前に うすい色が見えるように、画面の手前へ少しずらす
        yy = v3(math.sin(YAW[0]), math.cos(YAW[0]), 0) * fw
        w1, w2 = 1.6 * s(f + 1), 2.8 * s(f + 2.3)
        sc.curve([yy + v3(0, 0, 4.5), yy + v3(w1 * 0.5, w1 * 0.3, 4 + hh * 0.35), yy + v3(w1, 0.5 * w2, 4 + hh * 0.7), yy + v3(w2, 0, 4 + hh)], [r, r * 0.95, r * 0.55, 0.5], m, k=1.6)
    sc.group(line=9, tone=2)
    for i in range(3):
        t = ((p.get("f", 0) / 6) + i / 3) % 1
        sc.ell((3.5 * s(i * 2.1 + t * 5), 2.0 * s(i * 1.3 + t * 3), 14 + 20 * t), 0.75 if t < 0.8 else 0.5, "sp")
    return sc
YAW = [0.0]
SWAY = lambda n=4, a=1.0: [({"w": a * math.sin(i / n * TAU)}, {}, 260, None) for i in range(n)]
FIRE = lambda: [({"f": i}, {}, 90, None) for i in range(6)]
