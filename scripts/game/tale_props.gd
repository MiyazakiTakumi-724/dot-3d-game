class_name TaleProps
extends RefCounted
## 四つの地方の話だけに出る物の模型（2026-12-28 作り直し）【提案】。StoryProps から使う。前は +y、上は +z。
## rag 手首に巻いた布（山岳）・rope とけかけた鐘のひも（溶岩）・sword_down 床に置いた騎士の大剣（廃城）

const NAMES := ["rag", "rope", "sword_down"]
const TURNING := ["sword_down"]

const CLOTH := Color("ece2cc")

static func build(name_: String) -> VoxelGrid:
	match name_:
		"rag": return _rag()
		"rope": return _rope()
	return _sword()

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

## 大剣：床に寝かせた騎士の剣（前へ長い）。ローランの剣と同じ大きさと色。
static func _sword() -> VoxelGrid:
	var grip := Color("3a2430")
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
