#!/usr/bin/env python3
"""2D の場面のドット絵を art/flat/ に書き出す。人は people.py、地面・木・家は tiles.py。
使い方：python3 tools/flat_art/gen.py ［大きな魔物の元の絵がある所］
大きな魔物とつつみは、ゲームの模型を正面と横から写した絵（tools/flat_art/dump.gd）を半分に縮めて作る。"""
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


BIG = {"wrap_f": "wrap-stand-f"}
DRAWN = ("giant", "roland")  # 向きごとの絵がある物
for who in DRAWN:
    for side in "fsb":
        BIG["%s_%s" % (who, side)] = "%s-stand-%s" % (who, side)
    BIG[who + "_r"] = who + "-raise-f"
    BIG[who + "_rb"] = who + "-raise-b"


def main():
    os.makedirs(OUT, exist_ok=True)
    for name, im in tiles.all_tiles().items():
        im.save(os.path.join(OUT, "tile_%s.png" % name))
    for name in people.PEOPLE:
        people.sheet(name).save(os.path.join(OUT, "who_%s.png" % name))
    if len(sys.argv) > 1:
        feet = json.load(open(os.path.join(sys.argv[1], "feet.json")))
        json.dump({n: round(feet[s] / 2) for n, s in BIG.items() if s in feet}, open(os.path.join(OUT, "feet.json"), "w"), indent=0)
        for name, src in BIG.items():
            small(os.path.join(sys.argv[1], src + ".png"), src.split("-")[0] in DRAWN).save(os.path.join(OUT, "big_%s.png" % name))


if __name__ == "__main__":
    main()
