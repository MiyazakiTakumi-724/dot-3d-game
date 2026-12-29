"""2D の場面の人（16×20 のドット絵、下・上・左の3方向 × 足ぶみ2コマ ＋ 手を上げる）。文字1つが点1つ。
o ふち　h 髪　H 髪の光　j 髪の影　s はだ　S はだの影　e 目　w ひげ　c 服　C 服の光　d 服の影　t かざり　b くつ　a 前かけ　r R えり巻き　k K ぼうし　. すける
色と髪型とぼうしは、立体の人（tools/dot_mock/people.py・folk.py）に合わせる（2026-12-29）。片方を変えたら、もう片方も直す。"""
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
TAIL_B = [".......oo.......", "......ohho......", ".....ohHhho.....", ".....ohhhjo.....", ".....ohhhjo.....", "......ojjo......", ".......oo......."]
TAIL_S = ["............ooo.", "...........ohHho", "...........ohhho", "............ohjo", "............ojo.", ".............o.."]
TWIN = ["oo............oo", "oHo..........oho", "ohho........ohho", "ohjo........ohjo", ".ojo........ojo.", "..o..........o.."]
TWIN_S = [".......oo.......", "......oHho......", "......ohho......", "......ohjo......", ".......ojo......", "........o......."]
BUN_B = ["......oooo......", ".....ohHhho.....", ".....ohhhjo.....", ".....ojhjjo.....", "......oooo......"]
BEARD_F = ["...owwwwwwwwo...", "....owwwwwwo....", ".....owwwwo.....", "......oooo......"]
BEARD_S = [".owwwwo.........", "..owwwo.........", "...owo..........", "....o..........."]
BERET = ["....ooooooo.....", "..ookkKkkkkoo...", ".okkKkkkkkkkko..", "okkkkkkkkkkkKKo.", "oKkkkkkkkkkKKKo.", ".oKKKKKKKKKKKo..", "..oooooooooooo.."]
CHEF = ["...ooooooooo....", "..okkkokkkkKo...", ".okkkkkkkkkkKo..", ".okkkkkkkkkKKo..", "..okkkkkkkKKo...", "..oKkkkkkkKKo...", "..ooooooooooo..."]
HELM = [".....oooooo.....", "...ookkkkkkoo...", "..okkkkkkkkKKo..", ".okkkkkkkkkkKKo.", ".okkkkkkkkkkKKo.", ".oooooooooooooo."]
CROWN = ["..k..k.kk.k..k..", "..ko.kokkok.ok..", "..kkkkkkkkkkKk..", "..KkkkkkkkkkKK.."]
BAND = [".okkkkkkkkkkKKo.", ".oKKKKKKKKKKKKo."]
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
    put(g, head, hy)
    if o.get("long") and facing == "b":
        put(g, fix(LONG_B), hy + 8)
    if o.get("long") and facing == "s":
        put(g, fix(LONG_S), hy + 8)
    if o.get("tail") and facing in "bs":
        put(g, fix(TAIL_B if facing == "b" else TAIL_S), hy + (5 if facing == "b" else 3))
    if o.get("twin"):
        put(g, fix(TWIN_S if facing == "s" else TWIN), hy + 6)
    if o.get("bun") and facing == "b":
        put(g, fix(BUN_B), hy + 1)
    if o.get("scarf"):
        scarf(g, facing, by, kid)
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
        kind = o.get("kind", "brim")
        rows, dy = {"brim": ([r.replace("t", "k").replace("T", "K") for r in HAT_F], 0), "beret": (BERET, 0), "chef": (CHEF, 0), "helm": (HELM, 0), "crown": (CROWN, -1), "band": (BAND, 4)}[kind]
        if kind == "crown" and facing == "b":
            dy += 1
        put(g, fix(rows), hy + dy)
    return g


