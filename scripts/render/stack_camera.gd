class_name StackCamera
extends Node2D
## sprite stacking 用のカメラ。ワールド座標（真上から見た平面）を画面座標に変える。
## Q / E、またはマウスの右ボタンを押したまま左右に動かして回す（左クリックはアイテムを使うボタン）。

const SCREEN_CENTER := Vector2(160, 90)
## 本当の画面（640×360）は、ゲームの画面の座標（320×180）の2倍の細かさ。シーンの根と CanvasLayer をこの倍率で大きくする。
## 細かい物（主人公など）は、ボクセル1つを本当の画面の1pxで描く（StackSprite.voxel_scale = 1 / PIXEL_SCALE）。
const PIXEL_SCALE := 2

## シーンの根 root と、その子の CanvasLayer を PIXEL_SCALE 倍にする（ゲームの座標は 320×180 のまま）。
static func apply_pixel_scale(root: Node2D) -> void:
	root.scale = Vector2.ONE * PIXEL_SCALE
	for c in root.get_children():
		if c is CanvasLayer:
			c.scale = Vector2.ONE * PIXEL_SCALE
const TURN_SPEED := PI / 2  # 1秒で90°
const MOUSE_SENSITIVITY := 0.012  # 画面1pxあたりの回転量（ラジアン）

var angle: float = 0.0
var focus: Vector2 = Vector2.ZERO
## 画面の真ん中に来る高さ（px）。高台に立ったプレイヤーが画面の上に寄らないように、立っている高さに合わせる。
var focus_height: float = 0.0
## 高さの追いかけの速さ（1秒あたり、残りのこの割合だけ近づく）
const FOLLOW_HEIGHT_RATE := 6.0
## 画面のゆれ（鉄球が着いたときなど）。shake_offset だけ画面全体をずらす（本当の画面のpxにそろえる）
const SHAKE_TIME := 0.18
var shake_offset := Vector2.ZERO
var _shake_t := 0.0
var _shake_amp := 0.0
## 画面のゆれを使うか（設定。2026-11-26 独自の開発1）
var shake_enabled := true
## 今カメラを回しているか（Q/E を押している・右ドラッグした直後）。設定「カメラを回す間ゆっくり」に使う
var turning := false
var _drag_left := 0.0
## 寄り（2026-12-26、イベントシーン）。1 がふつう、2 で2倍に寄る。世界の絵（レイヤー0）は Cutscene がビューポートごと大きくし、
## 上に重ねる絵（明かり・舞うもの・感情の印）は to_view で同じだけずらす。遊んでいる間はいつも 1
var zoom := 1.0
## 右ドラッグを止めても「回している」とみなす時間（本当の秒）
const DRAG_HOLD := 0.15
## 回せないようにする（看板を読む・人と話している間。2026-11-27 ユーザーの指示）。field.gd が毎フレーム決める
var locked := false

func _process(delta: float) -> void:
	# 時間がゆっくりになっても、カメラは同じ速さで回る（本当の秒で数える）
	var real := delta / maxf(Engine.time_scale, 0.01)
	var turn := 0.0
	if not locked:
		if KeyBinds.pressed("cam_left"):  # はじめは Q（キーの割り当て、2026-11-29）
			turn -= 1.0
		if KeyBinds.pressed("cam_right"):  # はじめは E
			turn += 1.0
	angle = wrapf(angle + turn * TURN_SPEED * real, -PI, PI)
	_drag_left = maxf(0.0, _drag_left - real)
	turning = turn != 0.0 or _drag_left > 0.0
	_update_shake(real)

## 画面を amp（ゲームの座標のpx）だけ、SHAKE_TIME の間ゆらす。最初に強く、すぐ収まる。
## ゆれ方は大きさで変える（2026-11-29、桜井さんの原則 #103）：小さいゆれは縦だけ、中くらいは縦に少し横、大きいゆれは横にも。
## kind で向きを決めることもできる（鉄球の着地は縦、ぶつかる大技は横）。
enum ShakeKind { AUTO, VERTICAL, HORIZONTAL }
var _shake_axes := Vector2.ONE

func shake(amp: float, kind := ShakeKind.AUTO) -> void:
	if not shake_enabled:
		return
	if _shake_t > 0.0 and amp < _shake_amp:
		return  # 強いゆれの途中なら、弱いゆれで上書きしない
	_shake_amp = amp
	_shake_axes = shake_axes(amp, kind)
	_shake_t = SHAKE_TIME

