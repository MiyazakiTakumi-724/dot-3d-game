"""動き（モック）。1つの動き = [(姿, 持ち物, ミリ秒, 演出), ...]。コマの長さをばらばらにして、ためと切れを出す。"""
import math
from body import pose, lerp, REST
TAU = math.tau

def idle(n=6, ms=150, **base):
    out = []
    for i in range(n):
        f = i / n * TAU
        p = pose(**{**dict(sink=0.45 + 0.45 * math.cos(f), nod=0.03 * math.cos(f - 0.8), bounce=0.25 * math.cos(f - 1.2),
                 rh=(1.3, 1.4, -7.2 - 0.25 * math.cos(f)), lh=(1.3, 1.4, -7.2 - 0.25 * math.cos(f)),
                 sway=0.35 * math.sin(f - 0.6), swayx=0.35 * math.sin(f), blink=1 if i == n - 2 else 0), **base})
        out.append((p, {}, ms if i != n - 2 else 90, None))
    return out

def walk(n=8, ms=85, stride=5.4, lift=3.6, arm=4.6, lean=0.10, hop=1.0, **base):
    """歩く：足が着くと沈み、すれちがう所でのび上がる。肩と腰は逆にひねる。髪と外とうは少しおくれてゆれる。"""
    out = []
    for i in range(n):
        f = i / n * TAU
        def foot(a):
            s = math.sin(a)
            y = stride * math.cos(a)
            return (0, y, lift * max(0.0, -s) ** 0.8 + (0.6 if y < -stride * 0.8 else 0))
        p = pose(rf=foot(f), lf=foot(f + math.pi),
                 sink=0.8 * hop + 0.9 * hop * math.cos(2 * f - 0.5),
                 lean=lean + 0.02 * math.cos(2 * f), twist=-0.30 * math.cos(f), hip=0.22 * math.cos(f),
                 x=0.7 * math.sin(f), side=0.05 * math.sin(f),
                 rh=(1.5, 1.6 - arm * math.cos(f), -6.8 + 0.9 * max(0, -math.cos(f))), lh=(1.5, 1.6 + arm * math.cos(f), -6.8 + 0.9 * max(0, math.cos(f))),
                 nod=0.04 * math.cos(2 * f - 1.6), bounce=1.0 * hop * math.cos(2 * f - 2.2),
                 sway=-1.7 - 0.8 * math.cos(2 * f - 1.0), swayx=1.1 * math.sin(f - 0.9))
        p.update(base)
        out.append((p, {}, ms, None))
    return out

