class_name FlatMap
extends Node2D
## 舞台を、昔のRPGのような、真上から見たドット絵で映す（2026-12-26 の見本）。
## 地図と人は、立体の場面とまったく同じもの（HeightMap と ActorSprite）を使い、絵だけを差しかえる。
## だから、遊ぶ人が絵を回した所で、同じ場所・同じ人が、そのまま立体に変わる。絵は tools/flat_art/gen.py が作る。

const CELL := 16
const DIR := "res://art/flat/"
const PEOPLE := ["hero", "mt_kid", "elder", "young", "child", "miner", "smith", "granny", "foreman"]
const BIG := ["giant", "roland", "wrap"]
const THEMES := {"mountain": "snow", "lava": "ash", "castle": "stone"}  ## 地方の地面 → 絵の名前（ほかは草）
const EDGE := {"grass": Color("6c4838"), "snow": Color("544c70"), "ash": Color("241a22"), "stone": Color("403a50")}  ## 段のふちの線
const UNSEEN := Color("0b0912")
const FRAME := Vector2(16, 20)
const MARCH := 0.28  ## 足ぶみの速さ（止まっていても足ぶみする）

const FOOT_UP := 3.0  ## 向きごとの絵を写した物の、足もとの点を、人の足のうらより これだけ上に置く

static var _textures := {}
static var _feet_px := {}

var scene: Cutscene
var map: HeightMap
var deco := {}
var theme := "grass"
## 立体だけに出る人（平らな絵には写っていない）
var solid_only: Array = []
var unseen: Array = []  ## 塔の目から見えない所（Rect2i の列）。絵では まっくらで、そこにいる人も かかない（2026-12-27）
var carpet: Array = []  ## 城の石畳（s）のうち、赤いじゅうたんにする列
var _houses: Array = []  ## [左の列, 下の行, 幅, 奥行き]
var _t := 0.0

## 大きい物の絵が、足もとの点から下へ出ている高さ（tools/flat_art/gen.py が作る）。
static func feet() -> Dictionary:
	if _feet_px.is_empty():
		_feet_px = JSON.parse_string(FileAccess.get_file_as_string("res://art/flat/feet.json"))
	return _feet_px

static func tex(name_: String) -> Texture2D:
	if not _textures.has(name_):
		var p := DIR + name_ + ".png"
		_textures[name_] = load(p) if ResourceLoader.exists(p) else null
	return _textures[name_]

func setup(c: Cutscene, m: HeightMap, d: Dictionary) -> void:
	scene = c
	map = m
	deco = d
	theme = THEMES.get(d.get("theme", ""), "grass")
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_houses.clear()
	for y in map.size.y:
		for x in map.size.x:
			var c0 := Vector2i(x, y)
			if not _is_house(c0) or _is_house(c0 + Vector2i.LEFT) or _is_house(c0 + Vector2i.UP):
				continue
			var w := 1
			var h := 1
			while _is_house(c0 + Vector2i(w, 0)):
				w += 1
			while _is_house(c0 + Vector2i(0, h)):
				h += 1
			_houses.append([x, y + h - 1, w, h])

func _is_house(c: Vector2i) -> bool:
	return deco.get(c, "") == "house"

func update(delta: float) -> void:
	_t += delta
	queue_redraw()

## ワールドの点が、画面（320×180）のどこに写るか。平らな絵は回らない。
func at(world: Vector2, h: float) -> Vector2:
	var cam := scene.camera
	return (StackCamera.SCREEN_CENTER + world - cam.focus - Vector2(0, h - cam.focus_height) + cam.shake_offset * 2.0).round()

func _solid(c: Vector2i) -> bool:
	return map.in_bounds(c) and not map.is_void(c)

func _level(c: Vector2i) -> int:
	if _solid(c):
		return map.get_height(c)
	# 島の外は、同じ行の一番近い地面と同じ高さにする
	var y := clampi(c.y, 0, map.size.y - 1)
	for i in map.size.x:
		for x in ([clampi(c.x, 0, map.size.x - 1) - i, clampi(c.x, 0, map.size.x - 1) + i]):
			if _solid(Vector2i(x, y)):
				return map.get_height(Vector2i(x, y))
	return 0

