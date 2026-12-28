class_name Thief
extends RefCounted
## 宝をかついで逃げる小鬼（Gimmick.Kind.THIEF、2026-12-29）【提案】。主人公が近づくと逃げ、しばらく走ると息が切れて止まる。
## 主人公より少し速いが、1段しか登り降りできない。主人公は3段まで飛び降りられるので、高い所から先回りするとつかまえられる。
## 矢と魔法は身をかわす。鉄球・剣・爆弾か、体でさわるとつかまる。

enum State { WAIT, RUN, PANT, CAUGHT }

const SPEED := 72.0      ## px/秒（主人公は60）
const SIGHT := 62.0      ## これより近づかれると逃げる
const RUN_TIME := 2.2
const PANT_TIME := 1.0   ## 息を切らして止まっている秒（ただ追うだけだと、2回目に息が切れたところでつかまる：6秒ほど）
const THINK := 0.35      ## 逃げる先を選び直す秒
const RANGE := 9         ## 巣からこのマス数までしか離れない
const CATCH := 11.0      ## さわってつかまる距離
const BODY := 6.0

var map: HeightMap
var home := Vector2i.ZERO
var pos := Vector2.ZERO
var height := 0
var state := State.WAIT
var facing := Vector2.DOWN
## 入らないマス（出口・仕掛け）
var forbidden := {}
var _run := 0.0
var _rest := 0.0
var _think := 0.0
var _path: Array[Vector2i] = []

func _init(m: HeightMap, cell_at: Vector2i) -> void:
	map = m
	home = cell_at
	pos = HeightMap.cell_center(cell_at)
	height = m.get_height(cell_at)

func cell() -> Vector2i:
	return HeightMap.world_to_cell(pos)

func moving() -> bool:
	return state == State.RUN and not _path.is_empty()

func catch_it() -> void:
	state = State.CAUGHT
	_path.clear()

func update(delta: float, hero: Vector2, _hero_h: int) -> void:
	match state:
		State.CAUGHT:
			return
		State.PANT:
			_rest -= delta
			if _rest <= 0.0:
				state = State.WAIT
			return
		State.WAIT:
			if hero.distance_to(pos) > SIGHT:
				facing = (hero - pos).normalized() if hero.distance_to(pos) < SIGHT * 2.0 else facing
				return
			state = State.RUN
			_run = RUN_TIME
			_think = 0.0
	_run -= delta
	_think -= delta
	if _run <= 0.0:
		state = State.PANT
		_rest = PANT_TIME
		_path.clear()
		return
	if _think <= 0.0:
		_think = THINK
		if hero.distance_to(pos) < SIGHT * 2.2:
			_path = _flee(hero)
	_walk(SPEED * delta)
	if _path.is_empty() and hero.distance_to(pos) > SIGHT * 1.6:
		state = State.WAIT  # 十分にはなれた

func _walk(left: float) -> void:
	while left > 0.0 and not _path.is_empty():
		var next := _path[0]
		if next != cell() and not _open(cell(), next):
			_path.clear()
			_think = 0.0
			return
		var to := HeightMap.cell_center(next)
		var d := to - pos
		if d.length() > 0.01:
			facing = d.normalized()
		var go := minf(left, d.length())
		pos += facing * go if d.length() > 0.01 else Vector2.ZERO
		left -= maxf(go, 0.01)
		height = map.get_height(cell())
		if pos.distance_to(to) < 0.05:
			pos = to
			_path.pop_front()

func _open(from: Vector2i, c: Vector2i) -> bool:
	return HeightPath.open(map, c, forbidden) and absi(map.get_height(c) - map.get_height(from)) <= 1 \
			and maxi(absi(c.x - home.x), absi(c.y - home.y)) <= RANGE

## 主人公から逃げる道。行けるマスのうち、主人公から遠く、途中で主人公のそばを通らない所へ。
func _flee(hero: Vector2) -> Array[Vector2i]:
	var start := cell()
	var prev := {start: start}
	var steps := {start: 0}
	var q: Array[Vector2i] = [start]
	var best := start
	var best_score := pos.distance_to(hero)
	var i := 0
	while i < q.size():
		var c := q[i]
		i += 1
		for d in HeightPath.DIRS:
			var n: Vector2i = c + d
			if prev.has(n) or not _open(c, n):
				continue
			var gap := HeightMap.cell_center(n).distance_to(hero)
			if gap < minf(26.0, pos.distance_to(hero) - 2.0):
				continue  # つかまる所は通らない
			prev[n] = c
			steps[n] = steps[c] + 1
			q.append(n)
			var score: float = minf(gap, SIGHT * 2.5) - int(steps[n]) * 2.5
			if score > best_score:
				best_score = score
				best = n
	var out: Array[Vector2i] = []
	while best != start:
		out.push_front(best)
		best = prev[best]
	return out

func touched(p: Vector2, h: int) -> bool:
	return state != State.CAUGHT and h == height and p.distance_to(pos) <= CATCH

func hit_by_ball(land: Vector2, h: int, radius: float) -> bool:
	return state != State.CAUGHT and absi(h - height) <= 1 and land.distance_to(pos) <= radius + BODY
