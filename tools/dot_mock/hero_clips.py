"""ゲームで使う主人公の動き（2026-12-29）。モックの動き（anim.py）を、ゲームの操作に合わせて切り分け、持つ物ごとの立つ・歩く・しゃがむ・よける・痛い を足す。
名前は「持ち物_動き」。持ち物：none 何も持たない・ball 鉄球・sword 剣・bow 弓・staff 杖・heal 薬。
ゲームでは、ボタンを押した瞬間に当たる・撃つので、構えは1コマだけ見せて、すぐ振る（桜井さんの原則「構えは瞬時に」）。体が前へ出る分も小さくする。"""
import math
import numpy as np
import anim as A
from body import pose
from anim import TAU
import scene_clips as P
S, C = math.sin, math.cos

# 持つ物ごとの、手の場所と持ち物。f は歩いているとき・息をしているときの位相（うでのゆれ）
def carry(kind, f=None):
    k = 0.0 if f is None else C(f)
    if kind == "ball": return dict(rh=(-1.6, 6.8, -4.6 + 0.3 * k), lh=(-1.6, 6.8, -4.6 + 0.3 * k)), {"ball": "hands"}, -0.10
    if kind == "sword": return dict(rh=(2.0, 3.6 - 1.4 * k, -5.6)), {"sword": A.SW}, 0.0
    if kind == "bow": return dict(lh=(1.6, 3.8 + 1.2 * k, -5.4)), {"bow": dict(bend=0.0, cant=0.9)}, 0.0
    if kind == "staff": return dict(rw=(8.4, 4.6 - 0.8 * k, -4.8)), {"staff": ((0.05, 0.12, 1), 0.3)}, 0.0
    if kind == "heal": return dict(rh=(0.6, 5.0 - 0.8 * k, -4.4)), {"bottle": ((0, 0.1, 1), 0.8)}, 0.0
    return {}, {}, 0.0
KINDS = ("none", "ball", "sword", "bow", "staff", "heal")

def with_(clip, kind, phase=False, lean=True):
    def fn():
        fr = clip(); n = len(fr); out = []
        for i, (p, g, ms, fx) in enumerate(fr):
            h, it, l = carry(kind, i / n * TAU if phase else None)
            q = {**p, **h}
            if lean: q["lean"] = p["lean"] + l
            out.append((q, dict(it), ms, None))
        return out
    return fn

def crouch_idle():
    return A.crouch()[2:6]
def crouch_walk():
    """しゃがんだまま、こそこそ歩く。"""
    out = []
    for p, g, ms, fx in A.walk(8, 90, stride=3.4, lift=2.2, arm=1.6, lean=0.42, hop=0.4):
        p.update(sink=p["sink"] + 4.6, nod=-0.16, sway=p["sway"] * 0.5)
        out.append((p, g, ms, fx))
    return out
def dodge():
    return [(p, {k: v for k, v in g.items() if k != "land"}, ms, None) for p, g, ms, fx in A.dodge()[1:]]
def hurt():
    """のけぞる → ふみとどまる → もどる。その場で。"""
    return [({**p, "y": p["y"] * 0.4}, g, ms, None) for (p, g, _, fx), ms in zip(A.hurt()[1:], (100, 70, 60, 60))]
def tuned(clip, frames, ms=None, y=1.0, drop=()):
    """frames のコマだけを使い、長さと前へ出る量を変える。drop は消す持ち物。"""
    def fn():
        k = clip(); out = []
        for i, j in enumerate(frames):
            p, g, m, fx = k[j]
            out.append(({**p, "y": p["y"] * y}, {a: b for a, b in g.items() if a not in drop}, ms[i] if ms else m, fx if fx in ("hit", "slam", "loose", "bolt") else None))
        return out
    return fn
slash = tuned(A.slash, (2, 3, 4, 5, 6, 7), (28, 32, 95, 45, 150, 70), y=0.5)
slash2 = tuned(A.slash2, (1, 2, 3, 4, 5, 6), (28, 32, 100, 45, 150, 75), y=0.5)
slash3 = tuned(A.slash3, (2, 3, 4, 5, 6, 7), (40, 35, 140, 60, 160, 90), y=0.4)
release = tuned(A.drop, (4, 6, 7, 8, 9, 10), (30, 40, 110, 60, 80, 90), y=0.6, drop=("ball", "streak", "dust"))
def pickup():
    """かがんで拾い、胸の前にかかえる。"""
    H = dict(rh=(-1.6, 6.8, -4.6), lh=(-1.6, 6.8, -4.6))
    return [(pose(rh=(-1.0, 7.6, -5.6), lh=(-1.0, 7.6, -5.6), lean=0.62, sink=4.6, rf=(1.4, 1.6, 0), lf=(-1.4, -0.6, 0), nod=0.10, bounce=0.8, sway=-0.8), {"ball": (0, 11.5, 5.0)}, 80, None),
            (pose(rh=(-1.6, 6.6, -6.2), lh=(-1.6, 6.6, -6.2), lean=0.30, sink=3.6, rf=(1.4, 1.2, 0), lf=(-1.4, 0, 0), nod=0.10, bounce=-0.8, sway=0.4), {"ball": "hands"}, 60, None),
            (pose(**H, lean=-0.18, sink=-0.2, bounce=0.8), {"ball": "hands"}, 70, None)]
