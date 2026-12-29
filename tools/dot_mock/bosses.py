"""ぬし（モック）。11体。人よりずっと大きく、遠くからも形だけで分かるように。
ムート＝苔のこけむした巨人と、切れた くさり／シルヴァ＝とぐろの大蛇／イグナ＝生きた溶岩／ローラン＝赤い房とマントの城主／
ドルガン＝結晶の生えた黒い巨人（丸まって転がる）／ヴァルガ＝炎のしっぽの大とかげ／メリッサ＝冠の女王蜂／ミダス＝金の宝箱の王／
ルクスとノクス＝太陽と三日月の仮面／クロノ＝金の輪をまとう石の番人／ブライト＝目をとじた白い顔と六枚の羽、うしろに大きな目。"""
import math, random
import numpy as np
from dotkit import *
from body import *
from parts import *
from anim import TAU, walk
from foes2 import knight, kn_idle, kn_walk
from foes3 import loop, seq, front, flat, chest, bigeye, legs4, L4, FL
import nature

S, C = math.sin, math.cos
def puff(sc, o, i, r0, s=1.0, col="#e9ddc0", n=11):
    sc.mat("dust", col)
    for k in range(n):
        a = k / n * TAU + 0.3; r = r0 + ([0.5, 4.5, 8.0, 10.0][i] + (k % 3)) * s; q = [2.6, 2.5, 1.7, 0.9][i] * s * (1 - (k % 2) * 0.25)
        sc.group(line=1.0, tone=1); sc.ell(v3(*o) + v3(S(a) * r, C(a) * r, q * 0.7 + i * s), q, "dust")
def M3(*q): return v3(*q)

# ---------------------------------------------------------------- 岩の巨人（ムート・ドルガン）
def titan(p, g, o):
    sc = Scene(); G = p.get
    sc.mat("rock", o["rock"], k=1.2); sc.mat("dark", o["dark"], k=1.15); sc.mat("top", o["top"], k=1.15); sc.mat("eye", o["eye"], glow=True); sc.mat("sock", "#2a2238", flat=True)
    sd0 = o["seed"]
    y, z, lean, side, twist = G("y", 0), G("z", 0), G("lean", 0.10), G("side", 0), G("twist", 0)
    ball = G("ball")
    if ball is not None:           # 丸まって転がる
        R = rx(-ball); c = v3(0, y, 20 + z)
        with sc.at(R, c):
            rockpiece(sc, (0, 0, 0), (19, 19, 19), "rock", sd0 + 2, cuts=14, lo=0.80, hi=0.93, line=1.4)
            for i in range(12):
                a, e = i * 2.4, math.asin(-0.9 + 1.8 * i / 11); d = v3(C(a) * C(e), S(a) * C(e), S(e))
                if i % 3 == 2: rockpiece(sc, d * 14, 7.4, "dark", sd0 + 20 + i, cuts=6)
                else: o["orn"](sc, d * 16.0, d, 0.9, i)
        if "land" in g: puff(sc, (0, y - 8, 0), g["land"], 12, 1.4, o.get("dust", "#e9ddc0"))
        return sc
    for sd, k in ((1, "rf"), (-1, "lf")):
        q = G(k, (0, 0)); f = v3(sd * 9.0, q[0] + y, q[1])
        rockpiece(sc, f + v3(0, 1.0, 4.0), (6.8, 8.0, 5.4), "dark", sd0 + 5 + sd, cuts=8, floor=0.2)
        rockpiece(sc, f * v3(0.86, 0.6, 1) + v3(0, 0, 10.5 + z * 0.5), (5.8, 5.8, 5.4), "rock", sd0 + 8 + sd, cuts=7)
    B = rz(twist) @ rx(-lean) @ ry(side); pel = v3(0, y, 14.0 + z)
    with sc.at(B, pel):
        rockpiece(sc, (0, 0, 4.0), (11.5, 9.6, 8.0), "dark", sd0 + 12, cuts=8)
        rockpiece(sc, (0, -1.5, 17.5), (18.0, 13.4, 14.4), "rock", sd0, cuts=11, lo=0.78, hi=0.92, line=1.5)
        sc.ell((0, -4.6, 31.5), (19, 14, 8.0), "top", op=2)
        if o.get("chest"): o["chest"](sc)
        for i, (px_, py_, pz_) in enumerate([(-9, -4, 28), (-3.4, -7, 30), (3.0, -4, 30.4), (9, -5, 28), (0, -11, 26), (-7, -11, 24), (7, -11, 24)]):
            d = v3(px_, py_ * 0.8, 20); d /= np.linalg.norm(d); o["orn"](sc, v3(px_, py_, pz_), d, 1.0, i)
        with sc.at(rx(G("nod", 0)) @ rz(G("look", 0)), (0, 9.6, 23.0 + G("hz", 0))):
            rockpiece(sc, (0, 1.0, 0), (8.6, 8.0, 7.4), "rock", sd0 + 31, cuts=8, lo=0.78, hi=0.92, line=1.3)
            sc.box((0, 9.0, 0.4), (7.0, 4.6, 2.5), "sock", op=2)
            e = G("eye", 1.0)
            for sd in (1, -1):
                if e > 0: sc.box((sd * 3.5, 8.6, 0.2), (2.0 if o.get("wide") else 1.6, 4.0, 2.0 * e), "eye", op=2)
            sc.group(line=0.8, tone=0); sc.ell((0, 5.0, 4.2 - G("brow", 0)), (8.2, 4.6, 2.2), "top" if o.get("mossbrow") else "dark")
            sc.group(line=0.9, tone=0); rockpiece(sc, (0, 4.6, -4.8 - G("jaw", 0)), (6.2, 4.8, 3.6), "dark", sd0 + 33, cuts=6, lo=0.8, hi=0.95, line=0.9)
    for sd, k in ((1, "rh"), (-1, "lh")):
        h = v3(*G(k, (20, 5, 9))) * v3(sd, 1, 1) + v3(0, y, 0)
        a = pel + B @ v3(sd * 17.0, -1.0, 25.0)
        d = h - a; L = np.linalg.norm(d); mid = (a + h) / 2 + v3(sd * 1.0, -0.6, 0.2) * max(0, 26 - L) * 0.42
        rockpiece(sc, a, (8.4, 8.0, 8.0), "rock", sd0 + 41 + sd, cuts=8, line=1.3)
        sc.ell(a + v3(0, -2, 6.4), (9, 9, 4.0), "top", op=2)
        rockpiece(sc, a * 0.42 + mid * 0.58, 5.4, "dark", sd0 + 44 + sd, cuts=7)
        sc.group(line=1.0, tone=0); sc.limb(a * 0.6 + mid * 0.4, mid * 0.5 + h * 0.5, 4.4, 4.6, "dark")
        rockpiece(sc, mid * 0.42 + h * 0.58, 6.8, "rock", sd0 + 47 + sd, cuts=7)
        rockpiece(sc, h, (8.2, 8.2, 7.8), "rock", sd0 + 50 + sd, cuts=9, line=1.3)
        if o.get("orn2"): o["orn2"](sc, mid, sd)
        if o.get("chain"):
            sc.mat("iron", "#5d6285", k=1.35)
            ax = (h - mid) / max(1e-6, np.linalg.norm(h - mid)); w = h - ax * 7.4
            sc.group(line=0.9, tone=0); sc.limb(w - ax * 2.0, w + ax * 2.0, 6.7, 6.7, "iron"); sc.cut(ax, w + ax * 1.9); sc.cut(-ax, w - ax * 1.9)
            q = w + v3(sd * 7.0, 3.4, -1.0); sw = G("cs", 0.0)
            for i in range(4 if sd > 0 else 3):       # 切れた くさり
                sc.group(line=0.8, tone=0); sc.ell(q, (1.6 if i % 2 else 2.6, 2.6 if i % 2 else 1.6, 3.1), "iron"); q = q + v3(sw * 1.4 * (i + 1) + sd * 0.6, 0.6, -4.2); q[2] = max(q[2], 1.6)
    if "land" in g: puff(sc, (0, G("ly", 0), 0), g["land"], 13, 1.5, o.get("dust", "#e9ddc0"))
    return sc

def orn_moss(sc, q, d, s, i):
    if i % 4 == 3:
        sc.mat("petal", "#ffe08a"); sc.group(line=0.6, tone=1); sc.ell(q + d * 2.4, 1.7 * s, "petal"); return
    for j in (-1, 0, 1): lock(sc, q - d * 1.0, q + d * (5.6 - abs(j) * 1.6) * s + v3(j * 2.6, 0, 0), 1.7 * s, "top", (0, 0, 0.5), r1=0.3, line=0.7)
def orn_crystal(sc, q, d, s, i):
    sc.mat("cry", "#a86cf0", k=1.35); sc.mat("cry2", "#e2c6ff", glow=True)
    for j, L in ((0, 11.0), (1, 6.5)):
        e = d + v3(0.35 * j * (1 if i % 2 else -1), 0.1 * j, 0); e = e / np.linalg.norm(e)
        sc.group(line=0.8, tone=0); sc.limb(q - e * 2, q + e * L * 0.62 * s, 2.6 * s * (1 - 0.3 * j), 2.0 * s * (1 - 0.3 * j), "cry"); sc.limb(q + e * L * 0.62 * s, q + e * L * s, 2.0 * s * (1 - 0.3 * j), 0.2, "cry")
        sc.limb(q + e * L * 0.2 * s + v3(1.6, 0.8, 0.8) * s, q + e * L * 0.7 * s + v3(1.3, 0.8, 0.8) * s, 0.8 * s, 0.4, "cry2", op=2)
def chest_crystal(sc):
    sc.mat("cry", "#a86cf0", k=1.35)
    for q, r in (((0, 12, 18), (2.2, 5, 5.2)), ((-4.6, 11, 14), (1.2, 5, 3.0)), ((4.8, 11, 15), (1.2, 5, 3.4))): sc.ell(q, r, "cry", op=2)
MU = dict(rock="#a3a7ae", dark="#858a96", top="#77b04c", eye="#ffe6a0", seed=3, orn=orn_moss, chain=True, mossbrow=True, wide=True)
DO = dict(rock="#6c6a86", dark="#4d4a68", top="#7d4fb8", eye="#ff5f7a", seed=17, orn=orn_crystal, chest=chest_crystal, dust="#b9a8d8")
def mute(p, g): return titan(p, g, MU)
def dorgan(p, g): return titan(p, g, DO)
def mute_free(p, g): return titan(p, g, {**MU, "chain": False})      # くさりが はずれたあと
def boulder(p, g):
    """巨人が投げる・転がす大岩。roll は転がった角度。"""
    sc = Scene(); sc.mat("rock", MU["rock"], k=1.2); sc.mat("dark", MU["dark"], k=1.15); sc.mat("top", MU["top"], k=1.15)
    with sc.at(rx(-p.get("roll", 0.0)), (0, 0, 12.5)):
        rockpiece(sc, (0, 0, 0), (13.5, 13.5, 13.5), "rock", 9, cuts=13, lo=0.80, hi=0.93, line=1.4)
        for i, (a, e) in enumerate(((0.4, 0.5), (2.6, -0.4), (4.4, 0.9), (5.4, -0.8))):
            d = v3(C(a) * C(e), S(a) * C(e), S(e)); sc.ell(d * 11.5, (5.0, 5.0, 5.0), "top" if i % 2 else "dark", op=2)
    return sc
