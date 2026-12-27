class_name BossModels
extends RefCounted
## ボスの形（2026-12-23 に、姿つきで作り直した）。ボクセル1つを本当の画面の1px（VOXEL_SCALE 0.5）で描く。
## 前は1つの置物を1.8倍に引きのばして描いていたので、点が主人公より粗く、足も腕も動かなかった。画面での大きさは前と同じ。
## 前は +y、上は +z。形は VoxelGrid。一度作った形は使い回す。大きいので1つ作るのに30〜150ミリ秒かかり、field が別のスレッドで先に作っておく。
## variant：宝箱の王の "open"（口を開けた）・"decoy"（にせものの宝箱。背中の金のしっぽがない）、
## 岩窟のぬしの "curl"（丸まって転がる）、"boulder"（巨人の転がす大岩）。
## pose：立つ・歩く（4コマ）・wind 構え・hit 当てる・follow 余韻・cast 放つ・hurt 目を回す（・kneel 騎士のイベントシーン）。

const VOXEL_SCALE := 0.5
## 画面に描く大きさ。模型そのものが大きいので、引きのばさない（点の大きさを主人公とそろえる）
const DRAW_SCALE := VOXEL_SCALE
## 体が大きくなった分、プレイヤーの攻撃が当たる範囲を広げる量（px）
const BODY_EXTRA := 14.0
## 敵側からの体当たり判定に足す量（px）
const TOUCH_EXTRA := 8.0

const GOLD := Color("e8b83a")
const BONE := Color("efe8d2")
const POSES := ["", "walk0", "walk1", "walk2", "walk3", "wind", "hit", "follow", "cast", "hurt"]
## 闇の王だけの姿（2026-12-26）：目をかくす合図と、うらで左手が剣をつかむ振りかぶり（wind の代わり）
const KING_POSES := ["cover", "hold"]  # 戦いで使う姿（strain・grip は場面だけ）
const KNIGHTS := ["廃城の主", "闇の王"]

static var _cache := {}

static func poses_of(g: String) -> Array:
	return POSES + (KING_POSES if g == "闇の王" else [])

static func model(g: String, variant := "", pose := "") -> VoxelModel:
	var key := key_of(g, variant, pose)
	if not _cache.has(key):
		_cache[key] = build(g, variant, pose).model()
	return _cache[key]

static func key_of(g: String, variant := "", pose := "") -> String:
	return "%s/%s/%s" % [g, variant, pose]

static func is_cached(g: String, variant := "", pose := "") -> bool:
	return _cache.has(key_of(g, variant, pose))

## 別のスレッドで組んだ形を入れる。
static func store(key: String, m: VoxelModel) -> void:
	if not _cache.has(key):
		_cache[key] = m

## 歩いた距離でなく時間で動く（羽ばたく・ゆらめく）ボスの、1秒のコマ数。
static func beat(g: String) -> float:
	match g:
		"女王蜂":
			return 26.0
		"満ち引きする溶岩":
			return 4.0
		"双子", "ブライト", "らせん塔の番人":
			return 5.0
		"宝箱の王":
			return 6.0
	return 0.0

## 足を1回出すあいだに進む距離（px）。
static func stride(g: String) -> float:
	match g:
		"草むらの大蛇":
			return 6.0
		"溶岩洞のぬし":
			return 7.0
		"岩転がしの巨人", "岩窟のぬし":
			return 7.0
	return 6.0

static func build(g: String, variant: String, pose: String) -> VoxelGrid:
	if variant == "boulder":
		return _boulder()
	match g:
		"岩転がしの巨人":
			return _giant(pose, false, variant != "free")
		"岩窟のぬし":
			return _curl() if variant == "curl" else _giant(pose, true)
		"草むらの大蛇":
			return _snake(pose)
		"満ち引きする溶岩":
			return _lava(pose)
		"廃城の主":
			return _castle_lord(pose, variant != "rest")
		"闇の王":
			return _dark_king(pose, variant)
		"溶岩洞のぬし":
			return _salamander(pose)
		"双子":
			return _twin(pose)
		"らせん塔の番人":
			return _guardian(pose)
		"ブライト":
			return _bright(pose)
		"女王蜂":
			return _queen(pose)
		"宝箱の王":
			return _chest_king(variant, pose)
	var box := VoxelGrid.new(Vector3i(32, 32, 32))
	box.box(Vector3(15.5, 15.5, 15.5), Vector3(15, 15, 15), Color("9a968e"))
	return box

static func _step(pose: String) -> int:
	return EnemyModels.WALK.find(pose)

static func _pick(pose: String, table: Dictionary, other: Variant) -> Variant:
	return table.get(pose, other)

static func _glow(c: Color) -> Color:
	return VoxelGrid.glow(c)

## つり上がった光る目（前から見て、鼻の側が低い）。w は幅、h は高さ。
static func _angry_eyes(g: VoxelGrid, cx: float, z: int, gap: float, w: int, h: int, c: Color, core: Color, lim: int) -> void:
	for side: int in [-1, 1]:
		for q in w:
			var x := roundi(cx + side * (gap + q))
			var up := q / 2
			g.front_rect(x, x, z + up, z + up + h - 1, _glow(c), lim)
			if q > 0 and q < w - 1:
				g.front_rect(x, x, z + up, z + up + maxi(0, h - 2), _glow(core), lim)

## とがった水晶。
static func _crystal(g: VoxelGrid, at: Vector3, to: Vector3, r: float, c: Color) -> void:
	g.limb(at, to, r, 0.5, c)
	var side := (to - at).normalized()
	g.limb(at + Vector3(-r * 0.4, r * 0.4, 0), to - side * 1.5, r * 0.5, 0.4, _glow(c.lightened(0.45)))

# ---------------------------------------------------------------- 岩の体

static func _boulder() -> VoxelGrid:
	var g := VoxelGrid.new(Vector3i(44, 44, 44))
	var rock := Color("8d8f94")
	g.rock(Vector3(21.5, 21.5, 21.5), Vector3(23.5, 23.5, 23.5), rock, 5)
	g.speckle(rock, rock.darkened(0.16), 5, 3)
	g.speckle(rock, rock.lightened(0.12), 9, 2, 7)
	return g

## 岩窟のぬしが丸まった姿：岩の甲羅の玉に、紫の水晶が並ぶ。
static func _curl() -> VoxelGrid:
	var g := VoxelGrid.new(Vector3i(72, 72, 70))
	var rock := Color("646778")
	var c := Vector3(35.5, 35.5, 32.0)
	g.ell(c, Vector3(28, 28, 27), rock.darkened(0.4))
	for i in 3:  # 甲羅の板の輪
		for k in 8:
			var a := k * TAU / 8.0 + i * 0.4
			var lat: float = [-0.75, 0.0, 0.75][i]
			var n := Vector3(cos(a) * cos(lat), sin(a) * cos(lat), sin(lat))
			g.rock(c + n * 22.0, Vector3(12, 12, 11), rock, i * 8 + k)
	g.rock(c + Vector3(0, 0, 22), Vector3(13, 13, 11), rock, 40)
	g.speckle(rock, rock.darkened(0.16), 6, 3)
	for k in 10:
		var a := k * TAU / 10.0
		var n := Vector3(cos(a) * 0.72, sin(a) * 0.72, 0.68 if k % 2 == 0 else 0.1)
		_crystal(g, c + n * 26.0, c + n * (38.0 if k % 2 == 0 else 35.0), 3.4, Color("b06aff"))
	return g

## 巨人の手かせと くさりの色（灰色の岩の体に まぎれない、暗い鉄）
const CUFF := Color("474b5e")

