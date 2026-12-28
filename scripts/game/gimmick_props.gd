class_name GimmickProps
extends RefCounted
## 2026-12-29 に入れかえた仕掛けの模型：倒れる大木・跳ね台・重なる門・枯れ草・池の堤・逃げる小鬼。
## 主人公と同じ細かさ（ボクセル1つが本当の画面の1px、1マス＝32）。前は +y、上は +z。一度作った形は使い回す。

const BARK := Color("7a4a2a")
const DEAD_BARK := Color("6a5a50")
const CUT := Color("f0c98a")
const ROPE := Color("d8433a")
const STONE := Color("8d8a86")
const WATER := Color("4fb4dc")
const RUNE := Color("7cf5ff")
const STRAW := Color("d9b45a")

const PITCH := [0.0, 0.42, 0.86, 1.3]  ## 倒れていく大木のかたむき（ラジアン）

static var _cache := {}

static func _keep(key: String, make: Callable) -> VoxelModel:
	if not _cache.has(key):
		_cache[key] = (make.call() as VoxelGrid).model()
	return _cache[key]

# ---------------------------------------------------------------- 倒れる大木

## 立っている大木。幹に赤い縄を巻き、切り目を入れてある（ふつうの木と見分けるしるし）。dead は葉のない木（溶岩・霧の谷）。
static func tree(dead := false) -> VoxelModel:
	return _keep("tree/%d" % int(dead), _tree.bind(0.0, dead))

## 倒れていく途中（k は 0〜1。+y へ倒れる）。
static func tree_falling(k: float, dead := false) -> VoxelModel:
	var q := roundi(clampf(k, 0.0, 1.0) * 3.0)
	if q == 0:
		return tree(dead)
	return _keep("fall/%d/%d" % [q, int(dead)], _tree.bind(PITCH[q], dead))

## 組むのに時間がかかる絵（1つ60〜100ミリ秒）で、まだ作っていないもの：[名前, 組む関数, しまう関数]。
## 木を切ったときに画面が止まらないように、field.gd が別のスレッドで先に作っておく。
static func slow_ones(k: Gimmick.Kind, dead: bool) -> Array:
	var out: Array = []
	if k == Gimmick.Kind.TREE:
		for q in [3, 2, 1]:  # 後ろから作る
			if not _cache.has("fall/%d/%d" % [q, int(dead)]):
				out.append(["fall/%d/%d" % [q, int(dead)], _tree.bind(PITCH[q], dead), store])
		if not _cache.has("tree/%d" % int(dead)):
			out.append(["tree/%d" % int(dead), _tree.bind(0.0, dead), store])
	return out

static func store(key: String, m: VoxelModel) -> void:
	if not _cache.has(key):
		_cache[key] = m

static func _tree(pitch: float, dead: bool) -> VoxelGrid:
	var g := VoxelGrid.new(Vector3i(56, 56, 92) if pitch == 0.0 else Vector3i(56, 190, 92))
	var mid := Vector3(g.size.x * 0.5 - 0.5, g.size.y * 0.5 - 0.5, 0)
	var up := Vector3(0, sin(pitch), cos(pitch))
	var bark := DEAD_BARK if dead else BARK
	var tall := 56.0
	for i in 5:  # 根
		var a := TAU * i / 5.0 + 0.4
		g.limb(mid + Vector3(0, 0, 4), mid + Vector3(cos(a) * 13.0, sin(a) * 13.0, 0), 4.0, 1.6, bark.darkened(0.1))
	g.limb(mid + Vector3(0, 0, 1), mid + up * tall, 7.5, 5.0, bark)
	g.speckle(bark, bark.darkened(0.16), 4, 2)
	for t in [15.0, 17.0]:  # 赤い縄
		g.paint(mid + up * t, Vector3(9.5, 9.5, 1.6), ROPE)
	g.paint(mid + up * 9.0 + Vector3(0, 0, 0), Vector3(9.5, 9.5, 1.4), CUT)  # 切り目
	if dead:
		for i in 6:
			var a := TAU * i / 6.0 + 0.7
			var side := Vector3(cos(a), sin(a) * cos(pitch), -sin(a) * sin(pitch))
			var from := mid + up * (26.0 + i * 5.0)
			var to := from + side * (17.0 - i) + up * 10.0
			g.limb(from, to, 2.8, 1.4, bark)
			g.limb(to, to + side.rotated(up, 0.9) * 7.0 + up * 5.0, 1.4, 0.7, bark.lightened(0.08))
		g.limb(mid + up * tall, mid + up * 76.0 + Vector3(3, 0, 0), 4.0, 1.0, bark.lightened(0.05))
	else:
		var leaf := Color("3f9a3a")
		var top := mid + up * 60.0
		g.ell(top, Vector3(20, 20, 16), leaf)
		for i in 8:
			var a := TAU * i / 8.0
			var side := Vector3(cos(a), sin(a) * cos(pitch), -sin(a) * sin(pitch))
			g.ell(top + side * 15.0 - up * (6.0 - (i % 3) * 3.0), Vector3.ONE * (9.5 + (i % 2) * 1.5), leaf.lightened(0.05 * (i % 3)))
		for i in 5:
			var a := TAU * i / 5.0 + 0.5
			var side := Vector3(cos(a), sin(a) * cos(pitch), -sin(a) * sin(pitch))
			g.ell(top + side * 8.0 + up * 13.0, Vector3.ONE * 9.0, leaf.lightened(0.08))
		g.speckle(leaf, Color("5fb84a"), 5, 2)
	return g

