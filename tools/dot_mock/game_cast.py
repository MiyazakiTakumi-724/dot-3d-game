"""ゲーム本体に入れる人と物の一覧（export.py が使う）。モック（clips.py・atlas.py）の一覧に、ゲームで要る動きと姿を足す。"""
import atlas
import game_clips as G
CAST = {}
for n, c in atlas.CAST.items():
    if n not in ("hero_b", "bald"): CAST[n] = {**c, "clips": dict(c["clips"])}
CAST["hero"] = {**atlas.CAST["hero_b"], "clips": dict(atlas.CAST["hero_b"]["clips"])}
CAST["elder"] = {**atlas.CAST["bald"], "clips": dict(atlas.CAST["bald"]["clips"])}
for n, f in G.HURT.items(): CAST[n]["clips"]["hurt"] = f
CAST["slime"]["clips"]["attack"] = G.slime_attack
# 前へとぶ攻撃は、ゲームでは敵そのものが動くので、絵の中で進む分を小さくする
for n, k in dict(wolf=0.3, boar=0.2, goat=0.4, beetle=0.4, bat=0.4, wasp=0.5, mimic=0.4, ghost=0.5, melissa=0.5, midas=0.4).items():
    CAST[n]["clips"]["attack"] = G.still(CAST[n]["clips"]["attack"], k)
for n, f in dict(king=G.king_cast, roland=G.roland_cast, mute=G.titan_cast, dorgan=G.titan_cast, snake=G.snake_cast, igna=G.igna_cast, melissa=G.melissa_cast, midas=G.midas_cast, chrono=G.chrono_cast).items():
    CAST[n]["clips"]["cast"] = f
CAST["dorgan"]["clips"].update(curl=G.curl, roll=G.roll)
CAST["midas"]["clips"]["shut"] = G.shut
CAST["mimic"]["clips"]["shut"] = G.shut
