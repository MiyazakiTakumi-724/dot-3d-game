class_name DirAnim
extends RefCounted
## 向きごとの絵の、どのコマを見せるか（2026-12-29）。描画に依存しないので単体テストできる。
## 毎フレーム step(姿の名前, 秒) で時計を進め、pick(絵) で今のコマを取る。姿が変わると、その姿のはじめから。
## 姿：""（立つ）・"walk"（歩く。どこまで進んだか phase で決まる）・"wind"（構え）→ "hit"（当てる）→ "follow"（振り抜く）は、
## 1つの攻撃の動きを、振り出すコマと当たるコマ（DirSheet.cut）で分けたもの。ほかは、同じ名前の動き。

const WIND_MS := 80  ## 構えに入るまでのコマは、長くてもこの時間（構えの長さは技ごとに違うので、早く構えの形になる）

## 絵がないときに、代わりに使う動き
const INSTEAD := {"cast": "attack", "hurt": "idle", "sleep": "idle"}

var pose := "?"
var t := 0.0
var attack := "attack"  ## 攻撃の動きの名前（剣の連続攻撃などで変える）

func step(p: String, delta: float) -> void:
	if p != pose:
		pose = p
		t = 0.0
	else:
		t += delta

## from〜to のコマを、コマごとの時間（ミリ秒）で進めたとき、seconds 秒でどのコマか。loop でなければ、さいごのコマで止まる。
static func at(ms: PackedInt32Array, from: int, to: int, seconds: float, loop := false, longest := 100000) -> int:
	var left := seconds * 1000.0
	if loop:
		var all := 0.0
		for i in range(from, to + 1):
			all += minf(ms[i], longest)
		left = fmod(left, maxf(1.0, all))
	for i in range(from, to + 1):
		left -= minf(ms[i], longest)
		if left < 0.0:
			return i
	return to

func pick(s: DirSheet, phase := 0.0) -> DirModel:
	var c := pose
	match pose:
		"":
			c = "idle"
		"walk":
			var w := "walk" if s.has_clip("walk") else "idle"
			return s.frame(w, int(fposmod(phase, 1.0) * s.count(w)))
		"wind", "hit", "follow":
			c = attack
	if not s.has_clip(c):
		c = INSTEAD.get(c, "idle")
	if not s.has_clip(c):
		c = s.clips.keys()[0]
	var ms := s.ms(c)
	var last := ms.size() - 1
	if c == attack:
		var cut := s.cut(c)
		match pose:
			"wind":
				return s.frame(c, at(ms, 0, maxi(0, cut.x - 1), t, false, WIND_MS))
			"hit", "cast":
				return s.frame(c, at(ms, cut.x, cut.y, t))
			"follow":
				return s.frame(c, at(ms, mini(cut.y + 1, last), maxi(cut.y + 1, last - 1), t))
	return s.frame(c, at(ms, 0, last, t, c == "idle" or s.clips[c].get("loop", false)))
