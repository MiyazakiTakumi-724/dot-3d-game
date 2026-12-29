"""木・茂み・岩・たき火（モック）。葉は大きなかたまりごとに6段の色で塗る。"""
import math, random
from dotkit import *
TAU = math.tau
LEAF = ["#1d3b3a", "#23573f", "#2f7a42", "#4da04a", "#84c252", "#c4e070"]
PINE = ["#16303c", "#1b4644", "#23634c", "#358052", "#5da35a", "#a3cc72"]
# ゲームで使う色ちがい（v = 0 がモックで決まったもの。1 は明るく黄みどり、2 は青みがかった深いみどり）
LEAVES = [LEAF, ["#223d2c", "#2f5f36", "#4a8a3c", "#74ae48", "#a8cc5e", "#dcea88"], ["#17333c", "#1d4c48", "#27694c", "#3c8c56", "#6cb466", "#b0da84"]]
PINES = [PINE, ["#1a3431", "#20503f", "#2f6f42", "#4a8f4c", "#7ab05c", "#bcd684"], ["#152a3e", "#19404a", "#1f5a52", "#30765c", "#569a78", "#98c4a0"]]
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
    v = p.get("v", 0)
    sc.mat("leaf", "#4da04a", ramp_=rp(LEAVES[v]), hair=True); sc.mat("bark", "#7a4f35")
    sc.group(line=1.2, tone=0, k=1.2)
    sc.curve([(0, 0, 0), (0.6, 0, 10), (0.2, 0, 22)], [4.4, 3.0, 2.8], "bark")
    for a in (0.4, 2.3, 4.1, 5.4):
        sc.limb((0, 0, 3.0), (6.4 * math.cos(a), 6.4 * math.sin(a), 0.2), 2.4, 0.9, "bark")
    sc.limb((0.4, 0, 16), (7, 2, 25), 1.8, 1.4, "bark"); sc.limb((0.4, 0, 16), (-6, -2, 25), 1.8, 1.4, "bark")
    B = [(0, 0, 33, 11.5), (10.5, 3, 29, 8.0), (-10.5, 2, 29.5, 8.2), (2, 11, 28, 7.8), (-3, -11, 29, 7.8), (6, -8, 35, 7.6), (-7, 7, 37, 7.6), (8, 5, 38, 7.4), (-5.5, -5, 40, 7.6), (1.0, 0, 47.5, 8.4)]
    if v == 1:    # 横に広く、低い
        B = [(0, 0, 31, 12.0), (12.0, 1, 28, 8.4), (-11.5, 3, 28.5, 8.6), (3, 12.0, 27.5, 8.2), (-2, -12, 28, 8.2), (7, -7, 35, 7.8), (-7.5, 5, 36, 8.0), (6, 7, 36.5, 7.6), (-2.5, -3, 41, 8.6)]
    elif v == 2:  # 背が高く、段になっている
        B = [(0, 0, 31, 10.5), (9.0, 4, 27, 7.4), (-9.5, -2, 28, 7.8), (0, 10, 28.5, 7.2), (1, -10, 29.5, 7.4), (-5, 6, 38, 7.6), (6.5, -2, 39.5, 7.8), (-3, -6, 42, 6.8), (2, 3, 47, 7.4), (0.6, 0, 53.5, 6.6)]
    _crown(sc, [(x + w * (z - 20) / 26, y, z, r) for x, y, z, r in B], "leaf", 3 + v * 4)
    return sc

