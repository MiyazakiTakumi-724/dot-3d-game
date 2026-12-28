"""敵（モック・その2）。人の形の6種。形は一目で分かる1つの特徴を大きく：
射手＝たれた三角のフード、盾持ち＝体をかくす大盾、槍兵＝つばの広い鉄かぶとと長い槍、投石兵＝大きな腹と岩、魔術師＝折れた三角帽子、黒騎士＝横に開いた角。"""
import math
import numpy as np
from dotkit import *
from body import *
from parts import *
from anim import TAU, walk, shoot, cast, idle
from hero import bow, staff, dust, ball

def _unit(d):
    d = np.asarray(d, float)
    return d / np.linalg.norm(d)

def _fx(sc, g, y=0.0, r=6.0):
    if "land" in g: dust(sc, v3(0, y, 0), g["land"], r)
    if "dust" in g: dust(sc, v3(0, g.get("dusty", 18), 0), g["dust"], g.get("dustr", 4.0))

# ---------------------------------------------------------------- 射手
def archer(p, g):
    b = Body(p, leg=8.2, torso=8.2, w=4.4, hunch=0.10)
    sc = b.sc
    sc.mat("hood", "#d29a35", k=1.05); sc.mat("tunic", "#8c6238"); sc.mat("pants", "#54486a", bias=0.2); sc.mat("boots", "#6b4636", bias=0.2)
    sc.mat("void", "#2a1a2c", flat=True); sc.mat("quiver", "#a2503c"); sc.mat("feather", "#f5efe0"); sc.mat("strap", "#5a3a34")
    b.legs("pants", "boots", r=2.1, cuff="strap")
    q = b.chestT + b.R @ v3(2.4, -5.8, 5.0)
    u = b.R @ _unit((0.45, -0.1, 0.9))
    sc.group(line=0.9, tone=0); sc.limb(q - u * 5, q + u * 4, 2.0, 2.5, "quiver")
    for i, (x, y) in enumerate(((-0.9, 0.4), (0.9, 0.2), (0, -1.0))):
        sc.group(line=0.6, tone=1); sc.limb(q + u * 4 + v3(x, y, 0), q + u * (7.6 - 0.6 * i) + v3(x, y, 0), 0.8, 1.0, "feather")
    b.trunk("tunic")
    skirt(b, "tunic", z=6.4, r0=6.0, r1=4.4, folds=6, depth=0.10, top=2.6, bulge=0.2)
    belt(b, "strap")
    for sd in (1, -1): b.arm(sd, "tunic", r=1.75, cuff="strap")
    # 肩をおおう えり
    sc.group(line=1.1, tone=0)
    sc.bell(b.chestT + b.R @ v3(p["swayx"] * 0.3, -0.4 + p["sway"] * 0.2, 3.8 - p["bounce"] * 0.3), b.neck + v3(0, 0, 1.6), 7.2 + p["flare"] * 0.5, 4.2, "hood", bulge=1.0, flat=0.86, folds=7, depth=0.12, rag=1.4)
    with b.headf():
        bo, sw = -p["bounce"], p["swayx"] * 0.4
        sc.group(line=1.0, tone=0, k=2.0)
        sc.ell((0, -0.4, 0.4), (8.2, 7.8, 7.4), "hood")
        sc.ell((0, 1.0, 5.6), (3.4, 4.6, 3.6), "hood")
        sc.curve([(0, -2.6, 2.6), (0.4, -7.0, 4.2 + bo * 0.4), (1.0 + sw, -11.6 + p["sway"] * 0.4, 2.4 + bo), (1.4 + sw * 1.6, -14.6 + p["sway"] * 0.7, -2.0 + bo * 1.6)], [6.4, 4.4, 2.8, 0.7], "hood", k=2.4)
        sc.ell((0, 7.4, -1.4), (5.2, 3.4, 4.8), "void", op=2)
        eyes(sc, 2.6, 7.0, -1.2, ["YYY", ".YY"], {"Y": "#ffe36a"}, ["YY", ".Y"])
    if "bow" in g:
        o = g["bow"]
        bow(sc, b.hand[-1], b.hand[1] if o.get("pull") else None, bend=o.get("bend", 0.0), arrow=o.get("arrow", False), cant=o.get("cant", 0.30))
    _fx(sc, g)
    return sc

HB = dict(lw=(-3.6, 6.6, -7.2))
def archer_idle():
    return [({**p, **HB}, {"bow": dict(cant=0.95)}, ms, fx) for p, g, ms, fx in idle(6, 150)]
def archer_walk():
    return [({**p, **HB}, {"bow": dict(cant=0.95)}, ms, fx) for p, g, ms, fx in walk(8, 85, stride=4.6, lean=0.14)]
def archer_attack():
    k = shoot()
    # 敵は、引いたまま長めに止まる（よけるすきがある）
    return [(p, g, 260 if fx == "full" else ms, fx) for p, g, ms, fx in k]

