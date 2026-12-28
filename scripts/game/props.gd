class_name Props
extends RefCounted
## 主人公以外の物の模型（矢・たき火・宝箱・墓石・門・拾いもの・出口の矢印・魔法の弾・敵の弾・炎・狙いの印）。
## 主人公と同じ2倍の細かさで作り、ボクセル1つを本当の画面の1pxで描く（StackSprite.voxel_scale = VOXEL_SCALE）。
## 影は VoxelShade で主人公と同じように付ける（炎や魔法の弾は光っているので影を付けない）。作った模型は使い回す。
## 大きさは偶数にする（奇数だと真ん中に置いたとき本当の画面の半ピクセルずれる）。

const VOXEL_SCALE := 0.5

const SHAFT := Color("b07a46")
const ARROW_HEAD := Color("dfe7f0")
const POISON_HEAD := Color("8fdc5a")
const FEATHER := Color("f4f1ea")
const FEATHER_BAND := Color("d9463b")
const POISON_FEATHER := Color("5c9e3c")
## 矢の種類ごとの矢じりの色
const ARROW_HEADS := {Arrow.Kind.POISON: POISON_HEAD, Arrow.Kind.FIRE: Color("ff8a3a"), Arrow.Kind.IRON: Color("8a919c")}
## 素材の箱の色（素材ごと）と、道具のびんの色
const MATERIAL_TINT := {
	"hide": Color("a0704a"), "bone": Color("e8e0cc"), "scrap": Color("8a8f98"), "wood": Color("9a6a3c"), "herb": Color("6fbf5a"),
	"iron_ore": Color("6a6f7a"), "snow": Color("dff4ff"), "scale": Color("5f9a6a"), "old_steel": Color("7a8290"),
	"silver": Color("d8dde6"), "obsidian": Color("3a2f45"), "fire_stone": Color("e8602a"), "star_shard": Color("fff0a0"),
	"mist_moss": Color("6a9a8a"), "dark_shard": Color("5a4478"),
}
## 結晶・ボスの素材・印などの光る玉の色
const ORB_TINT := {
	"power_crystal": Color("e05ad0"), "ancient_crystal": Color("5ae0e0"), "refined_shard": Color("7cd468"),
	"giant_core": Color("9a9ca4"), "serpent_fang": Color("9be07a"), "lava_heart": Color("ff6a2a"),
	"crest": Color("d84050"), "cave_gem": Color("4ad0c0"), "flame_tail": Color("ff9030"),
	"twin_mirror": Color("c8d0ff"), "gear": Color("c8b070"), "bright_eye": Color("fff0a0"),
	"queen_sting": Color("f0c040"), "king_crown": Color("ffd84a"), "dark_crest": Color("7a58b8"),
	"seal_mt": Color("b8c0c8"), "seal_gr": Color("7cd468"), "seal_cs": Color("b09ae0"), "seal_lv": Color("ff7a3a"),
	"keepsake": Color("ff7a92"), "hook": Color("c0c8d8"),
}
const TOOL_TINT := {
	"potion": Color("ff8fb8"), "potion_m": Color("ff5f8f"), "potion_l": Color("e8304f"), "ether": Color("7fa8ff"),
	"power": Color("ff9a3a"), "guard": Color("8ab0c8"), "swift": Color("8fe38f"), "feather": Color("f4f1ea"), "bomb": Color("3a3a42"),
	"skill_book": Color("8a4a2a"), "elixir": Color("ffd84a"),
}

## 矢の長さ（ボクセル）と、模型の大きさ。矢の真ん中が模型の真ん中に来る
const ARROW_LEN := 20
const ARROW_BOX := Vector3i(6, 22, 22)
## 傾きの段（この角度ごとに模型を作る）と、一番の傾き
const PITCH_STEP := PI / 12.0
const PITCH_MAX := PI * 5.0 / 12.0

static var _cache := {}

## 飛んでいる矢の模型。pitch は上向きを正とする傾き（ラジアン）。PITCH_STEP ごとにまとめて使い回す。
static func arrow_model(kind: Arrow.Kind, pitch: float) -> VoxelModel:
	var q := roundi(clampf(pitch, -PITCH_MAX, PITCH_MAX) / PITCH_STEP)
	var key := "arrow|%d|%d" % [kind, q]
	if not _cache.has(key):
		_cache[key] = VoxelShade.apply(arrow_raw(kind, q * PITCH_STEP))
	return _cache[key]

## 影をつける前の矢。前（+y）が矢じり。軸は1本、矢じりは横に広い三角、後ろに上下左右の羽根。
static func arrow_raw(kind: Arrow.Kind, pitch: float) -> VoxelModel:
	var m := VoxelModel.new()
	m.size = ARROW_BOX
	var center := Vector3(ARROW_BOX) / 2.0 - Vector3(0.5, 0.5, 0.5)
	var fwd := Vector3(0, cos(pitch), sin(pitch))
	var up := Vector3(0, -sin(pitch), cos(pitch))  # 矢から見た上
	var head_c: Color = ARROW_HEADS.get(kind, ARROW_HEAD)
	var feather_c := POISON_FEATHER if kind == Arrow.Kind.POISON else FEATHER
	var half := ARROW_LEN / 2.0
	# 軸（後ろから前へ、半ボクセルずつ置いて切れ目がないように）
	for i in range(0, ARROW_LEN * 2):
		var t := -half + i * 0.5
		_put(m, center + fwd * t, SHAFT)
	# 矢じり：先へいくほど細い
	for i in 4:
		var t := half - i
		var w := mini(i, 2)
		for dx in range(-w, w + 1):
			_put(m, center + fwd * t + Vector3(dx * 0.5, 0, 0), head_c)
			_put(m, center + fwd * t + up * (dx * 0.5), head_c)
	# 羽根：後ろの5つぶん、横と上下に2つ出す。真ん中に赤い帯
	for i in 5:
		var t := -half + 1 + i
		var c := FEATHER_BAND if i == 2 and kind == Arrow.Kind.NORMAL else feather_c
		for side in [-2, -1, 1, 2]:
			_put(m, center + fwd * t + Vector3(side, 0, 0), c)
			_put(m, center + fwd * t + up * side, c)
	return m

static func _put(m: VoxelModel, p: Vector3, c: Color) -> void:
	m.set_voxel(Vector3i(p.round()), c)

# ---------------------------------------------------------------- 小物

const STONE := Color("8d8f94")
const ASH := Color("3a3030")
const LOG := Color("7a4a2a")
const WOOD_LIGHT := Color("a8743f")
const WOOD_DARK := Color("6e4526")
const GOLD := Color("ffd23f")
const IRON := Color("5a5f6b")
const GRAVE_STONE := Color("d8d4e8")
const GRAVE_MARK := Color("6c5c9a")
const FLAME_COLORS := [Color("e8452c"), Color("ff7a2e"), Color("ffb347"), Color("ffe27a"), Color("fff6d0")]
const EXIT_ARROW := Color("ffe27a")
const EXIT_ARROW_EDGE := Color("c9932e")
const NULL_BOLT := Color("c8b6ff")
const FIRE_BOLT := Color("ff8a3d")
const BULLET := Color("ffd23f")

## たき火：石の輪・灰・組んだまき・燃える炎。frame（0〜2）で炎の形が少し変わる（ゆらめき）。
static func bonfire(frame := 0) -> VoxelModel:
	var key := "bonfire|%d" % frame
	if not _cache.has(key):
		var m := VoxelModel.new()
		m.size = Vector3i(24, 24, 28)
		var c := Vector2(11.5, 11.5)
		VoxelDraw.cylinder(m, c, 7.0, 0, 0, ASH)
		for i in 9:
			var a := TAU * i / 9.0
			var p := c + Vector2.from_angle(a) * 9.0
			var tone := STONE.darkened(0.1 * (i % 3))
			VoxelDraw.ellipsoid(m, Vector3(p.x, p.y, 1.5), Vector3(2.6, 2.6, 2.2), tone)
		for i in 4:
			var a := TAU * i / 4.0 + 0.4
			var foot := c + Vector2.from_angle(a) * 6.5
			VoxelDraw.rod(m, Vector3(foot.x, foot.y, 1.0), Vector3(c.x, c.y, 9.0), LOG if i % 2 == 0 else WOOD_DARK)
		var shaded := VoxelShade.apply(m)
		_flame(shaded, Vector3(c.x, c.y, 4.0), 4.2, 19, frame)
		_cache[key] = shaded
	return _cache[key]

## かがり火（2026-11-26 の4回目の直し）：鉄の器に燃える炎。暗い地方の石の壁や柱の上に置き、まわりを照らす。frame（0〜2）でゆらめく。
static func brazier(frame := 0) -> VoxelModel:
	var key := "brazier|%d" % frame
	if not _cache.has(key):
		var m := VoxelModel.new()
		m.size = Vector3i(14, 14, 20)
		var c := Vector2(6.5, 6.5)
		VoxelDraw.cylinder(m, c, 2.0, 0, 1, IRON.darkened(0.2))
		VoxelDraw.cylinder(m, c, 4.5, 2, 4, IRON)
		VoxelDraw.cylinder(m, c, 3.5, 4, 4, ASH)
		var shaded := VoxelShade.apply(m)
		_flame(shaded, Vector3(c.x, c.y, 5.0), 3.2, 13, frame)
		_cache[key] = shaded
	return _cache[key]

## 炎（下が赤く、上ほど黄色く、真ん中は白っぽい）。base の高さから height だけ、半径 r から細くなる。
static func _flame(m: VoxelModel, base: Vector3, r: float, height: int, frame: int) -> void:
	for dz in height:
		var t := float(dz) / height
		var sway := sin(t * 5.0 + frame * 2.1) * 1.2 * t
		var rad := r * pow(1.0 - t, 0.75)
		if rad < 0.6:
			continue
		var cx := base.x + sway
		var cy := base.y + cos(t * 4.0 + frame * 1.7) * 0.8 * t
		for y in range(floori(cy - rad), ceili(cy + rad) + 1):
			for x in range(floori(cx - rad), ceili(cx + rad) + 1):
				var d := Vector2(x, y).distance_to(Vector2(cx, cy)) / rad
				if d > 1.0:
					continue
				# 炎の舌：ふちは上へいくほど切れ切れにする
				if d > 0.7 and VoxelDraw.hash3(x, y, dz + frame * 31, 4) == 0 and t > 0.3:
					continue
				var heat := clampf((1.0 - d) * 0.9 + (1.0 - t) * 0.35, 0.0, 1.0)
				var i := clampi(int(heat * FLAME_COLORS.size()), 0, FLAME_COLORS.size() - 1)
				m.set_voxel(Vector3i(x, y, int(base.z) + dz), FLAME_COLORS[i])

