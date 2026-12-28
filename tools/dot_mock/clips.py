"""モックに出す人と敵と、その動きの一覧。"""
import math
from anim import *
from anim import TAU
import foes
from body import pose

def loop(n, ms, fn):
    out = []
    for i in range(n):
        r = fn(i / n * TAU, i)
        p, g = r if isinstance(r, tuple) else (r, {})
        out.append((p, g, ms, None))
    return out

B = lambda f, **k: pose(**{**dict(sink=0.45 + 0.45 * math.cos(f), nod=0.03 * math.cos(f - 0.8), bounce=0.3 * math.cos(f - 1.2), sway=0.35 * math.sin(f - 0.6), swayx=0.4 * math.sin(f)), **k})
s, c = math.sin, math.cos

# しぐさ：立っているだけで、その人が分かるように
GEST = {
    # ミナ：手をふる
    "mina": lambda: loop(8, 95, lambda f, i: B(f, lh=(3.4 + 1.8 * s(2 * f), 1.6, 6.6 + 0.5 * c(2 * f)), rh=(-0.8, 3.6, -5.8), side=0.05 * s(f), tilt=0.10 * s(f), bounce=0.6 * c(2 * f - 1), swayx=0.8 * s(f - 0.6), blink=1 if i == 6 else 0)),
    # セナ：うでを組んで、遠くを見る
    "sena": lambda: loop(8, 170, lambda f, i: B(f, rh=(-3.6, 4.4, -4.0), lh=(-3.4, 4.8, -4.8), look=0.35 * max(-1, min(1, 1.6 * s(f))), swayx=0.7 * s(f - 0.5), blink=1 if i == 4 else 0)),
    # ハナ：とびはねる
    "hana": lambda: loop(8, 80, lambda f, i: pose(up=max(0, 5.0 * s(f)), sink=max(0, -2.4 * s(f)), rh=(3.4, 1.0, 1.5 + 5.0 * s(f)), lh=(3.4, 1.0, 1.5 + 5.0 * s(f)), rf=(0.4, 0, max(0, 1.4 * s(f))), lf=(-0.4, -0.6 * s(f), max(0, 1.8 * s(f))), bounce=-2.4 * c(f - 0.3), swayx=0.4 * s(f), mouth="open")),
    # ミロ：金づちをふるう
    "miro": lambda: [(pose(rh=(1.6, 2.6, 6.4), lh=(-0.4, 5.4, -4.8), lean=-0.10, twist=-0.35, sink=0.4, rf=(0.4, -1.6, 0), lf=(-0.4, 1.6, 0), bounce=0.4), {"hammer": (0.15, -0.45, 0.85)}, 130, None),
                     (pose(rh=(1.4, 1.4, 7.4), lh=(-0.4, 5.2, -4.6), lean=-0.18, twist=-0.45, sink=0.2, rf=(0.4, -1.6, 0), lf=(-0.4, 1.6, 0), bounce=0.8), {"hammer": (0.1, -0.75, 0.6)}, 190, None),
                     (pose(rh=(0.6, 6.4, 1.0), lh=(-0.2, 5.0, -5.4), lean=0.16, twist=0.05, sink=1.2, rf=(0.4, -1.6, 0), lf=(-0.4, 1.6, 0), bounce=0.8), {"hammer": (0.0, 0.75, 0.6)}, 45, None),
                     (pose(rh=(0.0, 6.6, -4.4), lh=(-0.2, 4.8, -5.8), lean=0.32, twist=0.20, sink=2.0, rf=(0.4, -1.6, 0), lf=(-0.4, 1.6, 0), bounce=-0.8), {"hammer": (0.0, 0.95, -0.2)}, 110, None),
                     (pose(rh=(0.0, 6.6, -3.4), lh=(-0.2, 4.8, -5.6), lean=0.28, twist=0.15, sink=1.7, rf=(0.4, -1.6, 0), lf=(-0.4, 1.6, 0), bounce=0.6), {"hammer": (0.0, 0.95, 0.15)}, 90, None),
                     (pose(rh=(0.8, 5.0, 0.4), lh=(-0.3, 5.0, -5.2), lean=0.10, twist=-0.05, sink=1.0, rf=(0.4, -1.6, 0), lf=(-0.4, 1.6, 0)), {"hammer": (0.1, 0.6, 0.75)}, 130, None)],
    # おばあさん：つえにもたれて、うなずく
    "granny": lambda: loop(8, 150, lambda f, i: B(f, rh=(0.4, 5.2, -3.4), lh=(-1.8, 5.0, -3.8), nod=0.16 * max(0, s(f)), bounce=0.4 * s(f - 0.6), tilt=0.05 * s(f))),
    # 町長：ひげをなでる
    "bald": lambda: loop(8, 140, lambda f, i: B(f, rh=(1.4, 4.4, -4.2), lh=(-3.2, 5.6, -0.6 - 2.0 * (0.5 + 0.5 * s(f))), nod=-0.04 + 0.05 * s(f), tilt=0.06 * s(f - 0.8), blink=1 if i == 5 else 0)),
    # リナ：胸の灯りに手をそえる
    "lina": lambda: loop(8, 170, lambda f, i: B(f, rh=(-2.8, 4.6, -6.6), lh=(-2.8, 4.8, -6.2), nod=0.06 + 0.05 * s(f), swayx=0.8 * s(f - 0.8), sway=0.4 * c(f), blink=1 if i in (3, 4) else 0)),
    # ダン：こしに手をあてて、笑う
    "dan": lambda: loop(8, 110, lambda f, i: B(f, rh=(3.6, 1.0, -5.6), lh=(3.6, 1.0, -5.6), lean=-0.06, nod=-0.10 - 0.04 * abs(s(f)), bounce=0.5 * s(2 * f), sink=0.3 + 0.35 * c(2 * f), blink=1)),
}
HOLD = {"granny": dict(rh=(0.4, 5.2, -3.4)), "bald": dict(rh=(1.4, 4.4, -4.2))}
WALKP = {"hana": dict(n=8, ms=65, stride=4.4, lift=3.4, hop=1.5), "granny": dict(n=8, ms=120, stride=2.6, lift=1.4, hop=0.5, arm=1.6, lean=0.04), "bald": dict(n=8, ms=110, stride=3.2, lift=1.6, hop=0.6, arm=2.0, lean=0.03),
         "mina": dict(n=8, ms=80, stride=4.6, lift=3.2, hop=1.2), "lina": dict(n=8, ms=95, stride=4.0, lift=2.2, hop=0.7, arm=2.4), "dan": dict(n=8, ms=95, stride=5.4, lift=3.2, hop=0.9)}

