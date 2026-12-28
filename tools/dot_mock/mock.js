'use strict';
{
const $ = id => document.getElementById(id), TAU = Math.PI * 2, W = 640, H = 360, N = 16, A = 32;
const HEROES = [
  ['hero_a', '伯父の外とう', 'ガルドが置いていった古い外とうを着た旅人。大きすぎる外とうの裏地が、動くたびに赤く見えます。胸に対のお守り、腰に小さな灯り。'],
  ['hero_b', '火の番の子', '町の火の番をしている子。大きな帽子と赤いえりまき、背中には荷物。いちばん親しみやすく、弱そうに見える案です。'],
  ['hero_c', '村のポンチョ', '村で織ったポンチョと、背中の麦わら帽子。外で育った子の見た目で、しま模様が遠くからでも目立ちます。']];
const ACTS = [['slash', '剣', 'J'], ['drop', '鉄球', 'K'], ['leap', '飛び降り', 'L'], ['hurt', 'やられ', 'H']];
const PEOPLE = [['mina', 'ミナ', '手をふる'], ['sena', 'セナ', '見はりをする'], ['hana', 'ハナ', 'とびはねる'], ['miro', 'ミロ', '金づちをふるう'],
  ['granny', 'おばあさん', 'つえにもたれる'], ['bald', '町長バルド', 'ひげをなでる'], ['lina', 'リナ', '胸に手をそえる'], ['dan', 'ダン', 'こしに手をあてる']];
const FOES = [['slime', 'スライム', 'walk'], ['goblin', 'ゴブリン', 'attack'], ['wolf', '狼', 'attack'], ['king', '闇の王', 'attack'], ['tree', '木', 'idle'], ['pine', 'とがった木', 'idle'], ['bush', '茂み', 'idle'], ['rock', '岩', 'idle'], ['fire', 'たき火', 'idle']];
const PLACES = [['town', '町'], ['field', '草原'], ['ruin', '灯りの村の跡']];
const TINT = {town: [.96, .93, .92, 0, 0, 0], field: [1, 1, 1, 0, 0, 0], ruin: [.70, .76, .84, 12, 16, 20]};

const cv = $('cv'), cx = cv.getContext('2d'), low = document.createElement('canvas'); low.width = W; low.height = H;
const lx = low.getContext('2d'), frame = lx.createImageData(W, H), buf = new Uint32Array(frame.data.buffer);
const img = src => new Promise((ok, no) => {const i = new Image; i.onload = () => ok(i); i.onerror = no; i.src = src});
const pixels = i => {const c = document.createElement('canvas'); c.width = i.width; c.height = i.height; const x = c.getContext('2d', {willReadFrequently: true}); x.drawImage(i, 0, 0); return new Uint32Array(x.getImageData(0, 0, i.width, i.height).data.buffer)};

// ---- 絵
let ATLAS, SCENES;
const sheets = {};
const sheet = k => sheets[k] ??= {p: null, w: 1024, ready: img(`a/${k}.png`).then(i => {const s = sheets[k]; s.img = i; s.p = pixels(i); s.w = i.width; return s})};
const dirOf = (x, y, cam) => {const c = Math.cos(cam), s = Math.sin(cam); return ((Math.round(Math.atan2(x * c + y * s, -x * s + y * c) / TAU * N) % N) + N) % N};
const clipLen = m => m.sum ??= m.ms.reduce((a, b) => a + b, 0);
const at = (m, t, loop) => {const L = clipLen(m); if (loop) t %= L; else if (t >= L) return m.ms.length - 1; let i = 0; while (t >= m.ms[i]) t -= m.ms[i++]; return i};

// ---- 場所：背景・高さ・手前の崖でかくれるか
let S, place = 'town', cam = 0, old = false, near = false, hero = 'hero_a';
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
  const s = sheet(o.k); if (!s.p) return;
  const m = ATLAS[o.k][o.clip] ?? ATLAS[o.k].idle ?? ATLAS[o.k].gest, n = m.ms.length, f = at(m, o.t, o.loop !== false), r = m.r[dirOf(o.fx, o.fy, cam / A * TAU) * n + f];
  if (!r) return;
  const [X, Y, d] = toScreen(o.x, o.y, o.h), [sx, sy, w, h, ox, oy] = r, x0 = Math.round(X + ox + (o.shake || 0)), y0 = Math.round(Y + oy), base = o.h + .1, fl = o.flash > 0, king = fl && o.k === 'king';
  const [kr, kg, kb, ar, ag, ab] = o.glow ? [1, 1, 1, 0, 0, 0] : king ? [1, 1, 1, 110, 100, 120] : tint;
  for (let j = 0; j < h; j++) {
    const y = y0 + j; if (y < 0 || y >= H) continue;
    for (let i = 0; i < w; i++) {
      const x = x0 + i; if (x < 0 || x >= W) continue;
      const c = s.p[(sy + j) * s.w + sx + i]; if (!(c >>> 24)) continue;
      const q = y * W + x; if (T.th[q] > base && T.td[q] > d + .1) continue;
      if (fl && o.k !== 'king') {buf[q] = 0xffffffff; continue}
      buf[q] = (0xff000000 | Math.min(255, (c >> 16 & 255) * kb + ab) << 16 | Math.min(255, (c >> 8 & 255) * kg + ag) << 8 | Math.min(255, (c & 255) * kr + ar)) >>> 0;
    }
  }
}
function shadow(o, T) {
  const a = cam / A * TAU, c = Math.cos(a), s = Math.sin(a), [X, Y] = toScreen(o.x, o.y, o.h), r = o.r, L = o.r * 1.9, ux = .94 * c - .34 * s, uy = -.94 * s - .34 * c, lim = r + L + 2;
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

// ---- 人と敵の動き
let me, all = [], props = [], stop = 0, quake = 0;
const keys = new Set; let goal = null;
const R = {slime: 11, goblin: 8, wolf: 10, king: 19, tree: 0, pine: 0, bush: 0, rock: 0, fire: 0};
const SPEED = {hero: 3.3, slime: 1.3, goblin: 2.0, wolf: 4.2, king: 1.1}, REACH = {slime: 0, goblin: 1.15, wolf: 2.3, king: 2.3};
const make = (k, x, y, fx, fy) => ({k, x, y, h: hAt(x, y), fx, fy, t: Math.random() * 500, clip: ATLAS[k].gest ? 'gest' : 'idle', r: R[k] ?? 8, home: [x, y], mode: 'rest', wait: 600 + Math.random() * 1800, hp: k === 'king' ? 8 : 3});
function setClip(o, c, loop = true) {if (o.clip !== c) {o.clip = c; o.t = 0; o.last = -1} o.loop = loop}
function step(o, dx, dy, v, dt) {
  const l = Math.hypot(dx, dy); if (l < 1e-6) return false;
  dx /= l; dy /= l; o.fx = dx; o.fy = dy;
  const d = v * dt / 1000; let moved = false;
  for (const [ax, ay] of [[dx, dy], [dx, 0], [0, dy]]) {
    const nx = o.x + ax * d, ny = o.y + ay * d, h = hAt(nx + ax * .2, ny + ay * .2);
    if (!okAt(nx + ax * .2, ny + ay * .2) || h < 0 || h - o.h > 1 || o.h - h > 3) continue;
    if (o === me) {const f = (a, b) => Math.hypot(a - S.focus[0], b - S.focus[1]), r = f(nx, ny); if (r > 5.2 && r > f(o.x, o.y)) continue}   // どの向きでも画面の中にいるように
    const g = hAt(nx, ny); o.x = nx; o.y = ny; moved = true;
    if (o === me && o.h - g >= 1) act('leap');
    if (g >= 0) o.h = g;
    break;
  }
  return moved;
}
function act(c) {if (me.busy && !(c === 'hurt')) return; me.busy = true; setClip(me, c, false); me.t = 0; me.last = -1}
function hit(o, fx, fy) {
  o.flash = 90; o.shakeT = 180; stop = 80; quake = 160; o.kx = fx * 5; o.ky = fy * 5; sparks.push({x: o.x, y: o.y, h: o.h, t: 0});
  if (o.k === 'king') {o.kx = o.ky = 0} else o.mode = 'stun', o.wait = 420;
  if (--o.hp <= 0) {o.gone = 2600; if (o.k === 'king') o.hp = 8}
}
function tickMe(dt) {
  const a = cam / A * TAU; let sx = (keys.has('d') || keys.has('arrowright') ? 1 : 0) - (keys.has('a') || keys.has('arrowleft') ? 1 : 0), sy = (keys.has('s') || keys.has('arrowdown') ? 1 : 0) - (keys.has('w') || keys.has('arrowup') ? 1 : 0);
  me.t += dt;
  if (me.busy) {
    const m = ATLAS[me.k][me.clip], f = at(m, me.t, false);
    if (f !== me.last) {
      me.last = f; const fx = m.fx[f];
      if (fx === 'hit') for (const o of all) if (ATLAS[o.k].attack || o.k === 'slime') {const dx = o.x - me.x, dy = o.y - me.y, d = Math.hypot(dx, dy); if (!o.gone && d < 1.5 + (o.k === 'king' ? .5 : 0) && dx * me.fx + dy * me.fy > -.1 * d) hit(o, me.fx, me.fy)}
      if (fx === 'slam') {quake = 200; if (me.clip === 'drop') {const px = me.x + me.fx * .6, py = me.y + me.fy * .6; for (const o of all) if ((ATLAS[o.k].attack || o.k === 'slime') && !o.gone && Math.hypot(o.x - px, o.y - py) < 1) hit(o, me.fx, me.fy)}}
    }
    if (me.t >= clipLen(m)) {
      if (me.clip === 'leap') {const nx = me.x + me.fx * 7 / 32, ny = me.y + me.fy * 7 / 32; if (okAt(nx, ny) && hAt(nx, ny) === me.h) {me.x = nx; me.y = ny}}
      me.busy = false; setClip(me, 'idle');
    }
    return;
  }
  let dx = 0, dy = 0;
  if (sx || sy) {goal = null; dx = sx * Math.cos(a) - sy * Math.sin(a); dy = sx * Math.sin(a) + sy * Math.cos(a)}
  else if (goal) {dx = goal[0] - me.x; dy = goal[1] - me.y; if (Math.hypot(dx, dy) < .1) {goal = null; dx = dy = 0}}
  if ((dx || dy) && step(me, dx, dy, SPEED.hero, dt)) {if (!me.busy) setClip(me, 'walk')} else {if (goal && (dx || dy)) goal = null; if (!me.busy) setClip(me, 'idle')}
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
  if (o.gone) {o.gone -= dt; if (o.gone <= 0) {o.gone = 0; o.hp = o.k === 'king' ? 8 : 3; [o.x, o.y] = o.home; o.h = hAt(o.x, o.y); o.mode = 'rest'} return}
  o.t += dt; o.wait -= dt; o.flash = Math.max(0, (o.flash || 0) - dt); o.shakeT = Math.max(0, (o.shakeT || 0) - dt); o.shake = o.shakeT ? (Math.floor(o.shakeT / 30) % 2 ? 2 : -2) : 0;
  if (o.kx || o.ky) {const nx = o.x + o.kx * dt / 1000, ny = o.y + o.ky * dt / 1000; if (okAt(nx, ny) && hAt(nx, ny) >= 0) {o.x = nx; o.y = ny; o.h = hAt(nx, ny)} o.kx *= .84; o.ky *= .84; if (Math.hypot(o.kx, o.ky) < .2) o.kx = o.ky = 0}
  const dx = me.x - o.x, dy = me.y - o.y, d = Math.hypot(dx, dy) || 1, hx = o.home[0] - o.x, hy = o.home[1] - o.y;
  if (o.mode === 'stun') {setClip(o, 'idle'); if (o.wait < 0) o.mode = 'rest', o.wait = 300; return}
  if (o.mode === 'attack') {
    const m = ATLAS[o.k].attack, f = at(m, o.t, false);
    if (f !== o.last) {o.last = f; if (m.fx[f] === 'slam' || m.fx[f] === 'hit') {quake = o.k === 'king' ? 260 : 60; if (d < REACH[o.k] + .25 && Math.abs(me.h - o.h) < 1 && !(me.busy && me.clip !== 'slash' && me.clip !== 'drop')) {me.fx = -dx / d; me.fy = -dy / d; me.busy = false; act('hurt'); stop = 70}}}
    if (o.t >= clipLen(m)) {if (o.k === 'wolf') {const nx = o.x + o.fx * .6, ny = o.y + o.fy * .6; if (okAt(nx, ny) && hAt(nx, ny) === o.h) {o.x = nx; o.y = ny}} o.mode = 'rest'; o.wait = 900 + Math.random() * 900; setClip(o, 'idle')}
    return;
  }
  const see = d < (o.k === 'king' ? 7 : 4.2) && Math.hypot(hx, hy) < 4.5;
  if (o.k === 'slime') {
    if (o.mode === 'rest') {setClip(o, 'idle'); if (o.wait < 0) {o.mode = 'go'; const a = Math.random() * TAU, back = Math.hypot(hx, hy) > .8; [o.gx, o.gy] = back ? [hx, hy] : see ? [dx, dy] : [Math.cos(a), Math.sin(a)]; const l = Math.hypot(o.gx, o.gy); o.fx = o.gx / l; o.fy = o.gy / l; setClip(o, 'walk', false); o.t = 0}}
    else {const p = o.t / clipLen(ATLAS.slime.walk); if (p > .25 && p < .62) step(o, o.gx, o.gy, SPEED.slime * 1.6, dt); if (p >= 1) {o.mode = 'rest'; o.wait = 500 + Math.random() * 1200}}
    return;
  }
  if (see && d < REACH[o.k] && o.wait < 0) {o.fx = dx / d; o.fy = dy / d; o.mode = 'attack'; setClip(o, 'attack', false); o.t = 0; o.last = -1; return}
  if (see && d > REACH[o.k] * .85) {if (step(o, dx, dy, SPEED[o.k], dt)) {setClip(o, 'walk'); return}}
  else if (!see && Math.hypot(hx, hy) > .2) {if (step(o, hx, hy, SPEED[o.k] * .7, dt)) {setClip(o, 'walk'); return}}
  if (see) {o.fx = dx / d; o.fy = dy / d}
  setClip(o, 'idle');
}

// ---- 描く
let shown = '', view = [0, 0, W, H];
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
    sparks.forEach(spark);
  }
  lx.putImageData(frame, 0, 0);
  cx.imageSmoothingEnabled = false;
  const q = quake > 0 ? Math.round(quake / 60) * (Math.floor(quake / 25) % 2 ? 2 : -2) : 0;
  if (near) {let [X, Y] = old ? toScreen(S.hero[0], S.hero[1], hAt(...S.hero)) : toScreen(me.x, me.y, me.h); const boss = all.find(o => o.k === 'king'); if (boss && !boss.gone) {const [u, v] = old ? toScreen(...boss.home, S.level) : toScreen(boss.x, boss.y, boss.h); X = (X + u) / 2; if (v < Y) Y = Math.max(Y - 70, v + 17)}const x = Math.max(0, Math.min(W - 320, Math.round(X - 160))), y = Math.max(0, Math.min(H - 180, Math.round(Y - 105))); view = [x, y, 320, 180]; cx.drawImage(low, x, y, 320, 180, 0, q * 2, 1280, 720)}
  else {view = [0, 0, W, H]; cx.drawImage(low, 0, 0, W, H, 0, q, 1280, 720)}
}
function tick(dt) {
  if (!me) return;
  if (stop > 0) {stop -= dt; return}
  quake = Math.max(0, quake - dt);
  sparks.forEach(o => o.t += dt); while (sparks[0]?.t > 170) sparks.shift();
  if (old) return;
  tickMe(dt); for (const o of all) (ATLAS[o.k].gest ? tickNpc : tickFoe)(o, dt);
  for (const o of props) o.t += dt;
  // 体が重ならないように、少しずつ押しのける（主人公は動かさない）
  const list = [me, ...all.filter(o => !o.gone)], rad = o => o.k === 'king' ? .75 : .46;
  for (let i = 0; i < list.length; i++) for (let k = Math.max(1, i + 1); k < list.length; k++) {
    const a = list[i], b = list[k], dx = b.x - a.x, dy = b.y - a.y, d = Math.hypot(dx, dy) || .01, need = rad(a) + rad(b); if (d >= need) continue;
    const s = Math.min(need - d, dt / 220), w = i ? .5 : 1;
    for (const [o, v] of [[b, s * w], [a, -s * (1 - w)]]) {const nx = o.x + dx / d * v, ny = o.y + dy / d * v; if (v && okAt(nx, ny) && hAt(nx, ny) === o.h) {o.x = nx; o.y = ny}}
  }
}
function setHero(k) {hero = k; sheet(k); if (me) me.k = k; press('who', k); document.querySelectorAll('#cards button').forEach(b => b.setAttribute('aria-pressed', b.value === k))}
const press = (id, v) => $(id).querySelectorAll('button').forEach(b => b.setAttribute('aria-pressed', b.value === v));
async function go(p) {
  place = p; S = SCENES[p]; press('places', p); shown = '';
  S.top ??= Math.max(...S.heights.join('').replace(/\./g, '0').split('').map(c => parseInt(c, 16)));
  S.solid = S.fire ? [[...S.fire, .45]] : [];
  props = S.props.map((o, i) => ({k: o[0], x: o[1], y: o[2], h: o[3], fx: [0, 1, 0, -1][i * 7 % 4], fy: [1, 0, -1, 0][i * 7 % 4], t: i * 137, clip: 'idle', r: 0}));
  if (S.fire) props.push({k: 'fire', x: S.fire[0], y: S.fire[1], h: S.level, fx: 0, fy: 1, t: 0, clip: 'idle', r: 0, glow: 1});
  all = S.chars.map(c => make(...c)); me = make(hero, ...S.hero); me.clip = 'idle'; me.busy = false; goal = null;
  const need = [bg(bgKey(p, cam, old)).ready, ...new Set([hero, ...all.map(o => o.k), ...props.map(o => o.k)])].map(x => typeof x === 'string' ? sheet(x).ready : x);
  let n = 0; const bar = $('load').firstChild; bar.style.width = '0';
  need.forEach(x => x.then(() => bar.style.width = ++n / need.length * 100 + '%'));
  await Promise.all(need); bar.style.width = '0';
  warm();
}
async function warm() {const p = place, o = old; for (let i = 1; i <= A / 2; i++) for (const s of [1, -1]) {if (p !== place || o !== old) return; await bg(bgKey(p, ((cam + s * i) % A + A) % A, o)).ready}}
function turn(s) {cam = (cam + s + A) % A; bg(bgKey(place, cam, old))}
function setOld(v) {old = v; $('cmp').setAttribute('aria-pressed', v); $('cmp').firstChild.data = v ? 'モックにもどす' : '今のゲームにする'; $('tag').textContent = v ? '今のゲーム' : 'モック'; $('tag').classList.toggle('old', v); bg(bgKey(place, cam, v)); warm()}
function setNear(v) {near = v; $('zoom').setAttribute('aria-pressed', v)}

