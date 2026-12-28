"""モックに出す人と敵と、その動きの一覧。"""
import math
from anim import *
from anim import TAU
import foes, foes2, foes3, bosses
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

HERO = dict(idle=idle, walk=walk, slash=slash, slash2=slash2, slash3=slash3, drop=drop, leap=leap, hurt=hurt, shoot=shoot, cast=cast, drink=drink, crouch=crouch, dodge=dodge, die=die)
# 名前 → [部品のあるファイル, 関数, 動き, 大きさ, 敵か]
CAST = {}
for h in ("hero_b",):          # 主人公はユーザーが B（青い帽子と赤いえり巻き）に決めた。a（紺の外とう）と c（苔色のポンチョ）は hero.py に残してある
    CAST[h] = dict(mod="hero", fn=h, clips=HERO, w=104, h=104, cy=72, foe=False, zoom=1.0)
for k in GEST:
    CAST[k] = dict(mod="people", fn=k, clips=dict(gest=GEST[k], walk=lambda k=k: walk(**{**WALKP.get(k, {}), **HOLD.get(k, {})})), w=64, h=64, cy=50, foe=False, zoom=1.0)
CAST["slime"] = dict(mod="foes", fn="slime", clips=dict(idle=foes.slime_idle, walk=foes.slime_hop), w=72, h=72, cy=52, foe=True, zoom=1.0)
CAST["goblin"] = dict(mod="foes", fn="goblin", clips=dict(idle=foes.goblin_idle, walk=foes.goblin_walk, attack=foes.goblin_attack), w=96, h=96, cy=62, foe=True, zoom=1.0)
CAST["wolf"] = dict(mod="foes", fn="wolf", clips=dict(idle=foes.wolf_idle, walk=foes.wolf_run, attack=foes.wolf_attack), w=112, h=104, cy=62, foe=True, zoom=1.0)
CAST["king"] = dict(mod="foes", fn="king", clips=dict(idle=foes.king_idle, walk=foes.king_walk, attack=foes.king_attack), w=230, h=230, cy=150, foe=True, zoom=1.3)

def _three(M, n, k=None): return {c: getattr(M, f"{k or n}_{c}") for c in ("idle", "walk", "attack")}
# 残りの敵16種。名前 → [ファイル, 広さ, 高さ, 足もと, 大きさ]
for n, M, w, h, cy, z in (("archer", foes2, 130, 120, 82, 1.0), ("shield", foes2, 130, 120, 82, 1.0), ("spear", foes2, 160, 130, 84, 1.0), ("lobber", foes2, 140, 130, 90, 1.0), ("mage", foes2, 140, 130, 88, 1.0),
                          ("shadow", foes3, 160, 140, 92, 1.0), ("ghost", foes3, 140, 130, 88, 1.0), ("bomber", foes3, 150, 130, 88, 1.0), ("bat", foes3, 130, 130, 88, 1.0), ("wasp", foes3, 130, 130, 88, 1.15),
                          ("boar", foes3, 160, 130, 80, 1.05), ("goat", foes3, 140, 130, 84, 1.05), ("beetle", foes3, 150, 130, 80, 1.05), ("mimic", foes3, 140, 130, 84, 1.0), ("gazer", foes3, 150, 140, 90, 1.05)):
    CAST[n] = dict(mod=M.__name__, fn=n, clips=_three(M, n), w=w, h=h, cy=cy, foe=True, zoom=z)
CAST["dark_knight"] = dict(mod="foes2", fn="dark_knight", clips=dict(idle=foes2.kn_idle, walk=foes2.kn_walk, attack=foes2.dk_attack), w=190, h=170, cy=104, foe=True, zoom=1.0)
# 大きさ：前にユーザーが「敵を大きく」と決めているので、今のゲームと見くらべて小さく見える物を、描く細かさは同じまま大きくする
BIG = dict(slime=1.2, goblin=1.1, wolf=1.25, archer=1.1, shield=1.15, spear=1.1, lobber=1.2, mage=1.1, shadow=1.1, ghost=1.25, bomber=1.2, bat=1.1, wasp=1.1, boar=1.35, goat=1.2, beetle=1.4, mimic=1.4, gazer=1.3, dark_knight=1.1)
for n, z in BIG.items():
    c_ = CAST[n]; c_.update(zoom=c_["zoom"] * z, w=int(c_["w"] * z + 1) // 2 * 2, h=int(c_["h"] * z + 1) // 2 * 2, cy=int(c_["cy"] * z))
# ぬし11体
for n, z in (("mute", 1.65), ("snake", 1.45), ("igna", 1.45), ("roland", 1.35), ("dorgan", 1.65), ("varga", 1.5), ("melissa", 1.4), ("midas", 1.3), ("lux", 1.35), ("nox", 1.35), ("chrono", 1.5), ("bright", 1.65)):
    big = z > 1.55
    CAST[n] = dict(mod="bosses", fn=n, clips=_three(bosses, n), w=350 if big else 300, h=350 if big else 300, cy=226 if big else 190, foe=True, zoom=z)
# ぬしの点は2倍（半分の細かさ）。ユーザーの感想「ドット感ないのは解像度が高すぎるから」（2026-12-29 06:25）。形も、細かい部品をへらして大きな点に合わせてある
for n in ("mute", "snake", "igna", "roland", "dorgan", "varga", "melissa", "midas", "lux", "nox", "chrono", "bright", "king"): CAST[n].update(dot=2, w=CAST[n]["w"] // 4 * 4, h=CAST[n]["h"] // 4 * 4)
