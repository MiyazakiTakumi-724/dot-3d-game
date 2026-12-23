class_name FieldShrine
extends RefCounted
## 祠（Shrine）を画面の中で動かす（2026-12-24）。Field から状態 f を渡して動かす。
## 休憩所の門・部屋の石碑と明かり・仕掛け（幻の橋・風の輪・向きで上がる石・溶岩の満ち引き・写し身）・敵をすべて倒すと上がる格子・外へ戻る光。
## 仕掛けの中身は f._shrine に入れる（winds・lifts・view・tide・surface・lava・safe・twin・twin_node）。

const LAMP_RADIUS := 84.0

## 休憩所の祠の門（人を置く前に呼ぶ）。
static func place_gate(f) -> void:
	var d := Shrine.at_area(f.area.id)
	if d.is_empty():
		return
	f.map.set_blocker(d["gate"], HeightMap.Blocker.NPC)
	f._marker(d["gate"], Props.shrine_gate(), 1)
	f._home_lights.append([HeightMap.cell_center(d["gate"]), f.map.get_height(d["gate"]) * StackSprite.LEVEL_PX + 12.0, 40.0, 0.5, 0.5])

## 部屋の中の物（石碑・明かり・仕掛け・外へ戻る光）。
static func place(f) -> void:
	f._shrine_bridges.clear()
	f._shrine = {}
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
		var door: Array = Shrine.dungeon(f.area.id)["door"]
		for x in range(door[0], door[1] + 1):
			var s: StackSprite = f._marker(Vector2i(x, south), Props.exit_arrow(Vector2i.DOWN), 0, false)
			s.lift_px = 0.5
			f._arrows.append(s)
	if r.has("goal"):
		f._marker(r["goal"], Props.light_beam(Color(0.55, 0.85, 1.0)), 2, false)
		f._home_lights.append([HeightMap.cell_center(r["goal"]), f.map.get_height(r["goal"]) * StackSprite.LEVEL_PX + 12.0, 60.0, 0.9, 0.9])
	for b in Shrine.bridges(f.area.id, f.map):
		_place_bridge(f, b)
	_place_winds(f, r)
	_place_lifts(f)
	_place_tide(f, r)
	_place_twin(f, r)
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
	_step_winds(f)
	_step_lifts(f, delta)
	_step_tide(f, delta)
	_step_twin(f, delta)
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
		var d := Shrine.at_area(f.area.id)
		f.menu.close()
		Sfx.play("seal")
		f._start_switch({"area": Shrine.room_id(d["key"], 0), "cell": Shrine.start_cell(d)})
		return true
	if fly(f):
		return true
	if Shrine.near_goal(f.area.id, c):
		var d := Shrine.dungeon(f.area.id)
		if f.run.feat(Shrine.feat(d)) == 0:
			f.run.add_feat(Shrine.feat(d))
			f.notice("%sを抜けた！" % d["name"], 3.0)
		Sfx.play("teleport")
		leave(f)
		return true
	return false

static func leave(f) -> void:
	var d := Shrine.dungeon(f.area.id)
	f._start_switch({"area": d["area"], "cell": Shrine.step_cell(d)})

static func message(f) -> String:
	var c: Vector2i = f.player.mover.cell()
	if Shrine.near_gate(f.area.id, c):
		return f._k("interact") + "：%sに入る" % Shrine.at_area(f.area.id)["name"]
	if Shrine.near_goal(f.area.id, c):
		return f._k("interact") + "：光に触れて 外へ戻る"
	return ""

# ---------------------------------------------------------------- 風の輪（風の祠）

const WIND_NEAR := 9.0

static func _place_winds(f, r: Dictionary) -> void:
	if not r.has("winds"):
		return
	var nodes := {}
	for c: Vector2i in r["winds"]:
		var s: StackSprite = f._marker(c, Props.wind_ring(), 0, false)
		s.lift_px = 0.5
		nodes[c] = s
		f._home_lights.append([HeightMap.cell_center(c), f.map.get_height(c) * StackSprite.LEVEL_PX + 4.0, 26.0, 0.35, 0.5])
	var mark: StackSprite = f._marker(r["winds"][0], Props.wind_mark(), 1, false)
	mark.force_hidden = true
	f._shrine["winds"] = nodes
	f._shrine["wind_mark"] = mark

