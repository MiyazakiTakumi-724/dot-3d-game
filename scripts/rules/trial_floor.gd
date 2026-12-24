class_name TrialFloor
extends RefCounted
## 試練の階段（Trial）の1つの階（2026-12-24）【提案】。docs/superpowers/specs/2026-12-24-replay-and-debug.md。
## 種（seed）と階の数から、いつも同じ部屋を作る。形は9種類で、どれも高低差がある。
## どこへ下りても、段差1つずつで入口まで歩いて戻れる（_connect が、足りない段を足す。test_trial.gd が確かめる）。

const EMPTY := -1  ## 島の外
const PIT := -2    ## 奈落（落ちると いのちが減って、足場に戻る）
const SAFE := 5    ## 入口からこのマス数以内には、敵を置かない
const GAP := 2.5   ## 敵どうしの間（マス）
const LAYOUTS := ["plateaus", "bowl", "mound", "islands", "terraces", "cross", "canyon", "tide", "columns"]
const ARENA := "arena"  ## ぬしの間

## 撃つ敵・投げる敵（高い所に置く）
const RANGED := [EnemyKind.Kind.SHOOTER, EnemyKind.Kind.LOBBER, EnemyKind.Kind.MAGE]

var area: AreaDef
var start := Vector2i.ZERO
var goal := Vector2i.ZERO
var lamps: Array[Vector2i] = []
var tide: Array = []  ## 溶岩の満ち引き（ShrineTide の形）。なければ空
var layout := ""

var _n := 15
var _h := {}  # マス → 高さ（EMPTY・PIT も）
var _o := {}  # マス → 物の文字
var _rng := RandomNumberGenerator.new()

## 階を作る。kinds は置く敵の種類（レベルは level）、boss はぬしの名前（空ならいない）。
static func make(rng_seed: int, floor_no: int, kinds: Array, level: int, boss := "") -> TrialFloor:
	for attempt in 40:
		var t := TrialFloor.new()
		t._rng.seed = hash([rng_seed, floor_no, attempt])
		t.layout = ARENA if boss != "" else _order(rng_seed, floor_no)[floor_no % LAYOUTS.size()]
		if attempt >= 30:
			t.layout = "columns" if boss == "" else ARENA  # 作れない形が続いたら、いちばん素直な形
		if t._build(floor_no, kinds, level, boss):
			return t
	push_error("試練の階段の %d階を作れない（種 %d）" % [floor_no, rng_seed])
	return null

