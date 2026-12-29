"""ゲームで要る、モックには無かった動き（2026-12-29）：痛い姿・技の姿・スライムのとびかかり・ぬしの変わった形。
痛い姿（hurt）は、はじめの1コマが のけぞり、残りは ふらふらする くり返し（目を回している間も使う）。"""
import math
from body import pose
from anim import TAU
from foes3 import seq, loop, L4
import atlas, foes, bosses
S, C = math.sin, math.cos
A = {n: c["clips"]["idle"] for n, c in atlas.CAST.items() if "idle" in c["clips"]}

def dazed(first, sway, n=6, ms=95):
    """のけぞる1コマ ＋ ふらふらする n コマ。sway(f) は (姿, 持ち物)。"""
    return lambda: [(*first, 110, None)] + [(*sway(i / n * TAU), ms, None) for i in range(n)]

def person(name, **hold):
    """人の形の敵：のけぞって手がうき、そのあと ふらつく。持ち物は、立っているときのまま。"""
    p0, g0 = A[name]()[0][:2]
    keep = {k: p0[k] for k in ("rw", "lw") if p0.get(k) is not None}
    keep.update(hold)
    off = lambda t, d: tuple(a + b for a, b in zip(t, d))
    back = dict(rh=(5.6, 4.4, 1.2), lh=(5.2, 4.8, -0.4))
    for k in keep:
        if k in ("rw", "lw"): keep[k] = off(keep[k], (1.4 if k == "rw" else -1.4, 1.0, 4.0))
        else: back[k] = keep[k]
    loose = {k: v for k, v in keep.items() if k in ("rw", "lw")}
    first = pose(**{**back, **loose}, lean=-0.50, side=0.16, twist=0.4, sink=1.0, y=-2.4, rf=(1.0, 4.0, 2.2), lf=(-0.6, -2.0, 0), nod=0.40, sway=3.0, swayx=1.4, bounce=-2.0, flare=1.4, blink=2, mouth="open")
    low = {k: off(v, (0, -1.0, -4.6)) for k, v in loose.items()}
    def sway(f):
        q = dict(rh=(3.2, 1.6 + S(f), -5.0), lh=(3.2, 1.6 - S(f), -5.0))
        for k in hold: q[k] = hold[k]
        return (pose(**{**q, **low}, lean=0.10 + 0.08 * C(f), side=0.15 * S(f), sink=1.8 + 0.5 * C(2 * f), x=0.9 * S(f), rf=(1.2, 0.8, 0), lf=(-1.2, -0.8, 0), nod=0.14 + 0.10 * C(f), tilt=0.22 * S(f - 0.7),
                     sway=0.6 * C(f), swayx=1.6 * S(f - 0.8), bounce=0.6 * C(f), blink=2), g0)
    return dazed((first, g0), sway)

def own(first, sway, g=None):
    return dazed((first, g or {}), lambda f: (sway(f), g or {}))

Z4 = L4((0, 0), (0, 0), (0, 0), (0, 0))
WIDE = lambda s: {(1, 1): (s, 0), (1, -1): (-s, 0), (0, 1): (-s, 0), (0, -1): (s, 0)}

