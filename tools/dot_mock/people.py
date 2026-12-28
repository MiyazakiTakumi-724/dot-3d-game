"""町の人（モック）。同じ骨組みで、髪型・体つき・服・しぐさで見分ける。"""
import math
import numpy as np
from dotkit import *
from body import *
from parts import *
import anim

def mina(p, g):
    b = Body(p, leg=8.4, torso=7.8, w=4.0)
    sc = b.sc
    sc.mat("hair", "#96562f", k=1.15, hair=True)
    sc.mat("dress", "#e2784a"); sc.mat("apron", "#fbf0d4"); sc.mat("white", "#f8efdc"); sc.mat("tie", "#4f9a8c"); sc.mat("boots", "#7a4a34", bias=0.2)
    b.legs("white", "boots", r=1.9)
    b.trunk("dress")
    skirt(b, "dress", z=3.6, r0=7.2, r1=4.0, folds=7, depth=0.10, hem="white")
    apron(b, "apron", w=3.8)
    for sd in (1, -1):
        b.arm(sd, "white", r=1.65, upto=0.5, flare=0.25)
    b.head(iris="#a05a2c", mouth="smile", blush="#f0a088")
    hair_part(b, "hair", side=1, length=-4.8)
    hair_tail(b, "hair", "tie", long=8.0, high=3.6)
    return sc

def sena(p, g):
    b = Body(p, leg=9.4, torso=8.8, w=4.5, skin="#e8b78c")
    sc = b.sc
    sc.mat("hair", "#8a3f33", k=1.1, hair=True)
    sc.mat("tunic", "#d6bd86"); sc.mat("vest", "#8a5a3e"); sc.mat("cape", "#2f6f73"); sc.mat("pants", "#6a5040", bias=0.25); sc.mat("boots", "#54402f", bias=0.2); sc.mat("belt", "#c0904a"); sc.mat("wood", "#a8713c")
    b.legs("pants", "boots", r=2.2, cuff="boots")
    b.trunk("tunic")
    sc.ell(b.chestT + b.R @ v3(3.6, 1, 5), (2.2, 6, 5), "vest", op=2)
    sc.ell(b.chestT + b.R @ v3(-3.6, 1, 5), (2.2, 6, 5), "vest", op=2)
    skirt(b, "tunic", z=7.2, r0=5.6, r1=4.4, folds=5, depth=0.06, top=3.0, bulge=0.1)
    belt(b, "belt")
    for sd in (1, -1):
        b.arm(sd, "tunic", r=1.8, cuff="vest", upto=0.8)
    # 短いマントと、背中の弓
    sc.group(line=1.0, tone=0, k=0.0)
    bot = v3(p["swayx"] * 0.8, -2.0 + p["sway"] * 0.8 + p["y"] * 0.7, 9.6 - p["bounce"])
    sc.bell(bot, b.neck + v3(0, -0.4, 0), 6.8 + p["flare"], 4.0, "cape", bulge=1.0, flat=0.85, folds=6, depth=0.12, gap=1.5, thick=1.4, rag=1.0)
    q = b.chestT + b.R @ v3(0, -7.2, 5)
    sc.group(line=0.9, tone=0, k=0.5)
    pts = [q + b.R @ v3(t * 8.5, -0.2 - 2.2 * (1 - t * t), t * 8.5) for t in (-1, -0.6, -0.2, 0.2, 0.6, 1)]
    sc.curve(pts, [0.6, 1.0, 1.15, 1.15, 1.0, 0.6], "wood")
    scarf(b, "cape", r=1.7, ring=3.9, dz=-0.4)
    b.head(iris="#4f9a5a", mouth="dot", eye="#2a1c28")
    hair_part(b, "hair", side=-1, length=-5.6, tips=0.4)
    hair_tail(b, "hair", "belt", long=9.0, high=0.6)
    return sc

