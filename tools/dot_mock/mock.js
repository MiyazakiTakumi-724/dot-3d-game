'use strict';
{
const $ = id => document.getElementById(id), TAU = Math.PI * 2, W = 640, H = 360, N = 16, A = 32;
const HERO = 'hero_b';
// 動き：名前・キー・ひとこと
const ACTS = [['slash', '剣', 'J', '引いて、1コマで振り、止める'], ['shoot', '弓', 'U', '背中で引いて、はなした瞬間だけ速い'], ['cast', '杖', 'I', '体を小さくして火をため、つき出す'], ['drop', '鉄球', 'K', '頭の上から、体ごと落とす'],
  ['drink', '薬', 'O', '上を向いて飲み、ほっと息をつく'], ['dodge', 'よける', 'Space', '低くすべり、えり巻きがおくれる'], ['crouch', 'しゃがむ', 'C', 'ひざをかかえて、小さくなる'], ['leap', '飛び降り', 'L', '服がふくらみ、深くしずむ'],
  ['hurt', 'やられ', 'H', 'のけぞって、ふみとどまる'], ['die', '倒れる', 'G', 'ひざをつき、前へくずれる']];
const SWORD = [['slash', '1回目：横に振る', '引いて、1コマで振り、止める'], ['slash2', '2回目：切りかえす', '左の低い所から、体を起こして右の上へ'], ['slash3', '3回目：とどめ', 'とび上がって、両手で振りおろす']];
const PEOPLE = [['mina', 'ミナ', '手をふる'], ['sena', 'セナ', '見はりをする'], ['hana', 'ハナ', 'とびはねる'], ['miro', 'ミロ', '金づちをふるう'],
  ['granny', 'おばあさん', 'つえにもたれる'], ['bald', '町長バルド', 'ひげをなでる'], ['lina', 'リナ', '胸に手をそえる'], ['dan', 'ダン', 'こしに手をあてる']];
// 敵とぬし。r 影の大きさ・v 速さ・reach 間合い・body 体の太さ・keep これより近いと下がる・shot 飛ばす物
const FOES = {
  slime: {n: 'スライム', d: 'つぶれて、のびて、はねる', r: 13, v: 1.3, reach: 0}, goblin: {n: 'ゴブリン', d: 'こん棒で体ごとたたく', r: 9, v: 2, reach: 1.15}, wolf: {n: '狼', d: 'ふせてから、とびつく', r: 12, v: 4.2, reach: 2.3},
  archer: {n: '射手', d: '大きなずきん。引いたまま、ねらう', r: 9, v: 1.7, reach: 5, keep: 2.4, shot: 'arrow'}, shield: {n: '盾持ち', d: '盾のかげから、つき飛ばす', r: 12, v: 1.4, reach: 1.2}, spear: {n: '槍兵', d: '広いかぶと。長い槍でふみこむ', r: 9, v: 2, reach: 1.9},
  lobber: {n: '投石兵', d: '岩を頭の上にかついで投げる', r: 12, v: 1.2, reach: 4.6, keep: 2.2, shot: 'rock'}, mage: {n: '魔術師', d: '帽子とひげ。青い火をうつ', r: 10, v: 1.5, reach: 4.8, keep: 2.6, shot: 'orb'}, shadow: {n: '影', d: 'のび上がって、つめでなぐ', r: 11, v: 2.4, reach: 1.4},
  ghost: {n: '亡霊', d: 'かくれてから、口をあけて驚かす', r: 10, v: 1.6, reach: 1.4}, bomber: {n: '火の玉', d: 'ふくらんで、はじける', r: 11, v: 2.4, reach: 1, boom: 1}, bat: {n: 'コウモリ', d: '高く上がって、急降下', r: 9, v: 2.8, reach: 1.5},
  wasp: {n: '蜂', d: '針を前へまげて、つきさす', r: 8, v: 2.8, reach: 1.4}, boar: {n: 'イノシシ', d: '地面をけってから、走りぬける', r: 16, v: 2.2, reach: 2.6}, goat: {n: '岩ヤギ', d: '立ち上がって、角をぶつける', r: 12, v: 2.2, reach: 1.3},
  beetle: {n: '甲虫', d: '角ですくい上げる', r: 18, v: 1.5, reach: 1.4}, mimic: {n: '擬態箱', d: '宝箱のふりをして、かみつく', r: 15, v: 2, reach: 1.4}, gazer: {n: '石まなこ', d: 'まぶたを開いて、両手でたたく', r: 17, v: .9, reach: 1.4}, dark_knight: {n: '黒騎士', d: '体ごとひねって、横になぐ', r: 12, v: 1.4, reach: 1.7, hp: 4}};
const LORDS = {
  mute: {n: 'ムート', d: '山岳のぬし。背中に草が生え、切れたくさりを引きずる', r: 31, v: .9, reach: 2.1, body: 1.0}, snake: {n: 'シルヴァ', d: '草原のぬし。葉のたてがみの大蛇', r: 27, v: 1.4, reach: 2.6, body: .85}, igna: {n: 'イグナ', d: '溶岩のぬし。冷えた岩をかぶった、生きた溶岩', r: 30, v: .7, reach: 1.9, body: .95},
  roland: {n: 'ローラン', d: '廃城のぬし。大剣を肩にかつぐ城主', r: 13, v: 1.3, reach: 2.3, body: .5}, dorgan: {n: 'ドルガン', d: '岩窟のぬし。丸まって転がる', r: 31, v: .9, reach: 2.9, body: 1.0}, varga: {n: 'ヴァルガ', d: '溶岩洞のぬし。しっぽと口に炎', r: 21, v: 1.5, reach: 2.8, body: .8},
  melissa: {n: 'メリッサ', d: '女王蜂。冠と白いえり巻き', r: 14, v: 1.8, reach: 1.6, body: .6}, midas: {n: 'ミダス', d: '宝箱の王。金貨をまきちらす', r: 25, v: 1.4, reach: 1.7, body: .9}, lux: {n: 'ルクス', d: 'ふたごの昼。太陽の輪', r: 12, v: 1.4, reach: 1.7, body: .5}, nox: {n: 'ノクス', d: 'ふたごの夜。三日月', r: 12, v: 1.4, reach: 1.7, body: .5},
  chrono: {n: 'クロノ', d: '時の番人。胸の時計と、まわりを回る金の輪', r: 19, v: 1, reach: 1.8, body: 0.83}, king: {n: '闇の王', d: 'ふり上げた右うでを、左手がつかんで止める', r: 19, v: 1.1, reach: 2.3, body: .75}, bright: {n: 'ブライト', d: '目をとじた白い顔。うしろに、大きな目', r: 17, v: 1.1, reach: 3.1, body: 0.68}};
const NATURE = [['tree', '木'], ['pine', 'とがった木'], ['bush', '茂み'], ['rock', '岩'], ['fire', 'たき火']];
const F = {...FOES, ...LORDS}, isLord = k => k in LORDS;
const PLACES = [['town', '町'], ['field', '草原'], ['ruin', '灯りの村の跡']];
const TINT = {town: [.96, .93, .92, 0, 0, 0], field: [1, 1, 1, 0, 0, 0], ruin: [.70, .76, .84, 12, 16, 20]};

const cv = $('cv'), cx = cv.getContext('2d'), low = document.createElement('canvas'); low.width = W; low.height = H;
const lx = low.getContext('2d'), frame = lx.createImageData(W, H), buf = new Uint32Array(frame.data.buffer);
const img = src => new Promise((ok, no) => {const i = new Image; i.onload = () => ok(i); i.onerror = no; i.src = src});
const pixels = i => {const c = document.createElement('canvas'); c.width = i.width; c.height = i.height; const x = c.getContext('2d', {willReadFrequently: true}); x.drawImage(i, 0, 0); return new Uint32Array(x.getImageData(0, 0, i.width, i.height).data.buffer)};

// ---- 絵
let ATLAS, SCENES;
const sheets = {};
const sheet = k => sheets[k] ??= {p: null, w: 1024, ready: img(`a/${k}.png`).then(i => {const s = sheets[k]; s.img = i; s.w = i.width; return s})};
const dirOf = (x, y, cam) => {const c = Math.cos(cam), s = Math.sin(cam); return ((Math.round(Math.atan2(x * c + y * s, -x * s + y * c) / TAU * N) % N) + N) % N};
const clipLen = m => m.sum ??= m.ms.reduce((a, b) => a + b, 0);
const at = (m, t, loop) => {const L = clipLen(m); if (loop) t %= L; else if (t >= L) return m.ms.length - 1; let i = 0; while (t >= m.ms[i]) t -= m.ms[i++]; return i};

// ---- 場所：背景・高さ・手前の崖でかくれるか
let S, place = 'town', cam = 0, old = false, near = false, rival = '';
const bgs = {};
const bgKey = (p, a, o) => `${p}_${o ? 'old_' : ''}${String(a).padStart(2, '0')}`;
const strips = {};   // 背景は、8つの向きを縦につないだ絵
const bg = k => bgs[k] ??= (() => {
  const a = +k.slice(-2), s = `${k.slice(0, -2)}${a >> 3}`, o = {p: null};
  o.ready = (strips[s] ??= img(`bg/${s}.webp`)).then(i => {const c = document.createElement('canvas'); c.width = W; c.height = H; const x = c.getContext('2d', {willReadFrequently: true}); x.drawImage(i, 0, -(a & 7) * H); o.p = new Uint32Array(x.getImageData(0, 0, W, H).data.buffer); return o});
  return o;
})();
const hAt = (x, y) => {const r = S.heights[Math.floor(y)], c = r && r[Math.floor(x)]; return !c || c === '.' ? -9 : parseInt(c, 16)};
const okAt = (x, y) => S.walk[Math.floor(y)]?.[Math.floor(x)] === '1' && !S.solid.some(o => (o[0] - x) ** 2 + (o[1] - y) ** 2 < o[2]);
const depthMaps = {};
function terrain() {
  const k = place + cam; if (depthMaps[k]) return depthMaps[k];
  const a = cam / A * TAU, c = Math.cos(a), s = Math.sin(a), th = new Int8Array(W * H), td = new Float32Array(W * H), top = S.top;
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    const i = y * W + x; th[i] = -9; td[i] = 1e9;
    for (let h = top; h >= 0; h -= .5) {
      const X = (x + .5 - 320) / 32, Y = (y + .5 - 180 + (h - S.level) * 16) / 32, wx = S.focus[0] + X * c - Y * s, wy = S.focus[1] + X * s + Y * c, g = hAt(wx, wy);
      if (g >= h) {th[i] = g; td[i] = Y; break}
    }
  }
  return depthMaps[k] = {th, td};
}
const toScreen = (x, y, h) => {const a = cam / A * TAU, c = Math.cos(a), s = Math.sin(a), dx = x - S.focus[0], dy = y - S.focus[1], v = -dx * s + dy * c; return [320 + (dx * c + dy * s) * 32, 180 + v * 32 - (h - S.level) * 16, v]};
const toWorld = (px, py, h) => {const a = cam / A * TAU, c = Math.cos(a), s = Math.sin(a), X = (px - 320) / 32, Y = (py - 180 + (h - S.level) * 16) / 32; return [S.focus[0] + X * c - Y * s, S.focus[1] + X * s + Y * c]};