## 切りかぶ（低くて、上を歩ける）。
static func stump(dead := false) -> VoxelModel:
	return _keep("stump/%d" % int(dead), func():
		var g := VoxelGrid.new(Vector3i(32, 32, 6))
		var bark := DEAD_BARK if dead else BARK
		for i in 5:
			var a := TAU * i / 5.0 + 0.4
			g.limb(Vector3(15.5, 15.5, 2), Vector3(15.5 + cos(a) * 13.0, 15.5 + sin(a) * 13.0, 0), 3.0, 1.2, bark.darkened(0.1))
		g.lathe(Vector2(15.5, 15.5), [[0.0, 8.0], [4.0, 7.5]], bark)
		for r in [6.5, 4.5, 2.5]:
			g.lathe(Vector2(15.5, 15.5), [[4.0, r], [4.4, r]], CUT if int(r) % 4 != 0 else CUT.darkened(0.25))
		return g)

## 横たわった大木の1マス分（+y へ長い）。tall は上の面の高さ（px）で、その上を歩く。tip は先のマス（枝と葉が残る）。
static func log_piece(tall: int, tip := false, dead := false) -> VoxelModel:
	return _keep("log/%d/%d/%d" % [tall, int(tip), int(dead)], func():
		var hz := tall * 2
		var g := VoxelGrid.new(Vector3i(40, 32, hz + 4))
		var bark := DEAD_BARK if dead else BARK
		var r := minf(13.0, maxf(hz * 0.5, 7.0))
		var z := hz - r
		if z > r * 0.5:  # 高い谷では、下に太い枝を支えにする
			for y in [6.0, 25.0]:
				g.limb(Vector3(19.5, y, z), Vector3(8.0, y - 2.0, 0), 3.4, 2.0, bark.darkened(0.12))
				g.limb(Vector3(19.5, y, z), Vector3(31.0, y + 2.0, 0), 3.4, 2.0, bark.darkened(0.12))
		g.limb(Vector3(19.5, -10, z), Vector3(19.5, 42, z), r, r, bark)
		g.speckle(bark, bark.darkened(0.16), 4, 2)
		g.box(Vector3(19.5, 15.5, hz - 1.0), Vector3(8.0, 16.0, 1.0), bark.lightened(0.18))  # 平らに削れた上の面
		for y in [3.0, 11.0, 19.0, 27.0]:
			g.box(Vector3(19.5, y, hz - 0.5), Vector3(8.0, 0.5, 0.6), bark.darkened(0.1))
		if tip:
			g.limb(Vector3(27, 22, hz - 5), Vector3(36, 28, hz), 2.0, 1.0, bark)
			g.limb(Vector3(12, 14, hz - 5), Vector3(3, 20, hz - 1), 2.0, 1.0, bark)
			if not dead:
				g.ell(Vector3(35, 27, hz - 2), Vector3(4, 4, 4), Color("4aa840"))
				g.ell(Vector3(4, 20, hz - 3), Vector3(4, 4, 3.5), Color("3f9a3a"))
		return g)

# ---------------------------------------------------------------- 跳ね台