## 巨人（岩転がし）と岩窟のぬし：角ばった岩を積んだ体。大きな腕とこぶしを地面近くまで垂らす。
## chained：両手首に、手かせと ちぎれた くさりが のこっている（ムート。2026-12-28）。
static func _giant(pose: String, cave: bool, chained := false) -> VoxelGrid:
	var g := VoxelGrid.new(Vector3i(92, 90, 106))
	var rock := Color("93959c") if not cave else Color("646778")
	var joint := rock.lerp(VoxelGrid.SHADOW, 0.6)
	var glow := Color("ffb03a") if not cave else Color("c98aff")
	var k := _step(pose)
	var cx := 45.5
	var cy := 38.0
	var sink: float = _pick(pose, {"walk0": 1.5, "walk2": 1.5, "wind": 2.0, "hit": 7.0, "follow": 9.0, "cast": 3.0, "hurt": 13.0}, 0.0)
	var lean: float = _pick(pose, {"wind": -5.0, "hit": 13.0, "follow": 12.0, "cast": 7.0, "hurt": 8.0}, 2.0 if not cave else 5.0)
	# 足
	for side: int in [-1, 1]:
		var fy := 0.0
		var up := 0.0
		if k >= 0:
			var ph := k if side < 0 else (k + 2) % 4
			fy = [7.0, 0.0, -7.0, 0.0][ph]
			up = [0.0, 0.0, 1.0, 5.0][ph]
		elif pose in ["hit", "follow", "wind", "cast"]:
			fy = 6.0 if side < 0 else -6.0
		var foot := Vector3(cx + side * 13.0, cy + fy, up)
		g.limb(Vector3(cx + side * 11.0, cy, 27.0 - sink), foot + Vector3(0, 0, 9), 7.0, 7.0, joint)
		g.rock(Vector3(cx + side * 12.0, cy + fy * 0.4 + 1.0, 21.0 - sink * 0.6 + up * 0.6), Vector3(10.0, 10.0, 9.5), rock, 3 + side)
		g.rock(foot + Vector3(side * 0.5, 2.5, 6.5), Vector3(11.0, 13.0, 8.5), rock, 6 + side)
	# 胴
	var base := 31.0 - sink
	g.rock(Vector3(cx, cy + lean * 0.1, base), Vector3(19, 15, 11), rock.darkened(0.12), 10)
	var chest := Vector3(cx, cy + lean * 0.6, base + 22.0)
	g.ell(chest, Vector3(21, 15, 18), joint)
	g.rock(chest + Vector3(0, 0, 2.0), Vector3(29, 20, 21), rock, 11)
	g.rock(chest + Vector3(-9.0, 9.0, 1.0), Vector3(12.5, 10.0, 12.0), rock.lightened(0.05), 12)  # 胸の2枚の岩
	g.rock(chest + Vector3(10.0, 9.0, 2.0), Vector3(12.5, 10.0, 11.5), rock.lightened(0.05), 13)
	g.rock(chest + Vector3(0, -8.0, 10.0), Vector3(20, 13, 12), rock, 14)
	# 腕
	for side: int in [-1, 1]:
		var sh := chest + Vector3(side * 26.0, lean * 0.15, 10.0)
		var hand: Vector3
		match pose:
			"wind":
				hand = Vector3(cx + side * 17.0, cy - 12.0, 93.0)
			"hit":
				hand = Vector3(cx + side * 12.0, cy + 38.0, 11.0)
			"follow":
				hand = Vector3(cx + side * 14.0, cy + 36.0, 9.5)
			"cast":
				hand = Vector3(cx + side * 13.0, cy + 36.0, 34.0)
			"hurt":
				hand = Vector3(cx + side * 29.0, cy + 16.0, 9.0)
			_:
				var sw: float = 0.0 if k < 0 else [-9.0, 0.0, 9.0, 0.0][k] * side * -1.0
				hand = Vector3(cx + side * 33.0, cy + 7.0 + sw, 15.0 + absf(sw) * 0.3)
		var elbow := (sh + hand) * 0.5 + Vector3(side * 5.0, -5.0 if pose != "wind" else 5.0, 1.0)
		g.limb(sh, elbow, 6.5, 6.0, joint)
		g.limb(elbow, hand, 6.0, 7.0, joint)
		g.rock(sh + Vector3(side * 1.0, 0, 2.0), Vector3(12.5, 12.5, 11.5), rock.lightened(0.04), 20 + side)
		g.rock(sh.lerp(elbow, 0.75), Vector3(8.5, 8.5, 8.5), rock, 23 + side)
		g.rock(elbow.lerp(hand, 0.5), Vector3(9.5, 9.5, 9.5), rock, 26 + side)
		g.rock(hand, Vector3(12.0, 12.0, 11.0), rock.lightened(0.05), 29 + side)
		if pose in ["", "walk0", "walk1", "walk2", "walk3", "hurt"]:  # 指の節
			for q in 3:
				g.rock(hand + Vector3((q - 1) * 6.0, 9.0, -3.5), Vector3(4.0, 4.5, 5.0), rock.darkened(0.06), 33 + q)
		if chained:
			var wrist := hand.lerp(elbow, 0.46)
			var along := (hand - elbow).normalized()
			var u := along.cross(Vector3(0, 1, 0) if absf(along.y) < 0.8 else Vector3(1, 0, 0)).normalized()
			var v := along.cross(u)
			for i in 30:
				var a := i * TAU / 30.0
				for q in 3:
					g.ell(wrist + (u * cos(a) + v * sin(a)) * 11.6 + along * (q - 1) * 2.0, Vector3.ONE * 1.8, CUFF)
			TaleProps.hang(g, wrist + Vector3(side * 9.0, 7.0, -4.0), 3 if side > 0 else 2, 1.35, CUFF.lightened(0.12))
	# 頭：肩の間に沈んだ小さな頭、張り出したまゆ、光る目
	var hd := chest + Vector3(0, 12.0 + lean * 0.45, 25.0 - (6.0 if pose == "hurt" else 0.0) - (3.0 if cave else 0.0))
	g.limb(chest + Vector3(0, 4, 14), hd, 8.0, 7.0, joint)
	g.rock(hd, Vector3(13.0, 12.0, 12.0), rock.lightened(0.06), 41)
	g.rock(hd + Vector3(0, 5.0, -7.5), Vector3(10.5, 8.5, 6.0), rock, 42)  # あご
	var z := roundi(hd.z)
	g.front_rect(roundi(cx - 10), roundi(cx + 10), z - 5, z + 2, _glow(Color("1d1826")), int(hd.y))
	if pose == "hurt":
		for side: int in [-1, 1]:
			g.front_rect(roundi(cx + side * 5 - 2), roundi(cx + side * 5 + 2), z - 2, z - 2, _glow(glow.darkened(0.25)), int(hd.y))
	else:
		_angry_eyes(g, cx, z - 4, 2.0, 7, 4, glow, Color("fff3c8"), int(hd.y))
	g.box(hd + Vector3(0, 9.0, 4.6), Vector3(11.0, 4.0, 2.4), rock.darkened(0.05), Basis.IDENTITY, 1.5)  # まゆ
	g.speckle(rock, rock.darkened(0.15), 6, 3)
	g.speckle(rock.lightened(0.05), rock.darkened(0.08), 6, 3)
	if cave:
		var c := Color("b06aff")
		for i in 9:  # 背と肩の水晶
			var a := (i - 4) / 4.0
			var at := chest + Vector3(a * 24.0, -10.0 + absf(a) * 4.0, 14.0 - absf(a) * 3.0)
			_crystal(g, at, at + Vector3(a * 9.0, -7.0 - (i % 2) * 4.0, 15.0 + (i % 3) * 3.0 - absf(a) * 4.0), 5.0 - (i % 2) * 1.0, c)
		for side: int in [-1, 1]:
			_crystal(g, hd + Vector3(side * 7, 0, 8), hd + Vector3(side * 13, -3, 19), 2.8, c)
		g.paint(chest + Vector3(0, 18, 0), Vector3(3.5, 8, 9), _glow(Color("8a4ad0")))
	else:
		var moss := Color("6a9a48")
		g.paint(chest + Vector3(0, -6, 24), Vector3(30, 22, 9), moss)  # 肩と背のこけ
		for side: int in [-1, 1]:
			g.paint(chest + Vector3(side * 27, 0, 22), Vector3(13, 12, 7), moss)
		g.paint(hd + Vector3(-2, -3, 11), Vector3(10, 9, 5), moss)
		g.speckle(moss, moss.lightened(0.18), 4, 2)
		for i in 9:  # 肩と背に生えた草
			var at := chest + Vector3(-22 + i * 5.5, -6 - (i % 3) * 4, 21 - absf(i - 4) * 1.2)
			g.limb(at, at + Vector3((i % 3 - 1) * 2, -1, 5 + (i % 2) * 3), 1.5, 0.5, moss.lightened(0.12))
	return g

