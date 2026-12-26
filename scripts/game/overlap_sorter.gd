class_name OverlapSorter
extends Node
## すべての絵が refresh したあとに、描く順の仕上げをする（2026-11-30、2026-12-26 に2と3を足した）。
## 1. そばにいる動くものどうしの描く順を、本当の足元の奥行きにする（StackSprite.order_overlaps）。
## 2. 体の大きいものは、体が手前のマスの地面に塗りつぶされないように、そのマスより後に描く（StackSprite.sort_depth_of、raised）。
##    そのままだと、手前の高い段や木まで体の下になるので、体にかかる手前の高い所だけを、その体の上に描き直す（front）。
## 3. 動くものの足元の影を、地面の材質に渡す（GroundShadows）。
##    地面のうすい印（攻撃が落ちる所の輪）は手前のマスまで切れずに描くので、その上に立つものを印より上へ上げる（_stand_on_marks）。
## process_priority を大きくして、ほかのノードの _process のあとに動かす。

const FLAT_MARKS := "flat_marks"  ## 地面のうすい印のグループ（field.gd の _effect_sprite・_marker が入れる）

var field: Node
var _covers: Array[StackSprite] = []  ## 手前の段の、上の方だけを描く写し（使い回す）
var _used := 0

func _init(f: Node) -> void:
	field = f
	process_priority = 1000

func _enter_tree() -> void:
	GroundShadows.painter = self

func _exit_tree() -> void:
	if GroundShadows.painter == self:
		GroundShadows.painter = null
	for c in _covers:
		if is_instance_valid(c):
			c.queue_free()
	_covers.clear()

func _process(_delta: float) -> void:
	var sprites: Array = field.overlap_sprites()
	StackSprite.order_overlaps(sprites)
	_used = 0
	var marks := get_tree().get_nodes_in_group(FLAT_MARKS)
	_stand_on_marks(sprites, marks)
	_draw_fronts(marks + sprites)
	for i in range(_used, _covers.size()):
		if is_instance_valid(_covers[i]):
			_covers[i].force_hidden = true
			_covers[i].visible = false
	GroundShadows.flush(field.camera, field.shaded_maps())

## 印の上に立つものは、印より後に描く。
static func _stand_on_marks(sprites: Array, marks: Array) -> void:
	for m: StackSprite in marks:
		if not m.visible:
			continue
		var r := m._slice.x * 0.5 * m.voxel_scale + 6.0
		for s in sprites:
			if s == null or not is_instance_valid(s) or not s.visible or s.z_index > m.z_index or absi(s.base_height - m.base_height) > 1:
				continue
			if s.world_pos.distance_to(m.world_pos) < r:
				s.z_index = mini(m.z_index + 1, 4000)
				s.raised = true

## 手前のマスの地面より後に描いた体（raised）に、手前の高い所（段・壁・木・家）をかぶせ直す。奥の体から順に。
func _draw_fronts(sprites: Array) -> void:
	var live: Array = sprites.filter(func(s): return s != null and is_instance_valid(s) and s.visible and s.camera != null)
	var cam: StackCamera = field.camera
	live.sort_custom(func(a, b): return cam.depth_key(a.world_pos) < cam.depth_key(b.world_pos))
	var lifted: Array = []  # 描き直した手前の物 [奥行き, z_index, 場所]
	for s: StackSprite in live:
		var d := cam.depth_key(s.world_pos)
		for l: Array in lifted:
			if l[0] < d and l[1] >= s.z_index and s.world_pos.distance_to(l[2]) < 40.0:
				s.z_index = mini(l[1] + 1, 4000)
				s.raised = true
		if s.raised:
			for f: Array in fronts(s, cam):
				var z := mini(s.z_index + 1, 4000)
				_lift(f[0], f[1], z)
				lifted.append([f[2], z, (f[0] as StackSprite).world_pos])

