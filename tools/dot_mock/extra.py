"""ゲームにだけ出る、小さな人と物（2026-12-29）：宝の袋を背負って逃げる小鬼と、地面に落ちている鉄球。"""
import math
import numpy as np
from dotkit import *
from body import *
from parts import *
from foes import gob_face, F
from hero import ball as hero_ball
from anim import walk, TAU
S, C = math.sin, math.cos

def ball_item(p, g):
    sc = Scene(); hero_ball(sc, v3(0, 0, 5.0)); return sc

def thief(p, g):
    b = Body(p, leg=6.0, torso=7.0, w=4.2, head=(7.2, 6.4, 5.7), skin="#b7c24e", hunch=0.30)
    sc = b.sc
    for m in ("skin", "face"):
        sc.mats[sc.names[m]]["ramp"] = [hex2rgb(c) for c in ("#33402c", "#4d6b34", "#6f913a", "#9dbd4b", "#c5da66", "#e4f094")]
    sc.mat("cloth", "#4d62a8"); sc.mat("trim", "#e0b860"); sc.mat("claw", "#96a03c"); sc.mat("sack", "#cfae7c", k=1.1); sc.mat("rope", "#8a5a3c"); sc.mat("patch", "#a07a52"); sc.mat("gold", "#ffd23c", k=1.3)
    b.legs("skin", "claw", r=1.9, gap=2.6)
    b.trunk("cloth", belly=1.1)
    skirt(b, "cloth", z=4.2, r0=6.0, r1=4.8, folds=6, depth=0.12, top=1.4, bulge=0.2)
    with b.chest(): sc.ell((0, 0, -4.6), (9, 9, 1.0), "rope", op=2)
    # 体より大きい袋。口をしばって、両手で肩ごしに持つ
    k = 0.6 * p["bounce"]; low = g.get("low", 0.0)
    with b.chest():
        sc.group(line=1.2, tone=0, k=1.2)
        sc.ell((0, -9.4, 0.4 - k - low), (9.0, 7.4, 8.8), "sack"); sc.limb((0, -7.0, 6.0 - k - low), (0, -3.4, 9.4 - k * 0.5 - low * 0.6), 4.2, 2.0, "sack")
        sc.ell((0, -3.6, 8.8 - k * 0.5 - low * 0.6), (3.2, 3.2, 1.0), "rope", op=2)
        sc.box((5.6, -12.0, -1.0 - k - low), (2.4, 5, 2.4), "patch", op=2)
        sc.group(line=0.7, tone=0); sc.ell((0.6, -2.6, 11.0 - k * 0.5 - low * 0.6), (2.0, 1.4, 2.0), "gold"); sc.group(line=0.7, tone=0); sc.ell((-2.2, -4.0, 10.6 - k * 0.5 - low * 0.6), (1.6, 1.4, 1.6), "gold")
    for sd in (1, -1): b.arm(sd, "cloth", glove="skin", r=1.6, hand_r=2.0)
    b.p["blink"] = 3
    b.head(ears=False, eye_z=-0.6, eye_x=3.4)
    if g.get("tired"): b.p["blink"] = 1
    gob_face(b)
    fl = p["bounce"]
    with b.headf():
        for sd in (1, -1):
            sc.group(line=0.9, tone=0, k=0.5)
            sc.curve([(sd * 5.8, -0.4, 0.4), (sd * 9.6, -1.6, 2.2 - fl * 0.8 - low), (sd * 13.0, -3.2, 2.6 - fl * 1.8 - low * 2)], [2.4, 2.0, 0.4], "skin", k=0.6)
        sc.group(line=0.8, tone=0); sc.limb((0, 5.8, -0.8), (0, 9.0, -2.4), 1.6, 1.1, "skin")
        # ずきん
        sc.group(line=1.0, tone=0, k=1.0); sc.ell((0, -1.2, 2.2), (7.6, 7.0, 5.2), "cloth"); sc.cut((0, 0.42, -0.9), (0, 3.6, 1.8))
        sc.curve([(0, -3.0, 5.6), (0.8, -7.0, 7.4 + fl * 0.6), (1.2, -10.6, 5.6 + fl * 1.6)], [3.0, 2.0, 0.9], "cloth", k=0.8)
        sc.group(line=0.6, tone=0); sc.ell((1.2, -11.2, 5.0 + fl * 1.8), (1.4, 1.4, 1.4), "trim")
    return sc

HOLD = dict(rw=(2.6, 3.4, 2.4), lw=(-2.6, 3.4, 2.4))
def thief_idle():
    return [(pose(**HOLD, sink=0.6 + 0.5 * C(f), bounce=0.7 * C(f - 1), look=0.5 * S(f), lean=0.12), {}, 120, None) for f in [i / 6 * TAU for i in range(6)]]
def thief_walk():
    out = []
    for i, (p, g, ms, fx) in enumerate(walk(8, 60, stride=4.8, lift=4.0, lean=0.30, hop=1.6)):
        f = i / 8 * TAU
        p.update(**HOLD, side=0.14 * S(f), bounce=1.8 * C(2 * f - 2.0)); out.append((p, {}, ms, None))
    return out
def thief_pant():
    """ひざに手をついて、肩で息をする。"""
    return [(pose(rh=(1.2, 5.0, -7.6), lh=(1.2, 5.0, -7.6), sink=2.8 + 0.9 * C(f), lean=0.62 + 0.10 * C(f), nod=-0.30 + 0.12 * C(f - 0.6), bounce=1.4 * C(f - 1), rf=(1.6, 0.4, 0), lf=(-1.6, 0.4, 0)), {"low": 2.4, "tired": 1}, 95, None) for f in [i / 6 * TAU for i in range(6)]]

def crack(p, g):
    """もろい岩：ひびの入った岩。prize なら、ひびから中の宝の金色がもれている"""
    import random
    sc = Scene(); sc.mat("rock", "#a39a90", k=1.15)
    sc.mat("crack", "#ffd35a" if p.get("prize") else "#2b2436", glow=True)
    rockpiece(sc, (0, 0, 8.5), (14.6, 14.6, 16.5), "rock", 21, cuts=10, lo=0.80, hi=0.93, line=1.3, floor=0)
    rnd = random.Random(3)
    for i in range(5):
        a = i / 5 * TAU + 0.3
        pts = []
        for j in range(6):
            z = 21.5 - j * 4.0
            r = 14.6 * math.sqrt(max(0.05, 1 - ((z - 8.5) / 16.5) ** 2)) * 0.93
            b = a + rnd.uniform(-0.17, 0.17)
            pts.append((r * math.cos(b), r * math.sin(b), z))
        for q, w in zip(pts, pts[1:]): sc.limb(q, w, 0.95, 0.95, "crack", op=2)
        if i % 2 == 0: sc.limb(pts[2], (pts[2][0] * 0.9 - pts[2][1] * 0.42, pts[2][1] * 0.9 + pts[2][0] * 0.42, pts[2][2] - 4), 0.9, 0.7, "crack", op=2)
    return sc
