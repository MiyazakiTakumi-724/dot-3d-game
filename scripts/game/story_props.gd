class_name StoryProps
extends RefCounted
## ストーリーの場面だけに出る小さな物の模型（2026-12-26）【提案】。前は +y、上は +z。一度作った形は使い回す。
## wrap 着がえのつつみ・flowers 花たば・helmet 闇の騎士のかぶと・bed 寝台・lamp／lamp_off 窓の灯り・frame／frame_dark 光の枠・fence／fence_broken 町の柵（横1マス）。四つの地方の話の物は TaleProps

const NAMES := ["fence", "fence_broken", "wrap", "flowers", "helmet", "bed", "lamp", "lamp_off", "frame", "frame_dark"]
## 向きで回す物（ほかは、いつも北から南を向いたまま）
const TURNING := ["helmet"]
## 足元に影を落とさない物
const NO_SHADOW := ["fence", "fence_broken", "bed", "frame", "frame_dark", "flowers"]

static var _cache := {}

static func has(name_: String) -> bool:
	return name_ in NAMES or name_ in TaleProps.NAMES

## 向きで回す物か・足元に影を落とさない物か。
static func turns(name_: String) -> bool:
	return name_ in TURNING or name_ in TaleProps.TURNING

static func no_shadow(name_: String) -> bool:
	return name_ in NO_SHADOW

static func model(name_: String) -> VoxelModel:
	if not _cache.has(name_):
		match name_:
			"helmet":  # 闇の王のかぶと：枝の角。目のすきまの光は、もうない（向きごとのドット絵）
				return DirSheet.of("king_helm").frame("idle", 0)
			"bed":
				_cache[name_] = Props.home_bed()
			"lamp":
				_cache[name_] = Props.home_lamp()
			_:
				_cache[name_] = _build(name_).model()
	return _cache[name_]

static func _build(name_: String) -> VoxelGrid:
	if name_ in TaleProps.NAMES:
		return TaleProps.build(name_)
	match name_:
		"wrap":
			return _wrap()
		"flowers":
			return _flowers()
		"lamp_off":
			return _lamp_off()
		"fence", "fence_broken":
			return _fence(name_ == "fence_broken")
	return _frame(name_ == "frame")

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

static func _lamp_off() -> VoxelGrid:
	var g := VoxelGrid.new(Vector3i(18, 18, 26))
	g.box(Vector3(8.5, 8.5, 5.5), Vector3(5.8, 5.8, 5.6), Color("9a6a40"), Basis.IDENTITY, 0.6)
	g.box(Vector3(8.5, 8.5, 11.5), Vector3(6.0, 6.0, 0.8), Color("6a4428"), Basis.IDENTITY, 0.4)
	g.box(Vector3(8.5, 8.5, 13.4), Vector3(3.0, 3.0, 0.9), Color("8d8a92"), Basis.IDENTITY, 0.4)
	g.limb(Vector3(8.5, 8.5, 14.5), Vector3(8.5, 8.5, 19.0), 1.8, 1.6, Color("e8e0cc"))
	g.limb(Vector3(8.5, 8.5, 19.5), Vector3(8.8, 8.5, 21.0), 0.6, 0.5, Color("2a2024"))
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

## 町の柵：横1マス（ならべると、つながる）。杭2本と横木2本。こわれたものは、横木が落ちて杭がかたむいている。
static func _fence(broken: bool) -> VoxelGrid:
	var g := VoxelGrid.new(Vector3i(32, 16, 28))
	var wood := Color("c8985e")
	var dark := Color("94683e")
	for x: float in [8.0, 24.0]:
		var lean := 6.0 if broken and x > 16.0 else 0.0
		g.limb(Vector3(x, 7.5, 0.5), Vector3(x + lean, 7.5 + lean * 0.6, 23.0 - lean), 2.2, 1.9, dark)
	if broken:
		g.limb(Vector3(8.0, 9.6, 16.0), Vector3(21.0, 12.4, 2.0), 1.6, 1.4, wood)
		g.limb(Vector3(3.0, 12.6, 1.6), Vector3(17.0, 10.6, 1.6), 1.6, 1.4, wood)
	else:
		for z: float in [9.0, 17.0]:
			g.box(Vector3(15.5, 10.0, z), Vector3(16.0, 1.0, 1.9), wood)
	return g