def hana(p, g):
    b = Body(p, leg=6.2, torso=6.0, w=3.3, s=0.88, hs=0.98)
    sc = b.sc
    sc.mat("hair", "#e0a94c", k=1.1, hair=True)
    sc.mat("dress", "#d9607a"); sc.mat("white", "#fbf1e0"); sc.mat("tie", "#f4f0ff"); sc.mat("boots", "#8a5a3c", bias=0.2)
    b.legs("skin", "boots", r=1.8, gap=2.2)
    b.trunk("dress")
    skirt(b, "dress", z=3.4, r0=6.0, r1=3.2, folds=6, depth=0.10, hem="white", top=1.8)
    for sd in (1, -1):
        b.arm(sd, "white", r=1.6, upto=0.45, flare=0.2, hand_r=1.6)
    b.head(iris="#5a8ac0", mouth="open" if p["mouth"] == "open" else "smile", blush="#f09a90", eye_z=-2.2)
    with b.headf():
        cap(b, "hair", fr=(0, 3.2, 1.0))
        bo = -p["bounce"]; sw = p["swayx"] * 0.25
        for x, y, z in ((-6.2, 4.0, 0.0), (-3.2, 7.0, 0.8), (0.2, 7.8, 1.0), (3.4, 7.0, 0.8), (6.4, 4.0, 0.0)):
            lock(sc, (x * 0.4, 2.8, 6.0), (x + sw, y, z + bo * 0.5), 2.2, "hair", (0, 1.5, 0.8), r1=0.8, **F)
        b_(b, "hair", -3.8, bo * 0.6, sw)
    braids(b, "hair", "dress")
    return sc

def miro(p, g):
    b = Body(p, leg=8.6, torso=8.8, w=4.9, skin="#e0a878")
    sc = b.sc
    sc.mat("hair", "#5b4a44", k=1.2, hair=True)
    sc.mat("shirt", "#dcd2ba"); sc.mat("apron", "#8a5a3c"); sc.mat("band", "#c8503c"); sc.mat("pants", "#4f5670", bias=0.25); sc.mat("boots", "#5e4638", bias=0.2); sc.mat("steel", "#9aa6b8"); sc.mat("wood", "#a8713c")
    b.legs("pants", "boots", r=2.4)
    b.trunk("shirt")
    skirt(b, "apron", z=5.0, r0=5.8, r1=4.7, folds=3, depth=0.04, top=3.6, bulge=0.3)
    sc.ell(b.chestT + b.R @ v3(0, 4.6, 4.8), (3.2, 3.0, 4.2), "apron", op=0)
    for sd in (1, -1):
        b.arm(sd, "shirt", r=2.05, upto=0.4, hand_r=2.1)
    hammer(b, g.get("hammer", (0.3, 0.8, 0.3)))
    b.head(iris="#6a4a34", mouth="dot", brow="#3a2c2c")
    hair_crop(b, "hair", up=1.6)
    with b.headf():   # 手ぬぐい
        sc.group(line=0.7, tone=1)
        sc.bell((0, -0.8, 2.6), (0, -0.8, 5.0), 8.3, 7.4, "band", flat=0.96)
    return sc

def hammer(b, d):
    sc = b.sc
    d = v3(*d); d /= np.linalg.norm(d)
    h = b.hand[1]
    sc.group(line=0.8, tone=0)
    sc.limb(h - d * 2.0, h + d * 7.0, 0.8, 0.8, "wood")
    sd = np.cross(d, v3(0.2, 0.1, 1)); sd /= np.linalg.norm(sd)
    R = np.stack([sd, d, np.cross(sd, d)], 1)
    sc.group(line=0.8, tone=0)
    sc.box(h + d * 8.0, (1.9, 2.0, 3.6), "steel", R=R, r=0.5)

