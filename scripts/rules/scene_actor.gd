class_name SceneActor
extends RefCounted
## イベントシーン（2026-12-22）に出る人物1人ぶんの動き。歩く・向く・はねる・しゃがむ・ふるえる・浮く。
## 描画に依存しないので単体テストできる。絵は ActorSprite が描く。
## 位置はワールドの px、段は地図の高さ。段を上り下りするときは、高さの差を少しずつ詰めて段差をまたいで見せる。

const WALK := 38.0  ## ふつうに歩く速さ（px/秒）
const RUN := 78.0
const SLOW := 20.0
const STEP_PX := 5.0  ## 足を1回出すあいだに進む距離
const HOP_TIME := 0.24  ## 1回はねる時間
const HOP_PX := 5.0
const TURN_RATE := 14.0  ## 向きを変えるなめらかさ
const LEVEL_PX := 8.0

const WALK_POSES := ["step_l", "pass_l", "step_r", "pass_r"]

var id := ""
var look := ""
var pos := Vector2.ZERO
var height := 0
## 向いている向き（ワールド）と、描く向き（なめらかに追いかける）
var facing := Vector2.DOWN
var shown_facing := Vector2.DOWN
## 止まっているときの姿（"" 立つ・kneel ひざをつく・down 倒れる・raise 手を上げる・reach 手を出す・目の開き方など）
var pose := ""
var hidden := false
var alpha := 1.0
## 浮いている高さ（px。目・まぼろし）。ゆっくり上下にゆれる
var float_px := 0.0
var _path: Array[Vector2] = []
var _speed := WALK
var _walked := 0.0
var _hops := 0
var _hop_t := 0.0
var _shiver_t := 0.0
var _step_lift := 0.0
var _drive_steps := 0
var _t := 0.0
## このフレームに足を着いたか（足音）
var stepped := false
## 自分で歩かせている（遊ぶ人がキーで動かす場面。2026-12-26）
var driven := false
## 場面が わざと決めた向きか（次に だれかが話すまで、聞く人として向きを変えない。SceneListen）
var held := false
## だれが話しても向きを変えない人（壁の外にいる・背中を向けて こらえている、など。場面の手 ["still", id の並び]）
var still := false
## 目で追っている相手（SceneListen.watch。いなければ null）
var watching: SceneActor = null

static func center(cell: Vector2) -> Vector2:
	return (cell + Vector2(0.5, 0.5)) * HeightMap.CELL_PX

## from から to への道（ワールドの点の並び）。まっすぐ行けなければ回り道をさがす。道がなければまっすぐ。
static func plan(map: HeightMap, from: Vector2, to: Vector2) -> Array[Vector2]:
	var out: Array[Vector2] = []
	if map == null or HeightPath.straight(map, from, to, 1):
		out.append(to)
		return out
	for c in HeightPath.find(map, HeightMap.world_to_cell(from), HeightMap.world_to_cell(to), 1, 3):
		out.append(HeightMap.cell_center(c))
	if not out.is_empty():
		out.pop_back()
	out.append(to)
	return out

func place(p: Vector2, map: HeightMap) -> void:
	pos = p
	_path.clear()
	_step_lift = 0.0
	if map != null:
		height = map.get_height(HeightMap.world_to_cell(p))

func go(path: Array[Vector2], speed := WALK) -> void:
	driven = false
	_path = path.duplicate()
	_speed = speed
	if pose in ["kneel", "down"]:
		pose = ""

func is_walking() -> bool:
	return driven or not _path.is_empty()

## 遊ぶ人が動かしたあとの場所へ移す（足を出し、段もまたぐ）。次の update の前に毎フレーム呼ぶ。止まったら歩くのをやめる。
func drive(to: Vector2, map: HeightMap) -> void:
	var by := to - pos
	driven = by.length_squared() > 0.0001
	if not driven:
		return
	face(by)
	_drive_steps = int((_walked + by.length()) / STEP_PX) - int(_walked / STEP_PX)
	_walked += by.length()
	pos = to
	_climb_to(map)

func _climb_to(map: HeightMap) -> void:
	if map == null:
		return
	var h := map.get_height(HeightMap.world_to_cell(pos))
	if h != height:
		_step_lift += (height - h) * LEVEL_PX
		height = h

## 道の終わりへ一気に移る（とばしたとき）。
func arrive(map: HeightMap) -> void:
	if _path.is_empty():
		return
	var last: Vector2 = _path.back()
	var before: Vector2 = _path[-2] if _path.size() > 1 else pos
	if last.distance_to(before) > 0.5:
		face(last - before)
	place(last, map)

func face(dir: Vector2) -> void:
	if dir.length_squared() > 0.0001:
		facing = dir.normalized()

func hop(times := 1) -> void:
	_hops = times
	_hop_t = 0.0

func is_hopping() -> bool:
	return _hops > 0

func shiver(seconds: float) -> void:
	_shiver_t = seconds

func update(delta: float, map: HeightMap) -> void:
	_t += delta
	stepped = false
	_shiver_t = maxf(0.0, _shiver_t - delta)
	if _hops > 0:
		_hop_t += delta
		if _hop_t >= HOP_TIME:
			_hop_t -= HOP_TIME
			_hops -= 1
			if _hops <= 0:
				_hop_t = 0.0
	var left := _speed * delta
	while left > 0.0 and not _path.is_empty():
		var to: Vector2 = _path[0] - pos
		var d := to.length()
		if d > 0.01:
			face(to)
		var before := int(_walked / STEP_PX)
		if d <= left:
			pos = _path.pop_front()
			_walked += d
			left -= d
		else:
			pos += to / d * left
			_walked += left
			left = 0.0
		if int(_walked / STEP_PX) != before and int(_walked / STEP_PX) % 2 == 0:
			stepped = true
		_climb_to(map)
	if _drive_steps > 0:
		_drive_steps = 0
		stepped = int(_walked / STEP_PX) % 2 == 0
	if not is_walking():
		_walked = 0.0
	_step_lift = move_toward(_step_lift, 0.0, delta * maxf(70.0, absf(_step_lift) * 9.0))
	shown_facing = Vector2.from_angle(lerp_angle(shown_facing.angle(), facing.angle(), minf(1.0, TURN_RATE * delta)))

## 歩いた距離（px。止まると0に戻る）。歩く絵の、どのコマかを決める。
func walked() -> float:
	return _walked

## 今の姿（歩いていれば足を出す）。
func shown_pose() -> String:
	if is_walking():
		return WALK_POSES[int(_walked / STEP_PX) % 4]
	return pose

## 地面からの浮き（px）。
func lift() -> float:
	var up := _step_lift
	if _hops > 0:
		up += HOP_PX * sin(PI * _hop_t / HOP_TIME)
	if float_px > 0.0:
		up += float_px + 1.5 * sin(_t * 1.8)
	return up

## 横のふるえ（px）。
func jitter() -> float:
	return (0.75 if int(_t * 30.0) % 2 == 0 else -0.75) if _shiver_t > 0.0 else 0.0