func _draw() -> void:
	if scene == null or map == null:
		return
	var zero := at(Vector2.ZERO, 0.0)
	var x0 := floori(-zero.x / CELL) - 1
	var y0 := floori(-zero.y / CELL) - 1
	var people := _people_by_row()
	for y in range(y0, y0 + 24):
		for x in range(x0, x0 + 23):
			_draw_ground(Vector2i(x, y), zero)
		for x in range(x0, x0 + 23):
			_draw_thing(Vector2i(x, y), zero)
		for h in _houses:
			if h[1] == y and not is_unseen(Vector2i(h[0], h[1])):
				_draw_house(h, zero)
		for s: ActorSprite in people.get(y, []):
			_draw_person(s)

func is_unseen(c: Vector2i) -> bool:
	return unseen.any(func(r: Rect2i) -> bool: return r.has_point(c))

## 見える所との さかいは、あらい点々でぼかす（c は、見えない所の すぐ手前のマス）。
func _draw_unseen_edge(p: Vector2) -> void:
	for y in 4:
		for x in 8:
			if (x + y) % 2 == 0 and (y < 2 or x % 4 == y % 4):
				draw_rect(Rect2(p + Vector2(x * 2, y * 2), Vector2(2, 2)), UNSEEN)

func _draw_ground(c: Vector2i, zero: Vector2) -> void:
	var h := _level(c)
	var p := zero + Vector2(c * CELL) - Vector2(0, h * 8)
	if p.x < -16 or p.x > 320:
		return
	if is_unseen(c):
		draw_rect(Rect2(p - Vector2(0, 16), Vector2(16, 48)), UNSEEN)
		return
	var k := absi(c.x * 7 + c.y * 13 + c.x * c.y * 3) % 7
	var name_ := "%s%d" % [theme, 0 if k < 4 else (1 if k < 6 else 2)]
	if not _solid(c):
		name_ = "out_" + theme
	elif deco.get(c, "") == "paving":
		name_ = ("carpet" if c.x in carpet else name_) if theme == "stone" else "paving"
	elif deco.get(c, "") == "lava":
		name_ = "lava%d" % (int(_t / 0.4 + c.x) % 2)
	elif deco.get(c, "") in ["flower", "tallgrass"] and theme == "grass":
		name_ = "flower" if deco[c] == "flower" else "crop"  # 背の高い草は、村の畑の麦（村の舞台にだけある）
	if p.y > -16 and p.y < 180:
		draw_texture(tex("tile_" + name_), p)
	var dark := EDGE[theme] as Color
	var drop := (h - _level(c + Vector2i.DOWN)) * 8
	if drop > 0:
		draw_texture_rect_region(tex("tile_face_" + theme), Rect2(p + Vector2(0, 16), Vector2(16, drop)), Rect2(0, 0, 16, drop))
		draw_rect(Rect2(p + Vector2(0, 15), Vector2(16, 2)), dark)
		draw_rect(Rect2(p + Vector2(0, 14 + drop), Vector2(16, 2)), Color(dark, 0.6))
	if _level(c + Vector2i.LEFT) < h:
		draw_rect(Rect2(p, Vector2(1, 16 + maxi(drop, 0))), dark)
	if _level(c + Vector2i.RIGHT) < h:
		draw_rect(Rect2(p + Vector2(15, 0), Vector2(1, 16 + maxi(drop, 0))), dark)
	if _level(c + Vector2i.UP) < h:
		draw_rect(Rect2(p, Vector2(16, 1)), dark)
	if is_unseen(c + Vector2i.UP):
		_draw_unseen_edge(p)

func _draw_thing(c: Vector2i, zero: Vector2) -> void:
	if is_unseen(c):
		return
	var name_: String = deco.get(c, "")
	if name_ == "pine" and theme == "snow":
		name_ = "pine_snow"
	elif name_ == "stonewall":
		name_ = "wall"
	if not name_ in ["tree", "pine", "pine_snow", "rock", "bush", "wall", "column", "well", "deadtree"]:
		return
	var t := tex("tile_" + name_)
	var foot := zero + Vector2(c * CELL) + Vector2(8, 16 if name_ == "wall" else 15) - Vector2(0, _level(c) * 8)
	draw_texture(t, foot - Vector2(t.get_width() * 0.5, t.get_height()))

func _draw_house(h: Array, zero: Vector2) -> void:
	var t := tex("tile_house_%d_%d" % [h[2], h[3]]) if theme != "snow" else tex("tile_hut_%d_%d" % [h[2], h[3]])
	if t == null:
		return
	var foot := zero + Vector2(h[0] * CELL - 2, (h[1] + 1) * CELL - _level(Vector2i(h[0], h[1])) * 8)
	draw_texture(t, foot - Vector2(0, t.get_height()))

