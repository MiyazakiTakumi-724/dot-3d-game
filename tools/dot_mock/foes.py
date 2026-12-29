"""敵とボス（モック）。形は一目で分かる1つの特徴を大きく。"""
import math
import numpy as np
from dotkit import *
from body import *
from parts import *
from anim import TAU

# ---------------------------------------------------------------- スライム
def slime(p, g):
    """つぶれて、のびて、はねる。sq はつぶれ具合（正で平たく）。"""
    sc = Scene()
    sc.mat("body", "#e2574c", k=1.1); sc.mat("core", "#8f2338"); sc.mat("shine", "#fff2e0", flat=True); sc.mat("foot", "#b93a44")
    sq, up, lean = p.get("sq", 0), p.get("up", 0), p.get("lean", 0)
    sx = 1 + sq * 0.38
    sz = 1 / (sx * sx) if sq > 0 else 1 - sq * 0.42
    if sq < 0: sx = 1 + sq * 0.20
    sc.T = v3(0, p.get("y", 0), up)
    R = rx(-lean)
    sc.group(line=1.2, tone=0, k=3.0)
    h = 9.0 * sz
    with sc.at(R, (0, 0, 0)):
        sc.ell((0, 0, h * 0.72), (9.6 * sx, 9.2 * sx, h), "body")
        sc.ell((0, 0, 2.6), (10.4 * sx, 10.0 * sx, 3.0), "body")
        sc.cut((0, 0, -1), (0, 0, 0.2))
        # てっぺんの しずく
        w = p.get("tip", 0)
        sc.ell((w * 0.7, -0.6 - p.get("tipy", 0) * 0.5, h * 1.62), (3.4, 3.2, 3.2), "body")
        sc.group(line=9, tone=0, k=1.0)
        sc.curve([(w * 0.7, -0.6 - p.get("tipy", 0) * 0.5, h * 1.66), (w, -1.4 - p.get("tipy", 0), h * 1.66 + 4.4)], [2.6, 0.7], "body", k=1.0)
        sc.group(line=9, tone=2)
        sc.ell((3.8 * sx, 4.4 * sx, h * 1.26), (2.4, 1.6, 1.7), "shine")
    eyez = h * 0.72 + 0.6
    blink = p.get("blink", 0); mouth = p.get("mouth", 0)
    def fn(s, X, Y, D, face_, lim):
        for sd in (1, -1):
            q = sc_pt(sd * 3.6 * sx, 9.2 * sx * 0.93, eyez)
            x, y, d = project(q, s.yaw, s.cx, s.cy)
            n = math.cos(s.yaw) * 0.93 + math.sin(s.yaw) * -sd * 0.0
            nx = (sd * 0.38, 0.92)
            f = nx[0] * math.sin(s.yaw) + nx[1] * math.cos(s.yaw)
            if f < 0.05: continue
            wd = 2 if f > 0.35 else 1
            x0, y0 = int(math.floor(x - wd / 2 + .5)), int(math.floor(y))
            for k in range(wd):
                for j in (range(-2, 2) if not blink else (0,)):
                    px(s, x0 + k, y0 + j, "#3a1020", d, 5)
            if not blink: px(s, x0, y0 - 2, "#ffffff", d, 5)
        x, y, d = project(sc_pt(0, 9.4 * sx, eyez - 4.0), s.yaw, s.cx, s.cy)
        if math.cos(s.yaw) > 0.3:
            x0, y0 = int(math.floor(x)), int(math.floor(y))
            if mouth:
                for dx in (-1, 0, 1):
                    for j in range(mouth): px(s, x0 + dx, y0 + j - 1, "#5a1428", d, 5)
            else:
                px(s, x0 - 1, y0 - 1, "#5a1428", d, 5); px(s, x0, y0, "#5a1428", d, 5); px(s, x0 + 1, y0 - 1, "#5a1428", d, 5)
    T = sc.T.copy()
    sc_pt = lambda x, y, z: R @ v3(x, y, z) + T
    sc.stamps.append((fn, T, None, 5))
    if "land" in g:
        from hero import dust
        dust(sc, v3(0, p.get("y", 0), 0), g["land"], 8.0)
    return sc

def slime_idle():
    return [(dict(sq=0.10 * math.sin(i / 8 * TAU), tip=0.6 * math.sin(i / 8 * TAU - 1), tipy=0.6, blink=i == 6), {}, 120, None) for i in range(8)]
def slime_hop():
    return [(dict(sq=0.35, tip=0, tipy=-0.6), {}, 90, None), (dict(sq=0.62, tip=0, tipy=-1.4), {}, 110, None),
            (dict(sq=-0.55, up=4, lean=0.18, tipy=2.0), {}, 50, None), (dict(sq=-0.30, up=10, lean=0.10, tipy=1.6), {}, 70, None),
            (dict(sq=-0.05, up=12, tipy=0.2), {}, 80, None), (dict(sq=-0.28, up=7, lean=-0.06, tipy=-1.2), {}, 60, None),
            (dict(sq=0.75, tipy=-0.8, tip=0.6), {"land": 0}, 90, None), (dict(sq=0.30, tipy=0.8, tip=-0.8), {"land": 1}, 70, None),
            (dict(sq=-0.14, tipy=0.4, tip=0.5), {"land": 2}, 80, None), (dict(sq=0.04, tipy=0.5), {}, 120, None)]

