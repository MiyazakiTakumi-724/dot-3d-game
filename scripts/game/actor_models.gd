class_name ActorModels
extends RefCounted
## イベントシーンの人物の形（2026-12-22）【提案】。町の人（Props.villager）に歩く足と手の動きを足し、
## ストーリーの人（母リナ・父ダン・騎士ガルド・昔の人）と、塔の上の目（ブライト）と村の灯りを作る。
## 前は +y、上は +z。ボクセル1つは Props.VOXEL_SCALE（本当の画面の1px）。一度作った形は使い回す。

const SIZE := Vector3i(28, 28, 44)
const SKIN := Color("f0c49a")
const DARK := Color("2a1a10")
const STEEL := Color("aab4c4")
const GOLD := Color("f2c14e")

## 服・髪・飾り。skirt は長い服、cape はマント、armor は鎧、hood は頭巾
const PEOPLE := {
	"lina": {"cloth": Color("e8e0f0"), "trim": Color("e0a040"), "hair": Color("c48a2c"), "skirt": true, "long_hair": true},
	"dan": {"cloth": Color("7a4a30"), "trim": Color("d8c090"), "hair": Color("3a2a1a"), "beard": true},
	"garde": {"cloth": Color("4a6aa8"), "trim": Color("f2c14e"), "hair": Color("8a5a2a"), "cape": Color("b03a3a"), "armor": true},
	"kid": {"cloth": Color("2e6bd4"), "trim": Color("ffd257"), "hair": Color("ecc054"), "small": true},
	"ancient": {"cloth": Color("d8ccb0"), "trim": Color("8a6a40"), "hair": Color("5a4a3a"), "skirt": true, "hood": true},
	"ancient_red": {"cloth": Color("b0503a"), "trim": Color("e0c080"), "hair": Color("4a2a1a"), "armor": true},
	"ancient_blue": {"cloth": Color("3f5fa0"), "trim": Color("c0d0f0"), "hair": Color("2a2a3a"), "armor": true},
}
const VILLAGERS := ["hunter", "elder", "smith", "child", "granny", "traveler", "spirit"]
## 手や体の動きの姿（町の人は手がないので、足だけ）
const POSES := ["", "step_l", "step_r", "raise", "reach", "sword"]

static var _cache := {}

static func has_person(look: String) -> bool:
	return PEOPLE.has(look) or look in VILLAGERS

## 人の形。pose は step_l / step_r（歩く）・raise（両手を上げる）・reach（前へ手を出す）・sword（剣を構える）・down（倒れる）。
static func person(look: String, pose := "") -> VoxelModel:
	var key := look + "/" + pose
	if not _cache.has(key):
		if pose == "down":
			_cache[key] = _lay_down(person(look))
		elif look in VILLAGERS:
			var base := Props.villager(look)
			_cache[key] = _step_legs(base, pose, Vector2i(9, 10), Vector2i(13, 14), 4 if look != "child" else 2) if pose.begins_with("step") else base
		else:
			_cache[key] = VoxelShade.apply(_person(PEOPLE[look], pose))
	return _cache[key]

## 片方の足を前へ、もう片方を後ろへずらす。
static func _step_legs(src: VoxelModel, pose: String, a: Vector2i, b: Vector2i, top: int) -> VoxelModel:
	var m := src.copy()
	var d := 3 if pose == "step_l" else -3
	m.move_box(Vector3i(a.x, 8, 0), Vector3i(a.y, 14, top), Vector3i(0, d, 0))
	m.move_box(Vector3i(b.x, 8, 0), Vector3i(b.y, 14, top), Vector3i(0, -d, 0))
	return m

