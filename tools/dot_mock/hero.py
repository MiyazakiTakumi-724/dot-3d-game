"""主人公の案（モック）。勇者ではなく「灯り守」。剣や鉄球を持っても、旅人か村の子に見えるように。"""
import math
import numpy as np
from dotkit import *
from body import *
from parts import *

def lantern(sc, p, R=I3, s=1.0):
    """腰の灯り。"""
    sc.mat("iron", "#5a5266", bias=0.2)
    sc.mat("flame", "#ffc94a", glow=True)
    with sc.at(R, p):
        sc.group(line=1.0, tone=0)
        sc.ell((0, 0, 1.0 * s), (1.9 * s, 1.9 * s, 1.1 * s), "iron")
        sc.limb((0, 0, 1.6 * s), (0, 0, 2.6 * s), 0.6 * s, 0.6 * s, "iron")
        sc.group(line=9, tone=0)
        sc.ell((0, 0, -1.2 * s), (1.9 * s, 1.9 * s, 2.2 * s), "flame")
        sc.group(line=9, tone=0)
        sc.ell((0, 0, -3.4 * s), (2.0 * s, 2.0 * s, 0.9 * s), "iron")

def sword(sc, h, d, L=14.5, w=1.25, steel="#d3deea", hilt="#6a4630", guard="#a08a5a", up=(0, 0, 1)):
    """古い、まっすぐな剣。"""
    sc.mat("steel", steel, k=0.9); sc.mat("hilt", hilt); sc.mat("guard", guard)
    d = np.asarray(d, float); d = d / np.linalg.norm(d)
    sd = np.cross(d, np.asarray(up, float))
    if np.linalg.norm(sd) < 0.2:
        sd = np.cross(d, v3(0, 1, 0.01))
    sd /= np.linalg.norm(sd)
    n = np.cross(sd, d)
    R = np.stack([sd, d, n], 1)
    sc.group(line=0.8, tone=0)
    with sc.at(R, h):
        sc.limb((0, -2.4, 0), (0, 1.6, 0), 0.9, 0.9, "hilt")
        sc.group(line=0.8, tone=0)
        sc.box((0, 2.2, 0), (2.7, 0.75, 0.9), "guard", r=0.3)
        sc.group(line=0.8, tone=0)
        sc.box((0, 2.6 + L / 2, 0), (w, L / 2, 0.8), "steel", r=0.2)
        sc.ell((0, 2.6 + L, 0), (w, 2.2, 0.75), "steel")

def ball(sc, c, r=5.0, col="#6d7484"):
    sc.mat("ball", col, k=1.25)
    sc.group(line=1.0, tone=0)
    sc.ell(c, r, "ball")

def bow(sc, grip, nock, bend=1.0, L=12.5, arrow=True, cant=0.30, tip=13.0):
    """弓。grip は左手、nock は弦を引く右手（None なら弦はまっすぐ）。少しかたむけて、どの向きからも弓の形が見えるようにする。"""
    sc.mat("bowwood", "#ecd6a4"); sc.mat("bowgrip", "#cf5140"); sc.mat("string", "#f2ead8", flat=True)
    sc.mat("shaft", "#d9b47a"); sc.mat("steel", "#d3deea", k=0.9); sc.mat("feather", "#f5efe0")
    grip = np.asarray(grip, float)
    f = v3(0, 1, 0) if nock is None else grip - np.asarray(nock, float)
    f = f / np.linalg.norm(f)
    u = v3(math.sin(cant), 0, math.cos(cant)); u = u - f * float(u @ f); u /= np.linalg.norm(u)
    tips = []
    sc.group(line=0.8, tone=0)
    for sd in (1, -1):
        pts = [grip + u * sd * L * t + f * (1.2 * math.sin(t * math.pi) * 1.4 - (2.2 + 3.4 * bend) * t ** 2 + (1.6 * max(0, t - 0.75) * 4 * 0.5)) for t in (0, 0.25, 0.5, 0.75, 1.0)]
        sc.curve(pts, [0.85, 0.85, 0.75, 0.65, 0.5], "bowwood")
        tips.append(pts[-1])
    sc.group(line=0.6, tone=0)
    sc.limb(grip - u * 1.5, grip + u * 1.5, 1.35, 1.35, "bowgrip")
    sc.group(line=9, tone=0)
    n = (tips[0] + tips[1]) / 2 if nock is None else np.asarray(nock, float)
    for t in tips:
        sc.limb(t, n, 0.42, 0.42, "string")
    if arrow:
        sc.group(line=0.8, tone=0)
        e = n + f * tip
        sc.limb(n, e, 0.55, 0.55, "shaft")
        sc.limb(e, e + f * 2.0, 1.1, 0.4, "steel")
        sc.group(line=0.6, tone=1)
        sc.limb(n + f * 0.6, n + f * 2.6, 1.05, 0.8, "feather")