## 宝箱：板の箱にふた、金具の帯と、前の金の錠。前は +y。
static func chest() -> VoxelModel:
	if not _cache.has("chest"):
		var m := VoxelModel.new()
		m.size = Vector3i(22, 16, 16)
		VoxelDraw.fill(m, Vector3i(1, 1, 0), Vector3i(20, 14, 8), WOOD_LIGHT)
		for z in [2, 5]:
			VoxelDraw.fill(m, Vector3i(1, 1, z), Vector3i(20, 14, z), WOOD_DARK)  # 板の継ぎ目
		VoxelDraw.fill(m, Vector3i(2, 2, 0), Vector3i(19, 13, 8), WOOD_LIGHT)
		VoxelDraw.fill(m, Vector3i(1, 1, 9), Vector3i(20, 14, 9), WOOD_DARK)  # ふたの境目
		# 丸いふた
		for z in range(10, 15):
			var inset := maxi(0, z - 12)
			VoxelDraw.fill(m, Vector3i(1, 1 + inset, z), Vector3i(20, 14 - inset, z), WOOD_LIGHT)
		for x in [4, 5, 16, 17]:
			for p: Vector3i in m.voxels().keys():
				if p.x == x:
					m.set_voxel(p, IRON)
		VoxelDraw.fill(m, Vector3i(9, 15, 6), Vector3i(12, 15, 10), GOLD)
		m.set_voxel(Vector3i(10, 15, 7), WOOD_DARK)
		m.set_voxel(Vector3i(11, 15, 7), WOOD_DARK)
		_cache["chest"] = VoxelShade.apply(m)
	return _cache["chest"]

## 開けた宝箱（2026-11-26）：ふたが後ろに立ち、中が見える。中は空で、底に金色が少し光る。
static func chest_open() -> VoxelModel:
	if not _cache.has("chest_open"):
		var m := VoxelModel.new()
		m.size = Vector3i(22, 16, 22)
		VoxelDraw.fill(m, Vector3i(1, 1, 0), Vector3i(20, 14, 8), WOOD_LIGHT)
		for z in [2, 5]:
			VoxelDraw.fill(m, Vector3i(1, 1, z), Vector3i(20, 14, z), WOOD_DARK)
		for x in [4, 5, 16, 17]:
			for y in range(1, 15):
				for z in range(0, 9):
					if m.voxels().has(Vector3i(x, y, z)):
						m.set_voxel(Vector3i(x, y, z), IRON)
		# 中をくりぬく
		for x in range(3, 19):
			for y in range(3, 13):
				for z in range(3, 9):
					m.remove_voxel(Vector3i(x, y, z))
		VoxelDraw.fill(m, Vector3i(3, 3, 2), Vector3i(18, 12, 2), WOOD_DARK.darkened(0.4))
		for p in [Vector3i(6, 6, 3), Vector3i(12, 9, 3), Vector3i(15, 5, 3)]:
			m.set_voxel(p, GOLD)
		# 後ろに立ったふた
		VoxelDraw.fill(m, Vector3i(1, 0, 9), Vector3i(20, 2, 21), WOOD_LIGHT)
		VoxelDraw.fill(m, Vector3i(1, 2, 9), Vector3i(20, 2, 21), WOOD_DARK)
		for x in [4, 5, 16, 17]:
			VoxelDraw.fill(m, Vector3i(x, 0, 9), Vector3i(x, 0, 21), IRON)
		_cache["chest_open"] = VoxelShade.apply(m)
	return _cache["chest_open"]

## 墓石：遠くからでも見つけやすい、背の高い白っぽい石。上は丸く、前に十字を彫る。下に台。前は +y。
static func grave() -> VoxelModel:
	if not _cache.has("grave"):
		var m := VoxelModel.new()
		m.size = Vector3i(22, 14, 46)
		VoxelDraw.fill(m, Vector3i(1, 1, 0), Vector3i(20, 12, 3), GRAVE_STONE.darkened(0.15))
		for z in range(4, 46):
			var half := 8.0
			if z > 36:
				half = sqrt(maxf(0.0, 64.0 - pow(z - 36.0, 2.0) * 0.75))
			if half < 1.0:
				continue
			VoxelDraw.fill(m, Vector3i(roundi(10.5 - half), 3, z), Vector3i(roundi(10.5 + half) - 1, 10, z), GRAVE_STONE)
		VoxelDraw.fill(m, Vector3i(9, 10, 12), Vector3i(12, 10, 36), GRAVE_MARK)
		VoxelDraw.fill(m, Vector3i(5, 10, 27), Vector3i(16, 10, 30), GRAVE_MARK)
		_cache["grave"] = VoxelShade.apply(m)
	return _cache["grave"]

## 門（閉じた出口のマス）：丸太を並べた柵。先はとがり、鉄の帯でしめてある。どの向きの出口でも同じに見えるよう、マスいっぱいの四角。
static func gate() -> VoxelModel:
	if not _cache.has("gate"):
		var m := VoxelModel.new()
		m.size = Vector3i(28, 28, 46)
		for gy in 4:
			for gx in 4:
				var c := Vector2(3.5 + gx * 7.0, 3.5 + gy * 7.0)
				var top := 38 + (gx + gy * 3) % 3 * 2
				var tone := LOG if (gx + gy) % 2 == 0 else LOG.darkened(0.12)
				VoxelDraw.cylinder(m, c, 3.6, 0, top, tone)
				for z in range(top + 1, top + 6):
					VoxelDraw.cylinder(m, c, 3.6 * (1.0 - (z - top) / 6.0), z, z, tone.lightened(0.1))
		for z0 in [8, 30]:
			for p: Vector3i in m.voxels().keys():
				if p.z >= z0 and p.z <= z0 + 2 and (p.x <= 1 or p.x >= 26 or p.y <= 1 or p.y >= 26):
					m.set_voxel(p, IRON)
		_cache["gate"] = VoxelShade.apply(m)
	return _cache["gate"]

## 落ちている物（拾いもの・敵の落とし物）。品物の id で決める：装備は宝箱、お金は金貨、素材は色つきの小箱、
## 道具は色つきのびん（爆弾は黒い玉、帰りの羽は羽根）、矢は束、ボスの素材は光る玉。
static func pickup(id: String) -> VoxelModel:
	if ItemCatalog.exists(id) or Charms.is_charm(id) or id in ["skill_book", "elixir"]:
		return chest()  # F で開ける物（field.gd の is_chest）
	var key := "pickup|%s" % id
	if not _cache.has(key):
		var m := VoxelModel.new()
		if id == ItemCatalog.MONEY:
			# 金貨を3枚、少しずらして重ねる
			m.size = Vector3i(12, 12, 6)
			for i in 3:
				var c := Vector2(5.5 + (i % 2) * 1.5, 5.5 + (i / 2) * 1.0 - (i % 2))
				VoxelDraw.cylinder(m, c, 3.6, i * 2, i * 2 + 1, GOLD.darkened(0.25))
				VoxelDraw.cylinder(m, c, 2.6, i * 2 + 1, i * 2 + 1, GOLD)
		elif ItemCatalog.is_arrow(id):
			# 矢の束：3本を横に寝かせてひもでしばる
			var kind: int = Arrow.ID.find_key(id)
			m.size = Vector3i(20, 8, 4)
			var head: Color = ARROW_HEADS.get(kind, ARROW_HEAD)
			var feather := POISON_FEATHER if kind == Arrow.Kind.POISON else FEATHER
			for i in 3:
				var y := 2 + i * 2
				var z := 1 if i == 1 else 0
				VoxelDraw.fill(m, Vector3i(3, y, z), Vector3i(16, y, z), SHAFT)
				VoxelDraw.fill(m, Vector3i(17, y, z), Vector3i(19, y, z), head)
				VoxelDraw.fill(m, Vector3i(0, y, z), Vector3i(3, y, z), feather)
				m.set_voxel(Vector3i(1, y - 1, z), feather)
				m.set_voxel(Vector3i(1, y + 1, z), feather)
			VoxelDraw.fill(m, Vector3i(9, 1, 0), Vector3i(10, 7, 2), FEATHER_BAND)
		elif id == "bomb":
			m.size = Vector3i(10, 10, 12)
			VoxelDraw.ellipsoid(m, Vector3(4.5, 4.5, 4.0), Vector3(4.0, 4.0, 4.0), TOOL_TINT["bomb"])
			VoxelDraw.fill(m, Vector3i(4, 4, 8), Vector3i(5, 5, 9), WOOD_DARK)
			m.set_voxel(Vector3i(5, 5, 10), Color("ffcf4a"))
		elif id == "feather":
			m.size = Vector3i(16, 8, 4)
			VoxelDraw.rod(m, Vector3(1, 4, 0), Vector3(14, 3, 1), SHAFT, 1)
			for x in range(3, 14):
				var w := 2 if x < 11 else 1
				VoxelDraw.fill(m, Vector3i(x, 4 - w, 1), Vector3i(x, 4 + w, 1), TOOL_TINT["feather"])
		elif id == "skill_book":
			m.size = Vector3i(12, 12, 6)
			VoxelDraw.fill(m, Vector3i(2, 1, 0), Vector3i(9, 10, 4), TOOL_TINT["skill_book"])
			VoxelDraw.fill(m, Vector3i(3, 2, 1), Vector3i(10, 9, 3), Color("f0e8d0"))
			VoxelDraw.fill(m, Vector3i(2, 1, 4), Vector3i(9, 10, 5), TOOL_TINT["skill_book"].lightened(0.1))
			VoxelDraw.fill(m, Vector3i(4, 4, 5), Vector3i(7, 7, 5), GOLD)
		elif ItemCatalog.is_tool_item(id):
			# 薬：丸いびん・首・せん・光
			m.size = Vector3i(10, 10, 14)
			VoxelDraw.ellipsoid(m, Vector3(4.5, 4.5, 4.0), Vector3(3.8, 3.8, 3.8), TOOL_TINT.get(id, HeroModel.POTION))
			VoxelDraw.fill(m, Vector3i(4, 4, 8), Vector3i(5, 5, 10), HeroModel.GLASS_SHINE)
			VoxelDraw.fill(m, Vector3i(4, 4, 11), Vector3i(5, 5, 12), WOOD_DARK)
			m.set_voxel(Vector3i(3, 6, 6), HeroModel.GLASS_SHINE)
		elif MATERIAL_TINT.has(id):
			# 素材：板の小箱に、素材の色のかたまりを乗せる
			m.size = Vector3i(10, 10, 10)
			VoxelDraw.fill(m, Vector3i(1, 1, 0), Vector3i(8, 8, 5), WOOD_LIGHT)
			for z in [0, 5]:
				VoxelDraw.fill(m, Vector3i(1, 1, z), Vector3i(8, 8, z), WOOD_DARK)
			VoxelDraw.ellipsoid(m, Vector3(4.5, 4.5, 7.0), Vector3(3.0, 3.0, 2.2), MATERIAL_TINT[id])
		else:
			# 結晶・ボスの素材など：種類ごとの色の光る玉
			m.size = Vector3i(10, 10, 10)
			var orb_c: Color = ORB_TINT.get(id, Color("ffd36a"))
			VoxelDraw.ellipsoid(m, Vector3(4.5, 4.5, 4.5), Vector3.ONE * 4.0, orb_c)
			VoxelDraw.fill(m, Vector3i(3, 3, 6), Vector3i(4, 4, 7), orb_c.lightened(0.55))
		_cache[key] = VoxelShade.apply(m)
	return _cache[key]