## 跳ね台の1マス分（+y が飛ぶ方）。part：0 手前の板・1 支点・2 向こうの板。hit なら、手前が沈んで向こうが上がっている。
static func board(part: int, hit := false) -> VoxelModel:
	return _keep("board/%d/%d" % [part, int(hit)], func():
		var g := VoxelGrid.new(Vector3i(32, 32, 20))
		var lean := (0.14 if hit else -0.14)
		var at := func(y: float) -> float: return 7.0 + (y - 15.5 + (part - 1) * 32.0) * lean * (0.92 if part == 1 else 1.0)
		if part == 1:
			g.box(Vector3(15.5, 15.5, 2.0), Vector3(12.0, 5.0, 2.0), STONE.darkened(0.15))
			g.limb(Vector3(4.0, 15.5, 4.0), Vector3(27.0, 15.5, 4.0), 3.6, 3.6, STONE)
			for x in [2.0, 29.0]:
				g.lathe(Vector2(x, 15.5), [[0.0, 2.4], [11.0, 2.4]], Color("5a5f6a"))
		for y in 32:
			var z: float = clampf(at.call(float(y)), 1.0, 13.0)
			if part == 0 and y < 2 or part == 2 and y > 29:
				continue
			g.box(Vector3(15.5, y, z), Vector3(9.0, 0.5, 1.2), Color("a8743f") if y % 8 != 0 else Color("7c5230"))
			for x in [6.0, 25.0]:
				g.box(Vector3(x, y, z + 0.4), Vector3(0.8, 0.5, 1.3), Color("6a6f7a"))
		if part == 0:  # 鉄球を落とす所のしるし
			for i in 28:
				var a := TAU * i / 28.0
				var y := 15.5 + sin(a) * 6.0
				g.dot(Vector3(15.5 + cos(a) * 6.0, y, float(at.call(y)) + 1.6), Color("ffd27a"))
			g.box(Vector3(15.5, 15.5, float(at.call(15.5)) + 1.0), Vector3(1.2, 1.2, 0.8), Color("ffd27a"))
		return g)

# ---------------------------------------------------------------- 重なる門

## 重なる門：石のわくの、青い目のついた門。lit なら中が光っている（つながっている）。いつもこちら（画面の手前）を向く。
static func arch(lit := false) -> VoxelModel:
	return _keep("arch/%d" % int(lit), func():
		var g := VoxelGrid.new(Vector3i(36, 14, 52))
		var stone := Color("a7a2b8")
		for side: int in [-1, 1]:
			var x := 17.5 + side * 13.5
			g.box(Vector3(x, 6.5, 2.0), Vector3(3.8, 5.5, 2.0), stone.darkened(0.12))
			g.box(Vector3(x, 6.5, 18.0), Vector3(2.8, 3.8, 15.0), stone, Basis.IDENTITY, 1.0)
			for z in [10.0, 18.0, 26.0]:
				g.front_rect(roundi(x) - 1, roundi(x), roundi(z), roundi(z) + 2, VoxelGrid.glow(RUNE if lit else Color("4a5fa8")))
		for i in 25:  # 上の半円
			var a := PI * i / 24.0
			g.ell(Vector3(17.5 + cos(a) * 13.5, 6.5, 32.0 + sin(a) * 13.0), Vector3(3.0, 3.8, 3.0), stone)
		g.ell(Vector3(17.5, 8.0, 46.0), Vector3(5.0, 4.0, 3.6), stone.lightened(0.12))  # 上の目
		g.front_rect(14, 21, 45, 47, VoxelGrid.glow(Color("f4f8ff")))
		g.front_rect(17, 18, 45, 47, VoxelGrid.glow(Color("2a3a80") if not lit else Color("1fc8e8")))
		if lit:
			for z in range(1, 42):
				var half := 10.5 if z < 32 else sqrt(maxf(0.0, 110.0 - (z - 32) * (z - 32)))
				for x in range(ceili(17.5 - half), floori(17.5 + half) + 1):
					if (x + z) % 2 == 0:
						g.dot(Vector3(x, 6, z), VoxelGrid.glow(RUNE.lerp(Color.WHITE, 0.45 if (x * 3 + z * 5) % 7 < 2 else 0.0)))
		return g)

# ---------------------------------------------------------------- 枯れ草の原

## 背の高い枯れ草（+y＝風下へなびいている）。
static func dry_grass(v: int) -> VoxelModel:
	return _keep("dry/%d" % v, func():
		var g := VoxelGrid.new(Vector3i(36, 40, 26))
		for i in 58:
			var x := 2.0 + VoxelDraw.hash3(i, v, 1, 32)
			var y := 2.0 + VoxelDraw.hash3(i, v, 2, 28)
			var tall := 13 + VoxelDraw.hash3(i, v, 3, 9)
			var sway := 0.16 + VoxelDraw.hash3(i, v, 4, 10) * 0.018
			for z in tall:
				var k := float(z) / tall
				var c := STRAW.darkened(0.34 - 0.4 * k)
				if z > tall - 4:
					c = Color("f2d98a") if i % 3 else Color("c98a3a")  # 穂
				g.dot(Vector3(x, y + z * sway * k * 1.4, z), c)
		return g)

