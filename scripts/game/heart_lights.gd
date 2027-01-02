class_name HeartLights
extends RefCounted
## 人の心や、大切にされたものの、小さな灯り（2026-12-26 夜）。胸のあたりに、あたたかい点がゆっくり息をするようにともる。
## 場面（SceneOverlay）が描く。

const W := 0.5  ## 本当の画面の1px
const OUT := Color(1.0, 0.72, 0.3)
const MID := Color(1.0, 0.84, 0.46)
const CORE := Color(1.0, 0.98, 0.86)
const CHEST := 0.42  ## 背の高さのどこにともるか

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