def staff(sc, h, d, glow=1.0, L=9.5, down=9.0, orb="#ff9a3c"):
    """木の杖。先に、火の玉をはさんだ、まがった枝。glow で火の大きさが変わる。"""
    sc.mat("stick", "#8a6242"); sc.mat("orb", orb, glow=True); sc.mat("orbcore", "#fff1b8", glow=True)
    h, d = np.asarray(h, float), np.asarray(d, float); d = d / np.linalg.norm(d)
    s = np.cross(d, v3(0, 1, 0.01)); s = s / np.linalg.norm(s)
    n = np.cross(s, d)
    sc.group(line=0.8, tone=0)
    sc.limb(h - d * down, h + d * L, 0.85, 1.05, "stick")
    t = h + d * L
    c = t + d * 3.0
    for q in (s, -s * 0.9):
        sc.curve([t, t + q * 2.6 + d * 1.2, c + q * 3.0 + d * 0.8, c + q * 1.6 + d * 3.0], [1.05, 0.95, 0.8, 0.45], "stick")
    sc.group(line=9, tone=0)
    sc.ell(c, 1.7 + 0.9 * glow, "orb")
    if glow > 0.8:
        sc.limb(c, c + v3(0, 0, 2.4 + 2.2 * glow), 1.5 + 0.6 * glow, 0.4, "orb")
    sc.ell(c + n * 0.4, 0.8 + 0.7 * glow, "orbcore")
    return c

def bottle(sc, h, d, off=0.6):
    """回復の薬。d は口の向き、off は手から びんの真ん中まで（マイナスだと、口のそばを持つ）。"""
    sc.mat("glass", "#e2574c", k=0.9); sc.mat("neck", "#f2ead8")
    h, d = np.asarray(h, float), np.asarray(d, float); d = d / np.linalg.norm(d)
    sc.group(line=0.8, tone=0)
    sc.ell(h + d * off, 2.5, "glass")
    sc.group(line=0.6, tone=0)
    sc.limb(h + d * (off + 1.8), h + d * (off + 3.6), 0.95, 0.95, "neck")

def twinkle(sc, pts, col="#fff3b0"):
    """きらめき：十字の光。"""
    sc.mat("twk", col, glow=True)
    for (x, y, z, r) in pts:
        sc.group(line=9, tone=0)
        for d in (v3(1, 0, 0), v3(0, 1, 0), v3(0, 0, 1)):
            sc.limb(v3(x, y, z) - d * r, v3(x, y, z) + d * r, 0.35, 0.35, "twk")
        sc.ell((x, y, z), r * 0.45, "twk")