SW = (0.30, 0.90, -0.32)
def slash():
    k = []
    st = pose(rh=(2.0, 3.6, -5.6), lh=(1.6, 0.6, -6.8), rf=(0.6, 2.0, 0), lf=(-0.4, -1.6, 0), sink=0.8, twist=0.1, swayx=0)
    k.append((st, {"sword": SW}, 160, None))
    # 構え：1コマ目から大きく引く
    k.append((pose(twist=-0.95, hip=-0.35, lean=-0.10, sink=1.8, y=-1.2, rh=(4.2, -3.6, 0.4), lh=(0.2, 6.6, -2.2), rf=(1.2, -3.6, 0), lf=(-0.6, 3.6, 0), look=0.4, sway=1.2, swayx=1.4, bounce=-0.4),
              {"sword": (0.78, -0.55, 0.45)}, 50, None))
    k.append((pose(twist=-1.20, hip=-0.45, lean=-0.16, sink=2.6, y=-2.0, rh=(4.0, -4.6, 2.2), lh=(0.0, 7.2, -1.6), rf=(1.4, -4.2, 0), lf=(-0.8, 4.2, 0), look=0.5, sway=0.4, swayx=0.4, bounce=0.6),
              {"sword": (0.50, -0.75, 0.70)}, 130, None))
    # 振る：1コマで一気に
    k.append((pose(twist=0.25, hip=0.3, lean=0.26, sink=2.0, y=3.0, rh=(5.0, 5.5, -1.6), lh=(3.4, -3.4, -3.6), rf=(0.8, 5.0, 1.2), lf=(-0.8, -4.6, 0.6), sway=-3.4, swayx=2.6, bounce=1.0, flare=0.8, mouth="open"),
              {"sword": (1.0, 0.28, 0.0), "arc": (1.7, 0.25, 1.0)}, 35, None))
    # 当てる：いちばん大きな姿で、少し止まる
    k.append((pose(twist=0.95, hip=0.5, lean=0.36, sink=3.0, y=5.0, rh=(0.6, 8.4, -2.6), lh=(4.6, -4.4, -1.6), rf=(0.8, 7.4, 0), lf=(-0.8, -6.2, 0.8), look=-0.3, sway=-4.4, swayx=2.0, bounce=1.4, flare=1.6, mouth="open"),
              {"sword": (-0.42, 0.92, -0.06), "arc": (1.9, -0.9, 1.0)}, 95, "hit"))
    k.append((pose(twist=1.35, hip=0.55, lean=0.34, sink=3.0, y=5.0, rh=(-1.0, 7.0, -3.0), lh=(4.8, -4.0, -2.4), rf=(0.8, 7.4, 0), lf=(-0.8, -6.2, 0.4), look=-0.45, sway=-1.4, swayx=-1.6, bounce=0.2, flare=2.0),
              {"sword": (-1.0, 0.06, -0.10), "arc": (0.6, -1.7, 0.6)}, 45, None))
    # 余韻：いちばん長く見せる。外とうがおくれて追いつく
    k.append((pose(twist=1.42, hip=0.5, lean=0.30, sink=2.7, y=4.6, rh=(-1.0, 6.6, -3.6), lh=(4.4, -3.4, -3.4), rf=(0.8, 7.0, 0), lf=(-0.8, -5.8, 0), look=-0.5, sway=1.0, swayx=-3.0, bounce=-0.8, flare=1.4),
              {"sword": (-0.95, -0.30, -0.24)}, 150, None))
    k.append((pose(twist=0.85, hip=0.25, lean=0.16, sink=1.6, y=2.4, rh=(-1.0, 5.4, -5.0), lh=(2.8, -1.4, -5.6), rf=(0.8, 4.0, 0), lf=(-0.6, -3.4, 0), look=-0.3, sway=0.6, swayx=-1.0),
              {"sword": (-0.45, 0.80, -0.42)}, 70, None))
    k.append((st, {"sword": SW}, 90, None))
    return k

def slash2():
    """連続攻撃の2回目：振りぬいた左の低い所から、体を起こしながら、右の上へ切りかえす。"""
    k = []
    k.append((pose(twist=1.50, hip=0.55, lean=0.24, sink=3.2, y=0.0, rh=(-1.4, 6.4, -4.0), lh=(4.4, -3.2, -3.0), rf=(0.8, 2.6, 0), lf=(-0.8, -6.4, 0), look=-0.45, sway=0.8, swayx=-2.6, bounce=0.6, flare=0.8),
              {"sword": (-0.86, -0.46, -0.22)}, 60, None))
    k.append((pose(twist=1.72, hip=0.60, lean=0.28, sink=4.0, y=-0.6, rh=(-2.2, 5.4, -4.8), lh=(4.6, -3.8, -2.4), rf=(1.0, 2.6, 0), lf=(-1.0, -6.2, 0), look=-0.6, sway=0.4, swayx=-1.2, bounce=1.0, flare=0.4),
              {"sword": (-0.66, -0.68, -0.30)}, 80, None))
    k.append((pose(twist=0.35, hip=-0.05, lean=0.16, sink=1.6, y=2.6, rh=(1.4, 7.6, -1.4), lh=(3.0, 1.0, -5.0), rf=(0.8, -3.4, 0.4), lf=(-0.8, 3.6, 1.6), sway=-3.0, swayx=2.0, bounce=0.6, flare=0.8, mouth="open"),
              {"sword": (-0.62, 0.78, 0.10), "arc3": (-2.3, -0.55, 1.0, 0.22)}, 35, None))
    k.append((pose(twist=-0.55, hip=-0.40, lean=-0.02, sink=-0.2, y=4.4, rh=(5.0, 5.6, 3.4), lh=(3.6, -2.4, -4.4), rf=(0.8, -5.4, 1.0), lf=(-0.8, 5.6, 0), look=0.25, sway=-3.8, swayx=-1.4, bounce=-1.2, flare=1.4, mouth="open"),
              {"sword": (0.74, 0.50, 0.46), "arc3": (-2.1, 1.05, 1.0, 0.22)}, 100, "hit"))
    k.append((pose(twist=-0.95, hip=-0.45, lean=-0.08, sink=-0.4, y=4.6, rh=(5.2, 2.0, 5.2), lh=(3.4, -1.0, -5.0), rf=(0.8, -5.4, 0.4), lf=(-0.8, 5.6, 0), look=0.45, sway=-1.0, swayx=2.6, bounce=-0.4, flare=1.6),
              {"sword": (0.84, -0.30, 0.48), "arc3": (-0.2, 1.95, 0.6, 0.22)}, 45, None))
    k.append((pose(twist=-1.10, hip=-0.40, lean=-0.10, sink=0.6, y=4.6, rh=(4.8, 0.2, 5.4), lh=(3.0, 0.4, -5.6), rf=(0.8, -5.0, 0), lf=(-0.8, 5.4, 0), look=0.5, sway=1.2, swayx=2.8, bounce=0.8, flare=1.0),
              {"sword": (0.55, -0.70, 0.52)}, 150, None))
    k.append((pose(twist=-0.45, hip=-0.15, lean=0.02, sink=1.4, y=2.4, rh=(3.4, 2.6, -1.4), lh=(2.0, 0.8, -6.4), rf=(0.6, -2.6, 0), lf=(-0.6, 3.0, 0), look=0.2, sway=0.6, swayx=0.8),
              {"sword": (0.62, 0.62, 0.40)}, 75, None))
    k.append((pose(rh=(2.0, 3.6, -5.6), lh=(1.6, 0.6, -6.8), rf=(0.6, 2.0, 0), lf=(-0.4, -1.6, 0), sink=0.8, twist=0.1, swayx=0), {"sword": SW}, 90, None))
    return k