func _people_by_row() -> Dictionary:
	var out := {}
	for id in scene._actors:
		var s: ActorSprite = scene._actors[id]
		if id in solid_only or s.actor.hidden or s.actor.alpha <= 0.01 or is_unseen(Vector2i((s.actor.pos / CELL).floor())):
			continue
		var row := floori((s.actor.pos.y + 5.0) / CELL)
		if (s.actor.look in BIG or s.actor.look == "fire") and s.actor.height > 0:
			row += 2  # 大きいもの（と、それを 焼く火）は、手前の段に足がかくれないように、あとから描く
		if not out.has(row):
			out[row] = []
		out[row].append(s)
	for row in out:
		out[row].sort_custom(func(a, b): return a.actor.pos.y < b.actor.pos.y)
	return out

func _feet(a: SceneActor) -> Vector2:
	return at(a.pos, a.height * 8.0 + a.lift()) + Vector2(roundf(a.jitter() * 1.4), 6)

## 絵の背の高さ（場面の人が見切れていないか見るのに使う）。
func tall(a: SceneActor) -> float:
	if a.pose == "down":
		return 12.0
	var t := tex("big_%s_f" % a.look) if a.look in BIG else null
	if t != null and feet().has(a.look + "_f"):
		return t.get_height() + FOOT_UP - float(feet()[a.look + "_f"])
	return t.get_height() - 2.0 if t != null else FRAME.y

## 胸のあたり（小さな灯りを出す所）。
func chest(a: SceneActor) -> Vector2:
	return _feet(a) - Vector2(0, 4.0 if a.pose == "down" else (6.0 if a.pose == "kneel" else 8.0))

func _draw_person(s: ActorSprite) -> void:
	var a := s.actor
	var foot := _feet(a)
	var mod := Color(1, 1, 1, a.alpha)
	var side := absf(a.facing.x) > absf(a.facing.y) + 0.05
	if a.look == "fire":
		var t := tex("tile_fire%d" % (int(_t / 0.16 + a.pos.x) % 2))
		draw_texture(t, foot - Vector2(9, 16), mod)
		return
	if a.look in BIG:
		_draw_big(a, foot, side, mod)
		return
	var sheet := tex("who_" + (a.look if a.look in PEOPLE else "smith"))
	var beat := int(_t / (MARCH * (0.5 if a.is_walking() else 1.0))) % 2
	var frame := beat + (4 if side else (2 if a.facing.y < 0.0 else 0))
	var flip := side and a.facing.x > 0.0
	if a.pose in ["raise", "reach", "sword"] and not a.is_walking():
		frame = 6
		flip = false
	if a.pose == "cover" and not a.is_walking():
		frame = 8
		flip = false
	var src := Rect2(frame * FRAME.x, 0, FRAME.x, FRAME.y)
	if a.pose == "down" and not a.is_walking():
		draw_set_transform(foot - Vector2(0, 5), -PI / 2)
		draw_texture_rect_region(sheet, Rect2(-FRAME * 0.5, FRAME), Rect2(0, 0, FRAME.x, FRAME.y), mod)
		draw_set_transform(Vector2.ZERO)
		return
	var cut := 3.0 if a.pose == "kneel" and not a.is_walking() else 0.0
	src.size.y -= cut
	var dst := Rect2(foot - Vector2(8, FRAME.y - cut), Vector2(-FRAME.x if flip else FRAME.x, FRAME.y - cut))
	draw_texture_rect_region(sheet, dst, src, mod)

func _draw_big(a: SceneActor, foot: Vector2, side: bool, mod: Color) -> void:
	var back := not side and a.facing.y < 0.0
	var up := a.pose in ["raise", "sword"] and not a.is_walking()
	var name_ := "%s_%s" % [a.look, ("rb" if back else "r") if up else ("s" if side else ("b" if back else "f"))]
	var t := tex("big_" + name_)
	if t == null:
		name_ = a.look + "_f"
		t = tex("big_" + name_)
	var bob := float(int(_t / MARCH) % 2) if a.is_walking() else 0.0
	var size_ := t.get_size()
	var flip := side and a.facing.x < 0.0
	# 向きごとの絵は、足もとの点から下へ出ている分（下げた剣の先など）だけ下げて置く
	var up_px := size_.y - 2.0 if not feet().has(name_) else size_.y + FOOT_UP - float(feet()[name_])
	draw_texture_rect(t, Rect2(foot - Vector2(floorf(size_.x * 0.5), up_px + bob), Vector2(-size_.x if flip else size_.x, size_.y)), false, mod)