function blit(o, T, tint) {
  const s = sheet(o.k); if (!s.img) return; s.p ??= pixels(s.img);
  const m = ATLAS[o.k][o.clip] ?? ATLAS[o.k].idle ?? ATLAS[o.k].gest, n = m.ms.length, f = at(m, o.t, o.loop !== false), r = m.r[dirOf(o.fx, o.fy, cam / A * TAU) * n + f];
  if (!r) return;
  const [X, Y, d] = toScreen(o.x, o.y, o.h), [sx, sy, w, h, ox, oy] = r, x0 = Math.round(X + ox + (o.shake || 0)), y0 = Math.round(Y + oy), base = o.h + .1, fl = o.flash > 0, king = fl && isLord(o.k), melt = o.die ? 1 - o.die / MELT : 0;
  const [kr, kg, kb, ar, ag, ab] = o.glow ? [1, 1, 1, 0, 0, 0] : king ? [1, 1, 1, 110, 100, 120] : tint;
  for (let j = 0; j < h; j++) {
    const y = y0 + j; if (y < 0 || y >= H) continue;
    for (let i = 0; i < w; i++) {
      const x = x0 + i; if (x < 0 || x >= W) continue;
      const c = s.p[(sy + j) * s.w + sx + i]; if (!(c >>> 24)) continue;
      if (melt && ((i >> 1) * 37 + (j >> 1) * 71 + (i >> 1) * (j >> 1) * 13) % 97 < melt * 97) continue;   // 点がばらけて消える
      const q = y * W + x; if (T.th[q] > base && T.td[q] > d + .1) continue;
      if (fl && !king) {buf[q] = 0xffffffff; continue}
      if ((c & 255) > 249 && (c >> 8 & 255) > 190 && (c >> 16 & 255) < 215) {buf[q] = c; continue}   // 火と光は、暗い所でも光ったまま
      buf[q] = (0xff000000 | Math.min(255, (c >> 16 & 255) * kb + ab) << 16 | Math.min(255, (c >> 8 & 255) * kg + ag) << 8 | Math.min(255, (c & 255) * kr + ar)) >>> 0;
    }
  }
}
function shadow(o, T) {
  const a = cam / A * TAU, c = Math.cos(a), s = Math.sin(a), m = ATLAS[o.k][o.clip], yy = m?.y ? m.y[at(m, o.t, o.loop !== false)] / 32 : 0, [X, Y] = toScreen(o.x + o.fx * yy, o.y + o.fy * yy, o.h), r = o.r * (o.die ? o.die / MELT : 1), L = r * 1.9, ux = .94 * c - .34 * s, uy = -.94 * s - .34 * c, lim = r + L + 2;
  for (let y = Math.max(0, Math.floor(Y - lim)); y < Math.min(H, Y + lim); y++) for (let x = Math.max(0, Math.floor(X - lim)); x < Math.min(W, X + lim); x++) {
    const dx = x + .5 - X, dy = y + .5 - Y, t = Math.max(0, Math.min(L, dx * ux + dy * uy)), rr = r * (1 - .3 * t / L), e = (dx - ux * t) ** 2 + (dy - uy * t) ** 2;
    if (e > rr * rr) continue;
    const q = y * W + x; if (T.th[q] > o.h) continue;
    const p = buf[q], k = dx * dx + dy * dy < r * r * .8 ? .56 : .70;
    buf[q] = (0xff000000 | ((p >> 16 & 255) * (k + .08)) << 16 | ((p >> 8 & 255) * k) << 8 | (p & 255) * k) >>> 0;
  }
}
const sparks = [];
function spark(o) {
  const [X, Y] = toScreen(o.x, o.y, o.h), k = o.t / 170, cy = Y - 14;
  for (let i = 0; i < 8; i++) {
    const a = i / 8 * TAU + .3, r0 = 4 + 20 * k, r1 = r0 + (i % 2 ? 7 : 13) * (1 - k);
    for (let r = r0; r < r1; r++) for (let e = 0; e < (k < .5 ? 2 : 1); e++) {
      const x = Math.round(X + Math.cos(a) * r) + e, y = Math.round(cy + Math.sin(a) * r * .8);
      if (x >= 0 && x < W && y >= 0 && y < H) buf[y * W + x] = r - r0 < 3 ? 0xffffffff : 0xff6fd8ff;
    }
  }
}