## 乗っている風の輪のマス。なければ ShrineWind.NONE。
static func wind_here(f) -> Vector2i:
	if not f._shrine.has("winds") or not f._hook_pull.is_empty():
		return ShrineWind.NONE
	var c: Vector2i = f.player.mover.cell()
	var on: bool = f._shrine["winds"].has(c) and f.player.mover.pos.distance_to(HeightMap.cell_center(c)) <= WIND_NEAR
	return c if on else ShrineWind.NONE

static func _step_winds(f) -> void:
	if not f._shrine.has("winds"):
		return
	var dir := ShrineWind.up_dir(f.camera.angle)
	for c in f._shrine["winds"]:
		var s: StackSprite = f._shrine["winds"][c]
		s.turn = Vector2(dir).angle() - PI / 2
		s.modulate.a = 1.0 if ShrineWind.landing(f.map, c, dir) != ShrineWind.NONE else 0.4
		s.queue_redraw()
	var mark: StackSprite = f._shrine["wind_mark"]
	var here := wind_here(f)
	var to := ShrineWind.landing(f.map, here, dir) if here != ShrineWind.NONE else ShrineWind.NONE
	mark.force_hidden = to == ShrineWind.NONE
	if to != ShrineWind.NONE:
		mark.world_pos = HeightMap.cell_center(to)
		mark.base_height = f.map.get_height(to)
		mark.lift_px = 1.0

## F：風に乗る。乗れたら true（着く所がなければ、言葉だけ出して true）。
static func fly(f) -> bool:
	var here := wind_here(f)
	if here == ShrineWind.NONE or not f.player.controllable:
		return false
	var to := ShrineWind.landing(f.map, here, ShrineWind.up_dir(f.camera.angle))
	if to == ShrineWind.NONE:
		Sfx.play("miss")
		return true
	Sfx.play("wing", null, 2.0)
	Sfx.play("dash", null, -4.0)
	var mv: PlayerMover = f.player.mover
	mv.facing = Vector2(to - here).normalized()
	f._hook_pull = {"from": mv.pos, "h0": mv.height, "to": to, "t": 0.0, "wind": 0.25 + 0.06 * Vector2(to - here).length()}
	f.player.controllable = false
	f.bow.cancel()
	return true

static func wind_message(f) -> String:
	var here := wind_here(f)
	if here == ShrineWind.NONE:
		return ""
	if ShrineWind.landing(f.map, here, ShrineWind.up_dir(f.camera.angle)) == ShrineWind.NONE:
		return "この向きには、着く所がない\n%s/%s：向きを変える" % [f._k("cam_left"), f._k("cam_right")]
	return f._k("interact") + "：風に乗る（画面の上へ）"

# ---------------------------------------------------------------- 向きで上がる石（古城のからくり蔵）

const LIFT_SECONDS := 0.2

static func _place_lifts(f) -> void:
	var lifts := Shrine.lifts(f.area.id)
	if lifts.is_empty():
		return
	var list := []
	var view := ShrineLift.view_axis(f.camera.angle)
	for l in lifts:
		var mark: StackSprite = f._marker(l.cell, Props.lift_mark(l.axis), 0, false)
		mark.lift_px = 0.5
		var block: StackSprite = f._marker(l.cell, Props.lift_block(l.axis, l.high - l.low), 0, false)
		block.layer_px = 1.0
		l.apply(f.map, view)
		list.append({"lift": l, "mark": mark, "block": block, "k": 1.0 if view == l.axis else 0.0})
	f._shrine["lifts"] = list
	f._shrine["view"] = view

static func _step_lifts(f, delta: float) -> void:
	if not f._shrine.has("lifts"):
		return
	var view := ShrineLift.view_axis(f.camera.angle, f._shrine["view"])
	if view != f._shrine["view"]:
		f._shrine["view"] = view
		for e in f._shrine["lifts"]:
			_move_lift(f, e["lift"], view)
		Sfx.play("lift", null, -5.0)
	for e in f._shrine["lifts"]:
		var l: ShrineLift = e["lift"]
		e["k"] = move_toward(e["k"], 1.0 if view == l.axis else 0.0, delta / LIFT_SECONDS)
		var stage := ceili(e["k"] * 4.0)
		var block: StackSprite = e["block"]
		block.force_hidden = stage == 0
		if stage > 0:
			block.set_model(Props.lift_block(l.axis, l.high - l.low, stage))