## 燃えつきた跡（平ら）。
static func ash(v: int) -> VoxelModel:
	return _keep("ash/%d" % v, func():
		var g := VoxelGrid.new(Vector3i(32, 32, 2))
		for y in 32:
			for x in 32:
				var d := Vector2(x - 15.5, y - 15.5).length() + VoxelDraw.hash3(x / 2, y / 2, v, 5)
				if d < 17.0 and VoxelDraw.hash3(x, y, v, 4) != 0:
					g.dot(Vector3(x, y, 0), Color("3a322e") if VoxelDraw.hash3(x / 3, y / 3, v, 3) else Color("564a40"))
		for i in 7:
			g.dot(Vector3(4 + VoxelDraw.hash3(i, v, 7, 24), 4 + VoxelDraw.hash3(i, v, 8, 24), 1), Color("e8622a"))
		return g)

# ---------------------------------------------------------------- 高い池の堤

## 高い池の1マス分。sx・sy（-1 か 1）は、池のまん中から見たそのマスの側（外の2つの辺が石の壁）。
## crack は、こわれかけた堤の側（流れる向き。Vector2i.ZERO ならひびなし）。
static func tank(sx: int, sy: int, crack := Vector2i.ZERO) -> VoxelModel:
	return _keep("tank/%d/%d/%d/%d" % [sx, sy, crack.x, crack.y], func():
		var g := VoxelGrid.new(Vector3i(32, 32, 36))
		var ox := 28.0 if sx > 0 else 3.0
		var oy := 28.0 if sy > 0 else 3.0
		g.box(Vector3(15.5, 15.5, 12.5), Vector3(16.0, 16.0, 12.5), Color("6d6a70"))
		# 水面（まわりの壁より少し低い）
		for y in 32:
			for x in 32:
				var k := VoxelDraw.hash3(x / 3, y, sx * 3 + sy, 23)
				g.dot(Vector3(x, y, 26), VoxelGrid.glow(WATER.lightened(0.35) if k == 0 else (WATER.darkened(0.08) if k == 1 else WATER)))
		var bricks := func(center: Vector3, half: Vector3, along_x: bool, weak: bool) -> void:
			var c := STONE if not weak else Color("8f6238")
			g.box(center, half, c)
			for z in range(0, 34, 6):  # 石の段
				for i in 32:
					var p := Vector3(i, center.y, z) if along_x else Vector3(center.x, i, z)
					for s: float in [-1.0, 1.0]:
						g.dot(p + (Vector3(0, half.y * s, 0) if along_x else Vector3(half.x * s, 0, 0)), c.darkened(0.3))
			for z in 34:
				if (z / 6) % 2 == 0:
					for i in [7, 23]:
						for s: float in [-1.0, 1.0]:
							g.dot((Vector3(i, center.y + half.y * s, z) if along_x else Vector3(center.x + half.x * s, i, z)), c.darkened(0.3))
		bricks.call(Vector3(15.5, oy, 16.5), Vector3(16.0, 3.4, 16.5), true, crack.y == sy and crack.y != 0)
		bricks.call(Vector3(ox, 15.5, 16.5), Vector3(3.4, 16.0, 16.5), false, crack.x == sx and crack.x != 0)
		if crack.y == sy and crack.y != 0 or crack.x == sx and crack.x != 0:
			var wide := crack.y == sy and crack.y != 0
			var face := (oy if wide else ox) + 3.4 * (sy if wide else sx)
			for z in 33:  # ひびと、しみ出す水
				var i := 15.5 + sin(z * 0.55) * 5.0 + (6.0 if (sx if wide else sy) < 0 else -6.0)
				for w in 3:
					var col := Color("1e1816") if w < 2 else VoxelGrid.glow(WATER.lightened(0.2))
					g.dot(Vector3(i + w, face, z) if wide else Vector3(face, i + w, z), col)
			for i in 26:
				var a := 3 + VoxelDraw.hash3(i, 3, sx + sy, 26)
				g.dot(Vector3(a, face, VoxelDraw.hash3(i, 4, 1, 12)) if wide else Vector3(face, a, VoxelDraw.hash3(i, 4, 1, 12)), VoxelGrid.glow(WATER))
		return g)