// ---- 飛ぶ物（矢・火・青い火・岩）と、飛びちる粒
const MELT = 460, shots = [], bits = [], abgr = c => (0xff000000 | parseInt(c.slice(5, 7), 16) << 16 | parseInt(c.slice(3, 5), 16) << 8 | parseInt(c.slice(1, 3), 16)) >>> 0;
const COL = {fire: ['#fff6c0', '#ffc648', '#f5862a', '#d8432a'], orb: ['#ffffff', '#a8f4ff', '#4fb8f0', '#3a5ac8'], rock: ['#cdd3e0', '#a2a9bc', '#767d94', '#4a4f66'], dust: ['#fff4d8', '#e9ddc0', '#c9b58e'], arrow: ['#eef4ff', '#e9d3a0', '#c9985a', '#d8483f']};
for (const k in COL) COL[k] = COL[k].map(abgr);
const INK = abgr('#2a1424');
function dot(x, y, r, c, T, h, d) {for (let j = -r; j <= r; j++) for (let i = -r; i <= r; i++) {if (r > 1 && i * i + j * j > r * r + .5) continue; const X = Math.round(x) + i, Y = Math.round(y) + j; if (X < 0 || X >= W || Y < 0 || Y >= H) continue; const q = Y * W + X; if (T.th[q] > h + .1 && T.td[q] > d + .1) continue; buf[q] = c}}
function burst(x, y, h, z, n, cols, v = .12, big = 1) {for (let i = 0; i < n; i++) {const a = Math.random() * TAU, u = v * (.4 + Math.random()); bits.push({x, y, h, z, ox: 0, vx: Math.cos(a) * u, vy: Math.sin(a) * u * .5, vz: .06 + Math.random() * v, t: 0, life: 260 + Math.random() * 260, s: big * (Math.random() < .4 ? 2 : 1), c: cols[i % cols.length], oy: 0})}}
function fire(o, kind, tx, ty, mine) {
  const d = Math.hypot(tx - o.x, ty - o.y) || 1, ux = (tx - o.x) / d, uy = (ty - o.y) / d, s = {kind, mine, h: o.h, t: 0, ux, uy, x: o.x + ux * .5, y: o.y + uy * .5, z: 15};
  if (kind === 'rock') {s.z0 = 34; s.sx = s.x; s.sy = s.y; s.tx = tx; s.ty = ty; s.life = 620; s.h1 = Math.max(0, hAt(tx, ty))} else {s.v = kind === 'arrow' ? 11 : 7.5; s.life = 900}
  shots.push(s);
}
function tickShots(dt) {
  for (const s of shots) {
    s.t += dt; let end = s.t >= s.life;
    if (s.kind === 'rock') {const u = Math.min(1, s.t / s.life); s.x = s.sx + (s.tx - s.sx) * u; s.y = s.sy + (s.ty - s.sy) * u; s.z = s.z0 * (1 - u) + Math.sin(u * Math.PI) * 38 + (s.h1 - s.h) * 16 * u}
    else {
      s.x += s.ux * s.v * dt / 1000; s.y += s.uy * s.v * dt / 1000; const g = hAt(s.x, s.y); if (g > s.h || g < 0) end = true;
      if (s.kind !== 'arrow' && Math.random() < dt / 22) bits.push({x: s.x, y: s.y, h: s.h, z: s.z, ox: 0, oy: 0, vx: 0, vy: 0, vz: .02, t: 0, life: 240, s: 2, c: COL[s.kind][2 + (Math.random() < .5)]});
      if (s.mine) {const o = all.find(o => F[o.k] && !o.gone && !o.die && Math.hypot(o.x - s.x, o.y - s.y) < (F[o.k].body || .42) + .1); if (o) {hit(o, s.ux, s.uy); end = true}}
      else if (Math.hypot(me.x - s.x, me.y - s.y) < .4 && Math.abs(me.h - s.h) < 1 && me.clip !== 'crouch' && hurtMe(s.ux, s.uy)) end = true;
    }
    if (end) {s.gone = 1; burst(s.x, s.y, s.kind === 'rock' ? s.h1 : s.h, s.kind === 'rock' ? 4 : s.z, s.kind === 'arrow' ? 5 : 16, s.kind === 'rock' ? COL.dust : COL[s.kind]); if (s.kind === 'rock') {quake = 150; if (Math.hypot(me.x - s.x, me.y - s.y) < .7) hurtMe(s.ux, s.uy)}}
  }
  for (const b of bits) {b.t += dt; b.ox += b.vx * dt; b.oy += b.vy * dt; b.z += b.vz * dt; b.vz -= .0005 * dt; if (b.z < 0) {b.z = 0; b.vz = 0}}
  for (const l of [shots, bits]) for (let i = l.length - 1; i >= 0; i--) if (l[i].gone || l[i].t > l[i].life + 1) l.splice(i, 1);
}
function drawShot(s, T) {
  const [X, y0, d] = toScreen(s.x, s.y, s.h), Y = y0 - s.z, C = COL[s.kind];
  if (s.kind === 'arrow') {const [X1, Y1] = toScreen(s.x + s.ux * .1, s.y + s.uy * .1, s.h), l = Math.hypot(X1 - X, Y1 - y0) || 1, a = (X1 - X) / l, b = (Y1 - y0) / l; for (let i = -15; i <= 3; i++) dot(X + a * i, Y + b * i + 1, 0, INK, T, s.h, d); for (let i = -15; i <= 3; i++) dot(X + a * i, Y + b * i, i > 0 || i < -11 ? 1 : 0, i > 0 ? C[0] : i < -11 ? C[3] : C[1], T, s.h, d); return}
  if (s.kind === 'rock') {if (s.t < 45) return; dot(X, Y, 8, INK, T, s.h + 2, d); dot(X, Y, 7, C[2], T, s.h + 2, d); dot(X - 1, Y - 1, 5, C[1], T, s.h + 2, d); dot(X - 2, Y - 3, 2, C[0], T, s.h + 2, d); return}
  const w = Math.floor(s.t / 60) % 2; dot(X, Y, 6 + w, C[3], T, s.h, d); dot(X, Y, 5, C[2], T, s.h, d); dot(X, Y, 3 + w, C[1], T, s.h, d); dot(X, Y, 1, C[0], T, s.h, d);
}
function drawBit(b, T) {const [X, Y, d] = toScreen(b.x, b.y, b.h); dot(X + b.ox, Y + b.oy - b.z, b.t > b.life * .6 ? 0 : b.s - 1, b.c, T, b.h + 1, d)}

