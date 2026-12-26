class_name StoryProps
extends RefCounted
## ストーリーの場面だけに出る小さな物の模型（2026-12-26）【提案】。前は +y、上は +z。一度作った形は使い回す。
## irongate 坑道の鉄の門・irongate_hands うちがわ（北）に手のあとが残る門・coil 大蛇の胴・snake_head 大蛇の頭（_shut は目をとじている）・snake_tail しっぽ・wrap 着がえのつつみ・crown 小さな王冠・flowers 花たば・
## helmet 闇の王のかぶと・helmet_back うらに対のお守りが見えるかぶと・charm／charm_b 対のお守りの はんぶん（主人公の・ガルドの）・charm_whole 一つに合わさったお守り・bed 寝台・lamp／lamp_off 窓の灯り・bundle 黒い外とうでくるんだ子・cloth 外とうの切れはし・cloak たたんだ黒い外とう・
## door 玉座の間の戸・monument 七人の碑・frame／frame_dark 光の枠

const NAMES := ["irongate", "irongate_hands", "coil", "snake_head", "snake_head_shut", "snake_tail", "wrap", "crown", "flowers", "helmet", "helmet_back", "charm", "charm_b", "charm_whole", "bed", "lamp", "lamp_off", "bundle", "bundle2", "bundle3", "cloth", "door", "monument", "frame", "frame_dark", "backgate", "backgate_open", "firewood", "cloak"]
## 向きで回す物（ほかは、いつも北から南を向いたまま）
const TURNING := ["coil", "snake_head", "snake_head_shut", "snake_tail", "bundle", "bundle2", "bundle3", "helmet", "helmet_back"]
## 足元に影を落とさない物
const NO_SHADOW := ["backgate", "backgate_open", "irongate", "irongate_hands", "door", "bed", "monument", "frame", "frame_dark", "flowers"]

const IRON := Color("565c68")
const STONE := Color("8d8a92")
const GOLD := Color("f2c14e")
const DARK := Color("3b3450")
const VIOLET := Color("8a6ac0")

static var _cache := {}

static func has(name_: String) -> bool:
	return name_ in NAMES

static func model(name_: String) -> VoxelModel:
	if not _cache.has(name_):
		match name_:
			"bed":
				_cache[name_] = Props.home_bed()
			"lamp":
				_cache[name_] = Props.home_lamp()
			_:
				_cache[name_] = _build(name_).model()
	return _cache[name_]

static func _build(name_: String) -> VoxelGrid:
	match name_:
		"irongate", "irongate_hands":
			return _gate(name_ == "irongate_hands")
		"coil":
			return _coil()
		"snake_head", "snake_head_shut":
			return _snake_head(name_ == "snake_head_shut")
		"snake_tail":
			return _snake_tail()
		"wrap":
			return _wrap()
		"crown":
			return _crown()
		"flowers":
			return _flowers()
		"helmet", "helmet_back":
			return _helmet(name_ == "helmet_back")
		"charm", "charm_b", "charm_whole":
			return _charm(name_)
		"lamp_off":
			return _lamp_off()
		"cloak":
			return _cloak()
		"bundle":
			return _bundle()
		"bundle2":
			return _bundle(Color("7a4a2a"))
		"bundle3":  # 昔の村の男の、赤い外とうをかけてもらった子
			return _bundle(Color("5a4632"), Color("8e3f30"), Color("b0503a"))
		"cloth":
			var g := VoxelGrid.new(Vector3i(16, 16, 8))
			g.box(Vector3(7.5, 7.5, 1.2), Vector3(5.0, 3.6, 0.8), Color("2c2438"), Basis(Vector3(0, 0, 1), 0.5), 0.8)
			g.box(Vector3(9.0, 6.0, 1.6), Vector3(3.4, 2.6, 0.7), Color("3a304a"), Basis(Vector3(0, 0, 1), -0.3), 0.8)
			return g
		"door":
			return _door()
		"firewood":
			return _firewood()
		"monument":
			return _monument()
		"backgate", "backgate_open":
			return _backgate(name_ == "backgate_open")
	return _frame(name_ == "frame")