# ---------------------------------------------------------------- 盾持ち
def shield(p, g):
    b = Body(p, leg=7.4, torso=8.8, w=5.4, s=1.06, head=(6.6, 6.4, 6.6))
    sc = b.sc
    sc.mat("iron", "#a3abc0", k=1.15); sc.mat("dark", "#565c78"); sc.mat("tab", "#b0413e"); sc.mat("plume", "#e2493f"); sc.mat("wood", "#b27a45"); sc.mat("gold", "#f0c04e", bias=0.2); sc.mat("steel", "#dbe4ee", k=0.9); sc.mat("void", "#221a30", flat=True)
    b.legs("dark", "iron", r=2.5, gap=2.9)
    b.trunk("iron", belly=1.05)
    skirt(b, "tab", z=5.6, r0=6.8, r1=5.0, folds=6, depth=0.12, top=2.4, bulge=0.2)
    belt(b, "gold", r=5.0)
    for sd in (1, -1):
        b.arm(sd, "dark", glove="iron", r=2.0, hand_r=2.2)
        sc.group(line=0.9, tone=0); sc.ell(b.sh[sd] + b.R @ v3(sd * 0.9, 0, 0.8), (3.4, 3.6, 2.8), "iron")
    # バケツかぶと と、赤いとさか
    with b.headf():
        sc.group(line=1.0, tone=0, k=0.8)
        sc.limb((0, 0, 2.2), (0, 0, -3.2), 7.0, 6.6, "iron"); sc.cut((0, -0.15, 1), (0, 0, 5.8))
        sc.box((0, 6.0, 0.6), (5.4, 4.0, 1.1), "void", op=2); sc.box((0, 6.4, -3.6), (0.8, 4, 3.2), "gold", op=2)
        sc.box((0, 0, 4.0), (9, 9, 0.8), "gold", op=2)
        eyes(sc, 2.6, 6.6, 0.8, ["YY"], {"Y": "#ffd23c"}, ["Y"])
        for i in range(6):
            t = i / 5
            a = -0.7 + t * 2.7
            lock(sc, (0, 3.6 - 7.4 * t, 5.6 - 2.4 * t * t), (p["swayx"] * 0.4 * t, 5.0 - 13.4 * t + p["sway"] * 0.3 * t, 10.6 - 8.4 * t * t - p["bounce"] * 0.8), 2.2, "plume", (0, 0, 0.6), r1=0.9, line=0.6)
    if "sword" in g:
        d = _unit(g["sword"]); h = b.hand[1]
        sc.group(line=0.8, tone=0); sc.limb(h - d * 2, h + d * 2, 0.95, 0.95, "tab")
        s = _unit(np.cross(d, v3(0.2, 0.1, 1))); sc.group(line=0.7, tone=0); sc.limb(h + d * 2.4 - s * 2.6, h + d * 2.4 + s * 2.6, 0.9, 0.9, "gold")
        sc.group(line=0.8, tone=0); sc.limb(h + d * 3, h + d * 12, 1.35, 1.2, "steel"); sc.limb(h + d * 12, h + d * 14.6, 1.2, 0.3, "steel")
    # 大盾：左手の先。体のほとんどをかくす
    y, pit, yaw = g.get("sh", (0, 0, 0))
    c = b.hand[-1] + v3(3.4, 2.0 + y, 0.4)
    with sc.at(rz(yaw) @ rx(-pit), c):
        sc.group(line=1.4, tone=0, k=0.0)
        sc.box((0, 0, 0.4), (7.6, 1.2, 9.4), "gold", r=1.2)
        sc.cut((0.72, 0, -0.7), (6.0, 0, -6.2)); sc.cut((-0.72, 0, -0.7), (-6.0, 0, -6.2))
        sc.group(line=0.7, tone=1, k=0.0)
        sc.box((0, 0.75, 0.6), (6.0, 1.2, 7.8), "wood", r=0.6)
        sc.cut((0.72, 0, -0.7), (4.7, 0, -5.3)); sc.cut((-0.72, 0, -0.7), (-4.7, 0, -5.3))
        sc.box((0, 1, 0.6), (1.3, 4, 12), "tab", op=2); sc.box((0, 1, 2.2), (12, 4, 1.3), "tab", op=2)
        sc.group(line=0.7, tone=0); sc.ell((0, 1.6, 2.2), (2.5, 1.7, 2.5), "gold")
    _fx(sc, g, 6.0)
    return sc

SHP = dict(lw=(-3.4, 7.2, -5.0), rh=(2.4, 1.2, -5.6))
SHS = (0.35, 0.55, 0.75)
def shield_idle():
    return [({**p, **SHP, "bounce": 0.5 * math.cos(i)}, {"sword": SHS}, 160, None) for i, (p, g, ms, fx) in enumerate(idle(6))]
def shield_walk():
    out = []
    for i, (p, g, ms, fx) in enumerate(walk(8, 105, stride=3.6, lift=2.4, arm=1.5, lean=0.10, hop=0.8)):
        f = i / 8 * TAU
        p.update(SHP); p["lw"] = (-3.4 + 0.5 * math.sin(f), 7.2, -5.0 + 0.6 * math.cos(2 * f - 1)); p["twist"] *= 0.4
        out.append((p, {"sword": SHS, "sh": (0, 0.05 * math.sin(f), 0.06 * math.sin(f))}, ms, fx))
    return out