def scarf(g, facing, top, kid):
    """えり巻き：首のまわりと、うしろへ たれる はし"""
    y = top if not kid else top
    for yy, ch in ((y, "r"), (y + 1, "R")):
        xs = [x for x in range(16) if g[yy][x] not in ".o"]
        for x in xs[1:-1] if ch == "R" else xs:
            g[yy][x] = ch
    if facing == "s":
        end = ["..........orro..", "...........oRro.", "............oRo.", ".............o.."]
    else:
        end = ["..orro..........", "..oRro..........", "...oo..........."] if facing == "b" else ["..........orro..", "..........orRo..", "...........oo..."]
    put(g, end[:2] + end[-1:] if kid else end, y + 1)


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
    "kid": {"hair": "#6a4a3a", "cloth": "#5a74b4", "trim": "#e9d6a6", "kid": True, "scarf": "#cf4440"},
    "hero": {"hair": "#5c4034", "cloth": "#b08848", "trim": "#7a4c30", "hat": "#5470b4", "kind": "beret", "scarf": "#cf3a4c"},
    "lina": {"hair": "#dc8c34", "cloth": "#7c5090", "trim": "#e8a840", "apron": "#f4ecf4", "skirt": True, "long": True},
    "dan": {"hair": "#5a4034", "cloth": "#c05c3c", "trim": "#4a3630", "beard": True},
    "child": {"hair": "#e0a94c", "cloth": "#d9607a", "trim": "#fbf1e0", "skirt": True, "kid": True, "twin": True},
    "mina": {"hair": "#96562f", "cloth": "#e2784a", "trim": "#f8efdc", "apron": "#fbf0d4", "skirt": True, "tail": True},
    "mina_kid": {"hair": "#96562f", "cloth": "#e2784a", "trim": "#f8efdc", "apron": "#fbf0d4", "skirt": True, "kid": True, "tail": True},
    "granny": {"hair": "#d4d4de", "cloth": "#6c4c78", "trim": "#b04050", "apron": "#d8c8a8", "skirt": True, "bun": True},
    "elder": {"hair": "#e0e0e8", "cloth": "#54448c", "trim": "#d89c38", "beard": "#ececf2", "bald": True},
    "smith": {"hair": "#4a3c3c", "cloth": "#e0d8c8", "trim": "#8a5438", "apron": "#8a5438", "hat": "#d84038", "kind": "band"},
    "traveler": {"hair": "#5a3e2a", "cloth": "#4c5c98", "trim": "#d0b070", "hat": "#a87c48"},
    "garde": {"hair": "#94602c", "cloth": "#4a6cb4", "trim": "#f2c14e", "cape": "#b83a3a"},
    "hunter": {"hair": "#8a3f33", "cloth": "#d6bd86", "trim": "#8a5a3e", "cape": "#2f6f73", "tail": True},
    "miner": {"hair": "#4a3630", "cloth": "#8a7a5a", "trim": "#d8a850", "hat": "#d09a3c", "kind": "helm"},
    "foreman": {"hair": "#7a7068", "cloth": "#9a5a42", "trim": "#5a4234", "beard": True},
    "young": {"hair": "#7a4a34", "cloth": "#b07a5a", "trim": "#e8d0a0", "apron": "#e8dcc0", "skirt": True, "bun": True},
    "gr_kid": {"hair": "#6e4c30", "cloth": "#4a9a58", "trim": "#e0c880", "kid": True},
    "king_kid": {"hair": "#d8a860", "cloth": "#f0ead8", "trim": "#f2c14e", "kid": True, "cape": "#a83446", "hat": "#f2c14e", "kind": "crown"},
    "dan_kid": {"hair": "#5e4030", "cloth": "#907858", "trim": "#6a5846", "kid": True},
    "baker": {"hair": "#6a4028", "cloth": "#e6d2ac", "trim": "#b8743c", "apron": "#fbf8f0", "hat": "#f6f2ea", "kind": "chef", "beard": True},
    "lina_kid": {"hair": "#d58f3c", "cloth": "#efe6f2", "trim": "#efb94e", "skirt": True, "kid": True, "tail": True},
    "mt_kid": {"hair": "#6a4830", "cloth": "#5a72a0", "trim": "#d0b070", "kid": True},
}


def palette(o):
    p = {k: rgb(v) for k, v in BASE.items()}
    h, c, t = rgb(o["hair"]), rgb(o["cloth"]), rgb(o["trim"])
    a = rgb(o.get("apron", o["cloth"]))
    p.update({"h": h, "H": mul(h, 1.28), "j": mul(h, .66), "c": c, "C": mul(c, 1.25), "d": mul(c, .68), "t": t, "a": a})
    if "cape" in o:
        m = rgb(o["cape"])
        p.update({"m": m, "M": mul(m, 1.2), "n": mul(m, .7)})
    if "scarf" in o:
        p.update({"r": rgb(o["scarf"]), "R": mul(rgb(o["scarf"]), .72)})
    if "beard" in o:  # ひげは髪と同じ色。長老だけは白
        p["w"] = mul(h, .82) if o["beard"] is True else rgb(o["beard"])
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
