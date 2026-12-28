"""敵（モック・その3）。けもの・虫・おばけの10種。形は一目で分かる1つの特徴を大きく：
影＝長い爪、亡霊＝ぽっかり開いた口、火の玉＝ふくらむ、コウモリ＝大きな耳と膜の羽、蜂＝しまの腹と針、イノシシ＝肩のこぶときば、
岩ヤギ＝巻いた角、甲虫＝一本角、擬態箱＝口になるふた、石まなこ＝大きな1つ目。"""
import math
import numpy as np
from dotkit import *
from body import *
from parts import *
from anim import TAU
from hero import dust
import nature

S, C = math.sin, math.cos
def loop(n, ms, fn):
    out = []
    for i in range(n):
        r = fn(i / n * TAU, i)
        p, g = r if isinstance(r, tuple) else (r, {})
        out.append((p, g, ms, None))
    return out
def seq(*rows):
    """rows：(姿, 持ち物, ミリ秒, 演出)。姿は、前のコマに書いた数を引きつぐ。"""
    out, cur = [], {}
    for r in rows:
        cur = {**cur, **r[0]}
        out.append((dict(cur), r[1], r[2], r[3] if len(r) > 3 else None))
    return out
def _fx(sc, g, p, r=7.0, y=0.0):
    if "land" in g: dust(sc, v3(0, p.get("y", 0) + y, 0), g["land"], r)

def front(d):
    """画面の手前へ d だけずらす量（光る物の中の色が、どの向きからも見えるように）"""
    return v3(math.sin(nature.YAW[0]), math.cos(nature.YAW[0]), 0) * d

# ---------------------------------------------------------------- 影
def shadow(p, g):
    sc = Scene(); G = p.get
    sc.mat("ink", "#4a3f78", k=1.35); sc.mat("claw", "#d9c6ff"); sc.mat("wisp", "#6d58a8", k=1.2); sc.mat("mouth", "#ff5a6e", flat=True)
    y, lean, rise, f = G("y", 0), G("lean", 0.12), G("rise", 0), G("f", 0)
    sc.T = v3(0, y, 0)
    top = v3(0, 0, 17 + rise) + rx(-lean) @ v3(0, 0, 4) + v3(S(f) * 0.8, lean * 14, 0)
    # すそ：床からわき上がる煙。まわりに、まき上がるしっぽ
    sc.group(line=1.2, tone=0, k=2.2)
    sc.bell(v3(-1.2 * S(f), -2.0, 0), top, 9.0 + 0.6 * S(2 * f), 4.4, "ink", bulge=-2.2, flat=0.9, folds=7, depth=0.20, phase=f, rag=1.4)
    sc.ell(top + v3(0, -0.4, -1.5), (6.6, 5.2, 4.6), "ink")
    for i in range(6):
        a = i / 6 * TAU + f * 0.35
        q = v3(S(a) * 7.6, C(a) * 6.8, 1.2)
        h = 5.2 + 2.2 * S(f + i * 1.7)
        sc.group(line=1.0, tone=1, k=0.8)
        sc.curve([q, q + v3(S(a) * 3.0, C(a) * 3.0, h * 0.35), q + v3(S(a) * 3.4 + 1.2 * S(f + i), C(a) * 3.4, h)], [2.2, 1.5, 0.35], "wisp", k=0.8)
    hc = top + rx(-lean) @ v3(0, 1.4 + G("reach", 0), 4.6)
    with sc.at(rx(-lean * 0.6 - G("nod", 0)), hc):
        sc.group(line=1.1, tone=0, k=1.8)
        sc.ell((0, 0, 0), (6.0, 5.6, 5.6), "ink")
        for sd in (1, -1):
            w = S(f + sd) * 1.0
            sc.curve([(sd * 3.4, -0.6, 2.6), (sd * 7.4 + w * 0.3, -2.4, 6.4), (sd * 8.4 + w * 0.6, -5.8, 11.0), (sd * 5.6 + w, -9.4, 14.0)], [2.3, 1.7, 1.1, 0.25], "ink", k=1.2)
        eyes(sc, 2.7, 5.4, 0.8, ["R..", "RRR", ".PR"], {"R": "#ff4b5e", "P": "#ffd9a8"}, ["RR", "PR"])
        lock(sc, (0, -1.0, 4.0), (0.8 * S(f), -7.0, 11.0), 2.2, "ink", (0, 0, 1.0), r1=0.2)
        m = G("jaw", 0)
        if m: decal(sc, (0, 5.6, -3.0), (0, 1, 0), ["M.M.M", "MMMMM", ".MMM."][: 1 + int(m)], {"M": "#ff5a6e"}, ["M.M", "MMM"][: 1 + int(m)])
    for sd, k in ((1, "rh"), (-1, "lh")):
        h = v3(*G(k, (7.5, 5.0, 6.0))) * v3(sd, 1, 1) + v3(0, 0, 0)
        a = top + v3(sd * 5.4, 0, -1.8)
        m = (a + h) / 2 + v3(sd * 3.0, -2.0, 1.4)
        sc.group(line=1.0, tone=0, k=0.9)
        sc.curve([a, m, h], [1.9, 1.5, 1.7], "ink", k=0.9)
        d = v3(*G(k + "d", (0.1, 0.5, -0.8))) * v3(sd, 1, 1); d /= np.linalg.norm(d)
        s = np.cross(d, v3(0, 1, 0.3)); s /= np.linalg.norm(s)
        L = G("claw", 5.0)
        for j in (-1, 0, 1):
            sc.group(line=0.6, tone=0)
            sc.curve([h + s * j * 1.4, h + s * j * 2.5 + d * L * 0.55 + v3(0, 0.6, 0), h + s * j * 2.0 + d * (L + (1.0 if j == 0 else 0))], [1.05, 0.85, 0.25], "claw")
    return sc
def shadow_idle(): return loop(8, 110, lambda f, i: dict(f=f, rise=0.8 * S(f), rh=(7.5, 5.0 + 0.6 * S(f), 6.0 + 0.8 * C(f)), lh=(7.5, 4.6 - 0.6 * S(f), 6.0 - 0.8 * C(f))))
def shadow_walk(): return loop(8, 85, lambda f, i: dict(f=f * 2 if 0 else f, lean=0.38, y=0.6 * S(2 * f), rise=-1.0 + 0.8 * S(2 * f), rh=(6.6, 8.0 + 2.4 * S(f), 7.0 + 1.0 * C(f)), lh=(6.6, 8.0 - 2.4 * S(f), 7.0 - 1.0 * C(f)), rhd=(0.0, 0.9, -0.4), lhd=(0.0, 0.9, -0.4)))
def shadow_attack():
    A = dict(cols=((255, 236, 255), (214, 150, 255), (126, 70, 200)))
    return seq((dict(f=0.0), {}, 90),
               (dict(f=0.6, rise=-7, lean=0.30, rh=(8, 0, 4), lh=(8, 0, 4)), {}, 70),
               (dict(f=1.2, rise=5, lean=-0.10, y=-2, rh=(9.0, -2.0, 27), lh=(9.0, -2.0, 27), rhd=(0.2, 0.2, 1), lhd=(0.2, 0.2, 1), claw=6.5, jaw=1), {}, 80),
               (dict(f=2.0, rise=6, lean=-0.16, y=-3, rh=(9.4, -3.0, 28), lh=(9.4, -3.0, 28), jaw=2), {}, 260),
               (dict(f=2.8, rise=-1, lean=0.56, y=6, reach=1.5, rh=(3.6, 13.0, 9), lh=(6.4, 10.0, 12), rhd=(-0.6, 0.8, -0.4), lhd=(-0.4, 0.9, -0.2), claw=7.5), {"arc": (1.4, -0.6, 1.0), "arco": {**A, "r": (15.0, 30.0), "o": (0, 6, 11)}}, 40),
               (dict(f=3.4, rise=-3, lean=0.70, y=9, rh=(-4.0, 12.0, 4), lh=(2.6, 14.0, 5), rhd=(-0.9, 0.4, -0.4), lhd=(-0.7, 0.8, -0.5)), {"arc": (1.2, -1.5, 0.9), "arco": {**A, "r": (15.0, 30.0), "o": (0, 8, 9)}}, 100, "slam"),
               (dict(f=4.2, rise=-3, lean=0.60, y=8, rh=(-5.0, 9.0, 3), lh=(-1.0, 12.0, 3), jaw=1, claw=5.5), {}, 210),
               (dict(f=5.2, rise=-1, lean=0.25, y=3, reach=0, rh=(5.5, 6.0, 5), lh=(6.0, 5.0, 5), rhd=(0.1, 0.5, -0.8), lhd=(0.1, 0.5, -0.8), jaw=0, claw=5), {}, 120))