HURT = {
    "slime": own(dict(sq=0.55, tip=-2.6, tipy=2.4, lean=-0.25, mouth=2, blink=1), lambda f: dict(sq=0.22 + 0.10 * C(2 * f), tip=2.2 * S(f), tipy=0.4, lean=0.06 * C(f), blink=1, mouth=1)),
    "wolf": own(dict(low=0.6, y=-3, pitch=0.16, hz=2.0, hpitch=0.35, jaw=0.7, ear=1.0, tail=(1.4, -2.0), legs=WIDE(1.6)),
                lambda f: dict(low=2.2 + 0.4 * C(2 * f), hz=-2.4 + 0.6 * C(f), hpitch=-0.28, jaw=0.25, ear=1.0, tail=(1.0 * S(f), -2.6), pitch=0.03 * S(f), legs=WIDE(1.4 + 0.3 * S(f)))),
    "shadow": own(dict(rise=4, lean=-0.35, y=-3, rh=(10, 2, 20), lh=(10, 2, 20), jaw=2), lambda f: dict(f=f, rise=-3 + S(2 * f), lean=0.20 * S(f), rh=(8, 3, 4), lh=(8, 3, 4), jaw=1, nod=-0.1)),
    "ghost": own(dict(z=7, lean=-0.35, st=1.16, blink=1, wide=1, rh=(12, 1, 20), lh=(12, 1, 20)), lambda f: dict(f=f, z=3.6 + S(2 * f), lean=0.10 * S(f), st=0.90 + 0.04 * C(f), blink=1, rh=(8, 5, 5), lh=(8, 5, 5), nod=0.10 * C(f))),
    "bomber": own(dict(z=9, y=-3, r=0.86, w=2, nod=-0.3), lambda f: dict(f=f, z=5 + S(2 * f), r=0.90 + 0.05 * S(f), w=1, nod=0.16 * S(f))),
    "bat": own(dict(a=0.9, z=17, y=-3, pitch=-0.6, jaw=1, ear=2), lambda f: dict(a=-0.35 + 0.35 * S(2 * f), z=9 + 1.2 * S(2 * f), pitch=0.10 * S(f), jaw=1, ear=1.6)),
    "wasp": own(dict(fl=1, z=16, y=-4, pitch=-0.8, curl=0.7), lambda f: dict(fl=int(f / TAU * 6) % 2, z=8 + 0.8 * S(2 * f), pitch=0.14 * S(f), curl=0.55)),
    "boar": own(dict(y=-3, pitch=0.18, hz=2.4, hp=0.35, ear=1, legs=WIDE(1.6)), lambda f: dict(low=1.6 + 0.3 * C(2 * f), hz=-1.6 + 0.6 * C(f), hp=0.02 + 0.08 * S(f), ear=1, pitch=0.03 * S(f), legs=WIDE(1.2 + 0.3 * S(f)), tw=f)),
    "goat": own(dict(y=-3, pitch=0.22, hz=2.4, hp=0.4, bd=1, legs=WIDE(1.6)), lambda f: dict(f=f, low=1.4 + 0.3 * C(2 * f), hz=-1.8 + 0.6 * C(f), hp=-0.15 + 0.08 * S(f), bd=S(f), pitch=0.03 * S(f), legs=WIDE(1.2 + 0.3 * S(f)))),
    "beetle": own(dict(y=-2, z=1.6, pitch=-0.22, hp=-0.3), lambda f: dict(f=f, z=-0.5, hp=0.18 * S(f), pitch=0.04 * C(f), open=0.0)),
    "mimic": own(dict(open=0.9, sq=-0.3, up=2, y=-3, pitch=-0.16, tongue=1.3, kick=1), lambda f: dict(f=f, open=0.42 + 0.10 * C(2 * f), tongue=1.4, sq=0.30 + 0.08 * C(2 * f), pitch=0.05 * S(f))),
    "gazer": own(dict(lid=0.7, lean=-0.28, y=-2, iris=0.5, rh=(12, 2, 16), lh=(12, 2, 16)), lambda f: dict(z=-1.2 + 0.4 * C(2 * f), side=0.14 * S(f), lid=0.5, look=(0.5 * S(f), 0.4 * C(f)), iris=0.7, rh=(12.0, 3, 3), lh=(12.0, 3, 3))),
    # ぬし
    "mute": own(dict(lean=-0.18, z=1.0, y=-4, nod=0.35, rh=(22, 4, 22), lh=(22, 4, 22), eye=0.2, jaw=2.2, brow=0.4), lambda f: dict(lean=0.30 + 0.04 * C(f), side=0.07 * S(f), z=-3.4 + 0.6 * C(2 * f), nod=-0.16 + 0.06 * C(f), rh=(18, 12, 3), lh=(18, 12, 3), eye=0.25, jaw=1.2, cs=S(f))),
    "snake": own(dict(head=(3, 2, 42), hp=0.5, jaw=0.9, tg=1.2, turn=0.25, shut=1), lambda f: dict(f=f, head=(5.0 * S(f), 18 + 2 * C(f), 16 + 1.5 * S(2 * f)), hp=0.10, turn=0.25 * S(f), tg=1.6, jaw=0.25, shut=1)),
    "igna": own(dict(h=1.12, lean=-0.22, jaw=1.2, brow=0, rh=(25, 2, 22), lh=(25, 2, 22)), lambda f: dict(f=f, h=0.76 + 0.03 * C(2 * f), lean=0.08 * C(f), jaw=0.8, bub=f / TAU, rh=(26, 9, 5), lh=(26, 9, 5))),
    "varga": own(dict(pitch=0.16, y=-4, hz=4, hp=0.30, jaw=0.8, turn=0.25, legs=WIDE(1.6)), lambda f: dict(f=f, tw=f, low=2.6 + 0.4 * C(2 * f), hz=-4 + 0.8 * C(f), hp=-0.10, jaw=0.35, turn=0.16 * S(f), legs=WIDE(1.6))),
    "melissa": own(dict(fl=1, z=28, y=-5, pitch=-0.35, hp=-0.3, arm=(13, 4, 9), curl=0.5), lambda f: dict(f=f, fl=int(f / TAU * 6) % 2, z=14 + 1.0 * S(2 * f), pitch=0.10 * S(f), curl=0.5, hp=0.18, arm=(9, 8, -7))),
    "midas": own(dict(open=0.95, sq=-0.3, up=3, y=-4, pitch=-0.14, tongue=1.3, kick=1), lambda f: dict(f=f, open=0.55 + 0.10 * C(2 * f), tongue=1.5, sq=0.35 + 0.08 * C(2 * f), pitch=0.04 * S(f))),
    "lux": own(dict(z=6, lean=-0.30, y=-4, rh=(16, 3, 24), lh=(14, 3, 24), staff=(0.6, 0.1, 0.8), nod=0.3), lambda f: dict(f=f, z=1.4 + 0.6 * S(2 * f), lean=0.16, side=0.10 * S(f), rh=(13, 9, 10), lh=(10, 9, 8), staff=(0.22, 0.2, 1), nod=-0.12, spin=0.2 * S(f))),
    "chrono": own(dict(z=8, lean=-0.25, y=-4, rh=(27, 2, 26), lh=(27, 2, 26), squint=1, r1=1), lambda f: dict(f=f, z=3 + 0.8 * S(2 * f), lean=0.12, side=0.08 * S(f), rh=(23, 12, 9), lh=(23, 12, 9), squint=0.7, r1=0.3 * S(f), hand1=-f, hand2=2.0, hz=-1.0 + 0.6 * C(f))),
    "bright": own(dict(z=7, lean=-0.22, wing=0.9, eye=1, rh=(14, 3, 30), lh=(14, 3, 30), nod=0.25), lambda f: dict(f=f, z=2.6 + 0.8 * S(2 * f), lean=0.14, wing=-0.45 + 0.08 * S(f), eye=0.3, nod=-0.14, rh=(8, 10, 14), lh=(8, 10, 14), spin=0.1 * S(f))),
}
HURT["dorgan"], HURT["nox"] = HURT["mute"], HURT["lux"]
for _n in ("goblin", "archer", "shield", "spear", "lobber", "mage", "dark_knight", "king", "roland"):
    HURT[_n] = person(_n, **({"rh": (-2.6, 7.6, -7.4), "lh": (-2.6, 7.6, -7.4)} if _n == "lobber" else {}))