# ---------------------------------------------------------------- 獣

## 草むらの大蛇：うねる長い体、背のひし形の模様、もたげた首。かむときは首がいっぱいに伸びる。
static func _snake(pose: String) -> VoxelGrid:
	var g := VoxelGrid.new(Vector3i(64, 116, 56))
	var skin := Color("4f9440")
	var dark := Color("2f5c34")
	var belly := Color("dbe0a0")
	var k := maxi(_step(pose), 0)
	var cx := 31.5
	var n := 26
	var pts: Array[Vector3] = []
	var rs: Array[float] = []
	for i in n:
		var t := float(i) / (n - 1)
		var r := lerpf(1.6, 8.0, minf(1.0, t * 1.8)) - maxf(0.0, t - 0.8) * 7.0
		var amp := 17.0 * (1.0 - t * 0.55) * minf(1.0, 0.4 + t * 3.0)
		pts.append(Vector3(cx + sin(t * 9.5 - k * PI / 2.0) * amp, 4.0 + t * 68.0, r))
		rs.append(r)
	# 首：胴の先から頭へ
	var head: Vector3 = _pick(pose, {"wind": Vector3(cx, 66, 45), "hit": Vector3(cx, 98, 17), "follow": Vector3(cx, 93, 13), "cast": Vector3(cx, 86, 34), "hurt": Vector3(cx + 7, 86, 8)}, Vector3(cx + sin(k * PI / 2.0) * 2.0, 83, 33))
	var root: Vector3 = pts[-1]
	var mid := (root + head) * 0.5 + Vector3(0, -9 if pose != "wind" else 12, 3 if pose != "wind" else -4)
	for i in range(1, 9):
		var t := i / 8.0
		pts.append(root.lerp(mid, t).lerp(mid.lerp(head, t), t))
		rs.append(lerpf(6.6, 5.8, t))
	for i in range(1, pts.size()):
		g.limb(pts[i - 1], pts[i], rs[i - 1], rs[i], skin)
	for i in range(1, pts.size()):  # 腹（下の面）と、背の模様
		var up := Vector3(0, 0, 1) if i < n else Vector3(0, -0.75, 0.65)
		g.paint(pts[i] - up * rs[i] * 1.0, Vector3.ONE * rs[i] * 0.78, belly)
		if i % 3 == 0 and i > 3:
			g.paint(pts[i] + up * rs[i] * 0.95, Vector3.ONE * rs[i] * 0.72, dark)
			g.paint(pts[i] + up * rs[i] * 1.0, Vector3.ONE * rs[i] * 0.36, Color("d9b84a"))
	g.speckle(skin, skin.darkened(0.12), 5, 2)
	g.limb(pts[0], pts[0] + Vector3(-2, -4, 0.5), 1.5, 0.5, Color("d9b84a"))
	# 頭：平たい三角の頭
	var gape: float = _pick(pose, {"wind": 5.0, "hit": 8.0, "cast": 7.0, "hurt": 2.5}, 0.0)
	var dn := -0.25 if pose in ["", "walk0", "walk1", "walk2", "walk3"] else (0.1 if pose == "wind" else -0.05)
	var f := Vector3(0, 1, dn)
	if gape > 0.0:  # 下あご・口の中・牙
		g.limb(head + Vector3(0, 0, -2), head + f * 13.0 + Vector3(0, -1, -2.0 - gape), 5.6, 3.6, belly)
		g.limb(head + Vector3(0, 2, -1), head + f * 11.0 + Vector3(0, 0, -0.5 - gape * 0.6), 5.0, 3.0, _glow(Color("a82c40")))
	g.ell(head + Vector3(0, -1, 0.5), Vector3(10.0, 8.5, 6.6), skin)
	g.limb(head + Vector3(0, 2, 0.8), head + f * 13.0, 7.4, 4.0, skin)
	if gape <= 0.0:
		g.paint(head + f * 9.0 + Vector3(0, 0, -5.0), Vector3(9, 13, 3.4), belly)
	g.paint(head + Vector3(0, -3, 7), Vector3(4.0, 10.0, 4.5), dark)
	for side: int in [-1, 1]:
		var e := head + Vector3(side * 6.4, 5.5, 4.2)
		g.ell(e, Vector3(2.7, 3.2, 2.7), _glow(Color("ffdf3a")))
		g.ell(e + Vector3(side * 0.9, 1.0, 0.7), Vector3(1.0, 2.6, 2.4), _glow(Color("2a1408")))
		g.limb(e + Vector3(-side * 1.5, -3.0, 3.0), e + Vector3(side * 1.2, 3.4, 2.4), 1.5, 1.0, dark)  # まぶた
		g.dot(head + f * 16.0 + Vector3(side * 2, 0, 1), dark)
		if gape > 0.0:
			var fang := head + f * 13.0 + Vector3(side * 3.0, 0, -2.5)
			g.limb(fang, fang + Vector3(0, 0.6, -5.5), 1.3, 0.4, _glow(Color("fffbe8")))
	if pose in ["", "walk1", "walk3", "hurt"]:  # ちろちろ出す舌
		var tip := head + f * 17.0 + Vector3(0, 0, -1.5)
		g.limb(tip, tip + Vector3(0, 5, -0.5), 0.8, 0.7, _glow(Color("ea4a5e")))
		for side: int in [-1, 1]:
			g.limb(tip + Vector3(0, 5, -0.5), tip + Vector3(side * 2.4, 8, 0), 0.7, 0.6, _glow(Color("ea4a5e")))
	return g