def items(b, g, lamp=(-6.2, 3.2, 0.2)):
    sc, p = b.sc, b.p
    if lamp is not None:
        q = b.chestT + b.R @ v3(*lamp) + v3(p["swayx"] * 0.6, p["sway"] * 0.5, 0)
        lantern(sc, q, s=0.95)
    if "sword" in g:
        sword(sc, b.hand[1], np.asarray(g["sword"], float))
    if "bow" in g:
        o = g["bow"]
        bow(sc, b.hand[-1], b.hand[1] if o.get("pull") else None, bend=o.get("bend", 0.0), arrow=o.get("arrow", False), cant=o.get("cant", 0.30))
    if "staff" in g:
        d, k = g["staff"]
        staff(sc, b.hand[1], d, k)
    if "bottle" in g:
        bottle(sc, b.hand[1], *g["bottle"])
    if "twinkle" in g:
        twinkle(sc, g["twinkle"])
    if "ball" in g:
        c = g["ball"]
        m = (b.hand[1] + b.hand[-1]) / 2
        if isinstance(c, str):
            c = m + (b.R @ v3(0, 1.8, 0.6) if c == "hands" else v3(0, 0.0, 3.2))
        elif "streak" in g:
            sc.mat("ballblur", "#8d95a6", flat=True)
            sc.group(line=1.0, tone=0)
            sc.limb(c, g["streak"], 4.4, 1.0, "ballblur")
        ball(sc, c)
    if "dust" in g or "land" in g:
        i = g.get("dust", g.get("land"))
        o = v3(0, 19, 0) if "dust" in g else v3(p["x"], p["y"], 0)
        dust(sc, o, i, 6.0 if "dust" in g else 5.0)

def dust(sc, o, i, r0):
    """土ぼこり：輪になって広がり、小さくなって消える。"""
    sc.mat("dust", "#e9ddc0")
    n = 9
    for k in range(n):
        a = k / n * math.tau + 0.3
        r = r0 + [0.5, 4.0, 6.5, 8.0][i] + (k % 3) * 0.8
        s = [2.4, 2.2, 1.5, 0.8][i] * (1 - (k % 2) * 0.25)
        sc.group(line=1.0, tone=1)
        sc.ell(o + v3(math.sin(a) * r, math.cos(a) * r, s * 0.7 + i * 0.8), s, "dust")

def arc(s, a0, a1, k, o=(0, 2, 11), r=(11.0, 24.0), cols=((255, 255, 255), (196, 232, 255), (122, 178, 236))):
    """剣の軌跡：しっぽが細い三日月。外が白く、中が青い。角は前が0、右手の側が正。"""
    h, w = s.full.shape
    ce, se = math.cos(ELEV), math.sin(ELEV)
    ca, sa = math.cos(s.yaw), math.sin(s.yaw)
    for y in range(h):
        for x in range(w):
            X = x + 0.5 - s.cx
            D = (y + 0.5 - s.cy + o[2] * ce) / se
            wx, wy = -X * ca + D * sa, X * sa + D * ca
            dx, dy = wx - o[0], wy - o[1]
            rr = math.hypot(dx, dy)
            if rr < r[0] * 0.5 or rr > r[1]:
                continue
            t = (math.atan2(dx, dy) - a0) / (a1 - a0)      # 0 しっぽ → 1 剣の先
            if t < 0 or t > 1:
                continue
            thick = (r[1] - r[0]) * k * (t ** 0.8) * min(1.0, (1 - t) * 9 + 0.35)
            e = r[1] - rr
            if e > thick:
                continue
            dep = D * ce + o[2] * se
            if s.full[y, x] and s.dep[y, x] > dep:
                continue
            c = cols[0] if e < thick * 0.42 else (cols[1] if e < thick * 0.75 else cols[2])
            s.rgb[y, x] = (*c, 255)
            s.dep[y, x] = dep

def arc3(s, a0, a1, k, o, u, v, r=(11.0, 24.0), cols=((255, 255, 255), (196, 232, 255), (122, 178, 236)), side=(0, 0, 0)):
    """かたむいた面の、剣の軌跡（連続攻撃の2回目と3回目）。u が角0の向き、v が角90度の向き。色と太さは arc と同じ。side は、横に見えて線にならないように少しずらす量。"""
    H, W = s.full.shape
    t, e = np.meshgrid(np.linspace(0, 1, 240), np.linspace(0, 1, 44))
    th = a0 + (a1 - a0) * t
    thick = (r[1] - r[0]) * k * t ** 0.8 * np.minimum(1.0, (1 - t) * 9 + 0.35)
    q = r[1] - thick * e
    u, v = (np.asarray(x, float) / np.linalg.norm(x) for x in (u, v))
    p = [o[i] + q * (np.cos(th) * u[i] + np.sin(th) * v[i]) + side[i] * np.sin(th) * q for i in range(3)]
    X, Y, D = project(p, s.yaw, s.cx, s.cy)
    c = np.where(e < 0.42, 0, np.where(e < 0.75, 1, 2))
    for j in (2, 1, 0):
        m = (c == j) & (p[2] > 0.4)
        x, y, d = np.floor(X[m]).astype(int), np.floor(Y[m]).astype(int), D[m]
        a = (x >= 0) & (x < W) & (y >= 0) & (y < H); x, y, d = x[a], y[a], d[a]
        a = ~(s.full[y, x] & (s.dep[y, x] > d))
        s.rgb[y[a], x[a]] = [*cols[j], 255]

