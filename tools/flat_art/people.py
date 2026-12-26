"""2D の場面の人（16×20 のドット絵、下・上・左の3方向 × 足ぶみ2コマ ＋ 手を上げる）。文字1つが点1つ。
o ふち　h 髪　H 髪の光　j 髪の影　s はだ　S はだの影　e 目　w 白目　c 服　C 服の光　d 服の影　t かざり　b くつ　a 前かけ　. すける"""
from PIL import Image

HEAD_F = [
    ".....oooooo.....",
    "...oohHHHhhoo...",
    "..ohhHHHHhhhho..",
    "..ohHHHhhhhhho..",
    ".ohhhhhhhhhhhho.",
    ".ohhhjhhhhjhhho.",
    ".ohhjsjhhjsjhho.",
    ".ohjsessssesjho.",
    ".ohjsessssesjho.",
    "..ojsssssssSjo..",
    "...ooSssssSoo...",
]
HEAD_B = [
    ".....oooooo.....",
    "...oohHHHhhoo...",
    "..ohhHHHHhhhho..",
    "..ohHHHhhhhhho..",
    ".ohhHhhhhhhhhho.",
    ".ohhhhhhhhhhhho.",
    ".ohhhhhhhhhhjho.",
    ".ohhhhhhhhhjjho.",
    ".ojhhjhhhjhjjjo.",
    "..ojjhjjjjjjjo..",
    "...oojjjjjjoo...",
]
HEAD_S = [  # 左向き
    "....oooooo......",
    "..oohHHHhhoo....",
    ".ohhHHHhhhhho...",
    ".ohHHHhhhhhhho..",
    ".ohhhhhhhhhhho..",
    ".ojhhhhhhhhhho..",
    ".ojsjhhhhhhhho..",
    ".osesjjhhjhhho..",
    ".osesssjSjhhjo..",
    "..osssssSjjjo...",
    "...osssSSooo....",
]
BODY_F = [[
    "...octttttco....",
    "..occCccccddo...",
    ".osocCccccdoso..",
    ".osocccccddoso..",
    "..ootttttttoo...",
    "...occccccdo....",
    "...occoodddo....",
    "...obbo.obbo....",
    "...obbo..oo.....",
], None]
BODY_F[0] = [
    "....octtttco....",
    "...occCccccdo...",
    "..occcCcccccdo..",
    ".ososcccccdosso.",
    ".osottttttttoo..",
    "..oocccccccdo...",
    "...occcoodddo...",
    "...obbo.oddo....",
    "...oooo..oo.....",
]
BODY_B = [
    "....occcccco....",
    "...occCccccdo...",
    "..occcCcccccdo..",
    ".ososcccccdosso.",
    ".osottttttttoo..",
    "..oocccccccdo...",
    "...occcoodddo...",
    "...obbo.oddo....",
    "...oooo..oo.....",
]
BODY_S = [[
    "....octtcdo.....",
    "...occCccddo....",
    "...occssocdo....",
    "...occssocdo....",
    "...ottttttto....",
    "...occcccddo....",
    "...occcoddo.....",
    "...obbo.oo......",
    "...oooo.........",
], [
    "....octtcdo.....",
    "...occCccddo....",
    "...ocssccddo....",
    "...osscccddo....",
    "...oottttttо....",
    "...occcccddo....",
    "....occdddo.....",
    "...obboobbo.....",
    "...oooooooo.....",
]]
RAISE_F = [
    "...occttttcdo...",
    "...occCccccdo...",
    "...occCcccddo...",
    "...occccccddo...",
    "...ottttttttо...",
    "...occccccddo...",
    "...occcoodddo...",
    "...obbo.obbo....",
    "...oooo.oooo....",
]
ARMS_UP = [
    ".oo..........oo.",
    "osso........osso",
    "osso........osso",
    "occo........ocdo",
    "occco......occdo",
    ".occco....occdo.",
    "..occcccccccdo..",
]
COVER = [  # 両手で目をかくす（かくれんぼの合図）
    "....ooo..ooo....",
    "...osssoossso...",
    "...osSsoosSso...",
    "...ooooooooooo..",
    "..occo....ocdo..",
]
SKIRT_F = [
    "....octaatco....",
    "...occaaaacdo...",
    "..occcaaaaccdo..",
    ".osoccaaaacdoso.",
    ".osotttttttdoo..",
    "..occcaaaaccdo..",
    ".occccaaaacccdo.",
    ".occCcaaaaccddo.",
    "..ooooobbooooo..",
]
SKIRT_B = [
    "....occcccco....",
    "...occCccccdo...",
    "..occcCcccccdo..",
    ".osoccccccdosso.",
    ".osottttttttoo..",
    "..occcccccccdo..",
    ".occccccccccddo.",
    ".occCccccccdddo.",
    "..ooooobbooooo..",
]
SKIRT_S = [
    "....occtcdo.....",
    "...occCccddo....",
    "...occssocdo....",
    "...occssocdo....",
    "...ottttttto....",
    "..oaccccccddo...",
    "..oaacccccddo...",
    ".oaacCccccdddo..",
    "..oobbooooooo...",
]