# ---------------------------------------------------------------- 亡霊
def ghost(p, g):
    sc = Scene(); G = p.get
    sc.mat("cloth", "#e6ebfa", ramp_=[hex2rgb(c) for c in ("#4c5590", "#7f8cc4", "#b4c0e6", "#e6ebfa", "#f8faff", "#ffffff")]); sc.mat("void", "#2c2f5c", flat=True)
    y, z, lean, f, st = G("y", 0), G("z", 5), G("lean", 0.08), G("f", 0), G("st", 1.0)
    sc.T = v3(0, y, z)
    R = rx(-lean)
    top = R @ v3(0, 0, 17 * st)
    tail = v3(1.6 * S(f), -2.0 - 13 * lean, 0)
    sc.group(line=1.2, tone=0, k=3.0)
    sc.bell(tail, top + v3(0, 0, -1), 8.2 + 0.5 * C(f), 6.6, "cloth", bulge=0.8, flat=0.92, folds=6, depth=0.17, phase=f, rag=4.4)
    sc.ell(top, (8.2, 7.6, 7.8), "cloth")
    sc.curve([top + v3(0, -2, 5.4), top + v3(0.8 * S(f), -5.0, 9.4), top + v3(1.8 * S(f), -8.6, 9.0 + C(f))], [3.2, 1.9, 0.4], "cloth", k=2.0)
    for sd, k in ((1, "rh"), (-1, "lh")):
        h = v3(*G(k, (7.6, 6.0, 8.4))) * v3(sd, 1, 1)
        a = top + R @ v3(sd * 5.8, 1.0, -7.4)
        sc.group(line=0.9, tone=0, k=0.8)
        sc.curve([a, (a + h) / 2 + v3(sd * 0.8, 0, 0.6), h, h + v3(0, 0.8, -2.2)], [2.3, 2.2, 1.9, 0.5], "cloth", k=0.8)
    with sc.at(rx(-lean * 0.3 + G("nod", 0)), top):
        w = G("wide", 0)
        if G("blink"): eyes(sc, 3.2, 7.0, 1.6, ["VVV"], {"V": "#2c2f5c"}, ["VV"])
        elif w: eyes(sc, 3.6, 6.6, 3.6, ["VV.", "VVV", "VVV", ".VV"], {"V": "#2c2f5c"}, ["VV", "VV", "VV"])
        else: eyes(sc, 3.2, 7.0, 2.0, ["VV", "VV", "VV", "VV"], {"V": "#2c2f5c"}, ["V", "V", "V", "V"])
        eyes(sc, 5.0, 6.0, -0.8, ["PP"], {"P": "#b7b0ee"}, ["P"], spread=0.8, lo=0.4)
        if w: decal(sc, (0, 7.6, -1.6), (0, 1, 0), [".VVVVVVV.", "VVVVVVVVV", "VVVVVVVVV", "VVRRRRRVV", "VVRRRRRVV", ".VVRRRVV.", "..VVVVV.."], {"V": "#2c2f5c", "R": "#c0588e"}, [".VVVV", "VVVVV", "VVVVV", "VVRRR", "VVRRR", ".VVVV"], lim=14)
        else: decal(sc, (0, 7.6, -1.6), (0, 1, 0), ["VV", "VV"], {"V": "#2c2f5c"}, ["V", "V"])
    return sc
def ghost_idle(): return loop(8, 120, lambda f, i: dict(f=f, z=5 + 1.4 * S(f), blink=i == 5, rh=(7.6, 6.0, 8.4 + 0.9 * C(f)), lh=(7.6, 6.0, 8.4 - 0.9 * C(f)), nod=0.05 * S(f)))
def ghost_walk(): return loop(8, 90, lambda f, i: dict(f=f, z=5 + 1.4 * S(f), lean=0.30 + 0.05 * S(f), rh=(6.2, 9.4 + 0.8 * C(f), 9.6), lh=(6.2, 9.4 - 0.8 * C(f), 9.6)))
def ghost_attack():
    return seq((dict(f=0, z=5), {}, 90),
               (dict(f=0.8, z=3, lean=-0.10, st=0.82, blink=1, rh=(7, 5, 14), lh=(7, 5, 14)), {}, 90),
               (dict(f=1.6, z=3, st=0.74, rh=(4.2, 7.6, 15), lh=(4.2, 7.6, 15)), {}, 220),
               (dict(f=2.2, z=7, st=1.24, lean=0.10, nod=0.45, blink=0, wide=1, rh=(12, 3, 25), lh=(12, 3, 25)), {}, 60),
               (dict(f=2.8, z=6, y=8, st=1.18, lean=0.36, nod=0.6, rh=(13, 9, 22), lh=(13, 9, 22)), {}, 60),
               (dict(f=3.4, z=5, y=14, st=1.10, lean=0.46, nod=0.6, rh=(9, 17, 12), lh=(9, 17, 12)), {}, 150, "slam"),
               (dict(f=4.2, z=5, y=12, st=0.96, lean=0.24, nod=0, wide=0, rh=(6, 10, 8), lh=(6, 10, 8)), {}, 160),
               (dict(f=5.2, z=5, y=6, st=1.0, lean=0.1, rh=(7.6, 6, 8.4), lh=(7.6, 6, 8.4)), {}, 120))

# ---------------------------------------------------------------- 火の玉
FL = (("f1", "#d8432a"), ("f2", "#f5862a"), ("f3", "#ffc648"), ("f4", "#fff0a8"))
def flat(sc, *cs):
    for n, c in cs: sc.mat(n, c, ramp_=[hex2rgb(c)] * 6)