def slash3():
    """連続攻撃の3回目（とどめ）：しずんで力をため、とび上がって、両手でまっすぐ振りおろす。"""
    k = []
    k.append((pose(twist=-0.70, hip=-0.30, lean=0.02, sink=2.8, y=0.0, over=0.7, rf=(0.8, -4.0, 0), lf=(-0.8, 3.2, 0), look=0.35, sway=0.8, swayx=1.4, bounce=0.8),
              {"sword": (0.30, -0.80, 0.50)}, 60, None))
    k.append((pose(twist=-0.30, hip=-0.15, lean=0.10, sink=4.6, y=-0.6, over=0.85, rf=(1.4, -2.6, 0), lf=(-1.4, 2.6, 0), look=0.15, nod=0.08, sway=0.4, bounce=1.4, flare=0.6),
              {"sword": (0.14, -0.94, 0.28)}, 120, None))
    k.append((pose(lean=-0.24, sink=-1.0, up=6.5, y=3.0, over=1.0, rf=(0.8, 3.0, 4.4), lf=(-0.8, -3.6, 3.0), nod=-0.08, sway=-2.4, swayx=0.6, bounce=-1.8, flare=1.2, mouth="open"),
              {"sword": (0.05, -0.80, 0.60)}, 95, None))
    k.append((pose(lean=0.30, sink=0.4, up=3.5, y=6.0, rh=(-1.6, 7.6, 4.0), lh=(-1.6, 7.0, 3.6), rf=(0.8, 5.0, 2.0), lf=(-0.8, -5.0, 2.4), sway=-3.4, bounce=-1.4, flare=1.6, mouth="open"),
              {"sword": (0.0, 0.50, 0.86), "chop": (2.5, 0.95, 1.0)}, 35, None))
    k.append((pose(lean=0.52, sink=4.2, y=8.0, rh=(-1.6, 8.4, -5.0), lh=(-1.6, 7.8, -5.2), rf=(1.0, 7.8, 0), lf=(-1.0, -6.4, 0.8), nod=0.04, sway=-4.4, swayx=0.8, bounce=1.8, flare=2.4, mouth="open"),
              {"sword": (0.0, 0.97, -0.20), "chop": (2.35, -0.30, 1.0)}, 140, "hit"))
    k.append((pose(lean=0.48, sink=4.0, y=8.0, rh=(-1.6, 8.2, -5.2), lh=(-1.6, 7.6, -5.4), rf=(1.0, 7.8, 0), lf=(-1.0, -6.4, 0.4), nod=0.10, sway=-1.4, swayx=-0.8, bounce=-1.0, flare=1.6),
              {"sword": (0.0, 0.97, -0.24), "chop": (0.9, -0.30, 0.45)}, 60, None))
    k.append((pose(lean=0.40, sink=3.4, y=8.0, rh=(-1.4, 7.8, -5.6), lh=(-1.2, 7.0, -5.8), rf=(1.0, 7.2, 0), lf=(-1.0, -5.8, 0), nod=0.08, sway=1.2, swayx=-0.4, bounce=0.6, flare=0.8),
              {"sword": (0.0, 0.96, -0.28)}, 210, None))
    k.append((pose(lean=0.20, sink=2.0, y=7.0, rh=(0.6, 5.6, -5.6), lh=(1.0, 3.4, -6.4), rf=(0.8, 4.4, 0), lf=(-0.6, -3.6, 0), sway=0.6), {"sword": (0.16, 0.94, -0.30)}, 90, None))
    k.append((pose(rh=(2.0, 3.6, -5.6), lh=(1.6, 0.6, -6.8), rf=(0.6, 2.0, 0), lf=(-0.4, -1.6, 0), sink=0.8, y=6.0, twist=0.1, swayx=0), {"sword": SW}, 100, None))
    return k