def bow_draw(i, j):
    return lambda: [(p, g, ms, None) for p, g, ms, fx in A.shoot()[i:j]]
def draw_walk():
    """弓を引いたまま歩く。上半身は引ききった姿、足だけが動く。"""
    p0, g0, _, _ = A.shoot()[3]; out = []
    for p, g, ms, fx in A.walk(8, 90, stride=3.6, lift=2.4, hop=0.5):
        q = {**p0, "rf": (0.6, p["rf"][1] - 0.6, p["rf"][2]), "lf": (-0.4, p["lf"][1] + 0.6, p["lf"][2]), "sink": 1.6 + p["sink"] * 0.5, "bounce": p["bounce"] * 0.6, "sway": p["sway"] * 0.4, "swayx": p["swayx"] * 0.6, "y": -0.6}
        out.append((q, g0, ms, None))
    return out
cast = tuned(A.cast, (3, 4, 5, 6, 7), (35, 35, 130, 110, 90), y=0.5)
def drink():
    k = A.drink(); return [(k[i][0], k[i][1], ms, None) for i, ms in ((1, 45), (2, 110), (3, 90), (4, 90), (5, 110), (6, 80), (7, 80), (8, 80), (9, 80))]
def fall():
    """落ちている間：外とうとえり巻きが、上へふくらむ。"""
    return [({**A.leap()[i][0], "up": 0, "y": 0}, {}, 70, None) for i in (2, 3)]
def land():
    return [({**A.leap()[i][0], "y": 0}, {}, ms, None) for i, ms in ((4, 90), (5, 70), (6, 60))]
def climb():
    """崖のふちに手をかけて、よじ登る。"""
    out = []
    for i in range(4):
        f = i / 4 * TAU
        out.append((pose(rw=(8.4, 4.6, 9.6 + 1.4 * C(f)), lw=(-8.4, 4.6, 9.6 - 1.4 * C(f)), lean=0.10, sink=0.6, nod=-0.18, rf=(0.4, 2.0, 2.2 + 1.8 * C(f)), lf=(-0.4, 2.0, 2.2 - 1.8 * C(f)), side=0.06 * C(f), swayx=0.8 * C(f), bounce=0.4 * S(f)), {}, 100, None))
    return out
def push():
    """両手で押す。"""
    out = []
    for i in range(4):
        f = i / 4 * TAU
        out.append((pose(rh=(-0.8, 8.0, -1.6), lh=(-0.8, 8.0, -1.6), lean=0.42, sink=2.2 + 0.4 * C(f), y=0.8 * S(f), rf=(0.6, -5.4, 0.6), lf=(-0.6, 3.0, 0), nod=0.06, sway=-1.4, bounce=0.5 * C(f), blink=1 if i == 1 else 0), {}, 90, None))
    return out
def die():
    return [({**p, "y": p["y"] * 0.5}, g, ms, None) for p, g, ms, fx in A.die()]
def down():
    p, g, ms, fx = A.die()[-1]; return [(p, g, 1000, None)]

def clips():
    out = {}
    for k in KINDS:
        out[k + "_idle"] = with_(A.idle, k)
        out[k + "_walk"] = with_(A.walk, k, phase=True)
        out[k + "_crouch"] = with_(crouch_idle, k, lean=False) if k != "none" else crouch_idle
        out[k + "_sneak"] = with_(crouch_walk, k, phase=True, lean=False) if k != "none" else crouch_walk
        out[k + "_hurt"] = with_(hurt, k, lean=False) if k != "none" else hurt
        out[k + "_dodge"] = with_(dodge, k, lean=False) if k != "none" else dodge
    out.update(slash=slash, slash2=slash2, slash3=slash3, release=release, pickup=pickup, draw=bow_draw(0, 3), draw_full=bow_draw(3, 5), draw_walk=draw_walk, loose=bow_draw(5, 9), cast=cast, drink=drink,
               fall=fall, land=land, climb=climb, push=push, die=die, down=down, **{"raise": P.RAISE}, reach=P.REACH, kneel=P.KNEEL, cover=P.COVER, sword=P.SWORD)
    return out

