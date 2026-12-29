"""どの敵・ぬしの、どの材料に、どの点の模様（grain.py）を描きこむか。
ユーザーの決定（2026-12-29 06:48）：点の模様は、闇の王とクロノだけ。ほかの敵・ぬし・木・岩・人には使わない。"""
D = dict
GOLD, IRON = ("plate", D(size=8, rivet=0.35)), ("plate", D(size=9, rivet=0.45))
DUST = ("clump", D(size=5, fringe=0.0))
TEX = {
    "chrono": D(stone=("brick", D(w=13, h=8)), st2=("brick", D(w=9, h=6)), gold=GOLD, dust=DUST),
    "king": D(arm=IRON, crys=("crystal", D(size=7)), robe=("cloth", D(size=6)), cape=("cloth", D(size=6)), ant=("wood", D(size=5, axis=2)), silver=IRON, leather=("skin", D(size=5)), dust=DUST),
}
for _k in ("king_cloak", "king_rest", "king_empty", "king_helm"): TEX[_k] = TEX["king"]