// ---- 人と敵の動き
let me, all = [], props = [], stop = 0, quake = 0;
const keys = new Set; let goal = null;
const RUN = 3.3, HP = o => isLord(o.k) ? 8 : F[o.k]?.hp || 3;
// 剣の3連続：[次の動き, この動きを次へつなげられるコマ]。続けて押す（押したままでもよい）と、振りぬいた所から次へつながる
const CHAIN = {slash: ['slash2', 6], slash2: ['slash3', 5]}, CHAIN_WAIT = 320;
let queued = false, chain = null, chainT = 0;
const make = (k, x, y, fx, fy) => {const o = {k, x, y, h: hAt(x, y), fx, fy, t: Math.random() * 500, clip: ATLAS[k].gest ? 'gest' : 'idle', r: F[k]?.r ?? 8, home: [x, y], mode: 'rest', wait: 600 + Math.random() * 1200}; o.hp = HP(o); return o};
function setClip(o, c, loop = true) {if (o.clip !== c) {o.clip = c; o.t = 0; o.last = -1} o.loop = loop}
function step(o, dx, dy, v, dt) {
  const l = Math.hypot(dx, dy); if (l < 1e-6) return false;
  dx /= l; dy /= l; o.fx = dx; o.fy = dy;
  const d = v * dt / 1000; let moved = false;
  for (const [ax, ay] of [[dx, dy], [dx, 0], [0, dy]]) {
    const nx = o.x + ax * d, ny = o.y + ay * d, h = hAt(nx + ax * .2, ny + ay * .2);
    if (!okAt(nx + ax * .2, ny + ay * .2) || h < 0 || h - o.h > 1 || o.h - h > (o === me && me.busy ? 0 : 3)) continue;
    if (o === me) {const f = (a, b) => Math.hypot(a - S.focus[0], b - S.focus[1]), r = f(nx, ny); if (r > 5.2 && r > f(o.x, o.y)) continue}   // どの向きでも画面の中にいるように
    const g = hAt(nx, ny); o.x = nx; o.y = ny; moved = true;
    if (o === me && o.h - g >= 1) act('leap');
    if (g >= 0) o.h = g;
    break;
  }
  return moved;
}
function act(c) {
  if (c === 'slash' && me?.busy && CHAIN[me.clip]) {queued = true; return}
  if (old || !me || me.busy && !(c === 'hurt' || c === 'die')) return;
  if (c === 'slash' && chain && chainT > 0) c = chain;
  queued = false; chain = null;
  // 近くの敵のほうを向く
  const far = {slash: 2.2, slash2: 2.2, slash3: 2.4, drop: 1.6, shoot: 6.5, cast: 6.5}[c], o = far && !moving() && nearest(far); if (o) {const d = Math.hypot(o.x - me.x, o.y - me.y) || 1; me.fx = (o.x - me.x) / d; me.fy = (o.y - me.y) / d}
  me.busy = true; goal = null; setClip(me, c, false); me.t = 0; me.last = -1;
}
const moving = () => ['w', 'a', 's', 'd', 'arrowup', 'arrowdown', 'arrowleft', 'arrowright'].some(k => keys.has(k));
const nearest = r => all.filter(o => F[o.k] && !o.gone && !o.die && Math.hypot(o.x - me.x, o.y - me.y) < r).sort((a, b) => Math.hypot(a.x - me.x, a.y - me.y) - Math.hypot(b.x - me.x, b.y - me.y))[0];
function hurtMe(fx, fy) {if (me.busy && ['leap', 'dodge', 'hurt', 'die'].includes(me.clip)) return false; me.fx = -fx; me.fy = -fy; me.busy = false; act('hurt'); stop = 70; return true}
// p：強さ。剣の1・2回目は少しだけ押し（次も届く）、3回目は大きくはじく
function hit(o, fx, fy, p = 1) {
  const last = p > 1; o.flash = 90; o.shakeT = last ? 260 : 180; stop = last ? 150 : 80; quake = last ? 260 : 160; sparks.push({x: o.x, y: o.y, h: o.h, t: 0});
  if (!isLord(o.k)) {const v = last ? 9 : p < 1 ? 1.6 : 5; o.kx = fx * v; o.ky = fy * v; o.mode = 'stun'; o.wait = last ? 620 : 520}
  o.hp -= last ? 2 : 1;
  if (o.hp <= 0) {o.die = MELT; stop = isLord(o.k) ? 260 : 120; burst(o.x, o.y, o.h, 14, isLord(o.k) ? 60 : 22, COL.dust, .16, isLord(o.k) ? 2 : 1)}
}
// 動きの終わり（f は途中でつなげるときのコマ）に体が前に出ていたら、立つ所もそこへ
function carry(o, m, f = -1) {const y = m.y?.at(f) / 32 || 0, nx = o.x + o.fx * y, ny = o.y + o.fy * y; if (y && okAt(nx, ny) && hAt(nx, ny) === o.h) {o.x = nx; o.y = ny}}
function tickMe(dt) {
  const a = cam / A * TAU; let sx = (keys.has('d') || keys.has('arrowright') ? 1 : 0) - (keys.has('a') || keys.has('arrowleft') ? 1 : 0), sy = (keys.has('s') || keys.has('arrowdown') ? 1 : 0) - (keys.has('w') || keys.has('arrowup') ? 1 : 0);
  me.t += dt; chainT -= dt;
  if (me.busy) {
    const m = ATLAS[me.k][me.clip], f = at(m, me.t, false), to = CHAIN[me.clip];
    if (to && f >= to[1] && (queued || keys.has('j'))) {carry(me, m, f); me.busy = false; act(to[0]); return}
    if (f !== me.last) {
      me.last = f; const fx = m.fx[f];
      if (fx === 'hit') for (const o of all) if (F[o.k]) {const dx = o.x - me.x, dy = o.y - me.y, d = Math.hypot(dx, dy); if (!o.gone && !o.die && d < (me.clip === 'slash3' ? 1.35 : 1.1) + (F[o.k].body || .4) && dx * me.fx + dy * me.fy > (me.clip === 'slash3' ? .3 : -.1) * d) hit(o, me.fx, me.fy, {slash: .5, slash2: .5, slash3: 2}[me.clip])}
      if (fx === 'hit' && me.clip === 'slash3') {quake = Math.max(quake, 140); burst(me.x + me.fx * .9, me.y + me.fy * .9, me.h, 3, 12, COL.dust, .11)}
      if (fx === 'loose' || fx === 'bolt') fire(me, fx === 'bolt' ? 'fire' : 'arrow', me.x + me.fx * 5, me.y + me.fy * 5, true);
      if (fx === 'dash' || fx === 'skid') burst(me.x - me.fx * .2, me.y - me.fy * .2, me.h, 2, 7, COL.dust, .07);
      if (fx === 'slam') {quake = me.clip === 'die' ? 80 : 200; burst(me.x + me.fx * (me.clip === 'drop' ? .6 : 0), me.y + me.fy * (me.clip === 'drop' ? .6 : 0), me.h, 2, me.clip === 'drop' ? 14 : 8, COL.dust, .1); if (me.clip === 'drop') {const px = me.x + me.fx * .6, py = me.y + me.fy * .6; for (const o of all) if (F[o.k] && !o.gone && !o.die && Math.hypot(o.x - px, o.y - py) < .6 + (F[o.k].body || .4)) hit(o, me.fx, me.fy)}}
    }
    if ((me.clip === 'slash2' || me.clip === 'slash3') && !m.fx.slice(0, f + 1).includes('hit')) {const o = nearest(2.4); if (o && Math.hypot(o.x - me.x, o.y - me.y) > .75 + (F[o.k].body || .4) / 2) step(me, me.fx, me.fy, 2.4, dt)}   // 2・3回目は、相手に少しよる
    if (me.clip === 'dodge' && f < 4) step(me, me.fx, me.fy, 8.5, dt);
    if (me.t >= clipLen(m)) {if (to) {chain = to[0]; chainT = CHAIN_WAIT} carry(me, m); me.busy = false; setClip(me, 'idle')}
    return;
  }
  if (keys.has('j')) {act('slash'); if (me.busy) return}   // 押したままなら、また1回目から
  let dx = 0, dy = 0;
  if (sx || sy) {goal = null; dx = sx * Math.cos(a) - sy * Math.sin(a); dy = sx * Math.sin(a) + sy * Math.cos(a)}
  else if (goal) {dx = goal[0] - me.x; dy = goal[1] - me.y; if (Math.hypot(dx, dy) < .1) {goal = null; dx = dy = 0}}
  if ((dx || dy) && step(me, dx, dy, RUN, dt)) {if (!me.busy) setClip(me, 'walk')} else {if (goal && (dx || dy)) goal = null; if (!me.busy) setClip(me, 'idle')}
}
function tickNpc(o, dt) {
  o.t += dt; o.wait -= dt;
  if (o.mode === 'rest') {
    setClip(o, 'gest');
    const d = Math.hypot(me.x - o.x, me.y - o.y);
    if (d < 1.8) {o.fx += ((me.x - o.x) / d - o.fx) * Math.min(1, dt / 120); o.fy += ((me.y - o.y) / d - o.fy) * Math.min(1, dt / 120); o.wait = Math.max(o.wait, 900)}
    if (o.wait < 0) {const a = Math.random() * TAU; o.to = [o.home[0] + Math.cos(a) * 1.1, o.home[1] + Math.sin(a) * 1.1]; o.mode = 'go'; o.wait = 2600}
  } else {
    setClip(o, 'walk'); const dx = o.to[0] - o.x, dy = o.to[1] - o.y;
    if (o.wait < 0 || Math.hypot(dx, dy) < .08 || Math.hypot(me.x - o.x, me.y - o.y) < .8 || !step(o, dx, dy, o.k === 'granny' || o.k === 'bald' ? .8 : 1.5, dt)) {o.mode = 'rest'; o.wait = 2600 + Math.random() * 3200}
  }
}
function tickFoe(o, dt) {
  const f0 = F[o.k];
  if (o.die) {o.die -= dt; if (o.die <= 0) {o.die = 0; o.gone = 2400} return}
  if (o.gone) {o.gone -= dt; if (o.gone <= 0) {o.gone = 0; o.hp = HP(o); setClip(o, 'idle'); [o.x, o.y] = o.home; o.h = hAt(o.x, o.y); o.mode = 'rest'} return}
  o.t += dt; o.wait -= dt; o.flash = Math.max(0, (o.flash || 0) - dt); o.shakeT = Math.max(0, (o.shakeT || 0) - dt); o.shake = o.shakeT ? (Math.floor(o.shakeT / 30) % 2 ? 2 : -2) : 0;
  if (o.kx || o.ky) {const nx = o.x + o.kx * dt / 1000, ny = o.y + o.ky * dt / 1000; if (okAt(nx, ny) && hAt(nx, ny) >= 0) {o.x = nx; o.y = ny; o.h = hAt(nx, ny)} o.kx *= .84; o.ky *= .84; if (Math.hypot(o.kx, o.ky) < .2) o.kx = o.ky = 0}
  const dx = me.x - o.x, dy = me.y - o.y, d = Math.hypot(dx, dy) || 1, hx = o.home[0] - o.x, hy = o.home[1] - o.y;
  if (o.mode === 'stun') {setClip(o, 'idle'); if (o.wait < 0) o.mode = 'rest', o.wait = 300; return}
  if (o.mode === 'attack') {
    const m = ATLAS[o.k].attack, f = at(m, o.t, false);
    if (f !== o.last) {
      o.last = f; const x = m.fx[f];
      if (f0.shot && ['loose', 'bolt', 'throw'].includes(x)) fire(o, f0.shot, x === 'throw' ? me.x : o.x + o.fx * 5, x === 'throw' ? me.y : o.y + o.fy * 5, false);
      else if (x === 'slam' || x === 'hit') {const u = f0.reach * .7, w = isLord(o.k); quake = w ? 260 : 60; burst(o.x + o.fx * u, o.y + o.fy * u, o.h, 2, w ? 26 : 8, f0.boom ? COL.fire : COL.dust, w ? .2 : .09, w ? 2 : 1); if (d < f0.reach + .25 && Math.abs(me.h - o.h) < 1) hurtMe(dx / d, dy / d)}
    }
    if (o.t >= clipLen(m)) {carry(o, m); o.mode = 'rest'; o.wait = 900 + Math.random() * 900; setClip(o, 'idle'); if (f0.boom) o.gone = 1800}
    return;
  }
  const see = d < (isLord(o.k) || f0.shot ? 7 : 4.2) && Math.hypot(hx, hy) < 4.5;
  if (o.k === 'slime') {
    if (o.mode === 'rest') {setClip(o, 'idle'); if (o.wait < 0) {o.mode = 'go'; const a = Math.random() * TAU, back = Math.hypot(hx, hy) > .8; [o.gx, o.gy] = back ? [hx, hy] : see ? [dx, dy] : [Math.cos(a), Math.sin(a)]; const l = Math.hypot(o.gx, o.gy); o.fx = o.gx / l; o.fy = o.gy / l; setClip(o, 'walk', false); o.t = 0}}
    else {const p = o.t / clipLen(ATLAS.slime.walk); if (p > .25 && p < .62) step(o, o.gx, o.gy, f0.v * 1.6, dt); if (p >= 1) {o.mode = 'rest'; o.wait = 500 + Math.random() * 1200}}
    return;
  }
  if (see && d < f0.reach && o.wait < 0) {o.fx = dx / d; o.fy = dy / d; o.mode = 'attack'; setClip(o, 'attack', false); o.t = 0; o.last = -1; return}
  if (see && f0.keep && d < f0.keep) {if (step(o, -dx, -dy, f0.v, dt)) {setClip(o, 'walk'); return}}
  else if (see && d > f0.reach * .85) {if (step(o, dx, dy, f0.v, dt)) {setClip(o, 'walk'); return}}
  else if (!see && Math.hypot(hx, hy) > .2) {if (step(o, hx, hy, f0.v * .7, dt)) {setClip(o, 'walk'); return}}
  if (see) {o.fx = dx / d; o.fy = dy / d}
  setClip(o, 'idle');
}