## 坑道の門：マス2つぶんの、鉄の板の門。うちがわ（北の面）に手のあと。
static func _gate(hands: bool) -> VoxelGrid:
	var g := VoxelGrid.new(Vector3i(68, 24, 56))
	for side: int in [-1, 1]:
		var cx := 33.5 + side * 15.0
		g.box(Vector3(cx, 11.5, 24), Vector3(14.6, 2.4, 24), IRON, Basis.IDENTITY, 0.8)
		for z in [6.0, 24.0, 42.0]:
			g.box(Vector3(cx, 11.5, z), Vector3(14.8, 3.4, 2.2), IRON.darkened(0.25), Basis.IDENTITY, 0.6)
		for i in 4:
			for z in [6.0, 24.0, 42.0]:
				for y: float in [8.0, 15.0]:
					g.ell(Vector3(cx - 11.0 + i * 7.3, y, z), Vector3(1.1, 1.0, 1.1), IRON.lightened(0.25))
		g.box(Vector3(33.5 + side * 31.5, 11.5, 26), Vector3(2.4, 5.0, 26), Color("5a4a44"), Basis.IDENTITY, 0.8)
	g.box(Vector3(33.5, 11.5, 52), Vector3(33.5, 5.0, 2.6), Color("5a4a44"), Basis.IDENTITY, 0.8)
	g.box(Vector3(33.5, 16.5, 26), Vector3(17.0, 1.6, 2.4), Color("7a5236"), Basis.IDENTITY, 0.6)  # 外（南）のかんぬき
	g.speckle(IRON, Color("7a4a34"), 6, 2, 5)
	if hands:
		for h: Array in [[10, 20, 0.2], [20, 27, -0.3], [28, 16, 0.1], [39, 25, 0.3], [47, 18, -0.2], [55, 28, 0.15], [25, 34, 0.4]]:
			_hand(g, float(h[0]), 10.0, float(h[1]), float(h[2]))
	return g

## 手のあと（北の面。明るい灰色）
static func _hand(g: VoxelGrid, x: float, y: float, z: float, lean: float) -> void:
	var c := VoxelGrid.glow(Color("e8d8c4"))
	g.paint(Vector3(x, y, z), Vector3(2.5, 2.4, 2.6), c)
	for i in 4:
		var dx := -2.1 + i * 1.4 + lean * 2.0
		for q in 4:
			g.paint(Vector3(x + dx + lean * q, y, z + 2.4 + q), Vector3(0.8, 2.4, 0.9), c)
	g.paint(Vector3(x + 3.0, y, z + 0.6), Vector3(1.3, 2.4, 0.9), c)

## 大蛇の胴：前へ長い、太い筒。背にひし形の模様。
static func _coil() -> VoxelGrid:
	var g := VoxelGrid.new(Vector3i(40, 76, 36))
	var skin := Color("4f9440")
	g.limb(Vector3(19.5, 8, 14), Vector3(19.5, 67, 14), 14.0, 14.0, skin)
	for i in 4:
		var y := 12.0 + i * 17.0
		g.paint(Vector3(19.5, y, 28), Vector3(9.0, 7.6, 5.0), Color("2f5c34"))
		g.paint(Vector3(19.5, y, 29), Vector3(4.4, 4.0, 4.0), Color("d9b84a"))
	g.speckle(skin, skin.darkened(0.12), 5, 2)
	return g