// ---- 下の大きな絵
const minis = [];
function mini(box, k, clip, name, note, o = {}) {
  const f = document.createElement(o.card ? 'div' : 'figure'), c = document.createElement('canvas'); f.append(c); c.style.aspectRatio = `${o.w || 160}/${o.h || 160}`;
  if (!o.card) {const g = document.createElement('figcaption'), b = document.createElement('b'); b.textContent = name; g.append(b, note); f.append(g)}
  $(box).append(f); sheet(k);
  const ms = {k, clips: [].concat(clip), c, z: o.z || 3, dir: o.dir ?? 1, foot: o.foot || .8, spin: o.spin, w: o.w || 160, h: o.h || 160, t: 0, i: 0};
  c.width = ms.w * 2; c.height = ms.h * 2; minis.push(ms); ro.observe(c); return f;
}
const seen = new Set, ro = new IntersectionObserver(es => es.forEach(e => e.isIntersecting ? seen.add(e.target) : seen.delete(e.target)), {rootMargin: '80px'});
function drawMinis(dt) {
  for (const m of minis) {
    const s = sheets[m.k]; if (!seen.has(m.c) || !s?.img) continue;
    const a = ATLAS[m.k][m.clips[m.i]], L = clipLen(a); m.t += dt;
    if (m.t >= L * (L < 700 ? 3 : L < 1200 ? 2 : 1)) {m.t = 0; m.i = (m.i + 1) % m.clips.length}
    const n = a.ms.length, d = m.spin ? [1, 1, 1, 2, 4, 6, 8, 8, 10, 12, 14, 15][Math.floor(performance.now() / 420) % 12] : m.dir, r = a.r[d * n + at(a, m.t, true)], x = m.c.getContext('2d');
    x.clearRect(0, 0, m.c.width, m.c.height); if (!r) continue;
    x.imageSmoothingEnabled = false; const z = m.z * 2, X = m.c.width / 2, Y = m.c.height * m.foot;
    x.fillStyle = 'rgba(8,10,30,.28)'; x.beginPath(); x.ellipse(X, Y, (R[m.k] || 9) * z, (R[m.k] || 9) * z * .55, 0, 0, 7); x.fill();
    x.drawImage(s.img, r[0], r[1], r[2], r[3], X + Math.round(r[4]) * z, Y + Math.round(r[5]) * z, r[2] * z, r[3] * z);
  }
}