// ---- 描く
let shown = '', view = [0, 0, W, H], eye = null;
function render() {
  const k = bgKey(place, cam, old), b = bg(k);
  if (!b.p) {if (!shown) return} else shown = k;
  const p = bgs[shown]?.p; if (!p) return;
  buf.set(p);
  if (!old && b.p) {
    const T = terrain(), live = all.filter(o => !o.gone), list = [...live, me, ...props];
    for (const o of [...live, me]) if (o.r) shadow(o, T);
    list.forEach(o => o.d = toScreen(o.x, o.y, 0)[2]); list.sort((a, c) => a.d - c.d);
    for (const o of list) blit(o, T, TINT[place]);
    for (const b of bits) drawBit(b, T);
    for (const o of shots) drawShot(o, T);
    sparks.forEach(spark);
  }
  lx.putImageData(frame, 0, 0);
  cx.imageSmoothingEnabled = false;
  const q = quake > 0 ? Math.round(quake / 60) * (Math.floor(quake / 25) % 2 ? 2 : -2) : 0;
  if (near) {
    // 主人公と、相手（ぬしか、いちばん近い敵）の間を、なめらかに追う
    let [X, Y] = old ? toScreen(S.hero[0], S.hero[1], hAt(...S.hero)) : toScreen(me.x, me.y, me.h);
    const boss = all.find(o => isLord(o.k) && !o.gone), o = boss || !old && nearest(5);
    if (o) {const [u, v] = old ? toScreen(...o.home, S.level) : toScreen(o.x, o.y, o.h); X += (u - X) * (boss ? .5 : .4); Y = boss ? Math.min(Y, Math.max(Y - 64, v - 22)) : Y + Math.max(-50, Math.min(50, (v - Y) * .45))}
    const c = (v, m) => Math.max(0, Math.min(m, v)), tx = c(X - 160, W - 320), ty = c(Y - 105, H - 180);
    eye = eye ? [eye[0] + (tx - eye[0]) * .14, eye[1] + (ty - eye[1]) * .14] : [tx, ty];
    const [x, y] = eye.map(Math.round); view = [x, y, 320, 180]; cx.drawImage(low, x, y, 320, 180, 0, q * 2, 1280, 720);
  }
  else {view = [0, 0, W, H]; cx.drawImage(low, 0, 0, W, H, 0, q, 1280, 720)}
}
function tick(dt) {
  if (!me) return;
  if (stop > 0) {stop -= dt; return}
  quake = Math.max(0, quake - dt);
  sparks.forEach(o => o.t += dt); while (sparks[0]?.t > 170) sparks.shift();
  if (old) return;
  tickMe(dt); tickShots(dt); for (const o of all) (ATLAS[o.k].gest ? tickNpc : tickFoe)(o, dt);
  for (const o of props) o.t += dt;
  // 体が重ならないように、少しずつ押しのける（主人公は動かさない）
  const list = [me, ...all.filter(o => !o.gone && !o.die)], rad = o => F[o.k]?.body ?? .46;
  for (let i = 0; i < list.length; i++) for (let k = Math.max(1, i + 1); k < list.length; k++) {
    const a = list[i], b = list[k], dx = b.x - a.x, dy = b.y - a.y, d = Math.hypot(dx, dy) || .01, need = rad(a) + rad(b); if (d >= need) continue;
    const s = Math.min(need - d, dt / 220), w = i ? .5 : 1;
    for (const [o, v] of [[b, s * w], [a, -s * (1 - w)]]) {const nx = o.x + dx / d * v, ny = o.y + dy / d * v; if (v && okAt(nx, ny) && hAt(nx, ny) === o.h) {o.x = nx; o.y = ny}}
  }
}
const press = (id, v) => $(id).querySelectorAll('button').forEach(b => b.setAttribute('aria-pressed', b.value === v));
async function go(p, foe = '') {
  place = p; rival = foe; S = SCENES[p]; press('places', p); $('foe').value = foe; shown = ''; eye = null; shots.length = bits.length = sparks.length = 0;
  S.top ??= Math.max(...S.heights.join('').replace(/\./g, '0').split('').map(c => parseInt(c, 16)));
  S.solid = S.fire ? [[...S.fire, .45]] : [];
  props = S.props.map((o, i) => ({k: o[0], x: o[1], y: o[2], h: o[3], fx: [0, 1, 0, -1][i * 7 % 4], fy: [1, 0, -1, 0][i * 7 % 4], t: i * 137, clip: 'idle', r: 0}));
  if (S.fire) props.push({k: 'fire', x: S.fire[0], y: S.fire[1], h: S.level, fx: 0, fy: 1, t: 0, clip: 'idle', r: 0, glow: 1});
  all = lineup(foe).map(c => make(...c)); me = make(HERO, ...S.hero); me.clip = 'idle'; me.busy = false; goal = null;
  const need = [bg(bgKey(p, cam, old)).ready, ...new Set([HERO, ...all.map(o => o.k), ...props.map(o => o.k)])].map(x => typeof x === 'string' ? sheet(x).ready : x);
  let n = 0; const bar = $('load').firstChild; bar.style.width = '0';
  need.forEach(x => x.then(() => bar.style.width = ++n / need.length * 100 + '%'));
  await Promise.all(need); bar.style.width = '0';
  warm();
}
// 選んだ相手を、その場所の敵の立つ所に置く（ルクスとノクスは2人いっしょ）
function lineup(foe) {const [a, b] = S.chars; if (!foe) return S.chars; if (foe === 'lux' || foe === 'nox') return [['lux', a[1] - 1.1, ...a.slice(2)], ['nox', a[1] + 1.1, ...a.slice(2)]]; return isLord(foe) ? [[foe, ...a.slice(1)]] : [[foe, ...a.slice(1)], [foe, ...b.slice(1)]]}
const fight = k => go(k ? isLord(k) ? 'ruin' : 'field' : place, k);
async function warm() {const p = place, o = old; for (let i = 1; i <= A / 2; i++) for (const s of [1, -1]) {if (p !== place || o !== old) return; await bg(bgKey(p, ((cam + s * i) % A + A) % A, o)).ready}}
function turn(s) {cam = (cam + s + A) % A; eye = null; bg(bgKey(place, cam, old))}
function setOld(v) {old = v; if (v && rival) go(place); $('cmp').setAttribute('aria-pressed', v); $('cmp').firstChild.data = v ? 'モックにもどす' : '今のゲームにする'; $('tag').textContent = v ? '今のゲーム' : 'モック'; $('tag').classList.toggle('old', v); bg(bgKey(place, cam, v)); warm()}
function setNear(v) {near = v; eye = null; $('zoom').setAttribute('aria-pressed', v)}

