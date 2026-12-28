"""髪・ひげ・ぼうし・服の部品（モック）。髪は「大きなふさ」を、つむじから外へ重ねる。細い筋は描かない。"""
import math
import numpy as np
from dotkit import *
from body import *

F = dict(line=1.0, tone=1)

def lock(sc, root, tip, r0, mat, bow=(0, 0, 0), r1=0.35, n=4, line=0.7, tone=1):
    """髪のふさ：根もとが太く、先が細い、曲がったかたまり。1ふさが1組なので、ふさの間に線が入る。"""
    sc.group(line=line, tone=tone, k=0.5)
    root, tip, bow = v3(*root), v3(*tip), v3(*bow)
    pts, rs = [], []
    for i in range(n + 1):
        t = i / n
        pts.append(root + (tip - root) * t + bow * math.sin(t * math.pi))
        rs.append(r0 * (1 - t) ** 0.75 + r1 if i < n else r1)
    sc.curve(pts, rs, mat, k=0.5)

def cap(b, mat, grow=(0.8, 0.5, 0.6), fr=(0, 3.2, 0.8), slope=-0.42, back=-0.8):
    """頭をおおう土台。前は fr を通る面で切る（顔を出す）。"""
    sc, r = b.sc, b.hr
    sc.group(line=0.9, tone=0, k=1.0)
    sc.ell((0, back, 1.0), (r[0] + grow[0], r[1] + grow[1], r[2] + grow[2]), mat)
    sc.cut((0, 0.9, slope), fr)

def hair_mop(b, mat):
    """ぼさぼさの、くせっ毛。"""
    sc, bo, sw = b.sc, b.p["bounce"], b.p["swayx"] * 0.25
    dz = -bo
    with b.headf():
        cap(b, mat)
        z = 5.6 + bo * 0.3
        lock(sc, (-2.0, 2.4, z), (-6.6 + sw, 3.6, 0.4 + dz), 2.6, mat, (-0.6, 1.5, 0.5), **F)
        lock(sc, (-0.6, 3.0, z), (-2.4 + sw, 7.6, 0.4 + dz), 2.6, mat, (0, 1.5, 0.8), **F)
        lock(sc, (1.6, 3.0, z), (2.2 + sw, 7.4, 1.6 + dz), 2.5, mat, (0.4, 1.5, 0.8), **F)
        lock(sc, (2.8, 2.0, z), (6.7 + sw, 3.4, 0.0 + dz), 2.6, mat, (0.7, 1.3, 0.5), **F)
        for sd in (1, -1):
            lock(sc, (sd * 5.6, -0.6, 3.0), (sd * 7.6 + sw, 0.2, -4.2 + dz), 2.4, mat, (sd * 0.9, 0, 0), **F)
            lock(sc, (sd * 5.2, -3.4, 2.6), (sd * 8.2 + sw, -4.6, -4.0 + dz), 2.8, mat, (sd * 0.6, -0.6, 0), **F)
        lock(sc, (-2.4, -5.0, 2.0), (-4.4 + sw, -8.0, -5.4 + dz), 3.0, mat, (0, -1.0, 0), **F)
        lock(sc, (2.4, -5.0, 2.0), (4.2 + sw, -8.2, -5.0 + dz), 3.0, mat, (0, -1.0, 0), **F)
        lock(sc, (0, -5.2, 2.4), (0.2 + sw, -8.6, -6.2 + dz), 3.0, mat, (0, -1.2, 0), **F)
        lock(sc, (0.4, -0.6, 6.0), (4.0 + sw * 1.5, -3.2, 10.8 + bo * 1.2), 2.0, mat, (-0.6, 0, 0.8), **F)
        lock(sc, (-0.8, -1.2, 5.8), (-3.8 + sw * 1.5, -4.4, 9.2 + bo), 1.9, mat, (0.4, 0, 0.7), **F)

def hair_part(b, mat, side=1, length=-4.6, tips=0.0):
    """分け目のある、なめらかな髪。前髪は分け目から左右の2つの大きなふさ。"""
    sc, bo, sw = b.sc, b.p["bounce"], b.p["swayx"] * 0.25
    dz = -bo * 0.8
    with b.headf():
        cap(b, mat, grow=(0.7, 0.6, 0.6), fr=(0, 3.0, 1.6))
        s = side
        lock(sc, (s * 2.0, 2.2, 6.2), (-s * 6.8 + sw, 3.8, 0.6 + dz), 2.9, mat, (-s * 1.0, 2.8, 1.0), **F)
        lock(sc, (s * 2.4, 2.0, 6.2), (s * 7.0 + sw, 3.2, 0.2 + dz), 2.4, mat, (s * 0.6, 1.8, 0.6), **F)
        for sd in (1, -1):
            lock(sc, (sd * 6.0, -0.6, 2.6), (sd * (7.2 + tips) + sw, 0.6, length + dz), 2.2, mat, (sd * 1.0, 0, 0), r1=0.7, **F)
        b_(b, mat, length, dz, sw)