# ---------------------------------------------------------------- ゴブリン
def goblin(p, g):
    b = Body(p, leg=6.4, torso=7.4, w=4.4, head=(7.6, 6.8, 5.9), skin="#b7c24e", hunch=0.26)
    sc = b.sc
    for m in ("skin", "face"):
        sc.mats[sc.names[m]]["ramp"] = [hex2rgb(c) for c in ("#33402c", "#4d6b34", "#6f913a", "#9dbd4b", "#c5da66", "#e4f094")]
    sc.mat("cloth", "#8a4b3a"); sc.mat("strap", "#5a3a34"); sc.mat("claw", "#96a03c"); sc.mat("wood", "#a5713f"); sc.mat("wood2", "#7b4f30"); sc.mat("bone", "#f1e6c8"); sc.mat("tuft", "#3b2c3c", hair=True)
    b.legs("skin", "claw", r=1.9, gap=2.8)
    b.trunk("skin", belly=1.18)
    with b.chest():
        sc.ell((0, 0, -1.0), (9, 9, 4.4), "cloth", op=2)
    skirt(b, "cloth", z=4.4, r0=6.2, r1=5.0, folds=6, depth=0.12, top=1.6, bulge=0.2)
    for sd in (1, -1):
        b.arm(sd, "skin", r=1.65, hand_r=2.1, cuff="strap")
    club(b, v3(*g.get("club", (0.35, 0.8, 0.35))))
    b.p["blink"] = 3
    b.head(ears=False, eye_z=-0.6, eye_x=3.4)
    gob_face(b)
    fl = p["bounce"]
    with b.headf():
        for sd in (1, -1):   # 大きな耳：歩くと上下する
            sc.group(line=0.9, tone=0, k=0.5)
            sc.curve([(sd * 6.0, -0.4, 0.6), (sd * 10.2, -1.6, 2.6 - fl * 0.8), (sd * 14.0, -3.2, 3.0 - fl * 1.8)], [2.5, 2.2, 0.4], "skin", k=0.6)
            sc.ell((sd * 9.6, 1.6, 1.8 - fl * 0.8), (3.0, 1.6, 0.9), "cloth", op=2)
        sc.group(line=0.8, tone=0)      # 鼻
        sc.limb((0, 6.0, -0.8), (0, 9.4, -2.6), 1.7, 1.2, "skin")
        lock(sc, (0, 1.0, 5.0), (0.6, -5.0, 9.6 + fl), 2.0, "tuft", (0, 1.0, 1.4), **F)
        lock(sc, (0, -1.6, 4.6), (-0.6, -8.0, 6.6 + fl), 1.8, "tuft", (0, 0, 1.6), **F)
    if "dust" in g:
        from hero import dust
        dust(sc, v3(0, 17, 0), g["dust"], 3.0)
    return sc

def gob_face(b):
    """つり上がった黄色い目と、下からのきば。"""
    sc = b.sc
    with b.headf():
        E, M = sc.pt((0, 0, 0)), sc.M.copy()
    def fn(s, X, Y, D, face_, lim):
        vis = []
        for sd in (1, -1):
            n = M @ v3(sd * 0.48, 0.88, 0)
            f = n[0] * math.sin(s.yaw) + n[1] * math.cos(s.yaw)
            if f < 0.10: continue
            x, y, d = project(E + M @ v3(sd * 3.4, 6.3, 0.2), s.yaw, s.cx, s.cy)
            vis.append((x, y, d, f, sd))
        for x, y, d, f, sd in vis:
            inn = 1 if sd > 0 else -1     # 鼻のある側（画面で右手は左に見える）
            wd = 3 if f > 0.6 else 2
            x0, y0 = int(math.floor(x)), int(math.floor(y))
            for k in range(wd):
                xx = x0 + (k - 1) * inn
                px(s, xx, y0, "#ffe04a", d, 5); px(s, xx, y0 + 1, "#ffb52e", d, 5)
                px(s, xx, y0 - 1 - (1 if k == 0 else 0), "#3b2230", d, 5)
            px(s, x0 + (wd - 2) * inn, y0, "#3b1020", d, 5); px(s, x0 + (wd - 2) * inn, y0 + 1, "#3b1020", d, 5)
        # 横に広い口と、両はしの短いきば
        x, y, d = project(E + M @ v3(0, 6.6, -3.0), s.yaw, s.cx, s.cy)
        f = math.cos(s.yaw)
        if f > 0.25:
            x0, y0, hw = int(math.floor(x)), int(math.floor(y)), 3 if f > 0.8 else 2
            for k in range(-hw, hw + 1): px(s, x0 + k, y0, "#4a1c28", d, 5)
            for k in (-hw + 1, hw - 1): px(s, x0 + k, y0, "#fff3d2", d, 5)
    sc.stamps.append((fn, E, None, 5))