LOOP = {k + s for k in KINDS for s in ("_idle", "_walk", "_crouch", "_sneak")} | {"draw_full", "draw_walk", "fall", "climb", "push"}

# ---- 色の入れかえ（json の skins）。材料 → 色、または (色, 明るさの差)
KEYS = ("cap", "coat", "coat2", "plate", "red", "red2", "hair", "ball", "steel", "guard", "bowwood", "orb", "orbcore")
D = dict
ARMOR = {      # 防具 → 上着・ふち・胸当て。plate がないものは、上着と同じ色（胸当てなし）
    "armor_1": ("#c9a35c", "#a37d44", None), "armor_leather": ("#a8703e", "#74482a", None), "armor_travel": ("#6f9a5e", "#4f7040", None),
    "armor_chain": ("#8d8fa0", "#66687c", "#b4bac8"), "armor_scout": ("#5a7a8c", "#3f5a6c", None), "armor_mage": ("#7a62b4", "#e6bd5a", None),
    "armor_goat": ("#d8cfc0", "#96806a", None), "armor_shell": ("#5a8a5c", "#3f6444", "#8fbf5a"), "armor_knight": ("#5c6c9c", "#e0b04c", "#d3dae8"),
    "armor_wind": ("#5fb0a4", "#e8efd8", None), "armor_life": ("#e2e8d2", "#7cae5c", None), "armor_star": ("#4a5a9c", "#ffd860", "#f0e2a0"), "armor_dragon": ("#8a3a3c", "#e0a040", "#c8584a"),
}
LOOK = {       # ★のごほうびの装い → ぼうし・えり巻き・髪
    "c_night": D(cap="#4c4270", red="#8a78d0", red2="#dfe6ff", hair="#c8cce0"), "c_dusk": D(cap="#a8502e", red="#f0a03c", red2="#fff0c0", hair="#5c3426"), "c_light": D(cap="#f0ead8", red="#f2c14e", red2="#fffbe8", hair="#e0c078"),
}
SWORD = {      # 剣 → 刃・つば
    "sword_light": ("#e4f0f6", "#8fb8c8"), "sword_bronze": ("#d8a058", "#8a5a34"), "sword_sting": ("#f0d060", "#5a4a3a"), "sword_poison": ("#a8d070", "#6a5a8a"), "sword_long": ("#d8e2f0", "#5a7ab0"),
    "sword_drain": ("#d86a7a", "#5a3a4a"), "sword_giant": ("#a8a8b0", "#7a6a50"), "sword_flame": ("#ffb050", "#a83a2a"), "sword_frost": ("#a8e0ff", "#5a8ac0"), "sword_black": ("#6a6884", "#8fe6ff"),
    "sword_star": ("#fff0b0", "#f2c14e"), "sword_king": ("#f4d878", "#b83a4a"), "sword_dusk": ("#a87ae0", "#3a2a58"),
}
BOW = {"bow_poison": "#a8c070", "bow_heavy": "#8a5a3a", "bow_fang": "#d8d4cc", "bow_serpent": "#6aa85c", "bow_wind": "#a0dccc", "bow_star": "#ffe48a", "bow_sun": "#f0963c", "bow_hunter": "#b0764a", "bow_long": "#c89a60"}
BALL = {"ball_heavy": "#7a2230", "ball_wide": "#8a6a3a", "ball_spike": "#4f6b3a", "ball_chain": "#8f98a6", "ball_ember": "#b5482a", "ball_rock": "#76695c", "ball_lava": "#5a1a14", "ball_quake": "#a8843c", "ball_gaze": "#8a8a80", "ball_star": "#e8dca0", "ball_meteor": "#6a4a9a"}
ORB = {"staff_none": "#c8b6ff", "staff_lava": "#ff5a34", "staff_ice": "#9fe0ff", "staff_frost": "#cfefff", "staff_heal": "#8fe39a", "staff_dual": "#d890e0", "staff_thunder": "#ffe35a", "staff_star": "#fff4c8", "staff_storm": "#6fd8d0"}
def skins():
    out = {}
    for a, (coat, trim, plate) in ARMOR.items(): out[a] = D(coat=coat, coat2=trim, plate=(plate, 1.1) if plate else coat)
    out.update(LOOK)
    for s, (st, gd) in SWORD.items(): out[s] = D(steel=(st, 0.9), guard=gd)
    for b, c in BOW.items(): out[b] = D(bowwood=c)
    for b, c in BALL.items(): out[b] = D(ball=(c, 1.25))
    for o, c in ORB.items(): out[o] = D(orb=c, orbcore="#ffffff")
    return out
