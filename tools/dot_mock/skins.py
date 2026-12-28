"""どの敵・ぬしの、どの材料に、どの点の模様（grain.py）を描きこむか。人には使わない（ユーザーが、人の絵はこのままでよいと決めた 2026-12-29）。"""
D = dict
GOLD, IRON = ("plate", D(size=8, rivet=0.35)), ("plate", D(size=9, rivet=0.45))
FIRE = D(f1=("flame", D(size=6), "f2"), f2=("flame", D(size=5), "f3"), f3=("flame", D(size=6, a=0.26), "f2"))
# ぬしには使わない（2026-12-29 06:25 にユーザーが「一個前に戻して、解像度を減らして」と決めた。clips.py の dot=2）
DEFAULT = D(dust=("clump", D(size=5, fringe=0.0)))      # 土ぼこりは、どの敵も同じ
TEX = {
    # 敵
    "slime": D(body=("jelly", D(size=9))),
    "goblin": D(skin=("skin", D(size=7)), face=("skin", D(size=8)), cloth=("cloth", D(size=5)), wood=("wood", D(size=4, axis=2))),
    "wolf": D(fur=("fur", D(size=5)), dark=("fur", D(size=5)), belly=("fur", D(size=5))),
    "archer": D(hood=("cloth", D(size=6)), tunic=("cloth", D(size=5))),
    "shield": D(iron=IRON, gold=GOLD, wood=("plank", D(w=5, axis=2))),
    "spear": D(iron=IRON, coat=("cloth", D(size=5))),
    "lobber": D(fur=("fur", D(size=5)), stone=("stone", D(size=7)), skin=("skin", D(size=7)), face=("skin", D(size=7))),
    "mage": D(robe=("cloth", D(size=7)), stick=("wood", D(size=4, axis=2))),
    "shadow": D(ink=("fur", D(size=6)), wisp=("fur", D(size=5))),
    "ghost": D(cloth=("cloth", D(size=7))),
    "bomber": D(**FIRE),
    "bat": D(fur=("fur", D(size=4)), skin=("vein", D(size=8))),
    "wasp": D(yel=("fur", D(size=4)), wing=("vein", D(size=8)), blk=("scale", D(w=5, l=4))),
    "boar": D(fur=("fur", D(size=5)), mane=("fur", D(size=5)), belly=("fur", D(size=5))),
    "goat": D(wool=("clump", D(size=5)), horn=("scale", D(w=30, l=4))),
    "beetle": D(shell=("scale", D(w=7, l=6)), body=("scale", D(w=6, l=5)), horn=("scale", D(w=30, l=5))),
    "mimic": D(wood=("plank", D(w=6)), gold=IRON, tongue=("skin", D(size=5))),
    "gazer": D(stone=("stone", D(size=8)), stone2=("stone", D(size=7)), moss=("clump", D(size=5))),
    "dark_knight": D(arm=IRON, dark=IRON, trim=GOLD, cape=("cloth", D(size=6)), horn_=("wood", D(size=5, axis=2))),
    # 木・岩・茂み・たき火
    "tree": D(leaf=("clump", D(size=6)), bark=("wood", D(size=4, axis=2))),
    "pine": D(leaf=("clump", D(size=5)), bark=("wood", D(size=4, axis=2))),
    "bush": D(leaf=("clump", D(size=5))),
    "rock": D(stone=("stone", D(size=8)), moss=("clump", D(size=5))),
    "fire": D(stone=("stone", D(size=6)), log=("wood", D(size=3)), **FIRE),
}