def t_idle(eyes_=lambda i: 0.0 if i == 6 else 0.75):
    return loop(8, 170, lambda f, i: dict(z=0.9 * S(f), lean=0.10 + 0.02 * S(f - 0.5), hz=0.7 * S(f - 0.7), nod=0.05 * S(f - 1), rh=(20.5 + 0.4 * S(f), 5, 9 + 0.8 * S(f - 0.6)), lh=(20.5 + 0.4 * S(f), 5, 9 + 0.8 * S(f - 0.9)), eye=eyes_(i), cs=0.5 * S(f)))
def t_walk():
    return loop(8, 130, lambda f, i: dict(z=1.4 * abs(S(f)) - 0.4, side=0.09 * S(f), twist=-0.14 * C(f), lean=0.16, rf=(6 * C(f), 5.0 * max(0, -S(f))), lf=(-6 * C(f), 5.0 * max(0, S(f))), rh=(20, 6 - 6 * C(f), 9.6 + S(2 * f)), lh=(20, 6 + 6 * C(f), 9.6 + S(2 * f)), hz=0.8 * S(2 * f), eye=0.85, cs=C(f)))
def mute_idle(): return t_idle()
def mute_walk(): return t_walk()
def dorgan_idle(): return t_idle(lambda i: 1.0)
def dorgan_walk(): return t_walk()
def mute_attack():
    """両手を組んで、高くふりあげて、地面をたたく。"""
    U = lambda j: dict(lean=-0.24 - 0.02 * j, z=2.4 + 0.3 * j, y=-2, nod=0.30, rh=(6.4 + 0.5 * j, -2, 60 + j), lh=(6.4 + 0.5 * j, -2, 60 + j), eye=1, brow=0.8, jaw=1.6)
    return seq((dict(eye=0.8), {}, 120), (dict(lean=0.24, z=-3.6, nod=-0.1, rh=(11, 14, 6), lh=(11, 14, 6), brow=0.6), {}, 140), (dict(lean=-0.10, z=1.0, rh=(9, 10, 44), lh=(9, 10, 44)), {}, 80), (U(0), {}, 120), (U(1), {}, 140), (U(0), {}, 140), (U(2), {}, 120),
               (dict(lean=0.24, z=0, y=4, nod=0, rh=(6, 24, 42), lh=(6, 24, 42)), {}, 45),
               (dict(lean=0.52, z=-4.4, y=7, nod=0.10, rh=(7, 25, 6), lh=(7, 25, 6), jaw=2.4), {"land": 0}, 180, "slam"), (dict(z=-4.0, lean=0.50), {"land": 1}, 90), (dict(z=-3.6), {"land": 2}, 100), (dict(jaw=0.6), {"land": 3}, 220), (dict(lean=0.24, z=-1.5, y=4, rh=(14, 15, 8), lh=(14, 15, 8), jaw=0, brow=0), {}, 150))
for _f in (): pass
def dorgan_attack():
    """丸まって、転がる。"""
    out = [(dict(), {}, 110, None), (dict(lean=0.40, z=-5, rh=(13, 14, 10), lh=(13, 14, 10), nod=-0.3), {}, 110, None), (dict(ball=0.0, z=-1.5), {}, 90, None), (dict(ball=-0.35, y=-3, z=0), {"land": 1}, 120, None), (dict(ball=-0.55, y=-4, z=0), {"land": 2}, 240, None)]
    for i in range(8): out.append((dict(ball=0.2 + i * 0.95, y=1 + min(i, 5) * 5.0, z=[0, 2.0, 0.6, 0, 1.6, 0.4, 0, 0][i]), {"land": i % 3}, 50, "slam" if i == 4 else None))
    out += [(dict(ball=8.2, y=27), {"land": 0}, 110, None), (dict(lean=0.36, z=-5, y=22, rh=(18, 15, 6), lh=(18, 15, 6)), {}, 130, None), (dict(lean=0.18, z=-1, y=10, rh=(20, 8, 8), lh=(20, 8, 8)), {}, 140, None)]
    return out

# ---------------------------------------------------------------- シルヴァ（草原の大蛇）
def snake(p, g):
    sc = Scene(); G = p.get
    sc.mat("sc1", "#5fae4e", k=1.2); sc.mat("sc2", "#37803f", k=1.2); sc.mat("bel", "#f3e2a0"); sc.mat("dia", "#f0b93c"); sc.mat("mouth", "#c0405a"); sc.mat("fang", "#fff8e4"); sc.mat("leaf", "#a6d24a", k=1.1); sc.mat("flower", "#ff8fb0")
    f, sw = G("f", 0), G("sw", 0.0); y = G("y", 0)
    hd = v3(*G("head", (0, 12, 30))) + v3(0, y, 0)
    if G("slither") is not None:
        t0 = G("slither"); body = []
        for i in range(22):
            u = i / 21; q = v3(S(u * 9.5 - t0) * (4 + 7.5 * min(1, u * 2)), 8 - u * 50, 0); q[2] = 5.4 - 3.0 * u; body.append(q)
        neck = [body[0], body[0] + v3(0, 3, 7), hd + v3(0, -7, -4), hd]
    else:                      # とぐろ：2重
        body = []
        for i in range(30):
            u = i / 29; a = 0.6 + u * 9.6; r = 9.0 + 9.5 * min(1, u * 1.5) ; q = v3(S(a) * r, C(a) * r * 0.92 - 3, 0)
            q[2] = (12.5 if u < 0.32 else 12.5 - (u - 0.32) * 22 if u < 0.62 else 5.8) + 0.5 * S(f + a); q[2] = max(q[2], 5.0 - 3.6 * max(0, u - 0.75) * 4)
            body.append(q)
        nb = body[0]
        neck = [nb, nb * 0.5 + v3(0, -3 + G("nb", 0) + y * 0.4, 21), hd * 0.55 + v3(0, -4.0 + G("nb", 0) * 0.6, 14.5), hd + v3(0, -5.5, -2.4), hd]
    def spline(P, n):
        P = [2 * P[0] - P[1]] + list(P) + [2 * P[-1] - P[-2]]; out = []
        for i in range(1, len(P) - 2):
            for j in range(n):
                t = j / n; a, b, c, d = P[i - 1:i + 3]
                out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
        return out + [P[-2]]
    N = len(body)
    for i in range(N - 1, 0, -1):
        u = i / (N - 1); r = lambda u: 5.6 * min(1, (1.06 - u) * 2.4) ** 0.7
        if i % 4 == 0 or i == N - 1: sc.group(line=1.3, tone=0, k=0.6)
        sc.limb(body[i], body[i - 1], r(u), r(u - 1 / (N - 1)), "sc1")
        if i % 4 == 2:
            q = body[i] + v3(0, 0, r(u) * 0.8); sc.ell(q, (3.6 * r(u) / 5.6, 3.6 * r(u) / 5.6, 3.6), "sc2", op=2); sc.ell(q, 1.7 * r(u) / 5.6, "dia", op=2)
    nk = spline(neck, 5); M = len(nk)
    sc.group(line=1.3, tone=0, k=0.8)
    for i in range(M - 1):
        u = i / (M - 1); sc.limb(nk[i], nk[i + 1], 5.6 + 1.0 * S(u * math.pi), 5.6 + 1.0 * S((u + 1 / (M - 1)) * math.pi), "sc1")
    for i in range(1, M - 1):
        d = nk[i + 1] - nk[i - 1]; d /= np.linalg.norm(d); n = v3(0, 1, 0) - d * d[1]; n = n / max(1e-6, np.linalg.norm(n))
        if n[2] > 0.75: n = -n
        sc.ell(nk[i] + n * 5.6, (3.9, 3.9, 3.9), "bel", op=2)
        if i % 3 == 1: sc.ell(nk[i] - n * 5.6, 2.9, "sc2", op=2); sc.ell(nk[i] - n * 5.6, 1.4, "dia", op=2)
        if i % 2 == 0: sc.box(nk[i] + n * 6.0, (2.6, 2.6, 0.5), "dia", op=2)
    j = G("jaw", 0.0)
    with sc.at(rz(G("turn", 0)) @ rx(-G("hp", 0.12)), hd):
        sc.group(line=1.2, tone=0, k=2.0)
        sc.ell((0, 0.4, 1.4), (7.4, 7.0, 5.4), "sc1"); sc.ell((0, 8.0, 0.6), (5.6, 6.0, 3.8), "sc1"); sc.cut((0, 0.0, -1), (0, 0, -1.2))
        sc.ell((0, -1.0, 6.4), (4.4, 5, 2.4), "sc2", op=2); sc.ell((0, 5.6, 4.6), (2.0, 3.6, 2.2), "dia", op=2)
        with sc.at(rx(-j), (0, -3.0, -1.0)):
            sc.group(line=0.9, tone=0, k=1.6); sc.ell((0, 4.4, 0), (6.4, 6.6, 3.6), "bel"); sc.ell((0, 10.4, 0.2), (4.9, 5.6, 2.8), "bel"); sc.cut((0, 0, 1), (0, 0, 0.4)); sc.box((0, 8, 0.6), (4.6, 9, 0.7), "mouth", op=2)
            if j > 0.15:
                sc.group(line=0.6, tone=0); w = G("tg", 1.0)
                sc.limb((0, 6, 1.0), (0, 15 + 3 * w, 2.0), 0.9, 0.7, "mouth"); 
                for sd in (1, -1): sc.limb((0, 15 + 3 * w, 2.0), (sd * 2.0, 18 + 4 * w, 3.0), 0.7, 0.3, "mouth")
                for sd in (1, -1): sc.group(line=0.5, tone=1); sc.limb((sd * 3.4, 12.6, 0.4), (sd * 3.2, 13.0, 3.2), 0.9, 0.2, "fang")
        if j > 0.15:
            for sd in (1, -1): sc.group(line=0.5, tone=1); sc.limb((sd * 3.2, 11.8, -0.8), (sd * 3.0, 11.4, -6.4), 1.3, 0.2, "fang")
        elif G("tg", 0):
            sc.group(line=0.5, tone=0); sc.limb((0, 13, -0.6), (0, 17.5, -1.0), 0.8, 0.6, "mouth")
            for sd in (1, -1): sc.limb((0, 17.5, -1.0), (sd * 2.2, 20.4, 0.2), 0.7, 0.3, "mouth")
        for sd in (1, -1):         # 葉のたてがみ
            for i, (dy, dz, L) in enumerate(((-1.0, 3.6, 8.5), (-3.0, 0.6, 9.5), (-4.0, -2.4, 7.5))):
                lock(sc, (sd * 5.0, dy, dz), (sd * (9.6 + L * 0.35), dy - L * 0.7, dz + 3.4 - i * 2.4 + 0.8 * S(f + i)), 2.7, "leaf", (sd * 0.8, 0, 0.6), r1=0.4, line=0.8, tone=0)
        sc.group(line=0.6, tone=0); 
        for i in range(5): a = i / 5 * TAU; sc.ell((-4.4 + 1.9 * S(a), -1.0, 6.2 + 1.7 * C(a) * 0.8 + 0.6), 1.35, "flower")
        sc.ell((-4.4, -0.2, 7.0), 1.1, "dia")
        eyes(sc, 5.6, 4.4, 2.8, ["K...", "YYK.", "YKYY", ".YY."] if not G("shut") else ["....", "KKKK"], {"Y": "#ffe34a", "K": "#1f2a24"}, ["KK.", "YKY", ".YY"] if not G("shut") else ["KKK"], spread=0.7, lim=12)
    if "land" in g: puff(sc, (0, G("ly", 20), 0), g["land"], 9, 1.4)
    return sc