def club(b, d):
    sc = b.sc
    d = d / np.linalg.norm(d)
    h = b.hand[1]
    sc.group(line=0.8, tone=0, k=0.8)
    sc.curve([h - d * 2.4, h + d * 4, h + d * 9, h + d * 12.4], [0.9, 1.3, 2.9, 2.6], "wood", k=1.0)
    sc.ell(h + d * 8.0, 3.4, "wood2", op=2)
    sd = np.cross(d, v3(0.3, 0.2, 1)); sd /= np.linalg.norm(sd); n = np.cross(sd, d)
    for a, t in ((0, 9.0), (2.1, 10.6), (4.2, 9.6), (1.0, 11.6), (3.4, 7.6)):
        u = sd * math.cos(a) + n * math.sin(a)
        sc.group(line=0.5, tone=1)
        sc.limb(h + d * t + u * 2.2, h + d * t + u * 4.2, 0.9, 0.3, "bone")

def goblin_attack():
    st = pose(rh=(2.4, 2.4, -4.6), lh=(2.4, 1.6, -5.0), sink=0.6)
    return [(st, {"club": (0.35, 0.8, 0.35)}, 160, None),
            (pose(twist=-0.6, lean=-0.30, sink=0.2, y=-1.0, rh=(2.0, -2.0, 7.6), lh=(4.6, 4.0, 0.6), rf=(0.8, -2.4, 0), lf=(-0.6, 3.6, 2.2), bounce=1.2, nod=-0.2, side=-0.10), {"club": (0.2, -0.75, 0.7)}, 70, None),
            (pose(twist=-0.8, lean=-0.42, sink=0.8, y=-2.0, rh=(1.4, -3.4, 8.0), lh=(5.0, 4.4, 1.6), rf=(0.8, -2.8, 0), lf=(-0.6, 4.2, 3.0), bounce=0.4, nod=-0.25, side=-0.12), {"club": (0.1, -0.95, 0.35)}, 260, None),
            (pose(twist=0.2, lean=0.40, sink=1.0, y=4.0, up=2.0, rh=(0.6, 7.0, 4.0), lh=(3.4, -3.4, -2.0), rf=(0.8, 4.0, 1.4), lf=(-0.6, -3.6, 1.6), bounce=2.2), {"club": (0, 0.62, 0.8)}, 40, None),
            (pose(twist=0.45, lean=0.70, sink=3.0, y=5.4, rh=(-1.6, 7.6, -4.6), lh=(4.4, -3.8, 0.4), rf=(0.8, 5.6, 0), lf=(-0.6, -4.8, 1.6), bounce=-2.6, nod=-0.2), {"club": (-0.05, 0.93, -0.38), "dust": 0}, 130, "slam"),
            (pose(twist=0.45, lean=0.62, sink=2.8, y=5.4, rh=(-1.6, 7.4, -4.2), lh=(4.0, -3.0, -1.0), rf=(0.8, 5.6, 0), lf=(-0.6, -4.8, 0.6), bounce=0.8, nod=-0.1), {"club": (-0.05, 0.96, -0.24), "dust": 1}, 90, None),
            (pose(twist=0.40, lean=0.55, sink=2.4, y=5.0, rh=(-1.4, 7.0, -4.6), lh=(3.4, -1.6, -3.0), rf=(0.8, 5.0, 0), lf=(-0.6, -4.4, 0), bounce=-0.3), {"club": (-0.05, 0.96, -0.26), "dust": 2}, 200, None),
            (pose(twist=0.1, lean=0.2, sink=1.2, y=2.0, rh=(1.6, 4.0, -5.0), lh=(2.6, 0.6, -5.0), rf=(0.4, 2.0, 0), lf=(-0.4, -1.6, 0)), {"club": (0.2, 0.9, 0.0)}, 110, None)]