def shield_attack():
    """盾の後ろで小さくなり、盾ごとぶつかり、開いた所から剣で突く。"""
    return [(pose(**SHP), {"sword": SHS}, 130, None),
            (pose(sink=3.0, lean=0.24, y=-2.0, lw=(-3.0, 6.0, -5.6), rh=(3.2, -3.4, -2.4), rf=(0.6, -3.4, 0), lf=(-0.6, 1.6, 0), bounce=-0.8), {"sword": (0.3, 0.9, 0.2), "sh": (-1.0, -0.12, 0)}, 90, None),
            (pose(sink=3.6, lean=0.28, y=-3.0, lw=(-3.0, 5.6, -5.8), rh=(3.4, -4.0, -2.0), rf=(0.6, -4.0, 0), lf=(-0.6, 1.8, 0), bounce=0.3), {"sword": (0.3, 0.9, 0.25), "sh": (-1.4, -0.16, 0)}, 230, None),
            (pose(sink=1.6, lean=0.36, y=5.0, lw=(-2.6, 10.0, -3.4), rh=(3.6, -3.0, -2.4), rf=(0.6, 6.4, 0.6), lf=(-0.6, -4.6, 1.0), sway=-2.4, bounce=1.4), {"sword": (0.3, 0.9, 0.2), "sh": (2.0, 0.14, 0)}, 50, None),
            (pose(sink=2.2, lean=0.32, y=7.0, lw=(-2.6, 10.0, -3.6), rh=(3.6, -3.0, -2.4), rf=(0.6, 7.0, 0), lf=(-0.6, -5.0, 0.6), sway=-2.8, bounce=1.0), {"sword": (0.3, 0.9, 0.2), "sh": (2.4, 0.10, 0), "land": 0}, 110, "hit"),
            (pose(sink=2.0, lean=0.24, twist=0.6, y=8.0, lw=(-9.0, 4.0, -4.4), rh=(-0.4, 8.6, -1.4), rf=(0.6, 6.4, 0), lf=(-0.6, -5.4, 0.4), sway=-2.0, look=-0.3), {"sword": (-0.10, 1.0, 0.04), "sh": (0, 0, 0.7), "land": 1}, 45, "slam"),
            (pose(sink=2.4, lean=0.28, twist=0.7, y=9.0, lw=(-9.4, 3.6, -4.6), rh=(-0.6, 9.0, -1.8), rf=(0.6, 7.0, 0), lf=(-0.6, -5.8, 0), sway=0.6, look=-0.35, bounce=-0.5), {"sword": (-0.10, 1.0, 0.0), "sh": (0, 0, 0.8), "land": 2}, 210, None),
            (pose(sink=1.2, lean=0.12, twist=0.2, y=4.0, lw=(-5.0, 7.0, -5.0), rh=(2.0, 3.0, -4.6), rf=(0.4, 3.0, 0), lf=(-0.4, -2.0, 0)), {"sword": (0.2, 0.8, 0.5), "sh": (0, 0, 0.3)}, 120, None)]

# ---------------------------------------------------------------- 槍兵
def spear(p, g):
    b = Body(p, leg=8.8, torso=8.6, w=4.4, skin="#e4b088")
    sc = b.sc
    sc.mat("coat", "#4a70b0", k=1.05); sc.mat("white", "#efe8da"); sc.mat("iron", "#a3abc0", k=1.15); sc.mat("pants", "#5a4c50", bias=0.2); sc.mat("boots", "#6e4a3a", bias=0.2); sc.mat("wood", "#b0793f"); sc.mat("steel", "#dbe4ee", k=0.9); sc.mat("red", "#d8463e"); sc.mat("hair", "#5c3c34", hair=True)
    b.legs("pants", "boots", r=2.1, cuff="boots")
    b.trunk("coat")
    sc.box(b.chestT + b.R @ v3(0, 4, 5), (1.0, 4, 8), "white", R=b.R, op=2)
    skirt(b, "coat", z=5.4, r0=6.6, r1=4.5, folds=6, depth=0.10, top=2.6, hem="white", bulge=0.2)
    belt(b, "boots")
    for sd in (1, -1): b.arm(sd, "coat", r=1.85, cuff="white")
    b.p["blink"] = 3
    b.head(ears=False, mouth="dot")
    with b.headf():
        for x in (-4.6, 0, 4.6): lock(sc, (x * 0.8, -3.6, 1.0), (x * 1.2, -6.8, -5.0 - p["bounce"] * 0.6), 2.6, "hair", (0, -0.6, 0), **F)
        with sc.at(rx(-0.10), (0, 0.2, 2.4 - p["bounce"] * -0.2)):       # つばの広い鉄かぶと：目が影にかくれる
            sc.group(line=1.2, tone=0); sc.ell((0, 0.4, 0), (11.0, 10.4, 1.7), "iron")
            sc.group(line=0.8, tone=1); sc.ell((0, 0, 0.6), (6.8, 6.8, 6.6), "iron"); sc.cut((0, 0, -1), (0, 0, 0.4))
            sc.limb((0, -5.6, 3), (0, 5.6, 3.0), 0.1, 0.1, "iron")
            sc.group(line=0.7, tone=0); sc.ell((0, 0, 7.4), (1.3, 1.3, 1.2), "red")
        eyes(sc, 3.0, 6.6, -1.8, ["KK", "WK"], {"W": "#ffffff", "K": "#2a1c30"}, ["K", "K"])
    if "spear" in g:
        d = _unit(g["spear"]); h, L = b.hand[1], g.get("L", 12.0)
        sc.group(line=0.9, tone=0); sc.limb(h - d * (30 - L), h + d * L, 0.9, 0.9, "wood")
        t = h + d * L
        sc.group(line=0.6, tone=0); sc.ell(t, 1.7, "red")
        for k, a in enumerate((-0.5, 0.5)): sc.limb(t, t - d * 3.2 + v3(a * 1.5, 0, -1.8 - p["bounce"] * 0.5), 1.1, 0.5, "red")
        s = _unit(np.cross(d, v3(0, 0, 1) if abs(d[2]) < 0.9 else v3(1, 0, 0))); n = np.cross(s, d)
        sc.group(line=0.8, tone=0)
        for q in (s, n): sc.tri(t + d * 0.6 - q * 1.9, t + d * 0.6 + q * 1.9, t + d * 8.0, "steel", th=0.55)
        if g.get("streak"):
            sc.mat("streak", "#ffffff", glow=True); sc.mat("streak2", "#b9dcff", glow=True)
            for x, z, l in ((2.4, 1.0, 15), (-2.4, -0.6, 12), (0, 2.8, 9)): sc.group(line=9, tone=0); sc.limb(t + s * x + n * z - d * 4, t + s * x + n * z - d * (4 + l), 0.55, 0.2, "streak" if x > 0 else "streak2")
    _fx(sc, g)
    return sc