## 出口の地面に置く、平たい矢印（ふちは少し暗い）。dir は向き（北＝(0,-1)、東＝(1,0) など）。
static func exit_arrow(dir: Vector2i = Vector2i(0, -1)) -> VoxelModel:
	var key := "exit|%d|%d" % [dir.x, dir.y]
	if not _cache.has(key):
		var n := 24
		var north := {}
		for y in 12:  # 矢じり
			for x in range(maxi(0, 11 - y), mini(n, 13 + y)):
				north[Vector2i(x, y)] = true
		for y in range(12, 24):  # 軸
			for x in range(8, 16):
				north[Vector2i(x, y)] = true
		var m := VoxelModel.new()
		m.size = Vector3i(n, n, 1)
		for q: Vector2i in north:
			var edge := false
			for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				if not north.has(q + d):
					edge = true
			var p := q
			match dir:
				Vector2i(1, 0):
					p = Vector2i(n - 1 - q.y, q.x)
				Vector2i(0, 1):
					p = Vector2i(n - 1 - q.x, n - 1 - q.y)
				Vector2i(-1, 0):
					p = Vector2i(q.y, n - 1 - q.x)
			m.set_voxel(Vector3i(p.x, p.y, 0), EXIT_ARROW_EDGE if edge else EXIT_ARROW)
		_cache[key] = m
	return _cache[key]

## 魔法の弾。無の弾は紫の結晶（とがった玉）、火の玉は外が赤く中が黄色い玉。光っているので影は付けない。
static func bolt(fire: bool) -> VoxelModel:
	var key := "bolt|%s" % fire
	if not _cache.has(key):
		var m := VoxelModel.new()
		m.size = Vector3i(8, 8, 8)
		var c := Vector3(3.5, 3.5, 3.5)
		if fire:
			VoxelDraw.ellipsoid(m, c, Vector3.ONE * 3.7, Color("e8452c"))
			VoxelDraw.ellipsoid(m, c + Vector3(-0.4, -0.4, 0.4), Vector3.ONE * 2.6, FIRE_BOLT)
			VoxelDraw.ellipsoid(m, c + Vector3(-0.8, -0.8, 0.8), Vector3.ONE * 1.4, Color("ffe27a"))
		else:
			for z in 8:
				var r := 3.6 - absf(z - 3.5)
				for y in 8:
					for x in 8:
						if absf(x - 3.5) + absf(y - 3.5) <= r + 0.5:
							m.set_voxel(Vector3i(x, y, z), NULL_BOLT if absf(x - 3.5) + absf(y - 3.5) > r - 1.0 else Color("f1ebff"))
		_cache[key] = m
	return _cache[key]

## 撃つ敵の弾：黄色い玉（下は少し暗い）。
static func bullet() -> VoxelModel:
	if not _cache.has("bullet"):
		var m := VoxelModel.new()
		m.size = Vector3i(6, 6, 6)
		VoxelDraw.ellipsoid(m, Vector3(2.5, 2.5, 2.5), Vector3.ONE * 2.8, BULLET.darkened(0.25))
		VoxelDraw.ellipsoid(m, Vector3(2.3, 2.3, 2.9), Vector3.ONE * 2.0, BULLET)
		m.set_voxel(Vector3i(1, 1, 4), Color("fff6d0"))
		_cache["bullet"] = m
	return _cache["bullet"]

## こころ灯りで飛ぶ、小さな光の粒（2026-12-26）。
static func light_mote() -> VoxelModel:
	if not _cache.has("light_mote"):
		var m := VoxelModel.new()
		m.size = Vector3i(5, 5, 5)
		VoxelDraw.ellipsoid(m, Vector3(2, 2, 2), Vector3.ONE * 2.2, Color("ffc94a"))
		VoxelDraw.ellipsoid(m, Vector3(2, 2, 2.4), Vector3.ONE * 1.3, Color("fff3c0"))
		_cache["light_mote"] = m
	return _cache["light_mote"]

## 地面の小さな炎（燃え広がった火・炎の雨）。
static func flame(frame := 0) -> VoxelModel:
	var key := "flame|%d" % frame
	if not _cache.has(key):
		var m := VoxelModel.new()
		m.size = Vector3i(12, 12, 16)
		_flame(m, Vector3(5.5, 5.5, 0.0), 5.0, 16, frame)
		_cache[key] = m
	return _cache[key]

## 火柱：太い炎の柱。上ほど明るく、ところどころふくらむ。
static func pillar() -> VoxelModel:
	if not _cache.has("pillar"):
		var m := VoxelModel.new()
		m.size = Vector3i(16, 16, 80)
		for z in 80:
			var t := z / 80.0
			var r := 6.8 - 0.6 * float(z % 12) / 12.0 - 1.5 * t
			for y in 16:
				for x in 16:
					var d := Vector2(x - 7.5, y - 7.5).length() / r
					if d > 1.0:
						continue
					var heat := clampf((1.0 - d) * 0.8 + t * 0.5, 0.0, 1.0)
					m.set_voxel(Vector3i(x, y, z), FLAME_COLORS[clampi(int(heat * FLAME_COLORS.size()), 0, FLAME_COLORS.size() - 1)])
		_cache["pillar"] = m
	return _cache["pillar"]

## 炎の雨の降る範囲（地面の上の、すけた輪）。r はゲームの座標のpx。
static func rain_ring(r: float) -> VoxelModel:
	var key := "rain|%d" % ceili(r)
	if not _cache.has(key):
		var rr := ceili(r) * 2.0  # ボクセルで
		var n := int(rr) * 2
		var m := VoxelModel.new()
		m.size = Vector3i(n, n, 1)
		for y in n:
			for x in n:
				var d := Vector2(x - n / 2.0 + 0.5, y - n / 2.0 + 0.5).length()
				if d <= rr and d >= rr - 3.0:
					m.set_voxel(Vector3i(x, y, 0), Color(1.0, 0.55, 0.2, 0.9))
				elif d < rr - 3.0 and (x + y) % 5 == 0 and (x - y) % 3 == 0:
					m.set_voxel(Vector3i(x, y, 0), Color(1.0, 0.45, 0.15, 0.5))
		_cache[key] = m
	return _cache[key]

## ボスの攻撃が落ちる所の印（2026-11-27）。当たる広さ r（ゲームの座標のpx）の赤い輪で、
## 中を埋める円が、落ちるまでに広がっていく（k は 0〜WARN_STEPS。WARN_STEPS で中がいっぱい）。
const WARN_STEPS := 5
static func warn_mark(r: float, k: int) -> VoxelModel:
	var key := "warn|%d|%d" % [ceili(r), k]
	if not _cache.has(key):
		var rr := ceili(r) * 2.0  # ボクセルで
		var n := int(rr) * 2 + 2
		var fill := rr * float(k) / WARN_STEPS
		var m := VoxelModel.new()
		m.size = Vector3i(n, n, 1)
		for y in n:
			for x in n:
				var d := Vector2(x - n / 2.0 + 0.5, y - n / 2.0 + 0.5).length()
				if d <= rr and d >= rr - 2.0:
					m.set_voxel(Vector3i(x, y, 0), Color(1.0, 0.28, 0.2, 0.85))
				elif d < fill and d >= fill - 2.0 and k < WARN_STEPS:
					m.set_voxel(Vector3i(x, y, 0), Color(1.0, 0.55, 0.35, 0.6))  # 広がっていく円のふち
				elif d < fill:
					m.set_voxel(Vector3i(x, y, 0), Color(1.0, 0.3, 0.22, 0.22 + 0.06 * k))
		_cache[key] = m
	return _cache[key]

## 攻撃が落ちたときや、ボスがまわりを払ったときに広がる衝撃の輪（細い輪と、内側のうすい輪）。
static func shock_ring(r: float, tint := Color(1.0, 0.92, 0.75)) -> VoxelModel:
	var key := "shock|%d|%s" % [ceili(r), tint.to_html()]
	if not _cache.has(key):
		var rr := ceili(r) * 2.0
		var n := int(rr) * 2 + 2
		var m := VoxelModel.new()
		m.size = Vector3i(n, n, 1)
		for y in n:
			for x in n:
				var d := Vector2(x - n / 2.0 + 0.5, y - n / 2.0 + 0.5).length()
				if d <= rr and d >= rr - 2.0:
					m.set_voxel(Vector3i(x, y, 0), Color(tint, 0.9))
				elif d < rr - 2.0 and d >= rr - 6.0:
					m.set_voxel(Vector3i(x, y, 0), Color(tint, 0.3))
		_cache[key] = m
	return _cache[key]

## 背の高い模型（火柱・光の柱・闇の柱）の、下から frac だけの写し。地面から立ち上がって見せるのに使う。
static func grown(m: VoxelModel, frac: float) -> VoxelModel:
	var key := "grown|%d|%d" % [m.get_instance_id(), int(frac * 100.0)]
	if not _cache.has(key):
		var g := VoxelModel.new()
		g.size = m.size
		var top := int(ceil(m.size.z * frac))
		var vox := m.voxels()
		for p: Vector3i in vox:
			if p.z < top:
				g.set_voxel(p, vox[p])
		_cache[key] = g
	return _cache[key]

## 光の柱（ブライト・らせん塔の番人の光、2026-11-27）。白く光る芯と、tint の色のすけたふち、足元の光の輪。
static func light_beam(tint := Color(1.0, 0.86, 0.45)) -> VoxelModel:
	var key := "beam|%s" % tint.to_html()
	if not _cache.has(key):
		var m := VoxelModel.new()
		m.size = Vector3i(18, 18, 96)
		for z in 96:
			var wob := 0.6 * sin(z * 0.35)
			for y in 18:
				for x in 18:
					var d := Vector2(x - 8.5, y - 8.5).length()
					if d <= 2.2 + wob * 0.3:
						m.set_voxel(Vector3i(x, y, z), Color(1.0, 1.0, 0.94))
					elif d <= 4.6 + wob:
						m.set_voxel(Vector3i(x, y, z), Color(tint.lerp(Color.WHITE, 0.35), 0.8))
					elif d <= 6.4 and VoxelDraw.hash3(x, y, z, 5) == 0:
						m.set_voxel(Vector3i(x, y, z), Color(tint, 0.45))  # まわりに舞う光の粒
					elif z <= 1 and d <= 8.5:
						m.set_voxel(Vector3i(x, y, z), Color(tint, 0.55))
		m.set_meta("glow_tint", tint.lerp(Color.WHITE, 0.3))
		_cache[key] = m
	return _cache[key]

## 村の裏口をふさぐ黒い霧（2026-12-27）。となりのマスまで はみ出す、平たい かたまりの重なり。上へ行くほど うすく切れる。
static func black_fog() -> VoxelModel:
	if not _cache.has("black_fog"):
		var m := VoxelModel.new()
		m.size = Vector3i(56, 56, 42)
		var tones := [Color("231a33"), Color("352a4a"), Color("4a3d66"), Color("2b2140")]
		for i in 15:
			var a := i * 2.4
			var far := 5.0 + i * 5 % 11
			var c := Vector3(27.5 + cos(a) * far, 27.5 + sin(a) * far, 2.0 + i * 2.5)
			var r := 15.0 - i * 0.62
			VoxelDraw.ellipsoid(m, c, Vector3(r, r * 0.72, 3.2), tones[i % 4])
		_cache["black_fog"] = m
	return _cache["black_fog"]

