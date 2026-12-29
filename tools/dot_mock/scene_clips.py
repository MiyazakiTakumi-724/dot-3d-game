"""場面（イベントシーン）で使う、人の姿（2026-12-29）。どれも、はじめの1コマで形へ入り、残りをくり返す（loop=1）。
raise 両手を上げる・reach 両手を前へ・kneel ひざをつく・sword 剣をかまえる・cover 手で顔をおおう・hurt 痛い・down 横たわる。"""
import math
from body import pose
from anim import TAU
S, C = math.sin, math.cos

def breathe(enter, body, n=4, ms=210, g=None, eblink=None):
    """enter：入るときの1コマ（60ms）。body(f)：息をしている間の姿。"""
    def fn():
        out = [(pose(**enter), dict(g or {}), 70, None)]
        for i in range(n):
            f = i / n * TAU
            q = body(f)
            if i == n - 1 and "blink" not in q: q["blink"] = 1
            out.append((pose(**q), dict(g or {}), ms if i != n - 1 else 110, None))
        return out
    return fn

RAISE = breathe(dict(rw=(8.4, 3.0, 2.0), lw=(-8.4, 3.0, 2.0), sink=1.6, bounce=1.0),
                lambda f: dict(rw=(9.2 + 0.6 * S(f), 1.6, 10.6 + 0.6 * C(f)), lw=(-9.2 + 0.6 * S(f), 1.6, 10.6 - 0.6 * C(f)), lean=-0.10, sink=0.2 + 0.4 * C(f), nod=-0.12, bounce=0.6 * C(f - 1), sway=0.4 * S(f), swayx=0.5 * S(f - 0.6), rf=(0.6, 0.4, 0), lf=(-0.6, -0.4, 0), mouth="open", blink=0))
REACH = breathe(dict(rh=(0.6, 4.4, -4.4), lh=(0.6, 4.4, -4.4), sink=1.4, bounce=0.8),
                lambda f: dict(rh=(-1.4, 7.8, -1.6 + 0.3 * C(f)), lh=(-1.4, 7.8, -1.6 + 0.3 * C(f)), lean=0.18, sink=0.9 + 0.35 * C(f), rf=(0.4, -2.0, 0), lf=(-0.4, 2.4, 0), nod=0.05, sway=-0.4 + 0.3 * S(f), swayx=0.3 * S(f - 0.6), bounce=0.3 * C(f - 1)))
KNEEL = breathe(dict(sink=3.0, lean=0.20, rh=(1.2, 3.0, -6.0), lh=(1.2, 3.0, -6.0), rf=(0.4, -3.0, 0.4), lf=(-0.4, 2.6, 0), bounce=-1.0),
                lambda f: dict(sink=5.0 + 0.25 * C(f), lean=0.24, rh=(0.8, 3.0, -6.8), lh=(-0.4, 5.6, -5.4), rf=(0.6, -5.4, 0.6), lf=(-0.8, 3.4, 0), nod=0.12 + 0.02 * C(f), sway=0.3 * S(f), swayx=0.3 * S(f - 0.6), bounce=0.3 * C(f - 1), flare=0.8))
SWORD = breathe(dict(rh=(2.6, 0.6, -2.0), lh=(1.8, 2.6, -5.6), twist=-0.4, sink=1.4, bounce=0.8),
                lambda f: dict(rh=(-0.2, 6.8, -3.0 + 0.25 * C(f)), lh=(2.4, -1.8, -5.4), twist=0.20, hip=0.12, lean=0.10, sink=1.5 + 0.35 * C(f), rf=(0.8, 3.0, 0), lf=(-0.8, -2.8, 0), look=-0.12, sway=0.4 * S(f), swayx=0.4 * S(f - 0.6), bounce=0.3 * C(f - 1), blink=0), g={"sword": (0.06, 0.74, 0.67)})