## 溶岩洞のぬし：黒い岩のうろこの下が赤く光る大トカゲ。尾の先は炎。
static func _salamander(pose: String) -> VoxelGrid:
	var g := VoxelGrid.new(Vector3i(66, 112, 44))
	var skin := Color("a8412c")
	var plate := Color("4a2b2c")
	var glow := _glow(Color("ffb23c"))
	var k := _step(pose)
	var kk := maxi(k, 0)
	var cx := 32.5
	var sway := sin(kk * PI / 2.0) * 3.0 if k >= 0 else 0.0
	var hz: float = 11.0 + float(_pick(pose, {"wind": -3.0, "hit": 3.0, "hurt": -4.0, "cast": 2.0}, 0.0))
	var a0 := Vector3(cx, 38, hz)
	var a1 := Vector3(cx + sway, 54, hz + 1.0)
	var a2 := Vector3(cx, 70, hz + 1.5)
	# 足：横に張り出す。対角の足をそろえて出す
	for i in 4:
		var front := i < 2
		var side := -1.0 if i % 2 == 0 else 1.0
		var hip := (a2 if front else a0) + Vector3(side * 7.0, 0, -1.0)
		var y := 0.0
		var up := 0.0
		if k >= 0:
			var ph := k if i in [0, 3] else (k + 2) % 4
			y = [7.0, 0.0, -7.0, 0.0][ph]
			up = [0.0, 0.0, 0.5, 4.0][ph]
		elif pose == "hit":
			y = 9.0 if front else -9.0
			up = 6.0 if front else 0.0
		elif pose == "wind":
			y = 4.0 if front else 3.0
		var foot := Vector3(hip.x + side * 13.0, hip.y + y + (4.0 if front else -2.0), up + 2.4)
		g.limb2(hip, foot, Vector3(side * 2.0, 0, 5.0), 5.0, 3.0, skin.darkened(0.12))
		g.ell(foot, Vector3(4.0, 4.6, 2.4), skin.darkened(0.12))
		for q in 3:
			g.limb(foot, foot + Vector3(side * (1.0 + q), 5.5 - q * 1.8, -1.0), 1.4, 0.5, Color("2a1a1e"))
	# 尾
	var prev := a0
	for i in range(1, 9):
		var t := i / 8.0
		var p := Vector3(cx + sin(t * 4.0 + kk * PI / 2.0) * 9.0 * t, 38.0 - t * 31.0, hz + t * t * (7.0 if pose != "hurt" else -5.0))
		g.limb(prev, p, lerpf(8.0, 2.0, t - 0.125), lerpf(8.0, 2.0, t), skin)
		prev = p
	for i in 5:  # 尾の先の炎
		var o := Vector3(sin(i * 2.4 + kk) * 3.0, -2.0 - i * 0.6, 3.0 + i * 1.6)
		g.limb(prev, prev + o + Vector3(0, -2, 4), 3.4, 0.6, _glow(Color("ff5a1e") if i % 2 == 0 else Color("ff9a2c")))
	g.limb(prev, prev + Vector3(0, -3, 7), 2.0, 0.5, _glow(Color("ffe06a")))
	# 胴
	g.limb(a0, a1, 10.0, 11.5, skin)
	g.limb(a1, a2, 11.5, 10.5, skin)
	g.paint(Vector3(cx, 54, hz - 9), Vector3(12, 30, 6), Color("e89a4a"))
	# 頭
	var hd := Vector3(cx + sway * 0.4, 84.0 + float(_pick(pose, {"wind": -4.0, "hit": 8.0, "follow": 5.0, "cast": 3.0}, 0.0)), hz + 3.0 + float(_pick(pose, {"wind": 4.0, "cast": 4.0, "hurt": -4.0}, 0.0)))
	g.limb(a2, hd, 9.5, 8.0, skin)
	var gape: float = _pick(pose, {"wind": 3.0, "hit": 7.0, "cast": 8.0, "hurt": 2.0}, 0.0)
	if gape > 0.0:
		g.limb(hd + Vector3(0, 0, -2), hd + Vector3(0, 14, -3.0 - gape), 7.0, 4.6, skin.darkened(0.1))
		g.limb(hd + Vector3(0, 3, -1.5), hd + Vector3(0, 13, -1.5 - gape * 0.5), 6.0, 4.0, glow if pose == "cast" else _glow(Color("ff7a28")))
	g.ell(hd, Vector3(10.0, 10.0, 8.0), skin)
	g.limb(hd + Vector3(0, 3, 1), hd + Vector3(0, 14, 0), 8.0, 5.4, skin)
	for side: int in [-1, 1]:
		for q in 3:
			if gape > 0.0:
				var t := hd + Vector3(side * (6.2 - q * 1.2), 9.0 + q * 4.0, -3.4)
				g.limb(t, t + Vector3(0, 0, -3.2), 1.0, 0.4, _glow(BONE))
		g.limb(hd + Vector3(side * 6, -3, 5), hd + Vector3(side * 11, -12, 10), 2.8, 0.7, plate)  # 角
		var e := hd + Vector3(side * 6.6, 5.5, 4.6)
		g.ell(e, Vector3(2.5, 3.0, 2.3), _glow(Color("fff08a")))
		g.ell(e + Vector3(side * 0.9, 0.8, 0.6), Vector3(0.9, 2.2, 2.0), _glow(Color("7a1408")))
		g.limb(e + Vector3(-side, -3, 2.6), e + Vector3(side * 1.0, 3.2, 2.0), 1.5, 1.0, plate)
	# 背の岩のうろこと、その間の光
	for i in 11:
		var t := i / 10.0
		var y := lerpf(80.0, 26.0, t)
		var top := hz + (12.0 if y > 40 and y < 72 else 9.5) - (3.0 if t > 0.85 else 0.0)
		var x := cx + (sway * (1.0 - absf(y - 54) / 16.0) if absf(y - 54) < 16 else 0.0)
		if t > 0.85:
			x += sin(0.4 + kk * PI / 2.0) * 1.0
		g.paint(Vector3(x, y, top), Vector3(5.5, 3.0, 5.0), glow)
		g.rock(Vector3(x, y + 0.5, top), Vector3(3.8, 3.2, 5.5), plate, i)
		for side: int in [-1, 1]:
			g.paint(Vector3(x + side * 8.0, y, top - 4.0), Vector3(3.4, 2.4, 3.6), plate if i % 2 == 0 else skin.darkened(0.2))
	return g

## 女王蜂：太ったしま模様の腹、ふさふさの胸、冠。羽は4枚で、速く羽ばたく。刺すときは腹を前へ丸める。
static func _queen(pose: String) -> VoxelGrid:
	var g := VoxelGrid.new(Vector3i(92, 84, 62))
	var yellow := Color("f2b52c")
	var black := Color("33283a")
	var k := maxi(_step(pose), 0)
	var cx := 45.5
	var c := Vector3(cx, 46, 30)
	var tail_root := c + Vector3(0, -8, -1)
	var tip: Vector3 = _pick(pose, {"wind": Vector3(cx, 12, 26), "hit": Vector3(cx, 58, 6), "follow": Vector3(cx, 48, 5), "hurt": Vector3(cx, 14, 8)}, Vector3(cx, 13, 13))
	var bend: Vector3 = _pick(pose, {"hit": Vector3(0, -16, -6), "follow": Vector3(0, -14, -5)}, Vector3(0, -3, 4))
	var mid := (tail_root + tip) * 0.5 + bend
	for i in 15:  # 腹：しま
		var t := i / 14.0
		var p := tail_root.lerp(mid, t).lerp(mid.lerp(tip, t), t)
		var r := 5.0 + sin(minf(1.0, t * 1.15) * PI) * 9.5 - t * 2.5
		g.ell(p, Vector3(r, r, r * 0.94), yellow if (i / 2) % 2 == 0 else black)
	var sting := (tip - mid).normalized()
	g.limb(tip, tip + sting * 9.0, 1.8, 0.4, BONE)
	# 胸：毛
	g.ell(c, Vector3(10.5, 10.0, 9.5), Color("b5722a"))
	for i in 12:
		var a := i * TAU / 12.0
		g.limb(c + Vector3(cos(a) * 7, 4.0, sin(a) * 6.5), c + Vector3(cos(a) * 12.0, 7.0, sin(a) * 11.0), 2.8, 0.7, Color("ffe2a0"))
	# 足
	for i in 6:
		var side := -1.0 if i % 2 == 0 else 1.0
		var row := i / 2
		var root := c + Vector3(side * 6, 5.0 - row * 5.0, -6)
		var out: float = _pick(pose, {"hit": 10.0, "wind": 4.0}, 5.0)
		var knee := root + Vector3(side * 8, out * (1.0 - row) * 0.8, 1)
		g.limb(root, knee, 1.8, 1.4, black)
		g.limb(knee, knee + Vector3(side * 1.0, 2.0 - row * 2.0 + (out - 5.0) * 0.6, -13), 1.4, 0.7, black)
	# 頭
	var hd := c + Vector3(0, 17 + float(_pick(pose, {"wind": -2.0, "hit": 1.0}, 0.0)), 4 + float(_pick(pose, {"wind": 2.0, "hurt": -4.0}, 0.0)))
	g.ell(hd, Vector3(10.0, 8.6, 9.0), yellow)
	g.paint(hd + Vector3(0, 2, 8), Vector3(9, 9, 5), black)
	g.paint(hd + Vector3(0, 9, -3), Vector3(4.4, 6, 4.5), Color("ffe2a0"))
	for side: int in [-1, 1]:
		var e := hd + Vector3(side * 6.0, 4.6, 1.0)
		g.ell(e, Vector3(4.0, 4.4, 5.2), _glow(Color("8a1c3c")))
		g.ell(e + Vector3(-0.6, 2.2, 1.8), Vector3(2.2, 2.4, 2.0), _glow(Color("ff5a6e")))
		g.ell(e + Vector3(-1.0, 3.2, 2.8), Vector3(1.0, 1.4, 1.0), _glow(Color("ffe6ea")))
		g.limb(hd + Vector3(side * 2.4, 7, -5), hd + Vector3(side * (1.0 if pose == "follow" else 3.6), 11.5, -7), 1.5, 0.7, black)  # あご
		var an := hd + Vector3(side * 4, 4, 8)
		g.limb(an, an + Vector3(side * 4, 5, 8), 1.0, 0.8, black)
		g.limb(an + Vector3(side * 4, 5, 8), an + Vector3(side * 8, 9, 7), 0.8, 1.4, black)
	# 冠
	for i in 24:
		var a := i * TAU / 24.0
		var h := 3.0 + (5.0 if i % 4 == 0 else (1.5 if i % 2 == 0 else 0.0))
		g.box(hd + Vector3(cos(a) * 6.0, sin(a) * 5.4 - 0.5, 7.0 + h * 0.5), Vector3(0.9, 0.9, h * 0.5), GOLD)
	g.ell(hd + Vector3(0, 5.2, 9.0), Vector3(1.8, 1.4, 1.8), _glow(Color("ff4a6a")))
	# 羽（すきとおる：点を1つおきに抜くとちらつくので、明るい水色のうすい板に、すじを入れる）
	var beat_z: float = [14.0, 5.0, -4.0, 5.0][k]
	if pose == "wind":
		beat_z = 20.0
	elif pose == "hurt":
		beat_z = -8.0
	for side: int in [-1, 1]:
		for w in 2:
			var root := c + Vector3(side * 5, -1.0 - w * 5.0, 8)
			var tipw := root + Vector3(side * (33.0 - w * 9.0), -6.0 - w * 9.0, beat_z * (1.0 - w * 0.3))
			var across := Vector3(0, 1, 0)
			for i in 34:
				var t := i / 33.0
				var wide := (sin(pow(t, 0.7) * PI) * 8.0 + 1.5) * (1.0 - w * 0.2)
				var p := root.lerp(tipw, t)
				var vein := i % 9 == 0
				g.box(p, Vector3(0.7, wide, 0.5), _glow(Color("a9c8ea") if vein else Color("dcecfb")))
				g.box(p + across * wide * 0.96, Vector3(0.7, 0.8, 0.6), _glow(Color("8fb0da")))
				g.box(p - across * wide * 0.96, Vector3(0.7, 0.8, 0.6), _glow(Color("8fb0da")))
	return g