## 形の並び：9階ごとに、9種類がちょうど1回ずつ出る（同じ形が続かない）。
static func _order(rng_seed: int, floor_no: int) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = hash([rng_seed, "order", floor_no / LAYOUTS.size()])
	var out := LAYOUTS.duplicate()
	for i in range(out.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var x: String = out[i]
		out[i] = out[j]
		out[j] = x
	return out

func _build(floor_no: int, kinds: Array, level: int, boss: String) -> bool:
	_n = 19 if boss != "" else 15 + 2 * mini(2, floor_no / 8)
	for y in _n:
		for x in _n:
			_h[Vector2i(x, y)] = 1
	call("_make_" + layout)
	_cut_corners()
	start = Vector2i(_n / 2, _n - 2)
	goal = Vector2i(_n / 2, 2)
	_flatten(start, 1)
	_flatten(goal, 1)
	if not _connect():
		return false
	_put_lamps()
	_put_rocks()
	var reach := walkable(start)
	if not reach.has(goal) or reach.size() < 60:
		return false
	for c in _h:
		if _h[c] >= 0 and not _o.has(c) and not reach.has(c):
			return false  # 行けない床は残さない
	return _put_enemies(reach, kinds, level, boss, floor_no)

# ---------------------------------------------------------------- 形

func _rect(x0: int, y0: int, w: int, h: int, v: int) -> void:
	for y in range(maxi(0, y0), mini(_n, y0 + h)):
		for x in range(maxi(0, x0), mini(_n, x0 + w)):
			_h[Vector2i(x, y)] = v

func _ri(a: int, b: int) -> int:
	return _rng.randi_range(a, b)

## 台地：平らな床に、高い台地がいくつか。
func _make_plateaus() -> void:
	for i in _ri(3, 4):
		var w := _ri(3, 6)
		var d := _ri(3, 5)
		var x := _ri(1, _n - w - 1)
		var y := _ri(3, _n - d - 4)
		_rect(x, y, w, d, 2)
		if i < 2:
			_rect(x + 1, y + 1, maxi(1, w - 2), maxi(1, d - 2), 3)

## すり鉢：ふちが高く、真ん中が低い。真ん中に見張り台。
func _make_bowl() -> void:
	for c in _h:
		_h[c] = clampi(3 - _ring(c) / 2, 1, 3)
	var m := _n / 2
	var s := _ri(1, 2)
	_rect(m - s + 1, m - s + 1, 2 * s - 1, 2 * s - 1, 3)

## 山：真ん中ほど高い。
func _make_mound() -> void:
	for c in _h:
		_h[c] = clampi(_ring(c) / 2 + 1, 1, 4)

## 浮き島：奈落の上に島がいくつか、細い道でつながる。
func _make_islands() -> void:
	for c in _h:
		_h[c] = PIT
	var spots: Array[Vector2i] = []
	var step := (_n - 3) / 3
	for gy in 3:
		for gx in 3:
			spots.append(Vector2i(1 + gx * step + step / 2 + _ri(-1, 1), 2 + gy * step + step / 2 + _ri(-1, 1)))
	var used: Array[Vector2i] = [Vector2i(_n / 2, _n - 2), Vector2i(_n / 2, 2)]
	for i in spots.size():
		if _rng.randf() < 0.78:
			used.append(spots[i])
	for i in range(1, used.size()):  # 近い島と道でつなぐ
		var best := 0
		for j in i:
			if used[j].distance_squared_to(used[i]) < used[best].distance_squared_to(used[i]):
				best = j
		_path(used[best], used[i], _ri(1, 2))
	for i in range(2, used.size()):
		var v := _ri(1, 3)
		_rect(used[i].x - 1 - _ri(0, 1), used[i].y - 1, 4, 3, v)

## a から b へ、2マス幅の曲がった道。
func _path(a: Vector2i, b: Vector2i, v: int) -> void:
	var c := a
	var first_x := _rng.randf() < 0.5
	for turn in 2:
		var along_x := first_x == (turn == 0)
		while (c.x != b.x) if along_x else (c.y != b.y):
			_rect(c.x, c.y, 2, 2, v)
			if along_x:
				c.x += signi(b.x - c.x)
			else:
				c.y += signi(b.y - c.y)
	_rect(b.x, b.y, 2, 2, v)

## 段々：奥へ行くほど高い。ところどころに切り通し。
func _make_terraces() -> void:
	var flip := _rng.randf() < 0.3  # ときどき、手前が高く奥が低い
	for c in _h:
		var y: int = c.y if flip else _n - 1 - c.y
		_h[c] = clampi(1 + (y - 2) / 4, 1, 4)
	for i in _ri(2, 3):
		_rect(_ri(1, _n - 4), _ri(3, _n - 6), 3, _ri(3, 5), _ri(1, 4))

## 十字の谷：四すみに奈落。真ん中に高い台。
func _make_cross() -> void:
	var arm := _ri(2, 3)
	var m := _n / 2
	for c: Vector2i in _h:
		var d := (c - Vector2i(m, m)).abs()
		var edge: int = mini(mini(c.x, c.y), mini(_n - 1 - c.x, _n - 1 - c.y))
		if d.x > arm and d.y > arm and edge > 1:
			_h[c] = PIT
		elif edge <= 1:
			_h[c] = 2
	_rect(m - 2, m - 2, 5, 5, 2)
	_rect(m - 1, m - 1, 3, 3, 3)

## 谷間：左右が高く、真ん中が低い道。上を渡る尾根が1本。
func _make_canyon() -> void:
	var a := _ri(3, 5)
	var b := _ri(3, 5)
	_rect(0, 0, a, _n, 3)
	_rect(_n - b, 0, b, _n, 3)
	_rect(a, 0, 1, _n, 2 if _rng.randf() < 0.5 else 3)
	var y := _ri(5, _n - 7)
	_rect(0, y, _n, 2, 3)
	_rect(_ri(a + 1, _n - b - 3), y, 2, 2, 1)  # 尾根の切れ目
	_rect(_n / 2 - 2, 0, 5, 3, 1)

## 溶岩の間：低い床は、ときどき溶岩に沈む。
func _make_tide() -> void:
	for c in _h:
		_h[c] = 0
	_rect(0, _n - 4, _n, 4, 2)
	_rect(0, 0, _n, 4, 2)
	for i in _ri(4, 5):
		var w := _ri(2, 4)
		var d := _ri(2, 3)
		_rect(_ri(0, _n - w), _ri(5, _n - d - 5), w, d, _ri(2, 3))
	tide = [[0, 6.0], [1, 1.2], [2, 3.0], [1, 1.2]]

## 柱の間：柱が立ちならび、低い台が2つ。
func _make_columns() -> void:
	_rect(_ri(1, 3), _ri(4, 6), 4, 4, 2)
	_rect(_n - _ri(5, 7), _ri(6, _n - 8), 4, 4, 2)
	for y in range(4, _n - 4, 3):
		for x in range(2, _n - 2, 3):
			if _rng.randf() < 0.55:
				_o[Vector2i(x, y)] = "I"

## ぬしの間：広い床と、まわりの高い段。
func _make_arena() -> void:
	for c in _h:
		_h[c] = 2 if _ring(c) <= 1 else 1
	for k in 4:
		var x := 4 if k % 2 == 0 else _n - 6
		var y := 5 if k < 2 else _n - 8
		_rect(x, y, 2, 2, 2)

## ふちからの距離。
func _ring(c: Vector2i) -> int:
	return mini(mini(c.x, c.y), mini(_n - 1 - c.x, _n - 1 - c.y))

func _cut_corners() -> void:
	for k in 4:
		var s := _ri(1, 4)
		for y in s:
			for x in s - y:
				_h[Vector2i(x if k % 2 == 0 else _n - 1 - x, y if k < 2 else _n - 1 - y)] = EMPTY

## 入口・出口のまわりを、同じ高さの床にする。
func _flatten(at: Vector2i, r: int) -> void:
	var v: int = maxi(1, _h.get(at, 1))
	if not tide.is_empty():
		v = 2
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var c := at + Vector2i(dx, dy)
			if _h.has(c):
				_h[c] = v
				_o.erase(c)

# ---------------------------------------------------------------- つなぐ

## from から、段差1つずつで行き来できるマス（奈落・島の外・物のあるマスは通れない）。
func walkable(from: Vector2i) -> Dictionary:
	var out := {from: true}
	var queue: Array[Vector2i] = [from]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var n: Vector2i = c + d
			if out.has(n) or not _floor(n) or absi(_h[n] - _h[c]) > 1:
				continue
			out[n] = true
			queue.append(n)
	return out

func _floor(c: Vector2i) -> bool:
	return _h.get(c, EMPTY) >= 0 and not _o.has(c)

## 行き来できないマスがなくなるまで、低い方を1段ずつ上げて段を作る。離れた島は消す。
func _connect() -> bool:
	for i in 400:
		var reach := walkable(start)
		var best: Array = []
		var left := 0
		for c: Vector2i in _h:
			if not _floor(c) or reach.has(c):
				continue
			left += 1
			for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				var r: Vector2i = c + d
				if not reach.has(r):
					continue
				var low: Vector2i = r if _h[r] < _h[c] else c
				if low == r and not _can_raise(r, reach):
					continue
				var gap := absi(_h[r] - _h[c])
				var key := gap * 1000 + _rng.randi_range(0, 999)
				if best.is_empty() or key < best[0]:
					best = [key, low]
		if left == 0:
			return true
		if best.is_empty():  # つながりようのない離れ島：奈落か、島の外にする
			for c: Vector2i in _h.keys():
				if _floor(c) and not reach.has(c):
					_h[c] = PIT if _ring(c) > 0 else EMPTY
			continue
		_h[best[1]] += 1
	return false

## 1段上げても、となりの行ける床から登れるか（入口は上げない）。
func _can_raise(c: Vector2i, reach: Dictionary) -> bool:
	if maxi(absi(c.x - start.x), absi(c.y - start.y)) <= 1:
		return false
	for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		var n: Vector2i = c + d
		if reach.has(n) and _h[n] >= _h[c] and _h[n] <= _h[c] + 2:
			return true
	return false

# ---------------------------------------------------------------- 物と敵

## ぬしの立つマス。
func boss_at() -> Vector2i:
	return Vector2i(_n / 2, _n / 2 - 2)

func _put_lamps() -> void:
	var tries: Array[Vector2i] = [start + Vector2i(-2, 0), start + Vector2i(2, 0), goal + Vector2i(-2, 0), goal + Vector2i(2, 0)]
	for i in 24:
		tries.append(Vector2i(_ri(1, _n - 2), _ri(3, _n - 5)))
	for c in tries:
		if layout == ARENA and c.distance_to(boss_at()) < 4.0:
			continue  # ぬしの立つ所には置かない（宝箱の王が明かりの台と重なっていた）
		if lamps.size() < 6 and _floor(c) and lamps.all(func(l): return l.distance_to(c) >= 4.0) and _can_block(c):
			_o[c] = "lamp"
			lamps.append(c)

func _put_rocks() -> void:
	if layout in ["columns", "islands", ARENA]:
		return
	for i in _ri(1, 4):
		var c := Vector2i(_ri(2, _n - 3), _ri(4, _n - 5))
		if _floor(c) and _can_block(c):
			_o[c] = "R"

## そのマスをふさいでも、ほかの床へみな行けるか。
func _can_block(c: Vector2i) -> bool:
	if maxi(absi(c.x - start.x), absi(c.y - start.y)) <= 1 or maxi(absi(c.x - goal.x), absi(c.y - goal.y)) <= 1:
		return false
	var before := walkable(start).size()
	_o[c] = "x"
	var ok := walkable(start).size() == before - 1
	_o.erase(c)
	return ok

func _put_enemies(reach: Dictionary, kinds: Array, level: int, boss: String, floor_no: int) -> bool:
	var cells: Array[Vector2i] = []
	for c: Vector2i in reach:
		if maxi(absi(c.x - start.x), absi(c.y - start.y)) > SAFE and (tide.is_empty() or _h[c] >= 2) and c != goal:
			cells.append(c)
	var list := []
	var taken: Array[Vector2i] = []
	var boss_cell := boss_at()
	if boss != "":
		taken.append(boss_cell)
	for k in kinds:
		var free := cells.filter(func(c): return taken.all(func(t): return Vector2(t).distance_to(Vector2(c)) >= GAP))
		if free.is_empty():
			return false
		if k in RANGED:
			var top := 0
			for c in free:
				top = maxi(top, _h[c])
			free = free.filter(func(c): return _h[c] == top)
		var at: Vector2i = free[_ri(0, free.size() - 1)]
		taken.append(at)
		list.append([at, Vector2.DOWN if _rng.randf() < 0.5 else Vector2.RIGHT, k, level])
	area = AreaDef.new()
	area.id = Trial.area_id(floor_no)
	area.title = "%d階" % floor_no
	area.region = Trial.NAME
	area.theme = Trial.theme(floor_no) if tide.is_empty() else "lava"
	area.open_flat = true
	area.enemies = list
	if boss != "":
		if boss == "双子":
			area.bosses = [[boss_cell + Vector2i(-2, 0), "双子（左）", Color.WHITE], [boss_cell + Vector2i(2, 0), "双子（右）", Color.WHITE]]
		else:
			area.bosses = [[boss_cell, boss, Color.WHITE]]
	for y in _n:
		var hs := ""
		var os := ""
		for x in _n:
			var c := Vector2i(x, y)
			var v: int = _h[c]
			hs += "." if v == EMPTY else ("0" if v == PIT else str(v))
			var o: String = _o.get(c, ".")
			os += "_" if v == PIT else ("." if o == "lamp" else o)
		area.heights.append(hs)
		area.objects.append(os)
	return true
