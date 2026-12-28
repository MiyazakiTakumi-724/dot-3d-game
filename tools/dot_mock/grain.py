"""点の模様：敵・ぬし・木・岩の面に、岩のひび・毛のふさ・うろこ などを、点で描きこむ（2026-12-29）。
大きい体をなめらかな面だけで塗ると、べた塗りの絵に見える。人の絵と同じくらい、数点ごとに色が変わるようにする。
模様は形にはりつけてある（形ごとの場所で決める）ので、動いても向きを変えても、体の上をすべらない。"""
import math
import numpy as np

def _hash(i, j, k, n):
    """格子の番号から、0〜1の数を3つ。"""
    a = (i * 374761393 + j * 668265263 + k * 2147483647 + n * 1274126177) & 0xffffffff
    out = []
    for m in (0x5bd1e995, 0x27d4eb2d, 0x165667b1, 0x9e3779b1):
        b = ((a ^ (a >> 13)) * m) & 0xffffffff
        b = ((b ^ (b >> 15)) * 0x85ebca6b) & 0xffffffff
        out.append(((b ^ (b >> 16)) & 0xffffff) / 0x1000000)
    return out

def cells(q, size, seed=0, jit=0.8):
    """近い2つの種までの距離・いちばん近い種の番号の数・そこからの向き。q は画面の点の単位。"""
    s = np.asarray(size, float) * np.ones(3)
    u = q / s
    b = np.floor(u).astype(np.int64)
    n = len(q)
    d1, d2 = np.full(n, 1e9), np.full(n, 1e9)
    best = np.zeros((n, 3)); h1 = np.zeros((n, 2))
    m = s.min()
    for dx in (-1, 0, 1):
        for dy in (-1, 0, 1):
            for dz in (-1, 0, 1):
                c = b + (dx, dy, dz)
                h = _hash(c[:, 0], c[:, 1], c[:, 2], seed)
                p = c + 0.5 + (np.stack(h[:3], 1) - 0.5) * jit
                v = (u - p) * s
                d = np.sqrt(((v / s * m) ** 2).sum(1))
                a = d < d1
                d2 = np.where(a, d1, np.minimum(d2, d))
                d1 = np.where(a, d, d1)
                best[a] = v[a]
                h1[a] = np.stack([h[3], h[0]], 1)[a]
    return d1, d2, h1[:, 0], h1[:, 1], best

class Ctx:
    """1つの材料の点の集まり。q：形の上の場所（画面の点の単位）、up・lt：上と光の向き（形から見て）、t：明るさの段、l：明るさ、xy：画面の場所、ax：長い形の（根もとからの長さ・まわりの角・太さ）"""

def _pix(c, on, d):
    c.t = np.where(on, np.clip(c.t + d, 1, 5), c.t)

def stone(c, size=9, crack=0.62, seed=1):
    """岩：ひび割れ。割れ目の下のふちに光。面ごとに明るさを少し変える。"""
    d1, d2, h, h2, v = cells(c.q, size, seed)
    _pix(c, h < 0.30, -1); _pix(c, (h > 0.74) & (c.t >= 2), 1)
    c.line = (d2 - d1 < 1.25) & (h2 < crack + 0.2)
    c.lit = True
    e1, e2, k, k2, w = cells(c.q, 5, seed + 7)            # 小さい欠け
    _pix(c, (e1 < 0.95) & (k < 0.22), -1)

def clump(c, size=6, seed=2, up=0.26, deep=0.9, fringe=0.42):
    """ふさ：毛・こけ・葉・羽。1つずつ、上が明るく、下のふちが濃い。"""
    s = np.ones(3) * size
    d1, d2, h, h2, v = cells(c.q, s, seed, 0.9)
    y = (v * c.up).sum(1) / size
    _pix(c, (y > up) & (h > 0.25), 1)
    _pix(c, (d2 - d1 < 1.5) & (y < 0.02), -1)
    c.line = (d2 - d1 < deep) & (y < -0.12) & (h > 0.35)
    c.soft, c.fringe = True, fringe

