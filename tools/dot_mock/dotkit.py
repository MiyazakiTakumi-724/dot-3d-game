"""ドット絵のモックを描く道具（2026-12-28）。
形（sdf.cpp）を並べて、向きごとに1枚のドット絵にする。輪切りを回すのではなく、向きごとに描き直すので、点がつぶれない。
色は材料ごとに6段（線・深いかげ・かげ・地・光・つや）だけ。形の重なる所には、下になる方の濃い色で線を入れる。"""
import ctypes, math, os
import numpy as np
import grain

P = 32
_lib = ctypes.CDLL(os.environ.get("SDF_SO", "/tmp/sdf.so"))
_dp = ctypes.POINTER(ctypes.c_double)

# ---------------------------------------------------------------- 色
def hex2rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))

def _lin(c):
    c = c / 255.0
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4

def _srgb(c):
    c = max(0.0, min(1.0, c))
    return round(255 * (12.92 * c if c <= 0.0031308 else 1.055 * c ** (1 / 2.4) - 0.055))

def to_lch(rgb):
    r, g, b = (_lin(c) for c in rgb)
    l = (0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b) ** (1 / 3)
    m = (0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b) ** (1 / 3)
    s = (0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b) ** (1 / 3)
    L = 0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s
    A = 1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s
    B = 0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s
    return L, math.hypot(A, B), math.atan2(B, A)

def from_lch(L, C, h):
    A, B = C * math.cos(h), C * math.sin(h)
    l = (L + 0.3963377774 * A + 0.2158037573 * B) ** 3
    m = (L - 0.1055613458 * A - 0.0638541728 * B) ** 3
    s = (L - 0.0894841775 * A - 1.2914855480 * B) ** 3
    return (_srgb(4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s),
            _srgb(-1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s),
            _srgb(-0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s))

def _toward(h, target, amt):
    d = (target - h + math.pi) % (2 * math.pi) - math.pi
    return h + max(-amt, min(amt, d))

COOL = math.radians(300)
WARM = math.radians(85)

def ramp(base, k=1.0):
    """地の色から6段：線・深いかげ・かげ・地・光・つや。かげは青紫へ、光は黄色へ色をずらす。"""
    L, C, h = to_lch(hex2rgb(base))
    f = lambda dl, dc, amt, tgt: from_lch(max(0.05, min(0.985, L + dl * k)), max(0.0, C * dc + 0.004), _toward(h, tgt, math.radians(amt)))
    return [f(-0.36 * max(0.45, L), 0.9, 34, COOL), f(-0.22 * max(0.5, L), 1.0, 26, COOL), f(-0.115 * max(0.6, L), 1.04, 14, COOL),
            hex2rgb(base), f(0.075, 0.96, 10, WARM), f(0.15, 0.7, 16, WARM)]

INK = (27, 20, 36)

FOE_INK = (52, 14, 30)

def mix(a, b, t):
    return tuple(round(a[i] + (b[i] - a[i]) * t) for i in range(3))

# ---------------------------------------------------------------- 向き
def rx(a):
    c, s = math.cos(a), math.sin(a)
    return np.array([[1, 0, 0], [0, c, -s], [0, s, c]], float)
def ry(a):
    c, s = math.cos(a), math.sin(a)
    return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]], float)
def rz(a):
    c, s = math.cos(a), math.sin(a)
    return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]], float)
I3 = np.eye(3)
def v3(*a):
    return np.array(a, float)