static func _person(o: Dictionary, pose: String) -> VoxelModel:
	var m := VoxelModel.new()
	m.size = SIZE
	var s := 0.75 if o.get("small", false) else 1.0
	var cloth: Color = o["cloth"]
	var trim: Color = o["trim"]
	var hair: Color = o["hair"]
	var d := {"step_l": 3, "step_r": -3}.get(pose, 0) as int
	var leg := int(6 * s)
	VoxelDraw.fill(m, Vector3i(10, 12 + d, 0), Vector3i(12, 15 + d, leg), Color("3a2a1a"))
	VoxelDraw.fill(m, Vector3i(15, 12 - d, 0), Vector3i(17, 15 - d, leg), Color("3a2a1a"))
	var bz := 11.5 * s
	if o.has("cape"):
		VoxelDraw.fill(m, Vector3i(8, 8, 4), Vector3i(19, 9, int(21 * s)), o["cape"])
		VoxelDraw.fill(m, Vector3i(9, 7, 2 + absi(d) / 3), Vector3i(18, 8, 5), (o["cape"] as Color).darkened(0.2))
	if o.get("skirt", false):
		for z in range(int(2 * s), int(12 * s)):
			VoxelDraw.cylinder(m, Vector2(13.5, 13.5), 6.6 - z * 0.17, z, z, cloth)
		VoxelDraw.cylinder(m, Vector2(13.5, 13.5), 6.4, int(2 * s), int(2 * s), trim)
	VoxelDraw.ellipsoid(m, Vector3(13.5, 13.5, bz), Vector3(5.8 * s + 0.4, 4.7, 7.4 * s), cloth)  # 胴
	VoxelDraw.fill(m, Vector3i(9, 17, int(9 * s)), Vector3i(18, 17, int(9 * s)), trim)  # 帯
	if o.get("armor", false):
		VoxelDraw.fill(m, Vector3i(10, 17, int(11 * s)), Vector3i(17, 18, int(16 * s)), STEEL)
		VoxelDraw.fill(m, Vector3i(13, 18, int(12 * s)), Vector3i(14, 19, int(15 * s)), trim)
		VoxelDraw.ellipsoid(m, Vector3(7.5, 13.5, 17.0 * s), Vector3(2.8, 3.2, 2.4), STEEL)
		VoxelDraw.ellipsoid(m, Vector3(19.5, 13.5, 17.0 * s), Vector3(2.8, 3.2, 2.4), STEEL)
	# 腕：肩から手へ
	var sl := Vector3(7.5, 13.5, 16.0 * s)
	var sr := Vector3(19.5, 13.5, 16.0 * s)
	var hl := Vector3(6.5, 14.5 - d * 0.8, 9.0 * s)
	var hr := Vector3(20.5, 14.5 + d * 0.8, 9.0 * s)
	match pose:
		"raise":
			hl = Vector3(5.5, 16.0, 29.0 * s)
			hr = Vector3(21.5, 16.0, 29.0 * s)
		"reach":
			hl = Vector3(9.5, 22.0, 15.0 * s)
			hr = Vector3(17.5, 22.0, 15.0 * s)
		"sword":
			hr = Vector3(20.0, 20.5, 14.0 * s)
	VoxelDraw.rod(m, sl, hl, cloth.darkened(0.1), 2)
	VoxelDraw.rod(m, sr, hr, cloth.darkened(0.1), 2)
	VoxelDraw.ellipsoid(m, hl, Vector3(1.6, 1.6, 1.6), SKIN)
	VoxelDraw.ellipsoid(m, hr, Vector3(1.6, 1.6, 1.6), SKIN)
	if pose == "sword":
		VoxelDraw.rod(m, hr + Vector3(-2, 1, 1), hr + Vector3(2, 1, 1), GOLD, 1)
		VoxelDraw.rod(m, hr + Vector3(0, 1, 1), hr + Vector3(0, 6, 15), Color("e8eef6"), 2)
	var hz := 23.5 * s + (1.5 if s < 1.0 else 2.0)
	VoxelDraw.ellipsoid(m, Vector3(13.5, 14.0, hz), Vector3(4.8, 4.8, 4.7), SKIN)  # 頭
	VoxelDraw.ellipsoid(m, Vector3(13.5, 13.0, hz + 1.4), Vector3(5.3, 5.1, 4.2), hair, func(p): return p.y <= 14 or p.z >= hz + 2.4)
	if o.get("long_hair", false):
		VoxelDraw.fill(m, Vector3i(10, 8, int(hz) - 9), Vector3i(17, 10, int(hz)), hair)
	if o.get("beard", false):
		VoxelDraw.fill(m, Vector3i(11, 18, int(hz) - 4), Vector3i(16, 18, int(hz) - 3), hair)
	if o.get("hood", false):
		VoxelDraw.ellipsoid(m, Vector3(13.5, 13.0, hz + 0.8), Vector3(5.9, 5.8, 5.4), cloth.darkened(0.12), func(p): return p.y <= 15 or p.z >= hz + 3.0)
	for x in [11, 15]:
		VoxelDraw.fill(m, Vector3i(x, 18, int(hz)), Vector3i(x, 19, int(hz) + 1), DARK)  # 目
	return m

## 後ろへ倒して、あおむけに横たわらせる。
static func _lay_down(src: VoxelModel) -> VoxelModel:
	var vox := src.voxels()
	var y_min := src.size.y
	for p: Vector3i in vox:
		y_min = mini(y_min, p.y)
	var m := VoxelModel.new()
	m.size = Vector3i(src.size.x, src.size.z, src.size.y - y_min)
	for p: Vector3i in vox:
		m.set_voxel(Vector3i(p.x, src.size.z - 1 - p.z, p.y - y_min), vox[p])
	return m