# ---------------------------------------------------------------- 溶岩・宝箱

## 満ち引きする溶岩：冷えた岩の板を浮かべた、とけた岩のかたまり。大きな口と、たれ落ちる2本の腕。
static func _lava(pose: String) -> VoxelGrid:
	var g := VoxelGrid.new(Vector3i(84, 84, 66))
	var hot := Color("f0601e")
	var crust := Color("4a2e2e")
	var k := maxi(_step(pose), 0)
	var wob := sin(k * PI / 2.0)
	var cx := 41.5
	var cy := 38.0
	var tall: float = _pick(pose, {"wind": 0.82, "hit": 1.08, "follow": 0.9, "cast": 1.14, "hurt": 0.72}, 1.0 + wob * 0.03)
	var fwd: float = _pick(pose, {"wind": -4.0, "hit": 8.0, "follow": 6.0, "cast": 2.0, "hurt": -2.0}, 0.0)
	for i in 10:  # 床に広がる溶岩
		var a := i * TAU / 10.0
		g.ell(Vector3(cx + cos(a) * (25 + wob * (i % 2)), cy + sin(a) * 24, 1.5), Vector3(9.5, 9.0, 3.6), Color("d8431a"))
	g.ell(Vector3(cx, cy, 2.0), Vector3(30, 29, 7.0), Color("d8431a"))
	g.ell(Vector3(cx, cy + fwd * 0.3, 12.0 * tall), Vector3(27, 25, 15 * tall), hot)
	g.ell(Vector3(cx, cy + fwd * 0.8, 29.0 * tall), Vector3(20.5, 19, 17 * tall), hot)
	var hd := Vector3(cx, cy + fwd, 41.0 * tall)
	g.ell(hd, Vector3(15.5, 14.5, 12.0 * tall), hot)
	# 腕
	for side: int in [-1, 1]:
		var sh := Vector3(cx + side * 19, cy + fwd * 0.7, 30 * tall)
		var hand: Vector3 = _pick(pose, {"wind": Vector3(cx + side * 25, cy - 8, 55), "hit": Vector3(cx + side * 13, cy + 34, 12), "follow": Vector3(cx + side * 14, cy + 32, 7), "cast": Vector3(cx + side * 30, cy + 8, 52), "hurt": Vector3(cx + side * 31, cy + 10, 6)},
			Vector3(cx + side * (31 + wob), cy + 13, 14 + wob * side * 2.0))
		var el := (sh + hand) * 0.5 + Vector3(side * 5, 0, 3)
		g.limb(sh, el, 8.5, 6.5, hot)
		g.limb(el, hand, 6.5, 8.0, hot)
		for q in 3:
			g.limb(hand, hand + (hand - el).normalized() * 6.0 + Vector3((q - 1) * 5.0, 0, -4.0), 4.0, 1.4, hot)
		g.rock(el, Vector3(7.8, 7.8, 6.5), crust, 60 + side)
		g.rock(sh + Vector3(side * 2, 0, 4), Vector3(10.0, 9.0, 7.5), crust, 63 + side)
	# 熱い所は黄色く
	g.paint(Vector3(cx, cy + 22 + fwd * 0.5, 22 * tall), Vector3(14, 13, 12), Color("ff9a2c"))
	g.speckle(hot, Color("ff8a2a"), 4, 4)
	# 冷えた岩の板
	for i in 18:
		var a := i * 2.4
		var lv := i % 3
		var rr: float = [28.0, 22.0, 17.0][lv]
		var rise: float = [9.0, 24.0, 37.0][lv] * tall
		var at := Vector3(cx + cos(a) * rr * 0.92, cy + fwd * [0.3, 0.6, 0.9][lv] + sin(a) * rr * 0.88, rise)
		if sin(a) > 0.55 and lv > 0:
			continue  # 顔と胸はあける
		g.rock(at, Vector3(7.5, 6.5, 6.0), crust, i)
	g.rock(hd + Vector3(0, -4, 9.5 * tall), Vector3(13, 11, 6.0), crust, 70)
	for side: int in [-1, 1]:
		g.rock(hd + Vector3(side * 10, -1, 9 * tall), Vector3(4.5, 4.5, 10.0), crust, 72 + side)
	g.speckle(crust, crust.lightened(0.14), 5, 3)
	# 顔
	var z := roundi(hd.z)
	var lim := int(hd.y)
	if pose == "hurt":
		for side: int in [-1, 1]:
			g.front_rect(roundi(cx + side * 6 - 3), roundi(cx + side * 6 + 3), z + 1, z + 2, _glow(Color("5a1410")), lim)
	else:
		for side: int in [-1, 1]:
			for q in 7:
				var x := roundi(cx + side * (3.0 + q))
				g.front_rect(x, x, z + q / 2, z + 4 + q / 2, _glow(Color("fff4b0")), lim)
			g.front_rect(roundi(cx + side * 6 - 1), roundi(cx + side * 6 + 1), z + 1, z + 4, _glow(Color("b81e10")), lim)
	var m: int = _pick(pose, {"wind": 3, "hit": 7, "cast": 7, "follow": 5}, 4)
	g.front_rect(roundi(cx - 9), roundi(cx + 9), z - 5 - m, z - 5, _glow(Color("4a0e0c")), lim)
	for i in 5:
		var x := roundi(cx - 8 + i * 4)
		g.front_rect(x, x + 1, z - 7, z - 5, _glow(Color("ffd25a")), lim)
		if m > 4:
			g.front_rect(x + 2, x + 3, z - 5 - m, z - 3 - m, _glow(Color("ffd25a")), lim)
	return g

## 宝箱の王：金の飾りの大きな宝箱に冠。open は口を開けて歯と舌。本物だけ、背中に金のしっぽ（カメラを回すと見える）。
static func _chest_king(variant: String, pose: String) -> VoxelGrid:
	var g := VoxelGrid.new(Vector3i(60, 74, 78))
	var shut := variant != "open"
	EnemyModels.chest_beast(g, "closed" if shut else pose, Color("8f4a34"), GOLD, 1.75, true)
	if variant != "decoy":
		var cy := (g.size.y - 1) * 0.5 - 7.0 - 17.5
		var z := 5.0 if shut else 9.0
		var p := [Vector3(29.5, cy, z), Vector3(29.5, cy - 4, z + 2), Vector3(32.0, cy - 6, z + 7), Vector3(29.5, cy - 6, z + 12)]
		for i in 3:
			g.limb(p[i], p[i + 1], 2.2 - i * 0.3, 2.0 - i * 0.3, GOLD)
		g.ell(p[3] + Vector3(0, 0, 2.5), Vector3(3.6, 2.6, 3.8), GOLD.lightened(0.25))
	return g

