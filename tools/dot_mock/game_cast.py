"""ゲーム本体に入れる人と物の一覧（export.py が使う）。モック（clips.py・atlas.py）の一覧に、ゲームで要る動きと姿を足す。
ゲームの側での名前と使い道は scripts/render/dir_sheet.gd と docs/superpowers/specs/2026-12-29-dot-models.md に書いてある。"""
import math
import atlas, foes, bosses, nature, clips as M
import game_clips as G
import scene_clips as P
from anim import idle, walk, TAU
CAST = {}
for n, c in atlas.CAST.items():
    if n not in ("hero_b", "bald"): CAST[n] = {**c, "clips": dict(c["clips"])}
import hero_clips as H
CAST["hero"] = {**atlas.CAST["hero_b"], "fn": "hero_game", "clips": H.clips(), "keys": H.KEYS, "skins": H.skins()}
CAST["elder"] = {**atlas.CAST["bald"], "clips": dict(atlas.CAST["bald"]["clips"])}

# ---- 敵とぬし：痛い姿・技の姿・そのほか
for n, f in G.HURT.items(): CAST[n]["clips"]["hurt"] = f
CAST["slime"]["clips"]["attack"] = G.slime_attack
# 前へとぶ攻撃は、ゲームでは敵そのものが動くので、絵の中で進む分を小さくする
for n, k in dict(wolf=0.3, boar=0.2, goat=0.4, beetle=0.4, bat=0.4, wasp=0.5, mimic=0.4, ghost=0.5, melissa=0.5, midas=0.4).items():
    CAST[n]["clips"]["attack"] = G.still(CAST[n]["clips"]["attack"], k)
for n, f in dict(king=G.king_cast, roland=G.roland_cast, mute=G.titan_cast, dorgan=G.titan_cast, snake=G.snake_cast, igna=G.igna_cast, melissa=G.melissa_cast, midas=G.midas_cast, chrono=G.chrono_cast).items():
    CAST[n]["clips"]["cast"] = f