## 大蛇の頭（2026-12-26 夜）：胴（_coil）と同じ太さ・同じ色で つながる。前は、ぬしの模型を置いていたので、輪とは べつの小さな蛇に見えた。
static func _snake_head(shut: bool) -> VoxelGrid:
	var g := VoxelGrid.new(Vector3i(48, 104, 44))
	var skin := Color("4f9440")
	var dark := Color("2f5c34")
	var c := 23.5
	g.limb(Vector3(c, 8, 14), Vector3(c, 46, 15), 14.0, 12.5, skin)
	g.ell(Vector3(c, 62, 17), Vector3(18.0, 19.0, 13.0), skin)
	g.limb(Vector3(c, 66, 16), Vector3(c, 88, 12), 13.0, 8.0, skin)
	g.paint(Vector3(c, 80, 5), Vector3(14, 18, 5), Color("dbe0a0"))
	g.paint(Vector3(c, 16, 28), Vector3(9.0, 7.6, 5.0), dark)
	g.paint(Vector3(c, 16, 29), Vector3(4.4, 4.0, 4.0), Color("d9b84a"))
	g.paint(Vector3(c, 38, 28), Vector3(8.0, 7.0, 5.0), dark)
	g.paint(Vector3(c, 38, 29), Vector3(4.0, 3.6, 4.0), Color("d9b84a"))
	g.paint(Vector3(c, 58, 30), Vector3(7.0, 14.0, 6.0), dark)
	g.speckle(skin, skin.darkened(0.12), 5, 2)
	for side: int in [-1, 1]:
		var e := Vector3(c + side * 12.0, 70, 23)
		if shut:
			g.limb(e + Vector3(0, -5, 0), e + Vector3(0, 5, -1), 2.2, 1.6, dark)
		else:
			g.ell(e, Vector3(4.2, 5.2, 4.2), VoxelGrid.glow(Color("ffdf3a")))
			g.ell(e + Vector3(side * 1.8, 1.4, 1.2), Vector3(1.6, 4.2, 3.6), VoxelGrid.glow(Color("2a1408")))
			g.limb(e + Vector3(-side * 2.4, -5.0, 4.6), e + Vector3(side * 1.6, 5.4, 3.8), 2.2, 1.4, dark)
		g.dot(Vector3(c + side * 3, 95, 15), dark)
	if not shut:
		g.limb(Vector3(c, 94, 9), Vector3(c, 99, 8), 1.1, 0.9, VoxelGrid.glow(Color("ea4a5e")))
	return g

## 大蛇のしっぽ：胴と同じ太さから、だんだん細くなる。
static func _snake_tail() -> VoxelGrid:
	var g := VoxelGrid.new(Vector3i(40, 100, 36))
	var skin := Color("4f9440")
	g.limb(Vector3(19.5, 8, 14), Vector3(19.5, 88, 4), 14.0, 2.6, skin)
	for i in 3:
		var y := 14.0 + i * 19.0
		var r := 1.0 - i * 0.24
		g.paint(Vector3(19.5, y, 27.5 - i * 5.0), Vector3(9.0, 7.6, 5.0) * r, Color("2f5c34"))
		g.paint(Vector3(19.5, y, 28.5 - i * 5.0), Vector3(4.4, 4.0, 4.0) * r, Color("d9b84a"))
	g.speckle(skin, skin.darkened(0.12), 5, 2)
	g.limb(Vector3(19.5, 86, 4), Vector3(19.5, 93, 4), 2.4, 0.8, Color("d9b84a"))
	return g

## 着がえのつつみ：布でくるんで、上でむすんである。つくろった跡がある。
static func _wrap() -> VoxelGrid:
	var g := VoxelGrid.new(Vector3i(22, 22, 20))
	var cloth := Color("6a9a58")
	g.ell(Vector3(10.5, 10.5, 5.6), Vector3(7.6, 6.6, 5.4), cloth)
	g.paint(Vector3(14.5, 15.0, 6.0), Vector3(2.6, 3.0, 2.4), Color("e0c880"))
	g.paint(Vector3(6.0, 14.6, 4.0), Vector3(2.0, 3.0, 2.0), Color("b07a5a"))
	g.ell(Vector3(10.5, 10.5, 11.2), Vector3(2.2, 2.0, 1.8), cloth.lightened(0.16))
	for side: int in [-1, 1]:
		g.limb(Vector3(10.5, 10.5, 11.6), Vector3(10.5 + side * 5.6, 10.5, 14.6), 1.5, 0.9, cloth.lightened(0.16))
	return g