def snake_idle(): return loop(8, 140, lambda f, i: dict(f=f, head=(2.2 * S(f), 12 + 0.8 * C(f), 40 + 1.2 * S(2 * f)), turn=0.10 * S(f), tg=1 if i in (2, 3, 6) else 0))
def snake_walk(): return loop(8, 90, lambda f, i: dict(f=f, slither=f, head=(3.2 * S(-f + 0.4), 19, 25 + 0.8 * S(2 * f)), turn=-0.14 * C(-f + 0.4), hp=0.05, tg=1 if i in (2, 3) else 0))
def snake_attack():
    return seq((dict(f=0, head=(0, 12, 40)), {}, 110), (dict(f=0.6, head=(0, 4, 38), hp=-0.05, nb=-3), {}, 110), (dict(f=1.2, head=(0, -4, 46), hp=0.10, nb=-7, jaw=0.35, tg=0.6), {}, 100), (dict(f=1.8, head=(0, -6, 47.5), hp=0.14, nb=-8, jaw=0.45), {}, 280),
               (dict(f=2.2, head=(0, 22, 24), hp=0.30, nb=6, jaw=0.95, tg=1.4), {}, 45), (dict(f=2.4, head=(0, 38, 11), hp=0.16, nb=12, jaw=0.80, tg=1.6), {"land": 0, }, 60, "slam"), (dict(head=(0, 40, 9.5), jaw=0.12, hp=0.10, tg=0), {"land": 1}, 150),
               (dict(f=2.8, head=(0, 38, 9.5), jaw=0.05), {"land": 2}, 160), (dict(f=3.6, head=(0, 26, 20), hp=0.2, nb=6, jaw=0), {}, 120), (dict(f=4.6, head=(0, 14, 36), hp=0.12, nb=0), {}, 120))

# ---------------------------------------------------------------- イグナ（生きた溶岩）
LAVA = ["#5e1430", "#a8262c", "#e2502a", "#f98b34", "#ffbf4a", "#fff0a0"]
def igna(p, g):
    sc = Scene(); G = p.get
    sc.mat("lava", "#f98b34", ramp_=[hex2rgb(c) for c in LAVA]); sc.mat("rock", "#5a4654", k=1.25); sc.mat("hot", "#ffe27a", glow=True); sc.mat("void", "#4a0f22", flat=True); sc.mat("core", "#ffd35a", flat=True)
    f, h, y, lean = G("f", 0), G("h", 1.0), G("y", 0), G("lean", 0.06)
    w = 1.0 / math.sqrt(h); T = v3(0, y, 0); top = T + rx(-lean) @ v3(0, 0, 33 * h)
    sc.group(line=1.3, tone=1, k=5.0)
    sc.bell(T, top, 23 * w + 0.6 * S(f), 12.5 * w, "lava", bulge=1.0, flat=0.86, folds=7, depth=0.07, phase=f * 0.5, rag=0.6)
    sc.ell(top, (13.5 * w, 11.5 * w, 10.5), "lava")
    for i in range(9):         # 足もとの たまり
        a = i / 9 * TAU + 0.2; sc.ell(T + v3(S(a) * 20 * w, C(a) * 17 * w, 1.6), (6.4 + 0.9 * S(f + i * 1.9), 6.0, 3.0 + 0.8 * S(f + i * 2.3)), "lava", k=3.0)
    B = rx(-lean)
    # 冷えた岩の板：頭・肩・背
    for i, (q, r) in enumerate([((0, -3, 41), (10.5, 8.4, 5.4)), ((-10.5, -2, 36), (6.0, 6.4, 5.0)), ((10.5, -2, 36), (6.0, 6.4, 5.0)), ((0, -13, 26), (9, 5, 8)), ((-13, -7, 20), (6, 6.4, 7)), ((13, -7, 20), (6, 6.4, 7)), ((-17, 6, 7), (5, 5, 4)), ((16, 9, 6), (4.6, 4.6, 3.6)), ((3, -17, 9), (7, 5, 5))]):
        q = T + B @ (v3(*q) * v3(w, w, h)); rockpiece(sc, q + v3(0, 0, 0.5 * S(f + i)), v3(*r) * v3(w, w, 1), "rock", 60 + i, cuts=8, lo=0.72, hi=0.9, line=1.2)
    for sd, k in ((1, "rh"), (-1, "lh")):
        q = v3(*G(k, (23, 9, 11))) * v3(sd, 1, 1) + T; a = T + B @ v3(sd * 13.0 * w, 1, 28 * h)
        m = (a + q) / 2 + v3(sd * 4.0, -1, -1.0)
        sc.group(line=1.2, tone=1, k=1.8); sc.curve([a, m, q], [6.0, 4.6, 5.6], "lava", k=1.8); sc.ell(q, (6.6, 6.6, 6.0), "lava")
        rockpiece(sc, q + v3(sd * 0.8, -1.6, 3.6), (5.6, 5.4, 3.8), "rock", 80 + sd, cuts=7, line=1.0); rockpiece(sc, m + v3(sd * 1.6, -1.2, 1.6), (3.8, 3.8, 3.4), "rock", 82 + sd, cuts=6, line=1.0)
        for j in range(3):
            s_ = v3(sd * (3.6 - 2.6 * j), 4.8, -2.6); sc.group(line=0.8, tone=1, k=0.8); sc.limb(q + s_ * 0.8, q + s_ + v3(0, 1.6, -2.6), 2.3, 1.6, "lava")
    with sc.at(B, T + B @ v3(0, 0, 28 * h)):
        j = G("jaw", 0.4); yf = 12.6 * w
        # 口：うちがわが白く熱い
        sc.group(line=0.8, tone=0); sc.ell((0, yf - 2.0, -4.6 - j * 1.5), (8.4, 4.6, 2.6 + 4.4 * j), "void"); sc.ell((0, yf + 1.4, -6.6 - j * 3.0), (5.6, 4.0, 1.0 + 3.4 * j), "core", op=2)
        for i in range(5):
            x = (i - 2) * 3.0; sc.group(line=0.5, tone=0); sc.limb((x, yf + 1.8 - abs(x) * 0.12, -1.8 + 0.2 * abs(i - 2)), (x * 0.96, yf + 2.2 - abs(x) * 0.12, -4.4 - 0.8 * (i % 2)), 1.5, 0.4, "rock")
        for i in range(4):
            x = (i - 1.5) * 3.0; sc.group(line=0.5, tone=0); sc.limb((x, yf + 1.6 - abs(x) * 0.1, -7.6 - j * 5.4), (x * 0.96, yf + 2.0, -5.6 - j * 4.4), 1.4, 0.4, "rock")
        for sd in (1, -1):
            sc.group(line=0.6, tone=0); sc.ell((sd * 5.6, yf - 1.6, 4.6), (3.1, 2.4, 2.4), "void", R=ry(sd * 0.35)); sc.ell((sd * 5.4, yf + 0.6, 4.4), (1.7, 1.6, 1.5), "hot", op=2)
            sc.group(line=0.8, tone=0); sc.limb((sd * 2.4, yf - 0.6, 5.8 - G("brow", 0)), (sd * 9.6, yf - 3.0, 8.4), 1.7, 1.4, "rock")
    b = G("bub", 0)
    for i in range(3):
        a = 2.2 + i * 2.0; u = (b + i / 3) % 1; q = T + v3(S(a) * 18 * w, C(a) * 13 * w, 6 + 16 * u)
        if u < 0.8: sc.group(line=0.8, tone=1); sc.ell(q, 2.6 * (1 - u), "lava")
    if "splash" in g:
        i = g["splash"]
        for k in range(12):
            a = k / 12 * TAU + 0.2; r = 14 + [2, 9, 15, 19][i] + (k % 3) * 2; zz = [4, 11, 10, 2][i] + (k % 2) * 4 * (i < 3); s_ = [4.4, 3.8, 2.8, 1.8][i]
            sc.group(line=1.0, tone=1, k=0.6); sc.limb(v3(S(a) * r, G("ly", 14) + C(a) * r * 0.8, zz), v3(S(a) * (r - 5), G("ly", 14) + C(a) * (r - 5) * 0.8, zz * 0.6), s_, s_ * 0.5, "lava")
    return sc
def igna_idle(): return loop(8, 140, lambda f, i: dict(f=f, h=1.0 + 0.035 * S(f), bub=i / 8, jaw=0.35 + 0.15 * S(f), rh=(23, 9, 11 + S(f - 0.6)), lh=(23, 9, 11 + S(f - 1))))
def igna_walk(): return loop(8, 110, lambda f, i: dict(f=f, h=1.0 + 0.09 * S(f), y=1.6 * C(f), lean=0.14 + 0.05 * C(f), bub=i / 8, jaw=0.5, rh=(22, 12 - 5 * C(f), 11 + 3 * max(0, S(f))), lh=(22, 12 + 5 * C(f), 11 + 3 * max(0, -S(f)))))
def igna_attack():
    U = dict(rh=(19, -2, 58), lh=(19, -2, 58))
    return seq((dict(f=0), {}, 110), (dict(f=1, h=0.76, jaw=0.05, rh=(26, 6, 6), lh=(26, 6, 6), brow=1.5), {}, 150), (dict(f=2, h=1.24, lean=-0.10, jaw=1.2, **U), {}, 80), (dict(f=3, h=1.28, lean=-0.14, jaw=1.35), {}, 160), (dict(f=4, h=1.24, lean=-0.12, jaw=1.2), {}, 160),
               (dict(f=5, h=1.05, lean=0.22, rh=(13, 24, 34), lh=(13, 24, 34)), {}, 45), (dict(f=5.5, h=0.78, lean=0.30, y=3, rh=(12, 27, 4), lh=(12, 27, 4), jaw=0.9, ly=22), {"splash": 0}, 130, "slam"), (dict(f=6, h=0.82), {"splash": 1}, 90), (dict(f=6.6, h=0.88), {"splash": 2}, 100), (dict(f=7.2, h=0.92, jaw=0.4), {"splash": 3}, 160), (dict(f=8, h=1.02, lean=0.1, y=1, brow=0, rh=(22, 12, 9), lh=(22, 12, 9)), {}, 140))

# ---------------------------------------------------------------- ローラン（城主）
RO = dict(s=1.42, hs=1.0, arm="#c3c8d8", dark="#5a5f7c", trim="#e8b445", cape="#c8323e", cape2="#7a1f38", eye="#ffd36a", top="plume", horn="#e2383e", gold=True, gem=True, rag=0.8, cz=1.8, L=25.0, w=2.3, blade="#e8edf8", edge="#ffffff")
def roland(p, g): return knight(p, g, RO)
def roland_rest(p, g): return knight(p, {k: v for k, v in g.items() if k != "sword"}, RO)      # 剣を置いた
RH = dict(rw=(8.4, 6.0, -5.0), lw=(-10.4, 1.0, -11.0))
def roland_idle():
    """大きな剣を肩にかつぎ、左手を腰にあてる。"""
    out = []
    for i in range(8):
        f = i / 8 * TAU
        out.append((pose(**RH, sink=0.4 + 0.4 * C(f), nod=0.03 * C(f - 1), sway=0.5 * S(f - 0.8), swayx=0.9 * S(f), bounce=0.3 * C(f - 1.2), rf=(1.0, 0.6, 0), lf=(-1.0, -0.6, 0)), {"sword": (0.30, -0.62 + 0.02 * C(f), 0.72)}, 160, None))
    return out
