class_name RuneShimmer
extends Node2D
## 幻の橋の瞳の印から、光の粒がゆっくり立ちのぼる（2026-11-29、桜井さんの原則 #233・#030）。
## 印は地面に寝ているので、昼の草の上では紛れやすい。宝を取るまで、遠くからでも「何かある」とわかるようにする。
## 印と同じ奥行きで描く（手前の木や崖には隠れる）。field.gd が置き、宝を取ったら隠す。

const LINE := Color("8ad0ff")
const CORE := Color("fff0a0")
const MOTES := 8
## 粒が1つ立ちのぼる秒数と高さ（ゲームの座標のpx）
const PERIOD := 1.8
const RISE := 24.0

var camera: StackCamera
var rune: StackSprite
var _t := 0.0

func setup(cam: StackCamera, r: StackSprite) -> void:
	camera = cam
	rune = r
	_place()

func _process(delta: float) -> void:
	_t += delta
	if not is_instance_valid(rune):
		queue_free()
		return
	_place()
	queue_redraw()

func _place() -> void:
	if camera == null or not is_instance_valid(rune):
		return
	position = camera.world_to_screen(rune.world_pos, rune.base_height * StackSprite.LEVEL_PX + rune.lift_px).round()
	z_index = rune.z_index + 1

## i 番目の粒の、印からのずれと明るさ（0〜1）。
func mote(i: int) -> Array:
	var k := fposmod(_t / PERIOD + float(i) / MOTES, 1.0)
	var ang := i * 2.39996
	var p := Vector2(cos(ang) * 6.0, sin(ang) * 3.0 - RISE * k)
	return [p, sin(k * PI)]

func _draw() -> void:
	for i in MOTES:
		var m := mote(i)
		var p: Vector2 = (m[0] as Vector2).round()
		var c := CORE if i % 3 == 0 else LINE
		draw_rect(Rect2(p, Vector2(1, 2)), Color(c.r, c.g, c.b, m[1]))