def drop():
    """鉄球：重いので、しゃがんで勢いをつけ、頭の上から足もとの先へ落とす。"""
    H = dict(rh=(-1.6, 6.8, -4.6), lh=(-1.6, 6.8, -4.6), lean=-0.10, sink=1.0, rf=(0.8, 0.8, 0), lf=(-0.8, 0.8, 0))
    k = [(pose(**H), {"ball": "hands"}, 200, None),
         (pose(**{**H, "sink": 1.5, "nod": 0.05, "bounce": 0.3}), {"ball": "hands"}, 160, None),
         (pose(rh=(-1.6, 6.4, -6.6), lh=(-1.6, 6.4, -6.6), lean=0.22, sink=4.0, rf=(1.4, 1.0, 0), lf=(-1.4, 1.0, 0), nod=0.15, bounce=-1.0, sway=0.6, flare=0.6), {"ball": "hands"}, 120, None),
         (pose(over=0.85, lean=-0.16, sink=-0.6, rf=(1.0, 0.6, 0.6), lf=(-1.0, 0.6, 0.6), nod=-0.12, bounce=1.4, sway=-0.8, blink=1), {"ball": "over"}, 50, None),
         (pose(over=1.0, lean=-0.24, sink=0.2, rf=(1.0, 1.6, 0), lf=(-1.0, -1.6, 0), nod=-0.10, bounce=0.4, swayx=0.6, blink=1), {"ball": "over"}, 170, None),
         (pose(over=1.0, lean=-0.30, sink=0.8, rf=(1.0, 2.2, 0), lf=(-1.0, -2.2, 0), nod=-0.12, swayx=-0.6, side=0.04), {"ball": "over"}, 90, None),
         (pose(rh=(-1.8, 8.0, 0.0), lh=(-1.8, 8.0, 0.0), lean=0.36, sink=1.8, y=2.0, rf=(0.8, 5.0, 0), lf=(-0.8, -4.4, 1.4), sway=-3.4, bounce=1.0, flare=1.0, mouth="open"), {"ball": (0, 17.5, 15.0), "streak": (0, 12.0, 24.0)}, 40, None),
         (pose(rh=(-0.6, 8.0, -4.0), lh=(-0.6, 8.0, -4.0), lean=0.52, sink=3.0, y=2.6, rf=(0.8, 5.4, 0), lf=(-0.8, -5.0, 1.8), sway=-4.2, bounce=1.6, flare=1.8, mouth="open"), {"ball": (0, 19.0, 4.4), "dust": 0}, 110, "slam"),
         (pose(rh=(1.8, 6.4, -5.0), lh=(1.8, 6.4, -5.0), lean=0.44, sink=2.8, y=2.4, rf=(0.8, 5.4, 0), lf=(-0.8, -4.6, 0.8), sway=-1.0, bounce=-0.8, flare=1.4), {"ball": (0, 19.0, 6.0), "dust": 1}, 70, None),
         (pose(rh=(2.6, 4.4, -5.6), lh=(2.6, 4.4, -5.6), lean=0.26, sink=1.8, y=1.6, rf=(0.8, 4.0, 0), lf=(-0.8, -3.0, 0), sway=0.8, bounce=0.0, flare=0.4), {"ball": (0, 19.0, 4.8), "dust": 2}, 120, None),
         (pose(rh=(1.8, 2.4, -6.8), lh=(1.8, 2.4, -6.8), lean=0.08, sink=0.8, y=0.6, rf=(0.4, 1.6, 0), lf=(-0.4, -1.2, 0)), {"ball": (0, 19.0, 4.8), "dust": 3}, 160, None)]
    return k