def roland_walk(): return kn_walk(d=(0.30, -0.62, 0.72), kh=dict(rw=(8.4, 6.0, -5.0), lh=(1.8, 1.2, -7.0)), ms=110, stride=5.4)
def roland_attack():
    """大きくふりかぶって、まっすぐ ふりおろす。"""
    A = dict(cols=((255, 255, 255), (255, 226, 150), (224, 128, 60)))
    U = lambda t, sk: pose(twist=-0.25, lean=-0.20 + t, sink=sk, y=-2.5, rw=(4.8, -2.6, 13.0), lw=(-0.6, -1.4, 13.4), rf=(1.2, -3.6, 0), lf=(-0.8, 3.8, 0), sway=0.8, nod=0.10)
    e = dict(o=(2.0, 6, 30), r=(24.0, 54.0), tilt=0.62, **A)
    return [(pose(**RH), {"sword": (0.30, -0.62, 0.72)}, 130, None), (pose(twist=-0.2, lean=0.08, sink=2.8, rw=(6.6, 3.0, -4.0), lw=(1.6, 5.4, -4.4), rf=(1.0, -2.6, 0), lf=(-0.8, 2.6, 0)), {"sword": (0.4, -0.2, 0.9)}, 110, None),
            (U(0, 0.2), {"sword": (0.10, -0.66, 0.74)}, 100, None), (U(-0.04, 0.6), {"sword": (0.10, -0.80, 0.58)}, 300, None),
            (pose(twist=0.05, lean=0.20, sink=1.6, y=6, up=2.0, rw=(2.6, 9.6, 6.0), lw=(-1.8, 9.0, 5.4), rf=(0.8, 5.4, 2.4), lf=(-0.8, -5.0, 1.4), sway=-3.6, bounce=1.6, flare=1.4), {"sword": (0.02, 0.62, 0.78), "varc": (2.3, 0.9), "arco": e}, 45, None),
            (pose(twist=0.15, lean=0.46, sink=4.4, y=11, rw=(1.0, 12.0, -5.4), lw=(-2.6, 11.0, -5.8), rf=(0.8, 8.4, 0), lf=(-0.8, -6.6, 0.8), sway=-4.4, bounce=2.0, flare=2.6, nod=-0.05), {"sword": (0.0, 0.99, -0.12), "varc": (2.2, -0.15), "arco": {**e, "o": (1.0, 11, 26)}, "land": 0}, 170, "slam"),
            (pose(twist=0.15, lean=0.42, sink=4.2, y=11, rw=(1.0, 11.8, -5.6), lw=(-2.6, 10.8, -6.0), rf=(0.8, 8.4, 0), lf=(-0.8, -6.4, 0), sway=-0.8, bounce=-0.8, flare=1.4), {"sword": (0.0, 0.99, -0.14), "land": 1}, 90, None),
            (pose(twist=0.15, lean=0.38, sink=3.8, y=10.6, rw=(1.0, 11.4, -5.8), lw=(-2.6, 10.4, -6.2), rf=(0.8, 8.0, 0), lf=(-0.8, -6.0, 0), sway=0.8), {"sword": (0.0, 0.98, -0.18), "land": 2}, 260, None),
            (pose(twist=0.05, lean=0.12, sink=1.4, y=5, rw=(6.4, 7.4, -5.0), lw=(-6.0, 5.0, -9.0), rf=(0.8, 3.0, 0), lf=(-0.8, -2.4, 0), sway=0.4), {"sword": (0.24, 0.10, 0.96)}, 150, None)]

# ---------------------------------------------------------------- ヴァルガ（溶岩の大とかげ）
def flame(sc, q, d, L, r, f, seed=0, mats=("f1", "f2", "f3")):
    d = v3(*d) / np.linalg.norm(d)
    for i, m in enumerate(mats):
        k = 1 - i * 0.28; sc.group(line=9, tone=2, k=1.5); o = v3(*q) + front(i * r * 0.55)
        sc.curve([o, o + d * L * 0.4 * k + v3(S(f + seed) * r * 0.3, 0, 0), o + d * L * k + v3(S(f + 1.2 + seed) * r * 0.7, 0, 0)], [r * k, r * 0.72 * k, 0.4], m, k=1.5)
        sc.ell(o, r * k, m)
def varga(p, g):
    sc = Scene(); G = p.get
    sc.mat("scale", "#6a4152", k=1.3); sc.mat("dark", "#3f2c42", k=1.3); sc.mat("bel", "#ff9838", ramp_=[hex2rgb(c) for c in LAVA]); sc.mat("horn", "#ecd9b4"); sc.mat("fang", "#fff6e0"); sc.mat("void", "#5a1024", flat=True); sc.mat("hot", "#ffc83c", glow=True)
    flat(sc, *FL)
    f, y, up, pit, low = G("f", 0), G("y", 0), G("up", 0), G("pitch", 0), G("low", 0)
    R = rx(pit); c = v3(0, y - 10, 12 - low + up)
    T = lambda q: c + R @ v3(*q)
    sho, hip = T((0, 15, 1.0)), T((0, -4, 0))
    # しっぽ：先が炎
    tw = G("tw", 0.0); q0 = hip; tl = [hip]
    for i in range(1, 8):
        u = i / 7; tl.append(v3(S(tw - u * 2.6) * 9 * u, hip[1] - 5.4 * i, max(3.2, hip[2] - 10 * u + 16 * u ** 3 * 1.0)))
    sc.group(line=1.3, tone=0, k=1.6)
    for i in range(7): sc.limb(tl[i], tl[i + 1], 7.2 * (1 - i / 8.4), 7.2 * (1 - (i + 1) / 8.4), "scale")
    flame(sc, tl[-1] + v3(0, -1, 2), (0, -0.35, 1), 15 + 2 * S(f * 2), 4.6, f * 2)
    legs = G("legs", {}); ph = G("ph")
    for sd in (1, -1):
        for fr in (1, 0):
            root = (sho if fr else hip) + v3(sd * 7.0, 0, -1.0)
            if ph is not None: a = ph * TAU + (math.pi if sd > 0 else 0) + (math.pi * 0.95 if fr else 0); ft = v3(sd * 15.5, root[1] + 3 + 5.6 * C(a), 1.6 + 4.4 * max(0, -S(a)))
            else: q = legs.get((fr, sd), (0, 0)); ft = v3(sd * 15.0, root[1] + 3 + q[0], 1.6 + q[1])
            kn = (root + ft) / 2 + v3(sd * 3.4, -1.0, 4.4)
            sc.group(line=1.2, tone=0, k=1.0); sc.limb(root, kn, 4.8, 3.6, "scale"); sc.limb(kn, ft, 3.6, 3.0, "dark"); sc.ell(ft + v3(0, 1.4, 0), (4.0, 5.0, 2.2), "dark")
            for j in (-1, 0, 1): sc.group(line=0.5, tone=0); sc.limb(ft + v3(j * 2.4, 5.0, 0), ft + v3(j * 3.0, 8.0, -0.6), 1.2, 0.3, "horn")
    sc.group(line=1.4, tone=0, k=4.0)
    sc.ell(hip, (9.4, 9.4, 7.8), "scale"); sc.ell((hip + sho) / 2 + v3(0, 0, 0.4), (10.4, 12, 8.4), "scale"); sc.ell(sho, (10.2, 9.0, 8.6), "scale")
    sc.ell((hip + sho) / 2 + v3(0, 2, -9), (8.0, 17, 5.4), "bel", op=2)
    nk = sho + R @ v3(0, 11.0 + G("reach", 0), 4.4 + G("hz", 0)); sc.limb(sho + v3(0, 3, 0), nk, 8.0, 6.8, "scale")
    for sd in (1, -1):       # わき腹の、ひびから見える熱
        for i in range(4): q = T((sd * 10.2, 13 - 5.6 * i, 1.4 - (i % 2) * 2)); sc.box(q, (2.4, 0.9, 3.0), "hot", op=2, R=rx(0.5 if i % 2 else -0.4))
    sp = [T((0, 18 - 4.6 * i, 7.0 + 1.6 * S(i / 6 * math.pi))) for i in range(6)] + [tl[1] + v3(0, 0, 5), tl[2] + v3(0, 0, 4.2), tl[3] + v3(0, 0, 3.4)]
    for i, q in enumerate(sp):
        L = 7.4 * (1 - abs(i - 2.5) * 0.10); sc.group(line=0.8, tone=0); sc.tri(q + v3(0, 2.6, -1), q + v3(0, -2.8, -1), q + R @ v3(0, -3.6, L), "dark", th=1.0)
    j = G("jaw", 0.1)
    with sc.at(rx(G("hp", 0)) @ rz(G("turn", 0)), nk):
        sc.group(line=1.2, tone=0, k=2.0); sc.ell((0, 1.0, 1.6), (8.4, 7.6, 6.2), "scale"); sc.limb((0, 5, 0.8), (0, 15.0, -0.2), 6.0, 4.2, "scale"); sc.cut((0, 0, -1), (0, 0, -2.0))
        sc.ell((0, 5, 7.4), (4.6, 9, 3.2), "dark", op=2)
        with sc.at(rx(-j), (0, -1, -1.6)):
            sc.group(line=1.0, tone=0, k=1.6); sc.limb((0, 3, -0.4), (0, 15.2, -0.6), 6.2, 4.0, "bel"); sc.cut((0, 0, 1), (0, 0, 0.6)); sc.box((0, 10, 0.8), (5.0, 9, 0.8), "void", op=2)
            if j > 0.12:
                for sd in (1, -1):
                    for k in range(3): sc.group(line=0.5, tone=1); sc.limb((sd * (4.2 - 0.3 * k), 9 + 3.6 * k, 0.2), (sd * (4.2 - 0.3 * k), 9.4 + 3.6 * k, 3.2), 1.0, 0.2, "fang")
        for sd in (1, -1):
            for k in range(3 if j > 0.12 else 2): sc.group(line=0.5, tone=1); sc.limb((sd * (4.8 - 0.5 * k), 8 + 4.2 * k, -1.6), (sd * (4.9 - 0.5 * k), 8.4 + 4.2 * k, -4.6), 1.1, 0.2, "fang")
            sc.group(line=0.9, tone=0, k=0.6); sc.curve([(sd * 5.0, -2.0, 5.6), (sd * 8.0, -8.0, 9.4), (sd * 8.0, -13.0, 15.0)], [2.6, 1.9, 0.4], "horn", k=0.6)
            sc.group(line=0.8, tone=0); sc.limb((sd * 3.0, 7.6, 4.8), (sd * 7.8, 2.0, 6.4), 1.6, 1.8, "dark")
        eyes(sc, 6.2, 5.6, 3.2, ["Y...", "YYK.", ".YKY", "..Y."], {"Y": "#ffd23c", "K": "#2a1018"}, ["Y..", "YK.", ".YY"], spread=0.8, lim=12)
        decal(sc, (0, 19.2, 1.2), (0, 1, 0.2), ["K..K"], {"K": "#2a1424"}, ["K"])
        m = G("mouthfire", 0)
        if m: sc.group(line=9, tone=2); sc.ell((0, 13, -1.8), 3.0 * m, "f3"); sc.group(line=9, tone=2); sc.ell(v3(0, 13, -1.8) + front(2.0), 1.7 * m, "f4")
    b = G("breath")
    if b is not None:        # 炎の息：先ほど大きく、赤く
        o = nk + v3(0, 17, -4); rnd = random.Random(int(b * 10)); far = [18, 34, 42, 40][min(3, int(b))]
        for i in range(15):
            u = (i + rnd.random() * 0.6) / 15; s_ = 2.6 + 8.4 * u; q = o + v3(rnd.uniform(-1, 1) * 8 * u, far * u + 2, -3.0 * u - 6 * u * (1 - u) + rnd.uniform(0, 6) * u); q[2] = max(q[2], s_ * 0.7)
            sc.group(line=9, tone=2); sc.ell(q, s_, "f1" if u > 0.72 else "f2"); sc.group(line=9, tone=2); sc.ell(q + front(s_ * 0.62) + v3(0, 0, s_ * 0.2), s_ * 0.62, "f2" if u > 0.72 else "f3")
            if u < 0.62: sc.group(line=9, tone=2); sc.ell(q + front(s_ * 1.05) + v3(0, 0, s_ * 0.2), s_ * 0.34, "f4")
    if "land" in g: puff(sc, (0, G("ly", 6), 0), g["land"], 14, 1.4)
    return sc