## 闇の柱（闇の王の剣・ブライトの闇の手、2026-11-27）。黒紫の柱で、ふちが紫に光り、上は指のように分かれる。
static func dark_pillar() -> VoxelModel:
	if not _cache.has("dark_pillar"):
		var m := VoxelModel.new()
		m.size = Vector3i(16, 16, 60)
		var core := Color("1c1028")
		var rim := Color("8a4fe0")
		for z in 60:
			var t := z / 60.0
			for y in 16:
				for x in 16:
					var v := Vector2(x - 7.5, y - 7.5)
					var d := v.length()
					var r := 6.5 - 2.0 * t
					if t > 0.65:
						# 上の方は5本の指：向きが指の間なら空ける
						var a := wrapf(v.angle() * 5.0 / TAU, 0.0, 1.0)
						if absf(a - 0.5) > 0.28 or d < 2.0:
							continue
						r = 6.0 - (t - 0.65) * 8.0
					if d > r:
						continue
					var c := rim if d > r - 1.2 else core
					if d <= r - 1.2 and VoxelDraw.hash3(x, y, z, 9) == 0:
						c = Color("4a2a78")
					m.set_voxel(Vector3i(x, y, z), c)
		m.set_meta("glow_tint", Color(0.65, 0.4, 1.0))
		_cache["dark_pillar"] = m
	return _cache["dark_pillar"]

## らせん塔の番人が山なりに投げる歯車（立てた輪。歯が8つ、真ん中に穴）。2026-12-26。
static func gear() -> VoxelModel:
	if not _cache.has("gear"):
		var m := VoxelModel.new()
		m.size = Vector3i(24, 24, 24)
		for z in 24:
			for x in 24:
				var d := Vector2(x - 11.5, z - 11.5)
				var r := d.length()
				var tooth := cos(d.angle() * 8.0) > 0.0
				if r < 3.0 or r > (11.5 if tooth else 8.5):
					continue
				for y in range(9, 15):
					m.set_voxel(Vector3i(x, y, z), Color("d2a24a") if r > 7.0 else Color("9a7434"))
		_cache["gear"] = VoxelShade.apply(m)
	return _cache["gear"]

## ボスが開ける奈落の、先に出るひび（地面の上に、明るい割れ目の線）。2026-11-25 夜の2回目の直し。
static func crack_mark() -> VoxelModel:
	if not _cache.has("crack_mark"):
		var m := VoxelModel.new()
		m.size = Vector3i(32, 32, 1)
		var rng := RandomNumberGenerator.new()
		rng.seed = 41
		for k in 4:  # 真ん中から外へ、ぎざぎざの割れ目を4本
			var p := Vector2(15.5, 15.5)
			var dir := Vector2.from_angle(k * TAU / 4.0 + rng.randf_range(-0.4, 0.4))
			for step in 16:
				var c := Vector2i(p.round())
				if c.x < 0 or c.y < 0 or c.x >= 32 or c.y >= 32:
					break
				m.set_voxel(Vector3i(c.x, c.y, 0), Color(1.0, 0.85, 0.55, 0.9))
				if c.x + 1 < 32:
					m.set_voxel(Vector3i(c.x + 1, c.y, 0), Color(0.25, 0.15, 0.1, 0.8))
				dir = dir.rotated(rng.randf_range(-0.5, 0.5))
				p += dir
		_cache["crack_mark"] = m
	return _cache["crack_mark"]

## 沈む高台の印：マスいっぱいの赤い光に、明るいひび（溶岩の地方は地面も赤黒いので、ひびだけでは見えない）。2026-12-26。
static func sink_mark() -> VoxelModel:
	if not _cache.has("sink_mark"):
		var m := VoxelModel.new()
		m.size = Vector3i(32, 32, 1)
		for y in 32:
			for x in 32:
				var edge := mini(mini(x, y), mini(31 - x, 31 - y))
				m.set_voxel(Vector3i(x, y, 0), Color(1.0, 0.35, 0.2, 0.95) if edge < 1 else Color(1.0, 0.28, 0.16, 0.42))
		var cracks := crack_mark()
		for p: Vector3i in cracks.voxels().keys():
			m.set_voxel(p, cracks.get_voxel(p))
		_cache["sink_mark"] = m
	return _cache["sink_mark"]

## ボスが開けた奈落（マスいっぱいの、深い黒い穴。ふちは割れた土）。
static func hole() -> VoxelModel:
	if not _cache.has("hole"):
		var m := VoxelModel.new()
		m.size = Vector3i(32, 32, 1)
		for y in 32:
			for x in 32:
				var edge := mini(mini(x, y), mini(31 - x, 31 - y))
				var c := Color(0.02, 0.01, 0.03)
				if edge < 2:
					c = Color(0.35, 0.24, 0.16) if (x * 7 + y * 3) % 5 != 0 else Color(0.2, 0.13, 0.09)
				elif edge < 5:
					c = Color(0.08, 0.05, 0.06)
				m.set_voxel(Vector3i(x, y, 0), c)
		_cache["hole"] = m
	return _cache["hole"]

## 鉄球の落ちる所に出す、すけた丸い影。
static func aim_shadow() -> VoxelModel:
	if not _cache.has("aim_shadow"):
		var m := VoxelModel.new()
		m.size = Vector3i(12, 12, 1)
		for y in 12:
			for x in 12:
				var d := Vector2(x - 5.5, y - 5.5).length()
				if d <= 5.8:
					m.set_voxel(Vector3i(x, y, 0), Color(0, 0, 0, 0.4 if d < 4.5 else 0.25))
		_cache["aim_shadow"] = m
	return _cache["aim_shadow"]

## 魔法の弾で狙う高さに浮かべる、赤い四角の輪（角は空ける）。
static func aim_ring() -> VoxelModel:
	if not _cache.has("aim_ring"):
		var m := VoxelModel.new()
		m.size = Vector3i(16, 16, 1)
		for i in 16:
			for t in 2:
				for p in [Vector3i(i, t, 0), Vector3i(i, 15 - t, 0), Vector3i(t, i, 0), Vector3i(15 - t, i, 0)]:
					if (i >= 2 and i <= 13) or t == 0:
						m.set_voxel(p, Color("ff5050"))
		_cache["aim_ring"] = m
	return _cache["aim_ring"]

# ---------------------------------------------------------------- 全体の地図（2026-11-25）で足した物

## 商人：大きな荷物を背負い、つばの広い帽子をかぶった人。v で服の色を変える（0 道具屋・1 武器屋・2 旅の商人）。前は +y。
static func merchant(v := 0) -> VoxelModel:
	return ActorModels.person("merchant%d" % v)

## ボスの像：台の上の、フードをかぶった大きな石の像。ボスがまだいないので、居場所の目印に置く。
## tint でボスごとに石の色を変える。前は +y。
static func statue(tint := Color("9a968e")) -> VoxelModel:
	var key := "statue/" + tint.to_html()
	if not _cache.has(key):
		var m := VoxelModel.new()
		m.size = Vector3i(30, 30, 62)
		VoxelDraw.fill(m, Vector3i(1, 1, 0), Vector3i(28, 28, 7), Color("8a857c"))
		VoxelDraw.fill(m, Vector3i(3, 3, 8), Vector3i(26, 26, 9), Color("a39e94"))
		VoxelDraw.ellipsoid(m, Vector3(14.5, 14.5, 26), Vector3(10, 8, 17), tint)  # 体
		VoxelDraw.ellipsoid(m, Vector3(14.5, 14.5, 46), Vector3(7, 7, 8), tint.darkened(0.08))  # 頭（フード）
		VoxelDraw.fill(m, Vector3i(11, 21, 44), Vector3i(18, 22, 48), Color("2a2530"))  # 顔の影
		m.set_voxel(Vector3i(12, 22, 46), Color("ffd23f"))  # 目が光る
		m.set_voxel(Vector3i(17, 22, 46), Color("ffd23f"))
		VoxelDraw.rod(m, Vector3(4, 16, 18), Vector3(6, 20, 34), tint.darkened(0.12), 3)  # 腕
		VoxelDraw.rod(m, Vector3(25, 16, 18), Vector3(23, 20, 34), tint.darkened(0.12), 3)
		_cache[key] = VoxelShade.apply(m)
	return _cache[key]

## ひびの入った岩：上から鉄球を落とすと砕ける（仕掛け）。黒い割れ目が上から入っている。
static func crack_rock(prize := false) -> VoxelModel:
	var key := "crack/%d" % int(prize)
	if not _cache.has(key):
		var m := VoxelModel.new()
		m.size = Vector3i(30, 30, 26)
		VoxelDraw.ellipsoid(m, Vector3(14.5, 14.5, 9), Vector3(14, 14, 15), Color("9a8f82"), func(p): return p.z >= 0)
		for p: Vector3i in m.voxels().keys():
			var on_crack := absi(p.x - 15 - int(sin(p.y * 0.5) * 2.0)) <= 0 or absi(p.y - 9 - p.x / 3) <= 0
			if on_crack and p.z > 4:
				m.set_voxel(p, Color("2a2420") if not prize else Color("ffd35a"))
			elif (p.x + p.y + p.z) % 7 == 0:
				m.set_voxel(p, Color("8a8074"))
		_cache[key] = VoxelShade.apply(m)
	return _cache[key]

## 茨：とげのある黒っぽい枝のからまり。炎の魔法で燃える（仕掛け）。
static func thorns() -> VoxelModel:
	if not _cache.has("thorns"):
		var m := VoxelModel.new()
		m.size = Vector3i(30, 30, 26)
		for i in 14:
			var a := Vector3(VoxelDraw.hash3(i, 1, 0, 28) + 1, VoxelDraw.hash3(i, 2, 0, 28) + 1, 0)
			var b := Vector3(VoxelDraw.hash3(i, 3, 0, 28) + 1, VoxelDraw.hash3(i, 4, 0, 28) + 1, 12 + VoxelDraw.hash3(i, 5, 0, 12))
			VoxelDraw.rod(m, a, b, Color("4a3a4a") if i % 2 == 0 else Color("3a4a32"), 2)
		for p: Vector3i in m.voxels().keys():
			if VoxelDraw.hash3(p.x, p.y, p.z, 9) == 0:
				m.set_voxel(p + Vector3i(0, 0, 1), Color("d9d0e0"))  # とげ
			elif VoxelDraw.hash3(p.x, p.y, p.z, 23) == 0:
				m.set_voxel(p, Color("9a3a6a"))  # 実
		_cache["thorns"] = VoxelShade.apply(m)
	return _cache["thorns"]

