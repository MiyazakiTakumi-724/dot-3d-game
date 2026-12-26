#!/usr/bin/env python3
"""2D の場面のドット絵を art/flat/ に書き出す。人は people.py、地面・木・家は tiles.py。
使い方：python3 tools/flat_art/gen.py ［大きな魔物の元の絵がある所］
大きな魔物・灯り・石は、ゲームの模型を正面と横から写した絵（tools/flat_art/dump.gd）を半分に縮めて作る。"""
import os
import sys
from PIL import Image

import people
import tiles

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "art", "flat")


def small(path, n=12):
    """1/2 に縮め、色を n 色に減らし、暗いふちを付ける"""
    im = Image.open(path).convert("RGBA")
    im = im.crop(im.getbbox())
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
    flat = out.convert("RGB").quantize(n, method=Image.Quantize.MEDIANCUT, dither=0).convert("RGB")
    flat = flat.point(lambda v: max(0, min(255, int((v - 128) * 1.18 + 132))))
    out = Image.new("RGBA", (w, h))
    out.paste(flat, (0, 0), mask)
    return tiles.outline_pad(out)


BIG = {"wolf_s": "wolf-stand-s", "wolf_f": "wolf-stand-f", "wolf_b": "wolf-stand-b", "lantern_f": "lantern-stand-f", "lantern_off_f": "lantern_off-stand-f", "boulder_f": "boulder-stand-f"}
for who in ("king", "giant", "snake", "magma", "roland", "knight"):
    for side in "fsb":
        BIG["%s_%s" % (who, side)] = "%s-stand-%s" % (who, side)
    BIG[who + "_r"] = who + "-raise-f"
    BIG[who + "_rb"] = who + "-raise-b"
for thing in ("irongate", "door", "lamp", "lamp_off", "grave", "monument", "bundle", "wrap", "flowers", "helmet", "backgate", "backgate_open", "firewood"):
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


def plate():
    im = Image.new("RGBA", (len(PLATE[0]), len(PLATE)))
    for y, row in enumerate(PLATE):
        for x, c in enumerate(row):
            if c != ".":
                im.putpixel((x, y), tuple(int(PLATE_COLORS[c][i:i + 2], 16) for i in (0, 2, 4)) + (255,))
    return im


def main():
    os.makedirs(OUT, exist_ok=True)
    for name, im in tiles.all_tiles().items():
        im.save(os.path.join(OUT, "tile_%s.png" % name))
    for name in people.PEOPLE:
        people.sheet(name).save(os.path.join(OUT, "who_%s.png" % name))
    plate().save(os.path.join(OUT, "big_plate_f.png"))
    if len(sys.argv) > 1:
        for name, src in BIG.items():
            small(os.path.join(sys.argv[1], src + ".png")).save(os.path.join(OUT, "big_%s.png" % name))


if __name__ == "__main__":
    main()