Z4 = L4((0, 0), (0, 0), (0, 0), (0, 0))
def varga_idle(): return loop(8, 140, lambda f, i: dict(f=f, tw=f, hz=0.8 * S(f), low=0.5 * S(f - 0.4), hp=0.04 * S(f - 0.8), jaw=0.10 + 0.06 * S(f), turn=0.06 * S(f)))
def varga_walk(): return loop(8, 95, lambda f, i: dict(f=f, tw=f, ph=i / 8, up=0.8 + 0.6 * S(2 * f), hz=0.8 * S(2 * f - 0.8), turn=0.10 * S(f), jaw=0.12))
def varga_attack():
    """体を起こして息をため、炎をはく。"""
    return seq((dict(f=0, legs=Z4), {}, 100), (dict(f=0.8, low=2.4, hz=-3, hp=-0.1), {}, 110), (dict(f=1.6, low=-2.0, pitch=0.42, y=-3, hz=3, hp=0.05, jaw=0.25, mouthfire=0.8, legs=L4((3, 9), (3, 8), (0, 0), (0, 0))), {}, 110), (dict(f=2.6, pitch=0.48, jaw=0.35, mouthfire=1.3), {}, 150), (dict(f=3.6, pitch=0.46, mouthfire=1.7, jaw=0.45), {}, 160),
               (dict(f=4.2, low=2.6, pitch=0.0, y=2, hz=-3.0, hp=-0.16, reach=3, jaw=0.75, mouthfire=0, breath=0, legs=Z4), {"land": 0}, 70, "slam"), (dict(f=5, breath=1.1), {"land": 1}, 90), (dict(f=5.8, breath=2.2), {"land": 2}, 90), (dict(f=6.6, breath=2.7), {}, 90), (dict(f=7.4, breath=2.4), {}, 90), (dict(f=8.2, breath=3.1), {}, 90),
               (dict(f=9, breath=None, jaw=0.4, mouthfire=0.6), {}, 170), (dict(f=10, low=0.4, hz=0, hp=0, reach=0, y=0, jaw=0.1, mouthfire=0), {}, 140))

# ---------------------------------------------------------------- メリッサ（女王蜂）
def melissa(p, g):
    sc = Scene(); G = p.get
    sc.mat("yel", "#ffc42e", k=1.1); sc.mat("blk", "#4a2f4e", k=1.15); sc.mat("eye", "#d92f58", k=1.2); sc.mat("fluff", "#fff3d6", hair=True); sc.mat("gold", "#ffd84a", k=1.2); sc.mat("gem", "#4fd0e8", k=1.2); sc.mat("sting", "#f6ecd8")
    sc.mat("wing", "#d8eeff", ramp_=[hex2rgb(c) for c in ("#6f9ad6", "#9cc6ee", "#c6e2fb", "#e4f3ff", "#ffffff", "#ffffff")]); sc.mat("vein", "#8fb6e4")
    f, y, z, pit, cu, fl = G("f", 0), G("y", 0), G("z", 24), G("pitch", 0.0), G("curl", 0.30), G("fl", 0)
    with sc.at(rx(-pit), v3(0, y, z)):
        # 腹：ひとつ下がるごとに、しま
        q, d = v3(0, -4, -2.0), v3(0, -0.55, -0.83)
        for i in range(6):
            r = (6.0, 8.6, 9.4, 8.4, 6.2, 3.6)[i]; q = q + d * 4.6; d = rx(cu) @ d
            ax = np.array([[1, 0, 0]]); sc.group(line=0.9, tone=1); sc.ell(q, (r, r, r * 0.82), "blk" if i % 2 == 0 else "yel", R=rx(math.atan2(d[1], -d[2]) if 1 else 0).T)
        sc.group(line=0.8, tone=0); sc.limb(q + d * 2, q + d * (8.4 + G("sting", 0)), 1.7, 0.25, "sting")
        sc.group(line=1.1, tone=0, k=1.0); sc.ell((0, 0.6, 1.6), (6.4, 5.8, 6.4), "blk")
        for i in range(10):       # えり巻きのような白い毛
            a = i / 10 * TAU + 0.3; lock(sc, (S(a) * 3.6, 1.0 + C(a) * 3.4, 6.6), (S(a) * 9.0, 1.0 + C(a) * 8.2, 2.6 + 0.6 * S(f + i)), 3.0, "fluff", (0, 0, 1.0), r1=0.7, line=0.8, tone=1)
        for sd in (1, -1):
            for k, (yy, h) in enumerate(((4.0, G("arm", (8.0, 10.0, -1.0))), (1.0, (10.5, 4.0, -8.0)), (-1.4, (9.0, -4.0, -11.0)))):
                h = v3(*h) * v3(sd, 1, 1); a = v3(sd * 5.0, yy, 0.0); m = (a + h) / 2 + v3(sd * 3.6, -1.0, 2.0)
                sc.group(line=0.8, tone=0); sc.curve([a, m, h], [1.5, 1.2, 0.8], "blk"); sc.ell(m, 1.6, "yel")
            for k, (L, bk, w) in enumerate(((31.0, -6.0, 7.4), (21.0, -12.0, 5.4))):
                an = (0.80 if fl == 0 else 0.18) - 0.28 * k + G("wa", 0)
                r0 = v3(sd * 3.0, -2.4 - k, 6.0); e = r0 + v3(sd * L * C(an), bk, L * S(an)); ax = (e - r0) / np.linalg.norm(e - r0)
                n = v3(0, 0.25, 1) - ax * (ax @ v3(0, 0.25, 1)); n /= np.linalg.norm(n); s = np.cross(n, ax)
                sc.group(line=1.0, tone=2); sc.ell((r0 + e) / 2 + ax * 1.5, (L * 0.54, w, 0.7), "wing", R=np.stack([ax, s, n], 1))
                for t in (-0.35, 0.35): sc.limb(r0 + ax * 4, r0 + ax * L * 0.82 + s * w * t * 1.4, 0.7, 0.4, "vein", op=2)
        with sc.at(rx(G("hp", 0.0)), (0, 4.4 + G("reach", 0), 11.6 + G("hz", 0))):
            sc.group(line=1.1, tone=0, k=1.0); sc.ell((0, 0, 0), (7.6, 6.6, 7.0), "yel"); sc.ell((0, 5.0, -6.4), (4, 5, 3.2), "blk", op=2)
            for sd in (1, -1):
                sc.group(line=0.8, tone=0); sc.ell((sd * 5.4, 2.8, 0.8), (3.2, 3.8, 5.0), "eye", R=ry(sd * 0.25)); 
                sc.group(line=0.7, tone=0); sc.curve([(sd * 2.8, 2.0, 6.0), (sd * 6.0, 4.6, 12.0), (sd * 10.8, 7.6, 12.6), (sd * 13.0, 8.8, 9.4)], [1.0, 0.8, 0.8, 1.5], "blk")
                sc.group(line=0.6, tone=0); sc.limb((sd * 1.8, 6.0, -4.2), (sd * 0.6, 9.4, -6.4), 1.3, 0.6, "blk")
            eyes(sc, 4.6, 5.8, 2.4, ["W.", "W."], {"W": "#ffe3ea"}, ["W"], spread=0.6)
            # 冠
            sc.group(line=0.8, tone=0); sc.bell((0, -1.0, 5.4), (0, -1.0, 8.6), 5.0, 5.8, "gold")
            for i in range(6): a = i / 6 * TAU; sc.group(line=0.6, tone=0); sc.limb((S(a) * 5.0, -1 + C(a) * 5.0, 8.0), (S(a) * 6.6, -1 + C(a) * 6.6, 13.4), 1.7, 0.4, "gold")
            sc.group(line=0.6, tone=0); sc.ell((0, 4.8, 7.2), (1.5, 1.2, 1.7), "gem")
    if "land" in g: puff(sc, (0, G("ly", 10), 0), g["land"], 9, 1.4)
    return sc
def melissa_idle(): return loop(8, 55, lambda f, i: dict(f=f, fl=i % 2, z=26 + 1.8 * S(f), curl=0.30 + 0.05 * S(f), hz=0.4 * S(f - 0.8), arm=(8.0, 10.0, -1.0 + 0.8 * S(f))))
def melissa_walk(): return loop(8, 50, lambda f, i: dict(f=f, fl=i % 2, z=26 + 1.6 * S(f), pitch=0.28, curl=0.18, hp=0.2, arm=(7, 12, -3)))
def melissa_attack():
    H = [(dict(fl=i % 2, z=37 + 0.8 * (i % 2)), {}, 65) for i in range(4)]
    return seq((dict(fl=0, z=26), {}, 70), (dict(fl=1, z=32, y=-4, pitch=-0.20, curl=0.42, arm=(11, 8, 10)), {}, 80), (dict(fl=0, z=36, y=-6, pitch=-0.34, curl=0.50, hp=-0.2, arm=(12, 7, 13), sting=2), {}, 80), *H,
               (dict(fl=0, z=24, y=8, pitch=-0.5, curl=0.60, sting=5, wa=0.3, arm=(9, 6, 8)), {}, 45), (dict(fl=1, z=16.5, y=16, pitch=-0.55, curl=0.62, sting=6, ly=24), {"land": 0}, 150, "slam"), (dict(fl=0, z=17), {"land": 1}, 70), (dict(fl=1, z=17.4), {"land": 2}, 70), (dict(fl=0, z=20, y=12, pitch=-0.3, curl=0.4, sting=0), {"land": 3}, 80), (dict(fl=1, z=25, y=6, pitch=-0.1, curl=0.32, hp=0, wa=0, arm=(8, 10, -1)), {}, 80))