## つた：上の枝から垂れた、太いつたの幕。剣で斬れる（仕掛け）。
static func vines() -> VoxelModel:
	if not _cache.has("vines"):
		var m := VoxelModel.new()
		m.size = Vector3i(30, 30, 40)
		VoxelDraw.rod(m, Vector3(0, 14, 36), Vector3(29, 15, 37), Color("6e4526"), 3)  # 上の枝
		for i in 12:
			var x := 1 + i * 2.4
			var y := 14.5 + sin(i * 1.7) * 3.0
			var bottom := VoxelDraw.hash3(i, 7, 0, 5)
			for z in range(bottom, 36):
				var sway := sin(z * 0.35 + i) * 1.2
				var c := Color("3f8a3a") if (z + i) % 5 != 0 else Color("62b04a")
				m.set_voxel(Vector3i(roundi(x + sway * 0.3), roundi(y + sway), z), c)
				if (z + i * 3) % 7 == 0:
					m.set_voxel(Vector3i(roundi(x + sway * 0.3) + 1, roundi(y + sway), z), Color("7cc24c"))  # 葉
		_cache["vines"] = VoxelShade.apply(m)
	return _cache["vines"]

## 弓の的：杭の上の、赤と白の丸い的。hit なら当たった後（緑に変わり、矢が刺さっている）。
static func target(hit := false) -> VoxelModel:
	var key := "target/%d" % int(hit)
	if not _cache.has(key):
		var m := VoxelModel.new()
		m.size = Vector3i(24, 24, 44)
		VoxelDraw.fill(m, Vector3i(10, 10, 0), Vector3i(13, 13, 26), WOOD_DARK)
		var c := Vector2(11.5, 32)
		for z in range(22, 43):
			for x in 24:
				var d := Vector2(x, z).distance_to(c)
				if d > 10.0:
					continue
				var ring := int(d / 2.5)
				var col := (Color("e83a2e") if ring % 2 == 0 else Color("f4efe4")) if not hit else (Color("5aa83a") if ring % 2 == 0 else Color("e4f4d4"))
				VoxelDraw.fill(m, Vector3i(x, 12, z), Vector3i(x, 13, z), col)
		if hit:
			VoxelDraw.rod(m, Vector3(11, 13, 32), Vector3(11, 22, 34), SHAFT, 1)
		_cache[key] = VoxelShade.apply(m)
	return _cache[key]

## 神秘の塔の封印の門：白い石の板に、青く光る紋。地方のボスを4体倒すと開けられる。
static func seal() -> VoxelModel:
	if not _cache.has("seal"):
		var m := VoxelModel.new()
		m.size = Vector3i(28, 28, 50)
		VoxelDraw.fill(m, Vector3i(0, 9, 0), Vector3i(27, 18, 44), Color("d8d4e8"))
		for z in range(45, 50):
			VoxelDraw.fill(m, Vector3i(z - 45, 9, z), Vector3i(27 - (z - 45), 18, z), Color("c9c3d9"))
		var c := Vector2(13.5, 24)
		for z in range(8, 42):
			for x in 28:
				var d := Vector2(x, z).distance_to(c)
				if absf(d - 9.0) < 0.8 or absf(d - 4.0) < 0.7 or (absf(x - 13.5) < 0.8 and absf(z - 24) < 12):
					m.set_voxel(Vector3i(x, 18, z), Color("7ad8ff"))
					m.set_voxel(Vector3i(x, 9, z), Color("7ad8ff"))
		_cache["seal"] = VoxelShade.apply(m)
	return _cache["seal"]

# ---- 2026-11-26（3回目の直し）：仕掛けを増やした

## 鉄格子（押し板とレバーで上がる）：マスいっぱいの太い鉄の棒の列と、上下の横木。
static func bars() -> VoxelModel:
	if not _cache.has("bars"):
		var m := VoxelModel.new()
		m.size = Vector3i(28, 28, 44)
		var bar := Color("5a5f6a")
		for i in 6:
			var x := 2.5 + i * 4.6
			VoxelDraw.cylinder(m, Vector2(x, 14), 1.4, 0, 40, bar if i % 2 == 0 else bar.lightened(0.08))
		VoxelDraw.fill(m, Vector3i(0, 12, 36), Vector3i(27, 15, 40), Color("444852"))
		VoxelDraw.fill(m, Vector3i(0, 12, 4), Vector3i(27, 15, 7), Color("444852"))
		for x in [0, 1, 26, 27]:
			VoxelDraw.fill(m, Vector3i(x, 11, 0), Vector3i(x, 16, 43), Color("6a6052"))  # 石の柱
		for p: Vector3i in m.voxels().keys():
			if VoxelDraw.hash3(p.x, p.y, p.z, 13) == 0 and p.x > 1 and p.x < 26:
				m.set_voxel(p, Color("8a5a3a"))  # さび
		_cache["bars"] = VoxelShade.apply(m)
	return _cache["bars"]

## 押し板：地面に埋めた石の板。down なら沈んで、光る印が見える。
static func plate(down := false) -> VoxelModel:
	var key := "plate/%d" % int(down)
	if not _cache.has(key):
		var m := VoxelModel.new()
		m.size = Vector3i(28, 28, 4)
		var top := 1 if down else 3
		VoxelDraw.fill(m, Vector3i(2, 2, 0), Vector3i(25, 25, 0), Color("4a4650"))  # 枠
		VoxelDraw.fill(m, Vector3i(4, 4, 0), Vector3i(23, 23, top), Color("8f8a80") if not down else Color("6f6a62"))
		var mark := Color("ffd27a") if down else Color("5a5650")
		for i in range(7, 21):
			m.set_voxel(Vector3i(i, 13, top), mark)
			m.set_voxel(Vector3i(13, i, top), mark)
		_cache[key] = VoxelShade.apply(m)
	return _cache[key]

## レバー：石の台に立てた木の棒。on なら倒れている（引いた後）。
static func lever(on := false) -> VoxelModel:
	var key := "lever/%d" % int(on)
	if not _cache.has(key):
		var m := VoxelModel.new()
		m.size = Vector3i(24, 24, 30)
		VoxelDraw.fill(m, Vector3i(5, 7, 0), Vector3i(18, 16, 7), Color("7a7468"))
		VoxelDraw.fill(m, Vector3i(6, 8, 8), Vector3i(17, 15, 8), Color("8f887a"))
		var tip := Vector3(11.5, 3, 12) if on else Vector3(11.5, 20, 27)
		VoxelDraw.rod(m, Vector3(11.5, 11.5, 8), tip, WOOD_DARK, 2)
		VoxelDraw.ellipsoid(m, tip, Vector3(2.5, 2.5, 2.5), Color("e8463a") if not on else Color("5aa83a"))
		_cache[key] = VoxelShade.apply(m)
	return _cache[key]

## 魔法の水晶：台座の上に浮かぶ、とがった青い水晶。lit なら明るく光る（影なし）。
static func crystal(lit := false) -> VoxelModel:
	var key := "crystal/%d" % int(lit)
	if not _cache.has(key):
		var m := VoxelModel.new()
		m.size = Vector3i(24, 24, 44)
		VoxelDraw.fill(m, Vector3i(4, 4, 0), Vector3i(19, 19, 5), Color("6a6478"))
		VoxelDraw.fill(m, Vector3i(6, 6, 6), Vector3i(17, 17, 7), Color("7f7890"))
		var base := Color("9fe8ff") if lit else Color("5a7fd0")
		for z in range(12, 42):
			var t := 1.0 - absf(z - 24.0) / 18.0
			var r := maxf(0.6, 6.5 * t)
			for y in 24:
				for x in 24:
					var d := absf(x - 11.5) + absf(y - 11.5)  # ひし形の断面
					if d <= r:
						var c := base.lightened(0.25) if (x + z) % 5 == 0 else base
						m.set_voxel(Vector3i(x, y, z), c)
		_cache[key] = VoxelShade.apply(m) if not lit else m
	return _cache[key]

## もろい壁：ひびだらけのレンガの壁。爆弾で崩れる。
static func brittle_wall() -> VoxelModel:
	if not _cache.has("brittle"):
		var m := VoxelModel.new()
		m.size = Vector3i(28, 28, 40)
		for z in 40:
			for y in range(6, 22):
				for x in 28:
					var row := z / 5
					var off := 4 if row % 2 == 0 else 0
					var mortar := z % 5 == 4 or (x + off) % 9 == 8
					var c := Color("8a6a58") if not mortar else Color("5a4a42")
					if (row + (x + off) / 9) % 3 == 0 and not mortar:
						c = Color("9a7a64")
					m.set_voxel(Vector3i(x, y, z), c)
		# 大きなひび（黒い線）
		for z in range(2, 38):
			var x := 14 + roundi(sin(z * 0.45) * 4.0)
			for y in range(6, 22):
				if y == 6 or y == 21:
					m.set_voxel(Vector3i(x, y, z), Color("1e1816"))
		for x in range(4, 24):
			var z := 20 + roundi(sin(x * 0.6) * 3.0)
			m.set_voxel(Vector3i(x, 21, z), Color("1e1816"))
			m.set_voxel(Vector3i(x, 6, z), Color("1e1816"))
		_cache["brittle"] = VoxelShade.apply(m)
	return _cache["brittle"]

## 町の人・旅人（形は ActorModels.person）。
static func villager(look := "traveler") -> VoxelModel:
	return ActorModels.person(look)

## 看板（2026-11-26、ヒント）：杭に打ちつけた板。前は +y。
static func signboard() -> VoxelModel:
	if not _cache.has("signboard"):
		var m := VoxelModel.new()
		m.size = Vector3i(22, 10, 30)
		VoxelDraw.fill(m, Vector3i(10, 4, 0), Vector3i(11, 5, 18), WOOD_DARK)  # 杭
		VoxelDraw.fill(m, Vector3i(2, 3, 14), Vector3i(19, 6, 26), WOOD_LIGHT)  # 板
		VoxelDraw.fill(m, Vector3i(2, 6, 14), Vector3i(19, 6, 14), WOOD_DARK)
		for row in [17, 20, 23]:
			VoxelDraw.fill(m, Vector3i(5, 7, row), Vector3i(16 - (row % 3) * 2, 7, row), Color("3a2a1a"))  # 文字のすじ
		_cache["signboard"] = VoxelShade.apply(m)
	return _cache["signboard"]

## 転がる岩（2026-11-26 独自の開発1）：丸い大岩。上に苔、まわりにひび。押すと崖から転がり落ちる。
static func boulder() -> VoxelModel:
	if not _cache.has("boulder"):
		var m := VoxelModel.new()
		m.size = Vector3i(26, 26, 25)
		var rock := Color("8f8a80")
		VoxelDraw.ellipsoid(m, Vector3(12.5, 12.5, 12.0), Vector3(12.2, 12.2, 12.0), rock)
		for p: Vector3i in m.voxels().keys():
			var h := VoxelDraw.hash3(p.x, p.y, p.z, 9)
			if p.z >= 18 and h < 6:
				m.set_voxel(p, Color("5f7f3a") if h < 4 else Color("7a9a48"))  # 苔
			elif absi(p.x - 8 - int(sin(p.z * 0.6) * 2.0)) == 0 and p.y > 14 and p.z > 4 and p.z < 18:
				m.set_voxel(p, Color("3a342c"))  # ひび
			elif h == 6:
				m.set_voxel(p, rock.darkened(0.14))
			elif h == 7:
				m.set_voxel(p, rock.lightened(0.08))
		_cache["boulder"] = VoxelShade.apply(m)
	return _cache["boulder"]

