class_name TaleProps
extends RefCounted
## 四つの地方とガルドの話だけに出る物の模型（2026-12-28 作り直し）【提案】。StoryProps から使う。前は +y、上は +z。
## 山岳：chain くさり（前へ長い1マスぶん。向きで回す）・cuff 外れた手かせ・rag 手首に巻いた布・fence_broken こわれた柵・rubble つぶれた小屋
## 草原：egg 卵・broom ほうき　溶岩：bell 鐘つき台・bell_tilted 傾いた鐘つき台・rope とけかけた鐘のひも・cord つなひきの つな（1マスぶん）　廃城：sack 麦の袋・bars 鉄の格子（1マスぶん）・sword_down 床に置いた騎士の大剣　ガルド：sword_stand 地面に突き立てた王の剣

const NAMES := ["chain", "cuff", "rag", "fence_broken", "rubble", "egg", "broom", "bell", "bell_tilted", "rope", "cord", "sack", "bars", "sword_down", "sword_stand"]
const TURNING := ["chain", "broom", "cord", "sword_down"]
const NO_SHADOW := ["chain", "cord", "fence_broken", "rubble", "bell", "bell_tilted", "bars"]

const IRON := Color("7c8494")
const WOOD := Color("8a5a36")
const BRASS := Color("d8a03c")
const CLOTH := Color("ece2cc")

static func build(name_: String) -> VoxelGrid:
	match name_:
		"chain": return _chain()
		"cuff": return _cuff()
		"rag": return _rag()
		"fence_broken": return _fence()
		"rubble": return _rubble()
		"egg": return _egg()
		"broom": return _broom()
		"bell": return _bell(false)
		"bell_tilted": return _bell(true)
		"rope": return _rope()
		"cord": return _cord()
		"sack": return _sack()
		"sword_down": return _sword(false)
		"sword_stand": return _sword(true)
	return _bars()

## くさりの輪ひとつ（だ円の輪。flat は ねかせた輪、でなければ立てた輪）。y の向きに長い。
static func link(g: VoxelGrid, c: Vector3, flat: bool, r := 1.0) -> void:
	for i in 16:
		var a := i * TAU / 16.0
		var side := cos(a) * 2.9 * r
		var at := Vector3(side, sin(a) * 4.4 * r, 0) if flat else Vector3(0, sin(a) * 4.4 * r, side)
		g.ell(c + at, Vector3.ONE * 1.15 * r, IRON)

## たてに下がる くさり（巨人の手首から）。
static func hang(g: VoxelGrid, top: Vector3, count: int, r := 1.0, col := IRON) -> void:
	for i in count:
		for k in 12:
			var a := k * TAU / 12.0
			var side := cos(a) * 2.6 * r
			var off := Vector3(side, 0, sin(a) * 3.6 * r) if i % 2 == 0 else Vector3(0, side, sin(a) * 3.6 * r)
			g.ell(top + Vector3(0, 0, -5.4 * r * i - 3.0) + off, Vector3.ONE * 1.1 * r, col)

static func _chain() -> VoxelGrid:
	var g := VoxelGrid.new(Vector3i(14, 38, 12))
	for i in 5:
		link(g, Vector3(6.5, 4.5 + i * 7.2, 5.0), i % 2 == 0)
	return g

## 外れた手かせ：ひらいた輪と、ちぎれた くさり。
static func _cuff() -> VoxelGrid:
	var g := VoxelGrid.new(Vector3i(40, 34, 12))
	for i in 26:
		var a := 0.5 + i * (TAU - 1.0) / 25.0
		g.ell(Vector3(14.0 + cos(a) * 10.0, 16.5 + sin(a) * 10.0, 2.8), Vector3(1.9, 1.9, 2.8), IRON.darkened(0.18))
	for i in 3:
		link(g, Vector3(29.0 + i * 2.6, 9.0 + i * 6.4, 1.8 + (i % 2)), i % 2 == 0)
	return g