// ---- 下の大きな絵
const minis = [];
function mini(box, k, clip, name, note, o = {}) {
  const f = document.createElement(o.card ? 'div' : 'figure'), c = document.createElement('canvas'); f.append(c); c.style.aspectRatio = `${o.w || 160}/${o.h || 160}`;
  if (!o.card) {const g = document.createElement('figcaption'), b = document.createElement('b'); b.textContent = name; g.append(b, note); f.append(g)}
  $(box).append(f);
  const ms = {k, clips: [].concat(clip), c, z: o.z || 3, dir: o.dir ?? 1, foot: o.foot || .8, spin: o.spin, w: o.w || 160, h: o.h || 160, t: 0, i: 0};
  c.width = ms.w * 2; c.height = ms.h * 2; minis.push(ms); ro.observe(c); return f;
}
const seen = new Set, ro = new IntersectionObserver(es => es.forEach(e => {if (e.isIntersecting) {seen.add(e.target); sheet(minis.find(m => m.c === e.target).k)} else seen.delete(e.target)}), {rootMargin: '300px'});
function drawMinis(dt) {
  for (const m of minis) {
    const s = sheets[m.k]; if (!seen.has(m.c) || !s?.img) continue;
    const a = ATLAS[m.k][m.clips[m.i]], L = clipLen(a); m.t += dt;
    if (m.t >= L * (L < 700 ? 3 : L < 1200 ? 2 : 1)) {m.t = 0; m.i = (m.i + 1) % m.clips.length}
    const n = a.ms.length, d = m.spin ? [1, 1, 1, 2, 4, 6, 8, 8, 10, 12, 14, 15][Math.floor(performance.now() / 420) % 12] : m.dir, r = a.r[d * n + at(a, m.t, true)], x = m.c.getContext('2d');
    x.clearRect(0, 0, m.c.width, m.c.height); if (!r) continue;
    x.imageSmoothingEnabled = false; const z = m.z * 2, th = d / N * TAU, go = Math.round(a.off?.[at(a, m.t, true)] || 0) * z, X = m.c.width / 2 + Math.round(Math.sin(th) * go), Y = m.c.height * m.foot + Math.round(Math.cos(th) * go);
    const yy = (a.y?.[at(a, m.t, true)] || 0) * z;
    x.fillStyle = 'rgba(8,10,30,.28)'; x.beginPath(); x.ellipse(X + Math.sin(th) * yy, Y + Math.cos(th) * yy, (F[m.k]?.r || 9) * z, (F[m.k]?.r || 9) * z * .55, 0, 0, 7); x.fill();
    x.drawImage(s.img, r[0], r[1], r[2], r[3], X + Math.round(r[4]) * z, Y + Math.round(r[5]) * z, r[2] * z, r[3] * z);
  }
}