## s の体の絵にかかるはずなのに、いま s より先に描かれている手前の物の一覧：[絵, 描き始める輪切り, 奥行き]（奥から順）。
static func fronts(s: StackSprite, cam: StackCamera) -> Array:
	var map: HeightMap = s._sort_map()
	if map == null or not map.has_meta("cells"):
		return []
	var cells: Dictionary = map.get_meta("cells")
	var tops: Dictionary = map.get_meta("tops")
	var own := HeightMap.world_to_cell(s.world_pos)
	var foot := cam.depth_key(s.world_pos)
	var tall := s._count * s.layer_step() + s.lift_px
	var wide := Vector2(s._slice).x * 0.5 * s.voxel_scale
	var reach := s.model().reach() if s.model() != null else PackedFloat32Array()
	var far := 8.0
	for r in reach:
		far = maxf(far, r * s.voxel_scale - s.lift_px)
	var n_cells := ceili(far / HeightMap.CELL_PX) + 1  # 描く順が進むのは、体のとどく所まで
	var out := []
	for dy in range(-n_cells, n_cells + 1):
		for dx in range(-n_cells, n_cells + 1):
			var c := own + Vector2i(dx, dy)
			if c == own or not cells.has(c):
				continue
			var center := HeightMap.cell_center(c)
			var d := cam.depth_key(center)
			if d <= foot:
				continue
			var off := (center - s.world_pos).rotated(-cam.angle)
			if absf(off.x) > wide + 9.0:
				continue
			var up := (map.get_height(c) if tops.has(c) else 99) - s.base_height
			for n: StackSprite in cells[c]:
				if not is_instance_valid(n) or not n.visible or n.z_index > s.z_index:
					continue
				var deco: bool = n != cells[c][0]
				if deco and n.draw_bias == 0:
					continue  # 背の高い草は、大きな体の下になる
				if not deco:
					if up <= 0:
						continue
					var near := (s.world_pos - center).clamp(Vector2(-8, -8), Vector2(8, 8)) + center - s.world_pos
					var body := StackSprite._reach_to(reach, near.angle() - s._drawn_rot - cam.angle, s.voxel_scale) - s.lift_px
					if StackSprite.steps_over(body - near.length(), up, off):
						continue
				# 物の絵の上のふちが、体の絵の下のふちより下なら、かからない
				var top := off.y - 11.0 - (n.base_height - s.base_height) * StackSprite.LEVEL_PX - n._count * n.layer_step()
				if top > far or off.y + 11.0 < -tall:
					continue
				out.append([n, 0 if deco else maxi(0, (s.base_height - n.base_height) * StackSprite.LEVEL_PX), d])
	out.sort_custom(func(a, b): return a[2] < b[2])
	return out

## 手前の物を z の順で描く。下まで描いてよい物はそのまま上げ、段の途中から描く物は写しを置く。
func _lift(n: StackSprite, from: int, z: int) -> void:
	if from <= 0:
		n.z_index = z
		return
	if _used >= _covers.size():
		_covers.append(StackSprite.new())
	var c := _covers[_used]
	_used += 1
	if not is_instance_valid(c):
		c = StackSprite.new()
		_covers[_used - 1] = c
	if c.get_parent() != n.get_parent():
		if c.get_parent() != null:
			c.get_parent().remove_child(c)
		n.get_parent().add_child(c)
	c.set_process(false)
	c.camera = n.camera
	c.world_pos = n.world_pos
	c.base_height = n.base_height
	c.voxel_scale = n.voxel_scale
	c.layer_px = n.layer_px
	c.material = n.material
	for k in ["shade_on", "shade_cell", "shade_height", "shade_layer", "bleed_sides", "rim_sides", "cliff_sides", "rim_layer", "rim_color", "tuft_mesh"]:
		c.set(k, n.get(k))
	c.from_layer = from
	c.set_model(n.model())
	c.force_hidden = false
	c.z_index_override = z
	c.refresh()
	c.queue_redraw()