COVER = breathe(dict(rh=(-0.6, 5.0, -0.6), lh=(-0.6, 5.0, -0.6), sink=1.0, bounce=0.6),
                lambda f: dict(rh=(-2.4, 6.4, 3.6), lh=(-2.4, 6.4, 3.6), lean=0.08, nod=0.16, sink=0.9 + 0.35 * C(f), sway=0.3 * S(f), swayx=0.3 * S(f - 0.6), bounce=0.3 * C(f - 1), blink=1))
def HURT():
    """のけぞってから、ふらふらする。"""
    first = (pose(lean=-0.44, side=0.16, twist=0.4, sink=1.0, y=-2.0, rh=(5.6, 4.4, 1.0), lh=(5.2, 4.8, -0.4), rf=(1.0, 3.6, 2.2), lf=(-0.6, -2.0, 0), nod=0.38, sway=2.8, swayx=1.4, bounce=-1.8, flare=1.2, blink=2, mouth="open"), {}, 110, None)
    out = [first]
    for i in range(4):
        f = i / 4 * TAU
        out.append((pose(lean=0.14 + 0.05 * C(f), side=0.10 * S(f), sink=2.0 + 0.4 * C(f), rh=(0.6, 4.4, -5.2), lh=(2.0, 1.4, -6.4), rf=(1.0, 0.8, 0), lf=(-1.0, -0.8, 0), nod=0.18 + 0.06 * C(f), tilt=0.12 * S(f - 0.7), swayx=1.0 * S(f - 0.8), bounce=0.4 * C(f), blink=2), {}, 140, None))
    return out
def DOWN():
    """横たわる：息をしているのが、背中の上下で分かる（とまった1コマでも使う）。"""
    return [(pose(pitch=1.50, up=4.6, sink=0.6, rh=(4.8, 1.0, 3.6), lh=(5.0, 1.0, 1.2), rf=(1.6, 0.6, 0), lf=(-1.8, 0.8, 0.4), look=1.3, blink=1, sway=0.2, swayx=0.6), {}, 1000, None)]
ALL = dict(**{"raise": RAISE}, reach=REACH, kneel=KNEEL, sword=SWORD, cover=COVER, hurt=HURT, down=DOWN)

# つえをつく人は、つえの手をそのまま（kneel と down のほか）
def keep(clip, **hold):
    def fn():
        return [({**p, **hold}, g, ms, fx) for p, g, ms, fx in clip()]
    return fn

# ---- 闇の王（場面と、戦いの構え）。左手が、うらから 右うでをつかんで止める hold と、かぶとをかくす cover は、戦いでも使う
HOLD = dict(rh=(1.6, -0.4, 9.4), lh=(-11.0, -3.4, 5.4))
UP, REST = (0.38, -0.12, 0.92), (0.42, 0.62, -0.60)
def king_hold():
    out = []
    for i in range(4):
        f = i / 4 * TAU
        out.append((pose(**HOLD, twist=-0.22 + 0.03 * C(f), sink=0.7 + 0.4 * S(f), lean=-0.18 - 0.03 * S(f), side=-0.02 - 0.03 * S(f), rf=(0.8, 2.2, 0), lf=(-0.8, -2.2, 0), sway=-0.4 + 0.3 * C(f), swayx=0.6 * S(f), nod=0.12), {"sword": (0.38 + 0.04 * S(f), -0.12 - 0.05 * S(f), 0.92)}, 130, None))
    return out
def king_cover():
    """左手で、かぶとの目をかくす。"""
    st = dict(rf=(0.4, 0.8, 0), lf=(-0.4, -0.8, 0))
    out = [(pose(rh=(2.6, 2.4, -7.0), lw=(-6.0, 13.0, 0.0), sink=0.8, **st), {"sword": REST}, 60, None)]
    for i in range(4):
        f = i / 4 * TAU
        out.append((pose(rh=(2.6, 2.4, -7.0), lw=(-1.6, 12.6, 7.4 + 0.3 * C(f)), lean=0.08, sink=1.0 + 0.4 * C(f), nod=0.14, look=0.10, swayx=0.5 * S(f), **st), {"sword": REST}, 190, None))
    return out