def bomber(p, g):
    sc = Scene(); G = p.get
    flat(sc, *FL, ("sm", "#6a5468"), ("sm2", "#93798a"), ("wh", "#ffffff"))
    f, r, y, z, w = G("f", 0), G("r", 1.0), G("y", 0), G("z", 6), G("w", 0.0)
    sc.T = v3(0, y, z)
    b = G("boom")
    if b is not None:      # はじける：白い光 → 炎のかたまり → 煙
        R0 = [9, 17, 21, 24, 26][b]
        rnd = __import__("random").Random(3)
        if b == 0:
            sc.group(line=9, tone=2); sc.ell((0, 0, 8), 15, "wh"); return sc
        n = 13
        for i in range(n):
            a, e = i * 2.4, rnd.uniform(-0.1, 1.0)
            d = v3(C(a) * C(e), S(a) * C(e), S(e) + 0.1 * b)
            q = d * R0 * (0.55 + 0.45 * ((i * 7) % 5) / 4) + v3(0, 0, 8 - z * 0.3)
            s = [0, 8.0, 6.6, 5.0, 3.0][b] * (0.8 + 0.4 * ((i * 3) % 4) / 3)
            m = {1: ("f3", "f2", "f1"), 2: ("f2", "f1", "sm"), 3: ("sm", "f1", "sm2"), 4: ("sm2", "sm", "sm2")}[b][i % 3]
            q[2] = max(q[2], -z + s * 0.6)
            sc.group(line=2.0, tone=1); sc.ell(q, s, m)
            if b < 3 and m != "sm": sc.group(line=9, tone=2); sc.ell(q + front(s * 0.72) + v3(0, 0, s * 0.35), s * 0.55, "f4" if m == "f3" else "f3")
        if b < 3: sc.group(line=9, tone=2); sc.ell((0, 0, 8), 10 if b == 1 else 6, "f4")
        return sc
    # 炎の房：外は赤、内ほど黄色。後ろと上へなびく
    back = v3(0, -1, 0) * G("trail", 0.4)
    for m, rr, fw, h in (("f1", 10.4, -4.0, 1.0), ("f2", 8.8, 0.0, 0.80), ("f3", 6.8, 3.4, 0.55)):
        sc.group(line=9, tone=2, k=2.4)
        c = v3(0, 0, 9) + front(fw)
        sc.ell(c, rr * r, m)
        for i in range(5):
            a = i / 5 * TAU + 0.4
            o = v3(S(a) * rr * 0.62 * r, C(a) * rr * 0.62 * r, rr * 0.42 * r)
            H = (9.0 + 3.6 * S(f * 1.0 + i * 2.1 + rr)) * h * (0.7 + 0.3 * r)
            sc.curve([c + o, c + o * 1.02 + v3(0, 0, H * 0.5) + back * H * 0.5, c + o * 0.62 + v3(S(f + i) * 1.6, 0, H) + back * H], [rr * 0.50 * r, rr * 0.30 * r, 0.4], m, k=2.0)
    with sc.at(rx(0.42 - G("nod", 0)), v3(0, 0, 9)):
        k = 9.6 * r
        for sd in (1, -1): pass
        E = {"K": "#5a1420", "W": "#fff6c8"}
        eyes(sc, 4.0 * r, k * 0.92, 1.6, ["KK...", "KKKK.", "KKKKK", ".WKKK", ".KKK."] if not w else ["KKKK", "KWWK", "KWWK", "KKKK"], E, ["KK.", "KKKK", ".WKK"], lim=14, spread=0.35)
        decal(sc, (0, k, -3.2), (0, 1, 0), ["K.K.K.K", "KKKKKKK", ".KKKKK."] if not w else [".KKKK.", "KKKKKK", "KKKKKK", ".KKKK."], {"K": "#5a1420"}, ["K.K", "KKK"], lim=16)
    if w == 2:
        sc.group(line=9, tone=2)
        for i in range(8):
            a = i / 8 * TAU + f
            sc.limb((S(a) * 19, C(a) * 19, 9), (S(a) * 24, C(a) * 24, 9), 0.6, 0.6, "f4")
    return sc
def bomber_idle(): return loop(6, 90, lambda f, i: dict(f=f, z=6 + 1.0 * S(f)))
def bomber_walk(): return loop(6, 70, lambda f, i: dict(f=f, z=6 + 1.8 * abs(S(f)), trail=1.1, nod=0.12))
def bomber_attack():
    return seq((dict(f=0, z=6), {}, 80), (dict(f=1, z=3, r=0.82, w=1), {}, 120), (dict(f=2, z=5, r=1.12), {}, 110), (dict(f=3, z=4, r=0.98, w=2), {}, 100), (dict(f=4, z=5, r=1.26), {}, 100),
               (dict(f=5, z=4, r=1.10), {}, 80), (dict(f=6, z=5, r=1.42), {}, 120), (dict(boom=0, z=0), {}, 40), (dict(boom=1), {}, 70, "slam"), (dict(boom=2), {}, 80), (dict(boom=3), {}, 90), (dict(boom=4), {}, 110))

# ---------------------------------------------------------------- コウモリ
def bat(p, g):
    sc = Scene(); G = p.get
    sc.mat("fur", "#7a4f8e", k=1.15, hair=True); sc.mat("skin", "#c0597e"); sc.mat("bone", "#4d3560"); sc.mat("in", "#e88fa0"); sc.mat("tooth", "#fff6e6", flat=True)
    y, z, a, pit = G("y", 0), G("z", 15), G("a", 0), G("pitch", 0.0)
    fold = G("fold", 0.0)
    with sc.at(rx(-pit), v3(0, y, z)):
        sc.group(line=1.1, tone=0, k=1.4)
        sc.ell((0, -1.0, -0.6), (5.2, 5.2, 5.4), "fur"); sc.ell((0, 2.4, 3.0), (6.0, 5.2, 5.2), "fur")
        for sd in (1, -1):
            sc.group(line=0.9, tone=0)
            sc.tri((sd * 1.0, 1.4, 5.6), (sd * 5.0, 1.2, 4.0), (sd * 6.4, 0.4 - G("ear", 0), 13.4), "fur", th=0.9)
            sc.group(line=0.5, tone=1)
            sc.tri((sd * 2.2, 2.4, 6.2), (sd * 4.4, 2.2, 5.4), (sd * 5.8, 1.4 - G("ear", 0), 11.4), "in", th=0.5)
            sc.group(line=0.7, tone=0); sc.limb((sd * 1.8, -1.6, -4.6), (sd * 2.0, -2.4, -7.2), 0.8, 0.4, "bone")
            # 羽：骨3本と、その間の膜。a が正で上へ
            def W(l, h):      # l：外へ、h：骨から下へ
                l = l * (1 - 0.45 * fold)
                an = a - 0.020 * l * (1 if a > 0 else -1.2)
                return v3(sd * (3.6 + l * C(an)), 1.8 - 0.55 * h, 2.4 + l * S(an) - h * 0.92)
            sho, wri, t1 = W(0, -0.6), W(10.0, -3.0), W(24.0, 0.6)
            t2, t3, b0 = W(18.6, 11.4), W(10.4, 13.2), W(1.0, 8.6)
            m1, m2, m3 = W(20.0, 5.6), W(14.2, 8.8), W(5.8, 8.0)
            sc.group(line=1.0, tone=0)
            for q in ((wri, t1, m1), (wri, m1, t2), (wri, t2, m2), (wri, m2, t3), (wri, t3, m3), (wri, m3, sho), (sho, m3, b0)): sc.tri(*q, "skin", th=0.55)
            sc.group(line=0.8, tone=0)
            sc.limb(sho, wri, 1.3, 1.1, "bone"); sc.limb(wri, t1, 1.0, 0.5, "bone")
            sc.group(line=0.0, tone=0)
            for t in (t2, t3): sc.limb(wri, wri * 0.12 + t * 0.88, 0.75, 0.45, "bone")
            sc.group(line=0.6, tone=1); sc.limb(wri, wri + v3(0, 1.6, 2.4), 0.8, 0.2, "tooth")
        eyes(sc, 2.8, 6.6, 4.4, ["Y..", "YYY", "YKK", ".YY"], {"Y": "#ffe04a", "K": "#2a1430"}, ["Y.", "YY", "KY"])
        j = G("jaw", 0)
        decal(sc, (0, 7.6, 0.6), (0, 1, 0), ["KKKKK", "W...W"] if not j else ["KKKK", "WRRW", "WRRW", ".KK."], {"K": "#3a1c40", "W": "#ffffff", "R": "#c23a56"}, ["KK", "W."] if not j else ["KK", "WR", "KK"])
    _fx(sc, g, p)
    return sc
