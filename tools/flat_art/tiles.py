"""2D の場面の、マスの絵（真上から見た 16×16 のドット絵）と、木・岩・家・灯り。色はどれも少なめに決め、にじませない。"""
import math
import random
from PIL import Image, ImageDraw

OUT = (28, 20, 32)


def rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def mix(a, b, k):
    return tuple(int(round(a[i] + (b[i] - a[i]) * k)) for i in range(3))


def new(w=16, h=16, c=None):
    return Image.new("RGBA", (w, h), (c + (255,)) if c else (0, 0, 0, 0))


def dot(im, x, y, c):
    if 0 <= x < im.width and 0 <= y < im.height:
        im.putpixel((x, y), c + (255,))


def ground(base, light, dark, seed, n, kind="tuft"):
    im = new(c=base)
    r = random.Random(seed)
    spots = []
    for _ in range(n * 6):
        x, y = r.randint(1, 13), r.randint(2, 14)
        if all(abs(x - a) + abs(y - b) > 5 for a, b in spots):
            spots.append((x, y))
        if len(spots) >= n:
            break
    for x, y in spots:
        if kind == "tuft":  # 小さな草：Vの字
            for dx, dy, c in ((0, 0, dark), (-1, -1, light), (1, -1, light), (2, 0, dark), (-1, 0, dark)):
                dot(im, x + dx, y + dy, c)
        elif kind == "snow":
            for dx in range(3):
                dot(im, x + dx, y, dark)
            dot(im, x + 1, y - 1, light)
        else:
            dot(im, x, y, dark)
            dot(im, x + 1, y, dark)
            dot(im, x, y - 1, light)
    return im


def flower(g):
    im = g.copy()
    for x, y, c in ((3, 4, "#f8f0f0"), (10, 3, "#f87890"), (6, 11, "#f8d840"), (12, 10, "#f8f0f0")):
        c = rgb(c)
        for dx, dy in ((0, -1), (0, 1), (-1, 0), (1, 0)):
            dot(im, x + dx, y + dy, c)
        dot(im, x, y, rgb("#e09020"))
        dot(im, x, y + 2, rgb("#286828"))
    return im


def paving(base, light, dark):
    """石畳：大きさの違う石を組む"""
    im = new(c=dark)
    d = ImageDraw.Draw(im)
    for x, y, w, h in ((0, 0, 7, 6), (8, 0, 7, 4), (8, 5, 3, 5), (12, 5, 3, 5), (0, 7, 4, 8), (5, 7, 2, 3), (5, 11, 6, 4), (12, 11, 3, 4)):
        d.rectangle([x, y, x + w - 1, y + h - 1], fill=base)
        d.line([(x, y), (x + w - 2, y)], fill=light)
        d.line([(x, y), (x, y + h - 2)], fill=light)
    return im


def face(base, light, dark, seed):
    """崖の横の面（16×16。下へくり返す）：たてに割れた岩"""
    im = new(c=base)
    r = random.Random(seed)
    d = ImageDraw.Draw(im)
    for x0, w in ((0, 5), (5, 6), (11, 5)):
        o = r.randint(0, 7)
        for k in range(2):
            y = (o + k * 8) % 16
            d.line([(x0, y), (x0 + w - 1, y)], fill=dark)
            d.line([(x0 + 1, (y + 1) % 16), (x0 + w - 2, (y + 1) % 16)], fill=light)
        d.line([(x0 + w - 1, 0), (x0 + w - 1, 15)], fill=dark)
        d.line([(x0, 0), (x0, 15)], fill=light)
    return im


def ball(im, cx, cy, r, cols, seed=0):
    """葉のかたまり：4色で、左上が明るい。ふちはぎざぎざ"""
    rr = random.Random(seed)
    for y in range(int(cy - r - 1), int(cy + r + 2)):
        for x in range(int(cx - r - 1), int(cx + r + 2)):
            dx, dy = x - cx, y - cy
            q = math.hypot(dx, dy)
            if q > r + .35 * math.sin(math.atan2(dy, dx) * 9):
                continue
            k = (-dx * .6 - dy * .8) / r + rr.uniform(-.28, .28)
            dot(im, x, y, cols[0] if k > .52 else cols[1] if k > -.05 else cols[2] if k > -.6 else cols[3])