# ---------------------------------------------------------------- 狼
def wolf(p, g):
    """p：ph 走りの位相（0〜1、None で立つ）・low 低く構える・jaw 口の開き・y・up・pitch"""
    sc = Scene()
    sc.mat("fur", "#8d95ab", k=1.15, hair=True); sc.mat("dark", "#565d7a", k=1.1, hair=True); sc.mat("belly", "#e6e4ea", k=0.9, hair=True); sc.mat("nose", "#2b2436"); sc.mat("mouth", "#c04a56"); sc.mat("tooth", "#fff7e6", flat=True)
    ph, low, jaw = p.get("ph"), p.get("low", 0.0), p.get("jaw", 0.0)
    pitch, y0, up = p.get("pitch", 0.0), p.get("y", 0.0), p.get("up", 0.0)
    run = ph is not None
    f = (ph or 0) * TAU
    arch = p.get("arch", 0.9 * math.sin(f) if run else 0.0)      # 背中の のびちぢみ
    st = p.get("stretch", 1.0 + (0.13 * math.cos(f) if run else 0))
    sc.T = v3(0, y0, up)
    H = 9.6 - low
    P0 = rx(-pitch)
    c = v3(0, 0, H)
    def T(q): return c + P0 @ v3(*q)
    hip, mid, sho = T((0, -7.0 * st, 0.2)), T((0, -0.6, 0.4 + arch * 1.6)), T((0, 5.6 * st, 1.0))
    # 足4本：後ろと前で位相をずらす（駆け足）
    for sd in (1, -1):
        for fr in (0, 1):
            root = (sho if fr else hip) + v3(sd * (2.7 if fr else 2.9), 0.4 if fr else 0, -0.8)
            if run:
                a = f + (0.4 if sd > 0 else 0.0) + (math.pi * 0.9 if fr else 0)
                fy, fz = 7.0 * math.cos(a), max(0.0, -math.sin(a)) * 4.6
                foot = v3(root[0] + sd * 0.2, root[1] + fy + (0.8 if fr else -0.4), fz + 0.9 - min(0, up * 0))
            else:
                q = p.get("legs", {}).get((fr, sd), (0, 0))
                foot = v3(root[0] + sd * 0.4, root[1] + (0.6 if fr else -1.0) + q[0], 0.9 + q[1])
            if up > 0.5:
                foot[2] = foot[2]
            kn = (root + foot) / 2 + v3(0, (1.3 if fr else -1.7), 0.3)
            sc.group(line=1.0, tone=0, k=0.8)
            sc.limb(root, kn, 2.4 if not fr else 2.1, 1.5, "fur"); sc.limb(kn, foot, 1.5, 1.05, "belly")
            sc.ell(foot + v3(0, 0.9, -0.1), (1.35, 1.9, 0.95), "belly")
    sc.group(line=1.2, tone=0, k=2.4)
    sc.ell(hip, (3.9, 4.4, 3.8), "fur"); sc.ell(mid, (3.6, 5.6, 3.5), "fur"); sc.ell(sho, (4.4, 5.0, 4.6), "fur")
    sc.ell((hip + sho) / 2 + v3(0, 0, -4.6), (4, 12, 3.4), "belly", op=2)
    sc.ell((hip + sho) / 2 + v3(0, 0, 5.2), (2.8, 13, 3.0), "dark", op=2)
    # たてがみ
    for i, (x, y, z) in enumerate(((2.8, -1.0, 2.0), (-2.8, -1.0, 2.0), (0, -2.6, 3.6), (3.4, -0.6, -1.4), (-3.4, -0.6, -1.4))):
        lock(sc, sho + v3(x * 0.6, 2.2, z * 0.6 + 1), sho + v3(x * 1.7, y * 1.8 - 1.8, z * 1.35 + 0.4), 2.7, "dark" if z > 0 else "belly", (0, 0, 0.6), **F)
    # 頭
    hp = p.get("hpitch", 0.0) - pitch * 0.5
    hc = sho + P0 @ v3(0, 6.4 + p.get("reach", 0), 4.2 - low * 0.4 + p.get("hz", 0))
    HR = rx(hp)
    with sc.at(HR, hc):
        sc.group(line=1.1, tone=0, k=1.4)
        sc.ell((0, 0, 0), (4.5, 4.3, 3.9), "fur")
        sc.limb((0, 2.8, -0.9), (0, 7.4, -1.5), 2.3, 1.5, "fur")
        sc.ell((0, 5.4, -3.0), (3.6, 5.4, 1.9), "belly", op=2)
        sc.ell((0, 0, 4.4), (2.4, 4, 2.6), "dark", op=2)
        sc.group(line=0.8, tone=1); sc.ell((0, 8.6, -0.8), (1.1, 0.9, 0.9), "nose")
        with sc.at(rx(-jaw), (0, 2.4, -2.4)):
            sc.group(line=0.8, tone=0, k=0.8); sc.limb((0, 0, -0.4), (0, 4.4, -0.8), 1.7, 1.0, "belly")
            if jaw > 0.2: sc.group(line=0.8, tone=1); sc.ell((0, 2.8, 0.5), (1.3, 2.6, 0.5), "mouth")
        if jaw > 0.2:
            for sd in (1, -1): sc.group(line=0.6, tone=1); sc.limb((sd * 1.2, 6.2, -2.3), (sd * 1.2, 6.4, -4.0), 0.7, 0.3, "tooth")
        ear = p.get("ear", 0.0)
        for sd in (1, -1):
            sc.group(line=0.8, tone=0, k=0.4)
            sc.curve([(sd * 2.6, -1.0, 2.6), (sd * (3.3 + ear), -1.6 - ear * 2.4, 7.6 - ear * 2.6)], [1.9, 0.4], "dark", k=0.4)
        for sd in (1, -1): lock(sc, (sd * 3.4, -0.4, -0.6), (sd * 6.0, -2.4, -3.0), 1.9, "belly", (0, 0, 0), **F)
        ey = sc.pt((0, 0, 0)); M = sc.M.copy(); E = ey.copy()
    def fn(s, X, Y, D, face_, lim):
        for sd in (1, -1):
            q = E + M @ v3(sd * 2.7, 3.3, 0.7)
            n = M @ v3(sd * 0.62, 0.78, 0.1)
            if n[0] * math.sin(s.yaw) + n[1] * math.cos(s.yaw) < 0.02: continue
            x, y, d = project(q, s.yaw, s.cx, s.cy); x0, y0 = int(math.floor(x)), int(math.floor(y))
            px(s, x0, y0, "#ffd23c", d, 3); px(s, x0 + (1 if x < s.cx else -1), y0, "#ffd23c", d, 3)
            px(s, x0, y0 - 1, "#2b2436", d, 3); px(s, x0 + (1 if x < s.cx else -1), y0 - 1, "#2b2436", d, 3)
    sc.stamps.append((fn, E, None, 5))
    # しっぽ
    tw, tz = p.get("tail", (0, 0))
    q = hip + v3(0, -3.6, 1.2)
    sc.group(line=1.0, tone=0, k=1.0)
    sc.curve([q, q + v3(tw * 0.4, -3.6, 0.8 + tz * 0.4), q + v3(tw, -7.6, 0.2 + tz), q + v3(tw * 1.4, -11.4, -1.0 + tz * 1.6)], [1.5, 2.6, 2.5, 0.5], "fur", k=1.0)
    sc.ell(q + v3(tw * 1.4, -11.4, -1.0 + tz * 1.6), 3.4, "dark", op=2)
    if "land" in g:
        from hero import dust
        dust(sc, v3(0, y0 + 4, 0), g["land"], 6.0)
    return sc