class Scene:
    """形の入れもの。mat で材料を、group で組（重なりに線を入れる単位）を作る。前は +y、上は +z、右手は +x。"""
    def __init__(self):
        self.prims = []
        self.mats = []      # {ramp, glow, bias}
        self.names = {}
        self.groups = []    # {line, tone}
        self.M = I3
        self.T = np.zeros(3)
        self.stamps = []
        self.k = 0.0

    def mat(self, name, base, k=1.0, glow=False, bias=0.0, hair=False, ramp_=None, flat=False, face=False):
        if name not in self.names:
            self.names[name] = len(self.mats)
            self.mats.append({"ramp": ramp_ or ramp(base, k), "glow": glow, "bias": bias, "hair": hair, "flat": flat, "face": face, "name": name})
        return self.names[name]

    def group(self, line=1.6, tone=0, k=0.0):
        """line：これより奥の形に、この形のふちの線が入る。tone：線の濃さ（0 線・1 深いかげ）"""
        self.groups.append({"line": line, "tone": tone})
        self.k = k
        return len(self.groups) - 1

    def at(self, M, T):
        s = self
        class _C:
            def __enter__(c):
                c.o = (s.M, s.T)
                s.T = s.M @ np.asarray(T, float) + s.T
                s.M = s.M @ M
            def __exit__(c, *a):
                s.M, s.T = c.o
        return _C()

    def pt(self, p):
        return self.M @ np.asarray(p, float) + self.T

    def _add(self, typ, mat, op, vals, R=None, k=None, g=None):
        row = np.zeros(P)
        row[0], row[1], row[2], row[3] = typ, (len(self.groups) - 1 if g is None else g), self.names[mat] if isinstance(mat, str) else mat, op
        row[4:4 + len(vals)] = vals
        if R is not None:
            row[16:16 + len(R)] = R
        row[25] = self.k if k is None else k
        self.prims.append(row)

    def ell(self, c, r, mat, R=None, op=0, k=None):
        r = (r, r, r) if np.isscalar(r) else r
        RR = self.M @ (R if R is not None else I3)
        self._add(0, mat, op, [*self.pt(c), *r], RR.flatten(), k)

    def limb(self, a, b, ra, rb, mat, op=0, k=None):
        self._add(1, mat, op, [*self.pt(a), *self.pt(b), ra, rb], None, k)

    def curve(self, pts, rads, mat, k=0.6):
        for i in range(len(pts) - 1):
            self.limb(pts[i], pts[i + 1], rads[i], rads[i + 1], mat, k=k)

    def box(self, c, h, mat, R=None, r=0.0, op=0, k=None):
        RR = self.M @ (R if R is not None else I3)
        self._add(2, mat, op, [*self.pt(c), *h, r], RR.flatten(), k)

    def tri(self, a, b, c, mat, th=0.6, op=0, k=None):
        """三角の板。羽・ひれ・耳・きばに。th は厚みの半分。"""
        self._add(5, mat, op, [*self.pt(a), *self.pt(b), *self.pt(c), th], None, k)

    def bell(self, bot, top, r0, r1, mat, bulge=0.0, flat=1.0, folds=0, depth=0.0, phase=0.0, gap=0.0, thick=0.0, rag=0.0, turn=0.0, op=0, k=None):
        """すそ。bot と top は真ん中の点、r0・r1 は下と上の半径。folds はひだの数、gap は前の開き。z は世界のまま。"""
        self._add(3, mat, op, [*self.pt(bot), *self.pt(top), r0, r1, bulge, flat, folds, depth, 0], [0, phase, gap, thick, rag, turn], k)

    def cut(self, n, at, op=3):
        """今の組を平らな面で切る。n の向きの側をすてる。"""
        n = self.M @ np.asarray(n, float)
        n = n / np.linalg.norm(n)
        self._add(4, 0, op, [*n, float(n @ self.pt(at))])

    def stamp(self, fn, p, n=None, depth=2.5):
        """描いたあとに置く点（目・口）。p は場所、n は面の向き（見えないときは置かない）。"""
        self.stamps.append((fn, self.pt(p), None if n is None else self.M @ np.asarray(n, float), depth))

ELEV = math.radians(31)
LIGHT = (-0.50, 0.72, 0.48)

ZOOM = [1.0]
def project(p, yaw, cx, cy):
    ca, sa, ce, se = math.cos(yaw), math.sin(yaw), math.cos(ELEV), math.sin(ELEV)
    X = -(p[0] * ca - p[1] * sa)
    D = p[0] * sa + p[1] * ca
    z = ZOOM[0]
    return cx + X * z, cy + (D * se - p[2] * ce) * z, D * ce + p[2] * se