## 手首に巻いた布：はしの ほつれた、細長い布。何度も あらった、うすい染み。
static func _rag() -> VoxelGrid:
	var g := VoxelGrid.new(Vector3i(24, 20, 12))
	for i in 18:
		var x := 3.0 + i
		var y := 9.5 + sin(i * 0.55) * 2.6
		g.box(Vector3(x, y, 2.0 + absf(sin(i * 0.8)) * 1.6), Vector3(0.7, 3.2, 1.3), CLOTH.darkened(0.06 * (i % 3)), Basis.IDENTITY, 0.4)
	g.ell(Vector3(12.0, 9.5, 4.6), Vector3(3.4, 3.0, 2.2), CLOTH)  # むすび目
	for side: int in [-1, 1]:
		g.limb(Vector3(12.0, 9.5, 5.0), Vector3(12.0 + side * 5.0, 9.5 + side * 2.0, 7.4), 1.3, 0.8, CLOTH.lightened(0.05))
	g.paint(Vector3(17.0, 9.0, 3.4), Vector3(2.0, 2.4, 2.0), Color("c8886c"))
	return g

static func _fence() -> VoxelGrid:
	var g := VoxelGrid.new(Vector3i(60, 26, 28))
	for i in 5:
		var x := 6.0 + i * 11.6
		var tilt := [0.05, -0.5, 1.15, -0.2, 0.75][i] as float
		var tall := [11.0, 9.0, 10.0, 6.0, 9.0][i] as float
		var up := Vector3(sin(tilt), 0.12 * (i % 3 - 1), cos(tilt))
		g.limb(Vector3(x, 12.5, 0.5), Vector3(x, 12.5, 0.5) + up * tall * 2.0, 1.9, 1.6, WOOD.darkened(0.06 * (i % 2)))
	g.limb(Vector3(4.0, 13.5, 11.0), Vector3(20.0, 13.5, 7.0), 1.3, 1.3, WOOD.lightened(0.08))
	g.limb(Vector3(25.0, 16.0, 1.6), Vector3(44.0, 9.0, 1.8), 1.4, 1.4, WOOD.lightened(0.08))
	g.limb(Vector3(40.0, 13.5, 9.0), Vector3(56.0, 13.5, 13.0), 1.3, 1.3, WOOD.lightened(0.04))
	return g

## つぶれた小屋：おれた柱と、落ちた屋根の板。
static func _rubble() -> VoxelGrid:
	var g := VoxelGrid.new(Vector3i(84, 60, 44))
	var roof := Color("8e4a3a")
	for i in 7:
		var c := Vector3(16.0 + (i * 23) % 54, 14.0 + (i * 17) % 32, 5.0 + (i * 5) % 7)
		g.box(c, Vector3(11.0, 5.0, 1.4), roof.darkened(0.05 * (i % 3)), Basis(Vector3(0.3, 0.8, 0.2).normalized(), 0.35 * (i % 3 - 1)) * Basis(Vector3(0, 0, 1), i * 0.7), 0.5)
	for i in 5:
		var a := i * 1.3
		var at := Vector3(41.5 + cos(a) * 22.0, 29.5 + sin(a) * 14.0, 1.0)
		g.limb(at, at + Vector3(sin(a * 2.0) * 9.0, cos(a) * 5.0, 15.0 + (i * 7) % 14), 2.4, 1.9, WOOD.darkened(0.08 * (i % 2)))
	for i in 9:
		g.rock(Vector3(10.0 + (i * 29) % 64, 8.0 + (i * 13) % 44, 2.6), Vector3(4.4, 4.0, 3.4), Color("9a948c"), i)
	return g

static func _egg() -> VoxelGrid:
	var g := VoxelGrid.new(Vector3i(14, 14, 14))
	g.ell(Vector3(6.5, 6.5, 5.4), Vector3(4.2, 4.2, 5.2), Color("fbf4e4"))
	g.speckle(Color("fbf4e4"), Color("e0c8a4"), 9, 1)
	return g

static func _broom() -> VoxelGrid:
	var g := VoxelGrid.new(Vector3i(16, 16, 40))
	g.limb(Vector3(7.5, 7.5, 10.0), Vector3(7.5, 7.5, 37.0), 1.0, 1.0, Color("a87a4a"))
	g.limb(Vector3(7.5, 7.5, 12.0), Vector3(7.5, 7.5, 1.0), 1.8, 4.6, Color("d8b468"))
	g.box(Vector3(7.5, 7.5, 11.0), Vector3(2.4, 2.4, 0.9), Color("b84c40"), Basis.IDENTITY, 0.5)
	return g

