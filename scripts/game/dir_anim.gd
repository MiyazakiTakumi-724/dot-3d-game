class_name DirAnim
extends RefCounted
## 向きごとの絵の、どのコマを見せるか（2026-12-29）。描画に依存しないので単体テストできる。
## 毎フレーム step(姿の名前, 秒) で時計を進め、pick(絵) で今のコマを取る。姿が変わると、その姿のはじめから。
## 姿：""（立つ）・"walk"（歩く。どこまで進んだか phase で決まる）・"wind"（構え）→ "hit"（当てる）→ "follow"（振り抜く）は、
## 1つの攻撃の動きを、振り出すコマと当たるコマ（DirSheet.cut）で分けたもの。ほかは、同じ名前の動き。

const WIND_MS := 80  ## 構えに入るまでのコマは、長くてもこの時間（構えの長さは技ごとに違うので、早く構えの形になる）

## 絵がないときに、代わりに使う動き
const INSTEAD := {"cast": "attack", "hurt": "idle", "sleep": "idle", "hold": "attack", "cover": "idle"}

## 歩く4コマの前の名前（輪切りの模型のころ）→ 歩く動きの、どこか
const WALK_AT := {"walk0": 0.0, "walk1": 0.25, "walk2": 0.5, "walk3": 0.75, "step_l": 0.0, "pass_l": 0.25, "step_r": 0.5, "pass_r": 0.75}

var pose := "?"
var t := 0.0
var attack := "attack"  ## 攻撃の動きの名前
var hold := false  ## 当てた姿・放った姿のまま止める（場面で、次の合図まで手を出したままにする）

func step(p: String, delta: float) -> void:
	if p != pose:
		pose = p
		t = 0.0
	else:
		t += delta

## from〜to のコマを、コマごとの時間（ミリ秒）で進めたとき、seconds 秒でどのコマか。
## 終わりまで行くと、loop のコマへ戻ってくり返す（-1 なら、さいごのコマで止まる）。
static func at(ms: PackedInt32Array, from: int, to: int, seconds: float, loop := -1, longest := 100000) -> int:
	var left := seconds * 1000.0
	for i in range(from, to + 1):
		left -= minf(ms[i], longest)
		if left < 0.0:
			return i
	if loop < 0 or loop >= to:
		return to
	var all := 0.0
	for i in range(loop, to + 1):
		all += minf(ms[i], longest)
	left = fmod(left, maxf(1.0, all))
	for i in range(loop, to + 1):
		left -= minf(ms[i], longest)
		if left < 0.0:
			return i
	return to

## 絵 s で、姿 p に使う動きの名前。
static func clip_for(s: DirSheet, p: String, attack_clip := "attack") -> String:
	var c := p
	match p:
		"":
			c = "idle"
		"wind", "hit", "follow":
			c = attack_clip
	if not s.has_clip(c):
		c = INSTEAD.get(c, "idle")
	if not s.has_clip(c):
		c = s.clips.keys()[0]
	return c

func pick(s: DirSheet, phase := 0.0) -> DirModel:
	if pose == "walk":
		var w := clip_for(s, "walk")
		return s.frame(w, int(fposmod(phase, 1.0) * s.count(w)))
	var c := clip_for(s, pose, attack)
	var ms := s.ms(c)
	var last := ms.size() - 1
	if hold and s.cut(c) != Vector2i.ZERO and not pose in ["wind", "hold"]:
		return s.frame(c, at(ms, 0 if pose == "cast" else s.cut(c).x, s.cut(c).y, t))
	if c == attack:
		var cut := s.cut(c)
		match pose:
			"wind", "hold":
				return s.frame(c, at(ms, 0, maxi(0, cut.x - 1), t, -1, WIND_MS))
			"hit", "cast":
				return s.frame(c, at(ms, cut.x, cut.y, t))
			"follow":
				return s.frame(c, at(ms, mini(cut.y + 1, last), maxi(cut.y + 1, last - 1), t))
	return s.frame(c, at(ms, 0, last, t, s.loop_from(c)))

## 時計を使わずに、姿 p を1コマで見せる（図鑑・持ち物の画面・平らな絵のもと。前の4コマの名前も使える）。
static func still(s: DirSheet, p: String, attack_clip := "attack") -> DirModel:
	if WALK_AT.has(p):
		var w := clip_for(s, "walk")
		return s.frame(w, int(WALK_AT[p] * s.count(w)))
	var c := clip_for(s, p, attack_clip)
	var last := s.count(c) - 1
	var cut := s.cut(c)
	if c == attack_clip:
		match p:
			"wind", "hold":
				return s.frame(c, maxi(0, cut.x - 1))
			"follow":
				return s.frame(c, mini(cut.y + 1, last))
	if cut != Vector2i.ZERO:
		return s.frame(c, cut.y)
	var from := s.loop_from(c)
	return s.frame(c, from if from >= 0 else last)