## 流れる水の1マス分（+y へ）。
static func wave(v: int) -> VoxelModel:
	return _keep("wave/%d" % v, func():
		var g := VoxelGrid.new(Vector3i(34, 34, 14))
		for y in 34:
			for x in 34:
				var top := 4.0 + 5.0 * maxf(0.0, sin(y * 0.19 + v * 1.7)) + sin(x * 0.5 + v) * 0.8
				for z in range(maxi(0, roundi(top) - 3), roundi(top) + 1):
					var foam := z == roundi(top) and (top > 7.6 or VoxelDraw.hash3(x / 2, y / 2, v, 9) == 0)
					g.dot(Vector3(x, y, z), VoxelGrid.glow(Color("eafaff") if foam else WATER.lightened(0.08 * z / 6.0)))
		return g)

# ---------------------------------------------------------------- 逃げる小鬼

const THIEF_POSES := ["", "walk0", "walk1", "walk2", "walk3", "pant"]

## 宝の袋を背負った小鬼。pose：""・walk0〜3・pant（ひざに手をついて息を切らす）。
static func thief(pose := "") -> VoxelModel:
	return _keep("thief/" + pose, func():
		var g := VoxelGrid.new(Vector3i(44, 52, 46))
		var skin := Color("8fbf5a")
		var cloth := Color("4a5a9a")
		var over := {"hand_l": Vector3(1.0, 1.0, 1.5), "hand_r": Vector3(1.0, 1.0, 1.5)}  # 両手で袋の口をつかむ
		if pose == "pant":
			over = {"hand_l": Vector3(0.0, 5.0, -8.5), "hand_r": Vector3(0.0, 5.0, -8.5), "sink": 3.0, "lean": 5.0, "head": Vector2(1.5, -1.5)}
		var fg := Figure.new(g, {"skin": skin, "bare": false, "pants": Color("4a3626"), "leg": 6.0, "torso": 7.5, "width": 4.8, "depth": 4.0, "belly": 1.0,
			"head_r": 6.4, "hunch": 3.0, "leg_r": 1.9, "arm_r": 1.6, "arm": 1.0, "back": 3.0}, "" if pose == "pant" else pose, over)
		# 大きな袋（すきまから金色がのぞく）
		var sack := fg.shoulder_l.lerp(fg.shoulder_r, 0.5) + Vector3(0, -10.0, -1.0 if pose != "pant" else -4.0)
		g.ell(sack, Vector3(9.5, 8.5, 9.0), Color("c9a878"))
		g.ell(sack + Vector3(0, 2.5, 8.0), Vector3(3.6, 3.4, 3.0), Color("b08f60"))
		g.paint(sack + Vector3(5.0, -4.0, 4.0), Vector3(3.0, 3.0, 3.0), Color("ffd84a"))
		g.paint(sack + Vector3(-6.0, -3.0, -1.0), Vector3(2.4, 2.4, 2.4), Color("8a6a48"))
		fg.legs()
		fg.torso(cloth)
		fg.belt(Color("3e2a1c"))
		fg.upper()
		fg.arms(cloth, skin)
		var hd := fg.head
		var r := fg.head_radius()
		for side: int in [-1, 1]:
			g.limb(hd + Vector3(side * r.x * 0.8, -0.5, 0.0), hd + Vector3(side * (r.x + 7.5), -2.0, 1.5 if pose != "pant" else -4.0), 2.5, 0.6, skin)
		g.ell(hd, Vector3(r.x * 1.04, r.y, r.z * 0.96), skin)
		g.ell(hd + Vector3(0, -1.2, 2.2), Vector3(r.x * 1.12, r.y * 1.08, r.z * 0.92), cloth, Vector4(0, -0.35, 1, 0.4))  # ずきん
		g.limb(hd + Vector3(0, -3.0, r.z), hd + Vector3(3.0, -9.0, r.z + 2.0), 2.4, 0.8, cloth)
		g.ell(hd + Vector3(0, r.y + 0.4, -1.4), Vector3(1.4, 1.8, 1.3), skin.darkened(0.12))
		var z := roundi(hd.z) - 1
		for side: int in [-1, 1]:
			var x0 := roundi(fg.cx + side * 2.8 - 0.5)
			if pose == "pant":
				g.front_rect(x0 - 1, x0 + 1, z, z, Color("2a1a10"), int(hd.y))
			else:
				g.front_rect(x0 - 1, x0 + 1, z, z + 2, VoxelGrid.glow(Color("fffbe0")), int(hd.y))
				g.front_rect(x0, x0, z, z + 1, VoxelGrid.glow(Color("2a1a10")), int(hd.y))
		if pose == "pant":
			g.front_rect(20, 23, z - 5, z - 3, Color("7a2a28"), int(hd.y))
		return g)