# ---------------------------------------------------------------- 騎士

## 廃城の主：くすんだ鋼の大鎧と赤いマント。角でなく赤い房のかぶと、赤く光る目、身の丈ほどの大剣。armed が false なら、剣を置いたあと（場面だけ）。
static func _castle_lord(pose: String, armed := true) -> VoxelGrid:
	var g := VoxelGrid.new(Vector3i(116, 118, 98))
	var c := {"armor": Color("747a90"), "trim": Color("c9a85a"), "cloth": Color("9a2c3a"), "cloth_dark": Color("621c30"),
		"glow": Color("ff5a4a"), "s": 2.1, "plume": Color("c8323e")}
	if armed:
		c.merge({"blade": 30.0, "blade_w": 3.2, "steel": Color("d4dae6")})
	return EnemyModels.knight(g, pose, c)

## 闇の王：黒い鎧と紫の光、とがった冠と長い角、すそのちぎれた長いマント。左手だけは、まだガルドのもの（手袋の色が違う）。
## かぶとは、最後まで割れない（ガルドの顔は出さない。ユーザーの決定）。armed が false なら、剣を地面に突き立てたあと、empty なら、中に だれも いない よろい（どちらも場面だけ）。
## variant：""（いま。外とうは、ちぎれている）・cloak（あの夜まで。外とうで二人をくるむ前）・rest（剣をはなした）・empty（からっぽの よろい）
static func _dark_king(pose: String, variant := "") -> VoxelGrid:
	var empty := variant == "empty"
	var g := VoxelGrid.new(Vector3i(116, 118, 104))
	var c := {"hand": Color("f2c890"), "armor": Color("3b3450"), "trim": Color("8a6ac0"), "cloth": Color("4c2164"), "cloth_dark": Color("2c1440"),
		"glow": Color("231c30") if empty else Color("c77dff"), "s": 2.1, "crown": true, "hollow": empty, "torn": variant != "cloak"}
	if empty:
		c["hand"] = c["trim"]
	if variant in ["", "cloak"]:
		c.merge({"blade": 31.0, "blade_w": 2.8, "steel": Color("8f86c0")})
	return EnemyModels.knight(g, pose, c)

# ---------------------------------------------------------------- 塔の三体

## 双子：白い仮面と長い衣の神官。金の輪のついた杖を持つ。すそが浮いてゆれる。
static func _twin(pose: String) -> VoxelGrid:
	var g := VoxelGrid.new(Vector3i(66, 66, 92))
	var robe := Color("ddd6c6")
	var violet := Color("7d5fb4")
	var k := maxi(_step(pose), 0)
	var wob := sin(k * PI / 2.0)
	var cx := 32.5
	var cy := 30.0
	var lean: float = _pick(pose, {"wind": -4.0, "hit": 7.0, "follow": 6.0, "cast": 2.0, "hurt": -5.0}, 0.0)
	# 衣：ひだのあるすそ
	for i in 14:
		var a := i * TAU / 14.0
		var w := sin(a * 3.0 + k * PI / 2.0)
		g.limb(Vector3(cx + cos(a) * 7, cy + lean * 0.5 + sin(a) * 6, 38), Vector3(cx + cos(a) * (14.5 + w), cy - lean * 0.2 + sin(a) * (13.5 + w), 5.0 + w), 3.6, 4.2, robe)
		g.limb(Vector3(cx + cos(a) * (14.5 + w), cy - lean * 0.2 + sin(a) * (13.5 + w), 5.0 + w), Vector3(cx + cos(a) * (15.5 + w), cy - lean * 0.2 + sin(a) * (14.5 + w), 2.5 + w), 4.0, 3.4, violet)
	g.lathe(Vector2(cx, cy), [[4, 13], [38, 7]], robe.darkened(0.25), 0.95)
	var chest := Vector3(cx, cy + lean * 0.8, 42)
	g.ell(chest, Vector3(10.5, 8.5, 11), robe)
	g.limb(chest + Vector3(0, 7.5, 6), Vector3(cx, cy + 14.5, 8), 2.6, 3.2, violet)  # 前の帯
	g.limb(chest + Vector3(0, 9.0, 5), Vector3(cx, cy + 16.5, 9), 1.0, 1.2, GOLD)
	g.ell(chest + Vector3(0, 0, 7), Vector3(14, 10.5, 5.5), violet)  # 肩の布
	g.lathe(Vector2(chest.x, chest.y), [[chest.z + 2.0, 13.4], [chest.z + 3.4, 13.8]], GOLD, 0.78)
	# 腕と杖
	var hr: Vector3 = _pick(pose, {"wind": Vector3(14, -4, 16), "hit": Vector3(3, 20, 4), "follow": Vector3(-4, 18, -2), "cast": Vector3(12, 10, 14), "hurt": Vector3(17, 4, -4)}, Vector3(14, 9, -4 + wob))
	var hl: Vector3 = _pick(pose, {"wind": Vector3(-14, 9, 4), "hit": Vector3(-13, -4, -6), "follow": Vector3(-13, 0, -7), "cast": Vector3(-11, 13, 8), "hurt": Vector3(-17, 4, -2)}, Vector3(-11, 9, -5 - wob))
	for side in 2:
		var sh := chest + Vector3(-9 if side == 0 else 9, 0, 5)
		var hand := chest + (hl if side == 0 else hr)
		var el := (sh + hand) * 0.5 + Vector3(-2 if side == 0 else 2, -1, -2)
		g.limb(sh, el, 4.4, 4.8, robe)
		g.limb(el, hand.lerp(el, 0.2), 4.8, 6.0, robe)
		g.limb(hand.lerp(el, 0.2), hand.lerp(el, 0.14), 5.8, 5.4, violet)
		g.ell(hand, Vector3.ONE * 3.0, Color("8d86a4"))
	var h := chest + hr
	var d: Vector3 = _pick(pose, {"wind": Vector3(0.25, -0.5, 1), "hit": Vector3(-0.1, 1, 0.25), "follow": Vector3(-0.8, 0.8, 0.1), "hurt": Vector3(0.6, 0.1, 1)}, Vector3(0, 0.05, 1))
	d = d.normalized()
	var low := h - d * minf(24.0, (h.z - 1.0) / maxf(d.z, 0.3))
	var top := h + d * 22.0
	g.limb(low, top, 1.4, 1.6, Color("7a5634"))
	var u := d.cross(Vector3(0, 1, 0.01)).normalized()
	for i in 26:  # 杖の先の金の輪
		var a := i * TAU / 26.0
		var at := top + d * 5.5 + (u * cos(a) + d * sin(a)) * 6.0
		g.ell(at, Vector3.ONE * 1.4, GOLD)
	g.ell(top + d * 5.5, Vector3.ONE * (4.2 if pose in ["wind", "cast", "hit"] else 3.0), _glow(Color("7ab8ff")))
	g.ell(top + d * 5.5 + Vector3(-0.8, 1.2, 1.2), Vector3.ONE * 1.8, _glow(Color("eef8ff")))
	# 頭：頭巾と仮面と冠
	var hd := chest + Vector3(0, 2.0 + lean * 0.25, 20.0 - (2.0 if pose == "hurt" else 0.0))
	g.ell(hd + Vector3(0, -1.5, 0), Vector3(12.5, 11.5, 11.5), violet)
	g.limb(hd + Vector3(0, -6, -2), chest + Vector3(0, -9, 0), 8.0, 6.0, violet)
	g.ell(hd + Vector3(0, 2.0, -0.4), Vector3(10.4, 9.8, 10.2), Color("f6f1e6"))
	var z := roundi(hd.z)
	var lim := int(hd.y)
	for side: int in [-1, 1]:
		for q in 5:  # 細い目
			var x := roundi(cx + side * (2.6 + q))
			var zz := z + (1 if q in [1, 2, 3] else 0) + (1 if pose == "wind" else 0)
			g.front_rect(x, x, zz - (1 if q in [1, 2, 3] else 0), zz, _glow(Color("3a3f9a") if pose != "hurt" else Color("6a5a80")), lim)
		g.front_rect(roundi(cx + side * 4.6), roundi(cx + side * 4.6), z - 6, z - 2, _glow(Color("8f7ad0")), lim)  # 仮面の涙のすじ
	g.front_rect(roundi(cx - 1), roundi(cx + 1), z - 6, z - 6, Color("b04a60"), lim)
	g.front_rect(roundi(cx - 0.6), roundi(cx + 0.6), z + 4, z + 9, GOLD, lim)
	for i in 28:
		var a := i * TAU / 28.0
		var hh := 2.5 + (6.5 if i % 7 == 0 else (2.0 if i % 7 in [1, 6] else 0.0))
		g.box(hd + Vector3(cos(a) * 9.6, sin(a) * 8.8 - 0.5, 7.0 + hh * 0.5), Vector3(0.9, 0.9, hh * 0.5), GOLD)
	return g