// ---- はじめる
const btn = (v, t, k, f) => {const b = document.createElement('button'); b.value = v; b.textContent = t; if (k) {const e = document.createElement('kbd'); e.textContent = k; b.append(e)} b.onclick = () => {f(v); $('stage').focus({preventScroll: true})}; return b};
$('places').append(...PLACES.map(([v, t], i) => btn(v, t, i + 1, go)));
$('who').append(...HEROES.map(([v, t]) => btn(v, t, '', setHero)));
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
  if (!e.repeat) {if (k === 'q' || k === 'e') {spin = k === 'q' ? -1 : 1; spinT = 0; turn(spin)} if (k === 't') setOld(!old); if (k === 'z') setNear(!near); if ('123'.includes(k)) go(PLACES[k - 1][0]); for (const [c, , q] of ACTS) if (k === q.toLowerCase()) act(c)}
  keys.add(k);
};
stage.onkeyup = e => {const k = e.key.toLowerCase(); keys.delete(k); if (k === 'q' || k === 'e') spin = 0};
stage.onblur = () => {keys.clear(); spin = 0};
let last = 0, held = false;
function advance(dt) {spinT += dt; if (spin && spinT > 70) {spinT = 0; turn(spin)} tick(dt); render(); drawMinis(dt)}
function loop(t) {if (!held) {const dt = Math.min(50, t - last); if (dt >= 15) {last = t; advance(dt)}} requestAnimationFrame(loop)}
window.mock = {hold: v => held = v, advance, act, go, setHero, setOld, setNear, turn, key: (k, d) => d ? keys.add(k) : keys.delete(k), get me() {return me}, get all() {return all}, cam: v => {cam = v}, ready: k => bg(bgKey(place, cam, old)).ready, warm};
Promise.all([fetch('a/atlas.json').then(r => r.json()), fetch('scenes.json').then(r => r.json())]).then(([a, s]) => {
  ATLAS = a; SCENES = s;
  for (const [k, n, d] of HEROES) {const f = mini('cards', k, ['idle', 'walk'], n, d, {card: 1, w: 160, h: 120, z: 3, spin: 1, foot: .9}), h = document.createElement('h3'), p = document.createElement('p'); h.textContent = n; p.textContent = d; f.append(h, p, btn(k, 'この案で動かす', '', v => {setHero(v); stage.scrollIntoView({block: 'start'})}))}
  for (const [c, n, d] of [['walk', '歩く', '8コマ。沈んで、のび上がる'], ['slash', '剣', '引いて、1コマで振り、止める'], ['drop', '鉄球', '頭の上から、体ごと落とす'], ['leap', '飛び降り', '外とうがふくらみ、深くしずむ'], ['hurt', 'やられ', 'のけぞって、ふみとどまる']]) mini('moves', 'hero_a', [c], n, d, {dir: c === 'walk' ? 3 : 2, w: 208, h: 180, z: 2.5, foot: .76});
  for (const [k, n, d] of PEOPLE) mini('people', k, ['gest', 'walk'], n, d, {dir: 1, w: 132, h: 144, z: 3, foot: .9});
  for (const [k, n, c] of FOES) mini('foes', k, k === 'king' ? ['idle', 'attack'] : ATLAS[k].attack ? ['walk', 'attack'] : k === 'slime' ? ['idle', 'walk'] : ['idle'], n, '', {dir: 1, w: 208, h: 190, z: k === 'king' ? 1.5 : ATLAS[k].attack || k === 'slime' ? 2.5 : 2, foot: k === 'king' ? .84 : ATLAS[k].attack ? .72 : .88});
  setHero(hero); go(place); requestAnimationFrame(loop);
}).catch(() => $('tag').textContent = '読みこめませんでした。ページを開きなおしてください。');
}