SP = dict(rw=(4.6, 5.2, -6.2), lw=(-0.6, 8.6, -4.2))
def _sp(rw, lw): return tuple(np.subtract(lw, rw))
def spear_idle():
    return [({**p, "rw": (5.4, 3.4, -5.4), "lh": (1.4, 1.2, -7.0)}, {"spear": (0.06, 0.10, 1), "L": 17}, 150, None) for p, g, ms, fx in idle(6)]
def spear_walk():
    out = []
    for i, (p, g, ms, fx) in enumerate(walk(8, 90, stride=5.0, arm=1.5, lean=0.12)):
        f = i / 8 * TAU; z = 0.5 * math.cos(2 * f - 1)
        p.update(rw=(4.4, 1.0, -6.6 + z), lw=(-0.8, 7.4, -5.0 + z), twist=-0.35 + 0.08 * math.cos(f))
        out.append((p, {"spear": (-0.30, 0.93, 0.26), "L": 17}, ms, fx))
    return out
def spear_attack():
    D = (-0.06, 1.0, 0.04)
    return [(pose(rw=(4.6, 1.4, -6.4), lw=(-0.6, 7.6, -5.0), twist=-0.4), {"spear": (-0.28, 0.93, 0.22), "L": 17}, 120, None),
            (pose(twist=-0.9, hip=-0.4, lean=-0.04, sink=2.2, y=-2.0, rw=(5.6, -5.0, -4.8), lw=(1.6, 5.4, -4.4), rf=(1.0, -4.4, 0), lf=(-0.6, 3.6, 0), look=0.5, sway=0.8, bounce=0.6), {"spear": (-0.22, 0.97, 0.05), "L": 17}, 90, None),
            (pose(twist=-1.05, hip=-0.45, lean=-0.08, sink=3.0, y=-3.0, rw=(5.8, -6.4, -4.6), lw=(1.6, 4.6, -4.4), rf=(1.0, -5.0, 0), lf=(-0.6, 3.8, 0), look=0.6, bounce=-0.4), {"spear": (-0.22, 0.97, 0.04), "L": 17}, 260, None),
            (pose(twist=0.2, hip=0.2, lean=0.34, sink=2.4, y=5.0, rw=(2.0, 7.4, -3.6), lw=(-2.0, 10.0, -3.4), rf=(0.8, 6.0, 1.0), lf=(-0.6, -5.4, 0.8), sway=-3.4, bounce=1.4), {"spear": D, "L": 19, "streak": 1}, 35, None),
            (pose(twist=0.5, hip=0.4, lean=0.42, sink=3.4, y=8.0, rw=(1.4, 9.4, -4.0), lw=(-6.0, 1.0, -5.0), rf=(0.8, 8.4, 0), lf=(-0.6, -7.4, 1.0), sway=-3.8, bounce=1.6, look=-0.2), {"spear": D, "L": 20, "streak": 1, "land": 0}, 120, "slam"),
            (pose(twist=0.5, hip=0.4, lean=0.40, sink=3.2, y=8.0, rw=(1.4, 9.0, -4.4), lw=(-6.0, 0.4, -5.6), rf=(0.8, 8.4, 0), lf=(-0.6, -7.2, 0.2), sway=0.4, bounce=-0.8, look=-0.2), {"spear": (-0.06, 1.0, -0.06), "L": 20, "land": 1}, 240, None),
            (pose(twist=0.0, lean=0.14, sink=1.4, y=3.0, rw=(4.0, 4.0, -5.8), lw=(-0.8, 8.0, -5.0), rf=(0.4, 3.0, 0), lf=(-0.4, -2.4, 0), sway=0.6), {"spear": (-0.24, 0.95, 0.10), "L": 18}, 130, None)]

