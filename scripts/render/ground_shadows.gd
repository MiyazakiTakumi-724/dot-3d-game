class_name GroundShadows
extends RefCounted
## 動くもの（人・敵・ボス・鉄球）の足元の影を、地面の側に描く（2026-12-26。ユーザーの指摘「影が地面や壁のせいで描画されない」）。
## 前は影を体の絵といっしょに描いていたので、足元より手前のマスの地面が あとから上に塗られて、影が まっすぐな線で切れていた。
## いまは、影の場所と大きさを地面の柱の材質（ShadowMap・shadow.gdshader）に渡し、地面が自分の上の面に影を描く。
## だから影はマスをまたいでも切れず、崖のふちからは下の段へ落ち、手前の高い所には ちゃんと隠れる。
## 地面の材質がない所（試作1・持ち物の画面の姿・平らな絵）では、前と同じように体の絵が影を描く（StackSprite._draw_shadow）。

## 一度に描ける影の数（shadow.gdshader の casters と同じ）
const MAX := 48

## 影を集めて渡す係（OverlapSorter）がいるか。いなければ体の絵が影を描く
static var painter: Object = null
static var _sprites := {}  # instance id → StackSprite

static func active() -> bool:
	return painter != null and is_instance_valid(painter)

## その絵の影を、地面が描けるか（立っているマスに、影を描ける地面があるか）。
## 幻の橋の板や、せり上がった石の上では、立っているのは地面の柱の上の面ではないので描けない
## （描くと、影がずっと下の地面に落ちる。2026-12-29）。そのときは体の絵が足元に影を描く。
static func can_paint(map: HeightMap, pos: Vector2) -> bool:
	if not active() or map == null or not map.has_meta("shade"):
		return false
	var c := HeightMap.world_to_cell(pos)
	if not (map.get_meta("tops") as Dictionary).has(c):
		return false
	var nodes: Array = (map.get_meta("cells") as Dictionary).get(c, []) if map.has_meta("cells") else []
	return nodes.is_empty() or not is_instance_valid(nodes[0]) or nodes[0].shade_height == map.get_height(c)

static func add(s: StackSprite) -> void:
	_sprites[s.get_instance_id()] = s

static func remove(s: StackSprite) -> void:
	_sprites.erase(s.get_instance_id())

## shadow.gdshader に渡す1つぶん：場所（マス）・半径（マス）・立っている高さ（段）＋濃さ（1未満）。
static func entry(pos: Vector2, radius: float, level: int, alpha: float) -> Vector4:
	return Vector4(pos.x / HeightMap.CELL_PX, pos.y / HeightMap.CELL_PX, radius / HeightMap.CELL_PX, level + clampf(alpha, 0.0, 0.98))

## 集めた影を、エリア（地図）ごとの地面の材質に渡す。毎フレーム、絵の refresh のあとに呼ぶ。
static func flush(cam: StackCamera, maps: Array) -> void:
	var lists := {}
	for id in _sprites.keys():
		var s = _sprites[id]
		if not is_instance_valid(s):
			_sprites.erase(id)
			continue
		if not s.visible or not s.ground_shadow or not s.is_inside_tree():
			continue
		var map: HeightMap = s._sort_map()
		if map == null or not map in maps:
			continue
		if not lists.has(map):
			lists[map] = PackedVector4Array()
		var list: PackedVector4Array = lists[map]
		if list.size() < MAX:
			list.append(entry(s.world_pos, s.shadow_radius, s.base_height, s.shadow_alpha * s.modulate.a))
			lists[map] = list
	for map: HeightMap in maps:
		if map == null or not map.has_meta("shade"):
			continue
		var m: ShaderMaterial = map.get_meta("shade")
		var list: PackedVector4Array = lists.get(map, PackedVector4Array())
		m.set_shader_parameter("caster_n", list.size())
		m.set_shader_parameter("view_angle", cam.angle)
		if not list.is_empty():
			list.resize(MAX)
			m.set_shader_parameter("casters", list)