def _flap(f): return 0.62 * S(f) + 0.12
def bat_idle(): return loop(8, 60, lambda f, i: dict(a=_flap(f), z=15 - 2.0 * S(f - 0.7)))
def bat_walk(): return loop(8, 50, lambda f, i: dict(a=_flap(f), z=15 - 2.2 * S(f - 0.7), pitch=0.28, ear=1.0))
def bat_attack():
    return seq((dict(a=0.3, z=15), {}, 70), (dict(a=0.95, z=21, y=-3, pitch=-0.35), {}, 80), (dict(a=1.10, z=23, y=-4, pitch=-0.45, jaw=1), {}, 220),
               (dict(a=0.55, z=15, y=4, pitch=0.75, fold=0.8, ear=2.5), {}, 50), (dict(a=0.40, z=8, y=12, pitch=0.35, fold=0.6), {}, 60, "slam"),
               (dict(a=-0.55, z=7, y=17, pitch=-0.10, fold=0.0, ear=0.5), {"land": 0}, 100), (dict(a=0.8, z=11, y=17, pitch=-0.35, jaw=0), {"land": 1}, 80), (dict(a=-0.4, z=15, y=14, pitch=-0.1), {"land": 2}, 80), (dict(a=0.6, z=15, y=8, pitch=0, ear=0), {}, 80))

# ---------------------------------------------------------------- 蜂
def wasp(p, g):
    sc = Scene(); G = p.get
    sc.mat("yel", "#ffc93c", k=1.05); sc.mat("blk", "#3d2c40", k=1.1); sc.mat("eye", "#d8344a", k=1.2); sc.mat("wing", "#dff2ff", ramp_=[hex2rgb(c) for c in ("#7fa8d8", "#a9cdee", "#cfe6fa", "#eaf6ff", "#ffffff", "#ffffff")]); sc.mat("sting", "#f3ead8")
    y, z, pit, cu, fl = G("y", 0), G("z", 14), G("pitch", 0), G("curl", 0.35), G("fl", 0)
    with sc.at(rx(-pit), v3(0, y, z)):
        sc.group(line=0.9, tone=0, k=0.8)
        sc.ell((0, 5.6, 0.6), (4.6, 3.5, 4.0), "yel")
        for sd in (1, -1):
            sc.group(line=0.7, tone=0); sc.ell((sd * 3.6, 6.4, 1.6), (1.9, 2.2, 3.0), "eye")
            sc.group(line=0.7, tone=0); sc.curve([(sd * 1.2, 7.6, 3.4), (sd * 2.8, 9.8, 6.0), (sd * 4.2, 12.4, 5.4)], [0.65, 0.55, 0.5], "blk")
            sc.group(line=0.6, tone=0); sc.limb((sd * 1.0, 8.4, -1.6), (sd * 0.4, 10.0, -2.8), 0.7, 0.4, "blk")
            for k, yy in enumerate((3.0, 0.8, -1.2)):
                sc.group(line=0.6, tone=0); sc.curve([(sd * 2.2, yy, -2.0), (sd * 4.4, yy + 0.6, -4.2), (sd * 3.8, yy - 1.4 - k * 0.6, -7.6)], [0.6, 0.55, 0.4], "blk")
        sc.group(line=0.9, tone=0, k=0.8); sc.ell((0, 0.8, 0.6), (3.8, 3.8, 3.7), "blk")
        # 腹：しま。curl で前へ丸める
        q, d = v3(0, -2.6, 0.2), v3(0, -1, 0.05)
        for i in range(5):
            r = (2.6, 3.9, 4.2, 3.4, 2.0)[i]
            sc.group(line=0.7, tone=1); sc.ell(q, (r, r * 0.82, r), "yel" if i % 2 == 0 else "blk", R=rx(cu * i))
            d = rx(cu) @ d; q = q + d * 3.1
        sc.group(line=0.7, tone=0); sc.limb(q - d * 0.6, q + d * (3.6 + G("sting", 0)), 1.1, 0.25, "sting")
        # 羽：速いので、上と下の2つの形を交互に見せる
        for sd in (1, -1):
            for k, (L, bk, w) in enumerate(((15.0, -3.6, 3.4), (10.0, -7.0, 2.6))):
                an = (0.85 if fl == 0 else -0.05) - 0.15 * k
                e = v3(sd * (1.8 + L * C(an)), 1.0 + bk, 3.8 + L * S(an)); r0 = v3(sd * 1.6, 1.2 - k * 1.4, 3.6)
                m = (r0 + e) / 2; ax = (e - r0) / np.linalg.norm(e - r0)
                n = v3(0, 0.25, 1) - ax * (ax @ v3(0, 0.25, 1)); n /= np.linalg.norm(n); s = np.cross(n, ax)
                sc.group(line=0.8, tone=2); sc.ell(m, (L * 0.56, w, 0.5), "wing", R=np.stack([ax, s, n], 1))
    _fx(sc, g, p)
    return sc
def wasp_idle(): return loop(6, 45, lambda f, i: dict(fl=i % 2, z=14 + 1.4 * S(f), curl=0.35 + 0.06 * S(f)))
def wasp_walk(): return loop(6, 40, lambda f, i: dict(fl=i % 2, z=14 + 1.2 * S(f), pitch=0.30, curl=0.22))
def wasp_attack():
    return seq((dict(fl=0, z=14), {}, 60), (dict(fl=1, z=19, y=-4, pitch=-0.5, curl=0.55), {}, 60), (dict(fl=0, z=20, y=-5, pitch=-0.75, curl=0.62, sting=1), {}, 70), (dict(fl=1), {}, 60), (dict(fl=0, z=20.6), {}, 60), (dict(fl=1, z=20), {}, 60),
               (dict(fl=0, z=13, y=6, pitch=-0.95, curl=0.60, sting=3), {}, 40), (dict(fl=1, z=9, y=13, pitch=-1.0, curl=0.56, sting=4), {"land": 0}, 110, "slam"), (dict(fl=0, z=10), {"land": 1}, 60), (dict(fl=1, z=13, y=10, pitch=-0.4, curl=0.4, sting=0), {"land": 2}, 70), (dict(fl=0, z=15, y=5, pitch=0), {}, 70))

# ---------------------------------------------------------------- 四つ足（イノシシ・岩ヤギ）
def legs4(sc, sho, hip, wide, p, up, low, r=(2.4, 1.6), hoof="hoof", reach=5.6):
    G = p.get; ph = G("ph")
    for sd in (1, -1):
        for fr in (0, 1):
            root = (sho if fr else hip) + v3(sd * wide, 0, -1.0)
            if ph is not None:
                a = ph * TAU + (0.5 if sd > 0 else 0.0) + (math.pi * 0.9 if fr else 0)
                foot = v3(root[0], root[1] + reach * C(a), max(0, -S(a)) * 4.0 + 1.0)
            else:
                q = G("legs", {}).get((fr, sd), (0, 0)); foot = v3(root[0] + sd * 0.4, root[1] + q[0], 1.0 + q[1])
            kn = (root + foot) / 2 + v3(0, 1.2 if fr else -1.5, 0.4)
            sc.group(line=1.0, tone=0, k=0.8); sc.limb(root, kn, r[0], r[1], up); sc.limb(kn, foot, r[1], r[1] * 0.78, low)
            sc.group(line=0.6, tone=0); sc.ell(foot + v3(0, 0.6, -0.1), (r[1] * 0.95, r[1] * 1.25, 1.1), hoof)
L4 = lambda a, b, c, d: {(1, 1): a, (1, -1): b, (0, 1): c, (0, -1): d}

