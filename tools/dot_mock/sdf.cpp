// ドット絵のモック用の、形を1点ずつ調べて描く道具（2026-12-28）。
// 形（玉・手足・箱・すそ）を並べ、画面の1点ごとに「何が見えるか・どの向きの面か・かげか」を返す。色と線は dotkit.py が決める。
// g++ -O3 -march=native -shared -fPIC -o sdf.so sdf.cpp
#include <cmath>
#include <cstring>
#include <vector>
#include <algorithm>
using namespace std;
struct V { double x, y, z; };
static inline V operator+(V a, V b) { return {a.x + b.x, a.y + b.y, a.z + b.z}; }
static inline V operator-(V a, V b) { return {a.x - b.x, a.y - b.y, a.z - b.z}; }
static inline V operator*(V a, double s) { return {a.x * s, a.y * s, a.z * s}; }
static inline double dot(V a, V b) { return a.x * b.x + a.y * b.y + a.z * b.z; }
static inline double len(V a) { return sqrt(dot(a, a)); }
// 形1つ = 32個の数。[0]種類 [1]組 [2]材料 [3]はたらき(0足す 1引く 2ぬりかえ 3切る面) [4..15]数 [16..24]向き [25]なめらかさ
static const int P = 32;
struct Prim { int type, group, mat, op; const double* v; V c; double br; };
struct Group { vector<Prim> add, sub, paint, cut; double k; V c; double br; };
// 光1本の通り道に近い形だけの一覧（組ごと）
struct Near { const Group* g; int id, a, b; };