# ---------------------------------------------------------------- ミダス（宝箱の王）
def midas(p, g):
    sc = Scene(); G = p.get
    sc.mat("wood", "#b23a48", k=1.15); sc.mat("gold", "#ffc93c", k=1.25); sc.mat("tooth", "#fff8e4"); sc.mat("void", "#3a1430", flat=True); sc.mat("tongue", "#e8607a", k=1.1); sc.mat("foot", "#d99a2e"); sc.mat("gem", "#4fd8c8", k=1.3); sc.mat("gem2", "#7ea0ff", k=1.3); sc.mat("velvet", "#7a2a6a", k=1.1)
    up, y = G("up", 0), G("y", 0)
    for sd in (1, -1):
        for fr in (1, -1): sc.group(line=1.0, tone=0, k=0.6); q = v3(sd * 15, fr * 9 + y + G("kick", 0) * fr, 2.6 + up * 0.8); sc.limb(q + v3(0, 0, 3), q, 3.6, 3.2, "foot"); sc.ell(q + v3(0, 1.6, -0.6), (3.6, 4.4, 2.0), "foot")
    def crown(sc, D, LR):
        sc.group(line=1.0, tone=0); sc.bell((0, D, LR - 1.4), (0, D, LR + 4.0), 8.2, 9.6, "gold"); sc.ell((0, D, LR + 3.4), (7.6, 7.6, 5.0), "velvet")
        for i in range(8):
            a = i / 8 * TAU; q = v3(S(a) * 8.8, D + C(a) * 8.8, LR + 3.4); e = v3(S(a) * 11.0, D + C(a) * 11.0, LR + 10.4 - (i % 2) * 2.4)
            sc.group(line=0.7, tone=0); sc.limb(q, e, 2.4, 0.9, "gold"); sc.group(line=0.6, tone=0); sc.ell(e, 1.5, "gem" if i % 2 == 0 else "gold")
    sc.mat("ey", "#fff06a", glow=True); sc.mat("ek", "#3a1430", flat=True)
    def lid(sc, D, LR):
        crown(sc, D, LR)
        if G("open", 0.25) <= 0.1: return
        for sd in (1, -1):
            q = v3(sd * 8.6, D + LR * 0.74, LR * 0.66)
            sc.group(line=0.8, tone=0); sc.ell(q, (4.0, 2.4, 3.0), "ey", R=ry(sd * 0.30)); sc.ell(q + v3(-sd * 0.8, 2.0, 0.4), (0.9, 2.0, 2.6), "ek", op=2)
            sc.group(line=0.8, tone=0); sc.limb(q + v3(-sd * 4.2, 1.0, 0.6), q + v3(sd * 4.6, -1.0, 4.2), 1.7, 1.4, "gold")
    sc.T = v3(0, y, 4.6 + up)
    chest(sc, p, dict(s=1.95, crown=lid, eye=["."], eyec="#fff06a"))
    s = 1.95; W, D, H = 10.4 * s, 7.0 * s, 8.0 * s * (1 - G("sq", 0) * 0.3)
    if G("open", 0.25) > 0.1:         # 中は金貨の山
        for i in range(9): x = (i / 8 * 2 - 1) * W * 0.76; sc.group(line=0.6, tone=1); sc.ell((x, D * (0.10 + 0.35 * (i % 2)), H + 1.4 + (i % 3) * 0.8), (3.2, 3.2, 1.2), "gold")
    for sd in (1, -1): sc.group(line=0.7, tone=0); sc.ell((sd * W * 0.36, D + 0.6, H * 0.5), (2.4, 1.4, 2.8), "gem2" if sd > 0 else "gem")
    if G("tail", 1):                  # 本物だけ、背中に金のしっぽ（にせものと見分ける手がかり。カメラを回すと見える）
        w = 1.6 * S(G("f", 0))
        sc.group(line=0.9, tone=0, k=0.8); sc.curve([v3(0, -D + 1, 5), v3(w * 0.5, -D - 7, 4), v3(w, -D - 13, 9), v3(w * 0.6, -D - 13.5, 17), v3(-w * 0.4, -D - 9, 21)], [3.0, 2.8, 2.6, 2.2, 1.6], "gold", k=0.8)
        sc.group(line=0.7, tone=0); sc.ell(v3(-w * 0.4, -D - 8, 22.5), (3.4, 3.4, 3.4), "gem2")
    sc.T = v3(0, 0, 0)
    if "coins" in g:
        i = g["coins"]
        for k in range(14):
            a = k * 2.4; r = [10, 20, 28, 33][i] * (0.55 + 0.45 * ((k * 5) % 7) / 6); zz = [30, 38, 24, 1.4][i] - ((k * 3) % 5) * [2, 4, 5, 0][i]
            sc.group(line=0.8, tone=0); sc.ell((S(a) * r, G("ly", 10) + C(a) * r, max(1.4, zz)), (2.6, 2.6 if (k + i) % 2 or i == 3 else 1.0, 1.0 if (k + i) % 2 or i == 3 else 2.6), "gold")
    if "land" in g: puff(sc, (0, y, 0), g["land"], 20, 1.5)
    return sc
def midas_idle(): return loop(8, 130, lambda f, i: dict(f=f, open=0.36 + 0.10 * S(f), tongue=0.95 + 0.1 * S(f), sq=0.12 * S(f)))
def midas_walk():
    return seq((dict(open=0.18, tongue=0.7, sq=0.5, f=0), {}, 90), (dict(open=0.5, sq=-0.25, up=6, f=1, pitch=0.08, kick=-2), {}, 70), (dict(open=0.62, up=10, sq=-0.1, f=2, pitch=0.03), {}, 90), (dict(open=0.42, up=6, f=3, pitch=-0.05, kick=2), {}, 60), (dict(open=0.05, up=0, sq=0.7, f=4, pitch=0, kick=0), {"land": 0}, 110), (dict(open=0.30, sq=0.1, f=5), {"land": 1}, 100))
def midas_attack():
    return seq((dict(open=0.36, tongue=0.9, f=0), {}, 110), (dict(open=0, tongue=0, sq=0.7, y=-3), {}, 120), (dict(sq=0.95, y=-4), {}, 260), (dict(open=1.30, sq=-0.4, up=9, y=4, pitch=0.08, tongue=1.3, f=1, kick=-2), {"coins": 0}, 70), (dict(open=1.50, up=15, y=12, pitch=0.20, tongue=1.4, f=2), {"coins": 1}, 130),
               (dict(open=0.10, up=0, y=20, sq=0.55, pitch=0.08, tongue=0.4, kick=0, ly=20), {"land": 0, "coins": 2}, 50, "slam"), (dict(open=0, sq=0.8, tongue=0, pitch=0), {"land": 0, "coins": 3}, 180), (dict(open=0.45, sq=-0.12, tongue=0.9, f=3), {"land": 1, "coins": 3}, 110), (dict(open=0.22, sq=0.2), {"land": 2, "coins": 3}, 120), (dict(open=0.36, sq=0, y=10), {}, 130))

# ---------------------------------------------------------------- ルクスとノクス（ふたごの仮面）
def mask(p, g, o):
    sc = Scene(); G = p.get
    sc.mat("robe", o["robe"], k=o.get("k", 1.0)); sc.mat("in", o["inn"], k=1.1); sc.mat("trim", o["trim"], k=1.2); sc.mat("mask", o["mask"], k=0.9); sc.mat("glow", o["glow"], glow=True); sc.mat("hand", o["hand"])
    f, y, z, lean, side = G("f", 0), G("y", 0), G("z", 4), G("lean", 0.05), G("side", 0); sg = o["sg"]
    T = v3(0, y, z); B = rx(-lean) @ ry(side); nk = T + B @ v3(0, 0, 31)
    tail = T + v3(1.4 * S(f), -2.0 + G("sway", 0), 0)
    sc.group(line=1.4, tone=0, k=1.0); sc.bell(tail + v3(0, -1, 1.5), nk + v3(0, -1, -1), 10.6 + G("flare", 0), 4.6, "in", bulge=-0.6, flat=0.84, folds=9, depth=0.12, phase=f * 0.4, rag=3.4)
    sc.group(line=1.2, tone=0, k=1.0); sc.bell(tail, nk + v3(0, 0.6, 0), 9.8 + G("flare", 0), 4.4, "robe", bulge=-0.8, flat=0.84, folds=8, depth=0.13, phase=f * 0.4, rag=2.6)
    sc.bell(tail + v3(0, 0, -1), tail + v3(0, 0, 3.0), 30, 30, "trim", op=2)
    sc.box(T + B @ v3(0, 9, 15), (1.7, 10, 16), "trim", op=2, R=B)
    for sd, k in ((1, "rh"), (-1, "lh")):
        h = T + v3(*G(k, (9.0, 7.0, 19))) * v3(sd, 1, 1); a = nk + B @ v3(sd * 4.6, 0, -2.4); m = (a + h) / 2 + v3(sd * 1.6, -1.4, -1.4)
        sc.group(line=1.0, tone=0, k=0.8); sc.curve([a, m, h], [2.8, 3.4, 4.6], "robe", k=0.8); d = (h - m) / np.linalg.norm(h - m); sc.limb(h - d * 0.6, h + d * 1.4, 4.8, 4.9, "trim"); sc.cut(d, h + d * 0.8); sc.group(line=0.6, tone=0); sc.ell(h + d * 1.8, 2.2, "hand")
    sc.group(line=1.0, tone=0); sc.ell(nk + v3(0, 0, -0.6), (7.4, 6.4, 3.0), "trim")
    hc = nk + B @ v3(0, 0.8, 7.6)
    with sc.at(rx(-lean * 0.4 + G("nod", 0)) @ ry(G("tilt", 0)), hc):
        sc.group(line=1.1, tone=0, k=1.2); sc.ell((0, -1.6, 0.4), (6.8, 6.4, 7.6), "robe"); lock(sc, (0, -5, 4), (0, -10, -4 + S(f)), 4.0, "robe", (0, 0, 1), r1=1.0, line=0.0)
        sc.group(line=0.9, tone=0); sc.ell((0, 1.6, -0.4), (5.7, 5.2, 7.2), "mask")
        e = G("eye", 0)
        if not e: eyes(sc, 2.8, 6.2, 0.4, o["shut"], {"K": o["line"], "P": o["mark"]}, o["shut2"], spread=0.5, lim=10)
        else: eyes(sc, 2.8, 6.2, 1.0, ["GGG", "GWG", "GGG"], {"G": o["glow"], "W": "#ffffff"}, ["GG", "GW", "GG"], spread=0.5, lim=10)
        decal(sc, (0, 6.6, 4.2), (0, 1, 0), ["P", "P", "P"], {"P": o["mark"]}, ["P", "P"], lim=10); decal(sc, (0, 6.4, -4.0), (0, 1, 0), ["KK"], {"K": o["line"]}, ["K"], lim=10)
        # 頭のうしろ：太陽の輪／三日月
        c = v3(0, -4.6, 3.6); sp = G("spin", 0)
        if o["kind"] == "sun":
            for i in range(16): a, b = i / 16 * TAU, (i + 1) / 16 * TAU; sc.group(line=0.7, tone=1) if i == 0 else None; sc.limb(c + v3(S(a) * 11.4, 0, C(a) * 11.4), c + v3(S(b) * 11.4, 0, C(b) * 11.4), 1.4, 1.4, "trim")
            for i in range(12): a = i / 12 * TAU + sp; L = 19.0 if i % 2 == 0 else 16.0; sc.group(line=0.6, tone=1); sc.limb(c + v3(S(a) * 12.0, 0, C(a) * 12.0), c + v3(S(a) * L, 0, C(a) * L), 1.8, 0.3, "trim")
        else:
            for i in range(16):
                a, b = -2.35 + i / 16 * 4.7, -2.35 + (i + 1) / 16 * 4.7; w = lambda a: 0.4 + 3.4 * C(a / 4.7 * math.pi) ** 0.8 if abs(a) < 2.35 else 0.4
                if i == 0: sc.group(line=0.8, tone=0, k=0.6)
                P = lambda a: c + v3(S(a + math.pi + sp) * 13.0, 0, C(a + math.pi + sp) * 13.0 + 1.0); sc.limb(P(a), P(b), w(a), w(b), "trim", k=0.5)
    # つえ／手の光
    h = T + v3(*G("rh", (9.0, 7.0, 19))) + v3(0, 1.0, 0); d = v3(*G("staff", (0.06, 0.10, 1))); d /= np.linalg.norm(d); bt, tp = h - d * 20, h + d * 20
    sc.group(line=0.8, tone=0); sc.limb(bt, tp, 1.0, 1.0, "trim"); sc.group(line=0.7, tone=0); sc.ell(tp + d * 3.0, 3.4, "glow"); 
    s_ = np.cross(d, v3(0, 1, 0.2)); s_ /= np.linalg.norm(s_)
    for i in range(10): a, b = i / 10 * TAU, (i + 1) / 10 * TAU; sc.limb(tp + d * 3 + (s_ * S(a) + d * C(a)) * 5.6, tp + d * 3 + (s_ * S(b) + d * C(b)) * 5.6, 0.9, 0.9, "trim")
    r = G("ray", 0)
    if r:        # 地面の輪と、立ち上がる光
        o_ = v3(0, y + 20, 0)
        for i in range(12): a = i / 12 * TAU + r; q = o_ + v3(S(a) * (8 + 5 * r), C(a) * (8 + 5 * r), 0); sc.group(line=0.7, tone=1); sc.limb(q + v3(0, 0, 1), q + v3(0, 0, [0, 12, 26, 14][r] * (0.6 + 0.4 * (i % 2))), 2.0, 0.4, "glow")
    return sc