## 幻の橋の板（2026-11-26 独自の開発1）：マスいっぱいの、青白く光る石の板（厚さ SLAB_Z）。ふちに光る線。
const SLAB_Z := 4
static func phantom_slab() -> VoxelModel:
	if not _cache.has("phantom_slab"):
		var m := VoxelModel.new()
		m.size = Vector3i(32, 32, SLAB_Z)
		var stone := Color("a8c8f0")
		var glow := Color("e8f6ff")
		for x in 32:
			for y in 32:
				var edge := x <= 1 or y <= 1 or x >= 30 or y >= 30
				for z in SLAB_Z:
					var c := glow if (edge and z == SLAB_Z - 1) else stone.darkened(0.08 * (SLAB_Z - 1 - z))
					if not edge and z == SLAB_Z - 1 and VoxelDraw.hash3(x, y, 0, 11) == 0:
						c = glow
					m.set_voxel(Vector3i(x, y, z), c)
		_cache["phantom_slab"] = m  # 光っているので影は付けない
	return _cache["phantom_slab"]

## 瞳の印（幻の橋のはじまりの床）：床に描いた目。目は +y を向く（turn で橋の向きへ）。
static func eye_rune() -> VoxelModel:
	if not _cache.has("eye_rune"):
		var m := VoxelModel.new()
		m.size = Vector3i(28, 28, 2)
		var line := Color("8ad0ff")
		var pupil := Color("fff0a0")
		for x in 28:
			for y in 28:
				var dx := (x - 13.5) / 12.0
				var dy := (y - 13.5) / 7.0
				var lid := absf(dx) <= 1.0 and absf(dy) <= 1.0 - dx * dx
				var inner := absf(dx) <= 0.84 and absf(dy) <= (1.0 - dx * dx) * 0.7
				if lid and not inner:
					m.set_voxel(Vector3i(x, y, 0), line)
				var pd := Vector2(x - 13.5, y - 16.0).length()
				if pd <= 3.2:
					m.set_voxel(Vector3i(x, y, 1), pupil)
				elif pd <= 4.2:
					m.set_voxel(Vector3i(x, y, 0), line)
		# 目の向く方（+y）の先に、三角の印
		for i in 4:
			VoxelDraw.fill(m, Vector3i(10 + i, 23 + i, 0), Vector3i(17 - i, 23 + i, 0), line)
		_cache["eye_rune"] = m
	return _cache["eye_rune"]

## 祠の門（2026-12-24）：太い石の柱2本とまぐさ石、奥は暗く、上に瞳の印。+y が正面。
static func shrine_gate() -> VoxelModel:
	if not _cache.has("shrine_gate"):
		var m := VoxelModel.new()
		m.size = Vector3i(40, 28, 52)
		var stone := Color("8f8c9c")
		VoxelDraw.fill(m, Vector3i(1, 2, 0), Vector3i(38, 25, 3), stone.darkened(0.12))
		VoxelDraw.fill(m, Vector3i(9, 5, 4), Vector3i(30, 10, 35), Color("17141f"))  # 奥の暗がり
		for x in [2, 29]:
			VoxelDraw.fill(m, Vector3i(x, 5, 4), Vector3i(x + 8, 20, 35), stone)
			VoxelDraw.fill(m, Vector3i(x - 1, 4, 32), Vector3i(x + 9, 21, 35), stone.lightened(0.1))
		VoxelDraw.fill(m, Vector3i(0, 4, 36), Vector3i(39, 21, 44), stone.lightened(0.04))
		VoxelDraw.fill(m, Vector3i(6, 6, 45), Vector3i(33, 19, 48), stone.darkened(0.06))
		for p: Vector3i in m.voxels().keys():
			if VoxelDraw.hash3(p.x / 2, p.y / 2, p.z / 2, 9) == 0 and p.z > 28 and p.z < 47:
				m.set_voxel(p, Color("6f8f5a"))  # 苔
		for x in range(12, 28):
			for z in range(37, 44):
				var dx := (x - 19.5) / 7.5
				var dz := (z - 40.0) / 3.2
				if absf(dz) <= 1.0 - dx * dx:
					m.set_voxel(Vector3i(x, 21, z), Color("fff0a0") if Vector2(x - 19.5, z - 40.0).length() < 2.0 else Color("8ad0ff"))
		_cache["shrine_gate"] = VoxelShade.apply(m)
	return _cache["shrine_gate"]

## 試練の階段の門（2026-12-24）：奥の光へ上っていく石の階段と、火をともした2本の柱。+y が正面。
static func trial_gate() -> VoxelModel:
	if not _cache.has("trial_gate"):
		var m := VoxelModel.new()
		m.size = Vector3i(40, 30, 58)
		var stone := Color("a59a88")
		VoxelDraw.fill(m, Vector3i(1, 1, 0), Vector3i(38, 28, 2), stone.darkened(0.2))
		for i in 6:  # 階段（手前が低い）
			VoxelDraw.fill(m, Vector3i(9, 5, 3 + i * 3), Vector3i(30, 25 - i * 3, 5 + i * 3), stone.lightened(0.03 * i))
			VoxelDraw.fill(m, Vector3i(9, 23 - i * 3, 5 + i * 3), Vector3i(30, 25 - i * 3, 5 + i * 3), stone.lightened(0.18 + 0.03 * i))
		VoxelDraw.fill(m, Vector3i(10, 3, 21), Vector3i(29, 4, 44), Color("ffe6a0"))  # 奥の光
		VoxelDraw.fill(m, Vector3i(14, 5, 21), Vector3i(25, 5, 40), Color("fff8dc"))
		for x in [2, 31]:
			VoxelDraw.fill(m, Vector3i(x, 3, 3), Vector3i(x + 6, 12, 44), stone.darkened(0.05))
			VoxelDraw.fill(m, Vector3i(x - 1, 2, 40), Vector3i(x + 7, 13, 44), stone.lightened(0.12))
			VoxelDraw.fill(m, Vector3i(x + 1, 5, 45), Vector3i(x + 5, 10, 46), Color("5a4a3a"))
			VoxelDraw.fill(m, Vector3i(x + 1, 6, 47), Vector3i(x + 5, 9, 49), Color("ff8a2a"))
			VoxelDraw.fill(m, Vector3i(x + 2, 7, 50), Vector3i(x + 4, 8, 53), Color("ffd84a"))
		VoxelDraw.fill(m, Vector3i(1, 3, 45), Vector3i(38, 11, 45), stone.darkened(0.1))
		VoxelDraw.fill(m, Vector3i(9, 3, 45), Vector3i(30, 11, 50), stone.lightened(0.05))
		for k in 3:  # 横木に、上を指す印
			for x in range(16 + k * 2, 24 - k * 2):
				m.set_voxel(Vector3i(x, 12, 46 + k), Color("ffd84a"))
		_cache["trial_gate"] = VoxelShade.apply(m)
	return _cache["trial_gate"]

## 祠の石碑（2026-12-24）：文字が青く光る石の板。+y が正面。
static func stone_tablet() -> VoxelModel:
	if not _cache.has("stone_tablet"):
		var m := VoxelModel.new()
		m.size = Vector3i(24, 16, 32)
		var stone := Color("9a96a8")
		VoxelDraw.fill(m, Vector3i(1, 2, 0), Vector3i(22, 13, 3), stone.darkened(0.15))
		for z in range(4, 30):
			var cut := maxi(0, z - 25)
			VoxelDraw.fill(m, Vector3i(3 + cut, 5, z), Vector3i(20 - cut, 10, z), stone)
		for row in 5:
			for x in range(6, 18):
				if VoxelDraw.hash3(x / 2, row, 3, 4) != 0:
					m.set_voxel(Vector3i(x, 10, 9 + row * 3), Color("8ad0ff"))
		_cache["stone_tablet"] = VoxelShade.apply(m)
	return _cache["stone_tablet"]

## 祠の明かり（2026-12-24）：石の台の上に、青く光る玉。
static func eye_lamp() -> VoxelModel:
	if not _cache.has("eye_lamp"):
		var m := VoxelModel.new()
		m.size = Vector3i(16, 16, 32)
		VoxelDraw.fill(m, Vector3i(2, 2, 0), Vector3i(13, 13, 2), Color("6d6a7a"))
		VoxelDraw.cylinder(m, Vector2(7.5, 7.5), 3.2, 3, 16, Color("8f8c9c"))
		VoxelDraw.fill(m, Vector3i(3, 3, 17), Vector3i(12, 12, 18), Color("a5a2b2"))
		VoxelDraw.ellipsoid(m, Vector3(7.5, 7.5, 23), Vector3(4.2, 4.2, 4.6), Color("bff0ff"))
		m = VoxelShade.apply(m)
		_cache["eye_lamp"] = m
	return _cache["eye_lamp"]

## 風の輪（2026-12-24）：床の輪と、飛ぶ向き（+y）の大きな矢じり。
static func wind_ring() -> VoxelModel:
	if not _cache.has("wind_ring"):
		var m := VoxelModel.new()
		m.size = Vector3i(30, 30, 2)
		for x in 30:
			for y in 30:
				var d := Vector2(x - 14.5, y - 14.5).length()
				if d <= 14.0 and d >= 11.6:
					m.set_voxel(Vector3i(x, y, 0), Color("7ee0a0"))
				var row := y - 7  # 矢じり2つ
				for k in [0, 7]:
					var w: int = row - k
					if w >= 0 and w < 8 and absf(x - 14.5) <= 7.5 - w and absf(x - 14.5) >= 4.0 - w:
						m.set_voxel(Vector3i(x, y, 1), Color("eaffd8"))
		_cache["wind_ring"] = m
	return _cache["wind_ring"]

## 風で着く所の印。
static func wind_mark() -> VoxelModel:
	if not _cache.has("wind_mark"):
		var m := VoxelModel.new()
		m.size = Vector3i(30, 30, 2)
		for x in 30:
			for y in 30:
				var d := Vector2(x - 14.5, y - 14.5).length()
				if d <= 13.0 and d >= 10.0 or d <= 4.0:
					m.set_voxel(Vector3i(x, y, 1), Color("eaffd8"))
		_cache["wind_mark"] = m
	return _cache["wind_mark"]

const LIFT_COLORS := [Color("4a86d8"), Color("d85a4a")]

## 向きで上がる石の、床の印（下がっている間）。縦の棒は北と南、横の棒は東と西。
static func lift_mark(axis: int) -> VoxelModel:
	var key := "lift_mark/%d" % axis
	if not _cache.has(key):
		var m := VoxelModel.new()
		m.size = Vector3i(32, 32, 1)
		_lift_top(m, axis, 0)
		_cache[key] = m
	return _cache[key]

static func _lift_top(m: VoxelModel, axis: int, z: int) -> void:
	var c: Color = LIFT_COLORS[axis]
	for x in 32:
		for y in 32:
			var edge := x <= 2 or y <= 2 or x >= 29 or y >= 29
			var along := (y if axis == 0 else x) - 15.5
			var across := absf((x if axis == 0 else y) - 15.5)
			var arrow := absf(along) <= 11.0 and across <= (2.0 if absf(along) < 5.0 else 11.0 - absf(along))
			m.set_voxel(Vector3i(x, y, z), c.lightened(0.45) if arrow else (c.lightened(0.15) if edge else c.darkened(0.35)))

