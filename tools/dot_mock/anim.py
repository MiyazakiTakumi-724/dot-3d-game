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