HERO = dict(idle=idle, walk=walk, slash=slash, drop=drop, leap=leap, hurt=hurt)
# 名前 → [部品のあるファイル, 関数, 動き, 大きさ, 敵か]
CAST = {}
for h in ("hero_a", "hero_b", "hero_c"):
    CAST[h] = dict(mod="hero", fn=h, clips=HERO, w=104, h=104, cy=72, foe=False, zoom=1.0)
for k in GEST:
    CAST[k] = dict(mod="people", fn=k, clips=dict(gest=GEST[k], walk=lambda k=k: walk(**{**WALKP.get(k, {}), **HOLD.get(k, {})})), w=64, h=64, cy=50, foe=False, zoom=1.0)
CAST["slime"] = dict(mod="foes", fn="slime", clips=dict(idle=foes.slime_idle, walk=foes.slime_hop), w=72, h=72, cy=52, foe=True, zoom=1.0)
CAST["goblin"] = dict(mod="foes", fn="goblin", clips=dict(idle=foes.goblin_idle, walk=foes.goblin_walk, attack=foes.goblin_attack), w=96, h=96, cy=62, foe=True, zoom=1.0)
CAST["wolf"] = dict(mod="foes", fn="wolf", clips=dict(idle=foes.wolf_idle, walk=foes.wolf_run, attack=foes.wolf_attack), w=112, h=104, cy=62, foe=True, zoom=1.0)
CAST["king"] = dict(mod="foes", fn="king", clips=dict(idle=foes.king_idle, walk=foes.king_walk, attack=foes.king_attack), w=230, h=230, cy=150, foe=True, zoom=1.3)