## 上がった石（levels 段の高さ、k は 1〜4 の伸びぐあい）。輪切りの間はゲームの座標の1px（layer_px = 1）。
static func lift_block(axis: int, levels: int, k := 4) -> VoxelModel:
	var key := "lift_block/%d/%d/%d" % [axis, levels, k]
	if not _cache.has(key):
		var m := VoxelModel.new()
		var top := maxi(1, levels * StackSprite.LEVEL_PX * k / 4)
		m.size = Vector3i(32, 32, top)
		var c: Color = LIFT_COLORS[axis]
		for z in top - 1:
			var band := z % StackSprite.LEVEL_PX
			for i in 32:
				for t in 2:
					for p in [Vector2i(i, t), Vector2i(i, 31 - t), Vector2i(t, i), Vector2i(31 - t, i)]:
						var shade := 0.42 if band == 0 else (0.3 if p.y >= 30 or p.x <= 1 else 0.5)
						if band in [3, 4] and p.x in range(10, 22) or band in [3, 4] and p.y in range(10, 22):
							shade -= 0.22
						m.set_voxel(Vector3i(p.x, p.y, z), c.darkened(shade))
		_lift_top(m, axis, top - 1)
		_cache[key] = m
	return _cache[key]

## 満ち引きする溶岩の面（マスいっぱい、2枚）。
static func lava_sheet(v: int) -> VoxelModel:
	var key := "lava_sheet/%d" % v
	if not _cache.has(key):
		_cache[key] = VoxelModel.from_images(Terrain.water_model(1, 1, v, false, false, true).slices().slice(-2))
	return _cache[key]

## 島のふちの、満ち引きする溶岩。下へ levels 段ぶん、流れ落ちて見える横の面が付く。
static func lava_edge(v: int, levels: int) -> VoxelModel:
	var key := "lava_edge/%d/%d" % [v, levels]
	if not _cache.has(key):
		_cache[key] = Terrain.water_model(1, levels, v, false, true, true)
	return _cache[key]

## 主人公の家のベッド。
static func home_bed() -> VoxelModel:
	if not _cache.has("home_bed"):
		var m := VoxelModel.new()
		m.size = Vector3i(22, 28, 18)
		VoxelDraw.fill(m, Vector3i(2, 2, 0), Vector3i(19, 25, 4), WOOD_DARK)
		VoxelDraw.fill(m, Vector3i(2, 2, 4), Vector3i(19, 5, 16), WOOD_LIGHT)  # 枕元の板
		VoxelDraw.fill(m, Vector3i(3, 5, 5), Vector3i(18, 24, 9), Color("f2ead8"))  # シーツ
		VoxelDraw.fill(m, Vector3i(3, 11, 5), Vector3i(18, 24, 10), Color("3a7bd5"))  # 青い毛布
		VoxelDraw.fill(m, Vector3i(6, 6, 9), Vector3i(15, 10, 11), Color("fff8ec"))  # 枕
		_cache["home_bed"] = VoxelShade.apply(m)
	return _cache["home_bed"]

## 主人公の家のランプ台。
static func home_lamp() -> VoxelModel:
	if not _cache.has("home_lamp"):
		var m := VoxelModel.new()
		m.size = Vector3i(18, 18, 26)
		VoxelDraw.fill(m, Vector3i(3, 3, 0), Vector3i(14, 14, 11), WOOD_LIGHT)
		VoxelDraw.fill(m, Vector3i(3, 3, 11), Vector3i(14, 14, 12), WOOD_DARK)
		VoxelDraw.fill(m, Vector3i(6, 6, 13), Vector3i(11, 11, 14), STONE)
		VoxelDraw.fill(m, Vector3i(7, 7, 15), Vector3i(10, 10, 21), Color("ffcf5a"))
		VoxelDraw.fill(m, Vector3i(8, 8, 17), Vector3i(9, 9, 22), Color("fff6c4"))
		_cache["home_lamp"] = VoxelShade.apply(m)
	return _cache["home_lamp"]

## 町の主人公の家の前に立てる目印の提灯（青と金の柱に明かり）。
static func house_lantern() -> VoxelModel:
	if not _cache.has("house_lantern"):
		var m := VoxelModel.new()
		m.size = Vector3i(14, 14, 30)
		VoxelDraw.fill(m, Vector3i(5, 5, 0), Vector3i(8, 8, 2), STONE)
		VoxelDraw.fill(m, Vector3i(6, 6, 3), Vector3i(7, 7, 20), WOOD_DARK)
		VoxelDraw.fill(m, Vector3i(4, 4, 20), Vector3i(9, 9, 25), Color("3a7bd5"))
		VoxelDraw.fill(m, Vector3i(5, 5, 21), Vector3i(8, 8, 24), Color("ffe484"))
		VoxelDraw.fill(m, Vector3i(4, 4, 26), Vector3i(9, 9, 27), WOOD_DARK)
		_cache["house_lantern"] = VoxelShade.apply(m)
	return _cache["house_lantern"]

## 家の玄関マット（平たい敷物）。
static func door_mat() -> VoxelModel:
	if not _cache.has("door_mat"):
		var m := VoxelModel.new()
		m.size = Vector3i(24, 16, 1)
		VoxelDraw.fill(m, Vector3i(0, 0, 0), Vector3i(23, 15, 0), Color("8a3e30"))
		VoxelDraw.fill(m, Vector3i(2, 2, 0), Vector3i(21, 13, 0), Color("c8764a"))
		VoxelDraw.fill(m, Vector3i(5, 4, 0), Vector3i(18, 11, 0), Color("df9c5c"))
		_cache["door_mat"] = m
	return _cache["door_mat"]

## もろい支柱（PILLAR）：高台を支えるひび割れた石柱。爆弾や鉄球で崩れる。
static func pillar_support() -> VoxelModel:
	if not _cache.has("pillar_support"):
		var m := VoxelModel.new()
		m.size = Vector3i(20, 20, 34)
		VoxelDraw.fill(m, Vector3i(3, 3, 0), Vector3i(16, 16, 4), Color("686258"))
		VoxelDraw.fill(m, Vector3i(5, 5, 5), Vector3i(14, 14, 29), STONE)
		VoxelDraw.fill(m, Vector3i(3, 3, 30), Vector3i(16, 16, 33), Color("686258"))
		for z in range(7, 28, 5):
			var cx := 6 + (z % 7)
			VoxelDraw.fill(m, Vector3i(cx, 5, z), Vector3i(mini(14, cx + 3), 14, z + 1), Color("241e1c"))
		_cache["pillar_support"] = VoxelShade.apply(m)
	return _cache["pillar_support"]

## 天秤の仕掛け（SEESAW）：石の台と天秤の腕。on なら傾いて青白く光る。
static func seesaw(on := false) -> VoxelModel:
	var key := "seesaw/%d" % int(on)
	if not _cache.has(key):
		var m := VoxelModel.new()
		m.size = Vector3i(24, 24, 26)
		VoxelDraw.fill(m, Vector3i(6, 8, 0), Vector3i(17, 15, 10), STONE)
		var l_z := 16 if not on else 9
		var r_z := 9 if not on else 16
		VoxelDraw.rod(m, Vector3(4, 11.5, l_z), Vector3(19, 11.5, r_z), WOOD_DARK, 2)
		VoxelDraw.fill(m, Vector3i(2, 9, l_z - 1), Vector3i(6, 14, l_z + 2), GOLD if on else Color("9a9080"))
		VoxelDraw.fill(m, Vector3i(17, 9, r_z - 1), Vector3i(21, 14, r_z + 2), Color("70e8ff") if on else Color("9a9080"))
		_cache[key] = VoxelShade.apply(m)
	return _cache[key]

## 水門の栓（DRAIN）：鉄の車輪と枠。on なら開いて水色になる。
static func sluice(on := false) -> VoxelModel:
	var key := "sluice/%d" % int(on)
	if not _cache.has(key):
		var m := VoxelModel.new()
		m.size = Vector3i(24, 24, 28)
		VoxelDraw.fill(m, Vector3i(4, 9, 0), Vector3i(19, 14, 6), Color("58606c"))
		VoxelDraw.fill(m, Vector3i(9, 10, 7), Vector3i(14, 13, 18), Color("404854"))
		var rim := Color("78e0ff") if on else Color("c87038")
		for dy in range(-5, 6):
			for dx in range(-5, 6):
				var d := Vector2(dx, dy).length()
				if (d >= 3.2 and d <= 5.2) or dx == 0 or dy == 0:
					if d <= 5.2:
						m.set_voxel(Vector3i(11 + dx, 12, 18 + dy + (4 if on else 0)), rim)
		_cache[key] = VoxelShade.apply(m)
	return _cache[key]

## 視線の石像（GAZE）：監視している間（watching）は +y 側の目が赤く光る。横から見ると曇る。
static func gaze_statue(watching := true) -> VoxelModel:
	var key := "gaze/%d" % int(watching)
	if not _cache.has(key):
		var m := VoxelModel.new()
		m.size = Vector3i(22, 22, 36)
		VoxelDraw.fill(m, Vector3i(4, 4, 0), Vector3i(17, 17, 5), Color("3c3648"))
		VoxelDraw.fill(m, Vector3i(6, 6, 6), Vector3i(15, 15, 32), Color("4f485f"))
		VoxelDraw.fill(m, Vector3i(5, 5, 29), Vector3i(16, 16, 35), Color("3c3648"))
		var eye := Color("ff3b5c") if watching else Color("5c4854")
		var pupil := Color("ffe8f0") if watching else Color("382a34")
		VoxelDraw.fill(m, Vector3i(8, 15, 18), Vector3i(13, 17, 25), Color("1e1828"))
		VoxelDraw.fill(m, Vector3i(9, 16, 19), Vector3i(12, 18, 24), eye)
		VoxelDraw.fill(m, Vector3i(10, 17, 20), Vector3i(11, 18, 23), pupil)
		_cache[key] = VoxelShade.apply(m)
	return _cache[key]

## 頼みごとの落とし物：ひもでしばった小さな包み（2026-12-24）。
static func lost_item() -> VoxelModel:
	if not _cache.has("lost_item"):
		var m := VoxelModel.new()
		m.size = Vector3i(14, 14, 12)
		VoxelDraw.ellipsoid(m, Vector3(6.5, 6.5, 3.6), Vector3(5.4, 5.0, 4.0), Color("d9b98a"))
		VoxelDraw.fill(m, Vector3i(6, 1, 0), Vector3i(7, 12, 8), Color("b8433a"))
		VoxelDraw.fill(m, Vector3i(1, 6, 0), Vector3i(12, 7, 8), Color("b8433a"))
		VoxelDraw.fill(m, Vector3i(5, 5, 8), Vector3i(8, 8, 9), Color("d9584a"))
		_cache["lost_item"] = VoxelShade.apply(m)
	return _cache["lost_item"]