def boar(p, g):
    sc = Scene(); G = p.get
    sc.mat("fur", "#9a6a48", k=1.15, hair=True); sc.mat("mane", "#4b3140", k=1.1, hair=True); sc.mat("snout", "#e29a86"); sc.mat("tusk", "#fff4d8"); sc.mat("hoof", "#3a2a34"); sc.mat("belly", "#c49468", hair=True)
    y, up, pit, low = G("y", 0), G("up", 0), G("pitch", 0), G("low", 0)
    sc.T = v3(0, y, up); R = rx(-pit); c = v3(0, 0, 10.4 - low)
    T = lambda q: c + R @ v3(*q)
    sho, hip = T((0, 5.0, 0)), T((0, -8.0, -0.8))
    legs4(sc, sho, hip, 4.0, p, "fur", "mane", r=(2.8, 1.7))
    sc.group(line=1.3, tone=0, k=3.6)
    sc.ell(hip + v3(0, 0, 0.6), (6.2, 6.4, 6.0), "fur"); sc.ell(T((0, -1.4, 1.4)), (6.8, 7.6, 6.6), "fur"); sc.ell(sho + R @ v3(0, 0.4, 2.8), (7.4, 6.8, 7.8), "fur")
    sc.ell(T((0, -1, -6.6)), (6, 13, 4.0), "belly", op=2)
    # たてがみ：背にそって立つ
    st = G("bris", 0.0)
    for i in range(7):
        t = i / 6; yy = 8.6 - 17.0 * t; zz = 10.6 - 5.4 * t * t - 0.4
        lock(sc, T((0, yy + 1.2, zz - 3.0)), T((0.5 * S(i * 2), yy - 2.6, zz + 1.6 + st * 2 + 0.6 * (i % 2))), 2.5 - 0.7 * t, "mane", (0, 0, 0.8), r1=0.5, line=0.7)
    hc = sho + R @ v3(0, 7.6, 0.6 + G("hz", 0))
    with sc.at(rx(G("hp", 0.10)), hc):
        sc.group(line=1.1, tone=0, k=2.4)
        sc.ell((0, 0, 0), (5.6, 5.4, 5.4), "fur"); sc.limb((0, 2.0, -1.2), (0, 7.8, -2.6), 4.0, 2.8, "fur")
        sc.group(line=0.7, tone=0); sc.ell((0, 9.8, -2.6), (3.0, 1.5, 2.6), "snout")
        decal(sc, (0, 11.2, -2.6), (0, 1, 0), ["K.K", "K.K"], {"K": "#7a3a40"}, ["K", "K"])
        for sd in (1, -1):
            sc.group(line=0.7, tone=0); sc.curve([(sd * 2.8, 6.8, -4.4), (sd * 5.6, 8.6, -4.4), (sd * 6.4, 9.6, -0.4), (sd * 5.0, 9.8, 2.8)], [1.3, 1.35, 1.0, 0.3], "tusk")
            sc.group(line=0.8, tone=0); sc.tri((sd * 2.4, -0.4, 4.2), (sd * 5.4, -1.0, 2.4), (sd * 6.6, 0.4 - G("ear", 0) * 2, 8.0 - G("ear", 0) * 2), "mane", th=0.8)
        eyes(sc, 3.8, 4.4, 1.2, ["K..", "YKK", ".Y."], {"Y": "#ff7a3c", "K": "#2a1420"}, ["KK", "Y."], spread=0.7)
        if G("puff"):
            sc.mat("puff", "#f4efe6")
            for sd in (1, -1): sc.group(line=0.8, tone=1); sc.ell((sd * (3.0 + 2.6 * G("puff")), 11.0 + 2.4 * G("puff"), -3.6), 2.6 - 0.6 * G("puff"), "puff")
    q = hip + v3(0, -5.8, 2.0); w = S(G("tw", 0))
    sc.group(line=0.7, tone=0); sc.curve([q, q + v3(w * 0.8, -2.4, 1.6), q + v3(w * 2.0, -3.4, 0.4), q + v3(w * 1.2, -4.8, 1.8)], [0.8, 0.7, 0.7, 0.6], "fur"); sc.ell(q + v3(w * 1.2, -5.2, 2.2), 1.4, "mane")
    _fx(sc, g, p, 8.0, -6.0)
    return sc
def boar_idle(): return loop(6, 140, lambda f, i: dict(hz=0.5 * S(f), low=0.3 * S(f), tw=f, hp=0.12 + 0.05 * S(f - 0.6)))
def boar_walk(): return loop(8, 80, lambda f, i: dict(ph=i / 8, up=0.5 + 0.5 * S(2 * f), hz=0.7 * S(2 * f - 0.8), pitch=0.04 * C(f), tw=f))
def boar_attack():
    st = dict(low=1.8, hz=-3.2, hp=-0.16, ear=1, bris=1)
    run = lambda i, yy: dict(ph=i / 4, legs=None, y=yy, up=1.4 + 1.2 * S(i / 4 * TAU), pitch=0.10 * C(i / 4 * TAU))
    return seq((dict(legs=L4((0, 0), (0, 0), (0, 0), (0, 0))), {}, 90),
               ({**st, "legs": L4((3, 3.0), (0, 0), (0, 0), (0, 0)), "y": -1, "puff": 0}, {}, 90), (dict(legs=L4((-4, 0.2), (0, 0), (0, 0), (0, 0)), puff=1), {"land": 0}, 100),
               (dict(legs=L4((3, 3.0), (0, 0), (0, 0), (0, 0)), puff=0, y=-2), {"land": 1}, 90), (dict(legs=L4((-4, 0.2), (0, 0), (0, 0), (0, 0)), puff=1, low=2.8, y=-3), {"land": 0}, 160),
               ({**run(0, 3), "puff": 0, "low": 0.6}, {"land": 0}, 45), (run(1, 8), {"land": 1}, 45), (run(2, 13), {"land": 2}, 45, "slam"), (run(3, 18), {"land": 1}, 45),
               (dict(ph=None, legs=L4((4, 0), (3.4, 0), (4, 0), (3, 0)), y=21, up=0, pitch=-0.12, hp=0.34, hz=1.0, low=1.0), {"land": 0}, 120), (dict(y=22, pitch=-0.04, hp=0.2, low=0.4), {"land": 1}, 110), (dict(ear=0, bris=0, hp=0.1, hz=0, pitch=0, legs=L4((0, 0),) * 1 if 0 else L4((0, 0), (0, 0), (0, 0), (0, 0))), {"land": 2}, 120))