static func _crown() -> VoxelGrid:
	var g := VoxelGrid.new(Vector3i(20, 20, 14))
	for i in 40:
		var a := i * TAU / 40.0
		g.ell(Vector3(9.5 + cos(a) * 5.6, 9.5 + sin(a) * 5.6, 3.0), Vector3(1.2, 1.2, 2.4), GOLD)
	for i in 6:
		var a := i * TAU / 6.0 + 0.5
		var p := Vector3(9.5 + cos(a) * 5.8, 9.5 + sin(a) * 5.8, 5.0)
		g.limb(p, p + Vector3(cos(a), sin(a), 5.0), 1.5, 0.6, GOLD)
		g.ell(p + Vector3(cos(a), sin(a), 5.4), Vector3.ONE * 0.9, VoxelGrid.glow(Color("e8485a")))
	return g

## わった薪の山（2026-12-26 夜。父ダンが、毎朝 どの家の前にも積んだ）。
static func _firewood() -> VoxelGrid:
	var g := VoxelGrid.new(Vector3i(26, 20, 18))
	for row in 3:
		for i in 4 - row:
			var c := Vector3(5.5 + i * 5.0 + row * 2.5, 9.5, 2.6 + row * 4.4)
			var bark := Color("7a5232").darkened(0.08 * ((i + row) % 3))
			g.limb(c - Vector3(0, 6.5, 0), c + Vector3(0, 6.5, 0), 2.4, 2.4, bark)
			for side in [-7.6, 7.6]:  # わった木の、明るい切り口
				g.paint(c + Vector3(0, side, 0), Vector3(2.0, 1.6, 2.0), Color("e8c48c"))
	return g

static func _flowers() -> VoxelGrid:
	var g := VoxelGrid.new(Vector3i(20, 20, 14))
	var cols := [Color("f8f4f0"), Color("f08aa0"), Color("f8d850"), Color("f8f4f0"), Color("b8a0f0")]
	for i in 7:
		var a := i * 2.4
		var r := 1.6 + (i % 3) * 1.5
		var top := Vector3(9.5 + cos(a) * r, 10.5 + sin(a) * r, 6.5 + (i % 2) * 1.8)
		g.limb(Vector3(9.5, 6.5, 0.8), top, 0.6, 0.6, Color("4c8a44"))
		g.ell(top, Vector3(1.9, 1.9, 1.5), cols[i % cols.size()])
		g.ell(top + Vector3(0, 0, 1.2), Vector3(0.7, 0.7, 0.7), VoxelGrid.glow(Color("f0b030")))
	g.ell(Vector3(9.5, 6.8, 1.6), Vector3(2.4, 1.6, 1.6), Color("e8dcc0"))
	return g

## 闇の王のかぶと：とがった冠と長い角。うら（-y）に、対のお守りの片方がむすんである。
static func _helmet(back: bool) -> VoxelGrid:
	var g := VoxelGrid.new(Vector3i(36, 32, 32))
	var c := Vector3(17.5, 15.5, 9.5)
	g.ell(c, Vector3(8.6, 9.0, 9.4), DARK)
	g.box(c + Vector3(0, 8.0, -1.0), Vector3(5.6, 1.6, 1.3), VoxelGrid.glow(Color("1a1024")))  # 目のすきま（光は もうない）
	g.box(c + Vector3(0, 8.6, -5.0), Vector3(1.0, 1.4, 3.6), VIOLET, Basis.IDENTITY, 0.5)
	for i in 30:
		var a := i * TAU / 30.0
		g.ell(c + Vector3(cos(a) * 8.6, sin(a) * 9.0, 2.6), Vector3(1.0, 1.0, 1.1), VIOLET)
	for i in 5:
		var a := PI * 0.5 + (i - 2) * 0.62
		var p := c + Vector3(cos(a) * 8.2, sin(a) * 8.4, 3.0)
		g.limb(p, p + Vector3(cos(a) * 1.2, sin(a) * 1.2, 7.0 - absf(i - 2.0) * 1.2), 1.4, 0.5, VIOLET)
	for side: int in [-1, 1]:
		g.limb(c + Vector3(side * 7.6, -1.0, 4.0), c + Vector3(side * 13.0, -3.0, 8.0), 2.0, 1.5, Color("d8ccb4"))
		g.limb(c + Vector3(side * 13.0, -3.0, 8.0), c + Vector3(side * 14.4, -2.0, 15.0), 1.5, 0.5, Color("d8ccb4"))
	if back:
		_charm_at(g, c + Vector3(0, -9.6, -0.6))
	return g