def slime_attack():
    """とびかかる：平たくつぶれて力をため、体をのばして前へとび、着地でつぶれる。"""
    return [(dict(sq=0.35, tipy=-0.6), {}, 70, None), (dict(sq=0.66, tipy=-1.4, mouth=1), {}, 90, None), (dict(sq=0.80, tipy=-1.6, mouth=1), {}, 240, None),
            (dict(sq=-0.55, up=5, y=3, lean=0.40, tipy=2.4, mouth=3), {}, 50, None), (dict(sq=-0.42, up=8, y=6, lean=0.55, tipy=2.0, mouth=3), {}, 70, "hit"),
            (dict(sq=0.80, y=5, tipy=-0.8, mouth=1), {"land": 0}, 100, None), (dict(sq=0.30, y=3, tipy=0.8), {"land": 1}, 90, None), (dict(sq=-0.10, tipy=0.4), {}, 110, None)]

# ---- ぬしの技（cast：魔法・弾・ほえる。はじめの2コマで形になり、さいごのコマで止まる）
def king_cast():
    """右うでの剣を まっすぐ上へ かかげる。"""
    st = dict(rf=(0.8, 2.2, 0), lf=(-0.8, -2.2, 0))
    return [(pose(rh=(1.8, 3.4, 3.4), lh=(2.6, 0.6, -6.2), lean=0.04, sink=1.6, **st), {"sword": (0.12, 0.30, 0.95)}, 60, None),
            (pose(rh=(1.4, 3.0, 9.4), lh=(4.4, -1.6, -4.4), lean=-0.14, sink=-0.4, nod=-0.06, bounce=1.0, sway=-1.6, flare=1.2, **st), {"sword": (0.02, 0.06, 1.0)}, 160, None),
            (pose(rh=(1.4, 3.0, 9.0), lh=(4.2, -1.4, -4.8), lean=-0.12, sink=0.0, nod=-0.04, bounce=-0.4, sway=0.4, flare=0.6, **st), {"sword": (0.04, 0.08, 1.0)}, 200, None)]