## らせん塔の番人：塔の石でできた守り手。金の輪が体のまわりに浮いて回り、背中に赤い核（弱点）。
static func _guardian(pose: String) -> VoxelGrid:
	var g := VoxelGrid.new(Vector3i(96, 92, 104))
	var stone := Color("bdb6a6")
	var dark := Color("6d6780")
	var brass := Color("d0a046")
	var k := maxi(_step(pose), 0)
	var cx := 47.5
	var cy := 42.0
	var lean: float = _pick(pose, {"wind": -4.0, "hit": 9.0, "follow": 8.0, "cast": 2.0, "hurt": 7.0}, 0.0)
	var sink: float = _pick(pose, {"hit": 4.0, "follow": 5.0, "hurt": 8.0}, 0.0)
	# 土台：石の段が重なる裾
	g.lathe(Vector2(cx, cy), [[0, 23], [5, 22]], stone.darkened(0.1), 0.92)
	g.lathe(Vector2(cx, cy), [[5, 18.5], [8, 18.5]], dark, 0.92)
	g.lathe(Vector2(cx, cy), [[8, 20.5], [15, 17.5]], stone, 0.92)
	g.lathe(Vector2(cx, cy), [[15, 14.5], [18, 14.5]], brass, 0.92)
	g.lathe(Vector2(cx, cy + lean * 0.2), [[18, 13], [30 - sink * 0.5, 11]], dark, 0.92)
	for i in 12:  # 石の継ぎ目
		var a := i * TAU / 12.0
		g.paint(Vector3(cx + cos(a) * 20, cy + sin(a) * 18.5, 11.5), Vector3(0.9, 0.9, 5), dark)
	# 胴：角ばった石の胸
	var chest := Vector3(cx, cy + lean * 0.7, 45 - sink)
	g.box(chest, Vector3(18, 12.5, 15), stone, Basis.IDENTITY, 5.0)
	g.box(chest + Vector3(0, 0, 11), Vector3(20.5, 14, 4.5), stone.lightened(0.06), Basis.IDENTITY, 3.5)
	g.box(chest + Vector3(0, 12.6, -1), Vector3(9.0, 1.0, 8.5), dark, Basis.IDENTITY, 1.0)
	g.ell(chest + Vector3(0, 13, -1), Vector3(5.5, 2.6, 5.5), brass)
	g.ell(chest + Vector3(0, 14.4, -1), Vector3(3.4, 2.4, 3.4), _glow(Color("6fe6ff")))
	for side: int in [-1, 1]:  # 胸の光るすじ
		g.front_rect(roundi(cx + side * 13), roundi(cx + side * 13), roundi(chest.z - 9), roundi(chest.z + 5), _glow(Color("58b8d8")), int(chest.y))
	# 背中の核（弱点）
	g.ell(chest + Vector3(0, -12, 0), Vector3(10.5, 4.5, 10.5), brass)
	g.ell(chest + Vector3(0, -14.5, 0), Vector3(8.0, 5.5, 8.0), _glow(Color("ff4e34")))
	g.ell(chest + Vector3(0, -17.6, 1), Vector3(4.6, 3.6, 4.6), _glow(Color("ffc49a")))
	# 腕：肩・腕・こぶしの石が、金の玉でつながって浮く
	for side: int in [-1, 1]:
		var sh := chest + Vector3(side * 26, 0, 9)
		var hand: Vector3 = _pick(pose, {"wind": Vector3(cx + side * 27, cy - 10, 84), "hit": Vector3(cx + side * 14, cy + 33, 14), "follow": Vector3(cx + side * 16, cy + 31, 11), "cast": Vector3(cx + side * 31, cy + 14, 72), "hurt": Vector3(cx + side * 31, cy + 12, 12)},
			Vector3(cx + side * 32, cy + 6 + [0, 1.5, 0, -1.5][k] * side, 24 + [0, 1, 2, 1][k]))
		var el := (sh + hand) * 0.5 + Vector3(side * 3, -3, 0)
		g.limb(sh, el, 3.0, 3.0, brass)
		g.limb(el, hand, 3.0, 3.0, brass)
		g.box(sh + Vector3(0, 0, 1), Vector3(8.5, 9.5, 8.0), stone.lightened(0.04), Basis.IDENTITY, 3.5)
		g.box(sh + Vector3(side * 0.4, 0, -1.5), Vector3(8.8, 9.8, 1.2), brass, Basis.IDENTITY, 2.0)
		var ax := (hand - el).normalized()
		var bx := ax.cross(Vector3(0, 1, 0.02)).normalized()
		var bs := Basis(bx, ax.cross(bx).normalized(), ax)
		g.box(el.lerp(hand, 0.35), Vector3(6.5, 6.5, 7.5), stone, bs, 2.5)
		g.box(hand, Vector3(8.5, 8.5, 7.5), stone.lightened(0.04), bs, 3.0)
		g.box(hand - ax * 5.0, Vector3(8.8, 8.8, 1.1), brass, bs, 2.0)
	# 頭
	var hd := chest + Vector3(0, 3.0 + lean * 0.3, 28.0 - (4.0 if pose == "hurt" else 0.0))
	g.limb(chest + Vector3(0, 0, 12), hd, 6, 6, dark)
	g.box(hd, Vector3(12, 11, 9.5), stone.lightened(0.08), Basis.IDENTITY, 4.0)
	g.box(hd + Vector3(0, 0, 7.5), Vector3(13, 12, 2.0), brass, Basis.IDENTITY, 3.0)
	g.box(hd + Vector3(0, -1, 11.5), Vector3(8, 8, 3.5), stone, Basis.IDENTITY, 3.0)
	g.limb(hd + Vector3(0, 8, 9), hd + Vector3(0, 2, 20), 2.6, 0.8, brass)
	var z := roundi(hd.z)
	g.front_rect(roundi(cx - 9), roundi(cx + 9), z - 3, z + 2, _glow(Color("1e2030")), int(hd.y))
	var eye := Color("7af0ff") if pose != "hurt" else Color("4a7a90")
	for side: int in [-1, 1]:
		g.front_rect(roundi(cx + side * 5 - 2), roundi(cx + side * 5 + 2), z - 1 if pose != "hurt" else z - 2, z + 1 if pose != "hurt" else z - 2, _glow(eye), int(hd.y))
		g.front_rect(roundi(cx + side * 5), roundi(cx + side * 5), z, z, _glow(Color("ffffff")), int(hd.y))
	g.speckle(stone, stone.darkened(0.1), 7, 3)
	# 回る輪
	var tilt := Basis(Vector3(1, 0, 0), 0.16)
	for i in 72:
		var a := i * TAU / 72.0
		var at := Vector3(cx, cy + lean * 0.4, 31 - sink * 0.5) + tilt * Vector3(cos(a) * 26, sin(a) * 25, 0)
		var big := (i + k * 3) % 12 == 0
		g.ell(at, Vector3.ONE * (3.0 if big else 1.6), brass if not big else _glow(Color("6fe6ff")))
	return g