def goat(p, g):
    sc = Scene(); G = p.get
    sc.mat("wool", "#f0ead8", ramp_=[hex2rgb(c) for c in ("#6b5f78", "#a2968f", "#cfc4b0", "#f0ead8", "#fbf8ec", "#ffffff")], hair=True); sc.mat("skin", "#8d8296"); sc.mat("horn", "#a67c52", k=1.1); sc.mat("horn2", "#6e4d3c"); sc.mat("hoof", "#4a3c48")
    y, up, pit, low = G("y", 0), G("up", 0), G("pitch", 0), G("low", 0)
    sc.T = v3(0, y, up); R = rx(pit); c = v3(0, -5.0, 12.0 - low); c0 = v3(0, 5.0, 0)
    T = lambda q: c + R @ (v3(*q) + c0)
    sho, hip = T((0, 4.8, 0.6)), T((0, -5.4, 0))
    legs4(sc, sho, hip, 2.9, p, "wool", "skin", r=(2.3, 1.35))
    sc.group(line=1.3, tone=0, k=2.8)
    sc.ell(hip, (5.0, 5.0, 5.0), "wool"); sc.ell(T((0, 0, 0.6)), (5.2, 7.0, 5.2), "wool"); sc.ell(sho + v3(0, 0, 0.8), (5.2, 4.8, 5.8), "wool")
    f = G("f", 0)
    for sd in (1, -1):         # 長い毛：すそで房になる
        for i in range(5):
            t = i / 4; q = T((sd * 4.4, 5.6 - 11.4 * t, -1.0))
            lock(sc, q + v3(0, 0, 1.6), q + v3(sd * 0.8, -1.0 + 0.5 * S(f + i), -6.4 + (i % 2) * 1.2), 2.4, "wool", (sd * 0.6, 0, 0), r1=0.6, line=0.7, tone=2)
    nk = sho + R @ v3(0, 4.0, 5.2)
    hc = nk + R @ v3(0, 2.4 + G("reach", 0), 3.4 + G("hz", 0))
    sc.group(line=1.0, tone=0, k=1.6); sc.limb(sho + v3(0, 1.0, 2.0), hc, 4.4, 3.4, "wool")
    with sc.at(rx(G("hp", 0.0)), hc):
        sc.group(line=1.0, tone=0, k=1.4)
        sc.ell((0, 0, 0.4), (3.9, 3.8, 3.8), "wool"); sc.limb((0, 2.2, -0.8), (0, 6.6, -2.2), 2.6, 1.9, "skin")
        for sd in (1, -1):       # うしろへ大きく巻いた角
            sc.group(line=0.9, tone=0, k=0.4)
            A = []
            for i in range(9):
                t = i / 8; an = 0.9 + t * 4.3; rr = 6.0 - 2.4 * t
                A.append(v3(sd * (2.4 + 5.0 * t), -3.8 + rr * C(an) * 1.0, 2.6 + rr * S(an)))
            for i in range(8): sc.limb(A[i], A[i + 1], 2.5 - 2.0 * i / 8, 2.5 - 2.0 * (i + 1) / 8, "horn" if i % 2 == 0 else "horn2")
            sc.group(line=0.7, tone=0); sc.limb((sd * 3.6, 0, -0.4), (sd * 6.8, -0.4, -1.6), 1.2, 0.5, "skin")
        lock(sc, (0, 5.0, -3.4), (0, 4.4 + G("bd", 0), -8.8), 1.7, "wool", (0, 0.4, 0), r1=0.4)
        eyes(sc, 2.8, 3.4, 0.2, ["YKY", "YYY"], {"Y": "#ffd23c", "K": "#2a1420"}, ["KY"], spread=0.8)
        decal(sc, (0, 8.4, -2.0), (0, 1, 0), ["K.K"], {"K": "#3a2a38"}, ["K"])
    q = hip + v3(0, -4.4, 2.4); sc.group(line=0.8, tone=0); sc.limb(q, q + v3(0, -2.6, 2.6 + S(f)), 1.7, 0.5, "wool")
    _fx(sc, g, p, 7.0, G("ly", 0))
    return sc
def goat_idle(): return loop(6, 150, lambda f, i: dict(f=f, hz=0.5 * S(f), hp=0.05 * S(f - 0.6), bd=0.5 * S(f - 1)))
def goat_walk(): return loop(8, 75, lambda f, i: dict(f=f, ph=i / 8, up=0.6 + 0.8 * S(2 * f), hz=0.8 * S(2 * f - 0.8), bd=-0.8))
def goat_attack():
    Z = L4((0, 0), (0, 0), (0, 0), (0, 0))
    return seq((dict(legs=Z, f=0), {}, 90), (dict(low=1.4, hz=-2, hp=-0.2, f=1), {}, 90),
               (dict(low=-0.4, pitch=0.70, hz=0, hp=0.0, legs=L4((2.4, 9), (1.4, 7), (0, 0), (-0.6, 0)), f=2, bd=1.0), {}, 90), (dict(pitch=0.86, legs=L4((1.0, 11.5), (2.6, 8.6), (0, 0), (-0.6, 0)), hp=-0.35, f=3), {}, 250),
               (dict(pitch=0.10, low=0.6, y=7, hz=-3, hp=-0.75, reach=1.5, legs=L4((5, 2), (4, 3), (-3, 0), (-4, 0)), f=4, bd=-1), {}, 45),
               (dict(pitch=-0.08, low=2.4, y=13, hz=-6.0, hp=-0.95, reach=2.4, legs=L4((3.6, 0), (2.6, 0), (-3, 0), (-4, 0.6)), f=4.6), {"land": 0}, 130, "slam"), (dict(low=1.8, hz=-5, hp=-0.75), {"land": 1}, 90), (dict(low=0.8, y=11, pitch=0, hz=-2, hp=-0.3, reach=0.6, legs=L4((1, 0), (0.6, 0), (-1, 0), (-1, 0))), {"land": 2}, 150), (dict(y=5, low=0, hz=0, hp=0, reach=0, bd=0, legs=Z), {}, 110))

# ---------------------------------------------------------------- 甲虫
def beetle(p, g):
    sc = Scene(); G = p.get
    sc.mat("shell", "#2f9a94", k=1.35); sc.mat("rim", "#e9b44a"); sc.mat("body", "#3d2f4e", k=1.1); sc.mat("horn", "#d99a48", k=1.2); sc.mat("shine", "#d8fff2", flat=True)
    y, z, pit, f = G("y", 0), G("z", 0), G("pitch", 0), G("f", 0); mv = G("mv", 0)
    sc.T = v3(0, y, z)
    with sc.at(rx(pit), (0, 0, 5.0)):
        for sd in (1, -1):
            for k in range(3):
                a = f + k * 2.1 + (math.pi if sd > 0 else 0)
                r0 = v3(sd * 5.4, 5.0 - k * 5.4, -1.0); ft = v3(sd * (12.4 - abs(k - 1) * 0.6), 7.6 - k * 7.0 + mv * 2.6 * C(a), -4.2 + mv * max(0, -S(a)) * 2.6 - pit * 0)
                sc.group(line=0.8, tone=0); sc.curve([r0, (r0 + ft) / 2 + v3(sd * 1.0, 0, 4.0), ft], [1.5, 1.2, 0.6], "body")
        sc.group(line=1.0, tone=0, k=1.0); sc.ell((0, 0, 0), (8.6, 10.4, 3.4), "body"); sc.ell((0, 10.4, 0.2), (5.6, 4.6, 3.6), "body")
        # 殻：2枚のつやのあるドーム
        o = G("open", 0)
        for sd in (1, -1):
            with sc.at(rz(-sd * o * 0.6) @ ry(sd * o * 0.5), (0, 6.0 if o else 0, 0)):
                sc.group(line=0.9, tone=0); yy = -7.6 if o else -1.6
                sc.ell((sd * 0.5, yy, 0.6), (9.4, 11.4, 9.2), "shell"); sc.cut((-sd, 0, 0), (0, 0, 0)); sc.cut((0, 0, -1), (0, 0, 0.4))
                sc.bell((sd * 0.5, yy, 0), (sd * 0.5, yy, 1.6), 16, 16, "rim", op=2)
                sc.ell((sd * 5.0, yy + 1.0, 8.0), (1.5, 4.2, 2.2), "shine", op=2)
        sc.group(line=0.9, tone=0); sc.ell((0, 8.2, 1.4), (6.8, 3.8, 5.2), "shell"); sc.cut((0, 0, -1), (0, 0, 0.2))
        with sc.at(rx(G("hp", 0)), (0, 11.0, 1.0)):
            sc.group(line=0.9, tone=0, k=0.8)
            sc.curve([(0, 1.6, 0.6), (0, 6.2, 2.6), (0, 9.6, 7.0), (0, 10.4, 12.6)], [2.8, 2.3, 1.8, 1.3], "horn", k=0.6)
            for sd in (1, -1): sc.limb((0, 10.3, 12.0), (sd * 3.6, 10.8, 16.2), 1.3, 0.4, "horn")
            sc.group(line=0.7, tone=0); sc.limb((0, 1.2, 3.2), (0, 3.0, 7.4), 1.3, 0.4, "horn")
            eyes(sc, 3.6, 3.4, 0.8, ["OO", "OO"], {"O": "#ffb43c"}, ["O", "O"], spread=0.8)
    _fx(sc, g, p, 9.0)
    return sc