CAST["dorgan"]["clips"].update(curl=G.curl, roll=G.roll)
CAST["midas"]["clips"].update(shut=G.shut, decoy=G.decoy)  # にせものには、金のしっぽがない
CAST["mimic"]["clips"]["shut"] = G.shut
CAST["king"]["clips"].update({k: P.KING[k] for k in P.KING})
CAST["roland"]["clips"]["kneel"] = P.roland_kneel
def like(n, fn, *cl, zoom=1.0, **more):
    """n と同じ大きさ・動きで、描き方だけ変えたもの。"""
    c = CAST[n]; q = {**c, "fn": fn, "clips": {k: c["clips"][k] for k in cl}, **more}
    if zoom != 1.0: q.update(zoom=c["zoom"] * zoom, w=int(c["w"] * zoom) // 2 * 2 + 16, h=int(c["h"] * zoom) // 2 * 2 + 16, cy=int(c["cy"] * zoom) + 8)
    return q
CAST["king_cloak"] = like("king", "king_cloak", "idle", "walk", "hold", "kneel", "raise", "sword")
CAST["king_rest"] = like("king", "king_rest", "idle", "kneel")
CAST["king_empty"] = like("king", "king_empty", "idle", "kneel")
CAST["king_helm"] = dict(mod="foes", fn="king_helm", clips=dict(idle=lambda: [({}, {}, 1000, None)]), w=110, h=110, cy=76, foe=False, zoom=1.3)
CAST["roland_rest"] = like("roland", "roland_rest", "idle", "kneel")
CAST["mute_free"] = like("mute", "mute_free", "idle", "walk", "attack", "cast", "hurt")
CAST["boulder"] = dict(mod="bosses", fn="boulder", clips=dict(idle=lambda: [({}, {}, 1000, None)], roll=lambda: [(dict(roll=i / 12 * TAU), {}, 40, None) for i in range(12)]), w=80, h=80, cy=58, foe=False, zoom=1.65)
CAST["slime_small"] = like("slime", "slime", "idle", "walk", "attack", "hurt", zoom=0.65)
# 二つ名の魔物（1.25倍。引きのばすと点の大きさがそろわないので、大きく描き直す）。擬態箱と火の玉は二つ名にならない
BIG = ("slime", "goblin", "archer", "shield", "spear", "lobber", "mage", "shadow", "ghost", "bat", "wasp", "boar", "goat", "beetle", "gazer", "dark_knight", "wolf")
for n in BIG: CAST[n + "_big"] = like(n, CAST[n]["fn"], *CAST[n]["clips"], zoom=1.25)
CAST["snakelet"] = like("snake", "snake", "idle", "walk", "hurt", "attack", zoom=0.36, foe=False)
CAST["magmalet"] = like("igna", "igna", "idle", "walk", "hurt", "attack", zoom=0.42, foe=False)

import extra
CAST["ball"] = dict(mod="extra", fn="ball_item", clips=dict(idle=lambda: [({}, {}, 1000, None)]), w=32, h=32, cy=24, foe=False, zoom=1.0, keys=("ball",), skins={b: dict(ball=(c, 1.25)) for b, c in H.BALL.items()})
# 木・岩：色と形のちがう3つずつ（名前のうしろの数字）。かがり火
for v in range(3):
    N = dict(mod="nature", foe=False, w=110, h=120, cy=92)
    CAST[f"tree{v}"] = dict(N, fn="tree", clips=dict(idle=nature.SWAY_V(v)), zoom=1.12)
    CAST[f"pine{v}"] = dict(N, fn="pine", clips=dict(idle=nature.SWAY_V(v)), zoom=1.12)
    CAST[f"bush{v}"] = dict(N, fn="bush", clips=dict(idle=nature.SWAY_V(v)), zoom=1.12)
    CAST[f"deadtree{v}"] = dict(N, fn="deadtree", clips=dict(idle=nature.SWAY_V(v, 4, 0.8)), zoom=1.12)
    CAST[f"rock{v}"] = dict(N, fn="rock", clips=dict(idle=nature.SWAY_V(v, 1)), zoom=1.12)
CAST["brazier"] = dict(mod="nature", fn="brazier", clips=dict(idle=nature.FIRE), w=60, h=70, cy=52, foe=False, zoom=1.0)
CAST["flame"] = dict(CAST["brazier"], fn="flame")
CAST["stone"] = dict(CAST["boulder"], zoom=1.16)  # 押すと転がる岩
ONE = lambda **k: lambda: [(k, {}, 1000, None)]
CAST["crack"] = dict(mod="extra", fn="crack", clips=dict(idle=ONE(), prize=ONE(prize=1)), w=60, h=60, cy=44, foe=False, zoom=1.08)
CAST["thief"] = dict(mod="extra", fn="thief", clips=dict(idle=extra.thief_idle, walk=extra.thief_walk, pant=extra.thief_pant), w=100, h=100, cy=70, foe=False, zoom=1.0)

# ---- 人：場面の姿と、立っているときの しぐさ
import folk
PEOPLE8 = ("mina", "sena", "hana", "miro", "granny", "elder", "lina", "dan")
KIDS = [n for n, o in folk.FOLK.items() if o.get("kid")]
OLD = dict(n=8, ms=115, stride=2.8, lift=1.6, hop=0.5, arm=1.8, lean=0.05)
def wave(): return M.GEST["mina"]()
for n, o in folk.FOLK.items():
    w = dict(n=8, ms=65, stride=4.4, lift=3.4, hop=1.5) if o.get("kid") else OLD if o.get("old") else dict(n=8, ms=95, stride=4.4, lift=2.4, hop=0.8, arm=2.8) if o.get("long") else dict(n=8, ms=88, stride=5.2, lift=3.2, hop=1.0)
    CAST[n] = dict(mod="folk", fn=n, clips=dict(idle=idle, walk=lambda w=w: walk(**w)), foe=False, zoom=1.0)
    if n.startswith("merchant"): CAST[n]["clips"]["gest"] = wave
STICK = dict(granny=dict(rh=(0.4, 5.2, -3.4)), elder=dict(rh=(1.4, 4.4, -4.2)))
for n in (*PEOPLE8, *folk.FOLK):
    c = CAST[n]; c.update(w=92, h=92, cy=64); cl = c["clips"]
    hold = STICK.get(n, {})
    cl.setdefault("idle", (lambda h: lambda: idle(**h))(hold))
    for k in ("raise", "reach", "kneel", "hurt", "down"): cl[k] = P.keep(P.ALL[k], rw=None, **hold) if hold and k in ("raise", "reach", "kneel") else P.ALL[k]
for n in ("garde", "kid", "sena", "ancient_red", "ancient_blue", "raider"): CAST[n]["clips"]["sword"] = P.SWORD
for n in ("garde", "kid", "lina", "mina"): CAST[n]["clips"]["cover"] = P.COVER
LOOPS = {"raise", "reach", "kneel", "sword", "cover", "hold", "grip", "strain", "gest", "roll", "fly", "pant"}
FROM1 = {"raise", "reach", "kneel", "sword", "cover", "hurt"}      # はじめの1コマは入るときだけ。くり返しは2コマ目から
def loop_from(n, clip, count):
    """くり返しの始まり（0 から）。くり返さない動きは -1。"""
    if clip == "sword" and n.startswith("king"): return 0
    if clip in FROM1 and count > 2: return 1
    return 0 if clip in LOOPS or clip in H.LOOP or clip in ("idle", "walk") else -1
