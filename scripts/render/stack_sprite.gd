class_name StackSprite
extends Node2D
## 輪切り画像を1枚ずつ上にずらして重ね、カメラの向きに合わせて回して描く。

const LEVEL_PX := 8  # 1段 = 輪切り8枚 = 画面で8px

var camera: StackCamera
var world_pos: Vector2 = Vector2.ZERO
var base_height: int = 0
var lift_px: float = 0.0  ## 段とは別に浮かせる量（落下中の鉄球など）
var draw_bias: int = 0  ## 同じ奥行きのとき、大きい方を後に描く
var turn := 0.0  ## 模型の向き（ワールドでの回転、ラジアン）。模型の前（+y）を向けたい方へ回すのに使う
## true なら立っているマスの中心で奥行きを決める（動くもの用）。
## マスの奥側に立っても、足元の床より後に描かれるようにするため。
var sort_by_cell := false
## sort_by_cell のとき、これがあれば足元の円（半径 sort_radius）がかかるマスのうち、
## 同じ高さのマスの一番手前で奥行きを決める（sort_depth）。マスの手前のふちに立っても、
## 手前のマスの地面が上にかぶらないようにするため。
var sort_map: HeightMap
var sort_radius := 5.0
var _model: VoxelModel
var _non_empty := PackedInt32Array()
var _sort_band := 0
var z_index_override := -1
## 輪切り1枚（ボクセル1つ）の大きさ（ゲームの座標のpx）。細かく描く物（主人公）は 1 / StackCamera.PIXEL_SCALE にして、
## ボクセル1つを本当の画面の1pxで描く。
var voxel_scale := 1.0
## a が0より大きければ、形のまわりにこの色のふち（本当の画面の1px）を描く
var outline_color := Color(0, 0, 0, 0)
## 輪切りの間の高さ（ゲームの座標のpx）。負なら voxel_scale と同じ（ボクセルが立方体）。
## 地形は横を細かく（voxel_scale 0.5）、輪切りの間はゲームの座標の1pxにして、描く枚数を増やさない
var layer_px := -1.0
## true の間は描かない。visible は画面外かどうかで毎フレーム書き換えるので、隠したいときはこちらを使う。
var force_hidden := false
## true なら毎フレーム描き直す（向きが変わるプレイヤーや敵など）。
## false のものは、カメラの角度が変わったときだけ描き直す（地形など。動かすだけなら描き直さなくてよい）。
var always_redraw := false
var _drawn_angle := NAN
## 0より大きければ、足元（lift_px の分だけ下の地面）に、この半径の影を描く
var shadow_radius := 0.0
## 足元の影の濃さ（敵は濃くして地面から浮かせる。Tint.ENEMY_SHADOW）
var shadow_alpha := 0.3
## 攻撃の構え（白）や被弾（赤）などで光らせる強さ（0〜1）と色。はじめて0より大きくしたときに材質を付ける。
const FLASH_SHADER := preload("res://scripts/render/flash.gdshader")
var white_flash := 0.0:
	set(v):
		if v == white_flash:
			return
		white_flash = v
		_apply_flash()
var flash_color := Color.WHITE:
	set(v):
		if v == flash_color:
			return
		flash_color = v
		_apply_flash()

func _apply_flash() -> void:
	if _dir != null:
		_apply_dir_material()
		return
	if white_flash > 0.0 and material == null:
		var m := ShaderMaterial.new()
		m.shader = FLASH_SHADER
		material = m
	if material is ShaderMaterial and (material as ShaderMaterial).shader == FLASH_SHADER:
		var sm := material as ShaderMaterial
		sm.set_shader_parameter("flash", white_flash)
		sm.set_shader_parameter("flash_color", Vector3(flash_color.r, flash_color.g, flash_color.b))
		if white_flash <= 0.0:
			material = null