LX = dict(robe="#f2ead8", inn="#e8a83c", trim="#f0b53a", mask="#fffaf0", glow="#ffe45a", hand="#fff3dc", line="#8a5a2a", mark="#f08a2a", sg=1, kind="sun", shut=["K...K", ".KKK."], shut2=["K.K", ".K."])
NX = dict(robe="#3f4a8c", inn="#7a4fb0", trim="#c9d4f0", mask="#e2e8ff", glow="#8fd8ff", hand="#b8c4f0", line="#2a2f5c", mark="#7a5ae0", sg=-1, kind="moon", k=1.15, shut=[".KKK.", "K...K"], shut2=[".K.", "K.K"])
def lux(p, g): return mask(p, g, LX)
def nox(p, g): return mask(p, g, NX)
def mask_idle(): return loop(8, 150, lambda f, i: dict(f=f, z=4 + 1.2 * S(f), rh=(14.0, 6, 15 + 0.6 * S(f - 0.6)), staff=(0.10, 0.0, 1), lh=(4.0, 9.0, 21 + 0.6 * S(f - 0.8)), spin=0.12 * S(f), nod=0.03 * S(f - 0.8)))
def mask_walk(): return loop(8, 100, lambda f, i: dict(f=f, z=5 + 1.4 * S(f), lean=0.20, side=0.04 * S(f), sway=-3.5, rh=(14.0, 8, 16 + 0.6 * S(f)), staff=(0.10, -0.14, 1), lh=(7, 4, 15), spin=0.3 * S(f)))
def mask_attack():
    return seq((dict(f=0, z=4, rh=(14.0, 6, 15), lh=(4, 9, 21), staff=(0.10, 0, 1)), {}, 110), (dict(f=0.8, z=2.4, lean=0.14, rh=(5, 10, 14), lh=(1, 10, 18), nod=-0.1), {}, 130), (dict(f=1.6, z=9, lean=-0.14, nod=0.2, rh=(14, 2, 36), lh=(14, 2, 36), staff=(0.24, 0, 1), eye=1, flare=1.6, spin=0.4), {}, 90), (dict(f=2.4, z=10, spin=0.9), {}, 110), (dict(f=3.0, z=10.6, spin=1.4), {}, 110), (dict(f=3.6, z=10, spin=1.9), {}, 110),
               (dict(f=4.0, z=5, y=3, lean=0.26, nod=0, rh=(2, 15, 20), lh=(10, 8, 26), staff=(0, 0.5, 0.86), flare=0), {}, 45), (dict(f=4.4, z=2.5, y=4, lean=0.30, rh=(9.0, 15, 13), staff=(0.10, 0.22, 1), ray=1, sway=-3), {}, 90, "slam"), (dict(f=5, ray=2), {}, 110), (dict(f=5.6, ray=3), {}, 110), (dict(f=6.4, ray=0, eye=0, lean=0.2, sway=0), {}, 190), (dict(f=7.2, z=4, y=1, lean=0.05, rh=(13.0, 7, 15), lh=(5, 9, 21), staff=(0.10, 0.0, 1), spin=0), {}, 140))
lux_idle = nox_idle = mask_idle; lux_walk = nox_walk = mask_walk; lux_attack = nox_attack = mask_attack

# ---------------------------------------------------------------- クロノ（時の番人）
def ring(sc, c, r, th, mat, R, n=26, knobs=0, kmat=None, ph=0.0):
    c = v3(*c); P = lambda a: c + R @ v3(S(a) * r, C(a) * r, 0)
    for i in range(n): sc.limb(P(i / n * TAU), P((i + 1) / n * TAU), th, th, mat, k=0.0)
    for i in range(knobs): sc.ell(P(i / knobs * TAU + ph), th * 2.0, kmat or mat)
def chrono(p, g):
    sc = Scene(); G = p.get; red = G("red", 0)
    sc.mat("stone", "#e2dac8", k=1.15); sc.mat("st2", "#b9aea6", k=1.15); sc.mat("gold", "#e8b445", k=1.25); sc.mat("glow", "#ff5a4a" if red else "#6cf0ff", glow=True); sc.mat("glow2", "#c42a3a" if red else "#2fa8d8", flat=True); sc.mat("face", "#fff8ea"); sc.mat("void", "#2c2a44", flat=True); sc.mat("rune", "#8f86a0")
    f, y, z, lean, side, tw = G("f", 0), G("y", 0), G("z", 7), G("lean", 0.06), G("side", 0), G("twist", 0)
    B = rz(tw) @ rx(-lean) @ ry(side); T = v3(0, y, z)
    sc.group(line=1.2, tone=0); sc.bell(T + v3(0, 0, 0), T + v3(0, 0, 8), 2.4, 9.0, "st2"); sc.group(line=0.8, tone=0); sc.ell(T + v3(0, 0, -1.4), (2.6, 2.6, 3.4), "glow")
    with sc.at(B, T + v3(0, 0, 8)):
        sc.group(line=1.2, tone=0); sc.box((0, 0, 4), (9.6, 7.6, 4.4), "st2", r=2.0); sc.box((0, 0, 7.8), (11, 9, 0.9), "gold", op=2)
        sc.group(line=1.3, tone=0); sc.box((0, 0, 19), (15.6, 10.4, 11.4), "stone", r=3.4); sc.box((0, 0, 28.6), (17, 12, 1.3), "gold", op=2)
        for sd in (1, -1):
            sc.box((sd * 12.6, 0, 18), (0.7, 12, 7), "rune", op=2); sc.box((sd * 12.6, 0, 18), (2.0, 12, 0.7), "rune", op=2)
        sc.box((0, -11, 19), (5.0, 1.8, 7.0), "rune", op=2); sc.box((0, -11, 19), (3.0, 2.2, 5.0), "glow2", op=2)
        # 胸の時計
        cf = v3(0, 10.2, 18.4); sc.group(line=0.8, tone=0); sc.ell(cf, (9.0, 2.0, 9.0), "gold"); sc.ell(cf + v3(0, 1.4, 0), (7.4, 1.8, 7.4), "face", op=2)
        for i in range(12): a = i / 12 * TAU; sc.ell(cf + v3(S(a) * 6.0, 1.8, C(a) * 6.0), (0.7, 1.4, 0.7), "void", op=2)
        for a, L, w in ((G("hand1", 0.0), 5.6, 0.75), (G("hand2", 2.0), 3.8, 1.0)): sc.group(line=0.0, tone=0); sc.limb(cf + v3(0, 2.4, 0), cf + v3(-S(a) * L, 2.4, C(a) * L), w, w * 0.7, "void")
        sc.ell(cf + v3(0, 2.8, 0), 1.5, "glow")
        # 頭
        with sc.at(rz(G("look", 0)) @ rx(G("nod", 0)), (0, 1.0, 36.0 + G("hz", 0))):
            sc.group(line=1.1, tone=0); sc.box((0, 0, 0), (8.0, 7.4, 6.4), "stone", r=2.2); sc.box((0, 6, 0.4), (6.6, 4, 2.3), "void", op=2)
            for sd in (1, -1): sc.box((sd * 3.4, 7, 0.4), (1.9, 3, 1.3 - G("squint", 0)), "glow", op=2)
            sc.box((0, 0, 5.6), (9, 9, 0.9), "gold", op=2); sc.group(line=0.8, tone=0); sc.limb((0, 0, 6), (0, 0, 13), 1.7, 0.5, "gold"); sc.ell((0, 0, 10.0), 2.4, "glow")
            for sd in (1, -1): sc.group(line=0.8, tone=0); sc.limb((sd * 6.0, 0, 5.0), (sd * 10.0, -1, 11.0), 1.8, 0.4, "gold")
    # 浮かぶ手
    for sd, k in ((1, "rh"), (-1, "lh")):
        h = v3(*G(k, (25, 6, 19))) * v3(sd, 1, 1) + v3(0, y, 0); hr = G(k + "r", 0.0)
        with sc.at(rx(-hr), h):
            sc.group(line=1.2, tone=0); sc.box((0, 0, 0), (6.2, 6.6, 7.0), "stone", r=2.0); sc.box((0, 0, 5.4), (8, 8, 1.0), "gold", op=2); sc.ell((sd * 6.2, 0, 0), (1.8, 2.8, 2.8), "glow", op=2)
            for j in (-1, 0, 1): sc.group(line=0.7, tone=0); sc.box((j * 4.0, 2.0, -7.6), (1.7, 3.6, 2.6), "st2", r=0.8)
    # まわりを回る金の輪
    r1 = G("r1", 0.0)
    sc.group(line=1.0, tone=0); ring(sc, T + v3(0, 0, 24), 24.0, 1.25, "gold", rx(0.30 * S(r1)) @ ry(0.34 * C(r1)), knobs=4, kmat="glow", ph=r1)
    if G("two", 1): sc.group(line=1.0, tone=0); ring(sc, T + v3(0, 0, 11), 17.0, 1.05, "gold", rx(-0.26 * C(r1)) @ ry(0.26 * S(r1)), knobs=3, ph=-r1 * 1.4)
    if "land" in g: puff(sc, (0, G("ly", 18), 0), g["land"], 12, 1.5)
    if G("wave", 0):
        w = G("wave"); sc.group(line=0.8, tone=1); ring(sc, (0, G("ly", 18), 1.4), 10 + 7 * w, 1.5, "glow", np.eye(3))
    return sc