def pine(p, g):
    sc = Scene()
    w = p.get("w", 0)
    v = p.get("v", 0)
    sc.mat("leaf", "#358052", ramp_=rp(PINES[v]), hair=True); sc.mat("bark", "#6b4632")
    sc.group(line=1.2, tone=0)
    sc.limb((0, 0, 0), (0, 0, 14), 3.2, 2.6, "bark")
    for i, (z, r, h) in enumerate([((8, 14.5, 15), (18, 12.4, 14), (28, 9.8, 13), (37, 7.0, 13)), ((7, 15.0, 14), (16.5, 12.0, 13), (25.5, 8.8, 14)), ((9, 13.4, 15), (19, 12.0, 14), (28.5, 10.0, 13), (37, 7.8, 12), (44.5, 5.4, 11))][v]):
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
    v = p.get("v", 0)   # 0 赤い実、1 実なし、2 白い花
    sc.mat("leaf", "#4da04a", ramp_=rp(LEAVES[v]), hair=True); sc.mat("berry", "#f6f0e2" if v == 2 else "#e2504c", glow=True)
    B = [(0, 0, 6, 7.0), (6.2, 2, 4.6, 5.0), (-6.2, 1, 4.8, 5.2), (1, 6, 4.4, 4.8), (-1, -5.5, 5.2, 5.0), (0.6, 0.6, 9.6, 5.0)]
    _crown(sc, [(x + w * z / 12, y, z, r) for x, y, z, r in B], "leaf", 5 + v)
    sc.group(line=9, tone=2)
    for a, z in () if v == 1 else ((0.3, 8), (1.5, 5.4), (2.4, 9.5), (3.6, 7), (4.6, 5), (5.5, 9.6), (0.9, 11.6), (3.0, 12.4)):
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
    v = p.get("v")
    if v is None:   # モックの小さな岩
        slab((-1.0, -0.5, 6.0), (10.0, 9.0, 10.5), 4)
        slab((7.0, 4.0, 2.6), (5.6, 5.2, 5.4), 9)
        slab((-7.2, 5.0, 1.8), (3.8, 3.6, 3.8), 2)
        return sc
    # ゲームの岩：1マスをふさぐ大きさ。となりの岩とつながって、岩山に見える
    h = (0, 3.0, 6.0)[v]
    main = [((0.5, -1.0, 9.0), (15.0, 14.0, 17.0 + h), 4), ((-3.0, -2.0, 9.5), (13.0, 14.0, 18.0 + h), 13), ((2.0, 1.0, 10.0), (14.0, 13.0, 18.0 + h), 23)][v]
    slab(*main)
    for i, (d, z, r) in enumerate(((11.0, 5.0, 8.6), (11.5, 3.0, 7.0), (12.0, 2.4, 5.6))):
        a = v * 2.2 + 0.6 + i * TAU / 3
        slab((d * math.cos(a), d * math.sin(a), z), (r, r * 0.94, r * 1.25), 31 + v * 7 + i)
    sc.group(line=9, tone=2, k=1.0)
    for i in range(3):      # 根もとの苔
        a = v * 2.2 + 1.7 + i * TAU / 3
        sc.ell((15.0 * math.cos(a), 15.0 * math.sin(a), 0.6), (4.0, 3.4, 2.0), "moss")
    return sc

def deadtree(p, g):
    """枯れ木（霧の谷）：葉のない灰色の幹と、ねじれた枝。"""
    sc = Scene()
    v, w = p.get("v", 0), p.get("w", 0)
    sc.mat("bark", "#7d7480", ramp_=rp(["#2c2a3e", "#423f54", "#5e5a6c", "#7d7880", "#a29c9a", "#c9c2b6"])); sc.mat("moss", "#4d7a5c")
    rnd = random.Random(40 + v)
    H = 46 + v * 3
    sc.group(line=1.2, tone=0, k=1.0)
    q = [v3(0, 0, 0), v3(1.6 - v, 0.6, H * 0.35), v3(-0.8 + v, -0.6, H * 0.7), v3(1.2 + w, 0.4, H)]
    sc.curve(q, [4.0, 2.7, 1.9, 0.7], "bark")
    for a in (0.6, 2.6, 4.4):
        sc.limb((0, 0, 2.6), (6.6 * math.cos(a + v), 6.6 * math.sin(a + v), 0.2), 2.0, 0.8, "bark")
    for i in range(5):
        a = i * 2.4 + v * 0.9
        z = H * (0.38 + 0.12 * i)
        b = v3(0.4, 0, z); L = 13.5 - i * 1.5
        k = b + v3(math.cos(a) * L * 0.55, math.sin(a) * L * 0.55, 2.4)
        t = b + v3(math.cos(a + 0.3) * L + w * z / 30, math.sin(a + 0.3) * L, 9.5 + rnd.uniform(-1, 2))
        sc.curve([b, k, t], [1.7, 1.2, 0.55], "bark")
        s_ = t - v3(math.cos(a), math.sin(a), 0.5) * 3.4
        sc.limb(s_, s_ + v3(math.cos(a - 1.1) * 5.0, math.sin(a - 1.1) * 5.0, 4.4), 0.9, 0.45, "bark")
    sc.group(line=9, tone=2)
    for a in (1.4, 3.7):
        sc.ell((3.2 * math.cos(a), 3.2 * math.sin(a), 3.0), (2.0, 2.0, 2.6), "moss")
    return sc