def b_(b, mat, length, dz, sw, w=1.0):
    """後ろ髪：3つの大きなふさ。"""
    sc = b.sc
    for x in (-1, 1, 0):
        lock(sc, (x * 3.6, -4.2, 2.4), (x * 5.0 * w + sw, -7.4 + abs(x) * 1.2, length - (0.8 if x == 0 else 0) + dz), 3.3, mat, (x * 0.6, -1.0, 0), r1=0.9, **F)

def hair_tail(b, mat, tie, long=9.0, high=2.6):
    """高い所で結んだ髪。歩くと、おくれてゆれる。"""
    sc, p = b.sc, b.p
    with b.headf():
        sc.group(line=0.8, tone=0, k=0.6)
        sc.ell((0, -7.0, high), (1.9, 1.6, 1.9), tie)
    q = b.headc + b.HR @ v3(0, -8.2, high + 0.6)
    e = q + v3(p["swayx"] * 1.6, -3.4 + p["sway"] * 0.7, -long + abs(p["sway"]) * 0.5 - p["bounce"] * 1.4)
    m = (q + e) / 2 + v3(p["swayx"] * 0.4, -2.2, 1.8 - p["bounce"] * 0.4)
    sc.group(line=1.0, tone=0, k=0.8)
    sc.curve([q, (q + m) / 2 + v3(0, -0.6, 0.9), m, (m + e) / 2 + v3(0, -0.2, 0), e], [1.7, 2.7, 2.9, 2.1, 0.5], mat, k=0.8)

def braids(b, mat, tie, long=9.0):
    """左右のおさげ。3つの玉を重ねて、編み目に見せる。"""
    sc, p = b.sc, b.p
    for sd in (1, -1):
        q = b.headc + b.HR @ v3(sd * 7.4, -1.2, -3.2)
        for i in range(3):
            t = i / 2
            sc.group(line=0.6, tone=1)
            sc.ell(q + v3(sd * 0.8 + p["swayx"] * 0.4 * t, 1.2 + p["sway"] * 0.3 * t, -t * 5.6 - p["bounce"] * 0.6 * t), (1.9 - 0.25 * i, 1.8 - 0.2 * i, 1.7), mat)
        sc.group(line=0.6, tone=1)
        sc.ell(q + v3(sd * 0.8 + p["swayx"] * 0.4, 1.2 + p["sway"] * 0.3, -7.4 - p["bounce"] * 0.6), (1.2, 1.2, 0.9), tie)
        lock(sc, q + v3(sd * 0.8 + p["swayx"] * 0.4, 1.2 + p["sway"] * 0.3, -7.8 - p["bounce"] * 0.6), q + v3(sd * 1.2 + p["swayx"] * 0.6, 1.2 + p["sway"] * 0.4, -10.4 - p["bounce"] * 0.8), 1.3, mat, **F)

def hair_crop(b, mat, up=1.0):
    """短い髪。前だけ少し立てる。"""
    sc, bo, sw = b.sc, b.p["bounce"], b.p["swayx"] * 0.2
    with b.headf():
        cap(b, mat, grow=(0.5, 0.4, 0.4), fr=(0, 3.4, 2.4), slope=-0.5)
        for i, x in enumerate((-4.6, -1.8, 1.4, 4.4)):
            lock(sc, (x * 0.6, 1.6, 5.0), (x * 1.25 + sw, 6.6 - abs(x) * 0.5, 4.8 + up * (1.6 if i % 2 else 0.4) + bo * 0.4), 2.3, mat, (0, 0.6, 1.6), **F)
        for sd in (1, -1):
            lock(sc, (sd * 5.8, -0.8, 2.6), (sd * 7.6, 0.8, -2.2), 1.9, mat, (sd * 0.5, 0, 0), **F)
        for x in (-3.0, 3.0, 0):
            lock(sc, (x, -4.4, 1.4), (x * 1.3, -7.4, -4.2 - bo * 0.4), 2.7, mat, (0, -0.7, 0), **F)

def hair_back(b, mat):
    """後ろへなでつけた髪（おでこを出す）。"""
    sc, bo = b.sc, b.p["bounce"]
    with b.headf():
        cap(b, mat, grow=(0.6, 0.6, 0.7), fr=(0, 2.6, 3.2), slope=-0.55)
        for x in (-3.8, 0.4, 4.0):
            lock(sc, (x * 0.9, 3.6, 4.6), (x * 1.3, -4.0, 6.6 + bo * 0.4), 2.3, mat, (0, 0.6, 2.4), r1=1.2, **F)
        for sd in (1, -1):
            lock(sc, (sd * 5.8, 0.6, 1.8), (sd * 7.8, -3.2, -3.4 - bo * 0.4), 2.0, mat, (sd * 0.6, 0.6, 0), **F)
        for x in (-3.0, 3.0, 0):
            lock(sc, (x, -4.6, 1.4), (x * 1.3, -7.8, -4.6 - bo * 0.5), 2.8, mat, (0, -0.7, 0), **F)