def granny(p, g):
    b = Body(p, leg=6.2, torso=7.4, w=4.1, hunch=0.42, skin="#eec09a", hs=0.96)
    sc = b.sc
    sc.mat("hair", "#d9d5de", k=0.9, hair=True)
    sc.mat("dress", "#8a5f86"); sc.mat("apron", "#efe5d2"); sc.mat("shawl", "#b94a50"); sc.mat("boots", "#5e4638", bias=0.2); sc.mat("wood", "#96653f"); sc.mat("dot", "#f4d8a0")
    b.legs("dress", "boots", r=1.9)
    b.trunk("dress", belly=1.05)
    skirt(b, "dress", z=2.0, r0=7.0, r1=4.6, folds=7, depth=0.07, top=2.4)
    apron(b, "apron", w=3.6)
    for sd in (1, -1):
        b.arm(sd, "dress", r=1.75)
    h = b.hand[1]
    sc.group(line=0.8, tone=0)
    sc.limb(h + v3(0, 0.2, 1.6), v3(h[0] + 0.4, h[1] + 1.0, 0.6), 0.8, 0.7, "wood")
    sc.ell(h + v3(0, 0.6, 1.8), (1.2, 1.9, 1.1), "wood")
    # 肩かけ
    sc.group(line=1.0, tone=0)
    n = b.neck
    sc.bell(n + b.R @ v3(0, -0.6, -6.2), n + b.R @ v3(0, 0.2, 0.4), 6.8, 3.2, "shawl", bulge=0.8, flat=0.86, folds=10, depth=0.06, rag=1.4)
    b.head(eye="#4a3040", old=True, mouth="smile", blush="#e8a08a", eye_z=-1.6)
    with b.headf():
        cap(b, "hair", grow=(0.5, 0.5, 0.4), fr=(0, 3.0, 2.0))
        lock(sc, (0, 3.6, 5.4), (-6.2, 4.2, 0.2), 2.4, "hair", (-1.0, 2.0, 1.0), **F)
        lock(sc, (0, 3.6, 5.4), (6.2, 4.2, 0.2), 2.4, "hair", (1.0, 2.0, 1.0), **F)
        # おだんご
        sc.group(line=1.0, tone=0)
        sc.ell((0, -4.6, 7.4), (3.5, 3.4, 3.0), "hair")
        sc.group(line=0.7, tone=1)
        sc.ell((0, -4.0, 5.4), (3.2, 3.2, 1.0), "shawl")
    return sc

def bald(p, g):
    """町長バルド：はげ頭に白い横の髪と、長いひげ。"""
    b = Body(p, leg=7.4, torso=9.0, w=4.7, skin="#e9b48c")
    sc = b.sc
    sc.mat("hair", "#ece7ea", k=0.85, hair=True)
    sc.mat("robe", "#6a5a9c"); sc.mat("trim", "#e6bd5a"); sc.mat("boots", "#5e4638", bias=0.2); sc.mat("inner", "#d8c8a4"); sc.mat("wood", "#96653f"); sc.mat("gem", "#7fd0c8", glow=True)
    b.legs("robe", "boots", r=2.0)
    b.trunk("robe", belly=1.12)
    skirt(b, "robe", z=1.8, r0=7.0, r1=5.2, folds=7, depth=0.06, hem="trim", top=2.6)
    sc.ell(b.hipc + v3(0, 6.4, -1.0), (1.8, 4.0, 9.0), "inner", op=2)
    belt(b, "trim", z=0.4, h=1.4, r=5.4)
    for sd in (1, -1):
        b.arm(sd, "robe", r=2.0, flare=0.35, cuff="trim")
    h = b.hand[1]
    sc.group(line=0.8, tone=0)
    sc.limb(h + v3(0, 0.2, 7.0), v3(h[0] + 0.4, h[1] + 0.8, 0.6), 0.9, 0.8, "wood")
    sc.group(line=0.8, tone=0)
    sc.ell(h + v3(0, 0.2, 8.2), 1.8, "gem")
    b.head(eye="#3a2a3a", mouth="", brow="#d8d0da", eye_z=-1.4)
    with b.headf():
        for sd in (1, -1):
            sc.group(line=0.8, tone=0, k=0.8)
            sc.ell((sd * 6.4, -2.0, -0.6), (2.3, 4.0, 3.0), "hair")
            lock(sc, (sd * 6.6, -0.6, 0.4), (sd * 8.6 + p["swayx"] * 0.2, 0.0, -3.6 - p["bounce"] * 0.4), 1.9, "hair", (sd * 0.6, 0, 0), **F)
        sc.group(line=0.8, tone=0, k=0.8)
        sc.ell((0, -4.8, -1.4), (5.6, 2.9, 3.4), "hair")
    beard(b, "hair", long=4.0)
    return sc

