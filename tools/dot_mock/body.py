"""人の骨組みと、髪・服の部品（モック）。姿は数だけで決まるので、どの人にも同じ動きがつく。"""
import math
import numpy as np
from dotkit import Scene, rx, ry, rz, v3, I3, px, hex2rgb, mix, ramp

# 姿の数。手は肩から、足は地面から。x は外が正、y は前、z は上
REST = dict(x=0.0, y=0.0, z=0.0, sink=0.0, lean=0.0, side=0.0, twist=0.0, hip=0.0,
            hx=0.0, hy=0.0, hz=0.0, nod=0.0, look=0.0, tilt=0.0,
            rh=(1.2, 1.2, -7.2), lh=(1.2, 1.2, -7.2), rf=(0, 0, 0), lf=(0, 0, 0),
            sway=0.0, swayx=0.0, bounce=0.0, blink=0, mouth="", turn=0.0, flare=0.0, up=0.0, over=0.0,
            pitch=0.0,            # 体ごと前へ倒れる（足もとを中心に）
            rw=None, lw=None)     # 手の場所を、首からの距離でじかに決める（弓を引くときなど。体のひねりに左右されない）

def pose(**kw):
    p = dict(REST)
    p.update(kw)
    return p

def lerp(a, b, t):
    out = {}
    for k in a:
        u, w = a[k], b.get(k, a[k])
        if isinstance(u, tuple):
            out[k] = tuple(u[i] + (w[i] - u[i]) * t for i in range(3))
        elif isinstance(u, str) or k == "blink" or u is None or w is None:
            out[k] = u if t < 0.5 else w
        else:
            out[k] = u + (w - u) * t
    return out