def beetle_idle(): return loop(6, 140, lambda f, i: dict(f=f, hp=0.06 * S(f), mv=0.0))
def beetle_walk(): return loop(8, 75, lambda f, i: dict(f=f, mv=1.0, z=0.4 + 0.4 * S(2 * f), hp=0.05 * S(2 * f)))
def beetle_attack():
    return seq((dict(f=0), {}, 80), (dict(y=-2, hp=-0.32, pitch=-0.10, z=-0.4), {}, 90), (dict(y=-3, hp=-0.42, pitch=-0.14), {}, 240), (dict(f=1.5, mv=1, y=4, hp=-0.34, pitch=-0.08, z=0.4), {"land": 0}, 45), (dict(f=3.0, y=10), {"land": 1}, 45),
               (dict(f=4.0, mv=0, y=14, hp=0.75, pitch=0.24, z=1.4), {"land": 0}, 110, "slam"), (dict(hp=0.62, pitch=0.18), {"land": 1}, 180), (dict(hp=0.2, pitch=0.02, z=0, y=12), {"land": 2}, 100), (dict(hp=0, pitch=0, y=6), {}, 100))

# ---------------------------------------------------------------- 擬態箱（と、宝箱の王の形）
def chest(sc, p, o):
    """宝箱：ふたが上あごになる。o は色と大きさ。big は、大きな点の絵（ぬし）用に、歯と金具を少なく太くする。"""
    G = p.get; s = o.get("s", 1.0); big = o.get("big", False); bw, tw = (1.7, 1.75) if big else (1.3, 1.35)
    W, D, H, LR = 10.4 * s, 7.0 * s, 8.0 * s, 7.0 * s
    op_, sq = G("open", 0.25), G("sq", 0.0)
    H *= 1 - sq * 0.3
    with sc.at(rx(-G("pitch", 0)), (0, 0, 0)):
        sc.group(line=1.1, tone=0)
        sc.box((0, 0, H / 2), (W, D, H / 2), "wood", r=0.8 * s)
        for x in (-W * 0.72, W * 0.72): sc.box((x, 0, H / 2), (bw * s, D + 2, H), "gold", op=2)
        sc.box((0, 0, 0.6 * s), (W + 2, D + 2, 1.3 * s), "gold", op=2)
        sc.box((0, 0, H), (W + 2, D + 2, 1.2 * s), "gold", op=2)
        sc.box((0, 0, H + 0.2 * s), (W - 1.8 * s, D - 1.6 * s, 0.9 * s), "void", op=2)
        with sc.at(rx(op_), (0, -D, H + 0.3)):
            sc.group(line=1.1, tone=0)
            sc.limb((-W - 4 * s, D, 0.6), (W + 4 * s, D, 0.6), LR, LR, "wood"); sc.cut((0, 0, -1), (0, 0, 0)); sc.cut((1, 0, 0), (W, 0, 0)); sc.cut((-1, 0, 0), (-W, 0, 0))
            for x in (-W * 0.72, W * 0.72): sc.box((x, D, 4), (bw * s, D + 9, 9 * s), "gold", op=2)
            sc.box((0, D, 0.7 * s), (W + 2, D + 2, 1.2 * s), "gold", op=2)
            sc.box((0, D, 0), (W - 1.8 * s, D - 1.6 * s, 0.6), "void", op=2)
            if op_ > 0.1:
                n = 4 if big else 6
                for i in range(n):
                    x = (i + 0.5) / n * 2 - 1
                    sc.group(line=0.6, tone=1); sc.limb((x * W * 0.88, 2 * D - 0.8 * s, 0), (x * W * 0.88, 2 * D - 0.6 * s, -(3.2 + (i % 2) * 1.2) * s), tw * s, 0.25, "tooth")
                for sd in (1, -1):
                    for k in ((0.7,) if big else (0.55, 0.85)): sc.group(line=0.6, tone=1); sc.limb((sd * (W - 0.8 * s), 2 * D * k, 0), (sd * (W - 0.8 * s), 2 * D * k, -2.8 * s), 1.2 * s, 0.25, "tooth")
            if o.get("crown"): o["crown"](sc, D, LR)
        if op_ > 0.1:
            for i in range(3 if big else 5):
                x = (i + 0.5) / (3 if big else 5) * 2 - 1
                sc.group(line=0.6, tone=1); sc.limb((x * W * 0.84, D - 0.9 * s, H), (x * W * 0.84, D - 0.7 * s, H + (2.8 + (i % 2) * 1.0) * s), (1.7 if big else 1.3) * s, 0.25, "tooth")
            t, f = G("tongue", 0.0), G("f", 0)
            if t > 0:
                q = [v3(0, -D * 0.2, H + 0.6), v3(0, D * 0.8, H + 1.8 * s), v3(S(f) * 2.0 * s, D + 4.0 * t * s, H - 0.6 * s), v3(S(f + 0.8) * 3.0 * s, D + 6.0 * t * s, H - 5.0 * t * s), v3(S(f + 1.6) * 3.6 * s, D + 8.6 * t * s, H - 6.4 * t * s)]
                sc.group(line=0.9, tone=0, k=0.8); sc.curve(q, [2.4 * s, 2.6 * s, 2.6 * s, 2.2 * s, 1.2 * s], "tongue", k=0.8)
            eyes(sc, W * 0.42, -D * 0.1, H + 4.6 * s, o.get("eye", ["Y..", "YYY", ".YY"]), {"Y": o.get("eyec", "#ffd23c"), "K": "#2a1420"}, ["YY", ".Y"], lim=30, spread=0.15, lo=0.3)
        else:
            sc.group(line=0.7, tone=0); sc.box((0, D + 0.4, H - 0.6 * s), (1.9 * s, 0.9 * s, 2.3 * s), "gold", r=0.4); decal(sc, (0, D + 1.6, H - 0.8 * s), (0, 1, 0), ["K", "K"], {"K": "#3a2230"})

def mimic(p, g):
    sc = Scene(); G = p.get
    sc.mat("wood", "#a4653c", k=1.05); sc.mat("gold", "#aeb4c6", k=1.1); sc.mat("tooth", "#fff6e0"); sc.mat("void", "#3a1830", flat=True); sc.mat("tongue", "#e8607a", k=1.1); sc.mat("foot", "#6b3f34")
    up = G("up", 0)
    for sd in (1, -1):
        for fr in (1, -1):
            k = G("kick", 0) * fr
            sc.group(line=0.8, tone=0, k=0.5); sc.limb((sd * 7.4, fr * 4.4 + G("y", 0), 3.4 + up), (sd * 8.0, fr * 5.0 + k + G("y", 0), 1.2 + up * G("tuck", 0.8)), 1.9, 1.8, "foot"); sc.ell((sd * 8.2, fr * 5.0 + k + 0.9 + G("y", 0), 1.0 + up * G("tuck", 0.8)), (1.9, 2.5, 1.1), "foot")
    sc.T = v3(0, G("y", 0), 2.6 + up)
    chest(sc, p, {})
    sc.T = v3(0, 0, 0)
    _fx(sc, g, p, 9.0)
    return sc