# ---------------------------------------------------------------- 投石兵
def lobber(p, g):
    b = Body(p, leg=6.6, torso=11.0, w=6.8, s=1.12, head=(6.4, 6.2, 5.4), skin="#d8935f")
    sc = b.sc
    sc.mat("fur", "#6b4636", k=1.1, hair=True); sc.mat("belt", "#3f3040"); sc.mat("stone", "#989db0", k=1.2); sc.mat("tooth", "#fff3d6"); sc.mat("tuft", "#39283a", hair=True); sc.mat("gold", "#e8b44a")
    b.legs("skin", "fur", r=2.8, gap=3.6, cuff="belt")
    b.trunk("skin", belly=1.36, depth=0.92)
    sc.ell(b.chestT + b.R @ v3(0, -7.4, 5.0), (13, 8.4, 12), "fur", op=2)       # 背中は毛皮。前に腹がつき出る
    sc.stamps.append((lambda s, X, Y, D, f, l: px(s, int(X), int(Y), "#8a4a3a", D, 4) if math.cos(s.yaw) > 0.4 else None, sc.pt(b.chestT + b.R @ v3(0, 8.6, 2.4)), None, 4))
    # 片方の肩からかけた毛皮
    sc.group(line=1.2, tone=0, k=1.4)
    for t in range(7):
        a = t / 6
        sc.ell(b.chestT + b.R @ v3(6.4 - 13.0 * a, 5.2 * math.sin(a * math.pi) + 1.0, 11.0 - 7.6 * a), (2.7, 2.5, 2.6), "fur")
    for t in range(6):
        a = t / 5
        sc.ell(b.chestT + b.R @ v3(6.4 - 12.0 * a, -5.8 * math.sin(a * math.pi) - 1.0, 11.0 - 7.0 * a), (2.7, 2.5, 2.6), "fur")
    skirt(b, "fur", z=4.6, r0=11.6, r1=10.4, folds=9, depth=0.12, top=3.4, bulge=0.4)
    sc.prims[-1][16 + 4] = 2.6
    sc.bell(b.hipc + v3(0, 0, 2.6), b.hipc + v3(0, 0, 4.6), 13, 13, "belt", op=2)
    for sd in (1, -1):
        b.arm(sd, "skin", r=2.5, hand_r=2.8, cuff="belt")
        sc.group(line=0.9, tone=0, k=1.0); sc.ell(b.sh[sd] + b.R @ v3(sd * 0.8, -0.4, 1.2), (4.0, 4.4, 3.0), "fur")
    b.p["blink"] = 3
    b.head(ears=True)
    with b.headf():
        sc.group(line=0.8, tone=1, k=1.0); sc.ell((0, 3.6, -3.4), (5.0, 3.8, 2.6), "skin")
        for sd in (1, -1): sc.group(line=0.6, tone=0); sc.limb((sd * 2.6, 6.6, -3.0), (sd * 3.0, 7.2, 0.0), 1.0, 0.4, "tooth")
        sc.group(line=0.7, tone=0, k=0.6); sc.limb((-4.0, 5.0, 2.2), (4.0, 5.0, 2.2), 1.3, 1.3, "skin")
        lock(sc, (0, -1.0, 4.4), (p["swayx"] * 0.4, -3.6, 11.0 - p["bounce"]), 2.2, "tuft", (0, 0.6, 0.6), **F)
        for sd in (1, -1): lock(sc, (sd * 0.6, -1.4, 4.2), (sd * 3.4, -5.0, 8.4 - p["bounce"]), 1.6, "tuft", (0, 0, 1.0), **F)
        eyes(sc, 2.6, 5.8, 0.4, ["WK"], {"W": "#ffffff", "K": "#2a1020"}, ["K"])
    if "rock" in g:
        c = g["rock"]
        m = (b.hand[1] + b.hand[-1]) / 2
        c = m + (b.R @ v3(0, 2.4, 1.6) if c == "hands" else v3(0, 0.0, 4.4)) if isinstance(c, str) else v3(*c)
        rockpiece(sc, c, 7.2, "stone", 5, cuts=8, lo=0.62, hi=0.80)
    _fx(sc, g, 0.0, 8.0)
    return sc

LH = dict(rh=(-2.6, 7.6, -7.4), lh=(-2.6, 7.6, -7.4))
def lobber_idle():
    return [(pose(**LH, lean=-0.10, sink=0.6 + 0.5 * math.cos(i / 6 * TAU), bounce=0.7 * math.cos(i / 6 * TAU - 1), side=0.03 * math.sin(i / 6 * TAU)), {"rock": "hands"}, 160, None) for i in range(6)]
def lobber_walk():
    out = []
    for i, (p, g, ms, fx) in enumerate(walk(8, 110, stride=3.4, lift=2.6, lean=-0.06, hop=1.0)):
        p.update(LH); p["side"] = 0.12 * math.sin(i / 8 * TAU); p["twist"] *= 0.4
        out.append((p, {"rock": "hands"}, ms, fx))
    return out
def lobber_attack():
    return [(pose(**LH, lean=-0.08, sink=1.0), {"rock": "hands"}, 120, None),
            (pose(rh=(-2.6, 6.8, -7.0), lh=(-2.6, 6.8, -7.0), lean=0.24, sink=3.2, bounce=-1.0, rf=(1.0, 0.8, 0), lf=(-1.0, 0.8, 0)), {"rock": "hands"}, 130, None),
            (pose(over=1.25, lean=-0.20, sink=-0.4, bounce=1.4, rf=(1.0, 1.4, 0), lf=(-1.0, -1.4, 0)), {"rock": "over"}, 70, None),
            (pose(over=1.25, lean=-0.34, sink=1.2, y=-2.0, bounce=0.0, rf=(1.0, 2.6, 0), lf=(-1.0, -2.6, 0), side=0.04, nod=-0.12), {"rock": "over"}, 290, None),
            (pose(rh=(-1.0, 8.4, 3.0), lh=(-1.0, 8.4, 3.0), lean=0.40, sink=2.0, y=3.0, rf=(1.0, 5.0, 0), lf=(-1.0, -4.4, 1.4), bounce=2.0), {"rock": (0, 21, 30)}, 40, "throw"),
            (pose(rh=(0.0, 8.0, -4.4), lh=(0.0, 8.0, -4.4), lean=0.52, sink=3.0, y=3.6, rf=(1.0, 5.4, 0), lf=(-1.0, -4.8, 1.6), bounce=-1.4), {"land": 0}, 140, None),
            (pose(rh=(1.4, 5.6, -6.0), lh=(1.4, 5.6, -6.0), lean=0.40, sink=2.6, y=3.0, rf=(1.0, 4.6, 0), lf=(-1.0, -4.0, 0), bounce=0.6), {"land": 1}, 240, None),
            (pose(rh=(1.0, 6.0, -9.0), lh=(1.0, 6.0, -9.0), lean=0.50, sink=4.4, y=1.0, rf=(1.6, 1.0, 0), lf=(-1.6, 0, 0)), {}, 160, None),
            (pose(**LH, lean=0.10, sink=2.4), {"rock": "hands"}, 120, None)]