def lina(p, g):
    b = Body(p, leg=9.4, torso=8.2, w=4.1)
    sc = b.sc
    sc.mat("hair", "#d58f3c", k=1.1, hair=True)
    sc.mat("dress", "#f1e8f2"); sc.mat("over", "#a65f86"); sc.mat("gold", "#efb94e"); sc.mat("boots", "#8a5a48", bias=0.2); sc.mat("light", "#fff0a0", glow=True)
    b.legs("dress", "boots", r=1.8)
    b.trunk("over", belly=0.94)
    skirt(b, "over", z=2.4, r0=7.4, r1=3.9, folds=8, depth=0.10, hem="gold", bulge=0.4)
    apron(b, "dress", w=3.0)
    belt(b, "gold", z=0.8, h=1.2, r=4.4)
    for sd in (1, -1):
        b.arm(sd, "dress", r=1.7, flare=0.3)
    sc.mat("shawl", "#cf7a94")
    scarf(b, "shawl", r=1.5, ring=3.6, dz=-0.6)
    b.head(iris="#4f8f62", mouth="smile", blush="#f0a894")
    sw, bo = p["swayx"] * 0.25, -p["bounce"]
    # 腰までの長い髪（ゆるい波）
    q = b.headc
    for x in (-1, 0, 1):
        sc.group(line=1.0, tone=1, k=0.8)
        sc.curve([q + b.HR @ v3(x * 4.0, -4.0, 1.0), q + b.HR @ v3(x * 5.2, -5.6, -5.0), q + v3(x * 4.2 + sw * 2, -6.0 + p["sway"] * 0.4, -10.5 + bo), q + v3(x * 3.2 + sw * 4, -6.6 + p["sway"] * 0.8, -15.0 - (1.2 if x == 0 else 0) + bo * 1.4)], [3.4, 3.6, 3.0, 0.8], "hair", k=0.8)
    hair_part(b, "hair", side=1, length=-6.0, tips=0.2)
    return sc

def dan(p, g):
    b = Body(p, leg=8.8, torso=9.6, w=5.4, skin="#dfa478")
    sc = b.sc
    sc.mat("hair", "#654433", k=1.15, hair=True)
    sc.mat("shirt", "#c2683f"); sc.mat("vest", "#6d5240"); sc.mat("pants", "#5c6076", bias=0.25); sc.mat("boots", "#54402f", bias=0.2); sc.mat("belt", "#3f302a"); sc.mat("gold", "#efb94e")
    b.legs("pants", "boots", r=2.6, gap=2.8)
    b.trunk("shirt", belly=1.02)
    for sd in (1, -1):
        sc.ell(b.chestT + b.R @ v3(sd * 5.0, 0.6, 5), (3.0, 7, 7), "vest", op=2)
    sc.ell(b.chestT + b.R @ v3(0, -5.0, 5), (7, 4, 8), "vest", op=2)
    skirt(b, "vest", z=6.8, r0=5.9, r1=5.2, folds=4, depth=0.04, top=2.6, bulge=0.1)
    belt(b, "belt", z=0.2, h=1.8, r=5.0, buckle="gold")
    for sd in (1, -1):
        b.arm(sd, "shirt", r=2.3, upto=0.55, hand_r=2.2, flare=0.1)
    b.head(iris="#6a4a34", mouth="", brow="#4a2e24")
    hair_back(b, "hair")
    beard(b, "hair", long=0.0)
    return sc

PEOPLE = {"mina": "ミナ", "sena": "セナ", "hana": "ハナ", "miro": "ミロ", "granny": "おばあさん", "bald": "町長バルド", "lina": "母リナ", "dan": "父ダン"}