## 鐘つき台：2本の柱と小さな屋根、まん中に下がった鐘と ひも。tilted は、片ほうの柱が折れて傾き、台が冷えた溶岩にうまっている。
static func _bell(tilted: bool) -> VoxelGrid:
	var g := VoxelGrid.new(Vector3i(72, 44, 92))
	var turn := Basis(Vector3(0, 1, 0), 0.24) if tilted else Basis.IDENTITY
	var foot := Vector3(35.5, 21.5, -6.0 if tilted else 0.0)
	var wood := WOOD.darkened(0.3) if tilted else WOOD
	var brass := Color("8a7448") if tilted else BRASS
	for side: int in [-1, 1]:
		g.limb(foot + turn * Vector3(side * 21.0, 0, 0), foot + turn * Vector3(side * 19.0, 0, 66), 3.2, 2.8, wood)
		g.box(foot + turn * Vector3(side * 21.0, 0, 3.0), Vector3(5.4, 6.4, 3.4), Color("8d8a92"), turn, 1.0)
	g.box(foot + turn * Vector3(0, 0, 64), Vector3(23.0, 2.8, 2.6), wood.darkened(0.1), turn, 0.6)
	for side: int in [-1, 1]:  # 屋根
		g.box(foot + turn * Vector3(0, side * 7.0, 72), Vector3(27.0, 9.6, 1.8), Color("7a4038") if not tilted else Color("4e3a38"), turn * Basis(Vector3(1, 0, 0), -side * 0.6), 0.6)
	var c := foot + turn * Vector3(0, 0, 46)
	var down := turn * Vector3(0, 0, -1) if not tilted else Vector3(0, 0, -1)
	g.limb(c - down * 17.0, c - down * 11.0, 1.5, 1.5, IRON)
	g.ell(c - down * 6.0, Vector3(8.4, 8.4, 7.0), brass)
	g.limb(c - down * 6.0, c + down * 7.0, 8.2, 10.4, brass)
	g.limb(c + down * 7.0, c + down * 9.0, 11.6, 12.0, brass.lightened(0.14))
	g.paint(c - down * 3.0, Vector3(10.0, 10.0, 1.4), brass.darkened(0.3))
	g.ell(c + down * 11.5, Vector3(2.8, 2.8, 2.8), IRON.darkened(0.3))
	if not tilted:
		g.limb(c + down * 12.0, c + down * 34.0, 0.9, 1.1, Color("e0cfa4"))
	else:
		for i in 7:  # 台のまわりの、冷えた溶岩
			var a := i * TAU / 7.0
			g.rock(Vector3(35.5 + cos(a) * 24.0, 21.5 + sin(a) * 12.0, 1.6), Vector3(9.0, 7.0, 4.6), Color("3e3440"), i + 3)
	return g

## とけかけた鐘のひも：手でにぎった所だけ、すりへって細い。先は こげている。
static func _rope() -> VoxelGrid:
	var g := VoxelGrid.new(Vector3i(28, 24, 10))
	var last := Vector3(4.0, 6.0, 2.4)
	for i in 26:
		var t := i / 25.0
		var at := Vector3(4.0 + t * 19.0, 11.5 + sin(t * 7.0) * 6.0, 2.4)
		var worn := 1.0 if t > 0.36 and t < 0.62 else 1.9
		g.limb(last if i > 0 else at, at, worn, worn, Color("4a3a34") if t > 0.86 else (Color("f4e8c8") if worn < 1.5 else Color("d2bd8c")))
		last = at
	return g

## つなひきの つな：まっすぐな なわ、1マスぶん（より目が見える）。
static func _cord() -> VoxelGrid:
	var g := VoxelGrid.new(Vector3i(8, 36, 14))
	for i in 34:
		for q in 2:
			var a := i * 0.75 + q * PI
			g.ell(Vector3(3.5 + cos(a) * 1.0, 1.0 + i, 10.0 + sin(a) * 1.0), Vector3.ONE * 1.5, Color("c9a468") if q == 0 else Color("a8804a"))
	return g