# ---------------------------------------------------------------- 魔術師
def mage(p, g):
    b = Body(p, leg=6.0, torso=9.4, w=4.2, skin="#e7c0a0")
    sc = b.sc
    sc.mat("robe", "#6a4aa6", k=1.05); sc.mat("trim", "#f0b94a"); sc.mat("beard", "#eceaf4", k=0.9, hair=True); sc.mat("in", "#2a1a40", flat=True); sc.mat("boots", "#54405e")
    b.legs("robe", "boots", r=1.8)
    b.trunk("robe")
    sc.group(line=1.2, tone=0)
    bot = v3(p["x"] * 0.5 + p["swayx"] * 0.8, p["y"] * 0.7 + p["sway"] * 0.6, 1.4 - p["bounce"] * 0.5 + p["z"])
    sc.bell(bot, b.neck + v3(0, 0, -1), 8.4 + p["flare"], 3.8, "robe", bulge=-0.4, flat=0.9, folds=8, depth=0.12, phase=p["swayx"] * 0.3)
    sc.bell(bot - v3(0, 0, 1), bot + v3(0, 0, 2.2), 15, 15, "trim", op=2)
    belt(b, "trim", r=4.6)
    for sd in (1, -1):
        b.arm(sd, "robe", r=1.9, flare=0.45)
    b.p["blink"] = 3
    b.head(ears=False)
    beard(b, "beard", long=5.0)
    with b.headf():
        for x in (-4.4, 0, 4.4): lock(sc, (x * 0.8, -3.4, 0.6), (x * 1.3 + p["swayx"] * 0.3, -7.0, -7.0 - p["bounce"] * 0.6), 2.7, "beard", (0, -0.8, 0), **F)
        bo, sw = -p["bounce"], p["swayx"]
        with sc.at(rx(-0.06), (0, 0, 2.2)):
            sc.group(line=1.2, tone=0); sc.ell((0, 0.4, 0), (12.4, 11.6, 1.6), "robe")
            sc.group(line=0.8, tone=0, k=1.6)
            sc.curve([(0, 0, 0.6), (0, -0.6, 6.4), (0.4 + sw * 0.3, -2.4, 12.0 + bo * 0.4), (2.4 + sw, -6.4 + p["sway"] * 0.4, 15.6 + bo), (5.4 + sw * 1.6, -9.6 + p["sway"] * 0.7, 13.0 + bo * 1.6)], [7.0, 5.2, 3.6, 2.2, 0.8], "robe", k=1.6)
            sc.ell((0, 0, 2.0), (9, 9, 1.4), "trim", op=2)
        eyes(sc, 2.8, 6.4, -1.4, ["CC", "CC"], {"C": "#7ff0ff"}, ["C", "C"])
    if "staff" in g:
        d, k = g["staff"]; staff(sc, b.hand[1], d, k, L=11, orb="#4fc8ff")
        sc.mats[sc.names["orbcore"]]["ramp"] = [hex2rgb("#eaffff")] * 6
    _fx(sc, g)
    return sc

MS = dict(rw=(6.4, 5.4, -4.6), lh=(-0.6, 4.6, -6.0))
def mage_idle():
    return [({**p, **MS, "swayx": 0.8 * math.sin(i / 6 * TAU)}, {"staff": ((0.05, 0.08, 1), 0.5 + 0.25 * math.sin(i / 6 * TAU))}, 160, None) for i, (p, g, ms, fx) in enumerate(idle(6))]
def mage_walk():
    out = []
    for i, (p, g, ms, fx) in enumerate(walk(8, 110, stride=3.0, lift=1.6, arm=1.0, lean=0.08, hop=0.8)):
        p.update(MS); p["twist"] *= 0.4
        out.append((p, {"staff": ((0.05, 0.08 + 0.10 * math.cos(i / 8 * TAU), 1), 0.5)}, ms, fx))
    return out
def mage_attack():
    return [(p, g, {"gather": 300}.get(fx, ms), fx) for p, g, ms, fx in cast()]

# ---------------------------------------------------------------- 騎士（黒騎士と、廃城の主ローラン）
def greatsword(sc, h, d, L=26.0, w=2.0, blade="#c8d0e2", edge=None, guard="gold", up=(0, 0, 1), s=1.0):
    sc.mat("blade", blade, k=0.95); sc.mat("grip", "#4a3440")
    if edge: sc.mat("edge", edge, glow=True)
    d = _unit(d); sd = np.cross(d, np.asarray(up, float))
    if np.linalg.norm(sd) < 0.2: sd = np.cross(d, v3(0, 1, 0.01))
    sd = _unit(sd); n = np.cross(sd, d); R = np.stack([sd, d, n], 1)
    with sc.at(R, h):
        sc.group(line=0.9, tone=0); sc.limb((0, -5.0 * s, 0), (0, 2.4 * s, 0), 1.1 * s, 1.1 * s, "grip"); sc.ell((0, -5.6 * s, 0), 1.6 * s, guard)
        sc.group(line=0.9, tone=0); sc.box((0, 3.4 * s, 0), (4.8 * s, 1.0 * s, 1.2 * s), guard, r=0.4)
        sc.group(line=0.9, tone=0); sc.box((0, 4 * s + L / 2, 0), (w, L / 2, 1.0 * s), "blade", r=0.3)
        sc.tri((-w, 4 * s + L - 0.4, 0), (w, 4 * s + L - 0.4, 0), (0, 4 * s + L + w * 2.0, 0), "blade", th=0.8 * s)
        if edge: sc.box((0, 4 * s + L * 0.45, 0), (w * 0.22, L * 0.42, 3.0), "edge", op=2)