def roland_cast():
    """剣を前へ つき出して、号令する。"""
    st = dict(rf=(0.8, 4.0, 0), lf=(-0.8, -3.6, 0), lw=(-8.0, -1.0, -9.0))
    return [(pose(rw=(6.0, 5.0, 2.0), lean=0.0, sink=1.0, **st), {"sword": (0.10, 0.30, 0.95)}, 60, None),
            (pose(rw=(3.0, 11.0, -1.0), twist=0.35, lean=0.18, sink=1.6, y=2, sway=-2.6, bounce=1.0, flare=1.0, **st), {"sword": (-0.02, 1.0, 0.16)}, 160, None),
            (pose(rw=(3.0, 10.8, -1.6), twist=0.35, lean=0.16, sink=1.6, y=2, sway=0.4, bounce=-0.4, **st), {"sword": (-0.02, 1.0, 0.12)}, 200, None)]
def titan_cast():
    """両うでを広げて、ほえる。"""
    return seq((dict(lean=0.16, z=-1.6, rh=(18, 9, 14), lh=(18, 9, 14), eye=1, brow=0.8), {}, 60), (dict(lean=-0.14, z=2.0, nod=0.30, rh=(24, 2, 34), lh=(24, 2, 34), jaw=2.6), {}, 160), (dict(lean=-0.12, z=1.6, rh=(24.5, 2, 33), lh=(24.5, 2, 33), jaw=2.4), {}, 200))
def snake_cast():
    """かま首をもたげて、毒をはく。"""
    return seq((dict(f=0.6, head=(0, 2, 46), hp=-0.05, nb=-5, jaw=0.3), {}, 60), (dict(f=1.4, head=(0, 17, 40), hp=0.10, nb=2, jaw=1.0, tg=1.4), {}, 160), (dict(f=2.0, head=(0, 15, 41), jaw=0.7), {}, 200))
def igna_cast():
    return seq((dict(f=1, h=0.90, jaw=0.4, rh=(24, 6, 16), lh=(24, 6, 16), brow=1.0), {}, 60), (dict(f=2, h=1.22, lean=-0.10, jaw=1.3, rh=(24, 2, 44), lh=(24, 2, 44)), {}, 160), (dict(f=3, h=1.18, jaw=1.1, rh=(24, 2, 42), lh=(24, 2, 42)), {}, 200))
def melissa_cast():
    return seq((dict(fl=0, z=28, y=-2, pitch=-0.10, arm=(11, 7, 6), curl=0.36), {}, 60), (dict(fl=1, z=27, y=2, pitch=0.18, arm=(7, 15, 4), curl=0.24, hp=0.1), {}, 80), (dict(fl=0, z=27.4), {}, 60), (dict(fl=1, z=27), {}, 60))
def midas_cast():
    return seq((dict(open=0.2, sq=0.4, tongue=0.4), {}, 60), (dict(open=1.35, sq=-0.25, tongue=1.3, f=1, pitch=-0.06), {"coins": 0}, 90), (dict(open=1.25, sq=-0.1, f=2), {"coins": 1}, 110), (dict(open=1.1, sq=0.05, f=3), {}, 200))
def chrono_cast():
    return seq((dict(red=1, r1=0.6, hand1=1, z=8, rh=(21, 4, 26), lh=(21, 4, 26), squint=0.3), {}, 60), (dict(red=1, r1=1.4, hand1=2.4, z=9, lean=0.10, rh=(15, 17, 24), lh=(15, 17, 24)), {}, 120), (dict(red=1, r1=2.2, hand1=3.8, z=9, rh=(16, 16, 23), lh=(16, 16, 23)), {}, 200))

def curl():
    return [(dict(ball=0.0, z=-1.5), {}, 200, None)]
def roll():
    return [(dict(ball=i / 8 * TAU, z=[0, 1.0, 0.4, 0, 1.0, 0.4, 0, 0][i]), {"land": i % 3}, 45, None) for i in range(8)]
def shut():
    return [(dict(open=0.0, tongue=0, sq=0.0), {}, 400, None)]

def decoy():
    return [(dict(open=0.0, tongue=0, sq=0.0, tail=0), {}, 400, None)]

def still(clip, k):
    """その場で動くように、前へ進む分（y）を k 倍に縮める（ゲームでは、敵そのものが前へ動く）。"""
    def fn():
        out = []
        for p, g, ms, fx in clip():
            p = dict(p)
            for q in ("y", "ly"):
                if p.get(q): p[q] = p[q] * k
            out.append((p, g, ms, fx))
        return out
    return fn