class Body:
    """o：leg 足の長さ・torso 胴・w 肩はば・head 頭の半径・s 全体の大きさ・skin 肌"""
    def __init__(self, p, **o):
        self.p, self.o = p, o
        self.sc = Scene()
        s = self.s = o.get("s", 1.0)
        self.leg = o.get("leg", 8.0) * s
        self.torso = o.get("torso", 8.4) * s
        self.w = o.get("w", 4.6) * s
        self.hr = np.array(o.get("head", (7.3, 6.9, 6.9))) * o.get("hs", 1.0)
        sc = self.sc
        sc.mat("skin", o.get("skin", "#f4c79c"))
        sc.mat("face", o.get("skin", "#f4c79c"), face=True)
        lean, side = p["lean"] + o.get("hunch", 0.0), p["side"]
        self.root = rz(p["turn"]) @ rx(-p["pitch"])
        self.hipc = v3(p["x"], p["y"], self.leg - p["sink"] * s + p["z"])
        self.hipR = rz(p["hip"])
        self.R = rx(-lean) @ ry(side) @ rz(p["twist"])
        self.chestT = self.hipc + v3(0, 0, 0.5 * s)
        self.neck = self.chestT + self.R @ v3(0, 0, self.torso)
        self.HR = rx(-lean * 0.12 - p["nod"]) @ ry(side * 0.4 + p["tilt"]) @ rz(p["twist"] * 0.35 + p["look"])
        self.headc = self.neck + v3(p["hx"], p["hy"] + 0.5, p["hz"]) + self.HR @ v3(0, 0.2, self.hr[2] * 0.80)
        self.sh = {}
        self.hand = {}
        for sd, key, w in ((1, "rh", p["rw"]), (-1, "lh", p["lw"])):
            h = p[key]
            a = self.chestT + self.R @ v3(sd * self.w, 0, self.torso - 1.6 * s)
            self.sh[sd] = a
            self.hand[sd] = a + self.R @ v3(sd * h[0] * s, h[1] * s, h[2] * s)
            if p["over"] > 0:   # 頭の上にかかげる
                self.hand[sd] = self.headc + v3(sd * 4.4, 0.4, 9.6) * v3(1, 1, p["over"])
            if w is not None:
                self.hand[sd] = self.neck + v3(*w)
        sc.T = v3(0, 0, p["up"])
        sc.M = self.root

    def chest(self):
        return self.sc.at(self.R, self.chestT)

    def headf(self):
        return self.sc.at(self.HR, self.headc)

    def legs(self, pants, boots, r=2.3, cuff=None, bare=False, gap=2.5):
        sc, s, p = self.sc, self.s, self.p
        for sd, key in ((1, "rf"), (-1, "lf")):
            f = p[key]
            foot = v3(p["x"] * 0 + sd * gap * s + f[0], f[1] * s, f[2] * s + 1.5 * s)
            hip = self.hipc + self.hipR @ v3(sd * gap * 0.9 * s, 0, 0.2)
            L = self.leg * 0.98
            mid = (hip + foot) / 2
            d = np.linalg.norm(foot - hip)
            bend = math.sqrt(max(0.0, (L * 0.5) ** 2 - (min(d, L) * 0.5) ** 2)) * 0.9
            knee = mid + v3(sd * 0.3, bend + max(0, f[2]) * 0.25, bend * 0.2)
            sc.group(line=1.2, tone=0, k=0.8)
            sc.limb(hip, knee, r * s, r * 0.92 * s, pants)
            sc.limb(knee, foot + v3(0, -0.2, 1.8 * s), r * 0.92 * s, r * 0.82 * s, pants if not bare else "skin")
            pitch = f[2] * 0.10 if f[1] < 0 else -min(0.25, f[1] * 0.03)
            sc.group(line=0.8, tone=0, k=0.8)
            with sc.at(rx(-pitch), foot):
                sc.limb((0, -0.3 * s, 2.0 * s), (0, -0.1 * s, 0.2 * s), r * 1.02 * s, r * 1.0 * s, boots)
                sc.ell((0, 1.3 * s, -0.15 * s), (r * 1.02 * s, r * 1.55 * s, r * 0.72 * s), boots)
                if cuff:
                    sc.group(line=0.8, tone=1)
                    sc.ell((0, -0.2 * s, 2.7 * s), (r * 1.22 * s, r * 1.22 * s, 1.0 * s), cuff)

    def trunk(self, cloth, belly=1.0, depth=0.80, k=1.5):
        sc, s, w, t = self.sc, self.s, self.w, self.torso
        sc.group(line=1.4, tone=0, k=k)
        with self.chest():
            sc.ell((0, 0, t * 0.22), (w * 0.98 * belly, w * depth * belly, t * 0.42), cloth)
            sc.ell((0, 0, t * 0.68), (w * 0.98, w * depth * 0.96, t * 0.36), cloth)

    def arm(self, sd, sleeve, glove="skin", r=1.9, cuff=None, upto=1.0, hand_r=1.9, flare=0.0):
        """腕。upto は袖の長さ（1 で手首まで）、flare は袖口の広がり"""
        sc, s = self.sc, self.s
        a, b = self.sh[sd], self.hand[sd]
        L = 8.4 * s
        d = np.linalg.norm(b - a)
        bend = math.sqrt(max(0.0, (L * 0.5) ** 2 - (min(d, L) * 0.5) ** 2)) * 0.9
        axis = self.R @ v3(sd * 0.75, -0.65, -0.1)
        mid = (a + b) / 2 + axis * bend
        self.elbow = mid
        sc.group(line=1.0, tone=0, k=0.7)
        sc.limb(a, mid, r * 1.12 * s, r * s, sleeve)
        e = mid + (b - mid) * (upto * 0.82)
        if upto < 1.0:
            sc.limb(mid, b, r * 0.8 * s, r * 0.78 * s, glove)
        sc.limb(mid, e, r * s, r * (1.0 + flare) * s, sleeve)
        sc.group(line=0.8, tone=1 if glove == "skin" else 0)
        if cuff:
            u = (b - mid) / max(1e-6, np.linalg.norm(b - mid))
            sc.limb(e - u * 0.5, e + u * 0.4, r * (1.12 + flare) * s, r * (1.12 + flare) * s, cuff)
        sc.group(line=0.8, tone=0)
        sc.ell(b, hand_r * s, glove)

    def head(self, eye="#2a2036", iris=None, brow=None, ears=True, eye_z=-1.9, eye_x=3.3, tall=3, old=False, mouth=None, blush=None, female=False):
        sc, r = self.sc, self.hr
        sc.group(line=1.0, tone=0, k=1.2)
        with self.headf():
            sc.ell((0, 0, 0), r, "face")
            sc.ell((0, r[1] * 0.10, -r[2] * 0.38), (r[0] * 0.88, r[1] * 0.88, r[2] * 0.62), "face")
            if ears:
                for sd in (1, -1):
                    sc.group(line=0.8, tone=1)
                    sc.ell((sd * r[0] * 0.98, -0.6, -1.6), (1.3, 1.7, 2.0), "skin")
            face(self, eye, iris, brow, eye_z, eye_x, tall, old, mouth, blush, female)