def knight(p, g, o):
    S = o["s"]; big = o.get("big", False)      # big：大きな点の絵（ぬし）用に、細い金の線をへらして太くする
    b = Body(p, leg=9.6, torso=9.6, w=5.4, s=S, head=(7.4 * o["hs"], 7.2 * o["hs"], 7.6 * o["hs"]))
    sc = b.sc
    sc.mat("arm", o["arm"], k=1.2); sc.mat("dark", o["dark"], k=1.1); sc.mat("trim", o["trim"], bias=0.1); sc.mat("cape", o["cape"], k=1.1); sc.mat("in", o["cape2"]); sc.mat("void", "#150f1e", flat=True)
    q = lambda *a: b.R @ (v3(*a) * S)
    b.legs("dark", "arm", r=2.5, cuff="trim" if o.get("gold") and not big else "arm", gap=2.9)
    # マント
    sc.group(line=1.4, tone=0)
    bot = v3(p["x"] * 0.5 + p["swayx"] * S, p["y"] * 0.6 - 3.0 * S + p["sway"] * S, o.get("cz", 2.4) * S - p["bounce"] * S)
    sc.bell(bot, b.neck + v3(0, -1.2 * S, -0.6), (8.4 + p["flare"]) * S, 4.8 * S, "cape", bulge=1.0 * S, flat=0.84, folds=9, depth=0.14, phase=p["swayx"] * 0.3, gap=1.35, thick=1.6 * S, rag=o.get("rag", 1.0) * S)
    b.trunk("arm", belly=1.06)
    if o.get("gem"):
        with b.chest(): sc.group(line=0.8, tone=0); sc.ell((0, 4.4 * S, 6.2 * S), (1.7 * S, 1.2 * S, 1.9 * S), "trim")
    skirt(b, "dark", z=5.4 * S, r0=6.8 * S, r1=4.9 * S, folds=7, depth=0.12, top=2.4 * S, flat=0.86, bulge=0.2, hem="trim" if o.get("gold") else None)
    belt(b, "trim", r=4.9)
    for sd in (1, -1):
        b.arm(sd, "dark", glove="arm", r=2.15, hand_r=2.3, cuff="trim" if o.get("gold") and not big else None)
        sc.group(line=1.0, tone=0, k=0.6)
        c = b.sh[sd] + q(sd * 1.4, 0, 1.0)
        sc.ell(c, (4.2 * S, 4.2 * S, 3.2 * S), "arm", R=b.R @ ry(sd * 0.35))
        sc.group(line=0.8, tone=0); sc.ell(c + q(sd * 0.5, 0, -1.6), (4.6 * S, 4.5 * S, (1.7 if big else 1.2) * S), "trim", R=b.R @ ry(sd * 0.35))
        if o.get("spike"): sc.group(line=0.8, tone=0); sc.limb(c + q(sd * 1.6, 0, 1.6), c + q(sd * 5.2, 0, 5.4), 1.4 * S, 0.3, "trim")
    r = b.hr
    with b.headf():
        sc.group(line=1.1, tone=0, k=1.4)
        sc.ell((0, 0, 0), r, "arm"); sc.limb((0, r[1] * 0.5, r[2] * 0.2), (0, r[1] * 0.80, -r[2] * 0.72), r[0] * 0.52, r[0] * 0.34, "arm")
        sc.box((0, r[1], 0.2 * r[2] - 0.6), (r[0] * 0.76, r[1] * 0.6, (1.5 if big else 1.1) * S ** 0.5), "void", op=2)
        if not big: sc.box((0, r[1], -r[2] * 0.42), (0.5 * S, r[1] * 0.5, r[2] * 0.42), "trim" if o.get("gold") else "void", op=2)
        if o.get("gold"): sc.box((0, 0, r[2] * 0.52), (r[0] * 1.3, r[1] * 1.3, 0.8 * S ** 0.5), "trim", op=2)
        k = "E" * (2 if S < 1.5 else 3)
        eyes(sc, r[0] * 0.40, r[1] * 0.92, 0.2 * r[2] - 0.6, [k], {"E": o["eye"]}, ["E"], lim=7)
        if o["top"] == "horn":
            for sd in (1, -1):
                sc.group(line=0.9, tone=0, k=0.8); sc.curve([(sd * r[0] * 0.80, -0.4, r[2] * 0.36), (sd * r[0] * 1.45, 0, r[2] * 0.62), (sd * r[0] * 1.86, 1.0, r[2] * 1.15), (sd * r[0] * 1.70, 2.0, r[2] * 1.85)], [2.4, 2.1, 1.5, 0.3], "horn_", k=0.8) if sc.mat("horn_", o["horn"]) is not None else None
        else:       # 赤い房
            sc.mat("plume", o["horn"], hair=True)
            for i in range(7):
                t = i / 6
                y0, z0 = r[1] * (0.34 - 1.3 * t), r[2] * (0.98 - 0.72 * t * t)
                lock(sc, (0, y0, z0), (p["swayx"] * 0.8 * t * S, y0 + (1.6 - 5.4 * t) * S + p["sway"] * 0.4 * t * S, z0 + (5.8 - 7.2 * t * t - p["bounce"] * 0.6) * S), 1.9 * S, "plume", (0, 0, 0.8), r1=0.7 * S, line=0.7)
    if "sword" in g:
        greatsword(sc, b.hand[1], g["sword"], L=o["L"], w=o["w"], blade=o["blade"], edge=o.get("edge"), guard="trim", up=g.get("up", (0, 0, 1)), s=S)
    _fx(sc, g, 0, 7.0 * S)
    return sc

