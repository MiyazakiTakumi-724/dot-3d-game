class_name HeartLights
extends Node2D
## 人の心や、大切にされたものの、小さな灯り（2026-12-26 夜、「こころ灯り」）。胸のあたりに、あたたかい点がゆっくり息をするようにともる。
## 場面（SceneOverlay）は draw_one だけを使う。遊んでいる画面では、field.gd が1つ置き、FieldLight が光らせる物を決める。

const W := 0.5  ## 本当の画面の1px
const OUT := Color(1.0, 0.72, 0.3)
const MID := Color(1.0, 0.84, 0.46)
const CORE := Color(1.0, 0.98, 0.86)
const CHEST := 0.42  ## 背の高さのどこにともるか

var camera: StackCamera
## 光っている物 [StackSprite, 足元からの高さpx, 強さ, のこりの秒（INF はずっと）]
var _list: Array = []
var _t := 0.0

func _ready() -> void:
	z_index = 4000  # 人の体のうしろに かくれない（心の灯りなので、どの向きからも見える）

func clear() -> void:
	_list.clear()
	queue_redraw()

func size() -> int:
	return _list.size()

func has(s: StackSprite) -> bool:
	return _list.any(func(e): return e[0] == s)

## s の足元から h px の所に、sec 秒ともす。もう ともっていれば、時間をのばす。
func light(s: StackSprite, h: float, k := 1.0, sec := INF) -> void:
	for e in _list:
		if e[0] == s:
			e[1] = h
			e[2] = k
			e[3] = sec
			return
	_list.append([s, h, k, sec])

func _process(delta: float) -> void:
	if _list.is_empty():
		return
	_t += delta
	for e in _list.duplicate():
		e[3] -= delta
		if e[3] <= 0.0 or not is_instance_valid(e[0]):
			_list.erase(e)
	queue_redraw()

func _draw() -> void:
	if camera == null:
		return
	for e in _list:
		if not is_instance_valid(e[0]):
			continue
		var s: StackSprite = e[0]
		if s.force_hidden:
			continue
		var p := camera.world_to_screen(s.world_pos, s.base_height * StackSprite.LEVEL_PX + s.lift_px + float(e[1]))
		draw_one(self, p, float(e[2]) * minf(1.0, float(e[3]) * 2.0), _t + s.world_pos.x * 0.13)

## 立っている人の胸の高さ（足元から px）。
static func chest_of(s: StackSprite) -> float:
	var ne := s.model().non_empty()
	return (ne[-1] if not ne.is_empty() else 30) * s.voxel_scale * CHEST

## 灯りを1つ描く。k は強さ（0〜1）、t はゆれるための秒、zoom は寄っているときの大きさ。
static func draw_one(ci: CanvasItem, at: Vector2, k: float, t: float, zoom := 1.0) -> void:
	if k <= 0.01:
		return
	var p := (at / W).round() * W
	var breath := 0.86 + 0.14 * sin(t * 2.6)
	for ring in [[9.0, OUT, 0.13], [6.5, OUT, 0.17], [4.2, MID, 0.26], [2.6, MID, 0.45]]:
		_disc(ci, p, ring[0] * zoom * breath * (0.6 + 0.4 * k), Color(ring[1], ring[2] * k))
	var r := 1.5 * zoom
	ci.draw_rect(Rect2(p - Vector2(r, r * 0.5), Vector2(r * 2.0, r)), Color(CORE, k))
	ci.draw_rect(Rect2(p - Vector2(r * 0.5, r), Vector2(r, r * 2.0)), Color(CORE, k))

## ふちが点で欠けた丸（横の線を重ねる。ほかの光と同じ、ドット絵の丸）
static func _disc(ci: CanvasItem, p: Vector2, r: float, c: Color) -> void:
	var n := int(ceilf(r / W))
	for i in range(-n, n):
		var y := (i + 0.5) * W
		var w := roundf(sqrt(maxf(0.0, r * r - y * y)) / W) * W
		if w > 0.0:
			ci.draw_rect(Rect2(p + Vector2(-w, i * W), Vector2(w * 2.0, W)), c)