## 対のお守り：木の札を2つに割った片方に、灯りの印。赤いひも。
static func _charm_at(g: VoxelGrid, at: Vector3) -> void:
	g.limb(at + Vector3(-2.4, 0, 6.0), at + Vector3(0, -0.4, 3.0), 0.7, 0.7, Color("d84a4a"))
	g.limb(at + Vector3(2.4, 0, 6.0), at + Vector3(0, -0.4, 3.0), 0.7, 0.7, Color("d84a4a"))
	g.box(at + Vector3(0, -0.6, 0), Vector3(2.6, 0.9, 3.0), Color("e8c48c"), Basis.IDENTITY, 0.6)
	g.paint(at + Vector3(0, -1.4, -0.2), Vector3(1.4, 1.0, 1.6), VoxelGrid.glow(Color("ffb030")))
	g.limb(at + Vector3(0, -0.6, -3.0), at + Vector3(0, -0.6, -5.6), 0.8, 0.5, Color("d84a4a"))

## 一つの木の札を、灯りの印のまん中で割ったもの。はんぶんどうしを合わせると、印がそろう。
static func _charm(name_: String) -> VoxelGrid:
	var g := VoxelGrid.new(Vector3i(22, 12, 24))
	var at := Vector3(10.5, 6.0, 9.0)
	for side: int in ([-1, 1] if name_ == "charm_whole" else ([-1] if name_ == "charm" else [1])):
		g.limb(at + Vector3(side * 2.4, 0, 9.0), at + Vector3(side * 0.6, -0.4, 5.0), 0.8, 0.8, Color("d84a4a"))
		g.box(at + Vector3(side * 2.6, -0.4, 0.4), Vector3(2.5, 1.0, 4.4), Color("e8c48c"), Basis.IDENTITY, 0.5)
		g.box(at + Vector3(side * 0.9, -0.4, 2.6), Vector3(0.9, 1.0, 1.4), Color("e8c48c"))
		g.box(at + Vector3(side * 0.9, -0.4, -2.2), Vector3(0.9, 1.0, 1.4), Color("e8c48c"))
		g.paint(at + Vector3(side * 1.4, -1.6, -0.4), Vector3(1.8, 1.2, 2.6), VoxelGrid.glow(Color("ffb030")))
		g.paint(at + Vector3(side * 1.4, 0.8, -0.4), Vector3(1.8, 1.2, 2.6), VoxelGrid.glow(Color("ffb030")))
		g.limb(at + Vector3(side * 0.6, -0.4, -3.6), at + Vector3(side * 0.8, -0.4, -7.0), 0.8, 0.5, Color("d84a4a"))
	return g

static func _lamp_off() -> VoxelGrid:
	var g := VoxelGrid.new(Vector3i(18, 18, 26))
	g.box(Vector3(8.5, 8.5, 5.5), Vector3(5.8, 5.8, 5.6), Color("9a6a40"), Basis.IDENTITY, 0.6)
	g.box(Vector3(8.5, 8.5, 11.5), Vector3(6.0, 6.0, 0.8), Color("6a4428"), Basis.IDENTITY, 0.4)
	g.box(Vector3(8.5, 8.5, 13.4), Vector3(3.0, 3.0, 0.9), Color("8d8a92"), Basis.IDENTITY, 0.4)
	g.limb(Vector3(8.5, 8.5, 14.5), Vector3(8.5, 8.5, 19.0), 1.8, 1.6, Color("e8e0cc"))
	g.limb(Vector3(8.5, 8.5, 19.5), Vector3(8.8, 8.5, 21.0), 0.6, 0.5, Color("2a2024"))
	return g