def _flame(sc, p, f, z0=4.0, k=1.0):
    """炎：赤・だいだい・うすい黄色の3まい。向きによらず、いつも手前に うすい色が見える"""
    s = math.sin
    for m, r, h, fw in (("f1", 5.2, 21, -3.0), ("f2", 3.7, 15.5, 0.6), ("f3", 2.1, 9.5, 3.6)):
        r *= k; h *= k; fw *= k
        sc.group(line=9, tone=2, k=1.6)
        hh = h * (1 + 0.16 * s(f + r))
        yy = v3(math.sin(YAW[0]), math.cos(YAW[0]), 0) * fw
        w1, w2 = 1.6 * s(f + 1), 2.8 * s(f + 2.3)
        sc.curve([yy + v3(0, 0, z0 + 0.5), yy + v3(w1 * 0.5, w1 * 0.3, z0 + hh * 0.35), yy + v3(w1, 0.5 * w2, z0 + hh * 0.7), yy + v3(w2, 0, z0 + hh)], [r, r * 0.95, r * 0.55, 0.5], m, k=1.6)
    sc.group(line=9, tone=2)
    for i in range(3):
        t = ((p.get("f", 0) / 6) + i / 3) % 1
        sc.ell((3.5 * k * s(i * 2.1 + t * 5), 2.0 * k * s(i * 1.3 + t * 3), z0 + (10 + 20 * t) * k), 0.75 if t < 0.8 else 0.5, "sp")

def flame(p, g):
    """地面で燃える小さな炎"""
    sc = Scene()
    f = p.get("f", 0) / 6 * TAU
    for n, c in (("f1", "#e0522c"), ("f2", "#ff9a2e"), ("f3", "#ffe27a"), ("sp", "#ffc04a")):
        sc.mat(n, c, ramp_=[hex2rgb(c)] * 6)
    _flame(sc, p, f, 0.5, 0.95)
    return sc

def brazier(p, g):
    """かがり火：鉄の器に燃える炎"""
    sc = Scene()
    f = p.get("f", 0) / 6 * TAU
    sc.mat("iron", "#5a5a70")
    for n, c in (("f1", "#e0522c"), ("f2", "#ff9a2e"), ("f3", "#ffe27a"), ("sp", "#ffc04a")):
        sc.mat(n, c, ramp_=[hex2rgb(c)] * 6)
    sc.group(line=1.0, tone=0)
    sc.limb((0, 0, 0), (0, 0, 4), 2.4, 1.6, "iron")
    sc.limb((0, 0, 4), (0, 0, 7.5), 3.0, 5.4, "iron", k=0.6)
    for i in range(6):
        a = i / 6 * TAU
        sc.ell((5.4 * math.cos(a), 5.4 * math.sin(a), 8.4), (1.3, 1.3, 1.7), "iron")
    _flame(sc, p, f, 6.5, 0.78)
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
    _flame(sc, p, f)
    return sc
YAW = [0.0]
SWAY_V = lambda v, n=4, a=1.0: lambda: [({"w": a * math.sin(i / n * TAU), "v": v}, {}, 260, None) for i in range(n)]
SWAY = lambda n=4, a=1.0: [({"w": a * math.sin(i / n * TAU)}, {}, 260, None) for i in range(n)]
FIRE = lambda: [({"f": i}, {}, 90, None) for i in range(6)]