def beard(b, mat, long=0.0, full=True):
    """ひげ。口のまわりは、2つのふさの口ひげ。"""
    sc, bo = b.sc, b.p["bounce"]
    with b.headf():
        r = b.hr
        if full:
            sc.group(line=0.8, tone=1, k=1.0)
            sc.ell((0, 2.6, -5.6 - long * 0.25), (r[0] * 0.74, r[1] * 0.66, 3.0 + long * 0.35), mat)
            sc.cut((0, 0.25, 1), (0, 6, -3.9))
            if long > 0:
                for x in (-2.0, 2.0, 0):
                    lock(sc, (x, 4.4, -5.8), (x * 0.5, 5.6, -8.0 - long - bo * 0.5 - (0.8 if x == 0 else 0)), 2.4, mat, (0, 1.0, 0), **F)
        for sd in (1, -1):
            lock(sc, (sd * 0.5, r[1] * 0.94, -3.9), (sd * 4.0, r[1] * 0.62, -5.0), 1.15, mat, (0, 0.7, 0.2), r1=0.5, line=0.5, tone=1)

def skirt(b, mat, z=2.0, r0=7.0, r1=4.2, folds=8, depth=0.10, hem=None, top=2.4, flat=0.88, bulge=0.8):
    sc, p = b.sc, b.p
    sc.group(line=1.2, tone=0, k=0.0)
    mv = (p["rf"][1] + p["lf"][1]) * 0.12
    bot = v3(p["x"] * 0.5 + p["swayx"] * 0.7, p["y"] * 0.7 + mv + p["sway"] * 0.35, z - p["bounce"] * 0.4 + p["z"])
    spread = abs(p["rf"][1] - p["lf"][1]) * 0.10
    sc.bell(bot, b.hipc + v3(0, 0, top), r0 + spread + p["flare"] * 0.5, r1, mat, bulge=bulge, flat=flat, folds=folds, depth=depth, phase=0.3 + p["swayx"] * 0.25)
    if hem:
        sc.bell(bot - v3(0, 0, 1), bot + v3(0, 0, 1.7), 14, 14, hem, op=2)

def apron(b, mat, z0=-6.0, w=3.2):
    """前かけ（今の組の前だけを塗りかえる）。"""
    b.sc.ell(b.hipc + v3(b.p["swayx"] * 0.3, 6.4, z0 * 0.45), (w, 5.0, 6.4), mat, op=2)

def belt(b, mat, z=0.6, h=1.6, r=4.7, buckle=None):
    sc = b.sc
    with b.chest():
        sc.group(line=0.8, tone=1)
        s = b.s
        sc.bell((0, 0, z * s), (0, 0, (z + h) * s), r * s * b.w / (4.5 * s), r * s * b.w / (4.5 * s) - 0.05, mat, flat=0.82)
        if buckle:
            sc.ell((0, r * 0.82, (z + h / 2) * s), (1.2, 1.0, 1.0), buckle, op=2)

def scarf(b, mat, tail=0.0, r=2.0, ring=4.0, dz=0.0, trail_side=-1):
    """首に巻いた布。tail は後ろへなびく長さ。"""
    sc, p = b.sc, b.p
    n = b.neck + v3(0, 0.2, 0.2 + dz)
    sc.group(line=1.0, tone=0, k=1.4)
    for a in range(12):
        t = a / 12 * math.tau
        sc.ell(n + b.R @ v3(math.sin(t) * ring * 1.1, math.cos(t) * ring, 0.35 * math.cos(t * 2)), r, mat)
    if tail:
        for k, dx in ((0, 0), (1, 1.8)):
            q = n + b.R @ v3(trail_side * (1.6 + dx), -ring - 0.6, 0)
            L = tail * (1 - 0.25 * k)
            e = q + v3(p["swayx"] * 1.6 + trail_side * 1.0, p["sway"] * 1.9 - 1.6, -L + min(L * 0.7, abs(p["sway"]) * 1.5) - p["bounce"] * 1.2)
            m = (q + e) / 2 + v3(p["swayx"] * 0.4, -1.4, 0.9)
            sc.group(line=1.0, tone=0, k=0.6)
            sc.curve([q, (q + m) / 2, m, (m + e) / 2, e], [1.5, 1.6, 1.6, 1.5, 1.1], mat, k=0.6)
