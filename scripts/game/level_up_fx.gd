class_name LevelUpFx
extends Node2D
## レベルが上がったときの光（2026-11-29、桜井さんの原則 #095 ほめてやれ）。
## 主人公の足もとから金色の輪が2つ広がり、光の粒が立ちのぼる。主人公についていく。画面の文字の層に置く。

const LIFE := 0.9
const GOLD := Color("ffd54a")
const DARK := Color(0.1, 0.07, 0.02, 0.7)

var camera: StackCamera
var target: Node  ## 主人公（world_pos・base_height を持つ StackSprite）
var _t := 0.0

func setup(cam: StackCamera, who: Node) -> void:
	camera = cam
	target = who
	_place()

func progress() -> float:
	return clampf(_t / LIFE, 0.0, 1.0)

func _process(delta: float) -> void:
	_t += delta / maxf(Engine.time_scale, 0.01)
	if _t >= LIFE or not is_instance_valid(target):
		queue_free()
		return
	_place()
	queue_redraw()

func _place() -> void:
	if camera != null and is_instance_valid(target):
		position = camera.world_to_screen(target.world_pos, target.base_height * StackSprite.LEVEL_PX + target.lift_px).round()

func _draw() -> void:
	var k := progress()
	# 足もとの輪（だ円。地面に寝ている）
	for n in 2:
		var kk := clampf(k * 1.4 - n * 0.3, 0.0, 1.0)
		if kk <= 0.0 or kk >= 1.0:
			continue
		var r := 4.0 + 18.0 * kk
		var a := 1.0 - kk
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 28, Color(DARK.r, DARK.g, DARK.b, DARK.a * a), 3.0)
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 28, Color(GOLD.r, GOLD.g, GOLD.b, a), 1.5)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# 立ちのぼる光の粒
	for i in 8:
		var ang := i * TAU / 8.0 + 0.4
		var rise := 4.0 + 22.0 * k + (i % 3) * 3.0
		var p := Vector2(cos(ang) * 7.0, sin(ang) * 3.0 - rise)
		var a2 := clampf(1.0 - k * 1.1, 0.0, 1.0)
		draw_rect(Rect2(p - Vector2(1, 1), Vector2(2, 2)), Color(1.0, 0.95, 0.7, a2))
