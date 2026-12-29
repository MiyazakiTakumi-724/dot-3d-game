"""場面に出る、そのほかの人（2026-12-29）。モックでユーザーが「完璧」と言った8人（people.py）と同じ描き方・同じ部品で、髪型・服・体つきを変えて作る。
色は、前のモデル（scripts/game/actor_models.gd の PEOPLE）で決まっていた服の色を引きつぐ。
o：hair 髪の色・cut 髪型・cloth 服・trim ふち・long 長い服・apron 前かけ・vest 上着・cape マント・hood 頭巾・hat ぼうし・beard ひげ・
   armor 胸当て・pack 荷物・crown 冠・scarf えり巻き・kid 子ども・belly ふとさ・hold 持ち物（hammer）・sword 剣を持つ姿のときの剣"""
import math
import numpy as np
from dotkit import *
from body import *
from parts import *
from people import hammer
import hero as H

def folk(p, g, o):
    kid = o.get("kid", 0)
    kw = dict(leg=8.8, torso=8.4, w=4.4)
    if kid == 1: kw = dict(leg=6.4, torso=6.2, w=3.4, s=0.88, hs=0.98)
    if kid == 2: kw = dict(leg=5.0, torso=5.4, w=3.1, s=0.82, hs=0.94)
    if o.get("armor"): kw.update(leg=9.4, torso=8.8, w=4.7)
    if o.get("belly", 1) > 1.05: kw.update(leg=8.0, torso=9.0, w=4.9)
    b = Body(p, skin=o.get("skin", "#f0c096"), **kw, hunch=o.get("hunch", 0.0))
    sc = b.sc
    small = kid > 0
    r_ = 1.6 if small else 1.85
    sc.mat("hair", o["hair"], k=1.1, hair=True)
    sc.mat("cloth", o["cloth"]); sc.mat("trim", o["trim"])
    sc.mat("pants", o.get("pants", "#6b5a4c"), bias=0.25); sc.mat("boots", o.get("boots", "#6a4a38"), bias=0.2)
    for k in ("apron", "vest", "cape", "hood", "hat", "scarf"):
        if k in o: sc.mat(k, o[k])
    long = o.get("long")
    b.legs("cloth" if long else ("skin" if o.get("bare") else "pants"), "boots", r=(1.8 if small else 2.2) * (1.08 if o.get("belly", 1) > 1.05 else 1), gap=2.2 if small else 2.5, cuff=None if long or small else "boots")
    if "cape" in o:
        sc.group(line=1.1, tone=0, k=0.0)
        bot = v3(p["swayx"] * 1.0, -2.2 + p["sway"] * 1.0 + p["y"] * 0.7, (5.0 if o.get("armor") or o.get("crown") else 7.6) * b.s - p["bounce"])
        sc.bell(bot, b.neck + v3(0, -0.5, 0), 7.2 * b.s + p["flare"], 4.0 * b.s, "cape", bulge=1.1, flat=0.86, folds=7, depth=0.12, gap=1.35, thick=1.4, rag=0.6)
    if o.get("pack"):
        q = b.chestT + b.R @ v3(0, -7.2, 5.6) + v3(p["swayx"] * 0.2, p["sway"] * 0.12, -p["bounce"] * 0.5)
        sc.mat("pack", "#a87444"); sc.mat("strap", "#6e4526"); sc.mat("roll", "#e0d4b8")
        sc.group(line=1.0, tone=0); sc.box(q, (6.0, 3.4, 6.4), "pack", R=b.R, r=1.6)
        sc.box(q + b.R @ v3(0, 0, -0.4), (6.6, 4.0, 0.8), "strap", op=2, R=b.R)
        sc.group(line=0.9, tone=0); u = q + b.R @ v3(0, 0, 8.4); sc.limb(u + b.R @ v3(-6.4, 0, 0), u + b.R @ v3(6.4, 0, 0), 2.3, 2.3, "roll")
        for sd in (1, -1): sc.ell(u + b.R @ v3(sd * 3.6, 0, 0), (0.8, 3, 3), "strap", op=2)
    b.trunk("cloth", belly=o.get("belly", 1.0))
    if "vest" in o:
        for sd in (1, -1): sc.ell(b.chestT + b.R @ v3(sd * b.w * 0.95, 0.6, 5 * b.s), (2.8, 7, 7), "vest", op=2)
        sc.ell(b.chestT + b.R @ v3(0, -5.0, 5 * b.s), (7, 4, 8), "vest", op=2)
    if long:
        skirt(b, "cloth", z=2.6 * b.s, r0=(6.4 if small else 7.2) * o.get("belly", 1.0), r1=(3.4 if small else 4.3) * o.get("belly", 1.0), folds=7, depth=0.09, hem="trim", top=2.0 if small else 2.4)
    else:
        skirt(b, "vest" if "vest" in o else "cloth", z=(4.6 if small else 6.8), r0=(4.6 if small else 5.7) * o.get("belly", 1.0), r1=(3.4 if small else 4.5) * o.get("belly", 1.0), folds=5, depth=0.06, top=2.6, bulge=0.2, hem=None if "vest" in o else "trim")
    if "apron" in o:
        apron(b, "apron", w=3.0 if small else 3.7)
    if not small and not o.get("nobelt"):
        sc.mat("belt", "#5a3e2e"); belt(b, "belt", z=0.4, h=1.4, r=4.8 * max(1.0, o.get("belly", 1.0) * 0.98))
    if o.get("armor"):
        sc.mat("steel", "#aab4c8", k=1.1)
        with b.chest():
            sc.group(line=1.0, tone=0); sc.ell((0, 0.9, 5.4), (4.9, 3.9, 3.9), "steel"); sc.ell((0, 5.2, 5.6), (1.0, 1.6, 2.0), "trim", op=2)
    for sd in (1, -1):
        b.arm(sd, "cloth", r=r_ * o.get("arm", 1.0), upto=o.get("sleeve", 0.85), hand_r=r_ * 1.02 * o.get("arm", 1.0), cuff="trim" if o.get("cuffs") else None, flare=0.12 if long else 0.0)
        if o.get("armor"):
            sc.group(line=0.9, tone=0); sc.ell(b.sh[sd] + b.R @ v3(sd * 0.9, 0, 0.7), (2.9, 3.0, 2.3), "steel")
    if o.get("hold") == "hammer" and "sword" not in g:
        sc.mat("steel", "#9aa6b8"); sc.mat("wood", "#a8713c"); hammer(b, g.get("hammer", (0.25, 0.75, 0.5)))
    if "scarf" in o: scarf(b, "scarf", r=1.7, ring=3.8, dz=-0.4)
    elif "hood" in o: scarf(b, "hood", r=2.1, ring=4.0, dz=-0.4)
    else: scarf(b, "trim", r=1.0, ring=3.0, dz=-0.7) if o.get("collar") else None
    cut = o.get("cut", "part")
    b.head(iris=o.get("iris", "#6a4a34"), mouth=o.get("mouth", "smile" if small else "dot"), blush=o.get("blush", "#f0a088" if small or cut in ("long", "tail") else None),
           brow=o.get("brow"), eye_z=-2.1 if small else -1.9, old=o.get("old", False))
    if "hood" in o:
        with b.headf():
            for x in (-3.4, 0.2, 3.6): lock(sc, (x * 0.6, 3.6, 4.4), (x * 1.3 + p["swayx"] * 0.2, 7.0 - abs(x) * 0.4, 1.2), 1.9, "hair", (0, 1.0, 0.4), **F)
            sc.group(line=1.1, tone=0, k=1.2)
            sc.ell((0, -0.9, 0.8), (8.6, 8.1, 8.2), "hood"); sc.limb((0, -4, 5), (0, -8.6, 7.4 - p["bounce"] * 0.4), 4.0, 1.4, "hood"); sc.cut((0, 0.95, -0.30), (0, 3.4, 0.6))
    elif cut == "part": hair_part(b, "hair", side=o.get("side", 1), length=-4.2)
    elif cut == "mop": hair_mop(b, "hair")
    elif cut == "crop": hair_crop(b, "hair", up=1.4)
    elif cut == "back": hair_back(b, "hair")
    elif cut == "tail":
        hair_part(b, "hair", side=o.get("side", 1), length=-4.6); hair_tail(b, "hair", "trim", long=6.0 if small else 8.4, high=3.0)
    elif cut == "long":
        sw, bo = p["swayx"] * 0.25, -p["bounce"]; q = b.headc
        for x in (-1, 0, 1):
            sc.group(line=1.0, tone=1, k=0.8)
            sc.curve([q + b.HR @ v3(x * 4.0, -4.0, 1.0), q + b.HR @ v3(x * 5.0, -5.6, -5.0), q + v3(x * 4.0 + sw * 2, -6.0 + p["sway"] * 0.4, -10.0 + bo), q + v3(x * 3.0 + sw * 4, -6.4 + p["sway"] * 0.8, -13.6 + bo * 1.4)], [3.3, 3.5, 2.8, 0.8], "hair", k=0.8)
        hair_part(b, "hair", side=o.get("side", -1), length=-5.6)
    elif cut == "bun":
        hair_part(b, "hair", side=o.get("side", 1), length=-3.4)
        with b.headf(): sc.group(line=1.0, tone=0); sc.ell((0, -6.6, 4.6), (3.1, 2.9, 2.9), "hair")
    if "beard" in o: beard(b, "hair", long=o["beard"])
    if "hat" in o:
        up = min(1.0, max(-0.25, -p["bounce"] * 0.25))
        with b.headf():
            with sc.at(rx(0.16), (0, -1.2, 4.8 + up)):
                if o.get("hatkind") == "chef":
                    sc.group(line=1.0, tone=0); sc.bell((0, 0, -0.4), (0, 0, 2.6), 7.4, 7.2, "hat"); sc.group(line=0.8, tone=0, k=1.6)
                    for a in range(5): sc.ell((3.6 * math.cos(a * 1.257), 3.6 * math.sin(a * 1.257), 5.2), (4.4, 4.4, 3.6), "hat")
                elif o.get("hatkind") == "helm":
                    sc.group(line=1.0, tone=0); sc.ell((0, 0, 0.4), (8.5, 8.2, 5.4), "hat"); sc.cut((0, 0, -1), (0, 0, -0.6)); sc.group(line=0.8, tone=0); sc.ell((0, 5.6, -0.2), (5.8, 4.2, 0.9), "hat")
                    sc.mat("lamp", "#ffd86a", glow=True); sc.group(line=0.8, tone=0); sc.ell((0, 8.0, 2.2), (1.7, 1.2, 1.7), "lamp")
                else:
                    sc.group(line=1.0, tone=0); sc.ell((0, 0, 0), (11.4, 11.0, 1.1), "hat"); sc.group(line=0.9, tone=0, k=1.0); sc.ell((0, 0, 2.0), (6.8, 6.6, 5.2), "hat"); sc.ell((0, 0, 1.0), (7.4, 7.2, 1.0), "trim", op=2)
    if o.get("crown"):
        sc.mat("gold", "#f2c14e", k=1.2)
        with b.headf():
            sc.group(line=0.8, tone=0); sc.bell((0, -0.6, 5.4), (0, -0.6, 7.6), 6.4, 6.8, "gold")
            for i in range(6):
                a = i / 6 * math.tau + 0.52; q = v3(math.sin(a) * 6.2, -0.6 + math.cos(a) * 6.2, 7.0)
                sc.group(line=0.6, tone=0); sc.limb(q, q + v3(math.sin(a) * 0.6, math.cos(a) * 0.6, 3.6), 1.4, 0.4, "gold")
    if "sword" in g:
        H.sword(sc, b.hand[1], np.asarray(g["sword"], float), L=o.get("blade", 13.5))
    return sc