def hurt():
    return [(pose(), {}, 200, None),
            (pose(lean=-0.55, side=0.18, twist=0.5, sink=1.0, y=-3.0, rh=(6.0, 4.6, 1.0), lh=(5.6, 5.0, -0.6), rf=(1.0, 4.6, 2.6), lf=(-0.6, -2.0, 0), nod=0.45, hy=-0.6, sway=3.4, swayx=1.4, bounce=-2.0, flare=1.4, blink=2, mouth="open"), {}, 90, "flash"),
            (pose(lean=-0.40, side=0.12, twist=0.35, sink=2.4, y=-5.0, rh=(5.0, 4.4, -2.0), lh=(4.6, 4.8, -3.0), rf=(1.0, 3.0, 0), lf=(-0.6, -3.4, 0), nod=0.35, sway=1.4, bounce=-0.6, flare=0.8, blink=2, mouth="open"), {}, 110, None),
            (pose(lean=0.22, sink=3.4, y=-5.0, rh=(-0.6, 4.2, -5.4), lh=(2.6, 1.0, -5.8), rf=(1.2, 3.0, 0), lf=(-1.0, -3.6, 0), nod=0.25, sway=-1.2, bounce=1.0, blink=2), {}, 140, None),
            (pose(lean=0.12, sink=1.8, y=-3.0, rh=(0.6, 3.0, -6.4), lh=(1.8, 1.2, -6.6), rf=(0.6, 1.6, 0), lf=(-0.6, -2.0, 0), nod=0.08), {}, 100, None)]

def leap():
    """高い所から飛び降りる：外とうが上へふくらみ、着地で深くしずむ。"""
    return [(pose(sink=3.0, lean=0.30, rh=(2.6, -4.0, -4.6), lh=(2.6, -4.0, -4.6), nod=-0.1, bounce=-0.6, up=14), {}, 110, None),
            (pose(sink=-0.8, lean=0.24, rh=(4.8, 2.0, 2.4), lh=(4.8, 2.0, 2.4), rf=(0.4, 3.4, 1.0), lf=(-0.4, -4.6, 1.0), y=2.0, sway=-1.6, bounce=-1.6, flare=1.0, up=16), {}, 60, None),
            (pose(sink=0.6, lean=0.10, rh=(5.6, 1.0, 4.4), lh=(5.6, 1.0, 4.4), rf=(1.0, 3.6, 3.0), lf=(-0.6, -1.6, 3.6), y=5.0, sway=-0.4, bounce=-5.0, flare=2.6, nod=-0.05, up=12), {}, 70, None),
            (pose(sink=0.4, lean=0.06, rh=(5.2, 0.6, 5.6), lh=(5.2, 0.6, 5.6), rf=(0.8, 2.4, 1.2), lf=(-0.6, -1.0, 1.8), y=6.5, bounce=-6.2, flare=3.0, up=5), {}, 60, None),
            (pose(sink=5.0, lean=0.42, rh=(4.6, 3.4, -4.2), lh=(4.6, 3.4, -4.2), rf=(2.4, 1.6, 0), lf=(-2.4, 0.4, 0), y=7.0, bounce=2.2, flare=3.6, nod=0.2, blink=1), {"land": 0}, 110, "slam"),
            (pose(sink=4.2, lean=0.34, rh=(3.4, 3.0, -5.0), lh=(3.4, 3.0, -5.0), rf=(2.2, 1.4, 0), lf=(-2.2, 0.2, 0), y=7.0, bounce=-0.4, flare=2.0, nod=0.1), {"land": 1}, 100, None),
            (pose(sink=1.4, lean=0.10, rh=(2.0, 1.6, -6.8), lh=(2.0, 1.6, -6.8), rf=(0.8, 0.8, 0), lf=(-0.8, 0.2, 0), y=7.0, bounce=0.6), {"land": 2}, 110, None),
            (pose(y=7.0), {}, 180, None)]

def _dir(*v):
    return tuple(v)