## ミナが十年しまっていた、たたんだ黒い外とう（2026-12-27）。
static func _cloak() -> VoxelGrid:
	var g := VoxelGrid.new(Vector3i(24, 14, 18))
	# 二つ折りにして、うでに かけた布。すそは ふぞろいで、ひだが たれる
	for x in range(2, 22):
		var fold := sin(x * 1.15) * 1.1
		var hem := 2.0 + absf(sin(x * 0.7 + 0.6)) * 3.0
		var c := Color("2c2438") if fold > 0.0 else Color("3c3250")
		g.box(Vector3(x, 9.0 + fold, (hem + 13.0) * 0.5), Vector3(0.6, 1.0, (13.0 - hem) * 0.5), c)
		g.box(Vector3(x, 5.0 + fold * 0.6, (hem + 15.0) * 0.5), Vector3(0.6, 0.9, (11.0 - hem) * 0.5), Color("5a4480") if x % 6 < 2 else Color("4a3a6a"))
	g.limb(Vector3(2.5, 7.0, 13.4), Vector3(20.5, 7.0, 13.8), 2.4, 2.4, Color("382e48"))
	return g

## 黒い外とうでくるまれた子（顔と髪だけが見える。金の髪は主人公、茶色の髪はミナ）。
static func _bundle(hair := Color("ecc054"), cloak := Color("2c2438"), fold := Color("382e48")) -> VoxelGrid:
	var g := VoxelGrid.new(Vector3i(28, 40, 22))
	g.limb(Vector3(13.5, 8, 5), Vector3(13.5, 25, 6.5), 5.0, 6.6, cloak)
	g.limb(Vector3(9.0, 12, 5), Vector3(18.0, 22, 6), 4.6, 5.4, fold)
	g.ell(Vector3(13.5, 30, 7.5), Vector3(6.6, 6.2, 6.4), hair)
	g.ell(Vector3(13.5, 30.6, 10.0), Vector3(4.6, 4.6, 4.6), ActorModels.SKIN)
	g.ell(Vector3(13.5, 34.0, 9.6), Vector3(5.6, 2.8, 4.4), hair)
	for side: int in [-1, 1]:
		g.paint(Vector3(13.5 + side * 2.2, 30.0, 14.4), Vector3(1.4, 0.7, 1.4), VoxelGrid.glow(Color("4a3040")))
	g.ell(Vector3(13.5, 25.5, 7.0), Vector3(8.0, 3.0, 5.4), cloak)
	return g

static func _door() -> VoxelGrid:
	var g := VoxelGrid.new(Vector3i(68, 20, 60))
	for side: int in [-1, 1]:
		var cx := 33.5 + side * 13.6
		g.box(Vector3(cx, 9.5, 26), Vector3(13.2, 2.2, 26), Color("7a4c30"), Basis.IDENTITY, 0.8)
		for i in 4:
			g.box(Vector3(cx - 9.6 + i * 6.4, 9.5, 26), Vector3(0.5, 2.7, 26), Color("5a3422"))
		for z in [8.0, 44.0]:
			g.box(Vector3(cx, 9.5, z), Vector3(13.4, 3.0, 1.8), Color("c9a85a"), Basis.IDENTITY, 0.5)
		g.ell(Vector3(33.5 + side * 3.6, 13.0, 25), Vector3(1.6, 1.6, 2.2), Color("f2c14e"))
		g.box(Vector3(33.5 + side * 30.0, 9.5, 29), Vector3(3.4, 5.4, 29), STONE, Basis.IDENTITY, 0.8)
	g.box(Vector3(33.5, 9.5, 56), Vector3(33.0, 5.4, 3.0), STONE, Basis.IDENTITY, 0.8)
	return g