def fur(c, size=5, seed=3, long=2.0, fringe=0.30):
    """毛なみ：下へ流れる、短い線。"""
    g = c.up / np.maximum(1e-6, np.linalg.norm(c.up, axis=1))[:, None]
    a = (c.q * g).sum(1)[:, None] * g
    q = c.q - a * (1 - 1 / long)
    d1, d2, h, h2, v = cells(q, size, seed, 0.95)
    y = (v * g).sum(1) / size
    _pix(c, (y > 0.16) & (h > 0.45), 1)
    _pix(c, (d2 - d1 < 1.3) & (y < 0.05), -1)
    c.line = (d2 - d1 < 0.7) & (y < -0.10) & (h > 0.5)
    c.soft, c.fringe = True, fringe

def scale(c, w=8, l=6, seed=0, ball=None):
    """うろこ：長い形は、まるいうろこを たがいちがいに列でならべる。玉の形は、大きめの うろこを ちりばめる。"""
    on = c.ax[:, 2] > 0
    t, line = c.t.copy(), np.zeros(len(c.t), bool)
    if (~on).any():
        s = ball or w
        d1, d2, h, h2, v = cells(c.q[~on], s, 5, 0.45)
        y = (v * c.up[~on]).sum(1) / s; a = c.t[~on]
        a = np.where((y > 0.16) & (h > 0.3), np.clip(a + 1, 1, 5), a)
        t[~on] = a; line[~on] = (d2 - d1 < 1.3) & (y < 0.06)
    if on.any():
        u, a, r = c.ax[on].T
        row = np.floor(u / l); fu = u / l - row
        n = np.maximum(4, np.round(2 * math.pi * r / w / 2) * 2)
        fa = (a / (2 * math.pi) * n + 0.5 * (row % 2)) % 1 - 0.5
        rim = fu - (0.98 - 2.2 * fa * fa)      # 丸いふち
        b = c.t[on]
        t[on] = np.where((rim < -0.45) & (np.abs(fa) < 0.30), np.clip(b + 1, 1, 5), np.where(rim > 0, np.clip(b - 0, 1, 5), b))
        line[on] = np.abs(rim) < 0.62 / l
    c.t, c.line = t, line
    c.deep = True

def lava(c, size=16, seed=4):
    """溶岩：流れの小さい もり上がりと、内がわから光る、とぎれた割れ目。"""
    f1, f2, k, k2, w = cells(c.q, size * 0.5, seed + 3, 0.9)
    z = (w * c.up).sum(1) / size * 2
    t = np.clip(np.minimum(c.t, 4) + ((z > 0.24) & (k > 0.35)) - ((f2 - f1 < 1.3) & (z < 0) & (k2 > 0.3)), 1, 4)
    d1, d2, h, h2, v = cells(c.q, size, seed, 0.8)
    e = d2 - d1; on = (h2 < 0.30) & (c.l < 0.80)
    t = np.where(on & (e < 2.6), np.maximum(t, 4), t)
    c.t = np.where(on & (e < 1.2), 5, t)

def plate(c, size=9, seed=6, rivet=0.4):
    """よろい・金：するどい光の筋と、びょう。"""
    c.t = np.where(c.l > 0.93, 5, np.where(c.l > 0.76, 4, np.where((c.l > 0.30) & (c.l < 0.42), 2, c.t)))
    d1, d2, h, h2, v = cells(c.q, size, seed, 0.5)
    c.line = (d1 < 0.8) & (h < rivet) & (c.t < 5)
    c.lit = True

def wood(c, size=5, seed=8, axis=0):
    """木目：長い向きの、とぎれた線。"""
    q = c.q.copy(); q[:, axis] *= 0.16
    d1, d2, h, h2, v = cells(q, size, seed, 0.7)
    _pix(c, h < 0.25, -1); _pix(c, h > 0.84, 1)
    c.line = (d2 - d1 < 0.75) & (h2 < 0.75)

def crystal(c, size=8, seed=9):
    """結晶：面ごとに はっきり明るさを変え、角を光らせる。"""
    d1, d2, h, h2, v = cells(c.q, (size * 0.8, size * 0.8, size * 1.5), seed, 0.8)
    _pix(c, h < 0.35, -1); _pix(c, h > 0.68, 1)
    c.t = np.where((d2 - d1 < 0.9) & (h2 < 0.55), 5, c.t)

def skin(c, size=7, seed=11):
    """はだ：ところどころの、いぼと、しみ。"""
    d1, d2, h, h2, v = cells(c.q, size, seed, 0.9)
    y = (v * c.up).sum(1)
    on = (d1 < 1.5) & (h < 0.34)
    _pix(c, on & (y >= 0), 1); _pix(c, on & (y < 0), -1)