def face(b, eye, iris, brow, eye_z, eye_x, tall, old, mouth, blush, female):
    """目・まゆ・口。向きごとに、点の数を決めて置く（回しても目がくずれない）。"""
    sc, r = b.sc, b.hr
    fwd = b.root @ b.HR @ v3(0, 1, 0)
    rgt = b.root @ b.HR @ v3(1, 0, 0)
    c = sc.pt((0, 0, 0))
    blink = b.p["blink"]
    def fn(s, X, Y, D, face_, lim):
        ca, sa = math.cos(s.yaw), math.sin(s.yaw)
        fs, fd = fwd[0] * -ca + fwd[1] * sa, fwd[0] * sa + fwd[1] * ca   # 顔の向き（画面の右・手前）
        a = math.atan2(fs, fd)  # 0 で正面、正で画面の右を向く
        ab = abs(a)
        if ab > math.radians(118) or blink == 3:
            return
        from dotkit import project
        up = b.root @ b.HR @ v3(0, 0, 1)
        def at(ex, ez):
            t = math.asin(max(-1, min(1, ex / r[0])))
            q = c + rgt * (r[0] * math.sin(t)) + fwd * (r[1] * math.cos(t) * math.sqrt(max(0.05, 1 - (ez / r[2]) ** 2))) + up * ez
            return project(q, s.yaw, s.cx, s.cy)
        eyes = []
        for sd in (1, -1):
            n = fwd * math.cos(math.asin(eye_x / r[0])) + rgt * sd * (eye_x / r[0])
            nf = n[0] * sa + n[1] * ca
            if nf < 0.12:
                continue
            x, y, d = at(sd * eye_x, eye_z)
            eyes.append((x, y, d, nf))
        eyes.sort()
        yy = None
        for i, (x, y, d, nf) in enumerate(eyes):
            wide = 2 if nf > 0.42 else 1
            x0 = int(math.floor(x - wide / 2 + 0.5))
            # 顔のふちからはみ出さない（ふちに肌を1点のこす）
            fm = (sc.names["face"], sc.names["skin"])
            row = int(math.floor(y))
            if len(eyes) == 2 and 0 <= row < s.mat.shape[0]:
                far = (i == 0) == (a < 0) if ab > 0.2 else False
                if far:
                    st = 1 if a < 0 else -1
                    for _ in range(3):
                        e = x0 - 1 if a < 0 else x0 + wide
                        if 0 <= e < s.mat.shape[1] and s.mat[row, e] in fm:
                            break
                        x0 += st
            if yy is None:
                yy = int(math.floor(y))
            y0 = yy
            if abs(b.p["tilt"] + b.p["side"]) > 0.12:
                y0 = int(math.floor(y))
            ok = False
            if blink == 1 or old:     # とじた目・細い目
                for k in range(wide):
                    ok |= px(s, x0 + k, y0, eye, d, 4.5)
                if old and wide == 2:
                    px(s, x0 + (-1 if x0 < s.cx else 2), y0 - 1 + 1, eye, d, 4.5)
            elif blink == 2:          # 痛い目 ><
                inn = 1 if (len(eyes) == 2 and i == 0) or (len(eyes) == 1 and a > 0) else -1
                for dx, dy in ((0, -1), (inn, 0), (0, 1)):
                    px(s, x0 + (0 if inn > 0 else 1) + dx, y0 + dy, eye, d, 4.5)
            else:
                for k in range(wide):
                    for j in range(tall):
                        px(s, x0 + k, y0 - tall // 2 + j, eye, d, 4.5)
                if iris:
                    for k in range(wide):
                        px(s, x0 + k, y0 - tall // 2 + tall - 1, iris, d, 4.5)
                if tall >= 3 and wide == 2:
                    px(s, x0, y0 - tall // 2, "#ffffff", d, 4.5)
            if brow:
                for k in range(wide + (1 if wide == 2 else 0)):
                    off = -1 if (x0 + 1 < s.cx) == (len(eyes) == 2) and wide == 2 else 0
                    px(s, x0 + k + off, y0 - tall // 2 - 2, brow, d, 2.6)
        if blush and len(eyes) == 2 and ab < 1.0:
            for i, (x, y, d, nf) in enumerate(eyes):
                if nf > 0.45:
                    x0 = int(math.floor(x + 0.5)) + (-2 if i == 0 else 1)
                    px(s, x0, yy + 2, blush, d, 2.6)
        mo = b.p["mouth"] or mouth
        if mo and ab < 1.2 and eyes:
            x, y, d = at(0, eye_z - 3.4)
            x0 = int(math.floor(x + 0.5 * (1 if a >= 0 else -1)))
            skin = sc.mats[sc.names["skin"]]["ramp"]
            if mo == "smile":
                px(s, x0, yy + 3, skin[0], d, 3); px(s, x0 - 1, yy + 3, skin[0], d, 3)
            elif mo == "open":
                for dx in (-1, 0):
                    px(s, x0 + dx, yy + 3, "#7a2b35", d, 3); px(s, x0 + dx, yy + 4, "#c8545a", d, 3)
            elif mo == "dot":
                px(s, x0, yy + 3, skin[1], d, 3)
    sc.stamps.append((fn, c, None, 2.5))