def outline(im):
    out = new(im.width, im.height)
    a = im.split()[3]
    for y in range(im.height):
        for x in range(im.width):
            if a.getpixel((x, y)) > 0:
                out.putpixel((x, y), im.getpixel((x, y)))
            elif any(0 <= x + i < im.width and 0 <= y + j < im.height and a.getpixel((x + i, y + j)) > 0 for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                out.putpixel((x, y), OUT + (255,))
    return out


def tree(cols, trunk):
    im = new(18, 24)
    d = ImageDraw.Draw(im)
    d.rectangle([7, 16, 10, 22], fill=trunk[0])
    d.line([(7, 16), (7, 22)], fill=trunk[1])
    ball(im, 8.5, 9, 7.4, cols, 2)
    for x, y in ((5, 5), (10, 4), (4, 9), (8, 8)):
        dot(im, x, y, cols[0])
        dot(im, x + 1, y, cols[0])
    return outline(im)


def pine(cols, trunk, snow=None):
    im = new(18, 28)
    d = ImageDraw.Draw(im)
    d.rectangle([7, 22, 10, 26], fill=trunk[0])
    for top, half, h in ((13, 7, 10), (7, 6, 9), (1, 4, 9)):
        for i in range(h):
            w = max(1, round(half * (i + 1) / h))
            y = top + i
            for x in range(9 - w, 9 + w):
                k = x - (9 - w)
                c = cols[1] if k < w * .8 else cols[2]
                if i == h - 1 or x == 9 + w - 1:
                    c = cols[3]
                elif k < 2 and i > 1:
                    c = cols[0]
                if snow and i < h * .45:
                    c = snow[0] if k < w else snow[1]
                dot(im, x, y, c)
    return outline(im)


def rock(cols):
    im = new(18, 18)
    d = ImageDraw.Draw(im)
    d.polygon([(2, 15), (1, 10), (4, 4), (9, 2), (14, 5), (16, 11), (15, 15)], fill=cols[1])
    d.polygon([(4, 5), (9, 2), (11, 6), (6, 9), (3, 9)], fill=cols[0])
    d.polygon([(11, 6), (14, 5), (16, 11), (15, 15), (10, 15), (12, 10)], fill=cols[2])
    d.line([(6, 9), (8, 15)], fill=cols[2])
    return outline(im)


def house(cols_n, rows_n, c, hut=False):
    """1軒の家。横 cols_n マス・奥行き rows_n マス。南の1マスが壁、上は全部、屋根（かわら）"""
    w, h = cols_n * 16, rows_n * 16 + 28
    im = new(w + 4, h)
    d = ImageDraw.Draw(im)
    wall, wall_d, beam, roof, roof_l, roof_d, win, door = [rgb(x) for x in c]
    ox, wy = 2, h - 18
    d.rectangle([ox + 1, wy, ox + w - 2, h - 1], fill=wall)
    if hut:
        for y in range(wy, h, 4):
            d.line([(ox + 1, y + 3), (ox + w - 2, y + 3)], fill=wall_d)
    d.rectangle([ox + 1, wy, ox + w - 2, wy + 2], fill=wall_d)
    for x in range(cols_n + 1):
        px = min(ox + w - 3, max(ox + 1, ox + x * 16 - 1))
        d.rectangle([px, wy, px + 1, h - 1], fill=beam)
    d.rectangle([ox + 1, h - 2, ox + w - 2, h - 1], fill=beam)
    mid = ox + w // 2
    d.rectangle([mid - 6, h - 15, mid + 5, h - 1], fill=OUT)
    d.rectangle([mid - 5, h - 14, mid + 4, h - 1], fill=door)
    for x in (mid - 2, mid + 1):
        d.line([(x, h - 14), (x, h - 1)], fill=beam)
    dot(im, mid + 3, h - 7, win)
    for cx in range(cols_n):
        x = ox + cx * 16 + 8
        if abs(x - mid) < 12:
            continue
        d.rectangle([x - 5, h - 14, x + 4, h - 5], fill=beam)
        d.rectangle([x - 4, h - 13, x + 3, h - 6], fill=win)
        d.line([(x - 4, h - 10), (x + 3, h - 10)], fill=beam)
        d.line([(x - 1, h - 13), (x - 1, h - 6)], fill=beam)
    # 屋根：棟（むね）をはさんで、おくの面は暗く、手前の面は明るい
    ridge = int(wy * .34)
    for y in range(0, wy + 1):
        back = y < ridge
        row, sub = divmod(y - ridge, 5)
        for x in range(0, w + 4):
            f = (x + (row % 2) * 3) % 6
            col = roof
            if sub == 4 or (f == 5 and sub > 0):
                col = mix(roof, roof_d, .55)
            elif sub == 0:
                col = mix(roof, roof_l, .7)
            if back:
                col = mix(col, roof_d, .5)
            if ridge - 2 <= y <= ridge:
                col = roof_l if y < ridge else roof_d
            if hut and not (ridge < y and y > ridge + 9 + 3 * math.sin(x * .7)):
                col = (176, 200, 232) if back or y > ridge + 7 + 3 * math.sin(x * .7) else (240, 248, 255)
            dot(im, x, y, col)
    d.rectangle([0, 0, w + 3, wy], outline=OUT)
    d.line([(1, wy - 1), (w + 2, wy - 1)], fill=roof_d)
    for x in (0, w + 3):
        dot(im, x, 0, OUT)
    d.line([(ox, wy + 1), (ox, h - 1)], fill=OUT)
    d.line([(ox + w - 1, wy + 1), (ox + w - 1, h - 1)], fill=OUT)
    # えんとつ
    x = int(w * .74)
    d.rectangle([x, 4, x + 7, 17], fill=OUT)
    d.rectangle([x + 1, 5, x + 6, 16], fill=rgb("#a09898"))
    d.rectangle([x + 1, 5, x + 2, 16], fill=rgb("#c8c0c0"))
    d.rectangle([x + 2, 6, x + 5, 9], fill=rgb("#403840"))
    return im


def seamless(draw):
    """となりのマスともつながる 16×16（大きく描いて、真ん中を切りぬく）"""
    big = new(64, 64)
    draw(big)
    return big.crop((16, 16, 32, 32))


def forest(cols):
    """島の外をうめる、こんもりした森"""
    def paint(im):
        ImageDraw.Draw(im).rectangle([0, 0, 63, 63], fill=cols[3])
        for row in range(9):
            for i in range(5):
                cx, cy = i * 16 + (row % 2) * 8, row * 8
                ImageDraw.Draw(im).ellipse([cx - 9, cy - 9, cx + 8, cy + 8], fill=cols[3])
                ball(im, cx, cy, 7.2, cols, 4 + row % 2)
    return seamless(paint)


def crags(cols, snow):
    """島の外をうめる岩山"""
    def paint(im):
        ImageDraw.Draw(im).rectangle([0, 0, 63, 63], fill=cols[2])
        for row in range(9):
            for i in range(5):
                cx, top = i * 16 + (row % 2) * 8, row * 8 - 8
                for k in range(16):
                    w = 1 + int(k * .6)
                    j = (k * 7 + row % 2 * 3) % 3 - 1
                    for x in range(cx - w, cx + w + 1):
                        c = cols[0] if x < cx + j else cols[1]
                        if k < 5 + (x + k) % 2:
                            c = snow[0] if x <= cx + j else snow[1]
                        if x in (cx - w, cx + w):
                            c = cols[3]
                        dot(im, x, top + k, c)
    return seamless(paint)


def flame(frame):
    rows = [["......r.........", ".....rr....r....", ".....ryr..rr....", "....rryr..ryr...", "...rryyrrrryr...", "...ryyyyryyyr...", "..rryyyyyyyyrr..", "..ryyywyyyyyyr..",
             "..ryywwwyywyyr..", "..ryywwwwwwyyr..", "..rryywwwwwyrr..", "...rryyyyyyrr...", "....rrrrrrrr...."],
            [".........r......", "....r...rr......", "....rr..ryr.....", "...ryr.rryr.....", "...ryrrryyrr....", "...ryyyyryyyr...", "..rryyyyyyyyrr..", "..ryyyyyywyyyr..",
             "..ryywyywwwyyr..", "..ryywwwwwwyyr..", "..rrywwwwwyyrr..", "...rryyyyyyrr...", "....rrrrrrrr...."]][frame]
    im = new(16, 13)
    for y, r in enumerate(rows):
        for x, ch in enumerate(r):
            if ch != ".":
                dot(im, x, y, {"r": rgb("#e04820"), "y": rgb("#f8a830"), "w": rgb("#fff0a0")}[ch])
    return outline_pad(im)


def cracks(base, light, dark, glow, seed, n):
    """冷えた黒い土に、赤い割れ目"""
    im = ground(base, light, dark, seed, 3, "dot")
    r = random.Random(seed)
    for _ in range(n):
        x, y = r.randint(2, 11), r.randint(3, 12)
        for _ in range(r.randint(3, 5)):
            dot(im, x, y, glow)
            x += 1
            y += r.choice((-1, 0, 1))
    return im


def slabs(base, light, dark, seed):
    """城の石の床：大きな四角い石"""
    im = new(c=base)
    for i in range(16):
        dot(im, i, 15, dark)
        dot(im, 15, i, dark)
        dot(im, i, 0, light)
        dot(im, 0, i, light)
    r = random.Random(seed)
    for _ in range(3):
        x, y = r.randint(3, 12), r.randint(3, 12)
        dot(im, x, y, dark)
        dot(im, x + 1, y, dark)
    return im


def lava(frame):
    im = new(c=rgb("#e05020"))
    r = random.Random(3)
    for i in range(7):
        x, y = r.randint(0, 13), (r.randint(0, 15) + frame * 2) % 16
        for k in range(r.randint(2, 4)):
            dot(im, (x + k) % 16, y, rgb("#f8a830") if i % 2 else rgb("#fff0a0"))
        dot(im, x, (y + 1) % 16, rgb("#a83020"))
    return im


def rubble(cols, back):
    """島の外をうめる、ごろごろした岩の山"""
    def paint(im):
        ImageDraw.Draw(im).rectangle([0, 0, 63, 63], fill=back)
        for row in range(9):
            for i in range(5):
                cx, cy = i * 16 + (row % 2) * 8, row * 8
                ImageDraw.Draw(im).ellipse([cx - 9, cy - 7, cx + 8, cy + 8], fill=back)
                ball(im, cx, cy, 6.6, cols, 9 + row % 2)
    return seamless(paint)


def wall(cols):
    """城の壁：つみ石、上に明るいふち"""
    im = new(16, 28, cols[1])
    d = ImageDraw.Draw(im)
    d.rectangle([0, 0, 15, 5], fill=cols[0])
    for row, y in enumerate(range(6, 28, 6)):
        d.line([0, y, 15, y], fill=cols[2])
        for x in ((4, 12) if row % 2 else (8,)):
            d.line([x, y, x, y + 5], fill=cols[2])
    d.line([0, 27, 15, 27], fill=cols[3])
    d.line([0, 0, 15, 0], fill=cols[3])
    d.line([0, 5, 15, 5], fill=cols[2])
    return im


def column(cols):
    im = new(16, 32)
    d = ImageDraw.Draw(im)
    d.rectangle([4, 4, 11, 27], fill=cols[1])
    d.rectangle([4, 4, 6, 27], fill=cols[0])
    d.rectangle([10, 4, 11, 27], fill=cols[2])
    d.rectangle([2, 1, 13, 4], fill=cols[0])
    d.rectangle([2, 27, 13, 30], fill=cols[1])
    return outline(im)


def well():
    """井戸：石を丸く積んで、上に小さな屋根"""
    im = new(20, 26)
    d = ImageDraw.Draw(im)
    st = [rgb(c) for c in ("#d0ccc8", "#9c98a0", "#686474")]
    wood, wood_d = rgb("#a87048"), rgb("#6c4430")
    d.ellipse([2, 12, 17, 18], fill=st[0])
    d.ellipse([4, 13, 15, 17], fill=rgb("#203858"))
    d.line([(6, 16), (10, 16)], fill=rgb("#6098d0"))
    for y in range(16, 24):
        w = 8 if y < 22 else 7
        for x in range(10 - w, 10 + w):
            if y > 17 or x < 4 or x > 15:
                dot(im, x, y, st[2] if (y - 16) % 4 == 3 or (x + (y - 16) // 4 * 3) % 6 == 0 else st[1 if x > 6 else 0])
    d.line([(3, 6), (3, 15)], fill=wood_d)
    d.line([(16, 6), (16, 15)], fill=wood_d)
    d.polygon([(0, 7), (4, 1), (15, 1), (19, 7)], fill=wood)
    d.line([(1, 6), (18, 6)], fill=wood_d)
    d.line([(5, 3), (15, 3)], fill=rgb("#c89068"))
    return outline(im)


def crop(base, dark):
    """畑：うねの土に、麦の列"""
    im = new(c=base)
    d = ImageDraw.Draw(im)
    for y in (6, 14):
        d.rectangle([0, y - 1, 15, y + 1], fill=dark)
        for x in range(1, 16, 4):
            for k, c in ((0, "#6c8c30"), (1, "#98a838"), (2, "#d8b848"), (3, "#f0d870"), (4, "#d8b848")):
                dot(im, x + (k > 2), y - k, rgb(c))
            dot(im, x - 1, y - 1, rgb("#6c8c30"))
            dot(im, x + 2, y - 2, rgb("#98a838"))
    return im


def dead_tree():
    """焼けた木：葉がなく、枝だけ"""
    im = new(18, 24)
    d = ImageDraw.Draw(im)
    a, b = rgb("#5c4844"), rgb("#806860")
    d.rectangle([8, 9, 10, 22], fill=a)
    d.line([(8, 9), (8, 22)], fill=b)
    for p, q in (((8, 11), (3, 5)), ((3, 5), (3, 2)), ((10, 9), (14, 4)), ((14, 4), (14, 1)), ((9, 9), (9, 2)), ((10, 14), (15, 11)), ((5, 7), (1, 7))):
        d.line([p, q], fill=a)
    d.line([(7, 22), (12, 22)], fill=a)
    return outline(im)


def outline_pad(im):
    big = new(im.width + 2, im.height + 2)
    big.paste(im, (1, 1))
    return outline(big)


LEAF = [rgb(c) for c in ("#a8e058", "#58b038", "#2e7c38", "#1c4c34")]
PINE = [rgb(c) for c in ("#68b878", "#2f8858", "#1f6048", "#143c38")]
TRUNK = [rgb("#7a4c30"), rgb("#a87048")]
ROCK = [rgb(c) for c in ("#d0ccc8", "#9c98a0", "#686474", "#3c3848")]
SNOW = [rgb("#f4faff"), rgb("#b4cce8")]


def all_tiles():
    g = [ground(rgb("#58ac40"), rgb("#90d858"), rgb("#3c8838"), s, n) for s, n in ((1, 3), (5, 2), (9, 4))]
    sn = [ground(rgb("#e4eefa"), rgb("#ffffff"), rgb("#b8cce8"), s, n, "snow") for s, n in ((1, 2), (5, 1), (8, 3))]
    out = {"grass0": g[0], "grass1": g[1], "grass2": g[2], "snow0": sn[0], "snow1": sn[1], "snow2": sn[2], "flower": flower(g[1]),
           "paving": paving(rgb("#c4b49c"), rgb("#e4d8c0"), rgb("#8c7c70")),
           "face_grass": face(rgb("#a87848"), rgb("#c89860"), rgb("#6c4838"), 3), "face_snow": face(rgb("#8880a0"), rgb("#b0a8c0"), rgb("#544c70"), 4),
           "out_grass": forest(LEAF), "out_snow": crags(ROCK, SNOW),
           "tree": tree(LEAF, TRUNK), "pine": pine(PINE, TRUNK), "pine_snow": pine(PINE, TRUNK, SNOW), "rock": rock(ROCK), "bush": None, "fire0": flame(0), "fire1": flame(1)}
    ash = [rgb("#4c3c44"), rgb("#6c5454"), rgb("#34282f")]
    out.update({"ash%d" % i: cracks(ash[0], ash[1], ash[2], rgb("#d85828"), 11 + i * 4, (0, 1, 2)[i]) for i in range(3)})
    out.update({"face_ash": face(rgb("#5c4448"), rgb("#7c5c58"), rgb("#34262c"), 5), "out_ash": rubble([rgb(c) for c in ("#7c6464", "#5c464a", "#3c2c34", "#241a22")], rgb("#241a22")),
                "lava0": lava(0), "lava1": lava(1)})
    grey = [rgb(c) for c in ("#c8c4d0", "#9890a4", "#686078", "#403a50")]
    out.update({"stone%d" % i: slabs(rgb("#8c869c"), rgb("#a8a2b4"), rgb("#6c667e"), 21 + i) for i in range(3)})
    out.update({"face_stone": face(rgb("#787088"), rgb("#9890a4"), rgb("#4c465c"), 6), "out_stone": rubble([rgb(c) for c in ("#5c5870", "#444058", "#302c40", "#1c1a28")], rgb("#1c1a28")),
                "wall": wall(grey), "column": column(grey), "carpet": slabs(rgb("#a03848"), rgb("#c05058"), rgb("#702838"), 25)})
    b = new(18, 14)
    ball(b, 8.5, 7, 5.8, LEAF, 5)
    out["bush"] = outline(b)
    red = ["#f0dcc0", "#c8a890", "#784830", "#d05038", "#f08858", "#883030", "#f8e078", "#a86838"]
    log = ["#a87848", "#885830", "#583828", "#906048", "#b88860", "#584038", "#f8e078", "#785030"]
    for w, h in ((4, 3), (3, 3)):
        out["house_%d_%d" % (w, h)] = house(w, h, red)
    out["hut_3_2"] = house(3, 2, log, True)
    out["hut_4_3"] = house(4, 3, log, True)
    out.update({"well": well(), "crop": crop(rgb("#98683c"), rgb("#6c4830")), "deadtree": dead_tree()})
    return out


# ---------------------------------------------------------------- 村から見上げた、夜の塔（はじまりの夜。ガルドのたいまつが 上っていく）

SKY = [rgb(c) for c in ("#10143c", "#181e50", "#222a66", "#2e3a7c")]
TOWER = [rgb(c) for c in ("#8088b8", "#5a6094", "#3c4070", "#282a50")]
WINDOWS = [(152, 101), (167, 87), (153, 73), (166, 59), (154, 46)]  # 下から（FlatMap.WINDOWS と同じ）
TOP = 32  # 塔のてっぺんの y


def sky():
    """320×180 の空と塔。目（とじた・ひらいた）は別の絵にして、FlatMap が重ねる"""
    im = new(320, 180, SKY[0])
    for y in range(180):
        for x in range(320):
            k = y / 45.0 - .4 + ((x + y * 2) % 4) * .16  # 段の間は、点で混ぜる
            dot(im, x, y, SKY[max(0, min(3, int(k)))])
    r = random.Random(12)
    for i in range(70):
        x, y = r.randint(2, 317), r.randint(2, 112)
        c = rgb("#fff8d8") if i % 5 == 0 else rgb("#98a4dc")
        dot(im, x, y, c)
        if i % 12 == 0:
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                dot(im, x + dx, y + dy, rgb("#7884c0"))
    d = ImageDraw.Draw(im)
    d.ellipse([252, 18, 276, 42], fill=rgb("#f8f0c8"))
    d.ellipse([246, 14, 269, 37], fill=SKY[0])
    # 塔：下へ行くほど太い。石の段と、らせんの窓
    for y in range(TOP, 180):
        half = 17 + (y - TOP) * .11
        a, b = int(round(160 - half)), int(round(160 + half))
        for x in range(a, b + 1):
            k = (x - a) / (b - a)
            c = TOWER[0] if k < .16 else TOWER[1] if k < .55 else TOWER[2] if k < .86 else TOWER[3]
            row = (y - TOP) // 7
            if (y - TOP) % 7 == 6 or (x + row * 5) % 11 == 0:
                c = mix(c, TOWER[3], .5)
            dot(im, x, y, c if a < x < b else OUT)
    d.rectangle([138, TOP - 4, 182, TOP + 1], fill=TOWER[1], outline=OUT)
    d.line([(139, TOP - 3), (181, TOP - 3)], fill=TOWER[0])
    for x in range(138, 180, 9):
        d.rectangle([x, TOP - 9, x + 5, TOP - 4], fill=TOWER[1], outline=OUT)
    for x, y in WINDOWS:
        d.rectangle([x - 3, y - 5, x + 3, y + 4], fill=OUT)
        d.rectangle([x - 2, y - 4, x + 2, y + 3], fill=rgb("#181430"))
    # 手前の森
    for i in range(30):
        x = i * 11 + (i * 7) % 5 - 4
        top = 122 + (i * 13) % 17
        for y in range(top, 180):
            w = 1 + (y - top) * .42 - ((y - top) % 9) * .32
            for q in range(int(x - w), int(x + w) + 1):
                dot(im, q, y, rgb("#142038") if q < x else rgb("#0c1428"))
    out = {"tower": im}
    for name, open_ in (("shut", 0.0), ("open", 1.0)):
        e = new(52, 26)
        for y in range(26):
            for x in range(52):
                dx, dy = (x - 25.5) / 25.0, (y - 12.5) / 12.0
                lid = 1.0 - dx * dx
                if lid <= 0:
                    continue
                if open_:
                    if abs(dy) < lid * .82:
                        q = math.hypot((x - 25.5) / 9.0, (y - 12.5) / 9.0)
                        c = rgb("#fff4c0") if q > 1 else rgb("#f8b030") if q > .62 else rgb("#d04828")
                        if abs(x - 25.5) < 2.2 - abs(y - 12.5) * .16:
                            c = OUT
                        dot(e, x, y, c)
                elif abs(dy - lid * .5) < .13:
                    dot(e, x, y, rgb("#6c70a8"))
        out["eye_" + name] = outline(e) if open_ else e
    return out