static func _sack() -> VoxelGrid:
	var g := VoxelGrid.new(Vector3i(36, 28, 38))
	var c := Color("bfa06c")
	g.ell(Vector3(17.5, 13.5, 7.0), Vector3(13.0, 10.6, 7.6), c)  # 地面で よこに広がった、麻の袋
	g.ell(Vector3(17.5, 13.5, 13.0), Vector3(11.2, 9.4, 8.6), c)
	g.limb(Vector3(17.5, 13.5, 20.0), Vector3(17.5, 13.5, 23.0), 6.4, 7.6, c.lightened(0.08))
	g.box(Vector3(17.5, 13.5, 20.2), Vector3(6.8, 6.4, 1.0), Color("6a4028"), Basis.IDENTITY, 0.5)
	for i in 11:  # 口から あふれる麦の穂
		var a := i * TAU / 11.0
		var lean := 0.55 + 0.45 * float(i % 2)
		var tip := Vector3(17.5 + cos(a) * 12.0 * lean, 13.5 + sin(a) * 8.6 * lean, 33.0 - 3.0 * lean)
		g.limb(Vector3(17.5 + cos(a) * 3.0, 13.5 + sin(a) * 2.6, 23.0), tip, 1.0, 1.0, Color("d0a03c"))
		g.ell(tip, Vector3(1.9, 1.9, 3.0), Color("f2ca54"))
	return g

## 城の鉄の格子、1マスぶん：太い たて棒3本と、よこ棒3本。下は とがっている。
static func _bars() -> VoxelGrid:
	var g := VoxelGrid.new(Vector3i(32, 9, 46))
	for i in 3:
		var x := 5.5 + i * 10.5
		g.box(Vector3(x, 4.0, 24.0), Vector3(1.6, 1.6, 21.0), IRON.darkened(0.25))
		g.limb(Vector3(x, 4.0, 4.0), Vector3(x, 4.0, 0.5), 1.8, 0.6, IRON.lightened(0.1))
	for z: float in [9.0, 25.0, 41.0]:
		g.box(Vector3(15.5, 4.0, z), Vector3(16.0, 1.2, 1.3), IRON.darkened(0.35))
		for i in 3:
			g.ell(Vector3(5.5 + i * 10.5, 5.6, z), Vector3.ONE * 1.6, IRON.lightened(0.18))
	return g

## 大剣：床に寝かせた騎士の剣（前へ長い）か、地面に突き立てた王の剣（刃の先は 土の中）。BossModels・KingModel の剣と同じ大きさと色。
static func _sword(standing: bool) -> VoxelGrid:
	var grip := Color("3a2430")
	if standing:
		var u := VoxelGrid.new(Vector3i(30, 24, 46))
		var c := BossModels.CRYSTAL.lightened(0.2)
		var edge := BossModels.EDGE.lerp(Color("cfd2e4"), 0.35)
		for i in 7:  # ぎざぎざの黒い刃（光は 切れて、ふちが 鈍く のこる）
			var w := 4.4 + (1.7 if i % 4 == 1 else 0.4)
			u.box(Vector3(14.5, 11.5, 1.8 + i * 3.4), Vector3(w + 1.0, 0.9, 1.9), edge)
			u.box(Vector3(14.5, 11.5, 1.8 + i * 3.4), Vector3(w, 1.5, 1.9), c)
		for side: int in [-1, 1]:
			u.limb(Vector3(14.5, 11.5, 25.5), Vector3(14.5 + side * 9.0, 11.5, 22.5), 1.9, 0.6, c)
		u.limb(Vector3(14.5, 11.5, 25.0), Vector3(14.5, 11.5, 34.0), 1.7, 1.5, grip)
		u.ell(Vector3(14.5, 11.5, 36.0), Vector3(2.4, 2.4, 2.4), edge)
		for i in 7:  # 割れて もりあがった土
			var a := i * TAU / 7.0
			u.ell(Vector3(14.5 + cos(a) * 6.4, 11.5 + sin(a) * 4.8, 0.8), Vector3(2.4, 2.2, 1.6 + (i % 2)), Color("4a4252"))
		return u
	var steel := Color("d4dae6")
	var trim := Color("c9a85a")
	var g := VoxelGrid.new(Vector3i(16, 52, 8))
	g.box(Vector3(7.5, 31.0, 2.0), Vector3(3.2, 16.0, 1.0), steel)
	g.box(Vector3(7.5, 48.0, 2.0), Vector3(1.6, 1.6, 1.0), steel)
	g.box(Vector3(7.5, 31.0, 2.0), Vector3(1.0, 15.0, 1.6), steel.lightened(0.45))
	g.box(Vector3(7.5, 13.6, 2.2), Vector3(5.6, 1.4, 1.8), trim)
	g.limb(Vector3(7.5, 5.0, 2.2), Vector3(7.5, 12.0, 2.2), 1.5, 1.5, grip)
	g.ell(Vector3(7.5, 3.4, 2.2), Vector3(2.2, 2.0, 2.0), trim)
	return g