LIGHT = dict(iris="#4f8f62", trim="#efb94e")      # 灯り守の一族は、緑の目と金のふち
FOLK = {
    "garde": dict(cloth="#4a6cb4", trim="#f2c14e", hair="#94602c", cut="back", cape="#b83a3a", armor=1, iris="#3a6ab0", mouth="smile", brow="#6a4222"),
    # 主人公の子どものころ：いまと同じ、茶色のくせ毛と青い服と赤いえり巻き
    "kid": dict(cloth="#5a74b4", trim="#e9d6a6", hair="#6a4a3a", cut="mop", kid=1, scarf="#cf5140", iris="#4f7a5a"),
    "ancient": dict(cloth="#d8ccb0", trim="#a8804c", hair="#5a4a3a", long=1, hood="#bfae8c"),
    "ancient_red": dict(cloth="#b0503a", trim="#e0c080", hair="#4a2a1a", cut="crop", armor=1),
    "ancient_blue": dict(cloth="#3f5fa0", trim="#c0d0f0", hair="#3a3450", cut="crop", armor=1),
    "mt_kid": dict(cloth="#5a72a0", trim="#d0b070", hair="#6a4830", cut="crop", kid=1, iris="#6a4a34"),
    "traveler": dict(cloth="#5a72a0", trim="#d0b070", hair="#5a3e2a", cut="part", hat="#9a6e40", cape="#46547c", collar=1),
    "miner": dict(cloth="#8a7a5a", trim="#d8a850", hair="#4a3630", cut="crop", hat="#d09a3c", hatkind="helm", pants="#5a5460", hold="hammer", sleeve=0.45, arm=1.1),
    "foreman": dict(cloth="#9a5a42", trim="#e0b050", hair="#7a7068", cut="back", beard=0.0, vest="#5a4234", belly=1.12, pants="#4e4650", arm=1.15, sleeve=0.45, brow="#5a5048"),
    "king_kid": dict(cloth="#f0ead8", trim="#f2c14e", hair="#d8a860", cut="part", kid=1, long=1, cape="#a83446", crown=1, iris="#5a7ab0"),
    "young": dict(cloth="#b07a5a", trim="#e8d0a0", hair="#7a4a34", cut="bun", long=1, apron="#e8dcc0", iris="#6a5a3a"),
    "gr_kid": dict(cloth="#6a9a58", trim="#e0c880", hair="#6e4c30", cut="mop", kid=1, iris="#5a4a2a"),
    "keeper_old": dict(LIGHT, cloth="#dcd2e4", hair="#e4e0dc", cut="long", long=1, apron="#8a6a9a", old=True, hunch=0.12),
    "keeper_man": dict(LIGHT, cloth="#d8d0c4", hair="#a8743a", cut="back", beard=0.0, long=1, vest="#6a5a7a", belly=1.02),
    "keeper_maid": dict(LIGHT, cloth="#e8dcc8", hair="#8a5a2a", cut="tail", long=1, apron="#5a7a9a"),
    "raider": dict(cloth="#6e6a68", trim="#a08a68", hair="#4a3c34", cut="mop", beard=0.0, vest="#7e6048", pants="#504a48", cape="#7a6a54", brow="#3a2e28"),
    "raider2": dict(cloth="#7a6656", trim="#b09a78", hair="#5a4636", hood="#7a705e", pants="#504a48"),
    "old_kid": dict(cloth="#8a7a66", trim="#c0ae8c", hair="#6a543c", cut="mop", kid=1, scarf="#8c6a5a"),
    "dan_kid": dict(cloth="#a08a70", trim="#7a6450", hair="#5e4030", cut="mop", kid=1, vest="#6a5846", iris="#6a4a2a"),
    "lina_kid": dict(LIGHT, cloth="#efe6f2", hair="#d58f3c", cut="tail", kid=1, long=1),
    # ミナの子どものころ：いまのミナと同じ、赤茶のくせ毛のおさげと、だいだいの服
    "mina_kid": dict(cloth="#e2784a", trim="#f8efdc", hair="#96562f", cut="tail", kid=1, long=1, apron="#fbf0d4", iris="#a05a2c"),
    "baker": dict(cloth="#e6d2ac", trim="#b8743c", hair="#6a4028", cut="crop", hat="#f6f2ea", hatkind="chef", apron="#fbf8f0", beard=0.0, belly=1.15, mouth="smile"),
    "tot": dict(cloth="#6fa8cc", trim="#e8dcb8", hair="#7a4a2a", cut="crop", kid=2, iris="#8a5a2a"),
    "spirit": dict(cloth="#a5c8ee", trim="#e4f2ff", hair="#d4e8ff", cut="long", long=1, skin="#dceeff", iris="#6a9ad0", blush="#c0dcf8"),
    "merchant0": dict(cloth="#5c9048", trim="#e8c878", hair="#6a4028", cut="part", hat="#c09a54", pack=1, belly=1.12, apron="#e8dcc0", mouth="smile"),
    "merchant1": dict(cloth="#a84444", trim="#d8c090", hair="#40343e", cut="back", vest="#6a443c", beard=0.0, belly=1.10, pack=1),
    "merchant2": dict(cloth="#6a56a4", trim="#f0c860", hair="#5a4868", cut="long", hat="#4f3f80", pack=1, cape="#8a6ab8", mouth="smile"),
    "merchant3": dict(cloth="#cfc0a4", trim="#8a5a34", hair="#5a3a2a", cut="crop", apron="#6c4c3c", beard=0.0, belly=1.18, hold="hammer", arm=1.25, sleeve=0.45, brow="#3a2822"),
}
for _k, _o in FOLK.items():
    globals()[_k] = (lambda o: lambda p, g: folk(p, g, o))(_o)