def cloth(c, size=7, seed=12):
    """布：たての しわ。"""
    q = c.q.copy(); q[:, 2] *= 0.22
    d1, d2, h, h2, v = cells(q, size, seed, 0.9)
    _pix(c, h < 0.24, -1); _pix(c, (h > 0.82) & (c.t >= 3), 1)
    c.line = (d2 - d1 < 0.6) & (h2 < 0.45)

def _face(c):
    """箱の面の上の、横と縦の場所。"""
    k = np.abs(c.n).argmax(1)
    x = np.where(k == 0, c.q[:, 1], c.q[:, 0]); y = np.where(k == 2, c.q[:, 1], c.q[:, 2])
    return x, y, k

def brick(c, w=13, h=8, seed=13):
    """石組み：たがいちがいの石と、欠け。"""
    x, y, k = _face(c)
    r = np.floor(y / h); u = x / w + 0.5 * (r % 2); i = np.floor(u)
    a = _hash(i.astype(np.int64), r.astype(np.int64), k.astype(np.int64), seed)
    _pix(c, a[0] < 0.28, -1); _pix(c, (a[0] > 0.78) & (c.t >= 2), 1)
    fx, fy = (u - i) * w, y - r * h
    c.line = ((fx < 1.0) | (fy < 1.0)) & (a[1] < 0.9)
    c.lit = True
    d1, d2, g, g2, v = cells(c.q, 5, seed + 1)
    _pix(c, (d1 < 1.0) & (g < 0.16), -1)

def plank(c, w=6, seed=14, axis=0):
    """板：すじ目と木目。"""
    x, y, k = _face(c)
    if axis == 2: x, y = y, x
    r = np.floor(y / w); a = _hash(r.astype(np.int64), k.astype(np.int64), k.astype(np.int64) * 0, seed)
    q = np.stack([x * 0.18 + a[0] * 40, y, r * 9.0], 1)
    d1, d2, h, h2, v = cells(q, 3.0, seed, 0.9)
    _pix(c, h < 0.26, -1); _pix(c, (h > 0.80) & (c.t >= 2), 1)
    c.line = (y - r * w) < 1.0
    c.lit = True

def vein(c, size=9, seed=15):
    """虫の羽：すじと、色のむら。"""
    d1, d2, h, h2, v = cells(c.q, size, seed, 0.9)
    _pix(c, h < 0.35, -1); _pix(c, h > 0.75, 1)
    c.line = d2 - d1 < 0.8
    c.soft = True

def jelly(c, size=9, seed=16):
    """ぷるぷる：中の あわ。"""
    d1, d2, h, h2, v = cells(c.q, size, seed, 0.8)
    y = (v * c.up).sum(1)
    on = (h < 0.45) & (d1 < 2.3)
    _pix(c, on & (y > 0.4), 1); _pix(c, on & (y <= 0.4) & (d1 > 1.2), -1)

def feather(c, w=3.2, l=8, seed=17):
    """羽：たてに細長い羽が、かさなる。"""
    x, z = c.q[:, 1] / w, c.q[:, 0] / l
    i = np.floor(x); a = _hash(i.astype(np.int64), i.astype(np.int64) * 0, i.astype(np.int64) * 0, seed)
    u = z + a[0]; r = np.floor(u); fu, fx = u - r, x - i
    _pix(c, fu < 0.35, 1)
    c.line = (fu > 0.88) | ((fx < 1.0 / w) & (fu > 0.45))
    c.soft = True

def flame(c, size=5, seed=18, a=0.42):
    """炎：となりの色の舌が、点で まざる（alt の色に替える）。"""
    q = c.q.copy(); q[:, 2] *= 0.45
    d1, d2, h, h2, v = cells(q, size, seed, 0.95)
    c.alt = (h < a) & (d2 - d1 > 0.9)

def beam(c, size=5, seed=19):
    """光の柱：たてに走る、明るい筋と暗い筋。"""
    q = c.q.copy(); q[:, 2] *= 0.10
    d1, d2, h, h2, v = cells(q, size, seed, 0.95)
    c.t = np.where(h < 0.30, 3, np.where(h > 0.55, 5, 4))

KIND = dict(beam=beam, flame=flame, brick=brick, plank=plank, vein=vein, jelly=jelly, feather=feather, stone=stone, clump=clump, fur=fur, scale=scale, lava=lava, plate=plate, wood=wood, crystal=crystal, skin=skin, cloth=cloth)