## 石が動く：上にいた主人公・鉄球・敵も、いっしょに動かす。
static func _move_lift(f, l: ShrineLift, view: int) -> void:
	var was: int = f.map.get_height(l.cell)
	l.apply(f.map, view)
	var now: int = f.map.get_height(l.cell)
	var mv: PlayerMover = f.player.mover
	if mv.cell() == l.cell and mv.height == was:
		mv.height = now
		f.player.ride_lift(was - now)
	var b: IronBall = f.ball.rules_ball
	if b.state == IronBall.State.ON_GROUND and b.cell() == l.cell and b.height == was:
		b.height = now
	for e in f.targets():
		if is_instance_valid(e) and e.walker.cell() == l.cell and e.walker.height == was:
			e.walker.height = now

# ---------------------------------------------------------------- 満ち引きする溶岩（火口の炉）

const LAVA_SPEED := 2.0  ## 溶岩が上がり下がりする速さ（段/秒）
const LAVA_HURT := 0.2  ## 沈んだときに減るいのち（最大の割合）
const LAVA_ENEMY := 8  ## 溶岩の中の敵が、1秒ごとに受けるダメージ（火の玉は平気）

static func _place_tide(f, r: Dictionary) -> void:
	if not r.has("tide"):
		return
	var tide := ShrineTide.from_data(r["tide"])
	var top := tide.max_level()
	var nodes := []
	for y in f.map.size.y:
		for x in f.map.size.x:
			var c := Vector2i(x, y)
			if f.map.is_void(c) or f.map.get_height(c) >= top:
				continue
			var v: int = (x * 7 + y * 3) % 4
			var edge := [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT].any(func(d): return not f.map.in_bounds(c + d) or f.map.is_void(c + d))
			var look := Props.lava_edge(v, top + 1) if edge else Props.lava_sheet(v)
			var s: StackSprite = f._marker(c, look, 1, false)
			s.base_height = 0
			s.layer_px = 1.0
			s.force_hidden = true
			nodes.append([s, f.map.get_height(c), look.size.z - 2])
	f._shrine["tide"] = tide
	f._shrine["lava"] = nodes
	f._shrine["surface"] = 0.0
	f._shrine["safe"] = f.player.mover.cell()
	f._shrine["burn"] = 1.0

## 高さ h の床が、今の溶岩に沈んでいるか（見た目の面が半分より上に来たら）。
static func sunk(f, h: int) -> bool:
	return f._shrine.has("tide") and h < f._shrine["surface"] - 0.5

static func _step_tide(f, delta: float) -> void:
	if not f._shrine.has("tide"):
		return
	var tide: ShrineTide = f._shrine["tide"]
	var soon := tide.rising_soon()
	tide.time += delta
	if tide.rising_soon() and not soon and tide.level() == 0:
		Sfx.play("rumble", null, -4.0)
		f.camera.shake(1.2)
	f._shrine["surface"] = move_toward(f._shrine["surface"], float(tide.level()), delta * LAVA_SPEED)
	var surface: float = f._shrine["surface"]
	for n in f._shrine["lava"]:
		n[0].force_hidden = surface <= n[1] + 0.05
		n[0].lift_px = surface * StackSprite.LEVEL_PX - 1.5 - n[2]
	if delta <= 0.0 or f.area_state.result != AreaState.Result.PLAYING or f.is_switching():
		return
	var mv: PlayerMover = f.player.mover
	if f._hook_pull.is_empty() and sunk(f, mv.height):
		_burn_hero(f)
	elif mv.height >= tide.max_level() and f.map.get_height(mv.cell()) == mv.height and _solid_floor(f, mv.cell()):
		f._shrine["safe"] = mv.cell()
	f._shrine["burn"] -= delta
	if f._shrine["burn"] <= 0.0:
		f._shrine["burn"] = 1.0
		for e in f.enemies:
			if is_instance_valid(e) and e.walker.alive and e.kind != EnemyKind.Kind.BOMBER and not e.airborne() and sunk(f, e.walker.height):
				e.walker.take_damage(LAVA_ENEMY)
				f._popup(e.walker.pos, e.walker.height, LAVA_ENEMY, Color("ff9a52"))
				Sfx.play("fire" if e.walker.alive else "enemy_die", e.walker.pos)