## 地面の柱の上の面のふちに引く明るい線（隣が低い辺。1＝北、2＝東、4＝南、8＝西）と、上の面の輪切りの番号・色
var rim_sides := 0
var cliff_sides := 0
var rim_layer := 0
var rim_color := Color.WHITE
var cliff_color := Color(0.06, 0.05, 0.12, 0.38)
## 隣の同じ高さ以上の地面タイルと回転時の1px隙間を塞ぐ量（ゲームの座標のpx）と、広げる辺ビット（1北・2東・4南・8西）
const TERRAIN_BLEED_PX := 0.3
var bleed_sides := 0
var _bleed_active := false
## 地面の柱の上の面に落ちる影（2026-11-26）。shade_layer に、material（ShadowMap.material）で影を描く
var shade_on := false
var shade_cell := Vector2i.ZERO
var shade_height := 0
var shade_layer := 0
## 上の面に立てる草の葉（2026-11-26 の4回目の直し。Terrain.add_tufts が作る線の形）。
## 頂点はマスの中心からのワールドのずれ、UV は画面でのずれ。shadow.gdshader がカメラの角度で回して立て、先を風でゆらす
var tuft_mesh: ArrayMesh

## 画面（320×180）から、これだけ外にはみ出したものは描かない。広いエリアで描画を軽くするため。
## 輪切りを回すと、マスより少し大きく見えるので、その分の余裕。
const VISIBLE_MARGIN := 24.0

## 奥行き1pxあたりの z_index。この中で draw_bias（0〜7）で順番を決める。
## 地面 0、目印・敵・村人 1、プレイヤー 2、鉄球・弾 3、木や岩 5（Terrain.DECO_BIAS）。動くものどうしは order_overlaps で直す。
const Z_PER_PX := 8

## 足元の円がかかるマスのうち、高さが h と同じで壁でないマス（と自分のマス）の、一番手前の中心の奥行き。
## 高いマスや壁は、手前にあればキャラを隠すのが正しいので数えない。低いマスは上の面がキャラにかからないので
## 数えなくてよく、数えると崖の上の鉄球が下に立つプレイヤーより後に描かれてしまう。
static func sort_depth(cam: StackCamera, map: HeightMap, pos: Vector2, h: int, radius: float) -> float:
	return sort_depth_of(cam, map, pos, h, radius)

## sort_depth の、体の形も見る形（2026-12-26）。reach は模型が16の向きへ地面の上をどこまでのびているか（VoxelModel.reach）、
## rot は模型の向き（ワールド）、size はボクセルの大きさ、lift は浮いている高さ。
## 前は足元の小さな円だけを見ていたので、蛇のしっぽ・ぬしの足・大きな体が、手前のマスの地面に塗りつぶされていた。
## ・同じ高さの地面：体がのびている所まで、後に描く。
## ・低い地面：崖のふちから、段の高さより先まで はみ出しているときだけ（しっぽが崖の下の地面に消えないように）。
## ・高い地面：ふつうは数えない（手前の高い所は、体を隠すのが正しい）。体が中まで入りこんでいるときだけ、上に描く（steps_over）。
static func sort_depth_of(cam: StackCamera, map: HeightMap, pos: Vector2, h: int, radius: float, reach := PackedFloat32Array(), rot := 0.0, size := 1.0, lift := 0.0) -> float:
	var own := HeightMap.world_to_cell(pos)
	var best := cam.depth_key(HeightMap.cell_center(own))
	var far := radius
	for r in reach:
		far = maxf(far, r * size - lift)
	var n := ceili(far / HeightMap.CELL_PX)
	var tops: Dictionary = map.get_meta("tops", {}) if map.has_meta("tops") else {}
	var known := not tops.is_empty()
	for dy in range(-n, n + 1):
		for dx in range(-n, n + 1):
			var c := own + Vector2i(dx, dy)
			if c == own or not map.in_bounds(c):
				continue
			if known and not tops.has(c) or not known and map.is_wall(c):
				continue
			var center := HeightMap.cell_center(c)
			var d := cam.depth_key(center)
			if d <= best:
				continue
			var near := (pos - center).clamp(Vector2(-8, -8), Vector2(8, 8)) + center - pos
			var dist := near.length()
			if dist >= far:
				continue
			var body := _reach_to(reach, near.angle() - rot, size) - lift
			var up := map.get_height(c) - h
			if up == 0 and dist < maxf(radius, body) or up < 0 and dist < body + up * LEVEL_PX or up > 0 and steps_over(body - dist, up, (center - pos).rotated(-cam.angle)):
				best = d
	return best