## ブライト：目を閉じた白い顔、長く流れる光の衣、6枚の布の翼、光の輪。背中に大きな目（弱点）が開いている。
static func _bright(pose: String) -> VoxelGrid:
	var g := VoxelGrid.new(Vector3i(104, 78, 112))
	var robe := Color("f0eaf8")
	var lilac := Color("b9a6e6")
	var k := maxi(_step(pose), 0)
	var wob := sin(k * PI / 2.0)
	var cx := 51.5
	var cy := 38.0
	var lean: float = _pick(pose, {"wind": -4.0, "hit": 6.0, "follow": 5.0, "cast": 0.0, "hurt": 6.0}, 0.0)
	var spread: float = _pick(pose, {"wind": 0.55, "hit": 1.1, "follow": 1.0, "cast": 1.25, "hurt": 0.3}, 0.8 + wob * 0.08)
	# 翼：布の羽を、上・中・下に
	for side: int in [-1, 1]:
		for w in 3:
			var root := Vector3(cx + side * 9, cy - 5 + lean * 0.6, 62 - w * 7)
			var ang := (0.95 - w * 0.62) * spread + (0.15 if pose == "cast" else 0.0)
			var length: float = [42.0, 38.0, 30.0][w]
			var dir := Vector3(side * cos(ang), -0.22, sin(ang))
			for q in 6:  # 羽の1本ずつ
				var t := 1.0 - q * 0.13
				var from := root + dir * length * 0.16 * (5 - q)
				var to := from + Vector3(side * cos(ang - 0.5 - q * 0.1), -0.25, sin(ang - 0.5 - q * 0.1)) * length * 0.42 * t
				g.limb(from, to, 2.4, 1.0, robe if q % 2 == 0 else lilac.lightened(0.35))
				g.limb(from.lerp(to, 0.7), to, 1.7, 0.8, lilac)
			g.limb(root, root + dir * length * 0.86, 2.6, 1.4, GOLD.lightened(0.35))
	# 衣：床まで流れるひだ
	for i in 16:
		var a := i * TAU / 16.0
		var w := sin(a * 4.0 + k * PI / 2.0)
		var from := Vector3(cx + cos(a) * 7, cy + lean * 0.6 + sin(a) * 6, 52)
		var to := Vector3(cx + cos(a) * (19 + w), cy + sin(a) * (17 + w) - 2, 4 + w * 1.4)
		g.limb(from, to, 3.4, 5.0, robe if i % 2 == 0 else robe.lerp(lilac, 0.35))
		g.ell(to + Vector3(0, 0, -1), Vector3(4.6, 4.6, 2.6), lilac)
	g.lathe(Vector2(cx, cy), [[4, 17], [52, 7]], lilac.darkened(0.2), 0.92)
	var chest := Vector3(cx, cy + lean * 0.8, 56)
	g.ell(chest, Vector3(11.5, 9, 13), robe)
	g.limb(chest + Vector3(0, 8, 3), Vector3(cx, cy + 17, 8), 2.4, 3.6, lilac)
	g.limb(chest + Vector3(0, 10, 3), Vector3(cx, cy + 20, 8), 1.0, 1.4, GOLD)
	g.lathe(Vector2(chest.x, chest.y), [[chest.z - 8, 10.4], [chest.z - 5.5, 10.8]], GOLD, 0.85)
	g.ell(chest + Vector3(0, 0, 8), Vector3(14.5, 10, 5.5), robe.lerp(lilac, 0.25))
	g.ell(chest + Vector3(0, 9.4, 5), Vector3(3.0, 2.4, 3.6), _glow(Color("ffe27a")))
	# 腕
	var hr: Vector3 = _pick(pose, {"wind": Vector3(12, 8, 6), "hit": Vector3(7, 21, 3), "follow": Vector3(9, 18, -2), "cast": Vector3(22, 6, 18), "hurt": Vector3(9, 12, 12)}, Vector3(14, 11, -4 + wob))
	for side: int in [-1, 1]:
		var sh := chest + Vector3(side * 10, 0, 7)
		var hand := chest + Vector3(side * hr.x, hr.y, hr.z)
		var el := (sh + hand) * 0.5 + Vector3(side * 3, -1, -3)
		g.limb(sh, el, 4.2, 4.6, robe)
		g.limb(el, hand.lerp(el, 0.18), 4.6, 6.2, robe)
		g.limb(hand.lerp(el, 0.18), hand.lerp(el, 0.12), 5.8, 5.6, GOLD)
		g.limb(hand.lerp(el, 0.15) + Vector3(0, 0, -3), hand.lerp(el, 0.3) + Vector3(0, -1, -11), 3.6, 1.4, robe.lerp(lilac, 0.4))
		g.ell(hand.lerp(el, 0.06), Vector3.ONE * 5.2, lilac.darkened(0.15))
		g.ell(hand + (hand - el).normalized() * 3.5, Vector3.ONE * 3.2, Color("fff6ee"))
		if pose in ["cast", "wind"]:
			g.ell(hand + Vector3(0, 2, 4), Vector3.ONE * 3.6, _glow(Color("ffe27a")))
			g.ell(hand + Vector3(0, 3, 5), Vector3.ONE * 2.0, _glow(Color("ffffff")))
	# 頭：長い髪と閉じた目
	var hd := chest + Vector3(0, 2.0 + lean * 0.3, 23.0 - (4.0 if pose == "hurt" else 0.0))
	var hair := Color("cdbdf0")
	g.limb(hd + Vector3(0, -6, 0), Vector3(cx, cy - 13, 40), 8.5, 5.0, hair)
	g.ell(hd + Vector3(0, -1.6, 0.8), Vector3(13, 12, 12), hair)
	g.ell(hd + Vector3(0, 1.6, -1.4), Vector3(10.6, 10.6, 10.0), Color("fff6f0"))
	for side: int in [-1, 1]:
		g.limb(hd + Vector3(side * 9.5, 5, 5), hd + Vector3(side * 11.5, 6, -14), 3.2, 1.6, hair)
	g.ell(hd + Vector3(0, 3.0, 6.0), Vector3(11.0, 9.5, 5.4), hair)
	var z := roundi(hd.z)
	var lim := int(hd.y)
	for side: int in [-1, 1]:
		for q in 6:  # 閉じた目の、下に丸い線
			var x := roundi(cx + side * (2.4 + q))
			var dz := 0 if q in [0, 5] else -1
			g.front_rect(x, x, z - 2 + dz, z - 2 + dz, _glow(Color("5a4a96")), lim)
		g.front_rect(roundi(cx + side * 8), roundi(cx + side * 8) + (1 if side > 0 else 0), z - 6, z - 5, _glow(Color("f4bfcf")), lim)
	g.front_rect(roundi(cx - 1), roundi(cx + 1), z - 7, z - 7, Color("c27a94"), lim)
	g.front_rect(roundi(cx - 0.6), roundi(cx + 0.6), z + 3, z + 7, _glow(Color("ffe27a")), lim)  # 額の印
	# 光の輪（頭の後ろに立つ）
	for i in 60:
		var a := i * TAU / 60.0
		var at := hd + Vector3(cos(a) * 15.5, -9.0, 3.0 + sin(a) * 15.5)
		g.ell(at, Vector3.ONE * 1.4, _glow(Color("ffe06a")))
		if i % 6 == 0 and sin(a) > -0.7:
			g.limb(at, at + Vector3(cos(a), 0, sin(a)) * (7.0 if i % 12 == 0 else 4.5), 1.4, 0.5, _glow(Color("fff2b0")))
	# 背中の目（弱点）
	var e := Vector3(cx, chest.y - 11.0, 52)
	g.limb(Vector3(cx, chest.y, 52), e, 9.0, 9.0, GOLD)
	g.ell(e, Vector3(12.0, 5.5, 9.0), GOLD)
	g.ell(e + Vector3(0, -3.6, 0), Vector3(9.6, 4.8, 7.0), _glow(Color("fff8e0")))
	g.ell(e + Vector3(0, -6.0, 0), Vector3(5.0, 3.6, 5.4), _glow(Color("ffb82e")))
	g.ell(e + Vector3(0, -8.2, 0), Vector3(2.0, 2.6, 4.4), _glow(Color("2a2060")))
	return g