## 幻の橋の上は、溶岩から戻る所にしない。
static func _solid_floor(f, c: Vector2i) -> bool:
	return not f._shrine_bridges.any(func(e): return e["bridge"].has(c))

static func _burn_hero(f) -> void:
	var dmg := maxi(1, ceili(f.player.max_hp * LAVA_HURT))
	var mv: PlayerMover = f.player.mover
	if f.player.take_hit(dmg):
		f._popup(mv.pos, mv.height, dmg, Color("ff6b6b"))
	Sfx.play("fire")
	f.camera.shake(2.0)
	if f.player.hp > 0:
		mv.place(f._shrine["safe"])

# ---------------------------------------------------------------- 写し身（写し身の社）

const TWIN_TINT := Color(0.75, 1.25, 1.6, 0.8)

static func _place_twin(f, r: Dictionary) -> void:
	if not r.has("twin"):
		return
	f._shrine["twin"] = ShrineTwin.make(f.map, r["twin"])
	var s := StackSprite.new()
	s.camera = f.camera
	s.draw_bias = 2
	s.sort_by_cell = true
	s.sort_map = f.map
	s.always_redraw = true
	s.shadow_radius = 4.0
	s.voxel_scale = HeroModel.VOXEL_SCALE
	s.modulate = TWIN_TINT
	f._area_root.add_child(s)
	f._shrine["twin_node"] = s
	# 写し身の板は青くする
	for g in f.area.gimmicks:
		if g.kind == Gimmick.Kind.TWIN and f._target_nodes.has(g.id):
			f._target_nodes[g.id][1].modulate = Color(0.55, 0.85, 1.3)

## 写し身の部屋では、カメラの真ん中をふたりの間に寄せる（向きによって写し身が画面の外へ出るため）。
## 主人公が画面の端へ行きすぎない所（真ん中から FOCUS_MAX、ゲームの座標のpx）まで。
const FOCUS_MAX := Vector2(100, 44)

static func focus(f) -> Vector2:
	var hero: Vector2 = f.player.mover.pos
	if not f._shrine.has("twin"):
		return hero
	var half: Vector2 = ((f._shrine["twin"].mover.pos - hero) * 0.5).rotated(-f.camera.angle)
	return hero + half.clamp(-FOCUS_MAX, FOCUS_MAX).rotated(f.camera.angle)

static func _step_twin(f, delta: float) -> void:
	if not f._shrine.has("twin"):
		return
	var t: ShrineTwin = f._shrine["twin"]
	var playing: bool = delta > 0.0 and f.area_state.result == AreaState.Result.PLAYING and not f.is_switching()
	if playing:
		t.step(f.player.walk_input, delta)
	var s: StackSprite = f._shrine["twin_node"]
	if f.player.model() != null:
		s.set_model(f.player.model())
	s.world_pos = t.mover.pos
	s.base_height = t.mover.height
	s.turn = t.mover.facing.angle() - PI / 2
	if not playing:
		return
	for e in f.enemies:
		if is_instance_valid(e) and e.walker.alive and t.try_hit(e.walker.pos, e.walker.height):
			f.damage_target(e, Damage.sword(f.current_attack(), 0, 0), t.mover.pos, "", Color("9fe8ff"), "magic", 8.0)
	var hero: Vector2i = f.player.mover.cell()
	for g in f._closed_gimmicks():
		if g.kind != Gimmick.Kind.TWIN:
			continue
		var ns: Array = f._target_nodes.get(g.id, [])
		if ns.size() == 2:
			ns[0].set_model(Props.plate(hero == g.trigger[0]))
			ns[1].set_model(Props.plate(t.mover.cell() == g.trigger[1]))
		if t.on_pair(g, hero):
			f.open_gimmick(g)
