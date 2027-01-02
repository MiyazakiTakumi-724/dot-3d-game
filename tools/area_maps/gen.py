# 大陸の52エリアの地図を作り、scripts/areas/*.gd に書き出す。
# 使い方: python3 gen.py [--preview]   （--preview で preview_<id>.png も作る。Pillow が要る）
# 並べ方と中身は docs/superpowers/specs/2026-11-25-full-game-design.md（2026-11-25：野営地を町にし、エリアをせまくし、
# すべてのエリアに敵を置いた）。
#
# 地形の作り方
# 1. ノイズで高さを作る（エリアごとの傾きと、細かい段差）。隣との差は1段までにならす。
# 2. 崖のある高台を足す（ここだけ2段以上の差になる）。登り道（1段ずつの階段）をつける。
# 3. 仕掛け（寄り道）・たき火・商人・ボスの居場所を先に置き、地方の飾りを散らす。
# 4. 敵を置く（段差を登らない敵には4×4の平地を作る）。拾いものをばらまく。
# 5. 行かなければならない所（出口・拾いもの・敵）がつながっているか確かめ、
#    落ちたら戻れないくぼみは茂みでふさぐ。
import math, os, random, re, sys
from collections import deque
import heapq

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, '..', '..', 'scripts', 'areas')
WALLS = set('TPBRWIHOMKQXYVENJZk')  # 通れない物（X・Y・E・Z は仕掛けで、開けるまで通れない。V・N・J は下ごしらえの間だけ。k 枯れ木は 2026-11-26）
BLOCK = WALLS | set('~_L')    # 通れないマス（水・奈落・溶岩を含む）
CLIMB, DROP = 1, 3
SPEED_CELLS = 60.0 / 16.0    # プレイヤーの速さ（マス/秒）

# ---------------------------------------------------------------- 大陸の上の置き方
# エリア：id → 名前・地方の見た目（theme）・大陸の上の左上のマス・大きさ。
# 真ん中に「はじまりの地」（町・岩場・丘陵・奥の森）。町の西に岩場、東に丘陵、北に奥の森。
# 岩場の西に山岳、丘陵の東に草原、奥の森の北に廃城、町の南に溶岩と神秘の塔（封印の門）。
# 地方は 入口 → 休憩所（たき火）→ 奥1 → 奥2（休憩所と奥1の両方に接する。休憩所への近道の門）→ ボスの間。
def A(title, theme, origin, size):
    return dict(title=title, theme=theme, origin=origin, size=size)

AREAS = {
    'town':   A('はじまりの町', 'town', (0, 0), (24, 20)),
    'rocks':  A('岩場', 'grass', (-22, 2), (22, 18)),
    'hills':  A('丘陵', 'grass', (24, -8), (24, 26)),
    'forest': A('奥の森', 'grass', (0, -18), (24, 18)),
    'mt_1': A('山すそ', 'mountain', (-44, 4), (22, 16)),
    'mt_2': A('山小屋', 'mountain', (-40, -12), (16, 16)),
    'mt_3': A('岩の尾根', 'mountain', (-56, -12), (16, 16)),
    'mt_4': A('雪の峠', 'mountain', (-56, -26), (32, 14)),
    'mt_5': A('巨人の岩棚', 'mountain', (-52, -46), (24, 20)),
    'mt_x': A('岩窟', 'mountain', (-74, -12), (18, 14)),
    'gr_1': A('草原の入口', 'grass', (48, 0), (22, 16)),
    'gr_2': A('風見の休み場', 'grass', (70, 0), (16, 16)),
    'gr_3': A('花の丘', 'grass', (70, -16), (16, 16)),
    'gr_4': A('背高草の野', 'grass', (86, -16), (14, 32)),
    'gr_5': A('大蛇の草むら', 'grass', (100, -10), (24, 20)),
    'cs_1': A('城下の跡', 'castle', (0, -34), (22, 16)),
    'cs_2': A('崩れた兵舎', 'castle', (2, -50), (16, 16)),
    'cs_3': A('城壁の道', 'castle', (-14, -50), (16, 16)),
    'cs_4': A('城の中庭', 'castle', (-14, -64), (32, 14)),
    'cs_5': A('王の間', 'castle', (-10, -84), (24, 20)),
    'lv_1': A('灰の道', 'lava', (6, 20), (18, 16)),
    'lv_2': A('湯けむりの休み場', 'lava', (6, 36), (16, 16)),
    'lv_3': A('溶岩の川', 'lava', (22, 36), (16, 16)),
    'lv_4': A('火口のふち', 'lava', (6, 52), (32, 14)),
    'lv_5': A('満ち引きのくぼ地', 'lava', (10, 66), (24, 20)),
    'lv_x': A('溶岩洞', 'lava', (-12, 52), (18, 14)),
    'tw_1': A('塔のふもと', 'tower', (-14, 20), (20, 18)),
    'tw_2': A('塔の中', 'tower', (-34, 20), (20, 18)),
    'tw_3': A('塔の最上階前', 'tower', (-34, 38), (20, 18)),
    'tw_4': A('塔の最上階', 'tower', (-34, 56), (20, 16)),
    # 寄り道のエリア（2026-11-25 夜）。地方ごとに3つ、どれにも「地方の印」が1つある。印を3つ持つとボスの間の門が開く。
    # 草原と廃城の隠しボスのエリアも足した（各地方に隠しボス1体）。
    'mt_6': A('凍った湖', 'mountain', (-66, 4), (22, 16)),
    'mt_7': A('鷹の巣', 'mountain', (-24, -26), (16, 14)),
    'mt_8': A('吹雪の谷', 'mountain', (-74, -26), (18, 14)),
    'gr_6': A('沼の小道', 'grass', (48, 16), (22, 14)),
    'gr_7': A('風車の跡', 'grass', (70, 16), (16, 14)),
    'gr_8': A('果ての草原', 'grass', (70, -32), (30, 16)),
    'gr_x': A('女王の巣', 'grass', (50, -32), (20, 16)),
    'cs_6': A('古い墓地', 'castle', (22, -34), (18, 16)),
    'cs_7': A('見張りの塔', 'castle', (18, -50), (16, 16)),
    'cs_8': A('地下牢', 'castle', (-30, -64), (16, 14)),
    'cs_x': A('宝物庫', 'castle', (-48, -64), (18, 14)),
    'lv_6': A('黒い森', 'lava', (24, 20), (16, 16)),
    'lv_7': A('硫黄の谷', 'lava', (38, 36), (16, 16)),
    'lv_8': A('灰の丘', 'lava', (38, 52), (16, 14)),
    'tw_5': A('塔の回廊', 'tower', (-14, 38), (18, 14)),
    # 霧の谷（2026-11-26 の4回目の直し）。草原の沼の小道の南。一番奥が忘却の古砦。
    # 霧の門は地方のぬしを2体倒すと開く。古砦の入口をふさぐ霧は、その手前に落ちている印で晴れる。
    'mv_1': A('霧の入口', 'mist', (54, 30), (22, 16)),
    'mv_2': A('村へ続く谷', 'mist', (56, 46), (16, 16)),
    'mv_3': A('霧の森', 'mist', (72, 46), (16, 16)),
    'mv_4': A('沈んだ街道', 'mist', (56, 62), (32, 14)),
    'mv_5': A('忘却の古砦', 'mist', (64, 76), (24, 20)),
    'mv_6': A('霧の湖', 'mist', (76, 30), (16, 16)),
    # 霧見の宿場（2026-11-27、ユーザーの「町をもう1つ置いて、うわさ話をする村人を」）。風車の跡の東。たき火・道具屋・武器屋・家
    'gr_t': A('霧見の宿場', 'town', (86, 16), (20, 14)),
}
REGION = {}
for k in AREAS:
    REGION[k] = {'mt': '山岳', 'gr': '草原', 'cs': '廃城', 'lv': '溶岩', 'tw': '神秘の塔', 'mv': '霧の谷'}.get(k[:2], 'はじまりの地')
# 地方ごとの敵の基本のレベル（scripts/rules/loot.gd の REGION_LEVEL と同じ）
REGION_LEVEL = {'はじまりの地': 1, '山岳': 2, '草原': 2, '廃城': 2, '溶岩': 2, '神秘の塔': 5, '霧の谷': 2}

# つながり：(エリアa, エリアb, 大陸の上のマスの範囲 g0〜g1, 門の id, 門を開けられる側)。
# 2つのエリアは辺を接していて、範囲はその辺に沿った大陸の座標（東西の辺なら y、南北の辺なら x）。
LINKS = [
    ('town', 'rocks', 9, 11, '', None),
    ('town', 'hills', 9, 11, '', None),
    ('forest', 'hills', -6, -4, '', None),
    ('town', 'forest', 10, 12, 'forest_gate', 'forest'),
    ('town', 'lv_1', 14, 16, '', None),
    ('town', 'tw_1', 2, 4, 'tower_seal', 'town'),   # 神秘の塔の封印の門（4つの地方のボスを倒すと町の側から開けられる）
    # 山岳
    ('rocks', 'mt_1', 11, 13, '', None),
    ('mt_1', 'mt_2', -32, -30, '', None),
    ('mt_2', 'mt_3', -6, -4, '', None),
    ('mt_3', 'mt_4', -50, -48, '', None),
    ('mt_4', 'mt_2', -30, -28, 'mt_gate', 'mt_4'),
    ('mt_4', 'mt_5', -42, -39, 'mt_boss', 'mt_4'),   # ボスの間の門（山岳の印を3つ持つと開く）
    ('mt_1', 'mt_6', 12, 14, '', None),
    ('mt_4', 'mt_7', -16, -14, '', None),
    ('mt_4', 'mt_8', -22, -20, '', None),
    ('mt_3', 'mt_x', -4, -2, '', None),
    # 草原
    ('hills', 'gr_1', 6, 8, '', None),
    ('gr_1', 'gr_2', 6, 8, '', None),
    ('gr_2', 'gr_3', 76, 78, '', None),
    ('gr_3', 'gr_4', -10, -8, '', None),
    ('gr_4', 'gr_2', 8, 10, 'gr_gate', 'gr_4'),
    ('gr_4', 'gr_5', -2, 1, 'gr_boss', 'gr_4'),
    ('gr_1', 'gr_6', 58, 60, '', None),
    ('gr_6', 'gr_7', 22, 24, '', None),
    ('gr_2', 'gr_7', 78, 80, '', None),
    ('gr_3', 'gr_8', 78, 80, '', None),
    ('gr_4', 'gr_8', 92, 94, '', None),
    ('gr_8', 'gr_x', -26, -24, '', None),
    # 廃城
    ('forest', 'cs_1', 10, 12, '', None),
    ('cs_1', 'cs_2', 8, 10, '', None),
    ('cs_2', 'cs_3', -44, -42, '', None),
    ('cs_3', 'cs_4', -8, -6, '', None),
    ('cs_4', 'cs_2', 10, 12, 'cs_gate', 'cs_4'),
    ('cs_4', 'cs_5', 1, 4, 'cs_boss', 'cs_4'),
    ('cs_1', 'cs_6', -22, -20, '', None),
    ('cs_6', 'cs_7', 26, 28, '', None),
    ('cs_2', 'cs_7', -40, -38, '', None),
    ('cs_4', 'cs_8', -60, -58, '', None),
    ('cs_8', 'cs_x', -58, -56, '', None),
    # 溶岩
    ('lv_1', 'lv_2', 12, 14, '', None),
    ('lv_2', 'lv_3', 42, 44, '', None),
    ('lv_3', 'lv_4', 28, 30, '', None),
    ('lv_4', 'lv_2', 12, 14, 'lv_gate', 'lv_4'),
    ('lv_4', 'lv_5', 20, 23, 'lv_boss', 'lv_4'),
    ('lv_1', 'lv_6', 31, 33, '', None),
    ('lv_3', 'lv_7', 45, 47, '', None),
    ('lv_4', 'lv_8', 56, 58, '', None),
    ('lv_7', 'lv_8', 44, 46, '', None),
    ('lv_4', 'lv_x', 58, 60, '', None),
    # 神秘の塔
    ('tw_1', 'tw_2', 27, 29, '', None),
    ('tw_2', 'tw_3', -26, -24, '', None),
    ('tw_3', 'tw_4', -26, -24, 'tower_top', 'tw_3'),
    ('tw_1', 'tw_5', -8, -6, '', None),
    # 霧の谷（2026-11-26）
    ('gr_6', 'mv_1', 60, 62, 'mist_gate', 'gr_6'),   # 霧の門（地方のぬしを2体倒すと、沼の小道の側から開けられる）
    ('mv_1', 'mv_2', 62, 64, '', None),
    ('mv_1', 'mv_6', 36, 38, '', None),
    ('mv_2', 'mv_3', 52, 54, '', None),
    ('mv_6', 'mv_3', 82, 84, '', None),
    ('mv_3', 'mv_4', 78, 80, '', None),
    ('mv_4', 'mv_2', 62, 64, 'mv_gate', 'mv_4'),
    ('mv_4', 'mv_5', 74, 77, 'mv_boss', 'mv_4'),     # 忘却の古砦への霧の門
    ('gr_7', 'gr_t', 21, 23, '', None),               # 霧見の宿場（2026-11-27）
]

def _link_exits(a, b, g0, g1, door, opener):
    ax, ay = AREAS[a]['origin']; aw, ah = AREAS[a]['size']
    bx, by = AREAS[b]['origin']; bw, bh = AREAS[b]['size']
    if ax + aw == bx:
        ea, eb, oa, ob = 'EAST', 'WEST', ay, by
    elif bx + bw == ax:
        ea, eb, oa, ob = 'WEST', 'EAST', ay, by
    elif ay + ah == by:
        ea, eb, oa, ob = 'SOUTH', 'NORTH', ax, bx
    elif by + bh == ay:
        ea, eb, oa, ob = 'NORTH', 'SOUTH', ax, bx
    else:
        raise SystemExit('辺を接していない: %s %s' % (a, b))
    return [(a, ea, g0 - oa, g1 - oa, b, door, opener == a),
            (b, eb, g0 - ob, g1 - ob, a, door, opener == b)]

# 出口： (エリア, 辺, from, to, 相手, 門の id, この側から開けられるか)
EXITS = [e for l in LINKS for e in _link_exits(*l)]

def exit_cells(area, edge, a, b):
    w, h = AREAS[area]['size']
    out = []
    for i in range(a, b + 1):
        out.append({'NORTH': (i, 0), 'SOUTH': (i, h - 1), 'WEST': (0, i), 'EAST': (w - 1, i)}[edge])
    return out

INWARD = {'NORTH': (0, 1), 'SOUTH': (0, -1), 'WEST': (1, 0), 'EAST': (-1, 0)}

# ---------------------------------------------------------------- 道具
class Grid:
    def __init__(self, w, h, seed):
        self.w, self.h = w, h
        self.H = [[0] * w for _ in range(h)]
        self.O = [['.'] * w for _ in range(h)]
        self.rng = random.Random(seed)
        self.seed = seed
        self.reserved = set()   # 物を置かないマス
        self.hedge = set()      # 道を折り返させる木の列（つなぐ直しでも壊さない）
    def inside(self, x, y):
        return 0 <= x < self.w and 0 <= y < self.h
    def cells(self):
        for y in range(self.h):
            for x in range(self.w):
                yield x, y
    def nb(self, x, y):
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            if self.inside(x + dx, y + dy):
                yield x + dx, y + dy

def value_noise(seed, scale):
    rng = random.Random(seed)
    cache = {}
    def lattice(i, j):
        if (i, j) not in cache:
            cache[(i, j)] = rng.random()
        return cache[(i, j)]
    def f(x, y):
        fx, fy = x / scale, y / scale
        i, j = math.floor(fx), math.floor(fy)
        tx, ty = fx - i, fy - j
        sx, sy = tx * tx * (3 - 2 * tx), ty * ty * (3 - 2 * ty)
        a = lattice(i, j) * (1 - sx) + lattice(i + 1, j) * sx
        b = lattice(i, j + 1) * (1 - sx) + lattice(i + 1, j + 1) * sx
        return a * (1 - sy) + b * sy
    return f

def relax(g, region=None):
    """隣との差が1段までになるよう、高い方を下げる。region があれば、その中のマスどうしだけ。"""
    changed = True
    while changed:
        changed = False
        for x, y in g.cells():
            if region and not region(x, y):
                continue
            ns = [g.H[ny][nx] for nx, ny in g.nb(x, y) if not region or region(nx, ny)]
            if not ns:
                continue
            m = min(ns)
            if g.H[y][x] > m + 1:
                g.H[y][x] = m + 1
                changed = True

def clamp_heights(g, lo=0, hi=8):
    for x, y in g.cells():
        g.H[y][x] = max(lo, min(hi, g.H[y][x]))

def line_cells(points, width=0.5):
    out = []
    for (x0, y0), (x1, y1) in zip(points, points[1:]):
        n = int(max(abs(x1 - x0), abs(y1 - y0)) * 2) + 1
        for i in range(n + 1):
            t = i / n
            px, py = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
            r = int(math.ceil(width))
            for dy in range(-r, r + 1):
                for dx in range(-r, r + 1):
                    if math.hypot(dx, dy) <= width:
                        c = (int(round(px)) + dx, int(round(py)) + dy)
                        if c not in out:
                            out.append(c)
    return out

def put(g, cells, ch, force=False):
    for x, y in cells:
        if g.inside(x, y) and (force or (x, y) not in g.reserved):
            g.O[y][x] = ch