## 主人公の家の本棚（木の棚に色とりどりの本）。
static func home_bookshelf() -> VoxelModel:
	if not _cache.has("home_bookshelf"):
		var m := VoxelModel.new()
		m.size = Vector3i(24, 16, 30)
		VoxelDraw.fill(m, Vector3i(2, 2, 0), Vector3i(21, 13, 28), WOOD_DARK)
		VoxelDraw.fill(m, Vector3i(3, 5, 2), Vector3i(20, 13, 26), Color("362418"))
		for sz: int in [2, 10, 18, 26]:
			VoxelDraw.fill(m, Vector3i(3, 4, sz), Vector3i(20, 13, sz + 1), WOOD_LIGHT)
		var spines := [Color("c84b4b"), Color("3b64b8"), Color("5c9e3c"), Color("d8a64a"), Color("8d63b8"), Color("e8dec4")]
		for shelf_z: int in [4, 12, 20]:
			for bx in range(4, 19, 3):
				var col: Color = spines[(bx + shelf_z) % spines.size()]
				var top_z: int = shelf_z + 4 + ((bx * 3 + shelf_z) % 2)
				VoxelDraw.fill(m, Vector3i(bx, 6, shelf_z), Vector3i(bx + 1, 12, top_z), col)
		_cache["home_bookshelf"] = VoxelShade.apply(m)
	return _cache["home_bookshelf"]

## 主人公の家の書き物机（紙とインク・小さなろうそく）。
static func home_desk() -> VoxelModel:
	if not _cache.has("home_desk"):
		var m := VoxelModel.new()
		m.size = Vector3i(24, 20, 24)
		for lx in [3, 19]:
			for ly in [3, 15]:
				VoxelDraw.fill(m, Vector3i(lx, ly, 0), Vector3i(lx + 1, ly + 1, 11), WOOD_DARK)
		VoxelDraw.fill(m, Vector3i(2, 2, 12), Vector3i(21, 17, 13), WOOD_LIGHT)
		VoxelDraw.fill(m, Vector3i(8, 6, 14), Vector3i(14, 13, 14), Color("f4ecd8"))  # 手帳・紙
		VoxelDraw.fill(m, Vector3i(10, 8, 15), Vector3i(12, 11, 15), Color("5a4a3a"))
		VoxelDraw.fill(m, Vector3i(16, 4, 14), Vector3i(18, 6, 15), STONE)  # 燭台
		VoxelDraw.fill(m, Vector3i(17, 5, 16), Vector3i(17, 5, 19), Color("fff0c0"))  # ろうそく
		VoxelDraw.fill(m, Vector3i(17, 5, 20), Vector3i(17, 5, 21), Color("ffaa3a"))  # 火
		# 手前に小さな丸いす
		VoxelDraw.fill(m, Vector3i(9, 14, 0), Vector3i(14, 18, 7), WOOD_DARK)
		VoxelDraw.fill(m, Vector3i(8, 13, 8), Vector3i(15, 19, 9), WOOD_LIGHT)
		_cache["home_desk"] = VoxelShade.apply(m)
	return _cache["home_desk"]

## 主人公の家の丸テーブル（お茶とパン）。
static func home_table() -> VoxelModel:
	if not _cache.has("home_table"):
		var m := VoxelModel.new()
		m.size = Vector3i(22, 22, 18)
		VoxelDraw.fill(m, Vector3i(9, 9, 0), Vector3i(12, 12, 10), WOOD_DARK)
		VoxelDraw.fill(m, Vector3i(6, 6, 0), Vector3i(15, 15, 1), WOOD_DARK)
		VoxelDraw.cylinder(m, Vector2(10.5, 10.5), 8.2, 11, 12, WOOD_LIGHT)
		VoxelDraw.fill(m, Vector3i(7, 8, 13), Vector3i(10, 11, 13), Color("e8e2d4"))  # 皿
		VoxelDraw.fill(m, Vector3i(12, 9, 13), Vector3i(14, 11, 16), Color("3a7bd5"))  # マグカップ
		VoxelDraw.fill(m, Vector3i(13, 10, 16), Vector3i(13, 10, 16), Color("a8683a"))
		_cache["home_table"] = VoxelShade.apply(m)
	return _cache["home_table"]

## 主人公の家の観葉植物（素焼きの鉢と緑の葉）。
static func home_plant() -> VoxelModel:
	if not _cache.has("home_plant"):
		var m := VoxelModel.new()
		m.size = Vector3i(18, 18, 24)
		VoxelDraw.cylinder(m, Vector2(8.5, 8.5), 4.8, 0, 7, Color("b85d3b"))
		VoxelDraw.cylinder(m, Vector2(8.5, 8.5), 5.6, 7, 9, Color("c96f4a"))
		VoxelDraw.cylinder(m, Vector2(8.5, 8.5), 4.4, 8, 8, Color("3c281c"))
		VoxelDraw.fill(m, Vector3i(8, 8, 9), Vector3i(9, 9, 14), WOOD_DARK)
		for z in range(12, 22):
			var r := 6.2 - absf(z - 16.5) * 0.8
			VoxelDraw.cylinder(m, Vector2(8.5, 8.5), r, z, z, Color("4fa346") if z % 2 == 0 else Color("68ba54"))
		_cache["home_plant"] = VoxelShade.apply(m)
	return _cache["home_plant"]

## 主人公の家の真ん中のじゅうたん（歩ける平たい敷物）。
static func home_rug() -> VoxelModel:
	if not _cache.has("home_rug"):
		var m := VoxelModel.new()
		m.size = Vector3i(32, 32, 1)
		VoxelDraw.fill(m, Vector3i(1, 1, 0), Vector3i(30, 30, 0), Color("7a2e2c"))
		VoxelDraw.fill(m, Vector3i(3, 3, 0), Vector3i(28, 28, 0), Color("c48a47"))
		VoxelDraw.fill(m, Vector3i(5, 5, 0), Vector3i(26, 26, 0), Color("33588e"))
		VoxelDraw.fill(m, Vector3i(9, 9, 0), Vector3i(22, 22, 0), Color("4672ad"))
		VoxelDraw.fill(m, Vector3i(13, 13, 0), Vector3i(18, 18, 0), Color("e6c87a"))
		_cache["home_rug"] = m
	return _cache["home_rug"]

# ---- 2026-12-29：囲いのない仕掛け。宝が、仕掛けの中に入っている

## 拾いもの item を、石の台にのせて、wrap（cage 鉄のかご・thorns 茨・vines つた）で包んだ模型。どの向きから見ても中が見える。
static func around(item: VoxelModel, wrap: String, id: String) -> VoxelModel:
	var key := "around/%s/%s" % [wrap, id if not item == chest() else "chest"]
	if _cache.has(key):
		return _cache[key]
	var m := VoxelModel.new()
	m.size = Vector3i(30, 30, 34)
	match wrap:
		"cage":
			for i in 6:
				var a := 2.0 + i * 5.0
				for b in [2.0, 27.0]:
					VoxelDraw.cylinder(m, Vector2(a, b), 0.9, 0, 28, Color("5a5f6a"))
					VoxelDraw.cylinder(m, Vector2(b, a), 0.9, 0, 28, Color("646a76"))
			for z in [1, 28]:
				for k in range(1, 29):
					for w in [1, 2, 27, 28]:
						VoxelDraw.fill(m, Vector3i(k, w, z), Vector3i(k, w, z + 1), Color("444852"))
						VoxelDraw.fill(m, Vector3i(w, k, z), Vector3i(w, k, z + 1), Color("444852"))
			for k in range(2, 28):  # 上の十字
				VoxelDraw.fill(m, Vector3i(k, 14, 29), Vector3i(k, 15, 29), Color("444852"))
				VoxelDraw.fill(m, Vector3i(14, k, 29), Vector3i(15, k, 29), Color("444852"))
		"thorns":
			for i in 12:
				var t := TAU * i / 12.0
				var from := Vector3(14.5 + cos(t) * 13.0, 14.5 + sin(t) * 13.0, 0)
				var to := Vector3(14.5 + cos(t + 1.9) * 12.0, 14.5 + sin(t + 1.9) * 12.0, 14 + VoxelDraw.hash3(i, 5, 0, 10))
				VoxelDraw.rod(m, from, to, Color("4a3a4a") if i % 2 == 0 else Color("3a4a32"), 2)
			for p: Vector3i in m.voxels().keys():
				if VoxelDraw.hash3(p.x, p.y, p.z, 9) == 0:
					m.set_voxel(p + Vector3i(0, 0, 1), Color("d9d0e0"))
				elif VoxelDraw.hash3(p.x, p.y, p.z, 23) == 0:
					m.set_voxel(p, Color("9a3a6a"))
		"vines":
			for i in 9:  # 地面からねじれて上でまとまる、つたのかご
				var t0 := TAU * i / 9.0
				for z in 32:
					var r := 13.0 * cos(clampf((z - 6) / 26.0, 0.0, 1.0) * PI * 0.5) + 1.0
					var t := t0 + z * 0.05 * (1 if i % 2 == 0 else -1)
					var p := Vector3i(roundi(14.5 + cos(t) * r), roundi(14.5 + sin(t) * r), z)
					VoxelDraw.fill(m, p, p + Vector3i(1, 1, 0), Color("3f8a3a") if (z + i) % 5 != 0 else Color("62b04a"))
					if (z + i * 3) % 6 == 0:
						VoxelDraw.fill(m, p + Vector3i(-1, 0, 0), p + Vector3i(-1, 1, 1), Color("7cc24c"))
	VoxelDraw.fill(m, Vector3i(5, 7, 0), Vector3i(24, 22, 4), Color("7a7468"))  # 石の台
	var out := VoxelShade.apply(m)
	var at := Vector3i((30 - item.size.x) / 2, (30 - item.size.y) / 2, 5)
	var vox := item.voxels()
	for p: Vector3i in vox:
		var q := p + at
		if q.x >= 0 and q.y >= 0 and q.x < 30 and q.y < 30 and q.z < 34:
			out.set_voxel(q, vox[p])
	_cache[key] = out
	return out

## もろい壁の箱：四方がひびだらけのれんが。すきまから、中の宝の光がもれている。
static func brittle_box() -> VoxelModel:
	if not _cache.has("brittle_box"):
		var m := VoxelModel.new()
		m.size = Vector3i(28, 28, 30)
		for z in 28:
			for y in range(1, 27):
				for x in range(1, 27):
					if x > 3 and x < 24 and y > 3 and y < 24 and z < 25:
						continue
					var row := z / 5
					var along := x if y <= 3 or y >= 24 else y
					var off := 4 if row % 2 == 0 else 0
					var mortar := z % 5 == 4 or (along + off) % 9 == 8
					var c := Color("5a4a42") if mortar else (Color("9a7a64") if (row + (along + off) / 9) % 3 == 0 else Color("8a6a58"))
					if absi(along - 14 - roundi(sin(z * 0.45) * 4.0)) <= 0 and z > 2:
						c = Color("ffd35a")
					m.set_voxel(Vector3i(x, y, z), c)
		_cache["brittle_box"] = VoxelShade.apply(m)
	return _cache["brittle_box"]