def wolf_idle():
    return [(dict(low=0.3 * math.sin(i / 6 * TAU), hz=0.5 * math.sin(i / 6 * TAU - 0.8), tail=(1.6 * math.sin(i / 6 * TAU), 0.4), hpitch=0.05), {}, 140, None) for i in range(6)]
def wolf_run():
    out = []
    for i in range(8):
        f = i / 8 * TAU
        out.append((dict(ph=i / 8, up=1.2 + 1.4 * math.sin(f + 0.4), pitch=0.12 * math.cos(f + 0.5), tail=(0, 2.4 - 1.6 * math.sin(f - 0.6)), hz=0.7 * math.sin(f - 0.8), ear=0.6, hpitch=0.06 * math.sin(f)), {}, 60, None))
    return out
def wolf_attack():
    L = lambda a, b, c, d: {(1, 1): a, (1, -1): b, (0, 1): c, (0, -1): d}
    return [(dict(), {}, 120, None),
            (dict(low=3.2, y=-3, pitch=-0.10, tail=(0, 3.4), ear=0.9, hz=-1.2, reach=-0.8, legs=L((3, 0), (2.4, 0), (-1, 0), (-0.4, 0))), {}, 110, None),
            (dict(low=4.0, y=-4.6, pitch=-0.16, tail=(0.8, 4.2), ear=1.0, hz=-1.6, reach=-1.2, jaw=0.15, legs=L((3.6, 0), (3.0, 0), (-1.2, 0), (-0.6, 0))), {}, 240, None),
            (dict(low=-0.6, y=5, up=5, pitch=0.30, stretch=1.3, arch=0.3, tail=(0, -1.0), ear=0.8, jaw=0.7, reach=1.6, legs=L((6, 2.0), (4.6, 3.0), (-6, 0.6), (-5, 0))), {}, 60, None),
            (dict(low=-0.4, y=12, up=6, pitch=0.02, stretch=1.36, arch=0.5, tail=(0, 1.0), ear=0.8, jaw=0.95, reach=2.0, legs=L((6.4, 1.2), (5.0, 2.2), (-6.4, 2.4), (-5.4, 3.2))), {}, 70, None),
            (dict(low=2.6, y=16, pitch=-0.16, stretch=0.96, tail=(0, 3.6), jaw=0.0, reach=1.0, hz=-2.0, hpitch=-0.25, legs=L((2.6, 0), (1.8, 0), (3.0, 1.0), (2.0, 0))), {"land": 0}, 120, "slam"),
            (dict(low=1.6, y=16, pitch=-0.06, tail=(1.4, 2.0), hz=-1.0, hpitch=-0.1, legs=L((1.6, 0), (1.0, 0), (1.6, 0), (1.0, 0))), {"land": 1}, 90, None),
            (dict(low=0.4, y=16, tail=(-1.0, 0.8)), {"land": 2}, 140, None)]

# ---------------------------------------------------------------- 闇の王
def _king_helm(sc):
    sc.group(line=1.2, tone=0, k=1.6)
    sc.ell((0, 0, 0), (9.2, 9.0, 9.6), "arm")
    sc.limb((0, 5.0, 4.0), (0, 8.6, -7.0), 4.4, 3.0, "arm")
    sc.limb((0, -3, 7), (0, -9, 12), 3.0, 0.8, "arm")
    sc.box((0, 9.0, 0.4), (6.6, 4.0, 1.5), "void", op=2)       # 目のすきま
    sc.box((0, 9.6, -4.2), (0.9, 4.0, 4.2), "void", op=2)
    for s_ in (1, -1):
        sc.group(line=1.0, tone=0, k=0.8)
        A = [(s_ * 6.2, -1.0, 5.0), (s_ * 11.0, -2.0, 11.0), (s_ * 13.6, -3.0, 18.5), (s_ * 11.6, -4.0, 27.0)]
        sc.curve(A, [2.2, 1.9, 1.6, 0.5], "ant", k=0.8)
        sc.limb(A[1], (s_ * 18.0, 1.0, 14.0), 1.5, 0.5, "ant"); sc.limb(A[2], (s_ * 20.0, -2.0, 24.0), 1.4, 0.5, "ant"); sc.limb((s_ * 12.6, -2.5, 15), (s_ * 9.4, 3.4, 20.0), 1.3, 0.4, "ant")