## 塔の上の目（ブライト）。state：closed・half・open・crack（ひびが入って開いている）。前（+y）と少し上を見る。
static func eye(state := "open") -> VoxelModel:
	var key := "eye/" + state
	if not _cache.has(key):
		var m := VoxelModel.new()
		m.size = Vector3i(48, 48, 48)
		var lid := {"closed": 0.0, "half": 0.34}.get(state, 0.8) as float
		var c := Vector3(23.5, 23.5, 23.5)
		var gaze := Vector3(0.0, 0.86, 0.5).normalized()
		var up := Vector3(0.0, -0.5, 0.86)
		var shell := Color("6a5a9a")
		for z in 48:
			for y in 48:
				for x in 48:
					var v := Vector3(x, y, z) - c
					var r := v.length()
					if r > 22.0 or r < 18.5:
						continue
					var n := v / r
					var front := n.dot(gaze)
					var col := shell.lerp(Color("3a2f68"), 0.5 - 0.5 * n.z)
					if VoxelDraw.hash3(x / 3, y / 3, z / 3, 7) == 0:
						col = col.lightened(0.12)
					if front > 0.42:
						var h := n.dot(up)  # まぶたの上下
						var w := n.x
						var gap := lid * sqrt(maxf(0.0, 1.0 - w * w * 1.25))
						if absf(h) < gap:
							var a := acos(clampf(front, -1.0, 1.0))
							col = Color("fff6e0")
							if a < 0.20:
								col = Color("1a1030")
							elif a < 0.27:
								col = Color("fff2b0")
							elif a < 0.52:
								col = Color("ffb52e").lerp(Color("e0561e"), (a - 0.27) / 0.25)
							elif a < 0.57:
								col = Color("5a2a50")
							if state == "crack" and absf(w - 0.16 * sin(h * 17.0) - h * 0.35) < 0.045:
								col = Color("3a0820")
						elif absf(h) < gap + 0.07:
							col = Color("ffe08a") if lid > 0.0 else Color("241a44")
					m.set_voxel(Vector3i(x, y, z), col)
		_cache[key] = m
	return _cache[key]

## 村の灯り：石の台の上のランプ。lit で火がともる。
static func lantern(lit := true) -> VoxelModel:
	var key := "lantern/%s" % lit
	if not _cache.has(key):
		var m := VoxelModel.new()
		m.size = Vector3i(24, 24, 42)
		VoxelDraw.cylinder(m, Vector2(11.5, 11.5), 9.0, 0, 3, Color("8a8a92"))
		VoxelDraw.cylinder(m, Vector2(11.5, 11.5), 7.0, 4, 6, Color("a0a0a8"))
		VoxelDraw.cylinder(m, Vector2(11.5, 11.5), 3.0, 7, 18, Color("7a7a84"))
		VoxelDraw.cylinder(m, Vector2(11.5, 11.5), 6.0, 19, 20, GOLD)
		for a in 4:
			var v := Vector2.from_angle(a * PI / 2 + PI / 4) * 5.2 + Vector2(11.5, 11.5)
			VoxelDraw.fill(m, Vector3i(roundi(v.x), roundi(v.y), 21), Vector3i(roundi(v.x), roundi(v.y), 31), GOLD.darkened(0.2))
		VoxelDraw.cylinder(m, Vector2(11.5, 11.5), 6.5, 32, 33, GOLD)
		VoxelDraw.ellipsoid(m, Vector3(11.5, 11.5, 34), Vector3(5, 5, 4), GOLD.darkened(0.15), func(p): return p.z >= 34)
		m = VoxelShade.apply(m)
		if lit:
			VoxelDraw.ellipsoid(m, Vector3(11.5, 11.5, 25.5), Vector3(3.6, 3.6, 5.0), Color("ff9a2e"))
			VoxelDraw.ellipsoid(m, Vector3(11.5, 11.5, 25.0), Vector3(2.6, 3.9, 3.4), Color("fff0a0"))
		_cache[key] = m
	return _cache[key]

## 光る小さな玉（灯りのかけら・黒い光のかけら）。
static func mote(c: Color) -> VoxelModel:
	var key := "mote/" + c.to_html()
	if not _cache.has(key):
		var m := VoxelModel.new()
		m.size = Vector3i(12, 12, 12)
		VoxelDraw.ellipsoid(m, Vector3(5.5, 5.5, 5.5), Vector3(5, 5, 5), c)
		VoxelDraw.ellipsoid(m, Vector3(5.5, 7.0, 6.5), Vector3(3, 3, 3), c.lightened(0.55))
		_cache[key] = m
	return _cache[key]
