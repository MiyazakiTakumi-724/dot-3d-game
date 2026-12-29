#!/usr/bin/env python3
"""2D の場面のドット絵を art/flat/ に書き出す。人は people.py、地面・木・家は tiles.py。
使い方：python3 tools/flat_art/gen.py ［大きな魔物の元の絵がある所］
大きな魔物・灯り・石は、ゲームの模型を正面と横から写した絵（tools/flat_art/dump.gd）を半分に縮めて作る。"""
import json
import os
import sys
from PIL import Image

import people
import tiles

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "art", "flat")


def small(path, drawn=False):
    """1/2 に縮め、色を減らし、暗いふちを付ける。drawn は、向きごとに描いた絵（色はそのまま。左右は切らず、足もとを真ん中に）"""
    im = Image.open(path).convert("RGBA")
    box = im.getbbox()
    im = im.crop((0, box[1], im.width, box[3]) if drawn else box)
    w, h = (im.width + 1) // 2, (im.height + 1) // 2
    pad = Image.new("RGBA", (w * 2, h * 2))
    pad.paste(im, ((w * 2 - im.width) // 2, h * 2 - im.height))
    out = Image.new("RGBA", (w, h))
    for y in range(h):
        for x in range(w):
            px = [q for q in (pad.getpixel((x * 2 + i, y * 2 + j)) for i in (0, 1) for j in (0, 1)) if q[3] > 128]
            if len(px) >= 2:
                px.sort(key=lambda q: q[0] * .3 + q[1] * .6 + q[2] * .1)
                out.putpixel((x, y), px[len(px) // 2])
    mask = out.split()[3].point(lambda v: 255 if v > 128 else 0)
    flat = out.convert("RGB")
    if not drawn:
        flat = flat.quantize(12, method=Image.Quantize.MEDIANCUT, dither=0).convert("RGB")
        flat = flat.point(lambda v: max(0, min(255, int((v - 128) * 1.18 + 132))))
    out = Image.new("RGBA", (w, h))
    out.paste(flat, (0, 0), mask)
    return tiles.outline_pad(out)


BIG = {"wolf_s": "wolf-stand-s", "wolf_f": "wolf-stand-f", "wolf_b": "wolf-stand-b", "lantern_f": "lantern-stand-f", "lantern_off_f": "lantern_off-stand-f", "boulder_f": "boulder-stand-f"}
DRAWN = ("king", "king_torn", "giant", "giant_free", "snake", "magma", "roland", "knight", "wolf", "boulder")  # 向きごとの絵がある物
for who in DRAWN[:8]:
    for side in "fsb":
        BIG["%s_%s" % (who, side)] = "%s-stand-%s" % (who, side)
    BIG[who + "_r"] = who + "-raise-f"
    BIG[who + "_rb"] = who + "-raise-b"
for thing in ("door", "lamp", "lamp_off", "grave", "bundle", "wrap", "flowers", "helmet", "backgate", "backgate_open", "firewood", "bell", "sack", "bars"):
    BIG[thing + "_f"] = thing + "-stand-f"


# おだんごの皿は小さすぎてつぶれるので、点で描く（おもかげ灯しの「はんぶんこ」）
PLATE = """
....KKKKKKKK....
..KKWWWWWWWWKK..
.KWKKKKKKKKKWWK.
KWKppKwwKggKbbWK
KWKppKwwKggKWWWK
KsWKKKKKKKKWWWsK
.KssWWWWWWWWssK.
..KKssssssssKK..
....KKKKKKKK....
""".split()
PLATE_COLORS = {"K": "3a2c34", "W": "f0f0ec", "s": "b8bfca", "p": "f0a0b0", "w": "fff4dc", "g": "98c468", "b": "b07a48"}


def dots(rows, colors):
    im = Image.new("RGBA", (len(rows[0]), len(rows)))
    for y, row in enumerate(rows):
        for x, c in enumerate(row):
            if c != ".":
                im.putpixel((x, y), tuple(int(colors[c][i:i + 2], 16) for i in (0, 2, 4)) + (255,))
    return im


# ミナが十年しまっていた、黒い外とう（たたんで お墓の前に おいた所。二つの終わり）
CLOAK = """
..KKKKKKKKKKKK..
.KddddddddddddK.
KdmmmmmmmmmmmmdK
KmmdmmmdmmmdmmmK
KKKKKKKKKKKKKKKK
KvmmvmmmvmmmvmvK
KmvmmmvmmmvmmmmK
KKmmKKmmmKKmmKKK
..KK..KKK..KK...
""".split()
CLOAK_COLORS = {"K": "15101e", "d": "5a4a72", "m": "3a3050", "v": "7a5cb0"}


# 巨人を引く くさり（1マスぶん。たてと よこ。2026-12-28）
CHAIN = """
.KKKK.
KIHHIK
KI..DK
KI..DK
KIIDDK
.KIDK.
..KK..
..KK..
""".split() * 2
CHAIN_COLORS = {"K": "1e2030", "I": "8a92a4", "H": "d0d6e0", "D": "5c6478"}


# 対のお守り：灯りの印の木の札。ぎざぎざに割って、ふたりで はんぶんずつ持つ（はじまりの場面で、割れる所を見せる）
CHARM = """
......KK..KK......
.....KrrKKrrK.....
.....KrK..KrK.....
......KrKKrK......
..KKKKKrrrrKKKKK..
.KwwwwwwKKwwwwwwK.
.KwoooooooooooosK.
.KwooooofooooosK..
.KwoooooffooooosK.
.KwooooffyoooosK..
.KwoooffyyfooooSK.
.KwoooffyyffooosK.
.KwooofyWWyfoooSK.
.KwoooffWWffooosK.
.KsooooffffooooSK.
.KssssssssssssssK.
..KKKKKKrrKKKKKK..
.......KrrK.......
........KK........
""".split()
CHARM_COLORS = {"K": "3a2430", "r": "e04848", "w": "f8e4b8", "o": "e0b478", "s": "b07c48", "S": "b07c48", "f": "f08830", "y": "f8c840", "W": "fff8d0"}
# 墓にそなえた お守り（遠くから見る大きさ）
CHARM_SET = """
...KrK...
..KrKrK..
.KKKKKKK.
KwwwwwwwK
KwoofoosK
KwofyfosK
KwoffoosK
KsssssssK
.KKKKKKK.
""".split()
CHARM_CUT = [9, 9, 9, 9, 9, 10, 9, 8, 7, 8, 9, 10, 9, 8, 7, 8, 9, 9, 9]  # 行ごとの、割れ目の x


def charm_half(right):
    im = dots(CHARM, CHARM_COLORS)
    for y, cut in enumerate(CHARM_CUT):
        for x in range(im.width):
            if (x >= cut) != right:
                im.putpixel((x, y), (0, 0, 0, 0))
    return tiles.outline_pad(im.crop(im.getbbox()))


def main():
    os.makedirs(OUT, exist_ok=True)
    for name, im in tiles.all_tiles().items():
        im.save(os.path.join(OUT, "tile_%s.png" % name))
    for name in people.PEOPLE:
        people.sheet(name).save(os.path.join(OUT, "who_%s.png" % name))
    dots(PLATE, PLATE_COLORS).save(os.path.join(OUT, "big_plate_f.png"))
    dots(CLOAK, CLOAK_COLORS).save(os.path.join(OUT, "big_cloak_f.png"))
    chain = dots(CHAIN, CHAIN_COLORS)
    chain.save(os.path.join(OUT, "big_chain_f.png"))
    chain.rotate(90, expand=True).save(os.path.join(OUT, "big_chain_s.png"))
    dots(CHARM, CHARM_COLORS).save(os.path.join(OUT, "big_charm_whole_f.png"))
    dots(CHARM_SET, CHARM_COLORS).save(os.path.join(OUT, "big_charm_set_f.png"))
    charm_half(False).save(os.path.join(OUT, "big_charm_f.png"))
    charm_half(True).save(os.path.join(OUT, "big_charm_b_f.png"))
    for name, im in tiles.sky().items():
        im.save(os.path.join(OUT, "sky_%s.png" % name))
    if len(sys.argv) > 1:
        feet = json.load(open(os.path.join(sys.argv[1], "feet.json")))
        json.dump({n: round(feet[s] / 2) for n, s in BIG.items() if s in feet}, open(os.path.join(OUT, "feet.json"), "w"), indent=0)
        for name, src in BIG.items():
            small(os.path.join(sys.argv[1], src + ".png"), src.split("-")[0] in DRAWN).save(os.path.join(OUT, "big_%s.png" % name))


if __name__ == "__main__":
    main()