static func _reach_to(reach: PackedFloat32Array, a: float, size: float) -> float:
	if reach.is_empty():
		return 0.0
	return reach[posmod(roundi(a * reach.size() / TAU), reach.size())] * size

## 高い地面（up 段上）の中へ体が inside px 入りこんでいるとき、体を上に描くか。away は画面で見た、そのマスの方向。
## 1段なら乗り上げて見せ、それより高い所は、真横にあるときだけ（手前の壁のうしろに立つ体は、隠れるのが正しい）。
const STEP_INSIDE := 7.0
static func steps_over(inside: float, up: int, away: Vector2) -> bool:
	return inside > STEP_INSIDE and (up == 1 or absf(away.x) > away.y)

## そばにいる動くもの（プレイヤー・敵・村人・鉄球）どうしの描く順を、本当の足元の奥行きでそろえる（2026-11-30）。
## sort_depth は足元がかかる手前のマスまで奥行きを進めるので、奥のマスのふちに立つ主人公が、
## 手前のマスの真ん中に立つ村人より後に描かれることがあった。refresh のあとに呼ぶ。手前にいる方の z_index だけを上げる。
const OVERLAP_PX := 24.0

static func order_overlaps(sprites: Array) -> void:
	var live: Array = []
	for s in sprites:
		if s != null and is_instance_valid(s) and s.visible and s.camera != null:
			live.append(s)
	if live.size() < 2:
		return
	var cam: StackCamera = live[0].camera
	live.sort_custom(func(a, b): return cam.depth_key(a.world_pos) < cam.depth_key(b.world_pos))
	for i in range(1, live.size()):
		var front: StackSprite = live[i]
		for j in i:
			var back: StackSprite = live[j]
			if absi(front.base_height - back.base_height) > 1:
				continue
			if front.world_pos.distance_to(back.world_pos) > OVERLAP_PX:
				continue
			if front.z_index <= back.z_index:
				var band := maxi(front._sort_band, back._sort_band)
				var cap := mini(band + 4, 4000)
				var want := mini(back.z_index + 1, cap)
				if want > front.z_index:
					front._sort_band = band
					front.z_index = want
					front.raised = true

## 奥行きを決めるのに使う地図。動くもの（プレイヤー・敵・鉄球）は自分の地図を返すよう上書きする。
func _sort_map() -> HeightMap:
	return sort_map

func model() -> VoxelModel:
	return _model

## 向きごとに描いた絵（人・敵・ぬし・木。2026-12-29）。輪切りの模型のときは null
var _dir: DirModel
var _dir_k := -1  ## さいごに描いた向き
var _dir_lit: ShaderMaterial  ## 光っている間だけ使う、この絵だけの材質

## 向きごとの絵は、色の表を持つ材質で描く。光っていない間は、同じ絵どうしで1つの材質を使う。
func _apply_dir_material() -> void:
	if white_flash <= 0.0:
		material = _dir.sheet.material
		return
	if _dir_lit == null:
		_dir_lit = ShaderMaterial.new()
		_dir_lit.shader = DirSheet.SHADER
	_dir_lit.set_shader_parameter("palette", _dir.sheet.palette)
	_dir_lit.set_shader_parameter("sheet", _dir.sheet.tex.get_size())
	_dir_lit.set_shader_parameter("flash", white_flash)
	_dir_lit.set_shader_parameter("flash_color", Vector3(flash_color.r, flash_color.g, flash_color.b))
	material = _dir_lit

var _atlas: Texture2D
var _slice := Vector2i.ZERO
var _count := 0  ## 輪切りの枚数
## 切り取って詰めた絵（VoxelGrid の模型）の、輪切りごとの場所とずれ
var _rects: Array[Rect2] = []
var _offs: Array[Vector2] = []