static double ell(V p, const double* v, const double* R) {
  V q = p - V{v[0], v[1], v[2]};
  V l = {R[0] * q.x + R[3] * q.y + R[6] * q.z, R[1] * q.x + R[4] * q.y + R[7] * q.z, R[2] * q.x + R[5] * q.y + R[8] * q.z};
  V a = {l.x / v[3], l.y / v[4], l.z / v[5]}, b = {a.x / v[3], a.y / v[4], a.z / v[5]};
  double k0 = len(a), k1 = len(b);
  if (k1 < 1e-9) return -min(v[3], min(v[4], v[5]));
  return k0 * (k0 - 1.0) / k1;
}
static double cone(V p, const double* v) {
  V a = {v[0], v[1], v[2]}, b = {v[3], v[4], v[5]};
  double r1 = v[6], r2 = v[7];
  V ba = b - a;
  double l2 = dot(ba, ba);
  if (l2 < 1e-9) return len(p - a) - max(r1, r2);
  double rr = r1 - r2, a2 = l2 - rr * rr, il2 = 1.0 / l2;
  if (a2 <= 0) return min(len(p - a) - r1, len(p - b) - r2);
  V pa = p - a;
  double y = dot(pa, ba), z = y - l2;
  V xx = pa * l2 - ba * y;
  double x2 = dot(xx, xx), y2 = y * y * l2, z2 = z * z * l2;
  double k = (rr > 0 ? 1 : (rr < 0 ? -1 : 0)) * rr * rr * x2;
  if ((z > 0 ? 1 : -1) * a2 * z2 > k) return sqrt(x2 + z2) * il2 - r2;
  if ((y > 0 ? 1 : -1) * a2 * y2 < k) return sqrt(x2 + y2) * il2 - r1;
  return (sqrt(x2 * a2 * il2) + y * rr) * il2 - r1;
}
static double box(V p, const double* v, const double* R) {
  V q = p - V{v[0], v[1], v[2]};
  V l = {R[0] * q.x + R[3] * q.y + R[6] * q.z, R[1] * q.x + R[4] * q.y + R[7] * q.z, R[2] * q.x + R[5] * q.y + R[8] * q.z};
  double r = v[6];
  double ax = fabs(l.x) - v[3] + r, ay = fabs(l.y) - v[4] + r, az = fabs(l.z) - v[5] + r;
  V m = {max(ax, 0.0), max(ay, 0.0), max(az, 0.0)};
  return len(m) + min(max(ax, max(ay, az)), 0.0) - r;
}
// すそ（ベル）：v = 下の真ん中(x,y,z) 上の真ん中(x,y,z) 下の半径 上の半径 ふくらみ 前後の平たさ ひだの数 ひだの深さ、R[0]=ひだの位相 R[1]=前の開き(ラジアン) R[2]=厚み(0なら中まで) R[3]=すそのぎざぎざ R[4]=開きの向き
static double bell(V p, const double* v, const double* R) {
  double h = v[5] - v[2];
  double t = (p.z - v[2]) / h, tc = min(1.0, max(0.0, t));
  double cx = v[0] + (v[3] - v[0]) * tc * tc, cy = v[1] + (v[4] - v[1]) * tc * tc;
  if (v[12] > 0) { cx = v[0] + (v[3] - v[0]) * tc; cy = v[1] + (v[4] - v[1]) * tc; }
  double dx = p.x - cx, dy = (p.y - cy) / v[9];
  double rho = sqrt(dx * dx + dy * dy), th = atan2(dx, dy);
  double r = v[6] + (v[7] - v[6]) * tc + v[8] * sin(tc * M_PI);
  r *= 1.0 + v[11] * (1 - tc) * cos(v[10] * th + R[0]);
  double bottom = v[2] + R[3] * (0.5 + 0.5 * cos(v[10] * 1.0 * th + R[0] * 1.7 + 1.0));
  double d = (rho - r) * min(1.0, v[9]) * 0.62;
  if (R[2] > 0) d = max(d, -(d + R[2]));
  d = max(d, max(bottom - p.z, p.z - v[5]));
  if (R[1] > 0) {
    double a = th - R[4];
    while (a > M_PI) a -= 2 * M_PI;
    while (a < -M_PI) a += 2 * M_PI;
    d = max(d, (R[1] - fabs(a)) * max(rho, 1.0) * 0.8);
  }
  return d;
}
// 三角の板（羽・ひれ・きば）：v = 3つの角と、厚みの半分
static inline V cross(V a, V b) { return {a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x}; }
static double tri(V p, const double* v) {
  V a{v[0], v[1], v[2]}, b{v[3], v[4], v[5]}, c{v[6], v[7], v[8]};
  V ba = b - a, pa = p - a, cb = c - b, pb = p - b, ac = a - c, pc = p - c, n = cross(ba, ac);
  auto sg = [](double x) { return x < 0 ? -1.0 : 1.0; };
  auto cl = [](double x) { return min(1.0, max(0.0, x)); };
  auto d2 = [](V q) { return dot(q, q); };
  double d;
  if (sg(dot(cross(ba, n), pa)) + sg(dot(cross(cb, n), pb)) + sg(dot(cross(ac, n), pc)) < 2.0)
    d = min(min(d2(ba * cl(dot(ba, pa) / d2(ba)) - pa), d2(cb * cl(dot(cb, pb) / d2(cb)) - pb)), d2(ac * cl(dot(ac, pc) / d2(ac)) - pc));
  else d = dot(n, pa) * dot(n, pa) / d2(n);
  return sqrt(d) - v[9];
}
static inline double prim(const Prim& q, V p) {
  switch (q.type) {
    case 0: return ell(p, q.v + 4, q.v + 16);
    case 1: return cone(p, q.v + 4);
    case 2: return box(p, q.v + 4, q.v + 16);
    case 3: return bell(p, q.v + 4, q.v + 17);
    case 5: return tri(p, q.v + 4);
    case 4: return dot(p, {q.v[4], q.v[5], q.v[6]}) - q.v[7];
  }
  return 1e9;
}
static double gdist(const Near& nr, const Prim* const* act, V p, int* mat, const double** who = nullptr) {
  const Group& g = *nr.g;
  double d = 1e9, best = 1e9;
  int m = 0;
  for (int i = nr.a; i < nr.b; i++) {
    const Prim& q = *act[i];
    double e = prim(q, p);
    if (e < best) { best = e; m = q.mat; if (who) *who = q.v; }
    double k = q.v[25];
    if (k > 0 && d < 1e8) {
      double h = max(k - fabs(d - e), 0.0) / k;
      d = min(d, e) - h * h * k * 0.25;
    } else d = min(d, e);
  }
  for (auto& q : g.sub) d = max(d, -prim(q, p));
  for (auto& q : g.cut) d = max(d, prim(q, p));
  if (mat) {
    for (auto& q : g.paint) if (prim(q, p) < 0) m = q.mat;
    *mat = m;
  }
  return d;
}
static void bound(Prim& q) {
  const double* v = q.v + 4;
  if (q.type == 0) { q.c = {v[0], v[1], v[2]}; q.br = max(v[3], max(v[4], v[5])); }
  else if (q.type == 1) { q.c = {(v[0] + v[3]) / 2, (v[1] + v[4]) / 2, (v[2] + v[5]) / 2}; q.br = len(V{v[0] - v[3], v[1] - v[4], v[2] - v[5]}) / 2 + max(v[6], v[7]); }
  else if (q.type == 2) { q.c = {v[0], v[1], v[2]}; q.br = sqrt(v[3] * v[3] + v[4] * v[4] + v[5] * v[5]); }
  else if (q.type == 5) {
    q.c = {(v[0] + v[3] + v[6]) / 3, (v[1] + v[4] + v[7]) / 3, (v[2] + v[5] + v[8]) / 3}; q.br = 0;
    for (int i = 0; i < 3; i++) q.br = max(q.br, len(V{v[i * 3], v[i * 3 + 1], v[i * 3 + 2]} - q.c) + v[9]);
  }
  else { q.c = {(v[0] + v[3]) / 2, (v[1] + v[4]) / 2, (v[2] + v[5]) / 2}; double r = max(v[6], v[7]) + fabs(v[8]); q.br = len(V{v[0] - v[3], v[1] - v[4], v[2] - v[5]}) / 2 + r * (1 + fabs(v[11])) * max(1.0, v[9]); }
}
extern "C" int render(const double* prims, int n, int ngroup, int w, int h, int ss, const double* cam, double* out) {
  // cam: [0]真ん中x [1]足元y [2]仰角 [3]向き(ラジアン) [4..6]光(画面の右・上・手前) 
  vector<Group> gs(ngroup);
  for (auto& g : gs) g.k = 0;
  for (int i = 0; i < n; i++) {
    const double* v = prims + i * P;
    Prim q{(int)v[0], (int)v[1], (int)v[2], (int)v[3], v, {0, 0, 0}, 0};
    if (q.type != 4) bound(q);
    Group& g = gs[q.group];
    (q.op == 0 ? g.add : q.op == 1 ? g.sub : q.op == 2 ? g.paint : g.cut).push_back(q);
  }
  for (auto& g : gs) {
    V lo{1e9, 1e9, 1e9}, hi{-1e9, -1e9, -1e9};
    for (auto& q : g.add) {
      double r = q.br + 1;
      lo = {min(lo.x, q.c.x - r), min(lo.y, q.c.y - r), min(lo.z, q.c.z - r)};
      hi = {max(hi.x, q.c.x + r), max(hi.y, q.c.y + r), max(hi.z, q.c.z + r)};
    }
    g.c = (lo + hi) * 0.5; g.br = len(hi - lo) * 0.5;
  }
  double ce = cos(cam[2]), se = sin(cam[2]), ca = cos(cam[3]), sa = sin(cam[3]);
  // 世界：x 右、y 前、z 上。向き0で、前(+y)が手前を向く。画面の右 = X、上 = U、手前 = F
  auto toWorld = [&](double X, double D, double Z) { // D 手前へ
    // 手前(D)が +y（向き0）。右手系を保つため、画面の右は -x
    double x = -X, y = D;
    return V{x * ca + y * sa, -x * sa + y * ca, Z};
  };
  V F0 = {0, ce, se};
  V fwd = toWorld(0, ce, se), up = toWorld(0, -se, ce), right = toWorld(1, 0, 0);
  V L = right * cam[4] + up * cam[5] + fwd * cam[6];
  L = L * (1 / len(L));
  // 光の通り道にかからない形は、はじめに外しておく（速さのため。見える面は同じ）
  vector<Near> near_; vector<const Prim*> act;
  auto pick = [&](V o, V d) {
    near_.clear(); act.clear();
    for (int i = 0; i < ngroup; i++) {
      if (gs[i].add.empty()) continue;
      V q = gs[i].c - o; double t = dot(q, d), r = gs[i].br + 0.1;
      if (dot(q, q) - t * t > r * r) continue;
      int a = act.size();
      for (auto& m : gs[i].add) {
        V u = m.c - o; double t2 = dot(u, d), r2 = m.br + m.v[25] + 1.0;
        if (m.type == 4 || dot(u, u) - t2 * t2 <= r2 * r2) act.push_back(&m);
      }
      if ((int)act.size() > a) near_.push_back({&gs[i], i, a, (int)act.size()});
    }
  };
  auto map = [&](V p, int* gi) {
    double d = 1e9; int b = -1;
    for (int i = 0; i < (int)near_.size(); i++) {
      const Group& g = *near_[i].g;
      double lb = len(p - g.c) - g.br;
      if (lb > d) continue;
      if (lb > 6) { if (lb < d) { d = lb; b = i; } continue; }
      double e = gdist(near_[i], act.data(), p, nullptr);
      if (e < d) { d = e; b = i; }
    }
    if (gi) *gi = b;
    return d;
  };
  const double FAR = 160;
  // 画面からの光は全部おなじ向きなので、横1列ごとに、かかる組と形を先に選んでおく
  struct Flat { double x, y, r; const Prim* q; };
  struct Row { int id; double x, r; vector<Flat> ps; };
  vector<Row> all(ngroup), row;
  for (int i = 0; i < ngroup; i++) {
    all[i].id = i;
    for (auto& m : gs[i].add) all[i].ps.push_back({dot(m.c, right), dot(m.c, up), m.type == 4 ? 1e9 : m.br + m.v[25] + 1.0, &m});
  }
  for (int j = 0; j < h * ss; j++) {
   const double sy = (cam[1] - (j + 0.5) / ss) / cam[7];
   row.clear();
   for (auto& g : all) {
     if (g.ps.empty() || fabs(dot(gs[g.id].c, up) - sy) > gs[g.id].br + 0.1) continue;
     Row r{g.id, dot(gs[g.id].c, right), gs[g.id].br + 0.1, {}};
     for (auto& f : g.ps) if (fabs(f.y - sy) <= f.r) r.ps.push_back(f);
     if (!r.ps.empty()) row.push_back(r);
   }
   if (row.empty()) continue;      // out は、はじめから 0
   for (int i = 0; i < w * ss; i++) {
    double* o = out + (j * w * ss + i) * 9;
    double sx = ((i + 0.5) / ss - cam[0]) / cam[7];
    V org = right * sx + up * sy + fwd * FAR;
    double t = 0; int gi = -1; bool hit = false;
    near_.clear(); act.clear();
    for (auto& r : row) {
      if (fabs(r.x - sx) > r.r) continue;
      int a = act.size();
      for (auto& f : r.ps) if ((f.x - sx) * (f.x - sx) + (f.y - sy) * (f.y - sy) <= f.r * f.r) act.push_back(f.q);
      if ((int)act.size() > a) near_.push_back({&gs[r.id], r.id, a, (int)act.size()});
    }
    if (near_.empty()) { o[0] = 0; continue; }
    for (int s = 0; s < 130 && t < FAR * 2; s++) {
      double d = map(org - fwd * t, &gi);
      if (d < 0.03) { hit = true; break; }
      t += max(d * 0.85, 0.03);
    }
    if (!hit) { o[0] = 0; continue; }
    V p = org - fwd * t;
    int m; const double* who = prims; gdist(near_[gi], act.data(), p, &m, &who);
    const double e = 0.12;
    double dx = gdist(near_[gi], act.data(), p + V{e, 0, 0}, 0) - gdist(near_[gi], act.data(), p - V{e, 0, 0}, 0);
    double dy = gdist(near_[gi], act.data(), p + V{0, e, 0}, 0) - gdist(near_[gi], act.data(), p - V{0, e, 0}, 0);
    double dz = gdist(near_[gi], act.data(), p + V{0, 0, e}, 0) - gdist(near_[gi], act.data(), p - V{0, 0, e}, 0);
    const int id = near_[gi].id;
    V N{dx, dy, dz}; double nl = len(N); if (nl > 1e-9) N = N * (1 / nl);
    // かげ
    double sh = 1; double st = 0.8;
    pick(p, L);
    for (int s = 0; s < 26 && st < 40; s++) {
      double d = map(p + N * 0.25 + L * st, nullptr);
      if (d < 0.05) { sh = 0; break; }
      st += max(d, 0.35);
    }
    o[0] = 1; o[1] = m; o[2] = id; o[3] = FAR - t; // 手前ほど大きい
    o[4] = dot(N, right); o[5] = dot(N, up); o[6] = dot(N, fwd); o[7] = sh; o[8] = (who - prims) / P;   // [8] 何番目の形か（点の模様を、形にはりつけるため）
   }
  }
  return 0;
}