def mimic_idle(): return loop(8, 110, lambda f, i: dict(f=f, open=0.34 + 0.10 * S(f), tongue=0.9 + 0.1 * S(f), sq=0.15 * S(f)))
def mimic_walk():
    return seq((dict(open=0.15, tongue=0.7, sq=0.5, f=0), {}, 70), (dict(open=0.55, sq=-0.3, up=4, f=1, pitch=0.12, kick=-1), {}, 60), (dict(open=0.70, up=7, sq=-0.1, f=2, pitch=0.04), {}, 70), (dict(open=0.45, up=4, f=3, pitch=-0.06, kick=1), {}, 50), (dict(open=0.05, up=0, sq=0.7, f=4, pitch=0, kick=0), {"land": 0}, 80), (dict(open=0.30, sq=0.1, f=5), {"land": 1}, 80))
def mimic_attack():
    return seq((dict(open=0.35, tongue=0.9, f=0), {}, 80), (dict(open=0.0, tongue=0, sq=0.6, y=-2), {}, 90), (dict(sq=0.8, y=-3), {}, 200), (dict(open=1.25, sq=-0.4, up=6, y=3, pitch=0.10, tongue=1.3, f=1, kick=-1), {}, 60), (dict(open=1.45, up=9, y=8, pitch=0.22, tongue=1.4, f=2), {}, 90),
               (dict(open=0.12, up=0, y=13, sq=0.5, pitch=0.10, tongue=0.5, kick=0), {"land": 0}, 40, "slam"), (dict(open=0.0, sq=0.7, tongue=0, pitch=0.0), {"land": 0}, 130), (dict(open=0.45, sq=-0.1, tongue=0.9, f=3), {"land": 1}, 90), (dict(open=0.2, sq=0.2), {"land": 2}, 90), (dict(open=0.35, sq=0, y=7), {}, 110))

# ---------------------------------------------------------------- 石まなこ
def bigeye(sc, c, n, r, iris="#e2453c", lid=0.0, look=(0, 0), size=0.50, white="#fbf3e4", vein=False):
    """大きな目玉。lid は まぶたの閉じぐあい（0〜1）。"""
    n = v3(*n); n /= np.linalg.norm(n); c = v3(*c)
    s = np.cross(v3(0, 0, 1), n); s /= np.linalg.norm(s); u = np.cross(n, s)
    sc.mat("ew", white, k=0.8); sc.mat("ei", iris, k=1.1); sc.mat("ek", "#22101c", flat=True); sc.mat("eg", "#ffffff", glow=True)
    d = n + s * look[0] + u * look[1]; d /= np.linalg.norm(d)
    sc.group(line=0.8, tone=0); sc.ell(c, r, "ew")
    sc.ell(c + d * r, r * size * 1.12, "ek", op=2); sc.ell(c + d * r, r * size, "ei", op=2)
    sc.ell(c + d * r, (r * size * 0.32, r * size * 0.32, r * size * 0.80) if abs(n[1]) > 0.5 else r * size * 0.45, "ek", op=2)
    return s, u
def gazer(p, g):
    sc = Scene(); G = p.get
    sc.mat("stone", "#9aa0b2", k=1.25); sc.mat("stone2", "#7f8499", k=1.2); sc.mat("moss", "#6fae4a", k=1.1); sc.mat("crack", "#ffb03a", glow=True)
    y, z, lean, side = G("y", 0), G("z", 0), G("lean", 0), G("side", 0)
    for sd, k in ((1, "rf"), (-1, "lf")):
        q = G(k, (0, 0)); rockpiece(sc, (sd * 5.0, q[0] + y, 2.6 + q[1]), (4.0, 4.8, 3.6), "stone2", 11 + sd, cuts=7)
    with sc.at(rx(-lean) @ ry(side), v3(0, y, 4.0 + z)):
        rockpiece(sc, (0, 0, 9.4), (11.0, 9.6, 12.4), "stone", 4, cuts=10, lo=0.74, hi=0.88, line=1.4)
        sc.cut((0, 1, 0.1), (0, 7.4, 9))
        sc.ell((0, -4.0, 19.6), (9, 8, 4.6), "moss", op=2)
        for x, yy, zz in ((3, -9, 12), (-2.4, -9.4, 8), (1.2, -9.4, 15)): sc.box((x, yy, zz), (0.7, 2.6, 2.6), "crack", op=2, R=ry(x * 0.4))
        for sd in (1, -1): lock(sc, (sd * 3.4, -2, 18), (sd * 5.4, -4.4, 23.4), 1.8, "moss", (0, 0, 0.6))
        lid = G("lid", 0.0); e = v3(0, 5.6, 10.6)
        bigeye(sc, e, (0, 1, 0.34), 6.8, look=G("look", (0, 0)), size=0.56 * G("iris", 1.0))
        # 重い石の まぶた
        with sc.at(rx(0.70 - 1.55 * lid), e):
            sc.group(line=0.9, tone=0); sc.ell((0, 0, 0), (7.4, 7.4, 7.4), "stone2"); sc.cut((0, 0.0, -1), (0, 0, 2.2))
        with sc.at(rx(-0.30 + 0.55 * lid), e):
            sc.group(line=0.9, tone=0); sc.ell((0, 0, 0), (7.2, 7.2, 7.2), "stone2"); sc.cut((0, 0.0, 1), (0, 0, -3.2))
    B = rx(-lean) @ ry(side)
    for sd, k in ((1, "rh"), (-1, "lh")):
        h = v3(*G(k, (12.6, 3.0, 5.4))) * v3(sd, 1, 1) + v3(0, y, z)
        a = v3(0, y, 4 + z) + B @ v3(sd * 10.0, 0, 13.0)
        m = (a + h) / 2 + v3(sd * 1.6, -1.0, 0)
        rockpiece(sc, a * 0.45 + m * 0.55, 3.5, "stone2", 21 + sd, cuts=6)
        rockpiece(sc, h, (4.6, 4.8, 4.6), "stone", 31 + sd, cuts=8, floor=None)
    _fx(sc, g, p, 11.0, G("ly", 0))
    return sc
def gazer_idle(): return loop(8, 140, lambda f, i: dict(z=0.5 * S(f), look=(0.35 * max(-1, min(1, 1.8 * S(f))), 0), lid=1.0 if i == 6 else 0.08, rh=(12.6, 3.0, 5.4 + 0.4 * C(f)), lh=(12.6, 3.0, 5.4 - 0.4 * C(f))))
def gazer_walk(): return loop(8, 110, lambda f, i: dict(z=0.7 * abs(S(f)), side=0.10 * S(f), lid=0.12, rf=(3.6 * C(f), 2.6 * max(0, -S(f))), lf=(-3.6 * C(f), 2.6 * max(0, S(f))), rh=(12.6, 3.0 - 2.6 * C(f), 5.6), lh=(12.6, 3.0 + 2.6 * C(f), 5.6)))
def gazer_attack():
    return seq((dict(lid=0.1), {}, 90), (dict(lid=1.0, lean=0.12, z=-1.6, rh=(11, 5, 4), lh=(11, 5, 4)), {}, 130), (dict(lid=0.0, iris=0.6, lean=-0.22, z=1.4, y=-2, rh=(9.6, -1, 30), lh=(9.6, -1, 30)), {}, 90), (dict(lean=-0.28, z=1.0, y=-3, rh=(9.4, -2.4, 31), lh=(9.4, -2.4, 31), iris=0.5), {}, 260),
               (dict(lean=0.20, y=3, rh=(8, 13, 20), lh=(8, 13, 20), iris=1.0), {}, 40), (dict(lean=0.24, y=4, z=-1.4, rh=(9, 15, 4), lh=(9, 15, 4), lid=0.25, look=(0, 0.35), ly=11), {"land": 0}, 140, "slam"), (dict(lean=0.28), {"land": 1}, 100), (dict(lean=0.24, lid=0.2), {"land": 2}, 200), (dict(lean=0.05, y=0, z=0, rh=(12.4, 5, 5), lh=(12.4, 5, 5), lid=0.1, ly=0), {}, 140))