// 動きをつなげて1つに見せる（図鑑の「剣の3連続」）。off は、前の動きで進んだ長さ
function joined(a, list) {
  const n = list.reduce((s, l) => s + l[1], 0), o = {ms: [], fx: [], y: [], off: [], r: Array(N * n)}; let base = 0, i = 0;
  for (const [c, len] of list) {
    const m = a[c]; for (let f = 0; f < len; f++, i++) {o.ms.push(m.ms[f]); o.fx.push(m.fx[f]); o.y.push(m.y?.[f] || 0); o.off.push(base); for (let d = 0; d < N; d++) o.r[d * n + i] = m.r[d * m.ms.length + f]}
    base += m.y?.[len - 1] || 0;
  }
  o.off = o.off.map(v => v - base / 2); o.ms[n - 1] += 260; return o;
}

// ---- はじめる
const btn = (v, t, k, f) => {const b = document.createElement('button'); b.value = v; b.textContent = t; if (k) {const e = document.createElement('kbd'); e.textContent = k; b.append(e)} b.onclick = () => {f(v); $('stage').focus({preventScroll: true})}; return b};
$('places').append(...PLACES.map(([v, t], i) => btn(v, t, i + 1, v => go(v))));
for (const [t, l] of [['敵', FOES], ['ぬし', LORDS]]) {const g = document.createElement('optgroup'); g.label = t; for (const k in l) if (k !== 'nox') g.append(new Option(k === 'lux' ? 'ルクスとノクス' : l[k].n, k)); $('foe').append(g)}
$('foe').onchange = e => {fight(e.target.value); $('stage').focus({preventScroll: true})};
$('acts').append(...ACTS.map(([v, t, k]) => btn(v, t, k, act)));
$('cmp').onclick = () => setOld(!old); $('zoom').onclick = () => setNear(!near);
let spinT = 0, spin = 0;
for (const [id, s] of [['cl', -1], ['cr', 1]]) {$(id).onpointerdown = () => {spin = s; spinT = 0; turn(s)}; for (const e of ['pointerup', 'pointerleave', 'pointercancel']) $(id).addEventListener(e, () => spin = 0); $(id).onkeydown = e => {if (e.key === 'Enter' || e.key === ' ') turn(s)}}
const stage = $('stage'); let drag = null;
stage.oncontextmenu = e => e.preventDefault();
stage.onpointerdown = e => {
  stage.focus({preventScroll: true}); stage.setPointerCapture(e.pointerId);
  if (e.button === 2 || e.pointerType === 'touch') {drag = {x: e.clientX, m: 0, b: e.button}; if (e.button === 2) return}
  if (e.pointerType !== 'touch') walkTo(e);
};
function walkTo(e) {if (old) return; const b = stage.getBoundingClientRect(); goal = toWorld(view[0] + (e.clientX - b.left) / b.width * view[2], view[1] + (e.clientY - b.top) / b.height * view[3], me.h)}
stage.onpointermove = e => {if (drag) {const d = e.clientX - drag.x; if (Math.abs(d) > 26) {turn(d > 0 ? 1 : -1); drag.x = e.clientX; drag.m = 1}} else if (e.buttons & 1) walkTo(e)};
stage.onpointerup = e => {if (drag && !drag.m && drag.b !== 2) walkTo(e); drag = null};
stage.onkeydown = e => {
  const k = e.key.toLowerCase(); if (e.ctrlKey || e.metaKey || e.altKey) return;
  if (['arrowup', 'arrowdown', 'arrowleft', 'arrowright', ' '].includes(k)) e.preventDefault();
  if (!e.repeat) {if (k === 'q' || k === 'e') {spin = k === 'q' ? -1 : 1; spinT = 0; turn(spin)} if (k === 't') setOld(!old); if (k === 'z') setNear(!near); if ('123'.includes(k)) go(PLACES[k - 1][0]); for (const [c, , q] of ACTS) if (k === (q === 'Space' ? ' ' : q.toLowerCase())) act(c)}
  keys.add(k);
};
stage.onkeyup = e => {const k = e.key.toLowerCase(); keys.delete(k); if (k === 'q' || k === 'e') spin = 0};
stage.onblur = () => {keys.clear(); spin = 0};
let last = 0, held = false;
function advance(dt) {spinT += dt; if (spin && spinT > 70) {spinT = 0; turn(spin)} tick(dt); render(); drawMinis(dt)}
function loop(t) {if (!held) {const dt = Math.min(50, t - last); if (dt >= 15) {last = t; advance(dt)}} requestAnimationFrame(loop)}
window.mock = {hold: v => held = v, len: k => clipLen(ATLAS[k].attack), fxAt: o => {const m = ATLAS[o.k][o.clip]; return ['slam', 'hit', 'loose', 'bolt', 'throw'].includes(m.fx[at(m, o.t, false)])}, advance, act, go, fight, F, shots, setOld, setNear, turn, key: (k, d) => d ? keys.add(k) : keys.delete(k), get me() {return me}, get all() {return all}, cam: v => {cam = v; eye = null}, snap: () => {eye = null}, ready: k => bg(bgKey(place, cam, old)).ready, warm};
Promise.all([fetch('a/atlas.json').then(r => r.json()), fetch('scenes.json').then(r => r.json())]).then(([a, s]) => {
  ATLAS = a; SCENES = s;
  mini('moves', HERO, ['idle'], '向き', '16の向きを、1枚ずつ描く', {spin: 1, w: 208, h: 180, z: 2.5, foot: .82});
  mini('moves', HERO, ['walk'], '歩く', '沈んで、のび上がる', {dir: 3, w: 208, h: 180, z: 2.5, foot: .82});
  ATLAS[HERO].combo = joined(ATLAS[HERO], [['slash', 6], ['slash2', 5], ['slash3', 9]]);
  mini('moves', HERO, ['combo'], '剣の3連続', '横に振る、切りかえす、とび上がって振りおろす', {dir: 2, w: 208, h: 180, z: 2.5, foot: .74});
  for (const [c, n, d] of SWORD) mini('moves', HERO, [c], n, d, {dir: 2, w: 208, h: 180, z: 2.5, foot: .74});
  for (const [c, n, , d] of ACTS) if (c !== 'slash') mini('moves', HERO, [c], n, d, {dir: c === 'die' ? 1 : 2, w: 208, h: 180, z: 2.5, foot: c === 'die' ? .66 : .78});
  for (const [k, n, d] of PEOPLE) mini('people', k, ['gest', 'walk'], n, d, {dir: 1, w: 132, h: 144, z: 3, foot: .9});
  for (const [id, l] of [['foes', FOES], ['lords', LORDS]]) for (const k in l) {
    const big = id === 'lords', f = mini(id, k, k === 'slime' ? ['idle', 'walk'] : ['idle', 'attack', 'walk'], l[k].n, l[k].d, {dir: 1, w: big ? 280 : 208, h: big ? 250 : 180, z: big ? 1.5 : 2, foot: big ? .72 : .70});
    f.append(btn(k, k === 'slime' ? '会う' : '戦う', '', k => {fight(k === 'nox' ? 'lux' : k); $('game').scrollIntoView({block: 'start'})}));
  }
  for (const [k, n] of NATURE) mini('nature', k, ['idle'], n, '', {dir: 1, w: 208, h: 190, z: 2, foot: .88});
  go(place); requestAnimationFrame(loop);
}).catch(() => $('tag').textContent = '読みこめませんでした。ページを開きなおしてください。');
}