class Sprite:
    pass

def draw(sc, yaw, w=64, h=64, cx=None, cy=None, ss=3, outline=True, ink=0.62, clean=True, zoom=1.0, low=False):
    ZOOM[0] = zoom
    cx = w / 2 if cx is None else cx
    cy = h - 10 if cy is None else cy
    prims = np.array(sc.prims, dtype=np.float64)
    out = np.zeros((h * ss, w * ss, 9), dtype=np.float64)
    cam = np.array([cx, cy, ELEV, yaw, *LIGHT, zoom], dtype=np.float64)
    _lib.render(prims.ctypes.data_as(_dp), len(prims), len(sc.groups), w, h, ss, cam.ctypes.data_as(_dp), out.ctypes.data_as(_dp))
    # 1点の中のいくつかの調べた結果から、多数決で材料と組を決める
    o = out.reshape(h, ss, w, ss, 9).transpose(0, 2, 1, 3, 4).reshape(h, w, ss * ss, 9)
    hit = o[..., 0] > 0
    cov = hit.sum(-1)
    full = cov * 2 >= ss * ss
    key = np.where(hit, o[..., 1] * 1000 + o[..., 2], -1).astype(int)
    L = np.array(LIGHT) / np.linalg.norm(LIGHT)
    lam = o[..., 4] * L[0] + o[..., 5] * L[1] + o[..., 6] * L[2]
    mat = np.full((h, w), -1)
    grp = np.full((h, w), -1)
    dep = np.full((h, w), -1e9)
    lit = np.zeros((h, w))
    shd = np.zeros((h, w))
    nrm = np.zeros((h, w, 3))
    who = np.zeros((h, w), int)
    at = np.zeros((h, w, 3))      # 画面の右・上・手前の場所
    if full.any():
        K, O = key[full], o[full]
        n = (K[:, :, None] == K[:, None, :]).sum(2) * (K >= 0)      # 同じ答えの数（同じ数なら、小さい番号）
        kk = K[np.arange(len(K)), np.lexsort((K, -n), axis=1)[:, 0]]
        s = K == kk[:, None]; c = s.sum(1)
        mean = lambda v: (v * s).sum(1) / c
        mat[full], grp[full] = kk // 1000, kk % 1000
        dep[full], lit[full], shd[full] = mean(O[..., 3]), mean(lam[full]), mean(O[..., 7])
        nrm[full] = np.stack([mean(O[..., i]) for i in (4, 5, 6)], 1)
        order = [ss * ss // 2] + [i for i in range(ss * ss) if i != ss * ss // 2]      # 真ん中の答えを先に使う
        j = np.array(order)[s[:, order].argmax(1)]; r = np.arange(len(K))
        who[full] = O[r, j, 8].astype(int)
        yy, xx = np.nonzero(full)
        at[full] = np.stack([(xx + (j % ss + 0.5) / ss - cx) / zoom, (cy - yy - (j // ss + 0.5) / ss) / zoom, O[r, j, 3]], 1)
    tone = np.full((h, w), 3)
    for i, m in enumerate(sc.mats):
        a = mat == i
        if not a.any():
            continue
        l = lit + m["bias"]
        if m.get("tex"):
            l = l + (np.add.outer(np.arange(h), np.arange(w)) % 2 - 0.5) * m.get("dith", 0.10)      # 明るさの境目を、市松の点でつなぐ
        t = np.where(l > 0.86, 4, np.where(l > 0.30, 3, np.where(l > -0.28, 2, 1)))
        t = np.where((shd < 0.5) & (t > 2), 2, t)
        if m["hair"]:
            t = np.where(l > 0.965, 5, np.where(l > 0.80, 4, np.where(l > 0.36, 3, np.where(l > -0.15, 2, 1))))
            t = np.where((shd < 0.5) & (t > 2), 2, t)
        if m["flat"]:
            t = np.where((shd < 0.5) | (l < -0.1), 2, 3)
        if m.get("face"):
            t = np.where(l > -0.25, 3, 2)
        if m["glow"]:
            t = np.where(l > 0.5, 5, np.where(l > -0.1, 4, 3))
        tone = np.where(a, t, tone)
    if clean:
        tone = _clean(tone, mat, full, [i for i, m in enumerate(sc.mats) if m.get("tex")])
    if any(m.get("tex") for m in sc.mats):
        tone = _grain(sc, tone, mat, grp, full, who, at, lit, dep, yaw, zoom, nrm)
    if low:
        tone = _rim(sc, tone, mat, grp, full, dep)
    # 形の重なりの線：手前の形のとなりで、奥にある方の点を濃くする
    line = np.full((h, w), -1)
    gl, gt = np.array([g["line"] for g in sc.groups] + [0.0]), np.array([g["tone"] for g in sc.groups] + [0])
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        d2 = np.roll(dep, (dy, dx), (0, 1))
        g2 = np.roll(grp, (dy, dx), (0, 1))
        f2 = np.roll(full, (dy, dx), (0, 1))
        a = full & f2 & (g2 != grp) & (d2 - dep > gl[g2])
        line = np.where(a & ((line < 0) | (line > gt[g2])), gt[g2], line)
    # ひとりぼっちの線の点は消す
    if clean:
        on = line >= 0
        pad = np.pad(on, 1)
        cnt = sum(pad[1 + a:h + 1 + a, 1 + b:w + 1 + b].astype(int) for a in (-1, 0, 1) for b in (-1, 0, 1) if a or b)
        line = np.where(on & (cnt < 2) & (line > 0), -1, line)
    glow = np.array([m["glow"] for m in sc.mats] + [False])
    tone = np.where((line >= 0) & ~glow[mat], line, tone)
    rgb = np.zeros((h, w, 4), dtype=np.uint8)
    for y, x in zip(*np.nonzero(full)):
        rgb[y, x, :3] = sc.mats[mat[y, x]]["ramp"][tone[y, x]]
        rgb[y, x, 3] = 255
    s = Sprite()
    s.rgb, s.dep, s.mat, s.grp, s.full, s.yaw, s.cx, s.cy, s.sc, s.tone = rgb, dep, mat, grp, full, yaw, cx, cy, sc, tone
    for fn, p, n, lim in sc.stamps:
        X, Y, D = project(p, yaw, cx, cy)
        face = 1.0
        if n is not None:
            ca, sa = math.cos(yaw), math.sin(yaw)
            face = (n[0] * sa + n[1] * ca) * math.cos(ELEV) + n[2] * math.sin(ELEV)
        fn(s, X, Y, D, face, lim)
    if outline:
        add_outline(s, ink)
    return s

def _frames(sc):
    """形ごとの、模様をはる向き。玉と箱は組の1つめの形に合わせ、長い形は軸にそわせて、つながった長さを足していく。"""
    F, first, last = [], {}, {}
    for p in sc.prims:
        t, g = int(p[0]), int(p[1])
        if t in (0, 2):
            f = (p[16:25].reshape(3, 3), p[4:7].copy(), 0.0, 0.0, 0.0, 0.0)
            F.append(first.setdefault(g, f) if int(p[3]) == 0 else f)
        elif t == 1:
            a, b = p[4:7], p[7:10]; L = float(np.linalg.norm(b - a)); w = (b - a) / max(L, 1e-6)
            q = last.get(g); on = q is not None and np.linalg.norm(q[0] - a) < 0.05
            e = q[2] if on else np.array((0.95, 0.27, 0.16))      # つながった形は、前の向きを引きつぐ（とちゅうで模様がひっくり返らない）
            e = e - (e @ w) * w; n = np.linalg.norm(e); e = e / n if n > 0.05 else np.cross(w, (0, 0.6, 0.8)) / np.linalg.norm(np.cross(w, (0, 0.6, 0.8)))
            s = q[1] if on else 0.0
            last[g] = (b.copy(), s + L, e)
            F.append((np.stack([e, np.cross(w, e), w], 1), a.copy(), s, L, p[10], p[11]))
        elif t == 5:        # 板：根もとから先への向きにそわせる
            a, b, c = p[4:7], p[7:10], p[10:13]
            e = b - a if np.linalg.norm(b - a) > np.linalg.norm(c - a) else c - a
            e = e / max(1e-6, np.linalg.norm(e)); n = np.cross(b - a, c - a); n = n / max(1e-6, np.linalg.norm(n))
            F.append((np.stack([e, np.cross(n, e), n], 1), a.copy(), 0.0, 0.0, 0.0, 0.0))
        else:
            F.append((I3, p[4:7].copy() if t != 4 else np.zeros(3), 0.0, 0.0, 0.0, 0.0))
    return F

def _grain(sc, tone, mat, grp, full, who, at, lit, dep, yaw, zoom, nrm):
    F = _frames(sc)
    ca, sa, ce, se = math.cos(yaw), math.sin(yaw), math.cos(ELEV), math.sin(ELEV)
    W = lambda X, D, Z: np.array([-X * ca + D * sa, X * sa + D * ca, Z])
    right, up, fwd = W(1, 0, 0), W(0, -se, ce), W(0, ce, se)
    U = up - right * 0.45; U /= np.linalg.norm(U)
    h, w = tone.shape
    crack, poke = np.zeros((h, w), bool), np.zeros((h, w), bool)
    for i, m in enumerate(sc.mats):
        if not m.get("tex"):
            continue
        a = mat == i
        if not a.any():
            continue
        P0 = at[a]; p = P0[:, :1] * right + P0[:, 1:2] * up + P0[:, 2:] * fwd
        k = who[a]; N0 = nrm[a]; N0 = N0[:, :1] * right + N0[:, 1:2] * up + N0[:, 2:] * fwd; nl = np.zeros((len(k), 3)); q = np.zeros((len(k), 3)); ul = np.zeros((len(k), 3)); ax = np.zeros((len(k), 3))
        for j in np.unique(k):
            R, c, s, L, r0, r1 = F[j]; b = k == j
            v = (p[b] - c) @ R
            if L:
                r = r0 + (r1 - r0) * np.clip(v[:, 2] / L, 0, 1)
                ax[b] = np.stack([(v[:, 2] + s) * zoom, np.arctan2(v[:, 1], v[:, 0]) + math.pi, np.full(b.sum(), max(r0, r1)) * zoom], 1)
                v = v + (0, 0, s)
            q[b] = v * zoom; ul[b] = U @ R; nl[b] = N0[b] @ R
        c = grain.Ctx()
        c.q, c.up, c.ax, c.n, c.t, c.l = q, ul, ax, nl, tone[a].copy(), lit[a] + m["bias"]
        c.line, c.lit, c.soft, c.deep, c.alt, c.fringe = np.zeros(len(k), bool), False, False, False, None, 0.0
        kind, kw = m["tex"]
        grain.KIND[kind](c, **kw)
        tone[a] = np.where(c.line, np.clip(c.t - 1, 1, 3) if c.soft else np.clip(c.t - 2, 1, 2) if c.deep else 1, c.t)
        if c.lit:
            z = np.zeros((h, w), bool); z[a] = c.line; crack |= z
        if c.fringe:      # 葉や毛のふちは、ところどころ1点とび出させる
            z = np.zeros((h, w), bool); z[a] = grain.cells(q, 2.6, 31, 0.9)[2] < c.fringe; poke |= z
        if c.alt is not None and m.get("alt") in sc.names:
            v = mat[a]; v[c.alt] = sc.names[m["alt"]]; mat[a] = v
    for dy, dx in ((-1, 0), (0, -1), (0, 1), (1, 0)):
        src = poke & full
        to = np.roll(src, (dy, dx), (0, 1)) & ~full
        if dy < 0 or dx:
            for A in (mat, grp, dep, tone): A[to] = np.roll(A, (dy, dx), (0, 1))[to]
            full |= to; poke &= ~to
    # 割れ目のすぐ下（光のくる側のふち）は、1段明るい
    e = np.roll(crack, (1, 0), (0, 1)) & ~crack & full & (mat == np.roll(mat, 1, 0))
    tone = np.where(e & (tone < 4), tone + 1, tone)
    # 組のふち：左上は明るい1点の線、右下は濃い線
    tex = np.array([bool(m.get("tex")) and not m["glow"] for m in sc.mats] + [False])[mat] & full
    def out(dy, dx):
        g2, d2 = np.roll(grp, (dy, dx), (0, 1)), np.roll(dep, (dy, dx), (0, 1))
        return ~np.roll(full, (dy, dx), (0, 1)) | ((g2 != grp) & (d2 < dep - 1.0))
    a, b = out(1, 0) | out(0, 1), out(-1, 0) | out(0, -1)
    tone = np.where(tex & a & ~b & (tone >= 2) & (tone < 5), tone + 1, tone)
    return np.where(tex & b & ~a & (tone > 1), tone - 1, tone)

def _rim(sc, tone, mat, grp, full, dep):
    """点を大きくした絵（ぬし）用：形ごとに、左上のふちに1点の光、右下のふちに1点のかげを入れて、面を手で打ったように見せる。"""
    tex = np.array([not (m["glow"] or m["flat"] or m["face"]) for m in sc.mats] + [False])[mat] & full
    def out(dy, dx):
        g2, d2 = np.roll(grp, (dy, dx), (0, 1)), np.roll(dep, (dy, dx), (0, 1))
        return ~np.roll(full, (dy, dx), (0, 1)) | ((g2 != grp) & (d2 < dep - 1.0))
    a, b = out(1, 0) | out(0, 1), out(-1, 0) | out(0, -1)
    tone = np.where(tex & a & ~b & (tone >= 2) & (tone < 5), tone + 1, tone)
    return np.where(tex & b & ~a & (tone > 1), tone - 1, tone)

def _clean(tone, mat, full, skip=()):
    """ひとりぼっちの点（まわりの同じ材料に、同じ明るさがない点）を、まわりに合わせる。"""
    h, w = tone.shape
    for _ in range(2):
        t2 = tone.copy()
        for y, x in zip(*np.nonzero(full & ~np.isin(mat, skip) if len(skip) else full)):
            if 0 < y < h - 1 and 0 < x < w - 1:
                n = [(y - 1, x), (y + 1, x), (y, x - 1), (y, x + 1)]
                same = [tone[a] for a in n if full[a] and mat[a] == mat[y, x]]
                if len(same) >= 2 and tone[y, x] not in same:
                    v, c = np.unique(same, return_counts=True)
                    t2[y, x] = v[c.argmax()]
        tone = t2
    return tone

def add_outline(s, ink=0.62, foe=False):
    h, w = s.full.shape
    solid = s.rgb[..., 3] > 0
    pad = np.pad(solid, 1)
    edge = ~solid & (pad[2:, 1:-1] | pad[:-2, 1:-1] | pad[1:-1, 2:] | pad[1:-1, :-2])
    for y, x in zip(*np.nonzero(edge)):
        best = None
        for a, b in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)):
            if 0 <= a < h and 0 <= b < w and solid[a, b]:
                m = s.mat[a, b]
                if m >= 0 and (best is None or s.dep[a, b] > best[0]):
                    best = (s.dep[a, b], m)
                elif best is None:
                    best = (-1e8, -1)
        if best is not None:
            c = INK if best[1] < 0 else (mix(s.sc.mats[best[1]]["ramp"][0], FOE_INK, 0.86) if foe else mix(s.sc.mats[best[1]]["ramp"][0], INK, ink))
            s.rgb[y, x] = (*c, 255)

def px(s, x, y, c, D=None, lim=2.5):
    h, w = s.full.shape
    if 0 <= x < w and 0 <= y < h and s.full[y, x]:
        if D is not None and s.dep[y, x] - D > lim:
            return False
        s.rgb[y, x, :3] = hex2rgb(c) if isinstance(c, str) else c
        return True
    return False