def king_grip():
    """左手に、お守りの札をにぎりしめる。"""
    st = dict(rf=(0.4, 0.8, 0), lf=(-0.4, -0.8, 0))
    return [(pose(rh=(2.6, 2.4, -7.0), lw=(-3.0, 13.6, -5.0 + 0.3 * C(i / 4 * TAU)), lean=0.12, sink=1.0 + 0.4 * C(i / 4 * TAU), nod=0.20, swayx=0.5 * S(i / 4 * TAU), **st), {"sword": REST, "charm": 1}, 200, None) for i in range(4)]
KN = dict(rf=(0.6, 4.4, 0), lf=(-0.6, -5.4, 0.6))
def king_kneel():
    out = [(pose(rh=(0.4, 6.0, -4.6), lh=(0.6, 4.0, -6.4), sink=3.0, lean=0.24, bounce=-1.0, **KN), {"sword": (0.16, 0.84, -0.52)}, 80, None)]
    for i in range(4):
        f = i / 4 * TAU
        out.append((pose(rh=(0.0, 7.0, -4.4), lh=(0.0, 4.6, -6.4), sink=5.4 + 0.3 * C(f), lean=0.32 + 0.02 * C(f), nod=0.24, swayx=0.4 * S(f), sway=0.3 * C(f), flare=1.6, **KN), {"sword": (0.16, 0.84, -0.50)}, 210, None))
    return out
def king_strain():
    """ひざをついたまま、左手が、ふりあがる右うでをつかんで止めている。"""
    out = []
    for i in range(4):
        f = i / 4 * TAU
        out.append((pose(**HOLD, twist=-0.18, sink=5.0 + 0.4 * S(f), lean=0.06 - 0.04 * S(f), side=-0.03 * S(f), nod=0.16, swayx=0.6 * S(f), flare=1.4, **KN), {"sword": (0.38 + 0.05 * S(f), -0.10 - 0.06 * S(f), 0.92)}, 110, None))
    return out
def king_raise():
    st = dict(rf=(0.8, -2.2, 0), lf=(-0.8, 2.6, 0))
    out = [(pose(rh=(2.6, 0.6, 4.0), lh=(2.0, 3.0, -4.0), twist=-0.2, sink=1.2, **st), {"sword": (0.5, -0.1, 0.86)}, 80, None)]
    for i in range(4):
        f = i / 4 * TAU
        out.append((pose(rh=(1.8, -1.0, 9.0), lh=(2.6, 3.4, -3.0), twist=-0.34, sink=0.6 + 0.4 * C(f), lean=-0.14, swayx=0.5 * S(f), sway=0.4 * C(f), **st), {"sword": (0.26, -0.50, 0.82)}, 170, None))
    return out
def king_sword():
    """ふりおろして、剣を低くかまえたまま。"""
    st = dict(rf=(0.8, 5.0, 0), lf=(-0.8, -4.0, 0))
    return [(pose(rh=(-0.2, 8.0, -4.0 + 0.3 * C(i / 4 * TAU)), lh=(3.2, -1.6, -4.6), twist=0.40, sink=2.4 + 0.3 * C(i / 4 * TAU), lean=0.30, swayx=0.4 * S(i / 4 * TAU), **st), {"sword": (0.0, 0.97, -0.24)}, 190, None) for i in range(4)]
KING = dict(hold=king_hold, cover=king_cover, grip=king_grip, kneel=king_kneel, strain=king_strain, sword=king_sword, **{"raise": king_raise})

# ---- ローラン：剣を地面について、ひざをつく
def roland_kneel():
    out = []
    for i in range(4):
        f = i / 4 * TAU
        out.append((pose(rw=(3.6, 9.4, -6.0), lw=(-1.0, 9.6, -5.4), sink=4.8 + 0.25 * C(f), lean=0.20, nod=0.22 + 0.02 * C(f), swayx=0.3 * S(f), flare=1.0, **KN), {"sword": (0.04, 0.42, -0.90)}, 210, None))
    return out