# ---------------------------------------------------------------- 案A 伯父の外とうの旅人
def hero_a(p, g):
    b = Body(p, leg=9.2, torso=8.6, w=4.5)
    sc = b.sc
    sc.mat("hair", "#d58f3c", k=1.1, hair=True)
    sc.mat("cloak", "#454c78")
    sc.mat("lining", "#b04c40")
    sc.mat("shirt", "#efe3c8")
    sc.mat("pants", "#8a6a50", bias=0.25)
    sc.mat("boots", "#6e5040", bias=0.2)
    sc.mat("belt", "#9a6236")
    sc.mat("gold", "#f5c95c", bias=0.3)
    b.legs("pants", "boots", r=2.2, cuff="belt")
    b.trunk("shirt")
    belt(b, "belt")
    for sd in (1, -1):
        b.arm(sd, "shirt", r=1.75)
    # 外とう：肩から すその広い形。前が開いて、中のシャツが見える
    sc.group(line=1.2, tone=0, k=0.0)
    top = b.neck + v3(0, -0.6, -0.2)
    bot = v3(p["x"] * 0.5 + p["swayx"], p["y"] * 0.5 - 1.6 + p["sway"], 6.0 + p["z"] * 0.6 - p["bounce"])
    sc.bell(bot, top, 8.6 + p["flare"], 4.4, "cloak", bulge=1.7, flat=0.90, folds=9, depth=0.17, phase=0.4 + p["swayx"] * 0.2, gap=0.80, thick=1.5, rag=1.4)
    sc.bell(bot - v3(0, 0, 0.1), bot + v3(0, 0, 2.6), 14, 14, "lining", op=2)
    # おろしたフード（首のまわりの大きなかたまり）
    sc.group(line=1.0, tone=0, k=1.6)
    n = b.neck
    for a in range(-4, 5):
        t = a / 4 * 2.25
        sc.ell(n + b.R @ v3(math.sin(t) * 4.8, -math.cos(t) * 4.2 + 0.3, 0.2 + math.cos(t) * 0.9), 2.3 if abs(a) < 4 else 1.8, "cloak")
    sc.group(line=0.6, tone=1)   # 留め具＝対のお守り
    sc.ell(n + b.R @ v3(0.0, 4.6, -1.4), (1.5, 0.9, 1.5), "gold")
    b.head(iris="#a8642c", mouth="dot")
    hair_mop(b, "hair")
    items(b, g)
    return sc

# ---------------------------------------------------------------- 案B 火の番の子（平たいぼうしと、大きな荷物）
PLATE = [False]
def hero_game(p, g):
    PLATE[0] = True
    return hero_b(p, g)