func set_model(m: VoxelModel) -> void:
	if m == _model:
		return
	_model = m
	_non_empty = m.non_empty()
	var a: Dictionary = m.atlas()
	_atlas = a.get("tex")
	_slice = a.get("slice", Vector2i.ZERO)
	_count = int(a.get("count", 0))
	if a.has("rects"):
		_rects = a["rects"]
		_offs = a["offs"]
	else:
		_rects = []
		_offs = []
	var had := _dir != null
	_dir = m as DirModel
	if _dir != null:
		_apply_dir_material()
	elif had:
		material = null
		_apply_flash()
	queue_redraw()

func _process(_delta: float) -> void:
	if _jolt_t > 0.0:
		_jolt_t = maxf(0.0, _jolt_t - _delta / maxf(Engine.time_scale, 0.01))
	refresh()

## 当たったときに、見た目だけ横に震える（2026-11-29、ヒットストップの間。当たり判定は動かさない。#047）。
## seconds は本当の時間。power は震えの強さ（1 でふつう）。
const JOLT_PX := 1.5
var _jolt_t := 0.0
var _jolt_len := 0.0
var _jolt_amp := 0.0

func hit_shake(seconds: float, power := 1.0) -> void:
	_jolt_len = seconds + 0.05
	_jolt_t = _jolt_len
	_jolt_amp = JOLT_PX * power

## 今の震え（画面の横向き。大きい方から小さくなっていく）。
func jolt() -> Vector2:
	if _jolt_t <= 0.0 or _jolt_len <= 0.0:
		return Vector2.ZERO
	var side := 1.0 if int(_jolt_t * 50.0) % 2 == 0 else -1.0
	return Vector2(side * _jolt_amp * _jolt_t / _jolt_len, 0.0)

## 立ち上がりぐあい（StackCamera.rise_at。ふだんは1）
var _rise := 1.0

## 高さ h（px）が、いま立ち上がっている高さ。
func _risen(h: float) -> float:
	return h if _rise == 1.0 or h <= camera.rise_floor else camera.rise_floor + (h - camera.rise_floor) * _rise

## 足元から up（px）上の点の、画面での縦のずれ（上がマイナス）。
func _up(up: float) -> float:
	if _rise == 1.0:
		return -up
	var base := base_height * LEVEL_PX + lift_px
	return _risen(base) - _risen(base + up)

## 画面上の位置と描く順番を今の状態に合わせる。
func refresh() -> void:
	if camera == null:
		return
	var rise := camera.rise_at(world_pos)
	if layer_px > 0.0:
		rise = minf(rise, 1.0)  # 地形は、のびすぎると輪切りの間にすじが見える
	if rise != _rise:
		_rise = rise
		queue_redraw()
	position = camera.world_to_screen(world_pos, _risen(base_height * LEVEL_PX + lift_px)) + jolt()
	var was_visible := visible
	visible = not force_hidden and _on_screen()
	if not visible:
		return
	if shadow_radius > 0.0 or ground_shadow:
		_update_ground_shadow()
	var depth := camera.depth_key(world_pos)
	if sort_by_cell:
		var m := _sort_map()
		var own := camera.depth_key(HeightMap.cell_center(HeightMap.world_to_cell(world_pos)))
		depth = _sort_depth_now(m) if m != null else own
		raised = depth > own
	_sort_band = clampi(floori(depth) * Z_PER_PX, -4000, 4000)
	z_index = z_index_override if z_index_override >= 0 else clampi(_sort_band + draw_bias, -4000, 4000)
	if needs_redraw() or not was_visible:
		queue_redraw()

## 足元より手前のマスの地面より後に描いているか（そのとき、手前の高い所はこの絵の上に描き直す。OverlapSorter）
var raised := false
## 絵のまわりに出す演出（たたきつけの輪など）の半径。模型より広いとき、地面に切られないように
var fx_reach := 0.0
## さいごに描いたときの、模型の向き（画面での回転）
var _drawn_rot := 0.0

func _sort_depth_now(m: HeightMap) -> float:
	var reach := body_reach()
	var foot := sort_radius if reach.is_empty() else minf(sort_radius, 8.0)
	return sort_depth_of(camera, m, world_pos, base_height, maxf(foot, fx_reach), reach, reach_turn(), voxel_scale, lift_px)