def king_helm(p, g):
    """ひとつ残ったかぶと（場面の小物）。"""
    sc = Scene(); sc.mat("arm", "#5a5478", k=1.15); sc.mat("ant", "#e4d6ba"); sc.mat("void", "#130d1c", flat=True)
    with sc.at(rx(0.12), (0, 0, 7.6)): _king_helm(sc)
    return sc
def _crystal_arm(b, g):
    sc, S = b.sc, 2.0
    # 右うで：結晶にのまれている
    b.arm(1, "crys", glove="crys", r=3.0, hand_r=3.0)
    a, h = b.sh[1], b.hand[1]
    for t, u, L, m in ((0.0, (1.2, -0.6, 0.9), 9, "crys"), (0.0, (0.4, -0.9, 1.2), 11, "vio"), (0.0, (1.5, 0.4, 0.3), 7, "vio"), (0.35, (1.2, -0.7, 0.5), 7, "crys"), (0.6, (1.2, 0.2, 0.5), 5, "vio"), (0.0, (0.9, 0.9, 0.9), 7, "crys")):
        u = b.R @ v3(*u); u /= np.linalg.norm(u)
        q = a + (h - a) * t
        sc.group(line=0.9, tone=0, k=0.2)
        sc.limb(q + u * 2.0, q + u * (4.0 + L), 2.3, 0.3, m)
    # 結晶の剣（うでと ひとつ）
    d = v3(*g.get("sword", (0.5, 0.6, -0.62))); d /= np.linalg.norm(d)
    sd = np.cross(d, v3(0, 0, 1)) if abs(d[2]) < 0.95 else v3(1, 0, 0)
    sd /= np.linalg.norm(sd); n = np.cross(sd, d); R = np.stack([sd, d, n], 1)
    LEN = 40.0
    sc.group(line=1.0, tone=0, k=0.4)
    with sc.at(R, h):
        for i, (y, w) in enumerate(((3, 3.6), (9, 4.6), (15, 3.8), (21, 4.4), (27, 3.2), (33, 2.6))):
            sc.box(((0.7 if i % 2 else -0.7), y, 0), (w, 4.6, 1.5), "crys", R=rz(0.10 if i % 2 else -0.10), r=0.4)
        sc.limb((0, 34, 0), (0, LEN + 3, 0), 2.2, 0.4, "crys")
        sc.box((0, 18, 0), (0.9, 18, 3.0), "vio", op=2)
        for y, s_ in ((8, 1), (17, -1), (25, 1)):
            sc.group(line=0.8, tone=0)
            sc.limb((s_ * 3.4, y, 0), (s_ * 7.4, y + 3.6, 0), 1.7, 0.3, "vio")
def _king_eyes(sc, E, M):
    def fn(s, X, Y, D, face_, lim):
        for s_ in (1, -1):
            nn = M @ v3(s_ * 0.36, 0.93, 0)
            if nn[0] * math.sin(s.yaw) + nn[1] * math.cos(s.yaw) < 0.12: continue
            x, y, d = project(E + M @ v3(s_ * 3.4, 8.6, 0.4), s.yaw, s.cx, s.cy); x0, y0 = int(math.floor(x)), int(math.floor(y))
            for k in (0, 1): px(s, x0 + k - 1, y0, "#e9c8ff", d, 6)
            px(s, x0 + (-2 if x < s.cx else 1), y0, "#b46bff", d, 6)
    sc.stamps.append((fn, E, None, 6))