def shoot():
    """弓：片足を引いて半身になり、背中で引く。はなした瞬間だけ速く、弓が前へはね、えり巻きがおくれて動く。"""
    st = dict(twist=-0.95, hip=-0.55, rf=(0.8, -3.6, 0), lf=(-0.4, 3.0, 0), look=0.55)
    k = [(pose(twist=-0.35, hip=-0.2, lean=0.10, sink=1.0, rw=(4.6, 4.0, -7.0), lw=(-1.0, 7.0, -5.6), nod=0.10), {"bow": dict(pull=True, bend=0.0, arrow=True, cant=0.9)}, 90, None),
         (pose(**{**st, "sink": 1.4}, lean=0.04, rw=(1.0, 7.4, -1.6), lw=(-1.0, 10.6, -1.4), sway=0.8, bounce=0.5), {"bow": dict(pull=True, bend=0.05, arrow=True)}, 70, None),
         (pose(**{**st, "sink": 2.0}, lean=-0.06, rw=(3.6, 2.6, -1.6), lw=(-1.2, 11.2, -1.4), sway=-0.6, bounce=0.2, y=-0.6), {"bow": dict(pull=True, bend=0.6, arrow=True)}, 80, None),
         (pose(**{**st, "sink": 2.6}, lean=-0.12, rw=(5.6, -1.4, -1.6), lw=(-1.2, 11.4, -1.4), sway=0.6, bounce=-0.2, y=-1.2, blink=0), {"bow": dict(pull=True, bend=1.0, arrow=True)}, 170, "full"),
         (pose(**{**st, "sink": 2.8}, lean=-0.13, rw=(5.9, -1.8, -1.5), lw=(-1.0, 11.4, -1.6), sway=0.2, swayx=0.5, bounce=0.1, y=-1.3), {"bow": dict(pull=True, bend=1.0, arrow=True)}, 130, None),
         (pose(**{**st, "sink": 1.8}, lean=0.06, rw=(8.2, -5.4, -0.4), lw=(-1.6, 11.8, -1.0), sway=-3.6, swayx=1.8, bounce=1.0, flare=0.6, mouth="open"), {"bow": dict(bend=-0.35)}, 40, "loose"),
         (pose(**{**st, "sink": 2.2}, lean=0.02, rw=(8.6, -5.8, -1.4), lw=(-1.8, 11.0, -2.4), sway=-2.0, swayx=-1.2, bounce=-0.6, y=-0.8, flare=0.4), {"bow": dict(bend=0.1, cant=0.55)}, 150, None),
         (pose(**{**st, "sink": 1.8}, lean=0.02, rw=(6.6, -2.6, -5.0), lw=(-2.0, 10.0, -4.0), sway=0.8, swayx=-1.4, bounce=0.2), {"bow": dict(bend=0.0, cant=0.7)}, 110, None),
         (pose(twist=-0.35, hip=-0.2, sink=0.8, rh=(1.6, 1.8, -6.8), lw=(-3.0, 7.0, -7.0)), {"bow": dict(bend=0.0, cant=0.9)}, 100, None)]
    return k

def cast():
    """杖：体を小さくして火をため、のび上がってから、前へつき出す。"""
    k = [(pose(twist=-0.3, hip=-0.1, sink=1.0, rw=(5.6, 5.0, -4.6), lh=(1.4, 1.6, -6.6)), {"staff": (_dir(0.05, 0.12, 1), 0.3)}, 80, None),
         (pose(twist=-0.7, hip=-0.3, lean=0.20, sink=3.6, rw=(6.0, 0.6, -5.0), lw=(1.6, 5.6, -5.0), nod=0.16, rf=(1.0, -3.0, 0), lf=(-0.8, 2.6, 0), bounce=-0.8, sway=0.6, blink=1), {"staff": (_dir(0.10, -0.10, 1), 0.6)}, 120, None),
         (pose(twist=-0.8, hip=-0.3, lean=0.24, sink=4.0, rw=(6.2, 0.2, -5.0), lw=(1.8, 5.6, -4.6), nod=0.18, rf=(1.0, -3.0, 0), lf=(-0.8, 2.6, 0), bounce=0.4, sway=1.4, swayx=0.8, blink=1), {"staff": (_dir(0.12, -0.16, 1), 1.1)}, 130, "gather"),
         (pose(twist=-0.6, hip=-0.2, lean=-0.18, sink=-0.6, rw=(6.4, -1.6, 4.6), lw=(-5.0, 2.0, -1.4), nod=-0.08, rf=(1.0, -3.4, 1.0), lf=(-0.8, 2.8, 0), bounce=1.2, sway=-1.6), {"staff": (_dir(0.10, -0.50, 0.95), 1.4)}, 90, None),
         (pose(twist=0.55, hip=0.3, lean=0.26, sink=2.2, y=2.4, rw=(2.4, 10.6, -0.6), lw=(-6.0, -4.0, -2.8), rf=(0.8, 4.8, 0.6), lf=(-0.8, -4.8, 0.8), look=-0.2, sway=-3.8, swayx=1.8, bounce=1.0, flare=1.0, mouth="open"), {"staff": (_dir(-0.04, 0.96, 0.34), 1.6)}, 40, "bolt"),
         (pose(twist=0.72, hip=0.35, lean=0.32, sink=2.9, y=3.4, rw=(2.0, 11.0, -1.4), lw=(-6.4, -4.4, -2.4), rf=(0.8, 6.0, 0), lf=(-0.8, -5.6, 1.2), look=-0.25, sway=-4.2, swayx=1.0, bounce=1.4, flare=1.6, mouth="open"), {"staff": (_dir(-0.06, 0.98, 0.22), 0.7)}, 130, None),
         (pose(twist=0.60, hip=0.3, lean=0.24, sink=2.4, y=3.0, rw=(2.6, 10.0, -2.6), lw=(-6.0, -3.0, -4.0), rf=(0.8, 5.4, 0), lf=(-0.8, -5.0, 0.2), look=-0.2, sway=0.4, swayx=-1.6, bounce=-0.6, flare=0.8), {"staff": (_dir(-0.04, 0.90, 0.45), 0.4)}, 130, None),
         (pose(twist=0.1, hip=0.1, lean=0.08, sink=1.2, y=1.4, rw=(4.8, 6.4, -4.2), lh=(1.6, 1.0, -6.8), rf=(0.4, 2.4, 0), lf=(-0.4, -2.0, 0), sway=0.8, bounce=0.2), {"staff": (_dir(0.02, 0.4, 0.95), 0.3)}, 110, None)]
    return k