def chrono_idle(): return loop(12, 110, lambda f, i: dict(f=f, z=7 + 1.2 * S(f), r1=f, hand1=f, hand2=2.0 + f / 12, rh=(25, 6, 19 + 1.4 * S(f - 0.8)), lh=(25, 6, 19 + 1.4 * S(f - 1.2)), hz=0.6 * S(f - 0.6)))
def chrono_walk(): return loop(12, 80, lambda f, i: dict(f=f, z=8 + 1.4 * S(f), r1=f, hand1=f, lean=0.18, rh=(24, 9 - 4 * C(f), 18 + S(f)), lh=(24, 9 + 4 * C(f), 18 - S(f))))
def chrono_attack():
    """時計の針がぐるぐる回って赤くなり、両手を落とす。"""
    rows = [(dict(r1=0, hand1=0), {}, 110)]
    for i in range(5): rows.append((dict(red=1, r1=0.6 + i * 1.0, hand1=1 + i * 1.7, hand2=2 + i * 0.5, z=8 + i * 0.9, lean=-0.04 * i, rh=(20 - i, 0, 28 + 7.5 * i), lh=(20 - i, 0, 28 + 7.5 * i), squint=0.3), {}, [90, 80, 80, 90, 200][i]))
    rows += [(dict(r1=6, lean=0.20, y=4, z=6, rh=(12, 20, 34), lh=(12, 20, 34), rhr=0.5, lhr=0.5), {}, 45), (dict(r1=6.4, lean=0.30, y=5, z=4, rh=(9, 23, 9.6), lh=(9, 23, 9.6), rhr=0, lhr=0, ly=22, wave=1), {"land": 0}, 130, "slam"), (dict(r1=6.8, wave=2), {"land": 1}, 80), (dict(r1=7.2, wave=3), {"land": 2}, 90), (dict(r1=7.6, wave=0), {"land": 3}, 220), (dict(red=0, r1=8.4, lean=0.10, y=2, z=7, rh=(22, 12, 16), lh=(22, 12, 16), squint=0), {}, 150)]
    return seq(*rows)

# ---------------------------------------------------------------- ブライト（すべてを見通す目）
def bright(p, g):
    sc = Scene(); G = p.get
    sc.mat("robe", "#f4effc", ramp_=[hex2rgb(c) for c in ("#6a5a9c", "#a394cc", "#cfc4ea", "#f0eafb", "#fdfaff", "#ffffff")]); sc.mat("inn", "#b9a4e8", k=1.1); sc.mat("gold", "#f2c14a", k=1.2); sc.mat("skin", "#fff4ee", k=0.8); sc.mat("hair", "#d9ccf4", k=1.05, hair=True); sc.mat("fea", "#ffffff", ramp_=[hex2rgb(c) for c in ("#8a78bc", "#b9a9de", "#dcd2f2", "#f6f1ff", "#ffffff", "#ffffff")]); sc.mat("tip", "#f7cf6a"); sc.mat("glow", "#fff2a0", glow=True)
    f, y, z, lean = G("f", 0), G("y", 0), G("z", 6), G("lean", 0.04)
    T = v3(0, y, z); B = rx(-lean); nk = T + B @ v3(0, 0, 34); tail = T + v3(1.8 * S(f), -3.0 + G("sway", 0), 0)
    # 羽：三対
    op_ = G("wing", 0.0)
    for sd in (1, -1):
        for k, (an, L, bz) in enumerate(((1.02, 36, 1.0), (0.30, 33, -3.0), (-0.42, 25, -7.0))):
            a0 = an + op_ * (0.24 - 0.10 * k) + 0.07 * S(f - k * 0.7); r0 = nk + B @ v3(sd * 3.0, -4.6 - k * 0.6, bz); d = v3(sd * C(a0), -0.34 + 0.1 * op_, S(a0)); d /= np.linalg.norm(d); dn = v3(sd * S(a0) * 0.9, -0.25, -C(a0)); dn /= np.linalg.norm(dn)
            L = L * (0.82 + 0.18 * op_ if op_ >= 0 else 0.82 + 0.3 * op_); n = 6
            for i in range(n - 1, -1, -1):       # 羽の1枚ずつ：付け根は短く、先は長い
                u = (i + 0.4) / n; root = r0 + d * L * u * 0.62; e = root + (d * (0.35 + 0.65 * u) + dn * (1.15 - 0.75 * u)) * L * 0.46
                sc.group(line=0.8, tone=1); m = (root + e) / 2; sc.curve([root, m, e], [2.4, 2.5, 0.6], "fea"); sc.ell(e, 2.6, "tip", op=2)
            sc.group(line=0.9, tone=1); sc.curve([r0, r0 + d * L * 0.36 + v3(0, 0, 1.6), r0 + d * L * 0.70], [2.6, 2.4, 1.2], "fea")
    sc.group(line=1.4, tone=0, k=1.0); sc.bell(tail, nk + v3(0, 0.4, 0), 11.5 + G("flare", 0), 4.4, "robe", bulge=-2.2, flat=0.86, folds=10, depth=0.13, phase=f * 0.35, rag=2.0)
    sc.bell(tail + v3(0, 0, -1), tail + v3(0, 0, 2.6), 30, 30, "gold", op=2); sc.box(T + B @ v3(0, 9, 16), (2.2, 10, 19), "inn", op=2, R=B); sc.box(T + B @ v3(0, 9, 16), (0.7, 10, 19), "gold", op=2, R=B)
    sc.group(line=0.9, tone=0); sc.ell(nk + v3(0, 0, -0.8), (6.8, 5.6, 2.6), "gold")
    for sd, k in ((1, "rh"), (-1, "lh")):
        h = T + v3(*G(k, (2.2, 9.0, 23))) * v3(sd, 1, 1); a = nk + B @ v3(sd * 4.6, 0, -2.6); m = (a + h) / 2 + v3(sd * 3.0, -1.0, -2.4)
        sc.group(line=1.0, tone=0, k=0.8); sc.curve([a, m, h], [2.6, 3.4, 4.0], "robe", k=0.8); d = (h - m) / np.linalg.norm(h - m); sc.limb(h - d * 0.4, h + d * 1.2, 4.2, 4.2, "gold"); sc.cut(d, h + d * 0.6); sc.group(line=0.6, tone=0); sc.ell(h + d * 2.0, (1.8, 1.8, 2.2), "skin")
    # うしろの大きな目
    e = G("eye", 0.0); ec = nk + B @ v3(0, -7.6, -6.0)
    sc.group(line=0.9, tone=0); sc.ell(ec, (8.4, 3.4, 8.4), "gold")
    bigeye(sc, ec + v3(0, -1.6, 0), (0, -1, 0.10), 6.4, iris="#ff9a3c", size=0.56, white="#fffaf0")
    hc = nk + B @ v3(0, 0.8, 7.6)
    with sc.at(rx(-lean * 0.4 + G("nod", 0)), hc):
        sc.group(line=1.1, tone=0, k=1.0); sc.ell((0, -1.2, 0.8), (7.0, 6.8, 7.4), "hair")
        for sd in (1, -1):
            lock(sc, (sd * 4.6, -0.6, 2.0), (sd * 7.0, -1.0 + G("sway", 0) * 0.4, -17.0 + S(f)), 3.4, "hair", (sd * 1.0, 0.4, 0), r1=1.0, line=0.8)
            lock(sc, (sd * 3.0, -4.6, 1.0), (sd * 3.6, -6.0 + G("sway", 0) * 0.6, -12.0), 3.6, "hair", (sd * 0.6, -1.0, 0), r1=1.2, line=0.8)
        sc.group(line=0.7, tone=0); sc.ell((0, 1.8, -0.8), (5.5, 5.0, 6.2), "skin")
        lock(sc, (0.6, 3.6, 7.0), (4.8, 5.6, 0.8), 2.6, "hair", (0.8, 1.0, 0.6), r1=0.8); lock(sc, (-0.6, 3.6, 7.0), (-4.8, 5.6, 0.8), 2.6, "hair", (-0.8, 1.0, 0.6), r1=0.8)
        if e < 0.5: eyes(sc, 2.6, 6.2, -1.0, ["K..K", ".KK."], {"K": "#6a4a8c"}, ["K.", ".K"], lim=9)
        else: eyes(sc, 2.6, 6.2, -0.6, ["GGG", "GWG", "GGG"], {"G": "#ffb13c", "W": "#ffffff"}, ["GG", "WG"], lim=9)
        decal(sc, (0, 6.4, -4.6), (0, 1, 0), ["RR"] if e < 0.5 else ["RR", "RR"], {"R": "#d88aa8"}, ["R"], lim=9); decal(sc, (0, 6.6, 2.8), (0, 1, 0), [".G.", "GGG", ".G."], {"G": "#f2c14a"}, ["G", "G"], lim=9)
    # 頭のうしろの光の輪
    c = hc + B @ v3(0, -6.0, 6.0); sp = G("spin", 0); r = 12.4 + G("halo", 0)
    sc.group(line=0.7, tone=1); ring(sc, c, r, 1.25, "gold", rx(math.pi / 2), n=28)
    for i in range(16): a = i / 16 * TAU + sp; L = r + (7.0 if i % 2 == 0 else 4.0); sc.group(line=0.6, tone=1); sc.limb(c + v3(S(a) * (r + 0.6), 0, C(a) * (r + 0.6)), c + v3(S(a) * L, 0, C(a) * L), 1.5, 0.3, "gold")
    b = G("beam", 0)
    if b:            # 空から落ちる光の槍（先を細くして、体をかくさない高さに）
        for i, (x, yy) in enumerate(((0, 44), (-32, 24), (32, 24))):
            w = [0, 1.2, 5.4, 4.0, 1.6][b] * (1.0 if i == 0 else 0.7); q = v3(x, yy + y, 0)
            sc.group(line=9, tone=2); sc.limb(q + v3(0, 0, 1), q + v3(0, 0, 62 if i == 0 else 50), w, 0.4, "glow"); sc.group(line=0.6, tone=1); ring(sc, q + v3(0, 0, 1), w + 3 + b, 1.0, "gold", np.eye(3), n=18)
    return sc
def bright_idle(): return loop(10, 140, lambda f, i: dict(f=f, z=6 + 1.6 * S(f), wing=0.12 * S(f - 0.5), spin=f / 8, nod=0.05 * S(f - 0.8), rh=(2.2, 9.0, 23 + 0.4 * S(f)), lh=(2.2, 9.0, 23 + 0.4 * S(f))))
def bright_walk(): return loop(10, 100, lambda f, i: dict(f=f, z=7 + 1.8 * S(f), wing=0.30 * S(f), spin=f / 8, lean=0.16, sway=-4.0, rh=(6, 8, 21), lh=(6, 8, 21)))
def bright_attack():
    """目をあけ、羽をいっぱいに広げて、光の柱を落とす。"""
    return seq((dict(f=0, rh=(2.2, 9, 23), lh=(2.2, 9, 23)), {}, 120), (dict(f=0.8, z=3.6, lean=0.14, wing=-0.5, nod=-0.12, spin=0.1), {}, 180), (dict(f=1.6, z=12, lean=-0.08, wing=1.0, nod=0.14, eye=1, rh=(13, 5, 36), lh=(13, 5, 36), flare=1.6, halo=2, spin=0.4), {}, 90), (dict(f=2.4, z=13, wing=1.15, spin=0.8, beam=1), {}, 130), (dict(f=3.2, z=13.4, wing=1.05, spin=1.2, beam=1), {}, 130), (dict(f=4.0, z=13, wing=1.15, spin=1.6, beam=1), {}, 130),
               (dict(f=4.6, z=11, lean=0.10, rh=(10, 12, 20), lh=(10, 12, 20), beam=2, halo=3, wing=0.8), {}, 120, "slam"), (dict(f=5.2, beam=3), {}, 100), (dict(f=5.8, beam=4), {}, 90), (dict(f=6.4, beam=0, wing=0.5, halo=0), {}, 180), (dict(f=7.2, z=7, lean=0.04, eye=0, nod=0, wing=0.0, flare=0, rh=(4, 9, 22), lh=(4, 9, 22)), {}, 160))