## 村の裏口：子どもの手で作ったような、板の戸。つたにかくれている。
static func _backgate(open: bool) -> VoxelGrid:
	var g := VoxelGrid.new(Vector3i(48, 28, 46))
	var wood := Color("8a5a36")
	for side: int in [-1, 1]:
		g.box(Vector3(23.5 + side * 14.0, 13.5, 19), Vector3(2.4, 2.4, 19), wood.darkened(0.25), Basis.IDENTITY, 0.8)
		for i in 2:  # となりの柵
			g.box(Vector3(23.5 + side * (18.4 + i * 3.6), 13.5, 13.0 - i * 1.5), Vector3(1.5, 1.4, 13.0 - i * 1.5), wood.darkened(0.12), Basis.IDENTITY, 0.6)
		g.ell(Vector3(23.5 + side * 14.5, 13.5, 38), Vector3(5.0, 4.4, 4.2), Color("4f8a3c"))
		g.ell(Vector3(23.5 + side * 16.0, 15.5, 26), Vector3(3.0, 2.6, 5.0), Color("5f9a44"))
	g.box(Vector3(23.5, 13.5, 38), Vector3(16.0, 2.8, 2.0), wood.darkened(0.25), Basis.IDENTITY, 0.8)
	g.ell(Vector3(20.0, 13.5, 40.5), Vector3(8.0, 3.6, 3.0), Color("5f9a44"))
	var turn := Basis(Vector3(0, 0, 1), -1.25) if open else Basis.IDENTITY
	var hinge := Vector3(12.0, 13.5, 0)
	for i in 4:
		g.box(hinge + turn * Vector3(3.0 + i * 5.8, 0, 17.5), Vector3(2.7, 1.2, 17.0), wood.lightened(0.06 * (i % 2)), turn, 0.7)
	for z in [8.0, 27.0]:
		g.box(hinge + turn * Vector3(11.6, 0, z), Vector3(11.0, 1.9, 1.5), wood.darkened(0.2), turn, 0.6)
	g.ell(hinge + turn * Vector3(20.0, 2.2, 17.0), Vector3(1.4, 1.4, 1.8), GOLD)
	return g

## 七人の碑：広い石の板に、七つの印。
static func _monument() -> VoxelGrid:
	var g := VoxelGrid.new(Vector3i(44, 20, 40))
	g.box(Vector3(21.5, 9.5, 2.5), Vector3(20, 8.5, 2.6), STONE.darkened(0.2), Basis.IDENTITY, 1.0)
	g.box(Vector3(21.5, 9.5, 20), Vector3(17, 4.0, 16), STONE, Basis.IDENTITY, 2.0)
	for i in 7:
		g.paint(Vector3(9.0 + i * 4.2, 13.6, 24.0), Vector3(1.1, 1.2, 6.0), VoxelGrid.glow(Color("5a5664")))
	g.speckle(STONE, STONE.darkened(0.1), 7, 2, 3)
	return g

## 光の枠：集めた記憶のかけらの数だけ光る。
static func _frame(lit: bool) -> VoxelGrid:
	var g := VoxelGrid.new(Vector3i(16, 16, 22))
	var c := VoxelGrid.glow(Color("ffe08a")) if lit else VoxelGrid.glow(Color("4a4460"))
	for i in 4:
		var x := 2.5 if i % 2 == 0 else 12.5
		if i < 2:
			g.box(Vector3(x, 7.5, 9.5), Vector3(0.8, 0.8, 8.0), c)
		else:
			g.box(Vector3(7.5, 7.5, 1.6 if i == 2 else 17.4), Vector3(5.8, 0.8, 0.8), c)
	if lit:
		g.ell(Vector3(7.5, 7.5, 9.5), Vector3(3.0, 1.4, 4.4), VoxelGrid.glow(Color("fff4c0")))
	return g