def hero_b(p, g):
    b = Body(p, leg=8.8, torso=8.4, w=4.4)
    sc = b.sc
    sc.mat("hair", "#6a4a3a", k=1.1, hair=True)
    sc.mat("cap", "#4d5f8c")
    sc.mat("coat", "#c9a35c")
    sc.mat("coat2", "#a37d44")
    sc.mat("shirt", "#efe6d2")
    sc.mat("red", "#cf5140")
    sc.mat("red2", "#f2e2c4")
    sc.mat("pants", "#6b5a4c", bias=0.25)
    sc.mat("boots", "#7a5640", bias=0.2)
    sc.mat("pack", "#96653f")
    sc.mat("roll", "#d9cfb4")
    b.legs("pants", "boots", r=2.3, cuff="boots")
    # 荷物
    q = b.chestT + b.R @ v3(0, -6.6, 5.4) + v3(p["swayx"] * 0.2, p["sway"] * 0.12, -p["bounce"] * 0.5)
    sc.group(line=1.0, tone=0)
    sc.box(q, (4.6, 2.9, 4.8), "pack", R=b.R, r=1.4)
    sc.group(line=0.8, tone=0)
    sc.box(q + b.R @ v3(0, -0.6, 2.4), (4.8, 3.0, 2.0), "coat2", R=b.R, r=1.0)
    sc.group(line=0.8, tone=0)
    u = q + b.R @ v3(0, 0.2, -6.2)
    sc.limb(u + b.R @ v3(-4.8, 0, 0), u + b.R @ v3(4.8, 0, 0), 2.0, 2.0, "roll")
    b.trunk("shirt")
    sc.ell(b.chestT + b.R @ v3(0, -2.0, 4.2), (8, 5.6, 7), "coat", op=2)
    if PLATE[0]:       # 胸当て：ふだんは上着と同じ色。鎧を着ると、ここの色だけが変わる（ゲームの書き出しのときだけ）
        sc.mat("plate", "#c9a35c"); sc.ell(b.chestT + b.R @ v3(0, 1.4, 5.6), (4.6, 5.0, 3.4), "plate", op=2)
    skirt(b, "coat", z=6.6, r0=5.8, r1=4.5, folds=5, depth=0.06, top=3.0, bulge=0.2, hem="coat2")
    belt(b, "boots", z=0.4, h=1.5, r=4.9)
    for sd in (1, -1):
        b.arm(sd, "coat", r=1.95, cuff="coat2")
        if PLATE[0]: sc.ell(b.sh[sd] + b.R @ v3(sd * 0.8, 0, 0.6), (2.5, 2.7, 2.0), "plate", op=2)
    scarf(b, "red", r=2.1, ring=4.4, dz=-0.6)
    long_scarf(b, "red", "red2")
    b.head(iris="#4f7a5a", mouth="dot", eye="#2b2030")
    with b.headf():
        cap(b, "hair", grow=(0.6, 0.4, 0.2), fr=(0, 3.4, 1.4))
        bo = -p["bounce"]; sw = p["swayx"] * 0.25
        for x, y, z in ((-5.6, 4.4, 0.4), (-2.6, 7.2, 0.8), (0.8, 7.6, 1.8), (3.6, 6.6, 0.6), (6.4, 3.6, 0.4)):
            lock(sc, (x * 0.7, 3.6, 4.0), (x + sw, y, z + bo * 0.6), 2.0, "hair", (0, 1.1, 0.3), **F)
        for sd in (1, -1):
            lock(sc, (sd * 6.0, -0.8, 1.8), (sd * 8.2 + sw, 0.0, -4.0 + bo), 2.2, "hair", (sd * 0.6, 0, 0), **F)
        b_(b, "hair", -4.6, bo * 0.8, sw)
    # 平たいぼうし（少しかたむけてかぶる）。倒れると、ぬげて転がる
    off = g.get("cap")
    if off:
        sc.M, keep, sc.T, keepT = I3, sc.M, v3(0, 0, 0), sc.T
    with (sc.at(rz(off[3]) @ rx(off[4]), off[:3]) if off else b.headf()):
        up = min(1.3, max(-0.25, -p["bounce"] * 0.3))     # 落ちるときは、ぼうしがふわっと浮く。下げすぎると髪がつきぬける
        with sc.at(ry(0.14) @ rx(0.10), (0.5, -0.6, 4.6 + up) if not off else (0, 0, 0)):
            sc.group(line=1.0, tone=0, k=0.6)
            sc.ell((0, -0.6, 1.8), (9.2, 8.8, 2.9), "cap")
            sc.group(line=0.8, tone=0)
            sc.ell((0, 6.4, -0.2), (5.4, 3.6, 1.0), "cap")
            sc.group(line=0.8, tone=1)
            sc.ell((0, -0.6, 4.6), (1.1, 1.1, 0.8), "cap")
    if off:
        sc.M, sc.T = keep, keepT
    items(b, g, lamp=(-6.4, -6.0, 2.0))
    return sc

