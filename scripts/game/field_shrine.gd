class_name FieldShrine
extends RefCounted
## 祠（Shrine）を画面の中で動かす（2026-12-24）。Field から状態 f を渡して動かす。
## 山小屋の門・部屋の石碑と明かり・いくつもの幻の橋・敵をすべて倒すと上がる格子・外へ戻る光。

const LAMP_RADIUS := 84.0

## 山小屋の祠の門（人を置く前に呼ぶ）。
static func place_gate(f) -> void:
	if f.area.id != Shrine.GATE_AREA:
		return
	f.map.set_blocker(Shrine.GATE_CELL, HeightMap.Blocker.NPC)
	f._marker(Shrine.GATE_CELL, Props.shrine_gate(), 1)
	f._home_lights.append([HeightMap.cell_center(Shrine.GATE_CELL), f.map.get_height(Shrine.GATE_CELL) * StackSprite.LEVEL_PX + 12.0, 40.0, 0.5, 0.5])

## 部屋の中の物（石碑・明かり・橋・外へ戻る光）。
static func place(f) -> void:
	f._shrine_bridges.clear()
	var r := Shrine.room(f.area.id)
	if r.is_empty():
		return
	var sign_cell: Vector2i = r["sign"][0]
	f.map.set_blocker(sign_cell, HeightMap.Blocker.NPC)
	var node: StackSprite = f._marker(sign_cell, Props.stone_tablet(), 1)
	f._people.append({"cell": sign_cell, "node": node, "person": {"id": "tablet_" + f.area.id, "name": "石碑", "look": "sign",
		"talk": [["", r["sign"][1]]]}})
	for c: Vector2i in r["lamps"]:
		f.map.set_blocker(c, HeightMap.Blocker.NPC)
		f._marker(c, Props.eye_lamp(), 1)
		f._home_lights.append([HeightMap.cell_center(c), f.map.get_height(c) * StackSprite.LEVEL_PX + 13.0, LAMP_RADIUS, 0.75, 0.6])
	if Shrine.index_of(f.area.id) == 0:
		var south: int = f.map.size.y - 1
		for x in range(Shrine.START_DOOR[0], Shrine.START_DOOR[1] + 1):
			var s: StackSprite = f._marker(Vector2i(x, south), Props.exit_arrow(Vector2i.DOWN), 0, false)
			s.lift_px = 0.5
			f._arrows.append(s)
	if r.has("goal"):
		f._marker(r["goal"], Props.light_beam(Color(0.55, 0.85, 1.0)), 2, false)
		f._home_lights.append([HeightMap.cell_center(r["goal"]), f.map.get_height(r["goal"]) * StackSprite.LEVEL_PX + 12.0, 60.0, 0.9, 0.9])
	for b in Shrine.bridges(f.area.id, f.map):
		_place_bridge(f, b)
	step(f, 0.0)

static func _place_bridge(f, b: PhantomBridge) -> void:
	b.view_scale = Charms.EYE_VIEW if Charms.has(f.run.inventory, Charms.EYE) else 1.0
	var slabs := []
	for c in b.cells:
		var s: StackSprite = f._marker(c, Props.phantom_slab(), 0, false)
		s.base_height = b.height
		s.lift_px = -float(Props.SLAB_Z) * StackSprite.LEVEL_PX / 8.0
		s.force_hidden = true
		slabs.append(s)
	# 印は手前だけ。戻るときの印は向こう側に（向きが逆なだけで、見える向きは同じ）
	var rune: StackSprite = f._marker(b.start, Props.eye_rune(), 1, false)
	rune.lift_px = 0.5
	rune.turn = Vector2(b.dir).angle() - PI / 2
	var shimmer := RuneShimmer.new()
	shimmer.setup(f.camera, rune)
	rune.get_parent().add_child(shimmer)
	f._shrine_bridges.append({"bridge": b, "slabs": slabs, "rune": rune})

static func step(f, delta: float) -> void:
	if not Shrine.is_shrine(f.area.id):
		return
	for e in f._shrine_bridges:
		var b: PhantomBridge = e["bridge"]
		var changed := b.update(f.map, f.camera.angle, f.player.mover.cell(), delta, f.player.mover.height)
		FieldStory.show_slabs(e["slabs"], b, f.camera.angle)
		if changed:
			if b.solid:
				Sfx.play("seal", HeightMap.cell_center(b.start), -8.0)
			else:
				FieldStory.drop_from_bridge(f, b)
	if delta <= 0.0:
		return  # 部屋を作っている途中（敵はまだ置いていない）
	for g in f._closed_gimmicks():
		if g.kind == Gimmick.Kind.GUARD and not f.is_switching() and _all_down(f):
			f.open_gimmick(g)

static func _all_down(f) -> bool:
	return f.enemies.all(func(e): return not is_instance_valid(e) or not e.walker.alive)

## 立っている橋の、瞳の印のそばか（言葉を出す。まだ橋が見えていないとき）。
static func on_rune(f) -> bool:
	return f._shrine_bridges.any(func(e):
		var b: PhantomBridge = e["bridge"]
		return not b.solid and f.player.mover.height == b.height and f.player.mover.pos.distance_to(HeightMap.cell_center(b.start)) <= 14.0)

## F：門から入る・最後の光から外へ戻る。したら true。
static func try_use(f) -> bool:
	if f.area_state.result != AreaState.Result.PLAYING or f.is_switching():
		return false
	var c: Vector2i = f.player.mover.cell()
	if Shrine.near_gate(f.area.id, c):
		f.menu.close()
		Sfx.play("seal")
		f._start_switch({"area": Shrine.room_id(0), "cell": Shrine.START_CELL})
		return true
	if Shrine.near_goal(f.area.id, c):
		var first: bool = f.run.feat(Shrine.FEAT) == 0
		if first:
			f.run.add_feat(Shrine.FEAT)
			f.notice("山の祠を抜けた！", 3.0)
		Sfx.play("teleport")
		leave(f)
		return true
	return false

static func leave(f) -> void:
	f._start_switch({"area": Shrine.GATE_AREA, "cell": Shrine.STEP_CELL})

static func message(f) -> String:
	var c: Vector2i = f.player.mover.cell()
	if Shrine.near_gate(f.area.id, c):
		return f._k("interact") + "：山の祠に入る"
	if Shrine.near_goal(f.area.id, c):
		return f._k("interact") + "：光に触れて 外へ戻る"
	return ""