def fix(rows):
    rows = [r.replace("о", "o") for r in rows]
    for r in rows:
        assert len(r) == 16, (len(r), r)
    return rows


def mirror(rows):
    return [r[::-1] for r in rows]


def put(base, rows, y, over=True):
    for i, r in enumerate(rows):
        for x, ch in enumerate(r):
            if ch != "." and (over or base[y + i][x] == "."):
                base[y + i][x] = ch


def canvas():
    return [["."] * 16 for _ in range(20)]


LONG_B = ["..ohhhhhhhhhho..", "..ohhhhhhhhjho..", "..ohhjhhhjhjho..", "..ojhjhhhjhjjo..", "...ojjojjojjo..."]
LONG_F = [".ohho......ohjo.", ".ohho......ohjo.", ".ojho......ojjo.", "..oo........oo.."]
LONG_S = ["......ohhhhhho..", "......ohhhhjho..", ".......ohhhjo...", ".......ojjjo....", "........ooo....."]
TAIL_F = ["oo............oo", "oho..........oho", "ojo..........ojo", ".o............o."]
TAIL_S = ["............ooo.", "...........ohhho", "............ojjo", ".............oo."]
BEARD_F = ["...owwwwwwwwo...", "....owwwwwwo....", ".....owwwwo.....", "......oooo......"]
BEARD_S = [".owwwwo.........", "..owwwo.........", "...owo..........", "....o..........."]
HAT_F = ["......tttt......", "....ttttttTT....", "...tttttttTTT...", "oooooooooooooooo", "otttttttttttTTTo", "oooooooooooooooo"]


def person(o, facing, frame):
    """facing: f 下 b 上 s 左 r 手を上げる c 両手で目をかくす"""
    g = canvas()
    skirt, kid = o.get("skirt"), o.get("kid")
    hy = 3 if kid else 0
    by = 11
    cover = facing == "c"
    if cover:
        facing = "r"
    if facing == "f" or facing == "r":
        body = RAISE_F if facing == "r" else (SKIRT_F if skirt else BODY_F[0])
        if facing == "r" and skirt:
            body = RAISE_F[:4] + SKIRT_F[4:]
        head = HEAD_F
    elif facing == "b":
        body = SKIRT_B if skirt else BODY_B
        head = HEAD_B
    else:
        body = SKIRT_S if skirt else BODY_S[frame]
        head = HEAD_S
    body, head = fix(body), fix(head)
    if kid:  # 子ども：胴をちぢめる
        body = body[:2] + body[4:6] + body[7:]
        by = 14
    if frame == 1 and facing in "fb":
        body = mirror(body)
    put(g, body, by)
    if facing == "r" and not cover:
        put(g, fix(ARMS_UP), by - 5 + (1 if kid else 0))
    if o.get("long") and facing in "fr":
        put(g, fix(LONG_F)[: (3 if kid else 4)], hy + 9, over=False)
    if o.get("tail") and facing in "fbr":
        put(g, fix(TAIL_F), hy + 5, over=False)
    if o.get("tail") and facing == "s":
        put(g, fix(TAIL_S), hy + 5, over=False)
    put(g, head, hy)
    if o.get("long") and facing == "b":
        put(g, fix(LONG_B), hy + 8)
    if o.get("long") and facing == "s":
        put(g, fix(LONG_S), hy + 8)
    if o.get("beard") and facing in "fr":
        put(g, fix(BEARD_F), hy + 9)
    if o.get("beard") and facing == "s":
        put(g, fix(BEARD_S), hy + 9)
    if o.get("cape"):
        cape(g, facing, by)
    if o.get("bald"):
        for y in range(hy, hy + 6):
            for x in range(16):
                if g[y][x] in "hHj" and y < hy + 5:
                    g[y][x] = {"h": "s", "H": "s", "j": "S"}[g[y][x]]
    if cover:
        put(g, fix(COVER), hy + 6)
    if o.get("hat"):
        put(g, [r.replace("t", "k").replace("T", "K") for r in fix(HAT_F)], hy)
    return g


def cape(g, facing, top):
    """背中のマント：前からは体の両わき、横からは背中側、うしろからは体じゅうに見える"""
    to = {"c": "m", "C": "M", "d": "n", "t": "m", "a": "m"}
    for y in range(top + 1, 19):
        xs = [x for x in range(16) if g[y][x] not in ".bo" and g[y][x] in to]
        if not xs:
            continue
        for x in xs:
            if facing == "b" or (facing == "s" and x >= 9) or (facing in "fr" and x in (min(xs), max(xs)) and y > top + 1):
                g[y][x] = to[g[y][x]]


def rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def mul(c, k):
    return tuple(max(0, min(255, int(v * k))) for v in c)


BASE = {"o": "#1c1420", "s": "#f8c890", "S": "#d09060", "e": "#201828", "w": "#f0f0f0", "b": "#6a4028"}
PEOPLE = {
    "kid": {"hair": "#f0c040", "cloth": "#3868e0", "trim": "#f8d868", "kid": True},
    "hero": {"hair": "#f0c040", "cloth": "#3868e0", "trim": "#f8d868"},
    "lina": {"hair": "#d89838", "cloth": "#f0e8f8", "trim": "#e0a040", "apron": "#e07898", "skirt": True, "long": True},
    "dan": {"hair": "#6a4028", "cloth": "#a06838", "trim": "#e8c070"},
    "child": {"hair": "#784828", "cloth": "#f07840", "trim": "#f8e8b0", "apron": "#f8e8b0", "skirt": True, "kid": True, "tail": True},
    "mina": {"hair": "#784828", "cloth": "#f07840", "trim": "#f8e8b0", "apron": "#f8e8b0", "skirt": True, "tail": True},
    "granny": {"hair": "#d8d8e0", "cloth": "#8868a8", "trim": "#e0d0f0", "apron": "#c8b8e0", "skirt": True},
    "elder": {"hair": "#e0e0e8", "cloth": "#7858b0", "trim": "#e0c860", "beard": True, "bald": True},
    "smith": {"hair": "#403030", "cloth": "#a83830", "trim": "#c8a070"},
    "traveler": {"hair": "#604028", "cloth": "#488858", "trim": "#d8c080", "hat": "#d8b868"},
    "garde": {"hair": "#94602c", "cloth": "#5880d0", "trim": "#f8d050", "cape": "#c83c3c"},
    "hunter": {"hair": "#7a3e26", "cloth": "#68a050", "trim": "#e0b860", "cape": "#2f6840"},
    "miner": {"hair": "#3a2a22", "cloth": "#8a7a58", "trim": "#d8a850", "hat": "#c08a34"},
    "foreman": {"hair": "#8a8078", "cloth": "#8a4c38", "trim": "#e0b050", "beard": True},
    "young": {"hair": "#7a4a34", "cloth": "#c08868", "trim": "#e8d0a0", "apron": "#e8dcc0", "skirt": True, "long": True},
    "gr_kid": {"hair": "#604028", "cloth": "#60a058", "trim": "#e0c880", "kid": True},
    "king_kid": {"hair": "#e0b060", "cloth": "#f0ead8", "trim": "#f2c14e", "kid": True, "cape": "#a83446"},
    "dan_kid": {"hair": "#6a4028", "cloth": "#907858", "trim": "#5a4838", "kid": True},
    "baker": {"hair": "#6a4028", "cloth": "#e6d2ac", "trim": "#b8743c", "apron": "#fbf8f0", "hat": "#f6f2ea", "beard": True},
    "lina_kid": {"hair": "#d89838", "cloth": "#f0e8f8", "trim": "#e0a040", "skirt": True, "kid": True, "tail": True},
    "mt_kid": {"hair": "#5a3828", "cloth": "#5878b0", "trim": "#e0c078", "kid": True},
}


def palette(o):
    p = {k: rgb(v) for k, v in BASE.items()}
    h, c, t = rgb(o["hair"]), rgb(o["cloth"]), rgb(o["trim"])
    a = rgb(o.get("apron", o["cloth"]))
    p.update({"h": h, "H": mul(h, 1.28), "j": mul(h, .66), "c": c, "C": mul(c, 1.25), "d": mul(c, .68), "t": t, "a": a})
    if "cape" in o:
        m = rgb(o["cape"])
        p.update({"m": m, "M": mul(m, 1.2), "n": mul(m, .7)})
    if "hat" in o:
        p.update({"k": rgb(o["hat"]), "K": mul(rgb(o["hat"]), .75)})
    return p


ORDER = [("f", 0), ("f", 1), ("b", 0), ("b", 1), ("s", 0), ("s", 1), ("r", 0), ("r", 1), ("c", 0)]


def sheet(name):
    """1人ぶん：横に ORDER の順、1コマ 16×20"""
    o = PEOPLE[name]
    p = palette(o)
    im = Image.new("RGBA", (16 * len(ORDER), 20), (0, 0, 0, 0))
    for i, (f, n) in enumerate(ORDER):
        g = person(o, f, n)
        for y in range(20):
            for x in range(16):
                if g[y][x] != ".":
                    im.putpixel((i * 16 + x, y), p[g[y][x]] + (255,))
    return im