def king(p, g): return _king(p, g)
def king_cloak(p, g): return _king(p, g, "cloak")      # あの夜まで：長い外とう
def king_rest(p, g): return _king(p, g, "rest")        # 剣をはなし、結晶がくずれたあと
def king_empty(p, g): return _king(p, g, "empty")      # 中にだれもいない よろい
def _king(p, g, v=""):
    """闇の王（今日の作り直しの特徴のまま）：枝角のかぶと・黒い結晶の右うで・青いそでの左うで・ちぎれた衣。顔は見せない。"""
    free, hollow = v in ("rest", "empty"), v == "empty"
    S = 2.0
    b = Body(p, leg=10.4, torso=10.0, w=5.0, s=S, head=(9.2, 9.0, 10.2))
    sc = b.sc
    sc.mat("arm", "#5a5478", k=1.15); sc.mat("robe", "#4b3d78", k=1.1); sc.mat("cape", "#5b2a72", k=1.1); sc.mat("in", "#2a1838"); sc.mat("crys", "#332a4c", k=1.3); sc.mat("vio", "#b46bff", glow=True); sc.mat("ant", "#e4d6ba"); sc.mat("sleeve", "#5f83cc"); sc.mat("leather", "#a5693e"); sc.mat("hand", "#f2c890"); sc.mat("void", "#130d1c", flat=True); sc.mat("silver", "#a9aec6")
    b.legs("robe", "arm", r=2.3)
    if not hollow:       # 外とう。いまは、ちぎれている
        sc.group(line=1.6, tone=0, k=0.0)
        bot = v3(p["x"] * 0.5 + p["swayx"] * 2, p["y"] * 0.6 - 4.0 + p["sway"] * 2.2, (1.6 if v == "cloak" else 5.0) - p["bounce"] * 2)
        sc.bell(bot, b.neck + v3(0, -2.0, -1), 17.0 + p["flare"] * 2, 9.6, "cape", bulge=2.0, flat=0.86, folds=11, depth=0.13, phase=p["swayx"] * 0.3, gap=1.05 if v == "cloak" else 1.25, thick=2.2, rag=0.8 if v == "cloak" else 9.0)
    b.trunk("arm")
    skirt(b, "robe", z=5.0, r0=14.5, r1=9.0, folds=9, depth=0.12, top=5.0, flat=0.86, bulge=0.4)
    sc.prims[-1][16 + 4] = 6.0
    sc.ell(b.hipc + v3(0, 14, -6), (3.6, 9, 15), "in", op=2)
    belt(b, "silver", z=0.6, h=1.6, r=4.8)
    with b.chest():       # 胸：紫の光がもれる ひび
        sc.group(line=0.8, tone=1)
        sc.box((0, 8.2, 12.4), (1.1, 1.0, 3.4), "in" if free else "vio", R=rx(0.1), r=0.4)
        sc.box((0, 8.4, 13.4), (3.0, 0.9, 0.9), "in" if free else "vio", R=rx(0.1), r=0.4)
    # 左うで：人のまま
    b.arm(-1, "arm" if hollow else "sleeve", glove="silver" if hollow else "hand", r=2.2, hand_r=2.1, cuff="silver" if hollow else "leather")
    sc.group(line=1.0, tone=0)
    sc.ell(b.sh[-1] + b.R @ v3(-1.4, 0, 1.4), (5.6, 5.8, 4.2), "silver")
    if free:       # 結晶がくずれて、ふつうの うでにもどった
        b.arm(1, "arm", glove="silver", r=2.3, hand_r=2.2, cuff="silver")
        sc.group(line=1.0, tone=0); sc.ell(b.sh[1] + b.R @ v3(1.4, 0, 1.4), (5.6, 5.8, 4.2), "silver")
    else: _crystal_arm(b, g)
    if "charm" in g:       # 左手に にぎった札と、切れた赤いひも
        sc.mat("card", "#e0b070"); sc.mat("cord", "#e2404a"); q = b.hand[-1]
        sc.group(line=0.8, tone=0); sc.box(q + v3(0, 3.0, 4.6), (3.2, 1.2, 4.0), "card", r=0.4); sc.box(q + v3(0, 4.4, 4.6), (1.0, 0.6, 1.8), "cord", op=2)
        sc.group(line=0.7, tone=0); sc.curve([q + v3(0.4, 3.2, -2.0), q + v3(1.4, 3.8, -6.0), q + v3(0.6, 4.0, -10.0)], [1.1, 1.0, 0.8], "cord")
    # かぶと
    with b.headf():
        _king_helm(sc)
        E, M = sc.pt((0, 0, 0)), sc.M.copy()
    if not free: _king_eyes(sc, E, M)
    if "dust" in g:
        from hero import dust
        dust(sc, v3(0, 44, 0), g["dust"], 9.0)
    return sc

def king_idle():
    out = []
    for i in range(8):
        f = i / 8 * TAU
        out.append((pose(rh=(2.6, 2.4, -7.0), lh=(1.6, 1.8, -7.6 - 0.2 * math.cos(f)), sink=0.4 + 0.4 * math.cos(f), sway=0.4 * math.sin(f - 0.8), swayx=0.6 * math.sin(f), nod=0.03 * math.cos(f - 1), rf=(0.4, 0.8, 0), lf=(-0.4, -0.8, 0)), {"sword": (0.42, 0.62, -0.60)}, 150, None))
    return out