# ---------------------------------------------------------------- 案C 村のポンチョの子
def hero_c(p, g):
    b = Body(p, leg=9.0, torso=8.2, w=4.3)
    sc = b.sc
    sc.mat("hair", "#4a4a6e", k=1.15, hair=True)
    sc.mat("poncho", "#cf6f45")
    sc.mat("band", "#f2dfae")
    sc.mat("band2", "#3f7f86")
    sc.mat("shirt", "#e8dcc6")
    sc.mat("pants", "#4f6a78", bias=0.25)
    sc.mat("wrap", "#e0cfa8", bias=0.15)
    sc.mat("boots", "#8a5d3c", bias=0.2)
    sc.mat("straw", "#e6bf62")
    sc.mat("straw2", "#b07f3a")
    b.legs("pants", "boots", r=2.15, cuff="wrap")
    b.trunk("shirt")
    for sd in (1, -1):
        b.arm(sd, "shirt", r=1.7)
    # ポンチョ：ひざの上までの三角。すその2本の帯
    sc.group(line=1.2, tone=0, k=0.0)
    top = b.neck + v3(0, 0, 0.4)
    bot = v3(p["x"] * 0.5 + p["swayx"] * 0.9, p["y"] * 0.6 - 0.2 + p["sway"] * 0.6, 8.2 + p["z"] * 0.6 - p["bounce"])
    sc.bell(bot, top, 8.8 + p["flare"], 3.0, "poncho", bulge=1.9, flat=0.86, folds=4, depth=0.10, phase=math.pi, rag=1.8)
    sc.bell(bot - v3(0, 0, 0.5), bot + v3(0, 0, 1.6), 14, 14, "band", op=2)
    sc.bell(bot + v3(0, 0, 3.4), bot + v3(0, 0, 5.0), 14, 14, "band", op=2)
    # 麦わら帽を背中に
    with sc.at(b.R @ rx(1.12), b.neck + b.R @ v3(p["swayx"] * 0.3, -6.4 + p["sway"] * 0.15, -1.6 - p["bounce"] * 0.4)):
        sc.group(line=1.0, tone=0, k=0.8)
        sc.ell((0, 0, 0), (8.0, 8.0, 0.9), "straw")
        sc.ell((0, 0, 1.6), (4.2, 4.2, 3.0), "straw")
        sc.ell((0, 0, 1.0), (4.9, 4.9, 0.9), "straw2", op=2)
    scarf(b, "band2", tail=0, r=1.7, ring=4.0, dz=-0.2)
    b.head(iris="#5a78a8", mouth="dot")
    hair_mop_c(b, "hair")
    items(b, g, lamp=(-7.6, 1.0, -2.2))
    return sc

def hair_mop_c(b, mat):
    """まっすぐで重めの髪。後ろを短く結ぶ。"""
    sc, p = b.sc, b.p
    bo, sw = -p["bounce"], p["swayx"] * 0.25
    with b.headf():
        cap(b, mat, grow=(0.7, 0.5, 0.6), fr=(0, 3.2, 1.0))
        lock(sc, (2.6, 2.4, 6.2), (-6.4 + sw, 4.4, 0.4 + bo), 2.9, mat, (-1.0, 3.0, 1.2), **F)
        lock(sc, (1.6, 3.0, 6.0), (-1.6 + sw, 7.8, 0.6 + bo), 2.5, mat, (0, 1.6, 0.8), **F)
        lock(sc, (3.2, 2.0, 6.0), (6.8 + sw, 3.6, 0.2 + bo), 2.5, mat, (0.8, 1.8, 0.6), **F)
        for sd in (1, -1):
            lock(sc, (sd * 6.0, -0.6, 2.4), (sd * 7.6 + sw, 0.8, -5.2 + bo), 2.1, mat, (sd * 0.6, 0, 0), r1=0.6, **F)
        for x in (-3.0, 3.0, 0):
            lock(sc, (x, -4.4, 1.6), (x * 1.0, -7.2, -3.6), 2.9, mat, (0, -0.8, 0), **F)
    hair_tail(b, mat, "band", long=5.0, high=-1.0)

HEROES = {"hero_a": "伯父の外とうの旅人", "hero_b": "火の番の子", "hero_c": "村のポンチョの子"}