def drink():
    """薬：びんを取り出し、上を向いて、ごくごくと飲む。飲みおわると、ほっと息をつく。"""
    up = dict(rw=(3.4, 9.0, 4.0), lw=(-5.4, 3.0, -7.0), lean=-0.16, nod=-0.36, sink=0.4, blink=1)
    tip = lambda z: ((-0.35, -0.75, z), -2.6)
    k = [(pose(rw=(3.0, 7.6, -5.4), lw=(-1.2, 7.4, -6.0), nod=0.18, sink=0.8), {"bottle": ((0, 0.1, 1), 0.8)}, 130, None),
         (pose(rw=(3.0, 9.0, -0.6), lw=(-4.6, 3.6, -6.8), nod=0.02, sink=0.5), {"bottle": ((0, -0.4, 1), 0.4)}, 70, None),
         (pose(**up, bounce=0.6), {"bottle": tip(-0.60)}, 150, None),
         (pose(**{**up, "nod": -0.40, "sink": 0.0}, bounce=-0.3), {"bottle": tip(-0.75)}, 110, None),
         (pose(**up, bounce=0.5), {"bottle": tip(-0.60)}, 110, None),
         (pose(**{**up, "nod": -0.42, "sink": 0.0}, bounce=-0.3), {"bottle": tip(-0.80)}, 130, "heal")]
    for i in range(4):
        n = 7
        tw = [(12.0 * math.sin(j / n * TAU + 0.4), 12.0 * math.cos(j / n * TAU + 0.4), 4 + (j * 5 % 7) * 2.2 + i * 4.5, [1.8, 2.8, 2.2, 1.2][(i + j) % 4]) for j in range(n)]
        k.append((pose(rh=(2.6, 1.6, -6.2), lh=(2.6, 1.6, -6.2), nod=[0.12, -0.04, 0.0, 0.0][i], sink=[1.8, 0.0, 0.5, 0.4][i], bounce=[-0.8, 0.9, 0.0, 0.0][i], blink=1 if i < 2 else 0, mouth="smile"), {"twinkle": tw}, 90, None))
    return k

def crouch():
    """しゃがむ：ひざをかかえるほど小さくなり、ぼうしだけが残る。"""
    lo = dict(sink=6.0, lean=0.46, nod=-0.16, rf=(1.8, 1.4, 0), lf=(-1.8, -1.0, 0), rh=(0.4, 4.6, -4.6), lh=(0.4, 4.6, -4.6))
    k = [(pose(**{**lo, "sink": 4.0, "lean": 0.36}, bounce=1.4, sway=-0.6), {}, 45, None),
         (pose(**{**lo, "sink": 6.6}, bounce=-1.0, flare=1.0), {}, 90, None)]
    for i in range(4):
        f = i / 4 * TAU
        k.append((pose(**{**lo, "sink": 6.0 + 0.25 * math.cos(f), "look": 0.30 * math.sin(f)}, swayx=0.5 * math.sin(f - 0.6), blink=1 if i == 3 else 0), {}, 190 if i != 3 else 110, None))
    k += [(pose(sink=2.4, lean=0.18, bounce=0.8, rh=(1.8, 1.6, -6.4), lh=(1.8, 1.6, -6.4)), {}, 60, None),
          (pose(sink=-0.2, bounce=-0.6), {}, 80, None)]
    return k