def king_attack():
    """剣をふりあげる。左手が、うらから右うでをつかんで止めている。ふりきって、落とす。"""
    G = dict(rh=(1.6, -0.4, 9.4))
    return [(pose(rh=(2.6, 2.4, -7.0), lh=(1.6, 1.8, -7.6), rf=(0.4, 0.8, 0), lf=(-0.4, -0.8, 0)), {"sword": (0.42, 0.62, -0.60)}, 200, None),
            (pose(rh=(2.6, 0.6, 4.0), lh=(-3.0, 2.0, 2.0), twist=-0.15, sink=1.0, lean=0.05, rf=(0.6, 1.4, 0), lf=(-0.6, -1.4, 0), sway=0.6), {"sword": (0.5, -0.1, 0.86)}, 90, None),
            (pose(**G, lh=(-11.0, -3.4, 5.4), twist=-0.2, sink=0.4, lean=-0.16, rf=(0.8, 2.2, 0), lf=(-0.8, -2.2, 0), sway=-0.8, bounce=0.8, nod=0.1), {"sword": (0.36, -0.10, 0.93)}, 160, None),
            (pose(**G, lh=(-11.0, -3.4, 5.4), twist=-0.24, sink=0.9, lean=-0.20, side=-0.05, rf=(0.8, 2.2, 0), lf=(-0.8, -2.2, 0), sway=-0.2, swayx=0.6, nod=0.14), {"sword": (0.42, -0.16, 0.90)}, 120, None),
            (pose(**G, lh=(-11.0, -3.4, 5.4), twist=-0.20, sink=0.4, lean=-0.16, side=0.03, rf=(0.8, 2.2, 0), lf=(-0.8, -2.2, 0), sway=-0.6, swayx=-0.6, nod=0.1), {"sword": (0.34, -0.06, 0.94)}, 120, None),
            (pose(**G, lh=(-11.0, -3.4, 5.4), twist=-0.26, sink=1.2, lean=-0.24, side=-0.05, rf=(0.8, 2.2, 0), lf=(-0.8, -2.2, 0), sway=0.2, swayx=0.6, nod=0.16), {"sword": (0.42, -0.24, 0.88)}, 140, None),
            (pose(rh=(1.2, 6.4, 4.4), lh=(4.4, -2.0, 1.0), twist=0.2, sink=1.0, lean=0.22, y=5, rf=(0.8, 4.4, 0.8), lf=(-0.8, -4.0, 0), sway=-2.6, bounce=1.0, flare=1.0), {"sword": (0.06, 0.80, 0.62), "varc": (1.75, 0.60)}, 50, None),
            (pose(rh=(-0.6, 8.4, -3.8), lh=(4.6, -3.6, -1.0), twist=0.45, sink=3.4, lean=0.46, y=9, rf=(0.8, 7.0, 0), lf=(-0.8, -5.6, 0.6), sway=-3.2, bounce=1.8, flare=2.4), {"sword": (-0.04, 0.98, -0.18), "varc": (1.9, -0.2), "dust": 0}, 170, "slam"),
            (pose(rh=(-0.6, 8.2, -4.0), lh=(4.0, -2.6, -2.6), twist=0.45, sink=3.2, lean=0.42, y=9, rf=(0.8, 7.0, 0), lf=(-0.8, -5.6, 0), sway=-0.6, bounce=-0.8, flare=1.4), {"sword": (-0.04, 0.98, -0.20), "dust": 1}, 90, None),
            (pose(rh=(-0.4, 7.8, -4.4), lh=(3.0, -1.0, -5.0), twist=0.40, sink=2.8, lean=0.36, y=8, rf=(0.8, 6.4, 0), lf=(-0.8, -5.0, 0), sway=0.8), {"sword": (0.0, 0.97, -0.26), "dust": 2}, 260, None),
            (pose(rh=(1.4, 5.0, -5.8), lh=(1.8, 1.0, -7.0), twist=0.1, sink=1.2, lean=0.12, y=4, rf=(0.6, 3.2, 0), lf=(-0.6, -2.4, 0), sway=0.4), {"sword": (0.2, 0.86, -0.46)}, 150, None)]

GOB = dict(rh=(2.4, 2.4, -4.6), lh=(2.4, 1.6, -5.0))
def goblin_idle():
    out = []
    for i in range(6):
        f = i / 6 * TAU
        out.append((pose(rh=(2.4, 2.4, -4.6 + 0.4 * math.sin(f)), lh=(2.4, 1.6, -5.0 - 0.4 * math.sin(f)), sink=0.6 + 0.5 * math.cos(f), bounce=0.7 * math.cos(f - 1.0), nod=0.05 * math.cos(f - 0.7), look=0.12 * math.sin(f)), {"club": (0.35, 0.8, 0.35 + 0.08 * math.sin(f))}, 120, None))
    return out
def goblin_walk():
    from anim import walk
    out = []
    for i, (p, g, ms, fx) in enumerate(walk(8, 75, stride=4.4, lift=3.6, arm=2.6, lean=0.16, hop=1.3)):
        f = i / 8 * TAU
        p.update(rh=(2.6, 2.6 - 1.6 * math.cos(f), -4.4), side=0.13 * math.sin(f), tilt=-0.10 * math.sin(f), bounce=1.4 * math.cos(2 * f - 2.0))
        out.append((p, {"club": (0.35, 0.8, 0.30 + 0.14 * math.cos(2 * f - 1))}, ms, fx))
    return out
def king_walk():
    from anim import walk
    out = []
    for i, (p, g, ms, fx) in enumerate(walk(8, 130, stride=4.2, lift=2.2, arm=2.0, lean=0.06, hop=0.7)):
        f = i / 8 * TAU
        p.update(rh=(2.6, 2.0, -7.0))
        out.append((p, {"sword": (0.42, 0.40 + 0.05 * math.cos(2 * f), -0.66)}, ms, fx))
    return out