## 体が地面の上をどこまで のびているか（16の向き）と、その向きを数え始めるワールドの角度。
func body_reach() -> PackedFloat32Array:
	if _model == null or _count <= 0:
		return PackedFloat32Array()
	if _dir != null:
		return _dir.reach_at(_dir_k if _dir_k >= 0 else DirModel.dir_of(turn - camera.angle))
	return _model.reach()

func reach_turn() -> float:
	return camera.angle if _dir != null else _drawn_rot + camera.angle

## 足元の影を落とすか（ボスがもぐっている間などは落とさない）。
func casts_shadow() -> bool:
	return shadow_radius > 0.0

## 地面に置いた、うすい印（攻撃が落ちる所の輪など）か。上に立つものは、いつも印の上に描く（OverlapSorter）。
func is_flat_mark() -> bool:
	return _count > 0 and _count <= 2

## いま、影を地面の側に描いているか（GroundShadows）。false なら _draw_shadow が自分で描く
var ground_shadow := false

func _update_ground_shadow() -> void:
	var on := casts_shadow() and GroundShadows.active() and GroundShadows.can_paint(_sort_map(), world_pos)
	if on != ground_shadow:
		ground_shadow = on
		queue_redraw()
		if on:
			GroundShadows.add(self)
		else:
			GroundShadows.remove(self)

func _exit_tree() -> void:
	if ground_shadow:
		ground_shadow = false
		GroundShadows.remove(self)

## 一番下の輪切り（position）から一番上（輪切りの枚数だけ上）までのどこかが、画面に入っているか。
func _on_screen() -> bool:
	var m := maxf(VISIBLE_MARGIN, Vector2(_slice).length() * 0.5 * voxel_scale + 4.0)
	var top_m := maxf(m, lift_px + shadow_radius + 4.0)
	var out := maxf(0.0, 1.0 / camera.zoom - 1.0) * 0.5  # イベントシーンで引いているときは、画面の外まで描く
	return position.x > -m - 320.0 * out and position.x < 320.0 + m + 320.0 * out \
		and position.y + top_m > -180.0 * out and position.y - _count * layer_step() - m < 180.0 + 180.0 * out