def dodge():
    """回避：ふみきって低くすべる。体は先に行き、えり巻きと荷物が一直線におくれる。"""
    return [(pose(sink=3.8, lean=0.34, rh=(2.6, -3.6, -4.8), lh=(2.6, -3.6, -4.8), rf=(0.6, -2.6, 0), lf=(-0.6, 2.4, 0), bounce=-0.8, sway=0.6), {}, 40, "dash"),
            (pose(sink=2.6, lean=0.66, rh=(3.4, -5.6, -2.6), lh=(3.4, -5.6, -2.6), rf=(0.4, -7.4, 2.4), lf=(-0.4, 4.6, 1.0), y=2.0, sway=-4.6, bounce=0.8, nod=-0.30, flare=0.4), {}, 60, None),
            (pose(sink=2.2, lean=0.74, rh=(3.8, -6.2, -1.6), lh=(3.8, -6.2, -1.6), rf=(0.4, -8.4, 3.4), lf=(-0.4, 2.0, 2.2), y=3.0, sway=-5.4, bounce=0.0, nod=-0.36, flare=0.8, up=1.5), {}, 90, None),
            (pose(sink=4.6, lean=0.10, side=0.08, twist=0.45, hip=0.3, rh=(4.6, 3.0, -3.0), lh=(4.2, -3.6, -3.4), rf=(1.0, 6.6, 0), lf=(-0.8, -4.6, 0), y=1.6, sway=-1.6, swayx=1.8, bounce=1.4, flare=1.4), {"land": 0}, 90, "skid"),
            (pose(sink=3.6, lean=0.06, twist=0.25, hip=0.2, rh=(3.4, 2.4, -4.8), lh=(3.0, -2.0, -5.2), rf=(0.8, 5.0, 0), lf=(-0.8, -3.4, 0), y=1.0, sway=1.8, swayx=-1.2, bounce=-0.8), {"land": 1}, 90, None),
            (pose(sink=1.2, sway=0.6), {"land": 2}, 70, None)]

def die():
    """倒れる：のけぞり、ひざをつき、前へゆっくりくずれる。"""
    kn = dict(sink=6.2, rf=(1.2, -5.0, 0.6), lf=(-1.2, -5.4, 0.6))
    return [hurt()[1], (pose(lean=-0.30, side=0.10, sink=1.6, y=-3.4, rh=(4.0, 3.6, -3.0), lh=(3.8, 4.0, -4.0), rf=(0.6, -1.0, 0), lf=(-0.6, -3.4, 0), nod=0.30, sway=1.2, blink=2, mouth="open"), {}, 170, None),
            (pose(**kn, lean=0.06, y=-3.0, rh=(1.8, 1.4, -6.6), lh=(1.8, 1.4, -6.6), nod=0.12, bounce=1.4, sway=-0.4, blink=1), {}, 70, "slam"),
            (pose(**{**kn, "sink": 6.8}, lean=0.16, y=-3.0, rh=(1.4, 2.0, -6.8), lh=(1.4, 2.0, -6.8), nod=0.34, bounce=-0.8, blink=1), {}, 330, None),
            (pose(**kn, lean=0.52, y=-2.0, rh=(1.4, 5.0, -4.6), lh=(1.4, 5.0, -4.6), nod=0.30, bounce=0.8, sway=-1.0, blink=1), {}, 90, None),
            (pose(pitch=1.40, up=5.2, y=0.0, sink=0.6, rh=(4.8, 1.6, 3.4), lh=(5.0, 1.6, 1.0), rf=(1.2, 0.6, 0.0), lf=(-1.6, 0.8, 0.4), look=1.3, bounce=1.2, blink=1, sway=0.6, swayx=1.4), {"cap": (7.0, 31.0, 7.5, 0.5, -0.5)}, 60, "slam"),
            (pose(pitch=1.50, up=4.6, y=0.0, sink=0.6, rh=(5.0, 1.0, 3.6), lh=(5.2, 1.0, 1.2), rf=(1.6, 0.6, 0.0), lf=(-1.8, 0.8, 0.4), look=1.3, blink=1, sway=0.2, swayx=0.6), {"cap": (11.0, 33.0, 1.4, 0.9, 0.0)}, 1100, None)]