BK = dict(s=1.22, hs=1.10, arm="#544e74", dark="#38324e", trim="#8b86a8", cape="#3d4a86", cape2="#262c50", eye="#8fe6ff", top="horn", horn="#d8cbb4", spike=True, rag=5.0, L=22.0, w=1.9, blade="#9aa4c4", edge="#8fe6ff")
def dark_knight(p, g): return knight(p, g, BK)

KH = dict(rw=(5.4, 4.6, -6.4), lh=(1.6, 1.4, -7.0))
def kn_idle(d=(0.35, 0.75, -0.42), kh=KH, n=6, ms=160):
    out = []
    for i in range(n):
        f = i / n * TAU
        out.append((pose(**kh, sink=0.5 + 0.45 * math.cos(f), nod=0.04 * math.cos(f - 1), sway=0.4 * math.sin(f - 0.8), swayx=0.7 * math.sin(f), bounce=0.3 * math.cos(f - 1.2), rf=(0.6, 0.8, 0), lf=(-0.6, -0.8, 0)), {"sword": d}, ms, None))
    return out
def kn_walk(d=(0.35, 0.60, -0.55), kh=KH, ms=105, stride=4.6):
    out = []
    for i, (p, g, m, fx) in enumerate(walk(8, ms, stride=stride, lift=2.6, arm=2.4, lean=0.10, hop=0.8)):
        p.update(rw=kh["rw"])
        out.append((p, {"sword": (d[0], d[1], d[2] + 0.06 * math.cos(2 * i / 8 * TAU))}, m, fx))
    return out
def dk_attack():
    """横なぎ：体ごとひねって、低く、大きくなぐ。"""
    A = dict(r=(18.0, 42.0), cols=((255, 255, 255), (170, 226, 255), (86, 128, 220)))
    a = lambda z, y: {**A, "o": (0, y, z)}
    return [(pose(**KH), {"sword": (0.35, 0.75, -0.42)}, 150, None),
            (pose(twist=-0.9, hip=-0.35, lean=0.02, sink=2.2, y=-1.6, rw=(9.0, -3.0, -5.0), lw=(3.4, 5.0, -5.6), rf=(1.4, -4.0, 0), lf=(-0.8, 3.8, 0), look=0.5, sway=1.0, swayx=1.4), {"sword": (0.86, -0.50, 0.10)}, 90, None),
            (pose(twist=-1.25, hip=-0.45, lean=0.06, sink=3.4, y=-2.4, rw=(8.4, -5.4, -5.0), lw=(4.6, 3.4, -5.4), rf=(1.6, -4.6, 0), lf=(-0.8, 4.4, 0), look=0.7, sway=0.2, bounce=-0.4), {"sword": (0.62, -0.78, 0.10)}, 280, None),
            (pose(twist=0.3, hip=0.3, lean=0.26, sink=3.0, y=4.0, rw=(6.4, 8.4, -5.4), lw=(1.6, 8.0, -5.4), rf=(0.8, 6.0, 1.0), lf=(-0.8, -5.4, 0.8), sway=-3.6, swayx=2.6, bounce=1.2, flare=1.0), {"sword": (0.95, 0.30, -0.02), "arc": (2.4, 0.9, 1.0), "arco": a(13, 3)}, 40, None),
            (pose(twist=0.9, hip=0.5, lean=0.32, sink=3.8, y=6.0, rw=(-1.0, 11.0, -5.6), lw=(-4.6, 7.0, -5.4), rf=(0.8, 8.0, 0), lf=(-0.8, -6.6, 0.8), look=-0.3, sway=-4.2, swayx=1.6, bounce=1.4, flare=1.8), {"sword": (-0.30, 0.95, -0.04), "arc": (2.3, -0.4, 1.0), "arco": a(13, 5), "land": 0}, 110, "slam"),
            (pose(twist=1.35, hip=0.5, lean=0.28, sink=3.4, y=6.0, rw=(-7.0, 7.4, -5.6), lw=(-8.0, 2.4, -5.0), rf=(0.8, 8.0, 0), lf=(-0.8, -6.4, 0.2), look=-0.5, sway=-0.8, swayx=-2.4, bounce=-0.4, flare=1.6), {"sword": (-0.96, 0.10, 0.02), "arc": (1.0, -1.6, 0.6), "arco": a(13, 5), "land": 1}, 60, None),
            (pose(twist=1.35, hip=0.45, lean=0.22, sink=3.0, y=5.4, rw=(-7.4, 6.4, -6.0), lw=(-8.0, 1.6, -5.4), rf=(0.8, 7.4, 0), lf=(-0.8, -6.0, 0), look=-0.5, sway=0.8, swayx=-1.6, bounce=-0.4, flare=0.8), {"sword": (-0.95, -0.12, -0.10), "land": 2}, 240, None),
            (pose(twist=0.5, lean=0.12, sink=1.6, y=3.0, rw=(2.0, 7.4, -6.6), lh=(1.8, 0.6, -6.8), rf=(0.6, 3.4, 0), lf=(-0.6, -2.8, 0), sway=0.6), {"sword": (0.10, 0.90, -0.36)}, 140, None)]