## ゆれの向きの重み（x は横、y は縦）。
static func shake_axes(amp: float, kind := ShakeKind.AUTO) -> Vector2:
	match kind:
		ShakeKind.VERTICAL:
			return Vector2(0.2, 1.0)
		ShakeKind.HORIZONTAL:
			return Vector2(1.0, 0.3)
	if amp < 2.0:
		return Vector2(0.0, 1.0)
	if amp < 3.5:
		return Vector2(0.5, 1.0)
	return Vector2(1.0, 1.0)

## real は本当の時間（ヒットストップの間もゆれ続ける）。
func _update_shake(real: float) -> void:
	_shake_t = maxf(0.0, _shake_t - real)
	if _shake_t <= 0.0:
		shake_offset = Vector2.ZERO
		return
	var k := _shake_t / SHAKE_TIME
	var a := _shake_amp * k * k
	var flip := 1.0 if int(_shake_t * 60.0) % 2 == 0 else -1.0  # 行ったり来たり（少しだけばらつかせる）
	var v := Vector2(flip * randf_range(0.6, 1.0) * _shake_axes.x, -flip * randf_range(0.6, 1.0) * _shake_axes.y) * a
	shake_offset = (v * PIXEL_SCALE).round() / PIXEL_SCALE

func _unhandled_input(event: InputEvent) -> void:
	if locked:
		return
	if event is InputEventMouseMotion:
		if event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			angle = wrapf(angle + event.relative.x / PIXEL_SCALE * MOUSE_SENSITIVITY, -PI, PI)
			if event.relative.x != 0.0:
				_drag_left = DRAG_HOLD

## world を真ん中に、高さ height_px をなめらかに追いかける（段を登ったときに画面が跳ねないように）。
func follow(world: Vector2, height_px: float, delta: float) -> void:
	focus = world
	focus_height = lerpf(focus_height, height_px, minf(1.0, FOLLOW_HEIGHT_RATE * delta))

## world_to_screen の点が、寄っているとき（zoom）に画面のどこに見えるか。
func to_view(p: Vector2) -> Vector2:
	return SCREEN_CENTER + (p - SCREEN_CENTER) * zoom

## 平らな世界が立ち上がる（2026-12-26 の見本）。rise_from から rise_r の輪が広がり、輪の通った所から、物が飛び出す絵本のように立つ。
## ふだんは rise_r が INF で、いつも1（そのままの高さ）。
var rise_from := Vector2.ZERO
var rise_r := INF
const RISE_BAND := 110.0
## この高さ（px）までは、平らにしない（地面に段のすきまができないように、立っている地面の高さを入れる）
var rise_floor := 0.0

func rise_at(world: Vector2) -> float:
	if rise_r == INF:
		return 1.0
	var k := clampf((rise_r - world.distance_to(rise_from)) / RISE_BAND, 0.0, 1.0) - 1.0
	return 1.0 + 2.9 * k * k * k + 1.9 * k * k

func world_to_screen(world: Vector2, height_px: float) -> Vector2:
	var p := (world - focus).rotated(-angle)
	return SCREEN_CENTER + p - Vector2(0, height_px - focus_height) + shake_offset

## world_to_screen の逆。height_px の高さの面の上で、画面の点に当たるワールドの位置。
func screen_to_world(screen: Vector2, height_px: float) -> Vector2:
	return focus + (screen - shake_offset - SCREEN_CENTER + Vector2(0, height_px - focus_height)).rotated(angle)

## 画面の点に見えている地面の点。高い段から順に、その高さの面の上の点を求め、
## そこのマスがちょうどその高さなら、それが見えている地面。なければ高さ0の面の点。
func pick_ground(screen: Vector2, map: HeightMap, max_h: int) -> Vector2:
	for h in range(max_h, -1, -1):
		var w := screen_to_world(screen, h * StackSprite.LEVEL_PX)
		var c := HeightMap.world_to_cell(w)
		if map.in_bounds(c) and not map.is_void(c) and map.get_height(c) == h:
			return w
	return screen_to_world(screen, 0)

## 画面上の向き（例：上キー = Vector2.UP）をワールドの向きに変える。
func screen_dir_to_world(dir: Vector2) -> Vector2:
	return dir.rotated(angle)

## 大きいほど手前（後から描く）。
func depth_key(world: Vector2) -> float:
	return (world - focus).rotated(-angle).y
