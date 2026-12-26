class_name FlatCard
extends Node2D
## 平らな絵の場面を写した、1枚の板（2026-12-26 の見本）。angle を回すと、絵が細くなって、うすい板だと分かる。

const EYE := 300.0  ## 目から板までの遠さ（小さいほど、回したときの大きさの差が強い）
const STRIPS := 160
const EDGE := Color("f0e2c4")

var stage: FlatMap
var angle := 0.0
var size_k := 1.0  ## 板の大きさ（1 で画面いっぱい）
var lens := 0.0  ## ブライトの目ごしに見ている（まわりが目の形に暗い）
var tint := 0.0  ## ブライトの色（むらさきだけの世界）
var grade := Color.WHITE  ## 夕ぐれ・夜・火の色
var hole := 0.0  ## 立体に変わっていく丸い穴の大きさ
var hole_at := Vector2(160, 90)
var _view: SubViewport
var _mat: ShaderMaterial
var _edge: Node2D  ## 板のふち（絵の色を変えるシェーダーをかけない）
var _pts: Array = []

func _init() -> void:
	_view = SubViewport.new()
	_view.size = Vector2i(320, 180)
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_view.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(_view)
	stage = FlatMap.new()
	_view.add_child(stage)
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://scripts/render/flat_card.gdshader")
	material = _mat
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_edge = Node2D.new()
	_edge.draw.connect(_draw_edge)
	add_child(_edge)

func update(delta: float) -> void:
	stage.update(delta)
	_mat.set_shader_parameter("lens", lens)
	_mat.set_shader_parameter("tint", tint)
	_mat.set_shader_parameter("grade", Vector3(grade.r, grade.g, grade.b))
	_mat.set_shader_parameter("hole", hole)
	_mat.set_shader_parameter("hole_at", hole_at)
	queue_redraw()
	_edge.queue_redraw()

func _draw() -> void:
	var tex := _view.get_texture()
	var c := StackCamera.SCREEN_CENTER
	_pts = []
	if absf(angle) < 0.001 and size_k >= 0.999:
		draw_texture_rect(tex, Rect2(0, 0, 320, 180), false)
		return
	var ca := cos(angle)
	var sa := sin(angle)
	var step := 320.0 / STRIPS
	var pts: Array = []
	for i in STRIPS + 1:
		var u := i * step - 160.0
		var k := EYE / (EYE + u * sa) * size_k
		pts.append(Vector2(u * ca * k, k))
	for i in STRIPS:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var x0 := minf(a.x, b.x)
		var w := absf(b.x - a.x)
		var h := 90.0 * (a.y + b.y) * 0.5
		draw_texture_rect_region(tex, Rect2(c.x + x0, c.y - h, w + 0.25, h * 2.0), Rect2(i * step, 0, step, 180))
	_pts = pts

## 板のふちと厚み。
func _draw_edge() -> void:
	if _pts.is_empty():
		return
	var c := StackCamera.SCREEN_CENTER
	var pts := _pts
	var sa := sin(angle)
	var l: Vector2 = pts[0]
	var r: Vector2 = pts[STRIPS]
	var t := 2.5 * absf(sa) + 1.0
	for e in [l, r]:
		_edge.draw_rect(Rect2(c.x + e.x - t * 0.5, c.y - 90.0 * e.y - 1.0, t, 180.0 * e.y + 2.0), EDGE)
	_edge.draw_line(c + Vector2(l.x, -90.0 * l.y - 0.5), c + Vector2(r.x, -90.0 * r.y - 0.5), EDGE, 1.0)
	_edge.draw_line(c + Vector2(l.x, 90.0 * l.y + 0.5), c + Vector2(r.x, 90.0 * r.y + 0.5), EDGE, 1.0)