## 足元の影。横長の楕円（ドット絵らしく、少ない色の半透明の黒）。
## 2026-11-26：日の向き（ShadowMap.SUN）の逆へのびる、青みのある長い影も重ねる（地面の木や崖の影と同じ向き）。
## 地面の側に描いているとき（GroundShadows）は、ここでは描かない。
func _draw_shadow() -> void:
	if shadow_radius <= 0.0 or ground_shadow:
		return
	var dir := (-ShadowMap.SUN).normalized().rotated(-camera.angle)
	var cast := ShadowMap.SHADE_COLOR
	draw_set_transform(Vector2(0, lift_px) + dir * shadow_radius * 0.8, dir.angle(), Vector2(1.6, 0.7))
	draw_circle(Vector2.ZERO, shadow_radius, Color(cast.r, cast.g, cast.b, shadow_alpha), true, -1.0, false)
	draw_set_transform(Vector2(0, lift_px), 0.0, Vector2(1.0, 0.6))
	draw_circle(Vector2.ZERO, shadow_radius, Color(0, 0, 0, shadow_alpha), true, -1.0, false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func needs_redraw() -> bool:
	return always_redraw or camera == null or camera.angle != _drawn_angle

## 手前の高い所を、raised の絵の上に描き直すときの、描き始める輪切り（OverlapSorter の写し。0 なら全部）
var from_layer := 0

func _draw() -> void:
	if camera == null:
		return
	_drawn_angle = camera.angle
	_draw_shadow()
	if shade_on:
		# 地面の柱：上の面までの輪切り → 上の面の模様と影 → ふちの線 → 上の面の上に立つもの（花）→ 草の葉
		_bleed_active = bleed_sides != 0
		_draw_layers(turn - camera.angle, from_layer, mini(shade_layer + 1, _count))
		_draw_shade()
		_bleed_active = false
		_draw_rim()
		_draw_layers(turn - camera.angle, shade_layer + 1, _count)
		_draw_tufts()
	elif from_layer > 0:
		_draw_layers(turn - camera.angle, from_layer, _count)
	else:
		_draw_stack(turn - camera.angle)
		_draw_rim()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _bleed_rect(base: Rect2, margin: float) -> Rect2:
	if not _bleed_active or bleed_sides == 0:
		return base
	var l := margin if (bleed_sides & 8) != 0 else 0.0
	var t := margin if (bleed_sides & 1) != 0 else 0.0
	var r := margin if (bleed_sides & 2) != 0 else 0.0
	var b := margin if (bleed_sides & 4) != 0 else 0.0
	return Rect2(base.position.x - l, base.position.y - t, base.size.x + l + r, base.size.y + t + b)

func _draw_slice(i: int, mod := Color.WHITE) -> void:
	var margin := TERRAIN_BLEED_PX / maxf(voxel_scale, 0.01)
	if not _rects.is_empty():
		draw_texture_rect_region(_atlas, Rect2(_offs[i] - Vector2(_slice) * 0.5, _rects[i].size), _rects[i], mod)
	elif _atlas != null:
		var src := Rect2(0, i * (_slice.y + 1), _slice.x, _slice.y)
		var dst := _bleed_rect(Rect2(-Vector2(_slice) * 0.5, Vector2(_slice)), margin)
		draw_texture_rect_region(_atlas, dst, src, mod)

## from 枚目から to 枚目の手前までの輪切りを描く（ふちなし、詰めない）。
func _draw_layers(rot: float, from: int, to: int) -> void:
	var s := Vector2.ONE * voxel_scale
	for i in range(from, to):
		draw_set_transform(_layer_pos(i, 0, 1.0), rot, s)
		_draw_slice(i)

## 草の葉を線で描く（本当の画面の1pxの線）。根もとはワールドに付いて回り、葉は画面の上へ立つ（shadow.gdshader の頂点）。
func _draw_tufts() -> void:
	if tuft_mesh == null:
		return
	if material is ShaderMaterial:
		(material as ShaderMaterial).set_shader_parameter("cam_angle", camera.angle)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_mesh(tuft_mesh, null)

## 輪切りを下から重ねて描く。rot は画面の上での回転、skip は描かない下の輪切りの数（その分だけ下げて描く）。
## stretch は輪切りの間の詰め方（1でそのまま。小さいと縦に縮む）、offset は全体をずらす量（歩くときの上下のゆれなど）。
## outline_color があれば、先に全部の輪切りを上下左右へ本当の画面の1pxずらして描き、ふちにする。
func _draw_stack(rot: float, skip := 0, stretch := 1.0, offset := Vector2.ZERO, flip_z := false) -> void:
	_drawn_rot = rot
	if _dir != null:
		_draw_dir(rot, skip, stretch, offset, flip_z)
		return
	var s := Vector2.ONE * voxel_scale
	var indices: PackedInt32Array = _non_empty
	var draw_indices: PackedInt32Array = indices
	var n := _count
	if flip_z:
		draw_indices = PackedInt32Array()
		for k in range(indices.size() - 1, -1, -1):
			draw_indices.append(indices[k])
	if outline_color.a > 0.0:
		var d := 1.0 / StackCamera.PIXEL_SCALE
		for i in draw_indices:
			var pos_i := (n - 1 - i) if flip_z else i
			if pos_i < skip:
				continue
			for off in [Vector2(-d, 0), Vector2(d, 0), Vector2(0, -d), Vector2(0, d)]:
				draw_set_transform(_layer_pos(pos_i, skip, stretch) + offset + off, rot, s)
				_draw_slice(i, outline_color)
	for i in draw_indices:
		var pos_i := (n - 1 - i) if flip_z else i
		if pos_i < skip:
			continue
		draw_set_transform(_layer_pos(pos_i, skip, stretch) + offset, rot, s)
		_draw_slice(i)

## 向きごとの絵の、まわりの光る線の色（二つ名の魔物）。透明なら描かない。
var glow_rim := Color(0, 0, 0, 0)
const RIM_ALPHA := 16.0  ## dir.gdshader への合図：透明度がこれだけ大きい絵は、形だけを1色でぬる

## 向きごとの絵を1枚描く。skip は描かない下の点の数、flip_z はひっくり返った姿。点は本当の画面の1pxにそろえる。
func _draw_dir(rot: float, skip := 0, stretch := 1.0, offset := Vector2.ZERO, flip_z := false) -> void:
	_dir_k = DirModel.steady(rot, _dir_k)
	var r := _dir.rects[_dir_k]
	if r.size.x <= 0.0:
		return
	var o := _dir.offs[_dir_k]
	if skip > 0:
		var cut := clampf(o.y + r.size.y + skip, 0.0, r.size.y)
		r.size.y -= cut
		o.y += skip
	var px := float(StackCamera.PIXEL_SCALE)
	var at := ((position + offset) * px).round() / px - position
	var up := stretch * (1.0 if _rise == 1.0 else -_up(100.0) / 100.0)
	if flip_z:
		draw_set_transform(at - Vector2(0, _dir.size.z * 0.8 * voxel_scale * up), 0.0, Vector2(voxel_scale, -voxel_scale * up))
	else:
		draw_set_transform(at, 0.0, Vector2(voxel_scale, voxel_scale * up))
	if glow_rim.a > 0.0:
		var c := Color(glow_rim, RIM_ALPHA)
		for off in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
			draw_texture_rect_region(_atlas, Rect2(o + off, r.size), r, c)
	draw_texture_rect_region(_atlas, Rect2(o, r.size), r)

## 輪切り1枚ぶんの高さ（ゲームの座標のpx）。
func layer_step() -> float:
	return layer_px if layer_px > 0.0 else voxel_scale

## i 枚目の輪切りを描く位置（本当の画面のpxにそろえる。詰めたときに半端な位置でにじまないように）。
func _layer_pos(i: int, skip: int, stretch: float) -> Vector2:
	var y := _up((i - skip) * layer_step() * stretch)
	return Vector2(0, roundf(y * StackCamera.PIXEL_SCALE) / StackCamera.PIXEL_SCALE)

## 上の面に落ちる影（地面の柱だけ）。色にマスと高さを入れて、材質のシェーダーが影を決める。
func _draw_shade() -> void:
	if not shade_on:
		return
	draw_set_transform(Vector2(0, _up(shade_layer)), -camera.angle, Vector2.ONE)
	draw_texture_rect(ShadowMap.white(), _bleed_rect(Rect2(-8, -8, 16, 16), TERRAIN_BLEED_PX), false, ShadowMap.cell_code(shade_cell, shade_height))

## 上の面のふちの明るい線（地面の柱だけ）。急な崖（2段以上）は外側に暗い線も足して段差を見やすくする。
func _draw_rim() -> void:
	if rim_sides == 0 and cliff_sides == 0:
		return
	draw_set_transform(Vector2(0, _up(rim_layer)), -camera.angle, Vector2.ONE)
	var w := 1.0 / StackCamera.PIXEL_SCALE  # 本当の画面の1px
	if rim_sides & 1:
		draw_rect(Rect2(-8, -8, 16, w), rim_color)
	if rim_sides & 2:
		draw_rect(Rect2(8 - w, -8, w, 16), rim_color)
	if rim_sides & 4:
		draw_rect(Rect2(-8, 8 - w, 16, w), rim_color)
	if rim_sides & 8:
		draw_rect(Rect2(-8, -8, w, 16), rim_color)
	if cliff_sides & 1:
		draw_rect(Rect2(-8, -8 - w, 16, w), cliff_color)
	if cliff_sides & 2:
		draw_rect(Rect2(8, -8, w, 16), cliff_color)
	if cliff_sides & 4:
		draw_rect(Rect2(-8, 8, 16, w), cliff_color)
	if cliff_sides & 8:
		draw_rect(Rect2(-8 - w, -8, w, 16), cliff_color)
