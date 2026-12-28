import numpy as np
from PIL import Image
def tile(s):
    return s.rgb if hasattr(s, "rgb") else s
def sheet(rows, path, zoom=5, bg=(84, 142, 66), pad=0):
    h = sum(max(tile(s).shape[0] for s in r) + pad for r in rows)
    w = max(sum(tile(s).shape[1] + pad for s in r) for r in rows)
    im = Image.new("RGB", (w, h), bg)
    y = 0
    for r in rows:
        x = 0
        for s in r:
            t = Image.fromarray(tile(s), "RGBA")
            im.paste(t, (x, y), t)
            x += t.width + pad
        y += max(tile(s).shape[0] for s in r) + pad
    im.resize((w * zoom, h * zoom), 0).save(path)
    print(path, im.size)