def flatten(g, x0, y0, x1, y1, h=None, clear=True):
    if h is None:
        h = g.H[(y0 + y1) // 2][(x0 + x1) // 2]
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            if g.inside(x, y):
                g.H[y][x] = h
                if clear and g.O[y][x] != 'C':
                    g.O[y][x] = '.'
    return h

def raise_region(g, pred, k):
    for x, y in g.cells():
        if pred(x, y):
            g.H[y][x] += k

def stair(g, cells):
    """cells を順に、1段ずつ変わる階段にする（最初のマスの高さから最後のマスの高さへ）。"""
    a = g.H[cells[0][1]][cells[0][0]]
    b = g.H[cells[-1][1]][cells[-1][0]]
    n = len(cells) - 1
    prev = a
    for i, (x, y) in enumerate(cells):
        v = int(math.floor(a + (b - a) * i / n + 0.5)) if n else a
        if i > 0:
            if v > prev + 1:
                v = prev + 1
            elif v < prev - 1:
                v = prev - 1
        g.H[y][x] = v
        prev = v
        g.O[y][x] = '.'
        g.reserved.add((x, y))

def scatter(g, ch_weights, density, seed, avoid=None):
    rng = random.Random(seed)
    chars = [c for c, _ in ch_weights]
    weights = [w for _, w in ch_weights]
    for x, y in g.cells():
        if g.O[y][x] != '.' or (x, y) in g.reserved:
            continue
        if avoid and avoid(x, y):
            continue
        if rng.random() < density:
            g.O[y][x] = rng.choices(chars, weights)[0]

# ---------------------------------------------------------------- 歩けるかどうか
def walkable(g, x, y):
    return g.inside(x, y) and g.O[y][x] not in BLOCK and g.H[y][x] >= 0  # 高さ -1 は島の外（塔の空）

def step_ok(g, a, b):
    d = g.H[b[1]][b[0]] - g.H[a[1]][a[0]]
    return -DROP <= d <= CLIMB

def bfs(g, start, reverse=False, links=None):
    """links：門どうしのつながり（マス → マス。重なる門を開けたとき）。"""
    if not walkable(g, *start):
        return {}
    dist = {start: 0}
    q = deque([start])
    while q:
        c = q.popleft()
        if links and c in links and links[c] not in dist:
            dist[links[c]] = dist[c] + 1
            q.append(links[c])
        for n in g.nb(*c):
            if n in dist or not walkable(g, *n):
                continue
            if not (step_ok(g, n, c) if reverse else step_ok(g, c, n)):
                continue
            dist[n] = dist[c] + 1
            q.append(n)
    return dist

def carve_to(g, src, targets):
    """src から targets のどれかまで、段差1以内・物なしの道を作る（念のための直し）。"""
    best = {src: 0}
    prev = {}
    pq = [(0, src)]
    goal = None
    while pq:
        d, c = heapq.heappop(pq)
        if c in targets:
            goal = c
            break
        if d > best.get(c, 1e9):
            continue
        for n in g.nb(*c):
            o = g.O[n[1]][n[0]]
            if o in '~_L' or n in g.hedge or g.H[n[1]][n[0]] < 0:
                continue  # 水・奈落・折り返しの生け垣は壊さない
            dh = abs(g.H[n[1]][n[0]] - g.H[c[1]][c[0]])
            cost = 1 + (8 if o in WALLS else 0) + 40 * max(0, dh - 1)
            nd = d + cost
            if nd < best.get(n, 1e9):
                best[n] = nd
                prev[n] = c
                heapq.heappush(pq, (nd, n))
    if goal is None:
        raise SystemExit('道を作れない: %s %s' % (getattr(g, 'name', '?'), src))
    path = [goal]
    while path[-1] != src:
        path.append(prev[path[-1]])
    path.reverse()
    for i in range(1, len(path)):
        (px, py), (x, y) = path[i - 1], path[i]
        if g.O[y][x] in WALLS:
            g.O[y][x] = '.'
        if abs(g.H[y][x] - g.H[py][px]) > 1:
            g.H[y][x] = g.H[py][px] + (1 if g.H[y][x] > g.H[py][px] else -1)
    return len(path)

def connect(g, hub, must):
    """must のマスが hub と行き来できるようにする。"""
    for _ in range(40):
        fwd, back = bfs(g, hub), bfs(g, hub, reverse=True)
        both = set(fwd) & set(back)
        missing = [m for m in must if m not in both]
        if not missing:
            return
        m = missing[0]
        g.O[m[1]][m[0]] = '.' if g.O[m[1]][m[0]] in WALLS else g.O[m[1]][m[0]]
        print('  つなぐ:', g.name, m, '道', carve_to(g, m, both))
    raise SystemExit('つながらない: %s' % g.name)

def fill_pockets(g, hub):
    """行けるが戻れないマスを茂みでふさぐ。"""
    while True:
        fwd, back = bfs(g, hub), set(bfs(g, hub, reverse=True))
        trap = [c for c in fwd if c not in back]
        if not trap:
            return
        for x, y in trap:
            if (x, y) in g.reserved:
                raise SystemExit('大事なマスがくぼみになった: %s %s' % (g.name, (x, y)))
            g.O[y][x] = 'B'

def flats_ok(g, size=12, exempt=lambda x, y: False):
    """同じ高さの平地が size×size の四角を含まないか。"""
    for y0 in range(g.h - size + 1):
        for x0 in range(g.w - size + 1):
            if exempt(x0 + size // 2, y0 + size // 2):
                continue
            h = g.H[y0][x0]
            if all(g.H[y][x] == h for y in range(y0, y0 + size) for x in range(x0, x0 + size)):
                return (x0, y0)
    return None

# ---------------------------------------------------------------- エリアの共通の下ごしらえ
def new_area(name, seed):
    w, h = AREAS[name]['size']
    g = Grid(w, h, seed)
    g.name = name
    g.exits = [e for e in EXITS if e[0] == name]
    g.enemies = []   # (x, y, dir, kind)
    g.pickups = []   # (x, y, kind, amount)
    g.pads = []
    g.theme = AREAS[name]['theme']
    g.gimmicks = []   # (id, 種類, ふさぐマス, 当てるマス)
    g.raise_to = {}   # CRYSTAL・PILLAR・TREE の高さ変更：マス → 開けたときの高さ
    g.pockets = []    # 下ごしらえの囲い（open_pockets が、囲いのない形に置きかえる）
    g.guard = {}      # gid → 閉じている間、鉤縄でかかれないマス（高い台）
    g.gimmick_extra = {}  # GAZE などの追加引数：gid → [数値, ...]
    g.dir_of = {}     # gid → 向き（大木の倒れる方・跳ね台の飛ぶ方・草の風下・池の流れる方）
    g.prize_of = {}   # gid → 開けるまで取れない宝のマス（歩ける所にあっても取れない）
    g.body_of = {}    # gid → 仕掛けの形のマス（段・飛ぶ道も。ほかの物を置かない）
    g.bosses = []     # (x, y, 名前, 色)
    g.merchants = []  # (x, y, お店の id)
    g.region = REGION[name]
    g.locked = set()  # 仕掛けを開けるまで行けないマス（拾いもの・出口）。つながりの確かめから外す
    g.open_flat = False  # 広場（たき火・町・ボスの間）。広い平地があってよい
    g.must_extra = []    # つながっていなければならないマス（仕掛けの前・像の前・商人の前など）
    g.start = None
    # 出口と、その内側3マスには物を置かない
    for e in g.exits:
        for c in exit_cells(name, e[1], e[2], e[3]):
            for k in range(4):
                dx, dy = INWARD[e[1]]
                g.reserved.add((c[0] + dx * k, c[1] + dy * k))
    return g

def noise_heights(g, base_fn, fine=1.6, fine_scale=3.5):
    n1 = value_noise(g.seed * 7 + 1, fine_scale)
    for x, y in g.cells():
        g.H[y][x] = int(math.floor(base_fn(x, y) + fine * n1(x, y)))
    clamp_heights(g)
    relax(g)

def flatten_exits(g):
    for e in g.exits:
        cells = exit_cells(g.name, e[1], e[2], e[3])
        dx, dy = INWARD[e[1]]
        mid = cells[len(cells) // 2]
        h = g.H[mid[1] + dy * 2][mid[0] + dx * 2]
        for c in cells:
            for k in range(4):
                x, y = c[0] + dx * k, c[1] + dy * k
                g.H[y][x] = h
                g.O[y][x] = '.'
        # 出口の両どなりのマスは木（地方によって岩・柱）で縁取る（どこが出口かを分かりやすく）
        along = (1, 0) if e[1] in ('NORTH', 'SOUTH') else (0, 1)
        border = {'mountain': 'R', 'lava': 'R', 'castle': 'I', 'tower': 'I', 'mist': 'k'}.get(getattr(g, 'theme', 'grass'), 'P')
        for x, y in ((cells[0][0] - along[0], cells[0][1] - along[1]), (cells[-1][0] + along[0], cells[-1][1] + along[1])):
            if g.inside(x, y) and (x, y) not in g.reserved and g.H[y][x] >= 0:
                g.O[y][x] = border

def exit_height(g, e):
    c = exit_cells(g.name, e[1], e[2], e[3])[0]
    return g.H[c[1]][c[0]]

def set_exit_height(g, e, h):
    """出口と、その内側3マスの高さを h にする（となりのエリアと境目の高さをそろえる）。"""
    dx, dy = INWARD[e[1]]
    for c in exit_cells(g.name, e[1], e[2], e[3]):
        for k in range(4):
            g.H[c[1] + dy * k][c[0] + dx * k] = h

def match_seams(gs):
    """出口でつながる2つのエリアの、境目の高さをそろえる（大陸として違和感なくつながるように）。"""
    for e in EXITS:
        if e[0] > e[4]:
            continue  # 組ごとに1回だけ
        other = next(o for o in EXITS if o[0] == e[4] and o[4] == e[0] and o[5] == e[5])
        a, b = gs[e[0]], gs[e[4]]
        h = max(exit_height(a, e), exit_height(b, other))  # 低い側に坂を作る（高い側を掘り下げると、生け垣を壊す道ができやすい）
        set_exit_height(a, e, h)
        set_exit_height(b, other, h)
        ease_seam(a, e, h)
        ease_seam(b, other, h)
        print('  境目 %s-%s の高さ %d' % (e[0], e[4], h))

def ease_seam(g, e, h):
    """出口の前の高さを、まわりへなだらかにつなぐ（1マス離れるごとに1段まで）。崖のふちの段差を作らないため。
    大事な所（敵の平地・仕掛け・広場）は変えない。"""
    dx, dy = INWARD[e[1]]
    corridor = [(c[0] + dx * k, c[1] + dy * k) for c in exit_cells(g.name, e[1], e[2], e[3]) for k in range(4)]
    cs = set(corridor)
    for x, y in g.cells():
        if (x, y) in cs or (x, y) in g.hedge or (x, y) in g.reserved or (x, y) in getattr(g, 'locked', set()) or g.H[y][x] < 0:
            continue
        if any(a <= x <= c and b <= y <= d for a, b, c, d in g.pads):
            continue
        d = min(max(abs(x - cx), abs(y - cy)) for cx, cy in corridor)
        if d <= 8:
            g.H[y][x] = max(h - d, min(h + d, g.H[y][x]))

def pad(g, x, y, r=3):
    """敵1のための6×6の平地（撃つ敵は r=2 で4×4）。"""
    h = flatten(g, x - r, y - r, x + r - 1, y + r - 1)
    for yy in range(y - r, y + r):
        for xx in range(x - r, x + r):
            g.reserved.add((xx, yy))
    g.pads.append((x - r, y - r, x + r - 1, y + r - 1))
    return h

def enemy(g, x, y, kind, d='RIGHT'):
    g.enemies.append((x, y, d, kind, REGION_LEVEL[g.region]))
    g.reserved.add((x, y))
    g.O[y][x] = '.'

def pickup(g, x, y, kind, amount):
    g.pickups.append((x, y, kind, amount))
    g.reserved.add((x, y))
    g.O[y][x] = '.'

THEME_DECO = {
    'mountain': ([('R', 6), ('P', 2), ('B', 1)], 0.11),
    'grass':    ([('T', 2), ('B', 2), ('F', 3), ('g', 4)], 0.15),
    'lava':     ([('R', 5), ('B', 0)], 0.08),
    'castle':   ([('T', 1), ('B', 2), ('F', 2), ('I', 1)], 0.07),
    'tower':    ([('I', 1)], 0.015),
    'town':     ([('T', 2), ('F', 3), ('B', 1)], 0.08),
    'mist':     ([('k', 4), ('P', 2), ('R', 2), ('B', 1)], 0.12),   # 霧の谷：枯れ木・暗い針葉樹・岩
}
WALL_CH = {'mountain': 'R', 'grass': 'T', 'lava': 'R', 'castle': 'W', 'tower': 'W', 'town': 'T', 'mist': 'k'}
# ボスの像の色
BOSS_TINT = {'岩転がしの巨人': '8d8f94', '草むらの大蛇': '6f9a5a', '満ち引きする溶岩': '7a4a3a', '廃城の主': '8a7f9a',
             '双子（左）': 'c9c3b6', '双子（右）': 'c9c3b6', 'らせん塔の番人': 'b8b2a4', 'ブライト': 'e8e2f0',
             '岩窟のぬし': '6a6c73', '溶岩洞のぬし': '9a3a2a', '女王蜂': 'f0c030', '宝箱の王': 'e8b83a', '闇の王': '3a3448'}


# 2026-11-26（3回目の直し）：高低差をもっと。ノイズの起伏を1.5倍、高台の崖を2段から3段に。
HEIGHT_BOOST = 1.5
MESA_RISE = 3

def field(name, seed, base, amp, fine=1.5, tilt=(0.0, 0.0), scale=11):
    g = new_area(name, seed)
    nb = value_noise(seed * 11 + 3, scale)
    amp *= HEIGHT_BOOST
    noise_heights(g, lambda x, y: base + amp * nb(x, y) + tilt[0] * x / g.w + tilt[1] * y / g.h, fine=fine * 1.2)
    return g

def mesas(g, n, seed, rise=2, r=(3, 6)):
    """崖で囲まれた高台を足す。1か所だけ、外へ1段ずつ下る階段をつける。"""
    rng = random.Random(seed)
    for _ in range(n):
        rx, ry = rng.uniform(*r), rng.uniform(*r)
        cx, cy = rng.randint(int(rx) + 2, g.w - int(rx) - 3), rng.randint(int(ry) + 2, g.h - int(ry) - 3)
        inside = [(x, y) for x, y in g.cells() if math.hypot((x - cx) / rx, (y - cy) / ry) < 1.0]
        if any(c in g.reserved or c in getattr(g, 'bridge_banks', set()) for c in inside):
            continue
        top = min(8, max(g.H[y][x] for x, y in inside) + rise)
        dx, dy = rng.choice([(1, 0), (-1, 0), (0, 1), (0, -1)])
        x, y = cx, cy
        while (x, y) in inside:
            x, y = x + dx, y + dy
        cells = [(x - dx, y - dy)]
        for k in range(rise + 3):
            if g.inside(x + dx * k, y + dy * k):
                cells.append((x + dx * k, y + dy * k))
        if len(cells) < 3 or any(c in g.hedge or g.O[c[1]][c[0]] in '~_L' for c in cells[1:]):
            continue
        end_h = g.H[cells[-1][1]][cells[-1][0]]
        if abs(top - end_h) > len(cells) - 1:
            top = min(8, end_h + len(cells) - 1)
        if top <= max(g.H[y][x] for x, y in inside):
            continue
        for x, y in inside:
            g.H[y][x] = top
        stair(g, cells)

def scatter_theme(g, seed, density=None, avoid=None):
    items, d = THEME_DECO[g.theme]
    items = [(c, w) for c, w in items if w > 0]
    scatter(g, items, d if density is None else density, seed, avoid=avoid)

def river(g, points, ch, width=0.7, gaps=(), bridge=None):
    """川（水・溶岩）。gaps の番号の所は渡れる（溶岩は地面、水は bridge の記号）。"""
    cells = line_cells(points, width)
    bridges = []
    for i, (x, y) in enumerate(cells):
        if not g.inside(x, y) or (x, y) in g.reserved:
            continue
        gap = any(abs(i - k) <= 2 for k in gaps)
        if gap:
            if bridge:
                g.O[y][x] = bridge
                g.reserved.add((x, y))
                bridges.append((x, y))
            continue
        g.O[y][x] = ch
        g.reserved.add((x, y))
    banks = getattr(g, 'bridge_banks', set())
    for bx, by in bridges:
        for nx, ny in g.nb(bx, by):
            banks.add((nx, ny))
    g.bridge_banks = banks

def ruins(g, n, seed):
    """崩れた石の建物：石の壁の四角に、すき間と柱。中は石畳。"""
    rng = random.Random(seed)
    for _ in range(n):
        w, h = rng.randint(4, 7), rng.randint(3, 5)
        x0, y0 = rng.randint(2, g.w - w - 3), rng.randint(2, g.h - h - 3)
        ring = [(x, y) for x in range(x0, x0 + w + 1) for y in range(y0, y0 + h + 1)
                if x in (x0, x0 + w) or y in (y0, y0 + h)]
        if any(c in g.reserved for c in ring):
            continue
        gaps = set()
        for _ in range(rng.randint(2, 3)):
            c = rng.choice(ring)
            gaps |= {c, (c[0] + 1, c[1]), (c[0], c[1] + 1)}
        for c in ring:
            if c not in gaps and g.H[c[1]][c[0]] >= 0:
                corner = c[0] in (x0, x0 + w) and c[1] in (y0, y0 + h)
                g.O[c[1]][c[0]] = 'I' if corner else 'W'
        for x in range(x0 + 1, x0 + w):
            for y in range(y0 + 1, y0 + h):
                if g.O[y][x] == '.':
                    g.O[y][x] = 's'

def grass_patches(g, seed, threshold=0.62, ch='g'):
    n = value_noise(seed, 5)
    for x, y in g.cells():
        if g.O[y][x] == '.' and (x, y) not in g.reserved and n(x, y) > threshold:
            g.O[y][x] = ch

def protect(g, cells):
    for c in cells:
        g.reserved.add(c)
        g.hedge.add(c)

OUT_OF = {'N': (0, -1), 'S': (0, 1), 'E': (1, 0), 'W': (-1, 0)}
GIMMICK_CH = {'CRACK': 'X', 'THORNS': 'Y', 'VINES': 'V', 'PLATE': 'E', 'LEVER': 'E', 'BRITTLE': 'N', 'GAZE': 'E'}
## 下ごしらえの間だけの種類。広げたあとの open_pockets・open_barriers が、NEW_KIND の仕掛けに入れかえる（ゲームには出ない）。
SCAFFOLD = {'THORNS', 'VINES', 'BRITTLE', 'LEVER', 'SEESAW', 'DRAIN'}
## 2026-12-29、ユーザーの「まったく同じ効果の仕掛けは消して」：やめた6種類のあと → 新しい6種類。
## 大木（剣）・跳ね台（鉄球）・重なる門（カメラ）・枯れ草の原（炎）・高い池の堤（爆弾）・逃げる小鬼（先回り）。1つのエリアに同じ種類は置かない。
NEW_KIND = {
    'hills:0': 'LAUNCH', 'cs_4:0': 'LAUNCH', 'lv_1:1': 'LAUNCH', 'mv_6:1': 'LAUNCH',
    'mt_4:0': 'TREE', 'lv_6:1': 'TREE', 'mv_3:1': 'TREE', 'gr_8:0': 'TREE', 'lv_4:0': 'TREE',
    'mt_8:0': 'ARCH', 'gr_3:1': 'ARCH', 'lv_6:2': 'ARCH', 'cs_8:0': 'ARCH',
    'gr_3:0': 'GRASS', 'lv_6:0': 'GRASS', 'mv_3:0': 'GRASS',
    'cs_1:0': 'DAM', 'mv_4:0': 'DAM', 'gr_7:0': 'DAM',
    'gr_1:2': 'THIEF', 'cs_1:1': 'THIEF', 'lv_3:0': 'THIEF', 'mt_4:1': 'THIEF',
}
## 2026-11-26：仕掛けの、武器を当てる所（押し板 U は歩ける。レバー J・水晶 Z・支柱 N・天秤 J・水門 J は通れない）
SWITCH_CH = {'PLATE': 'U', 'LEVER': 'J', 'CRYSTAL': 'Z', 'PILLAR': 'N', 'SEESAW': 'J', 'DRAIN': 'J'}

def pocket(g, kind, x0, y0, x1, y1, side, reward, liquid='~'):
    """囲われた小さな所（中に宝）。side の辺の真ん中が入口で、そこを仕掛けがふさぐ。
    2026-12-29：これは下ごしらえの形。広げたあとの open_pockets が囲いをこわし、囲いのない小さな仕掛けに置きかえる。"""
    shared = set(g.hedge)
    ox, oy = OUT_OF[side]
    mx, my = (x0 + x1) // 2, (y0 + y1) // 2
    gate = {'N': (mx, y0 - 1), 'S': (mx, y1 + 1), 'E': (x1 + 1, my), 'W': (x0 - 1, my)}[side]
    ap = (gate[0] + ox, gate[1] + oy)
    stand = (ap[0] + ox, ap[1] + oy)
    allc = [(x, y) for x in range(x0 - 1, x1 + 2) for y in range(y0 - 1, y1 + 2)] + [ap, stand]
    for c in allc:
        if not g.inside(*c) or (c in g.reserved and c not in g.hedge):
            raise SystemExit('仕掛けの所が空いていない: %s %s %s' % (g.name, kind, c))
    A = g.H[ap[1]][ap[0]]
    if kind == 'CRACK':
        A = max(A, 1)
        floor = A - 1
    elif kind in ('CRYSTAL', 'PILLAR', 'SEESAW'):
        A = min(A, 6)
        floor = min(8, A + 3)   # 中は高い台（A+2〜A+3）。開けると階段・崩落・天秤で登れる
    elif kind == 'DRAIN':
        A = max(A, 1)
        floor = A - 1
    else:
        floor = A
    sw = None
    if kind in SWITCH_CH:
        # 板・レバー・水晶・支柱・天秤・水門は、立つ所（stand）の横
        far_k = 1 if kind in ('LEVER', 'SEESAW', 'DRAIN') else 2
        for px, py in ((oy, ox), (-oy, -ox)):
            cand = (stand[0] + px * far_k, stand[1] + py * far_k)
            mid = (stand[0] + px, stand[1] + py)
            if all(g.inside(*c) and c not in g.reserved and c not in allc for c in (cand, mid)):
                sw, sw_mid = cand, mid
                break
        if sw is None:
            raise SystemExit('仕掛けの所が空いていない: %s %s 板・レバー・水晶' % (g.name, kind))
        for c in {sw, sw_mid}:
            g.H[c[1]][c[0]] = A
            g.O[c[1]][c[0]] = '.'
        g.O[sw[1]][sw[0]] = SWITCH_CH[kind]
        if kind == 'PLATE':
            g.reserved.add(sw)
            g.must_extra.append(sw)
        else:
            protect(g, [sw])
        g.reserved.add(sw_mid)
        if far_k > 1:
            g.must_extra.append(sw_mid)
    for c in (ap, stand):
        g.H[c[1]][c[0]] = A
        g.O[c[1]][c[0]] = '.'
        g.reserved.add(c)
        g.hedge.add(c)
    inner = [(x, y) for x in range(x0, x1 + 1) for y in range(y0, y1 + 1)]
    for x, y in inner:
        g.H[y][x] = floor
        g.O[y][x] = '.'
    wall = WALL_CH[g.theme]
    for x, y in allc[:-2]:
        if (x, y) in inner or (x, y) == gate:
            continue
        g.O[y][x] = wall
        g.H[y][x] = max(g.H[y][x], floor)
    protect(g, allc[:-2])
    g.locked |= set(inner)
    gid = '%s:%d' % (g.name, len(g.gimmicks))
    g.H[gate[1]][gate[0]] = floor
    if kind == 'TARGET':
        # 入口と、その外の1マスが水。中の奥に的。的を撃つと橋が下りる
        g.H[ap[1]][ap[0]] = floor
        g.O[gate[1]][gate[0]] = '~'
        g.O[ap[1]][ap[0]] = '~'
        g.H[stand[1]][stand[0]] = floor
        tgt = (gate[0] - ox * 2, gate[1] - oy * 2)
        g.O[tgt[1]][tgt[0]] = 'Q'
        g.gimmicks.append((gid, kind, [gate, ap], [tgt]))
        g.locked.add(ap)
        g.must_extra.append(stand)
        far = [c for c in inner if c != tgt and abs(c[0] - gate[0]) + abs(c[1] - gate[1]) > 1]
    elif kind == 'CRYSTAL':
        # 閉じている間は入口と、その外の1マスが低いまま（中の台へは3段で登れない）
        g.H[gate[1]][gate[0]] = A
        g.O[gate[1]][gate[0]] = '.'
        g.raise_to[ap] = A + 1
        g.raise_to[gate] = A + 2
        g.gimmicks.append((gid, kind, [ap, gate], [sw]))
        g.must_extra.append(ap)
        far = inner
    elif kind == 'PILLAR':
        # もろい支柱：高台（gate + inner）が A+3。支柱 sw を壊すと A に崩落して渡れる
        pillar_cells = [gate] + inner
        for c in pillar_cells:
            g.O[c[1]][c[0]] = '.'
            g.H[c[1]][c[0]] = floor
            g.raise_to[c] = A
        g.gimmicks.append((gid, kind, pillar_cells, [sw]))
        g.must_extra.append(ap)
        far = inner
    elif kind == 'SEESAW':
        # 天秤の仕掛け：ap の両脇を壁にし、最初 ap=A+2（登れない）, gate=A。動かすと ap=A+1, gate=A+2 に入れ替わり A+3 へ登れる
        for px, py in ((oy, ox), (-oy, -ox)):
            fw = (ap[0] + px, ap[1] + py)
            if not g.inside(*fw) or (fw in g.reserved and fw not in g.hedge):
                raise SystemExit('仕掛けの所が空いていない: %s %s %s' % (g.name, kind, fw))
            g.O[fw[1]][fw[0]] = wall
            g.H[fw[1]][fw[0]] = max(g.H[fw[1]][fw[0]], floor)
            protect(g, [fw])
        g.H[ap[1]][ap[0]] = min(8, A + 2)
        g.H[gate[1]][gate[0]] = A
        g.O[ap[1]][ap[0]] = '.'
        g.O[gate[1]][gate[0]] = '.'
        g.raise_to[ap] = min(8, A + 1)
        g.raise_to[gate] = min(8, A + 2)
        g.gimmicks.append((gid, kind, [ap, gate], [sw]))
        g.must_extra.append(stand)
        far = inner
    elif kind == 'DRAIN':
        # 水門：ap と gate が水/溶岩（高さ floor = A-1）。水門を開けると水が引いて歩ける
        g.H[ap[1]][ap[0]] = floor
        g.H[gate[1]][gate[0]] = floor
        g.O[ap[1]][ap[0]] = liquid
        g.O[gate[1]][gate[0]] = liquid
        g.raise_to[ap] = floor
        g.raise_to[gate] = floor
        g.gimmicks.append((gid, kind, [ap, gate], [sw]))
        g.locked.add(ap)
        g.locked.add(gate)
        g.must_extra.append(stand)
        far = inner
    elif kind == 'GAZE':
        # 視線の石像：gate に南等 OUT_OF[side] 向きの石像。カメラを横へ回して壊す
        g.O[gate[1]][gate[0]] = 'E'
        g.gimmicks.append((gid, kind, [gate], [gate]))
        g.gimmick_extra[gid] = [ox, oy]
        g.must_extra.append(ap)
        far = inner
    else:
        g.O[gate[1]][gate[0]] = GIMMICK_CH[kind]
        g.gimmicks.append((gid, kind, [gate], [sw] if sw else [gate]))
        g.must_extra.append(ap)
        far = inner
    rx, ry = max(far, key=lambda c: abs(c[0] - gate[0]) + abs(c[1] - gate[1]))
    pickup(g, rx, ry, reward[0], reward[1])
    g.locked.add((rx, ry))
    g.locked.add(gate)
    room = set(allc) | ({sw, sw_mid} if sw else set())
    if kind == 'SEESAW':
        room |= {(ap[0] + oy, ap[1] + ox), (ap[0] - oy, ap[1] - ox)}
    g.pockets.append({'gid': gid, 'kind': kind, 'cells': room - shared, 'item': len(g.pickups) - 1, 'liquid': liquid, 'gate': gate})
    return gid

def north_alcove(g, cx, cy):
    """手前（南）の高い崖の裏に隠れた北向きの小さなくぼみ。カメラを回すと見える。"""
    if not all(g.inside(cx + dx, cy + dy) for dx in (-2, -1, 0, 1, 2) for dy in (-1, 0, 1, 2)):
        return
    if any((cx + dx, cy + dy) in g.reserved for dx in range(-2, 3) for dy in range(-1, 3)):
        return
    base = min(5, max(1, g.H[cy][cx]))
    # 南側の高い崖壁
    for dx in (-1, 0, 1):
        g.H[cy + 1][cx + dx] = min(8, base + 3)
        g.O[cy + 1][cx + dx] = '.'
        g.reserved.add((cx + dx, cy + 1))
    # 崖の北側のくぼみ床（まわりと 0〜1段差で出入りできる）
    for dy in (-1, 0):
        for dx in (-1, 0, 1):
            g.H[cy + dy][cx + dx] = base
            g.O[cy + dy][cx + dx] = '.'
            g.reserved.add((cx + dx, cy + dy))
    g.must_extra.append((cx, cy))

def barrier(g, x, kind, gate_y, ch):
    """西の細い帯を、縦の川（水か溶岩）で切り離す。gate_y の所だけ仕掛けで渡れる。帯の中の出口は仕掛けを開けるまで行けない。"""
    for y in range(g.h):
        for xx in (x, x + 1):
            if y == gate_y:
                continue
            g.O[y][xx] = ch
            g.H[y][xx] = max(0, g.H[y][xx])
            g.reserved.add((xx, y))
            g.hedge.add((xx, y))
    gid = '%s:%d' % (g.name, len(g.gimmicks))
    h = g.H[gate_y][x + 2]
    if kind == 'TARGET':
        h = max(4, min(6, h))
        for y in range(g.h):
            for bx in (x - 1, x + 2):
                if g.inside(bx, y) and g.H[y][bx] >= 0 and g.H[y][bx] < h and (bx, y) not in g.reserved:
                    g.H[y][bx] = h
        for xx in (x - 1, x, x + 1, x + 2):
            if g.H[gate_y][xx] < h or xx in (x, x + 1):
                g.H[gate_y][xx] = h
    for xx in range(x - 3, x + 4):
        if kind != 'TARGET' or xx in (x, x + 1, x - 1, x + 2):
            g.H[gate_y][xx] = h
        g.O[gate_y][xx] = '.'
        g.reserved.add((xx, gate_y))
    if kind == 'TARGET':
        g.O[gate_y][x] = '~'
        g.O[gate_y][x + 1] = '~'
        tgt = (x - 3, gate_y - 2)
        g.H[tgt[1]][tgt[0]] = h
        g.O[tgt[1]][tgt[0]] = 'Q'
        protect(g, [tgt])
        g.gimmicks.append((gid, kind, [(x, gate_y), (x + 1, gate_y)], [tgt]))
    else:
        g.O[gate_y][x + 1] = GIMMICK_CH[kind]
        g.gimmicks.append((gid, kind, [(x + 1, gate_y)], [(x + 1, gate_y)]))
    g.must_extra.append((x + 3, gate_y))
    g.locked |= {(xx, yy) for xx in range(0, x) for yy in range(g.h)}
    g.locked |= {(x, gate_y), (x + 1, gate_y)}
    return gid

def boss(g, x, y, name):
    """ボスの居場所。ボスはここに現れて動く（倒したあとは何もない）。
    2026-11-26：高低差を増やしたので、ボスのまわり（半径4マス）は同じ高さの床にする（物は残す）。"""
    disc = [(xx, yy) for xx, yy in g.cells() if math.hypot(xx - x, yy - y) <= 4.2]
    hs = sorted(g.H[yy][xx] for xx, yy in disc if g.H[yy][xx] >= 0)
    if hs:
        h = hs[len(hs) // 2]
        for xx, yy in disc:
            if g.H[yy][xx] >= 0:
                g.H[yy][xx] = h
    g.O[y][x] = '.'
    g.reserved.add((x, y))
    g.bosses.append((x, y, name, BOSS_TINT.get(name, '9a968e')))
    g.must_extra.append((x, y))

def merchant(g, x, y, shop):
    """商人。前（南）に立って F でお店が開く。"""
    g.O[y][x] = 'M'
    protect(g, [(x, y)])
    g.O[y + 1][x] = '.'
    g.reserved.add((x, y + 1))
    g.must_extra.append((x, y + 1))
    g.merchants.append((x, y, shop))

def plaza(g, cx, cy, rx=4, ry=3, paving=False, fire=True):
    h = flatten(g, cx - rx, cy - ry, cx + rx, cy + ry)
    for y in range(cy - ry, cy + ry + 1):
        for x in range(cx - rx, cx + rx + 1):
            g.reserved.add((x, y))
            if paving:
                g.O[y][x] = 's'
    g.pads.append((cx - rx, cy - ry, cx + rx, cy + ry))
    if fire:
        g.open_flat = True   # たき火の広場のあるエリア（休憩所・町）
        g.O[cy][cx] = 'C'
        g.campfire = (cx, cy)
        g.O[cy + 1][cx] = '.' if not paving else 's'
        g.must_extra.append((cx, cy + 1))
    return h

def loot(g, seed, n, table=None):
    """拾いもの（お金・素材・道具）を、たどり着ける所にばらまく。"""
    table = table or LOOT[g.region]
    rng = random.Random(seed)
    hub = hub_of(g)
    passable = {hub}
    q = deque([hub])
    while q:
        cx, cy = q.popleft()
        for nx, ny in g.nb(cx, cy):
            if (nx, ny) not in passable and g.H[ny][nx] >= 0 and g.O[ny][nx] not in '~_L' and (nx, ny) not in g.hedge:
                passable.add((nx, ny))
                q.append((nx, ny))
    free = [(x, y) for x, y in g.cells() if g.O[y][x] in '.Fgs' and (x, y) not in g.reserved and g.H[y][x] >= 0
            and (x, y) not in g.locked and (x, y) in passable]
    rng.shuffle(free)
    placed = []
    for c in free:
        if len(placed) >= n:
            break
        if all(abs(c[0] - p[0]) + abs(c[1] - p[1]) > 6 for p in placed):
            kind, amount = table[(len(placed) + seed) % len(table)]
            pickup(g, c[0], c[1], kind, amount)
            placed.append(c)

# 地方ごとの拾いもの（品物の id と数）
LOOT = {
    'はじまりの地': [('money', 10), ('herb', 2), ('wood', 2), ('potion', 1), ('hide', 2), ('scrap', 2)],
    '山岳': [('iron_ore', 2), ('snow', 2), ('money', 15), ('potion', 1), ('bone', 2), ('arrow', 10)],
    '草原': [('herb', 3), ('scale', 2), ('money', 15), ('potion', 1), ('wood', 2), ('arrow', 10)],
    '廃城': [('old_steel', 2), ('silver', 1), ('money', 20), ('potion_m', 1), ('scrap', 3), ('ether', 1)],
    '溶岩': [('obsidian', 2), ('fire_stone', 2), ('money', 20), ('potion_m', 1), ('bomb', 2)],
    '神秘の塔': [('star_shard', 1), ('silver', 2), ('money', 30), ('potion_m', 1), ('ether', 1)],
    '霧の谷': [('mist_moss', 2), ('dark_shard', 1), ('money', 25), ('potion_m', 1), ('ether', 1), ('arrow', 10)],
}

# 地方ごとの敵の種類（EnemyKind.Kind の名前）
REGION_ENEMIES = {
    'はじまりの地': ['WEAK', 'MELEE', 'SHOOTER'],
    '山岳': ['MELEE', 'CHARGER', 'LOBBER', 'FLYER', 'SPEAR', 'WASP'],
    '草原': ['WEAK', 'CHARGER', 'SHADOW', 'LOBBER', 'BEETLE', 'WASP'],
    '廃城': ['SHIELD', 'GHOST', 'SPEAR', 'MAGE', 'MIMIC', 'SHOOTER'],
    '溶岩': ['BOMBER', 'FLYER', 'SHIELD', 'BEETLE', 'MIMIC', 'SHOOTER'],
    '神秘の塔': ['SHADOW', 'GHOST', 'MAGE', 'SPEAR', 'FLYER', 'SHIELD'],
    '霧の谷': ['WOLF', 'DARK_KNIGHT', 'GHOST', 'WOLF', 'SHADOW', 'LOBBER'],   # 2026-11-26：狼と黒騎士
}
FLAT_KINDS = {'CHARGER'}   # 段差を登らない敵（4×4の平地を作る）。2026-11-25 夜からイノシシだけ
DIR_NAMES = ['RIGHT', 'DOWN', 'LEFT', 'UP']

def spawn(g, seed, n, kinds=None):
    """敵を n 体置く。出口・たき火・仕掛けから離れた、たどり着ける所。敵どうしは最遠点配置で広く離す。"""
    kinds = kinds or REGION_ENEMIES[g.region]
    rng = random.Random(seed)
    exits = [c for e in g.exits for c in exit_cells(g.name, *e[1:4])]
    fire = getattr(g, 'campfire', None)
    cand = [(x, y) for x, y in g.cells() if 2 <= x < g.w - 2 and 2 <= y < g.h - 2]
    rng.shuffle(cand)
    cx, cy = (g.w - 1) * 0.5, (g.h - 1) * 0.5
    placed = 0
    for i in range(n):
        kind = kinds[(i + seed) % len(kinds)]
        valid = []
        for (x, y) in cand:
            if g.O[y][x] not in '.Fgs' or (x, y) in g.reserved or (x, y) in g.locked or g.H[y][x] < 0:
                continue
            if min(max(abs(x - ex), abs(y - ey)) for ex, ey in exits) < 4:
                continue
            if fire and max(abs(x - fire[0]), abs(y - fire[1])) < 5:
                continue
            if any(max(abs(x - ex), abs(y - ey)) < 4 for ex, ey, *_ in g.enemies):
                continue
            if any(max(abs(x - bx), abs(y - by)) < 7 for bx, by, *_ in g.bosses):
                continue
            if kind in FLAT_KINDS:
                sq = [(xx, yy) for xx in range(x - 2, x + 2) for yy in range(y - 2, y + 2)]
                if any(not g.inside(*c) or c in g.reserved or c in g.locked or c in g.hedge or g.O[c[1]][c[0]] in '~_L'
                       or g.H[c[1]][c[0]] < 0 for c in sq):
                    continue
                hs = [g.H[c[1]][c[0]] for c in sq]
                if max(hs) - min(hs) > 1:
                    continue
            valid.append((x, y))
        if not valid:
            continue
        if g.enemies:
            x, y = max(valid, key=lambda c: (
                min(math.hypot(c[0] - ex, c[1] - ey) for ex, ey, *_ in g.enemies),
                min(math.hypot(c[0] - ex, c[1] - ey) for ex, ey in exits) * 0.1
            ))
        else:
            x, y = max(valid, key=lambda c: math.hypot(c[0] - cx, c[1] - cy))
        if kind in FLAT_KINDS:
            pad(g, x, y, 2)
        enemy(g, x, y, kind, DIR_NAMES[(x + y) % 4])
        placed += 1
    if placed < n:
        print('  敵を置けなかった:', g.name, n - placed)

def region_field(name, seed, base, amp, mesa_n=3, fine=1.5, tilt=(0.0, 0.0), pre=None):
    g = field(name, seed, base, amp, fine=fine, tilt=tilt)
    if pre:
        pre(g)   # 仕掛け・たき火などを先に置く（高台がかぶらないように）
    if g.theme == 'mountain':
        mesas(g, mesa_n + 1, seed + 1, rise=MESA_RISE, r=(2, 4))
    elif g.theme == 'castle':
        mesas(g, max(1, mesa_n), seed + 1, rise=MESA_RISE, r=(2, 3.5))
    else:
        mesas(g, mesa_n + (1 if mesa_n > 0 else 0), seed + 1, rise=MESA_RISE, r=(2, 3.5))
    return g

def dress(g, seed):
    """地方の飾りを足し、出口の前を平らにする。"""
    if g.theme == 'grass':
        grass_patches(g, seed + 5)
    if g.theme == 'castle':
        ruins(g, max(1, g.w * g.h // 200), seed + 6)
    if g.theme == 'mist':
        grass_patches(g, seed + 5, threshold=0.66)   # 霧の谷の背の高い草
    scatter_theme(g, seed + 7)
    flatten_exits(g)


def area(name, seed, base, amp, mesa_n=2, fine=1.4, tilt=(0.0, 0.0), pre=None, enemies=4, loot_n=3, after=None):
    """地方のふつうのエリア：ノイズの地形・高台・仕掛け（pre）・飾り・敵・拾いもの。"""
    g = region_field(name, seed, base, amp, mesa_n=mesa_n, fine=fine, tilt=tilt, pre=pre)
    if after:
        after(g)
    dress(g, seed)
    spawn(g, seed + 3, enemies)
    loot(g, seed + 2, loot_n)
    return g

def carve_rest(g, cx, cy, rx, ry, keep_cells=()):
    """休憩所をせまくする（2026-11-25 夜の2回目の直し）。たき火の広場のまわりと、出口へ向かう3マスの道だけを残し、
    ほかは島の外（深い谷）にする。歩ける所が小さな台地になり、迷わずに次へ進める。"""
    keep = set(keep_cells)
    g.rest_shape = (rx, ry)   # 広げたあとにもう一度せまくするのに使う
    n = value_noise(g.seed * 5 + 9, 2.5)
    for x, y in g.cells():
        if math.hypot((x - cx) / (rx + 1.2), (y - cy) / (ry + 1.2)) + 0.3 * (n(x, y) - 0.5) <= 1.0:
            keep.add((x, y))
    for e in g.exits:
        cells = exit_cells(g.name, e[1], e[2], e[3])
        dx, dy = INWARD[e[1]]
        mx, my = cells[len(cells) // 2]
        x, y = mx, my
        # 出口から内側へ、広場の中心と同じ列（行）まで進む
        while (dx != 0 and x != cx) or (dy != 0 and y != cy):
            for k in (-1, 0, 1):
                keep.add((x + k * abs(dy), y + k * abs(dx)))
            x += dx; y += dy
        # そこから広場の中心へ
        sx = 0 if x == cx else (1 if cx > x else -1)
        sy = 0 if y == cy else (1 if cy > y else -1)
        while (x, y) != (cx, cy):
            for k in (-1, 0, 1):
                for j in (-1, 0, 1):
                    keep.add((x + k, y + j))
            x += sx; y += sy
        for c in cells:
            keep.add(c)
            # 着いた所（出口の1マス内側）から歩き出せるように、出口の幅のまま2マス入る
            keep.add((c[0] + dx, c[1] + dy))
            keep.add((c[0] + 2 * dx, c[1] + 2 * dy))
    for x, y in g.cells():
        if (x, y) not in keep:
            g.H[y][x] = -1
            g.O[y][x] = '.'
    return keep

def clear_void(g):
    """島の外のマスには物を置かない（飾りをまいた後に消す）。"""
    for x, y in g.cells():
        if g.H[y][x] < 0:
            g.O[y][x] = '.'

def rest(name, seed, base, amp, cx, cy, mx, my, shop=None, paving=False, enemies=0, rx=3, ry=2):
    """休憩所：たき火の広場と旅の商人。2026-11-25 夜（2回目の直し）から、せまくして敵を置かない。"""
    def _pre(g):
        plaza(g, cx, cy, rx=rx, ry=ry, paving=paving)
        if shop:
            merchant(g, mx, my, shop)
    g = region_field(name, seed, base, amp, mesa_n=0, fine=1.0, pre=_pre)
    carve_rest(g, cx, cy, rx, ry, keep_cells=[(x, y) for x, y in g.cells() if g.O[y][x] == 'M'] +
               [(mx + i, my + j) for i in (-1, 0, 1) for j in (-1, 0, 1, 2)] if shop else [])
    dress(g, seed)
    clear_void(g)
    spawn(g, seed + 3, enemies)
    loot(g, seed + 2, 2)
    return g

# ---------------------------------------------------------------- はじまりの町（前の野営地。2026-11-25 に町へ作り替えた）
def make_town():
    g = new_area('town', 601)
    n = value_noise(611, 5)
    for x, y in g.cells():
        g.H[y][x] = 1 + (1 if n(x, y) > 0.75 else 0)
    plaza(g, 12, 10, rx=5, ry=3, paving=True)
    for (x0, y0, x1, y1) in [(2, 2, 6, 5), (16, 2, 21, 5), (7, 15, 10, 17), (18, 15, 21, 17)]:
        flatten(g, x0 - 1, y0 - 1, x1 + 1, y1 + 1, 1)
        for x in range(x0, x1 + 1):
            for y in range(y0, y1 + 1):
                g.O[y][x] = 'H'
        protect(g, [(x, y) for x in range(x0 - 1, x1 + 2) for y in range(y0 - 1, y1 + 2)])
        for x in range(x0 - 1, x1 + 2):
            for y in range(y0 - 1, y1 + 2):
                if g.O[y][x] != 'H':
                    g.O[y][x] = '.'
    flatten(g, 3, 12, 5, 14, 1)
    g.O[13][4] = 'O'   # 井戸
    protect(g, [(4, 13)])
    merchant(g, 8, 7, 'tool')     # 道具屋
    merchant(g, 12, 7, 'weapon')  # 武器屋
    merchant(g, 16, 7, 'smith')   # 鍛冶屋
    pickup(g, 9, 12, 'money', 15)
    pickup(g, 15, 12, 'potion', 2)
    flatten_exits(g)
    for x, y in g.cells():
        if (x in (0, 23) or y in (0, 19)) and (x, y) not in g.reserved:
            g.O[y][x] = g.rng.choice('TPTB')
    scatter_theme(g, 607, avoid=lambda x, y: g.O[y][x] == 's')
    g.start = (12, 11)
    return g

# ---------------------------------------------------------------- 霧見の宿場（2026-11-27）
def make_gr_t():
    g = new_area('gr_t', 881)
    n = value_noise(887, 5)
    for x, y in g.cells():
        g.H[y][x] = 1 + (1 if n(x, y) > 0.78 else 0)
    plaza(g, 10, 7, rx=4, ry=2, paving=True)
    for (x0, y0, x1, y1) in [(3, 1, 6, 3), (14, 1, 17, 3), (3, 10, 6, 12), (13, 10, 17, 12)]:
        flatten(g, x0 - 1, y0 - 1, x1 + 1, y1 + 1, 1)
        for x in range(x0, x1 + 1):
            for y in range(y0, y1 + 1):
                g.O[y][x] = 'H'
        protect(g, [(x, y) for x in range(x0 - 1, x1 + 2) for y in range(y0 - 1, y1 + 2)])
        for x in range(x0 - 1, x1 + 2):
            for y in range(y0 - 1, y1 + 2):
                if g.inside(x, y) and g.O[y][x] != 'H':
                    g.O[y][x] = '.'
    flatten(g, 9, 11, 11, 12, 1)
    g.O[12][10] = 'O'   # 井戸
    protect(g, [(10, 12)])
    merchant(g, 8, 4, 'inn')      # 宿場のよろず屋（2026-11-27）
    merchant(g, 12, 4, 'weapon')  # 武器屋
    pickup(g, 16, 7, 'money', 15)
    flatten_exits(g)
    for x, y in g.cells():
        if (x in (0, g.w - 1) or y in (0, g.h - 1)) and (x, y) not in g.reserved:
            g.O[y][x] = g.rng.choice('TPTB')
    scatter_theme(g, 889, avoid=lambda x, y: g.O[y][x] == 's')
    return g

# ---------------------------------------------------------------- はじまりの地
def make_rocks():
    def _pre(g):
        pocket(g, 'CRACK', 15, 12, 17, 14, 'W', ('money', 15))
        pocket(g, 'PLATE', 7, 2, 9, 4, 'S', ('bomb', 2))   # 押し板に鉄球を置くと鉄格子が上がる（2026-11-26）
    def _after(g):
        scatter(g, [('R', 6), ('B', 2), ('P', 1)], 0.10, 7)
    return area('rocks', 5, 1.0, 3.5, mesa_n=2, fine=1.6, pre=_pre, after=_after, enemies=4, loot_n=3)

def make_hills():
    def _pre(g):
        river(g, [(13, 0), (11, 9), (14, 17), (12, 25)], '~', 0.7, gaps=(10, 34), bridge='=')
        pocket(g, 'LEVER', 18, 18, 20, 20, 'W', ('potion_m', 1))
    def _after(g):
        loot(g, 97, 1, [('sword_bronze', 1)])
    return area('hills', 9, 0.6, 2.6, mesa_n=2, fine=1.4, pre=_pre, after=_after, enemies=5, loot_n=3)

def make_forest():
    g = new_area('forest', 13)
    nb = value_noise(131, 9)
    noise_heights(g, lambda x, y: 2.0 + 2.0 * nb(x, y) + (17 - y) / 17.0 * 1.0, fine=1.3)
    # 西の台地（崖で囲まれた高い所、5〜6段）。北東の階段からだけ登れる
    for x, y in g.cells():
        if x < 7 and 2 <= y < 13:
            g.H[y][x] = 6
    for y in range(2, 13):
        g.H[y][7] = min(g.H[y][7], 3)
    relax(g, lambda x, y: x >= 7)
    stair(g, [(11, 1), (10, 1), (9, 1), (8, 1), (7, 1), (6, 1), (5, 2)])
    g.H[1][5] = 6
    pickup(g, 3, 6, 'ball_heavy', 1)   # 台地の上の宝箱（重い鉄球。武器屋でも売っている）
    protect(g, [(x, y) for x in range(7) for y in range(2, 13)])
    scatter(g, [('P', 4), ('T', 3), ('B', 1)], 0.14, 17)
    flatten_exits(g)
    spawn(g, 15, 4, ['MELEE', 'SHOOTER', 'WEAK', 'MELEE'])
    loot(g, 14, 3)
    return g

# ---------------------------------------------------------------- 山岳
def make_mt_1():
    def _pre(g):
        pocket(g, 'CRACK', 3, 3, 5, 5, 'S', ('iron_ore', 4))
        pocket(g, 'PILLAR', 15, 11, 17, 13, 'N', ('potion_m', 1))
    return area('mt_1', 201, 1.5, 3.5, mesa_n=3, pre=_pre, enemies=4)

def make_mt_2():
    return rest('mt_2', 211, 2.5, 2.0, 8, 9, 6, 7, shop='山岳')

def make_mt_3():
    def _pre(g):
        barrier(g, 4, 'TARGET', 13, '~')
    return area('mt_3', 221, 2.5, 3.5, mesa_n=2, pre=_pre, enemies=4)

def make_mt_4():
    def _pre(g):
        pocket(g, 'VINES', 26, 3, 28, 5, 'W', ('arrow_iron', 10))
        pocket(g, 'SEESAW', 18, 7, 20, 9, 'S', ('iron_ore', 4))
        north_alcove(g, 10, 7)
    return area('mt_4', 231, 3.0, 3.0, mesa_n=4, tilt=(0.0, -1.0), pre=_pre, enemies=5, loot_n=4)

def make_mt_5():
    g = field('mt_5', 241, 2.0, 1.0, fine=0.8)
    g.open_flat = True
    for x, y in g.cells():
        if 5 <= x <= 18 and 2 <= y <= 8:
            g.H[y][x] = 7   # 巨人の岩棚（まわりより4段以上高い）
        elif g.H[y][x] > 3:
            g.H[y][x] = 3
    stair(g, [(3, 15), (3, 14), (3, 13), (3, 12), (3, 11), (3, 10), (3, 9), (3, 8), (4, 8), (5, 8)])
    protect(g, [(x, y) for x in range(5, 19) for y in range(2, 9)])
    boss(g, 12, 5, '岩転がしの巨人')
    for x, y in g.cells():
        if (x, y) not in g.reserved and g.O[y][x] == '.' and random.Random(x * 99 + y).random() < 0.05 and y > 10:
            g.O[y][x] = 'R'
    flatten_exits(g); loot(g, 242, 2); return g

def make_mt_x():
    g = field('mt_x', 251, 2.0, 1.0, fine=0.6)
    g.open_flat = True
    for x, y in g.cells():
        if math.hypot((x - 9) / 8.5, (y - 7) / 6.5) > 1.0:
            g.O[y][x] = 'R'
    boss(g, 6, 7, '岩窟のぬし')
    flatten_exits(g); loot(g, 252, 2, [('iron_ore', 4), ('money', 25)]); return g

# ---------------------------------------------------------------- 草原
def make_gr_1():
    def _pre(g):
        pocket(g, 'CRACK', 3, 10, 5, 12, 'N', ('money', 20))
        pocket(g, 'PLATE', 18, 11, 20, 13, 'W', ('herb', 4))
        pocket(g, 'DRAIN', 6, 2, 8, 4, 'E', ('scale', 3))
        river(g, [(15, 0), (14, 8), (16, 15)], '~', 0.7, gaps=(12,), bridge='=')
    return area('gr_1', 301, 0.8, 2.4, mesa_n=2, fine=1.3, pre=_pre, enemies=4)

def make_gr_2():
    return rest('gr_2', 311, 1.0, 1.2, 8, 11, 6, 9, shop='草原')

def make_gr_3():
    def _pre(g):
        pocket(g, 'THORNS', 2, 2, 4, 4, 'S', ('potion_m', 2))
        pocket(g, 'SEESAW', 1, 11, 3, 13, 'N', ('potion_m', 1))
    def _after(g):
        grass_patches(g, 329, threshold=0.55, ch='F')
    return area('gr_3', 321, 1.2, 2.6, mesa_n=2, pre=_pre, after=_after, enemies=4)

def make_gr_4():
    def _pre(g):
        pocket(g, 'TARGET', 5, 27, 7, 29, 'N', ('skill_book', 1))
        north_alcove(g, 7, 15)
    def _after(g):
        grass_patches(g, 338, threshold=0.5)
    return area('gr_4', 331, 1.0, 2.2, mesa_n=3, pre=_pre, after=_after, enemies=5, loot_n=4)

def make_gr_5():
    g = field('gr_5', 341, 0.8, 1.2, fine=0.8, scale=12)
    g.open_flat = True
    boss(g, 14, 10, '草むらの大蛇')
    for x, y in g.cells():
        if (x, y) in g.reserved or g.O[y][x] != '.':
            continue
        d = math.hypot((x - 13) / 10.0, (y - 10) / 8.0)
        r = random.Random(x * 131 + y * 7).random()
        if d < 1.0 and r < 0.7:
            g.O[y][x] = 'g'
        elif d >= 1.0 and r < 0.25:
            g.O[y][x] = random.Random(x + y * 57).choice('TBTF')
    flatten_exits(g); loot(g, 342, 2); return g

# ---------------------------------------------------------------- 廃城
def make_cs_1():
    def _pre(g):
        pocket(g, 'VINES', 16, 6, 18, 8, 'W', ('elixir', 1))
        pocket(g, 'LEVER', 3, 3, 5, 5, 'S', ('old_steel', 3))
    return area('cs_1', 401, 1.0, 2.2, mesa_n=2, fine=1.2, pre=_pre, enemies=4)

def make_cs_2():
    return rest('cs_2', 411, 1.5, 1.5, 9, 9, 11, 7, shop='廃城', paving=True)

def make_cs_3():
    def _pre(g):
        pocket(g, 'CRACK', 3, 10, 5, 12, 'E', ('silver', 4))
        pocket(g, 'PILLAR', 10, 2, 12, 4, 'S', ('old_steel', 3))
    return area('cs_3', 421, 1.5, 2.6, mesa_n=2, pre=_pre, enemies=4)

def make_cs_4():
    def _pre(g):
        pocket(g, 'THORNS', 27, 3, 29, 5, 'W', ('potion_l', 1))
        north_alcove(g, 16, 4)
    return area('cs_4', 431, 1.5, 2.6, mesa_n=3, pre=_pre, enemies=5, loot_n=4)

def make_cs_5():
    g = field('cs_5', 441, 1.0, 0.5, fine=0.4)
    g.open_flat = True
    flatten(g, 2, 1, 21, 18, 1)
    for x in range(2, 22):
        for y in range(1, 19):
            edge = x in (2, 21) or y in (1, 18)
            if edge and not (y == 18 and 10 <= x <= 15):
                g.O[y][x] = 'W'
            elif x in (3, 4, 19, 20) or y == 2:
                g.H[y][x] = 3   # 崩れた壁の上（高い通り道）
                g.O[y][x] = '.'
            else:
                g.O[y][x] = 's'
    for y in range(5, 16, 4):
        for x in (8, 15):
            g.O[y][x] = 'I'
    stair(g, [(7, 16), (6, 16), (5, 16), (4, 16)])
    stair(g, [(16, 16), (17, 16), (18, 16), (19, 16)])
    for y in range(17, 18):
        for x in range(3, 21):
            if g.H[y][x] > 1:
                g.H[y][x] = 1
                g.O[y][x] = 's'
    boss(g, 12, 6, '廃城の主')
    flatten_exits(g); loot(g, 442, 2); return g

# ---------------------------------------------------------------- 溶岩
def make_lv_1():
    def _pre(g):
        pocket(g, 'CRACK', 13, 3, 15, 5, 'W', ('fire_stone', 3))
        pocket(g, 'BRITTLE', 3, 3, 5, 5, 'S', ('obsidian', 2))   # もろい壁は爆弾で崩れる
        river(g, [(0, 10), (6, 9), (12, 11), (17, 9)], 'L', 0.6, gaps=(5, 22))
    return area('lv_1', 501, 1.5, 2.6, mesa_n=1, pre=_pre, enemies=4)

def make_lv_2():
    return rest('lv_2', 511, 2.0, 1.2, 9, 9, 11, 7, shop='溶岩', rx=2, ry=2)

def make_lv_3():
    def _pre(g):
        pocket(g, 'THORNS', 11, 2, 13, 4, 'S', ('skill_book', 1))
        pocket(g, 'PILLAR', 2, 1, 4, 3, 'E', ('fire_stone', 3))
        river(g, [(4, 10), (8, 12), (12, 11), (15, 13)], 'L', 0.6, gaps=(6, 18))
    return area('lv_3', 521, 1.5, 2.6, mesa_n=1, pre=_pre, enemies=4)

def make_lv_4():
    def _pre(g):
        barrier(g, 4, 'VINES', 10, 'L')
        north_alcove(g, 18, 4)
        river(g, [(10, 6), (16, 8), (22, 6), (30, 8)], 'L', 0.6, gaps=(4, 14, 26))
    return area('lv_4', 531, 2.0, 3.0, mesa_n=3, pre=_pre, enemies=5, loot_n=4)

def make_lv_5():
    g = field('lv_5', 541, 4.0, 0.6, fine=0.4)
    g.open_flat = True
    for x, y in g.cells():
        d = math.hypot((x - 12) / 10.0, (y - 10) / 8.0)
        if d < 1.0:
            g.H[y][x] = 1
            if 0.5 < d < 0.7:
                g.O[y][x] = 'L'   # 低い所を囲む溶岩の輪（ボスで満ち引きする所）
    for k, (ix, iy) in enumerate([(6, 6), (18, 6), (6, 14), (18, 14)]):
        for x, y in g.cells():
            if math.hypot(x - ix, y - iy) < 1.8:
                g.H[y][x] = 3 + k % 2
                g.O[y][x] = '.'
    for (x0, y0, x1, y1) in [(11, 0, 13, 6), (11, 14, 13, 19), (0, 9, 6, 11), (18, 9, 23, 11)]:
        for x in range(x0, x1 + 1):
            for y in range(y0, y1 + 1):
                if g.O[y][x] == 'L':
                    g.O[y][x] = '.'
    relax(g)
    stair(g, [(3, 6), (4, 6), (5, 6), (6, 6)])
    stair(g, [(21, 6), (20, 6), (19, 6), (18, 6)])
    boss(g, 12, 10, '満ち引きする溶岩')
    flatten_exits(g); loot(g, 542, 2); return g

def make_lv_x():
    g = field('lv_x', 551, 2.0, 0.8, fine=0.6)
    g.open_flat = True
    for x, y in g.cells():
        if math.hypot((x - 9) / 8.5, (y - 7) / 6.5) > 1.0:
            g.O[y][x] = 'R'
        elif math.hypot(x - 10, y - 3) < 1.6 or math.hypot(x - 11, y - 11) < 1.4:
            g.O[y][x] = 'L'
    boss(g, 5, 7, '溶岩洞のぬし')
    flatten_exits(g); loot(g, 552, 2, [('fire_stone', 4), ('potion_m', 2)]); return g

# ---------------------------------------------------------------- 神秘の塔
def make_tw_1():
    g = field('tw_1', 701, 1.0, 0.8, fine=0.5)
    plaza(g, 10, 11, rx=3, ry=2, paving=True)
    carve_rest(g, 10, 11, 3, 2)   # たき火のエリアはせまく、敵なし（2026-11-25 夜の2回目の直し）
    dress(g, 701)
    clear_void(g)
    loot(g, 702, 2)
    return g

def make_tw_2():
    g = field('tw_2', 711, 1.0, 0.0, fine=0.0)
    g.open_flat = True
    for x, y in g.cells():
        g.H[y][x] = 1
        g.O[y][x] = 'W' if x in (0, 19) or y in (0, 17) else 's'
    for x in range(4, 17, 4):
        for y in (4, 13):
            g.O[y][x] = 'I'
    boss(g, 7, 8, '双子（左）')
    boss(g, 12, 8, '双子（右）')
    flatten_exits(g); return g

def make_tw_3():
    """塔の最上階前：北のたき火の踊り場（H=1）から階段を上り、平らな H=8 のテラスで闇の騎士と戦う。南の出口は tower_top の門。"""
    g = field('tw_3', 721, 0.0, 0.0, fine=0.0)
    g.open_flat = True
    for x, y in g.cells():
        g.H[y][x] = -1
        g.O[y][x] = '.'
    # 北の入口と踊り場（tw_2 と高さ H=1 で接続）
    for y in range(0, 2):
        for x in range(8, 11):
            g.H[y][x] = 1
            g.O[y][x] = 's'
    for y in range(2, 4):
        for x in range(4, 16):
            g.H[y][x] = 1
            g.O[y][x] = 's'
    # たき火（西側の踊り場。南のマスが歩け、ボスから8マス以上離す）
    g.campfire = (5, 2)
    g.O[2][5] = 'C'
    g.reserved.add((5, 2))
    g.reserved.add((5, 3))
    g.must_extra.append((5, 3))
    # 既存の隠し品（star_shard×1）を東側の踊り場に引き継ぐ
    pickup(g, 14, 2, 'star_shard', 1)
    g.O[2][14] = 's'
    # 北からの大階段（H=1 → H=8、1段ずつ）
    for y in range(4, 10):
        h = y - 2
        for x in range(7, 13):
            g.H[y][x] = h
            g.O[y][x] = 's'
            g.reserved.add((x, y))
    # 平らな H=8 のテラス（広げたあとで 11×9 以上を十分確保）
    for y in range(10, 16):
        for x in range(3, 17):
            g.H[y][x] = 8
            g.O[y][x] = 's'
    for px, py in [(3, 10), (16, 10), (3, 15), (16, 15)]:
        g.O[py][px] = 'I'
        g.reserved.add((px, py))
    # 南の出口（tw_4 へ、tower_top の門）
    for y in range(16, 18):
        for x in range(8, 11):
            g.H[y][x] = 8
            g.O[y][x] = 's'
    for dx, dy in [(0, 0), (1, 0), (-1, 0), (0, 1), (0, -1), (2, 0), (-2, 0), (0, 2), (0, -2)]:
        g.reserved.add((9 + dx, 12 + dy))
    g.O[12][9] = 's'
    g.bosses.append((9, 12, '闇の王', BOSS_TINT.get('闇の王', '9a968e')))
    g.must_extra.append((9, 12))
    return g

def make_tw_4():
    g = field('tw_4', 731, 0.0, 0.0, fine=0.0)
    g.open_flat = True
    cx, cy = 9.5, 8.5
    for x, y in g.cells():
        d = math.hypot(x - cx, y - cy)
        if d < 7.6:
            g.H[y][x] = 8
            g.O[y][x] = 's'
            a = math.atan2(y - cy, x - cx)
            q = round(a / (math.pi / 4)) * (math.pi / 4)
            if 6.0 < d < 7.0 and abs(q - a) < 0.15:
                g.O[y][x] = 'I'
        else:
            g.H[y][x] = -1
    for y in range(0, 3):
        for x in range(8, 11):
            g.H[y][x] = 8
            g.O[y][x] = 's'
    boss(g, 9, 9, 'ブライト')
    return g

# ---------------------------------------------------------------- 寄り道のエリアと地方の印（2026-11-25 夜）
SEAL = {'山岳': 'seal_mt', '草原': 'seal_gr', '廃城': 'seal_cs', '溶岩': 'seal_lv'}

def seal(g):
    """地方の印を1つ置く。出口から遠く、高い所ほど選ばれる（探して登って取る）。仕掛けの奥には置かない。"""
    exits = [c for e in g.exits for c in exit_cells(g.name, *e[1:4])]
    taken = {(x, y) for x, y, _, _ in g.pickups}
    best, best_score = None, -1
    for x, y in g.cells():
        if not (2 <= x < g.w - 2 and 2 <= y < g.h - 2):
            continue
        if g.O[y][x] not in '.Fgs' or (x, y) in g.reserved or (x, y) in g.locked or (x, y) in taken or g.H[y][x] < 0:
            continue
        d = min(abs(x - ex) + abs(y - ey) for ex, ey in exits)
        score = d + g.H[y][x] * 2 + random.Random(g.seed * 7 + x * 31 + y).random()
        if score > best_score:
            best, best_score = (x, y), score
    pickup(g, best[0], best[1], SEAL[g.region], 1)
    g.reserved.add(best)

def side(name, seed, base, amp, mesa_n=3, fine=1.4, tilt=(0.0, 0.0), pre=None, after=None, enemies=5, loot_n=3):
    """寄り道のエリア：ふつうのエリアに、地方の印を1つ。敵は少し多い。"""
    def _after(g):
        if after:
            after(g)
        seal(g)
    return area(name, seed, base, amp, mesa_n=mesa_n, fine=fine, tilt=tilt, pre=pre, enemies=enemies, loot_n=loot_n, after=_after)

def make_mt_6():
    def _pre(g):
        river(g, [(4, 4), (9, 7), (15, 6), (19, 9)], '~', 0.9, gaps=(3, 12))
        pocket(g, 'CRACK', 13, 12, 15, 14, 'W', ('snow', 4))
        pocket(g, 'CRYSTAL', 17, 2, 19, 4, 'S', ('ether', 2))   # 水晶に魔法を当てると、足場がせり上がる
    return side('mt_6', 261, 2.0, 3.0, mesa_n=3, pre=_pre)

def make_mt_7():
    return side('mt_7', 271, 3.0, 3.5, mesa_n=3, tilt=(1.0, -1.0), enemies=4)

def make_mt_8():
    def _pre(g):
        pocket(g, 'VINES', 3, 3, 5, 5, 'E', ('potion_m', 2))
    return side('mt_8', 281, 2.5, 3.0, mesa_n=3, pre=_pre)

def make_gr_6():
    def _pre(g):
        river(g, [(2, 3), (8, 6), (13, 5), (20, 9)], '~', 0.9, gaps=(6, 17), bridge='=')
    def _after(g):
        grass_patches(g, 369, threshold=0.5)
    return side('gr_6', 361, 0.8, 2.2, mesa_n=2, pre=_pre, after=_after)

def make_gr_7():
    def _pre(g):
        pocket(g, 'THORNS', 11, 9, 13, 11, 'W', ('scale', 4))
        north_alcove(g, 8, 4)
    return side('gr_7', 371, 1.2, 2.6, mesa_n=3, pre=_pre, enemies=4)

def make_gr_8():
    def _pre(g):
        barrier(g, 4, 'THORNS', 9, '~')   # 西の帯の先が女王の巣（炎で茨を燃やす）
    def _after(g):
        grass_patches(g, 389, threshold=0.55, ch='F')
    return side('gr_8', 381, 1.0, 2.6, mesa_n=3, pre=_pre, after=_after, enemies=6, loot_n=4)

def make_gr_x():
    g = field('gr_x', 391, 1.0, 0.6, fine=0.5)
    g.open_flat = True
    for x, y in g.cells():
        d = math.hypot((x - 10) / 9.0, (y - 8) / 7.0)
        r = random.Random(x * 71 + y * 13).random()
        if d >= 1.0 and r < 0.6:
            g.O[y][x] = random.Random(x + y * 31).choice('TTBF')
        elif d < 1.0 and r < 0.25:
            g.O[y][x] = 'F'
    boss(g, 12, 7, '女王蜂')
    flatten_exits(g); loot(g, 392, 2, [('herb', 4), ('potion_m', 2)]); return g

def make_cs_6():
    def _pre(g):
        pocket(g, 'CRACK', 12, 3, 14, 5, 'S', ('silver', 3))
        pocket(g, 'CRYSTAL', 12, 10, 14, 12, 'W', ('money', 30))
        pocket(g, 'GAZE', 2, 6, 4, 8, 'E', ('silver', 3))
    return side('cs_6', 461, 1.0, 2.4, mesa_n=2, fine=1.2, pre=_pre)

def make_cs_7():
    def _pre(g):
        north_alcove(g, 8, 6)
    return side('cs_7', 471, 1.5, 3.0, mesa_n=3, pre=_pre, enemies=4)

def make_cs_8():
    def _pre(g):
        barrier(g, 4, 'VINES', 6, '~')   # 西の帯の先が宝物庫（剣でつたを斬る）
    return side('cs_8', 481, 1.0, 2.0, mesa_n=2, pre=_pre, enemies=4)

def make_cs_x():
    g = field('cs_x', 491, 1.0, 0.3, fine=0.3)
    g.open_flat = True
    flatten(g, 1, 1, 16, 12, 1)
    for x in range(1, 17):
        for y in range(1, 13):
            g.O[y][x] = 's'
    for x, y in [(4, 3), (13, 3), (4, 10), (13, 10)]:
        g.O[y][x] = 'I'
    boss(g, 9, 6, '宝箱の王')
    flatten_exits(g); loot(g, 492, 2, [('money', 35), ('silver', 3)]); return g

def make_lv_6():
    def _pre(g):
        pocket(g, 'THORNS', 9, 3, 11, 5, 'S', ('obsidian', 3))
        pocket(g, 'BRITTLE', 11, 10, 13, 12, 'W', ('potion_l', 1))
        pocket(g, 'DRAIN', 2, 4, 4, 6, 'E', ('obsidian', 3), liquid='L')
    return side('lv_6', 561, 1.5, 2.6, mesa_n=2, pre=_pre)

def make_lv_7():
    def _pre(g):
        river(g, [(3, 2), (7, 7), (6, 12), (10, 15)], 'L', 0.6, gaps=(5, 14))
    return side('lv_7', 571, 2.0, 3.0, mesa_n=2, pre=_pre, enemies=4)

def make_lv_8():
    return side('lv_8', 581, 2.0, 3.0, mesa_n=3, enemies=5)

def make_tw_5():
    g = field('tw_5', 741, 1.5, 1.5, fine=0.8)
    pocket(g, 'GAZE', 11, 3, 13, 5, 'W', ('star_shard', 1))
    mesas(g, 2, 742, rise=2, r=(2, 3))
    dress(g, 741)
    spawn(g, 744, 4)
    loot(g, 743, 3)
    return g

# ---------------------------------------------------------------- 霧の谷（2026-11-26 の4回目の直し）
# 主人公の村（灯りの村）があった谷。霧が濃く、枯れ木と暗い針葉樹。狼と黒騎士が出る。奥の村の跡に闇の王。
def make_mv_1():
    def _pre(g):
        river(g, [(0, 11), (6, 10), (12, 12), (17, 11), (21, 12)], '~', 0.7, gaps=(9, 30), bridge='=')
        pocket(g, 'CRACK', 16, 2, 18, 4, 'S', ('mist_moss', 3))
        pocket(g, 'GAZE', 2, 2, 4, 4, 'S', ('dark_shard', 2))
    return area('mv_1', 801, 1.5, 2.8, mesa_n=2, pre=_pre, enemies=5, loot_n=3)

def make_mv_2():
    """村へ続く谷（休憩所）：たき火と、霧の谷の商人。村の跡は、ここではなく mv_5（2026-12-27）。"""
    cx, cy, rx, ry = 8, 8, 4, 3
    def _pre(g):
        plaza(g, cx, cy, rx=rx, ry=ry)
        merchant(g, 10, 5, '霧の谷')
        for x, y, ch in [(4, 5, 'k'), (12, 5, 'P'), (4, 11, 'R'), (12, 11, 'k')]:
            g.O[y][x] = ch   # 谷の枯れ木と岩（広場の四すみ）
            protect(g, [(x, y)])
        protect(g, [(5, 10)])
    g = region_field('mv_2', 811, 2.0, 1.2, mesa_n=0, fine=1.0, pre=_pre)
    g.keep_pad = True
    carve_rest(g, cx, cy, rx, ry, keep_cells=[(x, y) for x in range(cx - rx - 1, cx + rx + 2) for y in range(cy - ry - 1, cy + ry + 2)])
    dress(g, 811)
    clear_void(g)
    loot(g, 813, 1)
    return g

def make_mv_3():
    def _pre(g):
        pocket(g, 'VINES', 11, 10, 13, 12, 'W', ('dark_shard', 2))
        pocket(g, 'SEESAW', 2, 1, 4, 3, 'E', ('mist_moss', 3))
    def _after(g):
        scatter(g, [('k', 3), ('P', 4)], 0.10, 823)   # 森は木が多い
    return area('mv_3', 821, 2.0, 2.6, mesa_n=2, pre=_pre, after=_after, enemies=5, loot_n=3)

def make_mv_4():
    def _pre(g):
        pocket(g, 'BRITTLE', 27, 2, 29, 4, 'S', ('potion_l', 1))
        river(g, [(0, 9), (8, 8), (15, 10), (24, 9), (31, 10)], '~', 0.8, gaps=(12, 34, 52), bridge='=')
    def _after(g):
        ruins(g, 2, 836)   # 沈んだ街道ぞいの崩れた建物
    return area('mv_4', 831, 1.5, 2.4, mesa_n=3, pre=_pre, after=_after, enemies=6, loot_n=4)

def make_mv_5():
    """忘却の古砦：ここでは北入口（H=1）の下ごしらえだけを行い、多段の古砦は広げたあとに fort_mv_5 が作る。"""
    g = field('mv_5', 841, 1.0, 0.0, fine=0.0)
    g.open_flat = True
    boss(g, 12, 16, 'らせん塔の番人')
    flatten_exits(g)
    return g

def make_mv_6():
    def _pre(g):
        pocket(g, 'CRYSTAL', 11, 2, 13, 4, 'S', ('mist_moss', 4))
        pocket(g, 'DRAIN', 2, 1, 4, 3, 'E', ('ether', 1))
        for x, y in g.cells():
            if math.hypot((x - 9) / 3.2, (y - 10) / 2.4) < 1.0 and (x, y) not in g.reserved:
                g.O[y][x] = '~'   # 霧の湖
                g.reserved.add((x, y))
    return area('mv_6', 861, 1.5, 2.2, mesa_n=1, pre=_pre, enemies=4, loot_n=3)

EDGE = {'NORTH': 'ExitDef.Edge.NORTH', 'EAST': 'ExitDef.Edge.EAST', 'SOUTH': 'ExitDef.Edge.SOUTH', 'WEST': 'ExitDef.Edge.WEST'}
DIRS = {'RIGHT': 'Vector2.RIGHT', 'DOWN': 'Vector2.DOWN', 'LEFT': 'Vector2.LEFT', 'UP': 'Vector2.UP'}

def vec(c):
    return 'Vector2i(%d, %d)' % c

def write_gd(g):
    a = AREAS[g.name]
    L = ['extends RefCounted',
         '## %s のデータ。tools/area_maps/gen.py が作ったもの（手で直すときは gen.py を直して作り直す）。' % a['title'],
         '',
         'const ID := "%s"' % g.name,
         'const TITLE := "%s"' % a['title'],
         'const REGION := "%s"' % REGION[g.name],
         'const THEME := "%s"' % a['theme'],
         'const ORIGIN := Vector2i(%d, %d)' % a['origin'],
         '## 広場（たき火・町・ボスの間）。広い平地があってよい',
         'const OPEN_FLAT := %s' % ('true' if g.open_flat else 'false')]
    if g.start:
        L.append('const START := Vector2i(%d, %d)' % g.start)
    L.append('const HEIGHTS := [')
    L += ['\t"%s",' % ''.join('.' if v < 0 else str(v) for v in row) for row in g.H]
    L.append(']')
    L.append('const OBJECTS := [')
    L += ['\t"%s",' % ''.join(row) for row in g.O]
    L.append(']')
    L.append('## [辺, from, to, 相手, 門の id, この側から門を開けられるか]')
    L.append('const EXITS := [')
    for e in g.exits:
        L.append('\t[%s, %d, %d, "%s", "%s", %s],' % (EDGE[e[1]], e[2], e[3], e[4], e[5], 'true' if e[6] else 'false'))
    L.append(']')
    L.append('## [マス, 向き, 種類, レベル（倒したボスの数は足す前）]')
    L.append('const ENEMIES := [')
    for x, y, d, k, lv in g.enemies:
        L.append('\t[Vector2i(%d, %d), %s, EnemyKind.Kind.%s, %d],' % (x, y, DIRS[d], k, lv))
    L.append(']')
    L.append('## [マス, 品物の id（ItemCatalog、お金は money）, 数]')
    L.append('const PICKUPS := [')
    for x, y, k, n in g.pickups:
        L.append('\t[Vector2i(%d, %d), "%s", %d],' % (x, y, k, n))
    L.append(']')
    L.append('## 商人 [マス, お店の id（Shop.NAMES）]。前（南）に立って F でお店が開く')
    L.append('const MERCHANTS := [')
    for x, y, shop in g.merchants:
        L.append('\t[Vector2i(%d, %d), "%s"],' % (x, y, shop))
    L.append(']')
    L.append('## 武器で開く仕掛け [id, 種類, ふさぐマス（的なら橋になる水のマス）, 武器を当てるマス, (開けたときの高さ), (閉じている間は鉤縄がかからないマス), (向き), (開けるまで取れない宝のマス)]')
    L.append('const GIMMICKS := [')
    for gid, kind, cells, trig in g.gimmicks:
        if kind in SCAFFOLD:
            raise SystemExit('下ごしらえの仕掛けが残っている: %s %s' % (gid, kind))
        parts = [[], ['%s' % vec(c) for c in g.guard.get(gid, [])]]
        if kind in RAISING:
            parts[0] = [str(g.raise_to[c]) for c in cells]
        elif gid in g.gimmick_extra:
            parts[0] = [str(v) for v in g.gimmick_extra[gid]]
        ds = ['[%s]' % ', '.join(v) for v in parts]
        if gid in g.dir_of or gid in g.prize_of:
            ds.append(vec(g.dir_of.get(gid, (0, 0))))
        if gid in g.prize_of:
            ds.append(vec(g.prize_of[gid]))
        while ds and ds[-1] == '[]':
            ds.pop()
        extra = ''.join(', ' + d for d in ds)
        L.append('\t["%s", "%s", [%s], [%s]%s],' % (gid, kind, ', '.join(vec(c) for c in cells), ', '.join(vec(c) for c in trig), extra))
    L.append(']')
    L.append('## ボスの居場所 [マス, 名前, 色]')
    L.append('const BOSSES := [')
    for x, y, name, tint in g.bosses:
        L.append('\t[Vector2i(%d, %d), "%s", Color("%s")],' % (x, y, name, tint))
    L.append(']')
    open(os.path.join(OUT, g.name + '.gd'), 'w', encoding='utf-8', newline='\n').write('\n'.join(L) + '\n')

def center_tw_3(g):
    """広げたあとの tw_3 で、H=8 の歩ける平らなテラスの中心に闇の騎士を置き直す。"""
    rows = [y for y in range(g.h) if sum(1 for x in range(g.w) if g.H[y][x] == 8 and g.O[y][x] not in BLOCK) >= 11]
    if not rows:
        raise SystemExit('tw_3 に H=8 の広いテラスがない')
    y0, y1 = min(rows), max(rows)
    xs = [x for x in range(g.w) if all(g.H[y][x] == 8 and g.O[y][x] not in BLOCK for y in range(y0, y1 + 1))]
    bx, by = (min(xs) + max(xs)) // 2, (y0 + y1) // 2
    _, _, name, tint = g.bosses[0]
    g.bosses = [(bx, by, name, tint)]
    # 念のためボス周囲 ±2 マスの床と歩行を確保
    for dx, dy in [(0, 0), (1, 0), (-1, 0), (0, 1), (0, -1), (2, 0), (-2, 0), (0, 2), (0, -2)]:
        g.H[by + dy][bx + dx] = 8
        g.O[by + dy][bx + dx] = 's'
    # 隠しものがボス周囲に重ならないよう確かめる
    g.pickups = [(px, py, k, n) for px, py, k, n in g.pickups if abs(px - bx) > 2 or abs(py - by) > 2]
    print('  塔の最上階前：テラス %dx%d・ボス (%d, %d)' % (max(xs) - min(xs) + 1, y1 - y0 + 1, bx, by))

def fort_mv_5(g):
    """忘却の古砦（mv_5）：北の入口（H=1）から南の聖域（H=6、5×5以上の平地）と見晴らし台（H=7）へ登る多段の古砦。"""
    w, h = g.w, g.h
    g.H = [[-1] * w for _ in range(h)]
    g.O = [['.'] * w for _ in range(h)]
    ex_cells = [c for e in g.exits for c in exit_cells(g.name, *e[1:4])]
    ex_x0 = min(x for x, _ in ex_cells)
    ex_x1 = max(x for x, _ in ex_cells)
    cx = (ex_x0 + ex_x1) // 2

    # 高さの段（北 H=1 → 南 H=7）。各段を十分な厚さにして BossPosts.along が3つの広い持ち場を拾えるようにする
    b1 = 5
    b2 = 10
    b3 = 15
    b4 = 20
    b5 = 24
    b6 = 31
    b7 = h - 2

    tiers = [
        (0, 2, ex_x0 - 2, ex_x1 + 2, 1),
        (2, b1, max(3, cx - 10), min(w - 4, cx + 10), 1),
        (b1 + 1, b2, max(2, cx - 14), min(w - 3, cx + 15), 2),
        (b2 + 1, b3, max(2, cx - 16), min(w - 3, cx + 14), 3),
        (b3 + 1, b4, max(3, cx - 13), min(w - 4, cx + 16), 4),
        (b4 + 1, b5, max(4, cx - 12), min(w - 5, cx + 12), 5),
        (b5 + 1, b6, max(4, cx - 13), min(w - 5, cx + 13), 6),
        (b6 + 1, b7, max(6, cx - 8), min(w - 7, cx + 7), 7),
    ]
    for y0, y1, x0, x1, lv in tiers:
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                g.H[y][x] = lv
                g.O[y][x] = 's' if lv >= 6 or abs(x - cx) <= 3 else '.'

    # 出口のマスを確実に H=1・石畳にする
    for x, y in ex_cells:
        for k in range(3):
            g.H[y + k][x] = 1
            g.O[y + k][x] = 's'

    # 非矩形の岩縁・崩れた砦の輪郭（中庭や聖域のコアは残す）
    def protected(x, y):
        if y <= b1 and ex_x0 - 2 <= x <= ex_x1 + 2:
            return True
        if abs(x - cx) <= 4 and y <= b7:
            return True
        if b5 + 1 <= y <= b6 and abs(x - cx) <= 7:
            return True
        return False

    rng = random.Random(8411)
    for y in range(2, b7 + 1):
        row_xs = [x for x in range(w) if g.H[y][x] >= 0]
        if not row_xs:
            continue
        lx, rx = row_xs[0], row_xs[-1]
        cut_l = int(1.5 + 2.5 * (0.5 + 0.5 * math.sin(y * 0.45)))
        cut_r = int(1.5 + 2.5 * (0.5 + 0.5 * math.cos(y * 0.40 + 0.7)))
        for x in range(lx, min(lx + cut_l, w)):
            if not protected(x, y):
                g.H[y][x] = -1
        for x in range(max(rx - cut_r + 1, 0), rx + 1):
            if not protected(x, y):
                g.H[y][x] = -1
        if y in (b1 + 1, b2 + 1, b3 + 1, b4 + 1, b5 + 1):
            # 隅を少し丸めて段々にする
            for x in (lx + cut_l, rx - cut_r):
                if 0 <= x < w and not protected(x, y) and rng.random() < 0.6:
                    g.H[y][x] = -1

    # 島の中の1マス穴をふさぐ
    changed = True
    while changed:
        changed = False
        for y in range(1, h - 1):
            for x in range(1, w - 1):
                if g.H[y][x] < 0:
                    nbs = [(x + dx, y + dy) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))]
                    if all(g.H[ny][nx] >= 0 for nx, ny in nbs):
                        g.H[y][x] = min(g.H[ny][nx] for nx, ny in nbs)
                        g.O[y][x] = '.'
                        changed = True

    # 聖域の中心（H=6、少なくとも 7×7 の平地）
    home = (cx, (b5 + 1 + b6) // 2)
    for dy in range(-3, 4):
        for dx in range(-3, 4):
            g.H[home[1] + dy][home[0] + dx] = 6
            g.O[home[1] + dy][home[0] + dx] = 's'
    # 島の外には物を置かない
    for y in range(h):
        for x in range(w):
            if g.H[y][x] < 0:
                g.O[y][x] = '.'

    # 砦らしい崩れた壁・柱・枯れ木・松・岩（中央の登り道・出口・聖域・持ち場候補は避ける）
    deco_spots = [
        (ex_x0 - 2, 1, 'I'), (ex_x1 + 2, 1, 'I'),
        (cx - 5, 3, 'k'), (cx + 5, 3, 'P'),
        (cx - 8, 7, 'W'), (cx - 7, 7, 'I'), (cx + 8, 8, 'W'), (cx + 9, 8, 'k'),
        (cx - 9, 13, 'I'), (cx - 10, 13, 'W'), (cx + 7, 13, 'R'), (cx + 9, 12, 'P'),
        (cx - 7, 18, 'k'), (cx + 8, 17, 'W'), (cx + 9, 17, 'I'),
        (cx - 6, 22, 'I'), (cx + 6, 22, 'I'),
        (home[0] - 6, home[1] - 2, 'I'), (home[0] + 6, home[1] - 2, 'I'),
        (home[0] - 6, home[1] + 2, 'I'), (home[0] + 6, home[1] + 2, 'I'),
        (cx - 4, b7 - 1, 'k'), (cx + 4, b7 - 1, 'R'),
    ]
    for dx, dy, ch in deco_spots:
        if g.inside(dx, dy) and g.H[dy][dx] >= 0 and (dx, dy) not in ex_cells:
            if abs(dx - cx) <= 2 or (abs(dx - home[0]) <= 3 and abs(dy - home[1]) <= 3):
                continue
            g.O[dy][dx] = ch

    # 拾いもの 3つ（到達可能な低い段・中段・H=7 の見晴らし台）
    p1 = (max(x for x in range(cx - 9, cx - 3) if g.H[8][x] == 2 and g.O[8][x] not in BLOCK), 8)
    p2 = (min(x for x in range(cx + 4, cx + 11) if g.H[18][x] == 4 and g.O[18][x] not in BLOCK), 18)
    p3 = (cx, b6 + 2)
    g.O[p1[1]][p1[0]] = 's'
    g.O[p2[1]][p2[0]] = 's'
    g.H[p3[1]][p3[0]] = 7
    g.O[p3[1]][p3[0]] = 's'
    g.pickups = [
        (p1[0], p1[1], 'dark_shard', 2),
        (p2[0], p2[1], 'potion_m', 2),
        (p3[0], p3[1], 'dark_shard', 2),
    ]

    _, _, name, tint = g.bosses[0]
    g.bosses = [(home[0], home[1], name, tint)]
    hub = hub_of(g)
    fwd, back = bfs(g, hub), set(bfs(g, hub, reverse=True))
    must = [home] + [(x, y) for x, y, *_ in g.pickups] + ex_cells
    bad = [c for c in must if c not in fwd or c not in back] + [c for c in fwd if c not in back]
    if bad:
        raise SystemExit('忘却の古砦で行き来できないマス：%s' % bad)
    outside = sum(1 for y in range(h) for x in range(w) if g.H[y][x] < 0)
    print('  忘却の古砦：%dx%d 歩けるマス %d 島の外 %d' % (w, h, len(fwd), outside))

# 対のお守り：にげた夜の道の、村の裏口のすぐ外（mv_4 の広げたあとのマス。地図が変わらないように、最後に足す）
KEEPSAKE_AT = ('mv_4', 31, 15)

def hub_of(g):
    if g.start:
        return g.start
    fire = getattr(g, 'campfire', None)
    if fire:
        return (fire[0], fire[1] + 1)
    for e in g.exits:
        c = exit_cells(g.name, *e[1:4])[0]
        if c not in g.locked:
            return c
    raise SystemExit('出発点がない: ' + g.name)

def stabilize_liquids(g):
    """水・溶岩（~・L）の高さがまわりの陸地より高く浮かないよう、つづいた池・川ごとに一番低い岸の高さにそろえる。"""
    seen = set()
    pools = []
    for y in range(g.h):
        for x in range(g.w):
            if (x, y) in seen or g.H[y][x] < 0 or g.O[y][x] not in ('~', 'L'):
                continue
            comp = []
            q = deque([(x, y)])
            seen.add((x, y))
            while q:
                cx, cy = q.popleft()
                comp.append((cx, cy))
                for nx, ny in g.nb(cx, cy):
                    if (nx, ny) not in seen and g.H[ny][nx] >= 0 and g.O[ny][nx] in ('~', 'L'):
                        seen.add((nx, ny))
                        q.append((nx, ny))
            banks = []
            for cx, cy in comp:
                for dy in (-1, 0, 1):
                    for dx in (-1, 0, 1):
                        if dx == 0 and dy == 0:
                            continue
                        nx, ny = cx + dx, cy + dy
                        if not g.inside(nx, ny) or g.H[ny][nx] < 0:
                            continue
                        o = g.O[ny][nx]
                        if o in ('~', 'L', '_', '='):
                            continue
                        banks.append(g.H[ny][nx])
            if banks:
                h = max(0, min(banks))
                for cx, cy in comp:
                    g.H[cy][cx] = h
            pools.append(comp)
    # 橋（=）の高さも、隣り合う水にそろえる（橋の下の水が隣の川より高くならないように）
    bseen = set()
    for y in range(g.h):
        for x in range(g.w):
            if (x, y) in bseen or g.H[y][x] < 0 or g.O[y][x] != '=':
                continue
            bcomp = []
            q = deque([(x, y)])
            bseen.add((x, y))
            while q:
                cx, cy = q.popleft()
                bcomp.append((cx, cy))
                for nx, ny in g.nb(cx, cy):
                    if (nx, ny) not in bseen and g.H[ny][nx] >= 0 and g.O[ny][nx] == '=':
                        bseen.add((nx, ny))
                        q.append((nx, ny))
            whs = []
            for cx, cy in bcomp:
                for nx, ny in g.nb(cx, cy):
                    if g.H[ny][nx] >= 0 and g.O[ny][nx] in ('~', 'L'):
                        whs.append(g.H[ny][nx])
            if whs:
                bh = min(whs)
                for cx, cy in bcomp:
                    g.H[cy][cx] = bh
                    for nx, ny in g.nb(cx, cy):
                        if (nx, ny) not in bcomp and g.O[ny][nx] not in ('~', 'L', '_', '=') and (nx, ny) not in g.locked and (nx, ny) not in g.hedge:
                            if g.H[ny][nx] > bh + 1:
                                g.H[ny][nx] = bh + 1

def finish(g):
    hub = hub_of(g)
    stabilize_liquids(g)
    must = [c for e in g.exits for c in exit_cells(g.name, *e[1:4]) if c not in g.locked]
    must += [(x, y) for x, y, *_ in g.enemies] + [(x, y) for x, y, _, _ in g.pickups if (x, y) not in g.locked]
    must += [(x, y) for x, y in g.cells() if g.O[y][x] == '=' and (x, y) not in g.locked]
    must += g.must_extra
    connect(g, hub, must)
    fill_pockets(g, hub)
    stabilize_liquids(g)
    connect(g, hub, must)
    fill_pockets(g, hub)
    stabilize_liquids(g)
    flat = flats_ok(g, exempt=lambda x, y: g.open_flat or any(a <= x <= c and b <= y <= d for a, b, c, d in g.pads))
    if flat:
        print('  広い平地がある:', g.name, flat)
    check_unlocked(g, hub)
    return hub

RAISING = ('CRYSTAL', 'PILLAR', 'SEESAW', 'TREE')   # 開けると cells の高さが変わる

def open_all(g):
    """仕掛けをすべて開けた形にする（g.H・g.O を書きかえる）。重なる門のつながり（マス → マス）を返す。"""
    links = {}
    for _, kind, cells, trig in g.gimmicks:
        if kind == 'ARCH':
            links[cells[0]], links[cells[1]] = cells[1], cells[0]
            continue
        for n, (x, y) in enumerate(cells):
            if kind == 'LAUNCH' and n == 1:
                continue   # 支点は残る
            if kind in RAISING or kind == 'DRAIN' and (x, y) in g.raise_to:
                g.H[y][x] = g.raise_to[(x, y)]
            if kind not in RAISING or kind == 'TREE':
                g.O[y][x] = '=' if kind == 'TARGET' else '.'
        if kind in ('PILLAR', 'GAZE', 'TREE'):
            for tx, ty in trig:
                g.O[ty][tx] = '.'
    return links

def body_cells(g):
    """仕掛けのマスのすべて（当てる所・宝ののった台・段・飛ぶ道も）。"""
    out = []
    for gid, _, cells, trig in g.gimmicks:
        out += list(cells) + list(trig) + list(g.guard.get(gid, [])) + list(g.body_of.get(gid, []))
    return out

def check_unlocked(g, hub):
    """仕掛けをすべて開けたとき、閉じていた所（宝・出口）へ行って帰れるか。"""
    if not g.gimmicks:
        return
    saved = [row[:] for row in g.O]
    saved_H = [row[:] for row in g.H]
    links = open_all(g)
    fwd, back = bfs(g, hub, links=links), set(bfs(g, hub, reverse=True, links=links))
    locked_targets = [c for c in g.locked if g.O[c[1]][c[0]] not in BLOCK and walkable(g, *c)]
    bad = [c for c in locked_targets if c not in fwd or c not in back]
    g.O = saved
    g.H = saved_H
    if bad:
        raise SystemExit('仕掛けを開けても行けない: %s %s' % (g.name, bad[:5]))

# ---------------------------------------------------------------- 隠しもの
# 最初のカメラの向き（北が画面の上）では、すぐ手前（南）の崖か木の陰になって見えない宝箱。
# カメラを回すと見える。たどり着けるマスのうち、出口から離れていて、北側は開けている所を選ぶ。
HIDDEN = {'town': ('potion', 2), 'rocks': ('money', 15), 'hills': ('hide', 3), 'forest': ('potion', 2)}
HIDDEN_BY_THEME = {'mountain': ('iron_ore', 3), 'grass': ('potion', 2), 'castle': ('money', 20), 'lava': ('fire_stone', 3),
                   'tower': ('star_shard', 1), 'town': ('money', 15), 'mist': ('dark_shard', 2)}

def hidden_spots(g, hub):
    reach = bfs(g, hub)
    exits = [c for e in g.exits for c in exit_cells(g.name, *e[1:4])]
    taken = {(x, y) for x, y, _, _ in g.pickups} | {(x, y) for x, y, *_ in g.enemies}
    out = []
    for (x, y) in reach:
        if (x, y) in g.reserved or (x, y) in taken or g.O[y][x] not in '.s' or not g.inside(x, y + 1) or not g.inside(x, y - 1):
            continue
        if min(abs(x - ex) + abs(y - ey) for ex, ey in exits) < 6:
            continue
        h = g.H[y][x]
        front_h, front_o = g.H[y + 1][x], g.O[y + 1][x]
        cliff = front_h >= h + 2
        tree = front_o in 'TPWHRk' and front_h >= h
        back_open = g.O[y - 1][x] not in WALLS and g.H[y - 1][x] <= h + 1
        if (cliff or tree) and back_open:
            out.append((x, y))
    return sorted(out)

def place_hidden(g, hub):
    spots = hidden_spots(g, hub)
    if not spots:
        print('  隠しものを置く所がない:', g.name)
        return
    reach = bfs(g, hub)
    # 崖の陰を優先し、その中でたき火・入口から一番遠い所
    def score(c):
        x, y = c
        return (g.H[y + 1][x] >= g.H[y][x] + 2, reach[c])
    x, y = max(spots, key=score)
    kind, amount = HIDDEN.get(g.name) or HIDDEN_BY_THEME[g.theme]
    pickup(g, x, y, kind, amount)
    print('  隠しもの:', g.name, (x, y), kind, '崖' if g.H[y + 1][x] >= g.H[y][x] + 2 else '陰')

def dist(g, a, b):
    return bfs(g, a).get(b)

def preview(g, path):
    from PIL import Image
    S = 6
    im = Image.new('RGB', (g.w * S, g.h * S))
    col = {'T': (40, 110, 40), 'P': (25, 80, 45), 'B': (70, 130, 60), 'R': (140, 140, 135),
           '~': (70, 170, 200), '=': (150, 110, 70), '_': (0, 0, 0), 'C': (255, 140, 30), 'F': None,
           'L': (230, 80, 30), 'W': (120, 115, 110), 'I': (200, 195, 180), 'H': (180, 80, 60), 'O': (90, 120, 160),
           'M': (255, 220, 0), 'K': (255, 0, 255), 'Q': (255, 60, 60), 'X': (60, 40, 30), 'Y': (120, 40, 100), 'V': (0, 200, 60),
           'E': (90, 95, 110), 'N': (140, 100, 80), 'U': (255, 210, 120), 'J': (230, 70, 60), 'Z': (120, 200, 255),
           'k': (90, 80, 70)}
    for x, y in g.cells():
        hv = g.H[y][x]
        c = (60 + hv * 22, 110 + hv * 15, 50 + hv * 10) if hv >= 0 else (10, 10, 20)
        o = g.O[y][x]
        if col.get(o):
            c = col[o]
        for yy in range(S):
            for xx in range(S):
                im.putpixel((x * S + xx, y * S + yy), c)
    ecol = {'WEAK': (220, 40, 40), 'MELEE': (150, 60, 200), 'SHOOTER': (230, 170, 40), 'SHIELD': (90, 90, 220),
            'SHADOW': (30, 30, 30), 'FLYER': (200, 100, 200), 'CHARGER': (160, 90, 40), 'BOMBER': (255, 120, 0), 'GHOST': (220, 220, 255)}
    for x, y, _, k, _ in g.enemies:
        for yy in range(1, S - 1):
            for xx in range(1, S - 1):
                im.putpixel((x * S + xx, y * S + yy), ecol.get(k, (255, 0, 0)))
    for x, y, k, _ in g.pickups:
        for yy in range(2, S - 2):
            for xx in range(2, S - 2):
                im.putpixel((x * S + xx, y * S + yy), (255, 255, 255))
    im.save(path)

MAKERS = {
    'town': make_town, 'rocks': make_rocks, 'hills': make_hills, 'forest': make_forest,
    'mt_1': make_mt_1, 'mt_2': make_mt_2, 'mt_3': make_mt_3, 'mt_4': make_mt_4, 'mt_5': make_mt_5, 'mt_x': make_mt_x,
    'gr_1': make_gr_1, 'gr_2': make_gr_2, 'gr_3': make_gr_3, 'gr_4': make_gr_4, 'gr_5': make_gr_5,
    'cs_1': make_cs_1, 'cs_2': make_cs_2, 'cs_3': make_cs_3, 'cs_4': make_cs_4, 'cs_5': make_cs_5,
    'lv_1': make_lv_1, 'lv_2': make_lv_2, 'lv_3': make_lv_3, 'lv_4': make_lv_4, 'lv_5': make_lv_5, 'lv_x': make_lv_x,
    'tw_1': make_tw_1, 'tw_2': make_tw_2, 'tw_3': make_tw_3, 'tw_4': make_tw_4,
    'mt_6': make_mt_6, 'mt_7': make_mt_7, 'mt_8': make_mt_8,
    'gr_6': make_gr_6, 'gr_7': make_gr_7, 'gr_8': make_gr_8, 'gr_x': make_gr_x,
    'cs_6': make_cs_6, 'cs_7': make_cs_7, 'cs_8': make_cs_8, 'cs_x': make_cs_x,
    'lv_6': make_lv_6, 'lv_7': make_lv_7, 'lv_8': make_lv_8,
    'tw_5': make_tw_5,
    'mv_1': make_mv_1, 'mv_2': make_mv_2, 'mv_3': make_mv_3, 'mv_4': make_mv_4, 'mv_5': make_mv_5, 'mv_6': make_mv_6,
    'gr_t': make_gr_t,
}

# ---------------------------------------------------------------- エリアを少し広く、形を四角でなく（2026-11-26 の3回目の直し）
# 作り終えたエリアを、大陸の列・行をところどころ2倍にして広げる（となりのエリアと同じ列・行なので、出口はずれない）。
# 段差は増えないので、つながりはそのまま。広がる割合はノイズで場所ごとに変わる（エリアごとにばらつく）。
GROW_SEED = 2611
UNIQUE_CH = set('CMKQOUJZ')   # 2倍にしない物（たき火・商人・像・的・井戸・押し板・レバー・水晶）。写しの側は何もない地面にする

def continent_bounds():
    xs = [a['origin'][0] for a in AREAS.values()] + [a['origin'][0] + a['size'][0] for a in AREAS.values()]
    ys = [a['origin'][1] for a in AREAS.values()] + [a['origin'][1] + a['size'][1] for a in AREAS.values()]
    return min(xs), max(xs), min(ys), max(ys)

def pick_dups(lo, hi, seed):
    n = value_noise(seed, 7.0)
    out = set()
    acc = 0.35 if seed == GROW_SEED else 0.55
    for c in range(lo, hi):
        acc += 0.48 + 0.16 * n(c, 0.5)
        if acc >= 1.0:
            acc -= 1.0
            out.add(c)
    return out

def inflate_area(g, ox, oy, DX, DY):
    """1つのエリアの、大陸の列 DX・行 DY を2倍にする。元のマス → 新しいマス の関数を返す。"""
    NX = lambda c: c + sum(1 for d in DX if d < c)
    NY = lambda c: c + sum(1 for d in DY if d < c)
    xs = []   # 新しい列 → (元の列, 写しか)
    for x in range(g.w):
        xs.append((x, False))
        if ox + x in DX:
            xs.append((x, True))
    ys = []
    for y in range(g.h):
        ys.append((y, False))
        if oy + y in DY:
            ys.append((y, True))
    nx = lambda x: NX(ox + x) - NX(ox)
    ny = lambda y: NY(oy + y) - NY(oy)
    def copies(c):
        x, y = c
        out = []
        for xx in ([nx(x), nx(x) + 1] if ox + x in DX else [nx(x)]):
            for yy in ([ny(y), ny(y) + 1] if oy + y in DY else [ny(y)]):
                out.append((xx, yy))
        return out
    first = lambda c: (nx(c[0]), ny(c[1]))
    g.H = [[g.H[y][x] for x, _ in xs] for y, _ in ys]
    g.O = [['.' if (cx or cy) and g.O[y][x] in UNIQUE_CH else g.O[y][x] for x, cx in xs] for y, cy in ys]
    g.w, g.h = len(xs), len(ys)
    g.enemies = [(*first((x, y)), *rest) for x, y, *rest in g.enemies]
    g.pickups = [(*first((x, y)), *rest) for x, y, *rest in g.pickups]
    g.merchants = [(*first((x, y)), *rest) for x, y, *rest in g.merchants]
    g.bosses = [(*first((x, y)), *rest) for x, y, *rest in g.bosses]
    new_gimmicks = []
    for gid, kind, cells, trig in g.gimmicks:
        new_trig = [first(c) for c in trig]
        if kind == 'VINES' and list(trig) == list(cells):
            # つたは広げた両方のマスを斬れるようにする（2026-12-04 に Antigravity が cs_1・lv_4・mt_4 を手で直したのと同じ形）
            new_trig = [c2 for c in trig for c2 in copies(c)]
        if kind == 'PILLAR':
            for c in trig:
                fc = first(c)
                for c2 in copies(c):
                    if c2 != fc:
                        g.O[c2[1]][c2[0]] = '.'
        new_gimmicks.append((gid, kind, [c2 for c in cells for c2 in copies(c)], new_trig))
    g.gimmicks = new_gimmicks
    g.raise_to = {c2: h for c, h in g.raise_to.items() for c2 in copies(c)}
    g.reserved = {c2 for c in g.reserved for c2 in copies(c)}
    g.hedge = {c2 for c in g.hedge for c2 in copies(c)}
    g.locked = {c2 for c in g.locked for c2 in copies(c)}
    for p in g.pockets:
        p['cells'] = {c2 for c in p['cells'] for c2 in copies(c)}
        p['gate'] = first(p['gate'])
    g.guard = {gid: [c2 for c in cells for c2 in copies(c)] for gid, cells in g.guard.items()}
    g.pads = [(nx(a), ny(b), copies((c, d))[-1][0], copies((c, d))[-1][1]) for a, b, c, d in g.pads]
    g.must_extra = [first(c) for c in g.must_extra]
    if getattr(g, 'campfire', None):
        g.campfire = first(g.campfire)
    if g.start:
        g.start = (g.campfire[0], g.campfire[1] + 1) if getattr(g, 'campfire', None) else first(g.start)
    return first

def inflate_all(gs):
    x0, x1, y0, y1 = continent_bounds()
    DX, DY = pick_dups(x0, x1, GROW_SEED), pick_dups(y0, y1, GROW_SEED + 1)
    NX = lambda c: c + sum(1 for d in DX if d < c)
    NY = lambda c: c + sum(1 for d in DY if d < c)
    for name, g in gs.items():
        inflate_area(g, *AREAS[name]['origin'], DX, DY)
    for name in AREAS:
        ox, oy = AREAS[name]['origin']
        g = gs[name]
        AREAS[name]['origin'] = (NX(ox), NY(oy))
        AREAS[name]['size'] = (g.w, g.h)
    global EXITS
    links = []
    for a, b, g0, g1, door, opener in LINKS:
        ax, ay = AREAS[a]['origin']; aw, ah = AREAS[a]['size']
        bx, by = AREAS[b]['origin']
        vertical = ax + aw == bx or bx + AREAS[b]['size'][0] == ax   # 東西の辺（範囲は y）
        D, N = (DY, NY) if vertical else (DX, NX)
        links.append((a, b, N(g0), N(g1) + (1 if g1 in D else 0), door, opener))
    EXITS = [e for l in links for e in _link_exits(*l)]
    for name, g in gs.items():
        g.exits = [e for e in EXITS if e[0] == name]
    print('  広げた：列 %d・行 %d' % (len(DX), len(DY)))

# ---------------------------------------------------------------- 戦うエリアをもう少し広く（2026-12-28、ユーザーの「一つ一つのエリアを少し広げて戦いやすくしたい」）
# inflate_all のあとの地図を、同じやり方（大陸の列・行を2倍）でもう一度、縦横2割弱だけ広げる。
# 敵のいない所（町・宿場・休憩所）は大きさを変えない（KEEP_SIZE）。家・祠の門・墓・場面の立ち位置が決まったマスにあるため。
# そのぶん、変えない所ととなりの間に大陸の上で数マスのすきまができる。出口は辺と幅で合わせる（WorldMap.arrival）。
WIDEN_RATE = 0.19
KEEP_SIZE = {'town', 'gr_t', 'mt_2', 'gr_2', 'cs_2', 'lv_2', 'mv_2', 'tw_1'}

def pick_widen(lo, hi, ban):
    """lo〜hi の列（行）から、ban（出口の範囲）をさけて、同じくらいの間隔で選ぶ。"""
    out, acc = set(), 0.5
    for c in range(lo, hi):
        acc += WIDEN_RATE
        if acc >= 1.0 and c not in ban:
            acc -= 1.0
            out.add(c)
    return out

def widen_all(gs):
    x0, x1, y0, y1 = continent_bounds()
    ban_x, ban_y = set(), set()
    for name, g in gs.items():
        ox, oy = AREAS[name]['origin']
        for e in g.exits:
            for x, y in exit_cells(name, *e[1:4]):
                (ban_x if e[1] in ('NORTH', 'SOUTH') else ban_y).add(ox + x if e[1] in ('NORTH', 'SOUTH') else oy + y)
    DX, DY = pick_widen(x0, x1, ban_x), pick_widen(y0, y1, ban_y)
    NX = lambda c: c + sum(1 for d in DX if d < c)
    NY = lambda c: c + sum(1 for d in DY if d < c)
    for name, g in gs.items():
        (ox, oy), (w, h) = AREAS[name]['origin'], AREAS[name]['size']
        X, Y = NX(ox), NY(oy)
        if name in KEEP_SIZE:   # 広がった場所の真ん中に、そのままの大きさで置く
            AREAS[name]['origin'] = (X + (NX(ox + w) - X - w) // 2, Y + (NY(oy + h) - Y - h) // 2)
            g.moved = lambda c: c
            continue
        g.moved = inflate_area(g, ox, oy, DX, DY)
        AREAS[name]['origin'], AREAS[name]['size'] = (X, Y), (g.w, g.h)
        g.exits = [(n, e, *((NX(ox + a) - X, NX(ox + b) - X) if e in ('NORTH', 'SOUTH') else (NY(oy + a) - Y, NY(oy + b) - Y)), *rest)
                   for n, e, a, b, *rest in g.exits]
    print('  もう一度広げた：列 %d・行 %d' % (len(DX), len(DY)))

# 敵のまわりを戦える広場にする。下から上へは1段でも攻撃できない（Damage.can_hit）ので、細かい1段のでこぼこと、
# ぽつんと立つ木や岩が、戦いのじゃまになっていた。2段以上の崖（上から鉄球を落とす所・見おろす所）はそのまま残す。
ARENA_R = 3.3
CLUTTER = set('TPBRkI')

def open_arenas(g, hub):
    fixed = set(g.locked) | set(g.hedge) | {hub}
    for e in g.exits:
        dx, dy = INWARD[e[1]]
        fixed |= {(x + dx * k, y + dy * k) for x, y in exit_cells(g.name, *e[1:4]) for k in range(4)}
    for x, y, *_ in g.pickups + g.merchants + g.bosses:
        fixed.add((x, y))
    fixed |= {(x + i, y + j) for x, y in body_cells(g) for i in (-1, 0, 1) for j in (-1, 0, 1)}
    for x, y in g.cells():   # 水と橋の岸の高さは、水とそろっている
        if g.O[y][x] in '~L=_':
            fixed |= {(x + i, y + j) for i in (-1, 0, 1) for j in (-1, 0, 1)}
    if g.name in LESSONS:   # 高さを教えるスライムの溝は、そのまま
        lx, ly = LESSONS[g.name][1]
        fixed |= {(lx + i, ly + j) for i in range(-4, 5) for j in range(-4, 5)}
    must = [c for e in g.exits for c in exit_cells(g.name, *e[1:4]) if c not in g.locked]
    must += [(x, y) for x, y, *_ in g.enemies] + [(x, y) for x, y, *_ in g.pickups if (x, y) not in g.locked]
    must += g.must_extra
    had_bridge = _has_phantom_bridge(g)
    def fine():
        fwd, back = bfs(g, hub), set(bfs(g, hub, reverse=True))
        if not all(c in fwd and c in back for c in must) or not all(c in back for c in fwd):
            return False
        if had_bridge and not _has_phantom_bridge(g):
            return False
        try:
            check_unlocked(g, hub)
        except SystemExit:
            return False
        return True
    def change(cells, h0):
        for x, y in cells:
            if g.O[y][x] in CLUTTER:
                g.O[y][x] = '.'
            if abs(g.H[y][x] - h0) == 1:
                g.H[y][x] = h0
    n = 0
    for ex, ey, _, kind, *_ in g.enemies:
        h0 = g.H[ey][ex]
        disc = [(x, y) for x, y in g.cells() if math.hypot(x - ex, y - ey) <= ARENA_R and (x, y) not in fixed and g.H[y][x] >= 0]
        disc = [(x, y) for x, y in disc if g.O[y][x] in CLUTTER or abs(g.H[y][x] - h0) == 1]
        disc.sort(key=lambda c: (dist2(c, (ex, ey)), c))
        H, O = [r[:] for r in g.H], [r[:] for r in g.O]
        change(disc, h0)
        if not fine():   # まとめて直すとつながりが切れる：近い所から1マスずつ
            g.H, g.O = H, O
            for x, y in disc:
                h, o = g.H[y][x], g.O[y][x]
                change([(x, y)], h0)
                if not fine():
                    g.H[y][x], g.O[y][x] = h, o
        n += sum(g.H[y][x] == h0 and g.O[y][x] not in BLOCK for x, y in disc)
    break_flats(g, avoid={(x, y) for x, y in g.cells() for ex, ey, *_ in g.enemies if math.hypot(x - ex, y - ey) <= ARENA_R + 1}, size=10)
    if g.enemies:
        print('  戦う広場：%s %d マスを平らにした' % (g.name, n))

# ---------------------------------------------------------------- 仕掛けの囲いをなくす（2026-12-29、ユーザーの「仕掛けの囲いが戦いにくくしている」）
# pocket の囲い（5×5の壁と、中の部屋）をこわして元の地面にもどし、同じ種類・同じ id・同じ宝の、囲いのない仕掛けを置く。
# ・CRACK：岩の1マスの中に、宝が入っている。　・PLATE：宝の入った鉄のかご1マス。板は少し離れた所。　・GAZE：像の後ろの、かご1マス。
# ・CRYSTAL：宝ののった2×2の高台（3段）と、せり上がる足場2マス。開けると、鉄球を落とせる高い所になる。
# ・PILLAR：支柱1マスで立っている2×2の岩棚（3段）。くずすと平らな地面になる。　・TARGET：3×3の池のまん中に宝。
# 2026-12-29 に入れかえた6つ（NEW_KIND）：
# ・TREE：段（1段）→ 大木の立つ台（2段）→ 2マスの谷 → 宝の台（2段）。大木を谷の方へ倒すと橋になる。
# ・LAUNCH：台（2段）の上から、下の板へ鉄球を落とすと、向こうの板のおりが3マス先へ飛ぶ。
# ・ARCH：地面の門と、2×2の高台（2段）の上の門。　・GRASS：5×3の枯れ草。風下のはしに宝。
# ・DAM：2×2の石の池。底に宝。水は、なるべく低い方へ流れる向きにする。　・THIEF：小鬼のいる1マス。逃げ回れる広い所に。
# まわり1マスは同じ高さの、物のない地面にするので、どの向きからも回りこめて、戦いの間は柱や高台として使える。
GIMMICK_ENEMY = 4   # 敵の居場所から仕掛けまで、少なくともこのマス数あける
POND = [(x, y) for y in (0, 1, 2) for x in (0, 1, 2)]

def _shapes(kind):
    """仕掛けの形の案：{'item','cells','trig','top','step','pond'} を左上からのマスで。trig が None なら、あとで近くに置く。"""
    out = []
    if kind == 'CRACK':
        return [{'item': (0, 0), 'cells': [(0, 0)], 'trig': [(0, 0)]}]
    if kind == 'PLATE':
        return [{'item': (0, 0), 'cells': [(0, 0)], 'trig': None}]
    if kind == 'GAZE':   # 像の正面（face）の反対がわに、かご
        for face in ((0, 1), (1, 0), (-1, 0), (0, -1)):
            st = (max(0, face[0]), max(0, face[1]))
            box = (st[0] - face[0], st[1] - face[1])
            out.append({'item': box, 'cells': [st, box], 'trig': [st], 'face': list(face)})
        return out
    if kind == 'ARCH':
        top = [(0, 0), (1, 0), (0, 1), (1, 1)]
        return [{'item': (1 - x, 1 - y), 'cells': [(x, y)], 'trig': None, 'top': top} for x, y in top]
    if kind == 'THIEF':
        return [{'item': (0, 0), 'cells': [(0, 0)], 'trig': [], 'sealed': True}]
    if kind == 'DAM':
        for d in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            tank = [(0, 0), (1, 0), (0, 1), (1, 1)]
            front = [c for c in tank if (c[0] + d[0], c[1] + d[1]) not in tank]
            item = next(c for c in tank if c not in front)
            out.append({'item': item, 'cells': tank, 'trig': front, 'dir': d, 'sealed': True})
        return out
    if kind in ('TREE', 'LAUNCH', 'GRASS'):   # 向き d と、横の向き v
        for d in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            for v in ((d[1], d[0]), (-d[1], -d[0])):
                at = lambda a, b: (d[0] * a + v[0] * b, d[1] * a + v[1] * b)
                if kind == 'TREE':
                    for far in (2, 1):   # 宝の台の奥ゆき
                        lift = {at(-1, b): 1 for b in (0, 1)}
                        lift.update({at(a, b): 2 for a in (0, 1) for b in (0, 1)})
                        goal = [at(4 + a, b) for a in range(far) for b in (0, 1)]
                        lift.update({c: 2 for c in goal})
                        gap = [at(2, 0), at(3, 0)]
                        out.append({'item': goal[-1], 'cells': gap, 'trig': [at(1, 0)], 'dir': d, 'lift': lift, 'up': {c: 2 for c in gap},
                                    'guard': goal, 'extra': 3.0 * (2 - far)})
                elif kind == 'LAUNCH':
                    lift = {at(-2, 0): 1, at(-1, 0): 2, at(-1, 1): 2}
                    out.append({'item': at(5, 0), 'cells': [at(0, 0), at(1, 0), at(2, 0)], 'trig': [at(0, 0)], 'dir': d, 'lift': lift,
                                'floor': [at(3, 0), at(4, 0)], 'sealed': True})
                elif v == (d[1], d[0]):
                    grass = [at(a, b) for a in range(5) for b in (0, -1, 1) if a or not b]
                    out.append({'item': at(4, 0), 'cells': grass, 'trig': [], 'dir': d, 'sealed': True})
        return out
    if kind == 'TARGET':   # 的は、橋になる1マスの反対がわ、池の外
        for bx, by in ((1, 2), (2, 1), (0, 1), (1, 0)):
            out.append({'item': (1, 1), 'cells': [(bx, by)], 'trig': [(1 + (1 - bx) * 3, 1 + (1 - by) * 3)], 'pond': POND})
        return out
    # 2×2 の高台と、その横の2マス（足場）か1マス（支柱）
    for flip in (False, True):
        for far in (2, -1):
            top = [(0, 0), (1, 0), (0, 1), (1, 1)]
            side = [(far, 0), (far, 1)]
            if flip:
                side = [(y, x) for x, y in side]
            for a, b in (side, side[::-1]):
                near = min(top, key=lambda c: abs(c[0] - b[0]) + abs(c[1] - b[1]))
                item = (1 - near[0], 1 - near[1])   # 登り口からいちばん遠い角
                if kind == 'PILLAR':
                    out.append({'item': item, 'cells': top, 'trig': [b], 'top': top})
                else:
                    out.append({'item': item, 'cells': [a, b], 'trig': None, 'top': top})
    return out

# 離して置く、動かす物：仕掛けからの近さと遠さ（マス）。板は鉄球を持って、水晶は魔法を当てに行く
SWITCH_FAR = {'PLATE': (3, 6), 'CRYSTAL': (3, 5), 'ARCH': (2, 4)}   # 門どうしは、いっしょに画面に入る近さ

def _extra_cost(g, kind, shape, x0, y0, A, foes, reach):
    """仕掛けが生きる所ほど小さい数（置けない所は None）。"""
    cost = shape.get('extra', 0.0)
    if kind == 'DAM':   # 流れる先が開けていて、低いほどよい。流れる先に敵がいるとなおよい
        dx, dy = shape['dir']
        n = 0.0
        for x, y in shape['trig']:
            h = A
            for i in range(1, 8):
                c = (x0 + x + dx * i, y0 + y + dy * i)
                if c not in reach or g.H[c[1]][c[0]] > h:
                    if i <= 4:
                        return None
                    break
                n += 1 + 0.8 * (h - g.H[c[1]][c[0]])
                h = g.H[c[1]][c[0]]
        ahead = any(2 <= (ex - x0) * dx + (ey - y0) * dy <= 10 and abs((ex - x0) * dy + (ey - y0) * dx) <= 3 for ex, ey in foes)
        cost += 0.7 * (14 - n) - 4.0 * ahead
    elif kind == 'THIEF':   # 1段ずつで走り回れる広さと、先回りできる高い所
        seen, todo = {(x0, y0)}, [(x0, y0)]
        while todo:
            c = todo.pop()
            for n in g.nb(*c):
                if n not in seen and n in reach and max(abs(n[0] - x0), abs(n[1] - y0)) <= 7 and abs(g.H[n[1]][n[0]] - g.H[c[1]][c[0]]) <= 1:
                    seen.add(n)
                    todo.append(n)
        cliffs = sum(1 for x, y in seen for n in g.nb(x, y) if n in reach and g.H[n[1]][n[0]] >= g.H[y][x] + 2)
        if len(seen) < 60:
            return None
        cost += 0.08 * max(0, 130 - len(seen)) + 0.5 * max(0, 6 - cliffs)
    return cost

def _near(c, cells):
    return min(max(abs(c[0] - x), abs(c[1] - y)) for x, y in cells) if cells else 99

def open_pockets(g, hub):
    if not g.pockets:
        return
    must = [c for e in g.exits for c in exit_cells(g.name, *e[1:4]) if c not in g.locked]
    must += [(x, y) for x, y, *_ in g.enemies]
    # 1. 囲いをこわす。高さは、まわりの地面からなめらかに
    gone = set().union(*(p['cells'] for p in g.pockets))
    items = {p['item'] for p in g.pockets}
    gids = {p['gid'] for p in g.pockets}
    rim = {n: g.H[n[1]][n[0]] for c in gone for n in g.nb(*c) if n not in gone and g.H[n[1]][n[0]] >= 0}
    base = sum(rim.values()) / len(rim)
    f = {c: base for c in gone}
    for _ in range(300):
        for c in gone:
            vs = [f[n] if n in gone else rim[n] for n in g.nb(*c) if n in gone or n in rim]
            f[c] = sum(vs) / len(vs)
    for x, y in gone:
        g.H[y][x] = max(0, min(8, int(f[(x, y)] + 0.5)))
        g.O[y][x] = '.'
    g.reserved -= gone
    g.hedge -= gone
    g.locked -= gone
    g.must_extra = [c for c in g.must_extra if c not in gone]
    g.raise_to = {c: h for c, h in g.raise_to.items() if c not in gone}
    for gid in gids:
        g.gimmick_extra.pop(gid, None)
    order = [gk[0] for gk in g.gimmicks]
    g.gimmicks = [gk for gk in g.gimmicks if gk[0] not in gids]
    must += [(x, y) for i, (x, y, *_) in enumerate(g.pickups) if i not in items and (x, y) not in g.locked] + g.must_extra
    connect(g, hub, must)
    fill_pockets(g, hub)
    stabilize_liquids(g)
    # 2. 小さな仕掛けを置く
    exits = [c for e in g.exits for c in exit_cells(g.name, *e[1:4])]
    spots = [(x, y) for i, (x, y, *_) in enumerate(g.pickups) if i not in items] + [hub]
    if g.name in LESSONS:
        spots += [LESSONS[g.name][1]]
    if g.name == KEEPSAKE_AT[0]:
        spots.append(g.moved(KEEPSAKE_AT[1:]))
    foes = [(x, y) for x, y, *_ in g.enemies]
    big = [(x, y) for x, y, *_ in g.bosses]
    shops = [(x, y) for x, y, *_ in g.merchants] + ([g.campfire] if getattr(g, 'campfire', None) else [])
    used = [c for _, _, cells, trig in g.gimmicks for c in cells + trig]
    for p in g.pockets:
        p['kind'] = NEW_KIND.get(p['gid'], p['kind'])
    # 大きい形から先に
    for p in sorted(g.pockets, key=lambda p: (-len(_solid(_shapes(p['kind'])[0])), p['gid'])):
        _place_open(g, hub, p, must, exits, spots, foes, big, shops, used)
    g.gimmicks.sort(key=lambda gk: order.index(gk[0]))

def open_barriers(g, hub):
    """西の帯を切り離す川の、渡る所（barrier）を入れかえる。川はとぎれずに流れ、大木を倒して渡るか、岸と岸の門をつなぐ。"""
    for n, (gid, kind, cells, _) in enumerate(g.gimmicks):
        if kind not in SCAFFOLD:
            continue
        rows = sorted({y for _, y in cells})
        xe, up = max(x for x, _ in cells), rows[0] - 1
        cols = []
        while g.O[up][xe - len(cols)] in '~L':
            cols.append(xe - len(cols))   # 東の岸から西へ
        xw, r = cols[-1], rows[len(rows) // 2]
        h = g.H[r][xe + 1]
        for y in rows:
            for x in cols:
                g.O[y][x] = g.O[up][x]
                g.H[y][x] = g.H[up][x]
        banks = [(xw - i, r) for i in (1, 2, 3)] + [(xe + i, r) for i in (1, 2, 3)]
        for x, y in banks:
            g.O[y][x] = '.'
            g.H[y][x] = h
        new = NEW_KIND[gid]
        if new == 'TREE':
            tree = (xe + 1, r)
            g.O[r][xe + 1] = 'Y'
            strip = [(x, r) for x in cols]
            g.raise_to.update({c: h + 1 for c in strip})
            g.gimmicks[n] = (gid, new, strip, [tree])
            g.dir_of[gid] = (-1, 0)
        else:
            g.gimmicks[n] = (gid, new, [(xe + 1, r), (xw - 1, r)], [])
        protect(g, banks)
        g.body_of[gid] = banks
        print('  川を渡る仕掛け:', g.name, new, '川 %d マス' % len(cols))
    check_unlocked(g, hub)

def _solid(shape):
    out = set(shape['cells']) | set(shape['trig'] or []) | {shape['item']}
    for k in ('top', 'pond', 'lift', 'floor'):
        out |= set(shape.get(k, []))
    return out

def _place_open(g, hub, p, must, exits, spots, foes, big, shops, used):
    kind = p['kind']
    gx, gy = p['gate']
    low = 1 if kind in ('CRACK', 'TARGET') else 0
    reach = set(bfs(g, hub)) & set(bfs(g, hub, reverse=True))
    def free(c, margin=2):
        x, y = c
        return (c in reach and margin <= x < g.w - margin and margin <= y < g.h - margin
                and c not in g.reserved and c not in g.locked and g.O[y][x] not in '~L=_')
    def clear(c):   # まわり1マス：木や岩はどかせる
        x, y = c
        return (g.inside(x, y) and g.H[y][x] >= 0 and c not in g.reserved and c not in g.locked
                and (g.O[y][x] not in BLOCK and g.O[y][x] != '=' or g.O[y][x] in CLUTTER))
    cand = []
    for shape in _shapes(kind):
        solid = _solid(shape)
        ring = {(x + i, y + j) for x, y in solid for i in (-1, 0, 1) for j in (-1, 0, 1)} - solid
        for x0, y0 in g.cells():
            body = [(x0 + x, y0 + y) for x, y in solid]
            if not all(free(c) for c in body):
                continue
            edge = [(x0 + x, y0 + y) for x, y in ring]
            if not all(clear(c) for c in edge):
                continue
            c = body[0]
            if _near(c, exits) < 6 or _near(c, spots) < 4 or min(_near(b, used) for b in body) < 4 or _near(c, shops) < 6 or _near(c, big) < 8:
                continue
            foe = min(_near(b, foes) for b in body)
            if foe < GIMMICK_ENEMY:
                continue
            hs = sorted(g.H[y][x] for x, y in body + edge)
            A = max(low, hs[len(hs) // 2])
            if A > (5 if 'top' in shape or 'lift' in shape else 8) or any(abs(h - A) > 2 for h in hs):
                continue
            extra = _extra_cost(g, kind, shape, x0, y0, A, foes, reach)
            if extra is None:
                continue
            cost = math.hypot(c[0] - gx, c[1] - gy) + 0.4 * sum(abs(h - A) for h in hs) + 1.5 * max(0, 7 - foe) + extra
            cand.append((round(cost, 3), x0, y0, A, shape))
    cand.sort(key=lambda t: t[:4])
    saved = [r[:] for r in g.H], [r[:] for r in g.O]
    for _, x0, y0, A, shape in cand[:400]:
        at = lambda cs: [(x0 + x, y0 + y) for x, y in cs]
        body = set(at(_solid(shape)))
        def ringed(cs):
            return {(x + i, y + j) for x, y in cs for i in (-1, 0, 1) for j in (-1, 0, 1)}
        area = ringed(body)
        switch = None
        if shape['trig'] is None:   # 動かす物を、少し離れた同じ高さの所に
            a, b = SWITCH_FAR[kind]
            ss = [c for c in reach if a <= _near(c, body) <= b and free(c) and c not in area and abs(g.H[c[1]][c[0]] - A) <= 1
                  and _near(c, foes) >= GIMMICK_ENEMY and _near(c, exits) >= 5 and _near(c, spots) >= 3 and _near(c, used) >= 3 and _near(c, shops) >= 4
                  and all(clear(n) and abs(g.H[n[1]][n[0]] - A) <= 1 for n in ringed([c]))]
            if kind == 'ARCH':   # 門どうしが近すぎず、いっしょに画面に入る所
                gb = at(shape['cells'])[0]
                ss = [c for c in ss if 2.5 <= math.dist(c, gb) <= 3.7]
            if not ss:
                continue
            switch = max(ss, key=lambda c: (_near(c, foes) >= 6, -abs(math.hypot(c[0] - x0, c[1] - y0) - (a + b) / 2), c))
            area |= ringed([switch])
        for x, y in area:
            g.H[y][x] = A
            g.O[y][x] = '.'
        cells, item = at(shape['cells']), at([shape['item']])[0]
        trig = at(shape['trig']) if shape['trig'] is not None else [switch]
        if kind == 'ARCH':
            cells, trig = [switch, cells[0]], []
        top, pond = at(shape.get('top', [])), at(shape.get('pond', []))
        for x, y in top:
            g.H[y][x] = A + (2 if kind == 'ARCH' else 3)
        for x, y in pond:
            g.H[y][x] = A - 1
            g.O[y][x] = p['liquid']
        if pond:
            g.O[item[1]][item[0]] = '.'
        for (x, y), dh in shape.get('lift', {}).items():
            g.H[y0 + y][x0 + x] = A + dh
        up = {(x0 + x, y0 + y): A + dh for (x, y), dh in shape.get('up', {}).items()}
        if kind == 'CRYSTAL':
            up = {cells[0]: A + 1, cells[1]: A + 2}
        elif kind == 'PILLAR':
            up = {c: A for c in cells}
        elif kind == 'CRACK':
            g.H[item[1]][item[0]] = A - 1   # くぼみの中の岩。まわりのどこからでも、上から鉄球を落とせる
        if kind in SWITCH_CH:
            g.O[trig[0][1]][trig[0][0]] = SWITCH_CH[kind]
        elif kind == 'TARGET':
            g.O[trig[0][1]][trig[0][0]] = 'Q'
        if kind in GIMMICK_CH:
            for x, y in cells:
                g.O[y][x] = GIMMICK_CH[kind]
        for x, y in {'TREE': trig, 'LAUNCH': cells[1:], 'DAM': cells}.get(kind, []):
            g.O[y][x] = 'Y'
        goal = set(at(shape.get('guard', []))) | set(top)
        if kind in NEW_KIND.values():   # 台の下も、板の手前も、草の上も歩ける
            walk = [c for c in area if c not in goal and g.O[c[1]][c[0]] != 'Y']
        else:
            walk = [c for c in area if c not in body and c != (switch if kind != 'PLATE' else None)]
        locked, raised, gimmicks = set(g.locked), dict(g.raise_to), list(g.gimmicks)
        g.raise_to.update(up)
        if kind in NEW_KIND.values():
            g.locked |= {item} | goal | {c for c in cells if c not in walk}
        else:
            g.locked |= {item} | goal | (set(cells) if kind != 'CRYSTAL' else set())
        g.gimmicks.append((p['gid'], kind, cells, trig))
        fwd, back = bfs(g, hub), set(bfs(g, hub, reverse=True))
        ok = (item in fwd) == (shape.get('sealed', False) and item in walk) and all(c in fwd and c in back for c in must + walk) and all(c in back for c in fwd)
        if ok:
            try:
                check_unlocked(g, hub)
            except SystemExit:
                ok = False
        if not ok:
            g.H, g.O = [r[:] for r in saved[0]], [r[:] for r in saved[1]]
            g.locked, g.raise_to, g.gimmicks = locked, raised, gimmicks
            continue
        protect(g, body | set(trig) | set(cells) | (area if kind == 'TREE' else set()))
        g.reserved |= area
        g.must_extra += walk
        must += walk
        used += list(body) + trig + cells
        if goal:
            g.guard[p['gid']] = sorted(goal)
        if 'dir' in shape:
            g.dir_of[p['gid']] = shape['dir']
        if shape.get('sealed'):
            g.prize_of[p['gid']] = item
        g.body_of[p['gid']] = sorted(body)
        if 'face' in shape:
            g.gimmick_extra[p['gid']] = shape['face']
        g.pickups[p['item']] = (*item, *g.pickups[p['item']][2:])
        print('  囲いのない仕掛け:', g.name, kind, item, '元の所から %d マス' % math.hypot(item[0] - gx, item[1] - gy))
        return
    raise SystemExit('囲いのない仕掛けを置けない: %s %s（候補 %d）' % (g.name, kind, len(cand)))

def _phantom_reach(g):
    """FieldStory.reachable_cells 相当。壁・水・仕掛け・崖3段超えを除く到達マス。"""
    locked_cells = set()
    for _, kind, cells, trig in g.gimmicks:
        if kind in ('ARCH', 'GRASS', 'THIEF'):
            continue   # 閉じていても、上を歩ける
        for c in cells[1:] if kind == 'LAUNCH' else cells:
            locked_cells.add(c)
        if kind in ('CRYSTAL', 'PILLAR', 'TREE'):
            locked_cells.update(trig)
    def ok(c):
        x, y = c
        if not g.inside(x, y) or g.H[y][x] < 0 or (x, y) in locked_cells:
            return False
        o = g.O[y][x]
        return o not in WALLS and o not in '~_L'
    seen = set()
    todo = []
    for e in g.exits:
        cs = exit_cells(g.name, *e[1:4])
        c = cs[len(cs) // 2]
        if ok(c) and c not in seen:
            seen.add(c)
            todo.append(c)
    fire = getattr(g, 'campfire', None)
    if fire:
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            c = (fire[0] + dx, fire[1] + dy)
            if ok(c) and c not in seen:
                seen.add(c)
                todo.append(c)
    while todo:
        cx, cy = todo.pop()
        h = g.H[cy][cx]
        for nx, ny in g.nb(cx, cy):
            c = (nx, ny)
            if c in seen or not ok(c):
                continue
            dh = g.H[ny][nx] - h
            if -3 <= dh <= 1:
                seen.add(c)
                todo.append(c)
    return seen

def _phantom_avoid(g):
    """FieldStory.story_avoid 相当（入口周辺3、宝・敵・仕掛け周囲1、商人周囲2）。"""
    out = set()
    for e in g.exits:
        for c in exit_cells(g.name, *e[1:4]):
            for dy in range(-3, 4):
                for dx in range(-3, 4):
                    nc = (c[0] + dx, c[1] + dy)
                    if g.inside(*nc):
                        out.add(nc)
    spots = [(x, y) for x, y, *_ in g.pickups] + [(x, y) for x, y, *_ in g.enemies]
    for gid, kind, cells, trig in g.gimmicks:
        spots += list(cells) + list(trig) + list(g.guard.get(gid, []))
        if kind in ('TREE', 'LAUNCH'):   # 倒れる所・飛ぶ所（FieldStory.story_avoid と同じ）
            x, y = cells[2] if kind == 'LAUNCH' else trig[0]
            dx, dy = g.dir_of[gid]
            spots += [(x + dx * i, y + dy * i) for i in range(1, 5)]
    if getattr(g, 'campfire', None):
        spots.append(g.campfire)
    for c in spots:
        for dy in range(-1, 2):
            for dx in range(-1, 2):
                nc = (c[0] + dx, c[1] + dy)
                if g.inside(*nc):
                    out.add(nc)
    for mx, my, *_ in g.merchants:
        for dy in range(-2, 3):
            for dx in range(-2, 3):
                nc = (mx + dx, my + dy)
                if g.inside(*nc):
                    out.add(nc)
    return out

def _has_phantom_bridge(g):
    """PhantomBridge.find / plan 相当で、橋が1か所でも置けるか判定する。"""
    reach = _phantom_reach(g)
    avoid = _phantom_avoid(g)
    def ground(c):
        x, y = c
        if not g.inside(x, y) or g.H[y][x] < 0:
            return False
        o = g.O[y][x]
        return o not in WALLS and o not in '~_L'
    dirs = [(1, 0), (-1, 0), (0, 1), (0, -1)]
    for s in reach:
        if s in avoid or not ground(s):
            continue
        h = g.H[s[1]][s[0]]
        if h >= 2:
            for d in dirs:
                back = (s[0] - d[0], s[1] - d[1])
                if back not in reach or g.H[back[1]][back[0]] != h:
                    continue
                for gap in range(1, 4):
                    if all(ground((s[0] + d[0] * i, s[1] + d[1] * i))
                           and g.H[s[1] + d[1] * i][s[0] + d[0] * i] <= h - 2
                           and (s[0] + d[0] * i, s[1] + d[1] * i) not in avoid
                           for i in range(1, gap + 1)):
                        goal = (s[0] + d[0] * (gap + 1), s[1] + d[1] * (gap + 1))
                        if ground(goal) and goal not in reach and goal not in avoid and g.H[goal[1]][goal[0]] == h:
                            return True
        if h >= 3:
            for d in dirs:
                back = (s[0] - d[0], s[1] - d[1])
                if back not in reach or g.H[back[1]][back[0]] != h:
                    continue
                side = (d[1], d[0])
                for gap in range(1, 4):
                    if not all(ground((s[0] + d[0] * i, s[1] + d[1] * i))
                               and g.H[s[1] + d[1] * i][s[0] + d[0] * i] <= h - 2
                               and (s[0] + d[0] * i, s[1] + d[1] * i) not in avoid
                               for i in range(1, gap + 1)):
                        continue
                    gc = (s[0] + d[0] * (gap + 1), s[1] + d[1] * (gap + 1))
                    for p in (side, (-side[0], -side[1])):
                        cells = [gc, (gc[0] + p[0], gc[1] + p[1]), (gc[0] + d[0], gc[1] + d[1]), (gc[0] + d[0] + p[0], gc[1] + d[1] + p[1])]
                        if any(not ground(c) or c not in reach or c in avoid or g.H[c[1]][c[0]] > h - 2 for c in cells):
                            continue
                        ok = True
                        for c in cells:
                            for dy in (-1, 0, 1):
                                for dx in (-1, 0, 1):
                                    n = (c[0] + dx, c[1] + dy)
                                    if n in cells or not g.inside(*n):
                                        continue
                                    if g.O[n[1]][n[0]] not in WALLS and g.H[n[1]][n[0]] > h - 2:
                                        ok = False
                        if not ok:
                            continue
                        # splits check
                        block = set(cells)
                        around = [(c[0] + nx, c[1] + ny) for c in cells for nx, ny in dirs
                                  if (c[0] + nx, c[1] + ny) not in block and (c[0] + nx, c[1] + ny) in reach]
                        if around:
                            vis = {around[0]}
                            q = [around[0]]
                            while q:
                                cur = q.pop()
                                ch = g.H[cur[1]][cur[0]]
                                for nx, ny in dirs:
                                    nxt = (cur[0] + nx, cur[1] + ny)
                                    if nxt in vis or nxt in block or nxt not in reach:
                                        continue
                                    if -3 <= g.H[nxt[1]][nxt[0]] - ch <= 1:
                                        vis.add(nxt)
                                        q.append(nxt)
                            if all(a in vis for a in around):
                                return True
    return False

PHANTOM_REWARD_AREAS = {
    'hills', 'forest', 'mt_1', 'gr_3', 'cs_3', 'lv_4',
    'mt_8', 'gr_8', 'cs_8', 'lv_8', 'mv_1', 'mv_4',
    'gr_4', 'mt_6', 'cs_4', 'cs_7', 'lv_7', 'tw_5',
}

def ensure_phantom_bridge(g, hub):
    """幻の橋の宝があるエリアで、橋を置ける高台と低い平地がなければ、整えた高台＋階段を作る。"""
    if g.name not in PHANTOM_REWARD_AREAS or _has_phantom_bridge(g):
        return
    reach = _phantom_reach(g)
    avoid = _phantom_avoid(g)
    dirs = [(1, 0), (-1, 0), (0, 1), (0, -1)]
    saved_H = [row[:] for row in g.H]
    saved_O = [row[:] for row in g.O]
    protected = set(g.hedge) | set(g.locked) | {hub}
    for e in g.exits:
        protected.update(exit_cells(g.name, e[1], e[2], e[3]))
    for x, y, *_ in g.enemies + g.pickups + g.merchants + g.bosses:
        protected.add((x, y))
    protected.update(body_cells(g))
    for drop in (2, 3):
        for dx, dy in dirs:
            px, py = dy, dx
            for sy in range(2, g.h - 2):
                for sx in range(2, g.w - 2):
                    s = (sx, sy)
                    back = (sx - dx, sy - dy)
                    stairs = [(sx - dx * (2 + k), sy - dy * (2 + k)) for k in range(drop - 1)]
                    ent = (sx - dx * (drop + 1), sy - dy * (drop + 1))
                    gap1 = (sx + dx, sy + dy)
                    p00 = (sx + dx * 2, sy + dy * 2)
                    p01 = (p00[0] + px, p00[1] + py)
                    p10 = (p00[0] + dx, p00[1] + dy)
                    p11 = (p10[0] + px, p10[1] + py)
                    plat = [s, back] + stairs
                    need_free = plat + [gap1, p00, p01, p10, p11]
                    if not g.inside(*ent) or ent not in reach or g.H[ent[1]][ent[0]] < 0:
                        continue
                    if any(not g.inside(*c) or c not in reach or c in avoid or c in protected or g.O[c[1]][c[0]] in WALLS or g.O[c[1]][c[0]] in '~_L=' for c in need_free):
                        continue
                    low = g.H[p00[1]][p00[0]]
                    top = low + drop
                    if top < 3 or top > 8:
                        continue
                    if abs(g.H[ent[1]][ent[0]] - low) > 1:
                        continue
                    low_zone = {gap1, p00, p01, p10, p11}
                    for pc in (p00, p01, p10, p11):
                        for oy in (-1, 0, 1):
                            for ox in (-1, 0, 1):
                                nc = (pc[0] + ox, pc[1] + oy)
                                if nc in plat or not g.inside(*nc):
                                    continue
                                if g.O[nc[1]][nc[0]] not in WALLS:
                                    low_zone.add(nc)
                    if any(c in protected or g.O[c[1]][c[0]] in '~_L=' or g.H[c[1]][c[0]] < 0 for c in low_zone):
                        continue
                    if any(abs(g.H[c[1]][c[0]] - low) > 1 for c in low_zone):
                        continue
                    g.H[s[1]][s[0]] = top
                    g.H[back[1]][back[0]] = top
                    for k, sc in enumerate(stairs):
                        g.H[sc[1]][sc[0]] = top - 1 - k
                    for c in need_free:
                        g.O[c[1]][c[0]] = '.'
                    for c in low_zone:
                        g.H[c[1]][c[0]] = min(g.H[c[1]][c[0]], top - 2)
                    fwd, bck = bfs(g, hub), set(bfs(g, hub, reverse=True))
                    if all(c in bck for c in fwd) and _has_phantom_bridge(g):
                        for c in need_free:
                            g.reserved.add(c)
                        print('  幻の橋の高台:', g.name, s, (dx, dy), 'top=%d' % top)
                        return
                    g.H = [row[:] for row in saved_H]
                    g.O = [row[:] for row in saved_O]
    print('  幻の橋なし（警告）:', g.name)

def clean_island_edges(g, hub, saved_H, saved_O, must, allow_prune=True):
    """島の内部の穴埋め・1マス細突き出し削減・脱出不能1マスくぼみ塞ぎ・水面安定化を行う。"""
    # 1. 外周から到達できない -1（内部の島穴）を埋める
    ext_void = set()
    vq = deque()
    for y in range(g.h):
        for x in range(g.w):
            if (x in (0, g.w - 1) or y in (0, g.h - 1)) and g.H[y][x] < 0:
                ext_void.add((x, y))
                vq.append((x, y))
    while vq:
        cx, cy = vq.popleft()
        for nx, ny in g.nb(cx, cy):
            if (nx, ny) not in ext_void and g.H[ny][nx] < 0:
                ext_void.add((nx, ny))
                vq.append((nx, ny))
    for y in range(g.h):
        for x in range(g.w):
            if g.H[y][x] < 0 and (x, y) not in ext_void:
                nh = saved_H[y][x]
                if nh < 0:
                    nbs = [g.H[ny][nx] for nx, ny in g.nb(x, y) if g.H[ny][nx] >= 0]
                    nh = min(nbs) if nbs else 1
                g.H[y][x] = nh
                g.O[y][x] = '.'

    # 2. 水・溶岩の岸を確保したあと、孤立した1マス突端を減らす（必須マス以外）
    if allow_prune:
        strict = set(g.reserved) | set(g.locked) | set(g.hedge) | {hub}
        for e in g.exits:
            for c in exit_cells(g.name, e[1], e[2], e[3]):
                dx, dy = INWARD[e[1]]
                for k in range(5):
                    strict.add((c[0] + dx * k, c[1] + dy * k))
        for x, y, *_ in g.enemies + g.pickups + g.merchants + g.bosses:
            strict.add((x, y))
        strict.update(body_cells(g))
        for y in range(g.h):
            for x in range(g.w):
                if g.O[y][x] in ('~', 'L', '='):
                    for oy in (-1, 0, 1):
                        for ox in (-1, 0, 1):
                            strict.add((x + ox, y + oy))
        def ok_conn():
            fwd, bck = bfs(g, hub), set(bfs(g, hub, reverse=True))
            if not (all(c in fwd and c in bck for c in must) and all(c in bck for c in fwd)):
                return False
            if g.gimmicks:
                try:
                    check_unlocked(g, hub)
                except SystemExit:
                    return False
            return True
        changed = True
        while changed:
            changed = False
            for y in range(g.h):
                for x in range(g.w):
                    if g.H[y][x] < 0 or (x, y) in strict:
                        continue
                    cnt = sum(1 for nx, ny in g.nb(x, y) if g.H[ny][nx] >= 0)
                    if cnt <= 1:
                        old_h, old_o = g.H[y][x], g.O[y][x]
                        g.H[y][x] = -1
                        g.O[y][x] = '.'
                        if ok_conn():
                            changed = True
                        else:
                            g.H[y][x] = old_h
                            g.O[y][x] = old_o

    # 3. すべての仕掛けを開けても辿り着けない孤立した1マス落とし穴（周囲がすべて壁・水・2段以上の崖）を塞ぐ
    saved_o2 = [row[:] for row in g.O]
    saved_h2 = [row[:] for row in g.H]
    reach_all = bfs(g, hub, links=open_all(g))
    g.O = saved_o2
    g.H = saved_h2
    fill_wall = WALL_CH[g.theme]
    for y in range(g.h):
        for x in range(g.w):
            if g.H[y][x] < 0 or g.O[y][x] in WALLS or g.O[y][x] in '~_L' or (x, y) in reach_all or (x, y) in g.locked:
                continue
            h = g.H[y][x]
            trapped = True
            for nx, ny in g.nb(x, y):
                if g.H[ny][nx] >= 0 and g.O[ny][nx] not in WALLS and g.O[ny][nx] not in '~_L' and g.H[ny][nx] < h + 2:
                    trapped = False
                    break
            if trapped and (x, y) not in g.reserved:
                g.O[y][x] = fill_wall
    stabilize_liquids(g)
    break_flats(g)

def break_flats(g, avoid=(), size=12):
    """同じ高さの size×size が残っていたら、中に1段高い所を作る（avoid のマスは変えない）。"""
    if g.open_flat:
        return
    dead = set()   # 仕掛けや崖のふちで、どこも上げられなかった四角
    for _ in range(40):
        bad = flats_ok(g, size, exempt=lambda x, y: (x, y) in dead or any(a <= x <= c and b <= y <= d for a, b, c, d in g.pads))
        if not bad:
            return
        x0, y0 = bad
        m, k = size // 2 - 2, size - 5   # 真ん中と、はしから1マス内側
        for ox, oy in [(m, m)] + ([(1, 1), (k, 1), (1, k), (k, k), (m, 1), (m, k), (1, m), (k, m)] if avoid else []):
            raised = False
            for ry in range(y0 + oy, y0 + oy + 4):
                for rx in range(x0 + ox, x0 + ox + 4):
                    if (rx, ry) in g.reserved or (rx, ry) in g.locked or (rx, ry) in g.hedge or (rx, ry) in avoid:
                        continue
                    if g.O[ry][rx] in ('~', 'L', '=') or g.H[ry][rx] < 0 or g.H[ry][rx] >= 8:
                        continue
                    if any(g.O[ny][nx] in ('~', 'L', '=') for nx, ny in g.nb(rx, ry)):
                        continue
                    g.H[ry][rx] += 1
                    raised = True
            if raised:
                break
        if not raised:
            dead.add((x0 + size // 2, y0 + size // 2))

def roughen(g, hub):
    """ふちを島の外（深い谷）にして、形を四角でなくする。出口の道・物・仕掛け・広場のまわりは残す。
    つながりが切れたら、浅くしてやり直す（それでもだめなら何もしない）。"""
    keep = set(g.reserved) | set(g.locked) | set(g.hedge)
    def around(c, r):
        for dx in range(-r, r + 1):
            for dy in range(-r, r + 1):
                keep.add((c[0] + dx, c[1] + dy))
    for e in g.exits:
        cells = exit_cells(g.name, e[1], e[2], e[3])
        dx, dy = INWARD[e[1]]
        for c in cells:
            for k in range(7):
                around((c[0] + dx * k, c[1] + dy * k), 1)
    for x, y, *_ in g.enemies + g.pickups + g.merchants:
        around((x, y), 1)
    for x, y, *_ in g.bosses:
        around((x, y), 3)
    for c in body_cells(g):
        around(c, 2)
    for a, b, c, d in g.pads:
        for x in range(a - 1, c + 2):
            for y in range(b - 1, d + 2):
                keep.add((x, y))
    for c in g.must_extra:
        around(c, 1)
    # 水・溶岩・橋の岸（1マス周囲）も残し、水だけが空中に突き出ないようにする
    for y in range(g.h):
        for x in range(g.w):
            if g.O[y][x] in ('~', 'L', '='):
                around((x, y), 1)
    around(hub, 2)
    n = value_noise(g.seed * 13 + 5, 3.2)
    m = value_noise(g.seed * 17 + 3, 9.0)
    saved_H = [row[:] for row in g.H]
    saved_O = [row[:] for row in g.O]
    must = [c for e in g.exits for c in exit_cells(g.name, *e[1:4]) if c not in g.locked]
    must += [(x, y) for x, y, *_ in g.enemies] + [(x, y) for x, y, _, _ in g.pickups if (x, y) not in g.locked]
    must += [(x, y) for x, y in g.cells() if g.O[y][x] == '=' and (x, y) not in g.locked]
    must += g.must_extra
    def connected():
        fwd, back = bfs(g, hub), set(bfs(g, hub, reverse=True))
        # 大事なマスへ行って帰れて、行けるのに戻れないくぼみもできない
        return all(c in fwd and c in back for c in must) and all(c in back for c in fwd)
    for scale in (1.0, 0.6):
        cand = []
        for x, y in g.cells():
            if (x, y) in keep or g.H[y][x] < 0:
                continue
            edge = min(x, y, g.w - 1 - x, g.h - 1 - y)
            if edge < scale * (0.3 + 2.6 * n(x, y) + 1.6 * m(x, y)):
                cand.append((edge, x, y))
        cand.sort()
        for _, x, y in cand:
            g.H[y][x] = -1
        if not connected():
            # まとめて削るとつながりが切れる：外側から1マスずつ、切れないものだけ削る
            for _, x, y in cand:
                g.H[y][x] = saved_H[y][x]
            for _, x, y in cand:
                g.H[y][x] = -1
                if not connected():
                    g.H[y][x] = saved_H[y][x]
        cut = 0
        for x, y in g.cells():
            if g.H[y][x] < 0 and saved_H[y][x] >= 0:
                g.O[y][x] = '.'
                cut += 1
        ok = True
        if g.gimmicks:
            try:
                check_unlocked(g, hub)
            except SystemExit:
                ok = False
        if ok:
            clean_island_edges(g, hub, saved_H, saved_O, must, allow_prune=True)
            print('  形：%s ふちを %d マス削った' % (g.name, cut))
            return
        g.H = [row[:] for row in saved_H]
        g.O = [row[:] for row in saved_O]
    clean_island_edges(g, hub, saved_H, saved_O, must, allow_prune=False)
    print('  形：%s は削れなかった' % g.name)

def recarve_rest(g, hub):
    """広げたあとの休憩所を、もう一度せまくする（2026-11-26）。たき火の広場と出口への道だけを残す。
    まっすぐの道が段差で切れるときは、行き来できるままの所だけを外側から1マスずつ削る。"""
    keep = [(x + i, y + j) for x, y, *_ in g.merchants for i in (-1, 0, 1) for j in (-1, 0, 1, 2)]
    keep += list(g.must_extra) + [(x, y) for x, y, *_ in g.pickups]
    if getattr(g, 'keep_pad', False):
        # 広場をまるごと残す（霧の谷の村跡。広場の四すみに焼けた家の壁）
        keep += [(x, y) for a, b, c, d in g.pads for x in range(a, c + 1) for y in range(b, d + 1)]
    saved_H = [row[:] for row in g.H]
    saved_O = [row[:] for row in g.O]
    must = []
    for e in g.exits:
        dx, dy = INWARD[e[1]]
        for x, y in exit_cells(g.name, *e[1:4]):
            if (x, y) not in g.locked:
                must += [(x, y), (x + dx, y + dy)]
    must += list(g.must_extra) + [(x, y) for x, y, _, _ in g.pickups if (x, y) not in g.locked]
    must = [c for c in must if walkable(g, *c)]
    def connected():
        fwd, back = bfs(g, hub), set(bfs(g, hub, reverse=True))
        return all(c in fwd and c in back for c in must) and all(c in back for c in fwd)
    kept = carve_rest(g, g.campfire[0], g.campfire[1], *g.rest_shape, keep_cells=keep)
    if not connected():
        g.H = [row[:] for row in saved_H]
        g.O = [row[:] for row in saved_O]
        fx, fy = g.campfire
        cand = sorted(((x, y) for x, y in g.cells() if (x, y) not in kept and g.H[y][x] >= 0),
                      key=lambda c: -math.hypot(c[0] - fx, c[1] - fy))
        for x, y in cand:
            g.H[y][x] = -1
            if not connected():
                g.H[y][x] = saved_H[y][x]
            else:
                g.O[y][x] = '.'
    clear_void(g)
    clean_island_edges(g, hub, saved_H, saved_O, must, allow_prune=False)
    walk = sum(1 for x, y in g.cells() if walkable(g, x, y))
    print('  休憩所：%s 歩けるマス %d' % (g.name, walk))

# 町を出てすぐのエリアで、一番の強み（高さ）を言葉でなく地形で教える（2026-11-29、桜井さんの #085・#233）。
# 広げたあとの地図の上で、スライムを高い尾根のすぐ下の溝へ移す。スライムは2段上へは登れないので、
# 下から近づくと叩けない（下から上へは攻撃できない）。尾根へ回りこんで上から鉄球を落とすと、3段の高さで大きく効く。
# エリア → (今のスライムのマス, 移す先のマス, 向き)。地図が変わって今のマスにスライムがいなければ、止めて知らせる。
LESSONS = {'hills': ((32, 35), (8, 26), 'DOWN')}

def place_lessons(gs):
    for name, (old, new, d) in LESSONS.items():
        g = gs[name]
        i = next((k for k, e in enumerate(g.enemies) if (e[0], e[1]) == old and e[3] == 'WEAK'), -1)
        if i < 0:
            raise SystemExit('LESSONS: %s の %s にスライムがいない（gen.py の地図が変わった？）' % (name, old))
        if g.O[new[1]][new[0]] not in '.g' or not walkable(g, *new):
            raise SystemExit('LESSONS: %s の %s に置けない' % (name, new))
        g.enemies[i] = (new[0], new[1], d, *g.enemies[i][3:])
        g.reserved.add(new)

# 敵を高さで置き直す（2026-12-22 の見直し）【提案】。spawn は高さを見ないで置くので、撃つ敵27体のうち高い所にいるのは2体だけだった。
# ・撃つ敵：まわりを見おろせる高い所へ。下からは攻撃が届かないので、登る道をさがすか、物かげを通って近づく。
# ・歩いて寄る敵：上から鉄球を落とせる崖（2段以上高い、歩いて行ける所）のそばへ。高い所を先に取ると得をする。
RANGED_KINDS = {'SHOOTER', 'LOBBER', 'MAGE'}
KEEP_KINDS = {'CHARGER', 'MIMIC', 'FLYER', 'WASP'}   # 平地がいる敵・待ちぶせ・飛ぶ敵は、そのまま
SEAT_FAR = 14        # 今の所から、これより遠くへは動かさない（マス）

def overlook(g, x, y, r=5):
    """まわり r マスの歩ける所のうち、ここより低い割合 − ここより高い割合。"""
    n = low = high = 0
    for yy in range(y - r, y + r + 1):
        for xx in range(x - r, x + r + 1):
            if (xx, yy) != (x, y) and g.inside(xx, yy) and walkable(g, xx, yy):
                n += 1
                low += g.H[yy][xx] < g.H[y][x]
                high += g.H[yy][xx] > g.H[y][x]
    return (low - high) / n if n else 0.0

def under_ledge(g, x, y, reach):
    """鉄球が届く所（1マスとなり）に、2段以上高くて歩いて行ける足場があるか。"""
    return any((x + dx, y + dy) in reach and g.H[y + dy][x + dx] >= g.H[y][x] + 2
               for dx in (-1, 0, 1) for dy in (-1, 0, 1))

SEAT_GAP = 7  # 席を移しても、ほかの敵とこのマス数は離す

def seat_enemies(g, hub):
    if not g.enemies:
        return
    reach = set(bfs(g, hub)) & set(bfs(g, hub, reverse=True))
    exits = [c for e in g.exits for c in exit_cells(g.name, *e[1:4])]
    fire = getattr(g, 'campfire', None)
    lesson = LESSONS.get(g.name, (None, None))[1]
    had_bridge = _has_phantom_bridge(g)
    tools = body_cells(g)
    for i, e in enumerate(list(g.enemies)):
        x0, y0, d, kind = e[:4]
        if kind in KEEP_KINDS or (x0, y0) == lesson:
            continue
        def ok(x, y):
            if (x, y) == (x0, y0):
                return True
            if (x, y) not in reach or g.O[y][x] not in '.Fgs' or (x, y) in g.reserved or (x, y) in g.locked:
                return False
            if not (2 <= x < g.w - 2 and 2 <= y < g.h - 2) or max(abs(x - x0), abs(y - y0)) > SEAT_FAR:
                return False
            if min(max(abs(x - ex), abs(y - ey)) for ex, ey in exits) < 5:
                return False
            if fire and max(abs(x - fire[0]), abs(y - fire[1])) < 5:
                return False
            if any(max(abs(x - bx), abs(y - by)) < 7 for bx, by, *_ in g.bosses):
                return False
            if any(max(abs(x - cx), abs(y - cy)) < GIMMICK_ENEMY for cx, cy in tools):
                return False
            # 敵どうしは広く離したまま（spawn の置き方。連戦にならないように）
            return all(k == i or dist2((x, y), o[:2]) >= SEAT_GAP ** 2 for k, o in enumerate(g.enemies))
        cells = [c for c in sorted(reach) if ok(*c)]
        if kind in RANGED_KINDS:
            now = overlook(g, x0, y0)
            seats = [c for c in cells if overlook(g, *c) > now]
            seats.sort(key=lambda c: (-round(overlook(g, *c), 3), dist2(c, (x0, y0)), c))
        else:
            seats = [] if under_ledge(g, x0, y0, reach) else [c for c in cells if under_ledge(g, *c, reach)]
            seats.sort(key=lambda c: (dist2(c, (x0, y0)), c))
        # 敵のまわりには幻の橋がかからないので、橋の置き場所がなくなる席は選ばない
        for best in seats[:24]:
            g.enemies[i] = (best[0], best[1], *e[2:])
            if _has_phantom_bridge(g) or not had_bridge:
                g.reserved.discard((x0, y0))
                g.reserved.add(best)
                break
            g.enemies[i] = e

# 山岳だけの敵（2026-12-24）。ほかのエリアの地図が変わらないように、作り終わってから種類だけを入れかえる。
# 石まなこ（GAZER）はカメラを回して背中を見ると動く。岩ヤギ（GOAT）は高い所を取って突っこむ。
REGION_SWAPS = {
    'mt_3': {'SPEAR': 'GAZER'},
    'mt_4': {'MELEE': 'GAZER', 'CHARGER': 'GOAT'},
    'mt_6': {'SPEAR': 'GAZER', 'CHARGER': 'GOAT'},
    'mt_7': {'CHARGER': 'GOAT'},
    'mt_8': {'SPEAR': 'GAZER'},
}

def swap_region_enemies(g):
    swaps = REGION_SWAPS.get(g.name, {})
    g.enemies = [(*e[:3], swaps.get(e[3], e[3]), *e[4:]) for e in g.enemies]

# 前は、頼みごとの落とし物を、北から見て木や段のかげになる所に置いていた（2027-01-03 に頼みごとはなくした。木は地図が変わらないように残す）。
# 囲いをなくして、かげが足りなくなったエリアには、戦う所から離して木を足す（2026-12-29）。
LOST_AREAS = ('hills', 'gr_3', 'cs_3', 'lv_3')
HIDING = 3

def ensure_hiding(g, hub):
    if g.name not in LOST_AREAS:
        return
    must = [c for e in g.exits for c in exit_cells(g.name, *e[1:4]) if c not in g.locked] + g.must_extra
    must += [(x, y) for x, y, *_ in g.enemies] + [(x, y) for x, y, *_ in g.pickups if (x, y) not in g.locked]
    had = _has_phantom_bridge(g)
    foes = [(x, y) for x, y, *_ in g.enemies]
    exits = [c for e in g.exits for c in exit_cells(g.name, *e[1:4])]
    avoid = _phantom_avoid(g)
    def spots():
        reach = _phantom_reach(g)
        return [c for c in reach if c not in avoid and g.inside(c[0], c[1] + 1) and g.H[c[1] + 1][c[0]] >= 0
                and (g.O[c[1] + 1][c[0]] in 'TPWRk' and g.H[c[1] + 1][c[0]] >= g.H[c[1]][c[0]]
                     or g.O[c[1] + 1][c[0]] not in WALLS and g.H[c[1] + 1][c[0]] >= g.H[c[1]][c[0]] + 2)]
    cand = sorted((c for c in _phantom_reach(g) if c not in avoid and c not in g.reserved and c not in g.hedge and g.O[c[1]][c[0]] in '.g'
                   and _near(c, foes) >= 6 and _near(c, exits) >= 6 and (c[0], c[1] - 1) not in avoid
                   and 3 <= c[0] < g.w - 3 and 3 <= c[1] < g.h - 3 and walkable(g, c[0], c[1] - 1) and g.H[c[1] - 1][c[0]] == g.H[c[1]][c[0]]),
                  key=lambda c: (-_near(c, foes), c))
    placed = []
    for x, y in cand:
        if len(spots()) >= HIDING:
            break
        if _near((x, y), placed) < 5:
            continue
        old = g.O[y][x]
        g.O[y][x] = WALL_CH[g.theme]
        fwd, back = bfs(g, hub), set(bfs(g, hub, reverse=True))
        ok = all(c in fwd and c in back for c in must) and all(c in back for c in fwd) and (not had or _has_phantom_bridge(g))
        if ok:
            try:
                check_unlocked(g, hub)
            except SystemExit:
                ok = False
        if ok:
            placed.append((x, y))
        else:
            g.O[y][x] = old
    print('  かげの木：%s %s（かげ %d）' % (g.name, placed, len(spots())))

def dist2(a, b):
    return (a[0] - b[0]) ** 2 + (a[1] - b[1]) ** 2

def main():
    gs = {}
    for k, make in MAKERS.items():
        print(k)
        gs[k] = make()
    match_seams(gs)
    hubs = {}
    for k, g in gs.items():
        hubs[k] = finish(g)
    for k, g in gs.items():
        place_hidden(g, hubs[k])
    inflate_all(gs)
    widen_all(gs)
    for y in range(11, 15):   # 奥の森の西の台地は、広げると平らすぎるので、まんなかに1段高い所を作る
        for x in range(3, 7):
            gs['forest'].H[y][x] += 1
    for k, (old, to, d) in LESSONS.items():
        LESSONS[k] = (gs[k].moved(old), gs[k].moved(to), d)
    for k, g in gs.items():
        hubs[k] = hub_of(g)
        open_pockets(g, hubs[k])
        open_barriers(g, hubs[k])
        if k == 'tw_3':
            center_tw_3(g)
            continue
        if k == 'mv_5':
            fort_mv_5(g)
            continue
        if k != 'town' and not getattr(g, 'campfire', None):
            roughen(g, hubs[k])
        elif getattr(g, 'rest_shape', None):
            recarve_rest(g, hubs[k])
        else:
            stabilize_liquids(g)
        ensure_phantom_bridge(g, hubs[k])
    place_lessons(gs)
    for k, g in gs.items():
        seat_enemies(g, hubs[k])
        open_arenas(g, hubs[k])
        swap_region_enemies(g)
        ensure_hiding(g, hubs[k])
    k = KEEPSAKE_AT[0]
    x, y = gs[k].moved(KEEPSAKE_AT[1:])
    if not walkable(gs[k], x, y) or (x, y) not in set(bfs(gs[k], hubs[k])):
        raise SystemExit('対のお守りの置き場所へ行けない')
    gs[k].pickups.append((x, y, 'keepsake', 1))
    for k, g in gs.items():
        fwd = bfs(g, hubs[k])
        for gid, cells in g.guard.items():
            if any(c in fwd for c in cells):
                raise SystemExit('仕掛けを開けずに、宝の台へ登れる: %s' % gid)
        write_gd(g)
        if '--preview' in sys.argv:
            preview(g, os.path.join(HERE, 'preview_%s.png' % g.name))
    print('wrote', OUT)

if __name__ == '__main__':
    main()
