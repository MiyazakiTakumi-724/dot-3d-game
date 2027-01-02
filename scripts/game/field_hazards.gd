class_name FieldHazards
extends RefCounted
## ボス部屋の攻撃（落下・大岩・穴・溶岩床）、鉤縄、転がる岩の処理（Field から状態 f を渡して動かす）。

const STRIKE_FALL := 0.3
const STRIKE_FALL_PX := 90.0
const ROLL_SPEED := 90.0
const ROLL_WAIT := 0.7
const BOULDER_REACH := 20.0
const BOULDER_CELLS := 350

static func boss_strike(f, at: Vector2, delay: float, radius: float, dmg: int, model: VoxelModel) -> void:
	var c := HeightMap.world_to_cell(at)
	if not f.map.in_bounds(c) or f.map.is_wall(c):
		return
	var h: int = f.map.get_height(c)
	var mark: StackSprite = f._effect_sprite(Props.warn_mark(radius, 0), at, h, 0.0, delay + 0.1)
	mark.set_meta("steady", true)
	mark.set_meta("hold", true)
	f._strikes.append([at, h, delay, radius, dmg, model, mark, maxf(delay, 0.01), null])
	Sfx.play("warn", at, -4.0)

static func step_strikes(f, delta: float) -> void:
	var shook := false
	for i in range(f._strikes.size() - 1, -1, -1):
		var s = f._strikes[i]
		s[2] -= delta
		if s[2] > 0.0:
			if is_instance_valid(s[6]):
				var k := clampi(int((1.0 - s[2] / s[7]) * (Props.WARN_STEPS + 1)), 0, Props.WARN_STEPS)
				if s[6].get_meta("fill", 0) != k:
					s[6].set_meta("fill", k)
					s[6].set_model(Props.warn_mark(s[3], k))
			if s[5] == Props.crack_rock() and s[2] < STRIKE_FALL:
				if s[8] == null:
					s[8] = f._effect_sprite(s[5], s[0], s[1], STRIKE_FALL_PX, STRIKE_FALL + 0.2)
					s[8].set_meta("steady", true)
					s[8].set_meta("hold", true)
				if is_instance_valid(s[8]):
					s[8].lift_px = STRIKE_FALL_PX * s[2] / STRIKE_FALL
			continue
		f._strikes.remove_at(i)
		f.strikes_done += 1
		if is_instance_valid(s[6]):
			s[6].queue_free()
		if s[8] != null and is_instance_valid(s[8]):
			s[8].queue_free()
		strike_landed(f, s[5], s[0], s[1], s[3])
		Sfx.play("strike", s[0], -3.0)
		if not shook and f.player.mover.pos.distance_to(s[0]) < 48.0:
			f.camera.shake(1.2)
			shook = true
		if f.area_state.result == AreaState.Result.PLAYING and f.player.mover.pos.distance_to(s[0]) < s[3] \
				and Damage.can_hit(s[1], f.player.mover.height) and s[1] - f.player.mover.height <= 1:
			f.hurt_player(s[4])

static func strike_landed(f, model: VoxelModel, at: Vector2, h: int, radius: float) -> void:
	var flames := [Props.flame(0), Props.flame(1), Props.flame(2)]
	if flames.has(model):
		var fl: StackSprite = f._effect_sprite(model, at, h, 0.0, 0.45)
		f._animate(fl, flames, 0.08, true)
		f.shockwave(at, h, radius * 1.1, Color(1.0, 0.6, 0.25))
	elif model.size.z >= 40:
		var col: StackSprite = f._effect_sprite(Props.grown(model, 0.3), at, h, 0.0, 0.5)
		col.set_meta("steady", true)
		f._animate(col, [Props.grown(model, 0.3), Props.grown(model, 0.65), model], 0.05, false)
		f.shockwave(at, h, radius * 1.2, model.get_meta("glow_tint", Color(1.0, 0.6, 0.25)))
	else:
		f._effect_sprite(model, at, h, 0.0, 0.35)
		f.shockwave(at, h, radius * 1.2)
		if model == Props.crack_rock():
			var dust := ImpactDust.new()
			dust.setup(f.camera, at, h, 2)
			f._area_root.add_child(dust)

# ---------------------------------------------------------------- 高い所に居座らせない技（2026-12-26、BossHigh）

const ARC_PX := 46.0  ## 山なりの高さ

## from（段 from_h）から at へ、delay 秒で山なりに投げる。落ちる所に印が出て、落ちたときの当たりは boss_strike と同じ。
static func boss_lob(f, from: Vector2, from_h: int, at: Vector2, delay: float, radius: float, dmg: int, model: VoxelModel) -> void:
	var c := HeightMap.world_to_cell(at)
	if not f.map.in_bounds(c) or f.map.is_wall(c) or f.map.is_void(c):
		return
	boss_strike(f, at, delay, radius, dmg, model)
	var s: StackSprite = f._effect_sprite(model, from, from_h, 8.0, delay + 0.05)
	s.set_meta("steady", true)
	s.set_meta("hold", true)
	f._arcs.append([s, from, from_h * StackSprite.LEVEL_PX + 8.0, at, float(f.map.get_height(c) * StackSprite.LEVEL_PX), delay, delay])
	Sfx.play("throw", from)

static func step_arcs(f, delta: float) -> void:
	for i in range(f._arcs.size() - 1, -1, -1):
		var a = f._arcs[i]
		a[5] -= delta
		var s = a[0]
		if a[5] <= 0.0 or not is_instance_valid(s):
			if is_instance_valid(s):
				s.queue_free()
			f._arcs.remove_at(i)
			continue
		var k: float = 1.0 - a[5] / a[6]
		s.world_pos = (a[1] as Vector2).lerp(a[3], k)
		var z := lerpf(a[2], a[4], k) + sin(k * PI) * ARC_PX
		s.base_height = maxi(0, floori(z / StackSprite.LEVEL_PX))
		s.lift_px = z - s.base_height * StackSprite.LEVEL_PX

## center のまわりの高台にひびを入れ、少しあとに1段沈めて溶岩を噴かせる。しばらくすると戻る。
## 沈められるマスがなければ（もう沈んでいる所など）、足もとに噴くだけで false。
static func boss_sink(f, center: Vector2i, floor_h: int, dmg: int) -> bool:
	var sunk := {}
	for s in f._sinks:
		for c in s["cells"]:
			sunk[c] = true
	var cells := BossHigh.sink_cells(f.map, center, floor_h, sunk, f.area.entry_safe_cells())
	if cells.is_empty():
		boss_strike(f, HeightMap.cell_center(center), BossHigh.SINK_WARN, 16.0, dmg, Props.flame(0))
		return false
	var marks: Array = []
	for c in cells:
		var m: StackSprite = f._effect_sprite(Props.sink_mark(), HeightMap.cell_center(c), f.map.get_height(c), 0.3, BossHigh.SINK_WARN + 0.1)
		m.set_meta("custom_alpha", true)
		marks.append(m)
	f._sinks.append({"cells": cells, "warn": BossHigh.SINK_WARN, "left": BossHigh.SINK_FOR, "marks": marks, "dmg": dmg})
	Sfx.play("crack", HeightMap.cell_center(center))
	return true

static func step_sinks(f, delta: float) -> void:
	for i in range(f._sinks.size() - 1, -1, -1):
		var s: Dictionary = f._sinks[i]
		if s["warn"] > 0.0:
			s["warn"] -= delta
			for m in s["marks"]:
				if is_instance_valid(m):
					m.modulate.a = 0.75 + 0.25 * sin(f._arrow_blink * 14.0)
			if s["warn"] > 0.0:
				continue
			for m in s["marks"]:
				if is_instance_valid(m):
					m.queue_free()
			var on_it: bool = s["cells"].has(f.player.mover.cell())
			shift_cells(f, s["cells"], -1)
			f.camera.shake(2.5)
			Sfx.play("break", HeightMap.cell_center(s["cells"][0]))
			for j in range(0, s["cells"].size(), 2):
				var c: Vector2i = s["cells"][j]
				strike_landed(f, Props.flame(j % 3), HeightMap.cell_center(c), f.map.get_height(c), 8.0)
			if on_it and f.area_state.result == AreaState.Result.PLAYING:
				f.hurt_player(s["dmg"])
			continue
		s["left"] -= delta
		if s["left"] <= 0.0:
			f._sinks.remove_at(i)
			shift_cells(f, s["cells"], 1)
			Sfx.play("rumble", HeightMap.cell_center(s["cells"][0]))

## マスの高さを dh 段動かす。上に乗っている主人公・鉄球・敵・小物も一緒に動く。
static func shift_cells(f, cells: Array, dh: int) -> void:
	var on := {}
	for c in cells:
		on[c] = true
		f.map.set_height(c, f.map.get_height(c) + dh)
	Terrain.update_cells(f.map, f.camera, f._terrain_root, f._deco, cells)
	f._sync_occluder_map()
	if on.has(f.player.mover.cell()):
		f.player.mover.height += dh
	var rb: IronBall = f.ball.rules_ball
	if rb.state == IronBall.State.ON_GROUND and on.has(rb.cell()):
		rb.height += dh
	for e in f.enemies + f.bosses:
		if is_instance_valid(e) and e.walker.alive and not e.airborne() and on.has(e.walker.cell()):
			e.walker.height += dh
	for d in f._drops:
		if on.has(d[0]):
			for s in [d[3], d[4]]:
				if s != null and is_instance_valid(s):
					s.base_height += dh

const ROLL_TURN := 60.0  ## 大岩が1回転するあいだに進む距離（px）

static func boss_roll(f, from: Vector2, dir: Vector2, dmg: int, model: VoxelModel = null) -> void:
	if dir.length_squared() < 0.01:
		return
	var c := HeightMap.world_to_cell(from)
	while f.map.in_bounds(c) and (f.map.is_wall(c) or f.map.is_pit(c)):
		c += Vector2i(dir.round())
		var cc := HeightMap.cell_center(c)
		from = Vector2(cc.x, from.y) if dir.x != 0.0 else Vector2(from.x, cc.y)
	if not f.map.in_bounds(c):
		return
	var h: int = f.map.get_height(c)
	var s: StackSprite = f._effect_sprite(model if model != null else BossModels.model("", "boulder"), from, h, 0.0, 30.0)
	if model == null:  # ぬしの大岩：進む向きへ転がる絵（step_rollers が、進んだ分だけ回す）
		s.voxel_scale = BossModels.DRAW_SCALE
		s.always_redraw = true
		s.turn = dir.angle() - PI / 2
		s.set_meta("roll", 0.0)
	s.set_meta("steady", true)
	f._rollers.append([from, dir, ROLL_WAIT, dmg, s, h])
	Sfx.play("roll", from)

static func step_rollers(f, delta: float) -> void:
	for i in range(f._rollers.size() - 1, -1, -1):
		var r = f._rollers[i]
		var s = r[4]
		if r[2] > 0.0:
			r[2] -= delta
			if is_instance_valid(s):
				s.world_pos = r[0] + Vector2(sin(r[2] * 60.0), 0) * 1.0
			continue
		var next: Vector2 = r[0] + r[1] * ROLL_SPEED * delta
		var c := HeightMap.world_to_cell(next + r[1] * 6.0)
		var stop: bool = not f.map.in_bounds(c) or f.map.is_wall(c) or f.map.get_height(c) > r[5]
		if not stop:
			r[0] = next
			var here := HeightMap.world_to_cell(next)
			if f.map.in_bounds(here) and not f.map.is_pit(here):
				r[5] = f.map.get_height(here)
		if is_instance_valid(s):
			s.world_pos = r[0]
			s.base_height = r[5]
			if s.has_meta("roll"):
				var gone: float = s.get_meta("roll") + ROLL_SPEED * delta
				s.set_meta("roll", gone)
				var sheet := DirSheet.of("boulder")
				s.set_model(sheet.frame("roll", int(gone / ROLL_TURN * sheet.count("roll"))))
		if f.area_state.result == AreaState.Result.PLAYING and f.player.mover.pos.distance_to(r[0]) < 10.0 \
				and f.player.mover.height == r[5]:
			f.hurt_player(r[3])
		if stop:
			f.camera.shake(2.0)
			f._effect_sprite(Props.rain_ring(12.0), r[0], r[5], 0.0, 0.3)
			Sfx.play("break", r[0])
			if is_instance_valid(s):
				s.queue_free()
			f._rollers.remove_at(i)

static func boss_pits(f, cells: Array, warn: float, open_for: float) -> int:
	var safe: Dictionary = f.area.entry_safe_cells()
	var busy := {}
	for e in f.enemies:
		if is_instance_valid(e):
			busy[e.walker.cell()] = true
	for b in f.bosses:
		if is_instance_valid(b):
			busy[b.walker.cell()] = true
	if f.ball.rules_ball.state != IronBall.State.HELD:
		busy[f.ball.rules_ball.cell()] = true
	for d in f._drops:
		busy[d[0]] = true
	for p in f._pits_tmp:
		for c in p[0]:
			busy[c] = true
	var ok: Array = []
	var sprites: Array = []
	for c in cells:
		if ok.has(c) or not f.map.in_bounds(c) or f.map.is_wall(c) or f.map.is_pit(c) or f.map.is_water(c) or f.map.is_void(c) \
				or f.map.get_blocker(c) != HeightMap.Blocker.NONE or safe.has(c) or busy.has(c):
			continue
		ok.append(c)
		var s: StackSprite = f._effect_sprite(Props.crack_mark(), HeightMap.cell_center(c), f.map.get_height(c), 0.3, warn + open_for)
		s.set_meta("custom_alpha", true)
		sprites.append(s)
	if not ok.is_empty():
		f._pits_tmp.append([ok, warn, open_for, sprites])
		Sfx.play("crack", HeightMap.cell_center(ok[0]))
	return ok.size()

# ---------------------------------------------------------------- 巨人の岩棚の もろい足場（2026-12-22、BossLedge）

static func place_ledges(f, home: Vector2i) -> void:
	for cells in BossLedge.spots(f.map, home):
		var marks: Array = []
		for c in cells:
			marks.append(f._marker(c, Props.crack_mark(), 0, false))
		f._ledges.append([cells, marks])

## point に鉄球・爆弾が落ちた。もろい足場なら崩す。崩れたら true。
static func hit_ledges(f, point: Vector2, h: int) -> bool:
	var c := HeightMap.world_to_cell(point)
	for i in f._ledges.size():
		if f._ledges[i][0].has(c) and f.map.get_height(c) == h:
			break_ledge(f, i)
			return true
	return false

static func break_ledge(f, i: int) -> void:
	var cells: Array = f._ledges[i][0]
	for m in f._ledges[i][1]:
		if is_instance_valid(m):
			m.queue_free()
	f._ledges.remove_at(i)
	var top: int = f.map.get_height(cells[0])
	var low := BossLedge.floor_height(f.map, cells)
	for c in cells:
		f.map.set_height(c, low)
	Terrain.update_cells(f.map, f.camera, f._terrain_root, f._deco, cells)
	f._sync_occluder_map()
	f.camera.shake(4.5)
	Sfx.play("break")
	Sfx.play("stomp", HeightMap.cell_center(cells[0]))
	for c in cells:
		var dust := ImpactDust.new()
		dust.setup(f.camera, HeightMap.cell_center(c), low, 5)
		f._area_root.add_child(dust)
	var center := HeightMap.cell_center(cells[0])
	for b in f.bosses:
		# 体が大きいので、足場のふちに立っていても一緒に落ちる
		if not is_instance_valid(b) or not b.walker.alive or b.airborne() or b.walker.height != top or b._leap_time > 0.0 \
				or b.walker.pos.distance_to(center) > 30.0:
			continue
		var at: Vector2 = b.walker.pos
		if not cells.has(b.walker.cell()):
			at = center + (at - center).limit_length(20.0)
		var dmg: int = b.fall_with_ledge(at, low)
		f._popup(at, low, dmg, Color("ffd54a"))
		f._popup_text(at, low + 5, "崖落とし！", Color("ffd54a"))
		f.notice("%sが足場ごと落ちた！\n上から攻めよう" % BossKind.given(b.group), 2.5, Notices.Kind.BAND)
	var mv: PlayerMover = f.player.mover
	if cells.has(mv.cell()):
		mv.height = low
	var rb: IronBall = f.ball.rules_ball
	if rb.state == IronBall.State.ON_GROUND and cells.has(rb.cell()):
		rb.height = low
	for e in f.enemies:
		if is_instance_valid(e) and e.walker.alive and not e.airborne() and cells.has(e.walker.cell()):
			e.walker.height = low

## もろい足場のそばに初めて来たら、一度だけ言葉で教える。
static func step_ledge_hint(f) -> void:
	if f._ledges.is_empty() or f._ledge_hinted or f._notice_time > 0.0:
		return
	var mv: PlayerMover = f.player.mover
	for l in f._ledges:
		if f.map.get_height(l[0][0]) == mv.height and mv.pos.distance_to(HeightMap.cell_center(l[0][0])) < 44.0:
			f._ledge_hinted = true
			f.notice("足場に大きなひびが入っている\n鉄球を落とせば崩れそうだ", 3.0)
			return

static func step_pits(f, delta: float) -> void:
	for i in range(f._pits_tmp.size() - 1, -1, -1):
		var p = f._pits_tmp[i]
		if p[1] > 0.0:
			p[1] -= delta
			for s in p[3]:
				if is_instance_valid(s):
					s.modulate.a = 0.55 + 0.45 * sin(f._arrow_blink * 14.0)
			if p[1] > 0.0:
				continue
			f.camera.shake(2.5)
			Sfx.play("pit", HeightMap.cell_center(p[0][0]))
			for j in p[0].size():
				var c: Vector2i = p[0][j]
				f.map.set_pit(c, true)
				if is_instance_valid(p[3][j]):
					p[3][j].set_model(Props.hole())
					p[3][j].modulate.a = 1.0
					p[3][j].set_meta("steady", true)
			if f.area_state.result == AreaState.Result.PLAYING and f._hook_pull.is_empty() and p[0].has(f.player.mover.cell()):
				f.player.mover.fell = true
			continue
		p[2] -= delta
		if p[2] <= 0.0:
			for c in p[0]:
				f.map.set_pit(c, false)
			for s in p[3]:
				if is_instance_valid(s):
					s.queue_free()
			f._pits_tmp.remove_at(i)

static func step_boss_floor(f, delta: float) -> void:
	f._hot_clock -= delta
	for i in range(f._hot.size() - 1, -1, -1):
		f._hot[i][2] -= delta
		if f._hot[i][2] <= 0.0:
			f._hot.remove_at(i)
	if f._hot_clock > 0.0 or f.area_state.result != AreaState.Result.PLAYING:
		return
	var mv: PlayerMover = f.player.mover
	for fl in f._hot:
		if mv.pos.distance_to(fl[0]) < 8.0 and mv.height == fl[1]:
			f._hot_clock = 0.5
			f.hurt_player(fl[3])
			return
	for b in f.bosses:
		if is_instance_valid(b) and b.lava_flooded() and mv.height <= Boss.LAVA_LOW:
			f._hot_clock = 1.0
			f.hurt_player(maxi(1, b.attack / 2))
			return

static func use_hook(f, screen = null) -> bool:
	if f.area_state.result != AreaState.Result.PLAYING or f.is_switching() or not f.player.controllable or f.in_title or f.modal_open():
		return false
	if not f.has_hook():
		f.notice("鉤縄を持っていない\n（はじまりの町のセナと話すと受け取れる）", 2.0)
		return false
	if not f.hook.is_ready() or not f._hook_pull.is_empty():
		return false
	var at: Vector2 = screen if screen != null else f.get_local_mouse_position()
	var aim: Dictionary = f.magic_aim_at(at)
	var mv: PlayerMover = f.player.mover
	var hand: float = mv.height * StackSprite.LEVEL_PX + 8.0
	var e = aim["enemy"]
	if e != null and e is Enemy and not e.faded and e._blink <= 0.0 and Hook.reaches(mv.pos, e.walker.pos):
		f.hook.use()
		Sfx.play("hook", e.walker.pos)
		f.hook_rope.show_rope(mv.pos, hand, e.walker.pos, e.walker.height * StackSprite.LEVEL_PX + 6.0, 0.22)
		var mult := EnemyKind.knock_mult(e.kind)
		if mult <= 0.0:
			f._popup_text(e.walker.pos, e.walker.height, "動かない", Color("b0b8c8"))
			return true
		var d: Vector2 = mv.pos - e.walker.pos
		e.walker.knock(d, maxf(0.0, d.length() - Hook.PULL_STOP) * minf(1.0, mult * 1.5))
		e.expose = Enemy.EXPOSE_SECONDS
		if e.walker.height > mv.height:
			f._popup_text(e.walker.pos, e.walker.height + 2, "引きずり下ろした！", Color("ffd54a"))
		else:
			f._popup_text(e.walker.pos, e.walker.height + 2, "体勢を崩した！", Color("7cf5ff"))
		return true
	var phantom_cells := {}
	if f.phantom != null:
		var bridge_cells := {}
		for pc in f.phantom.cells:
			phantom_cells[pc] = true
			bridge_cells[pc] = true
		var goal_region: Array = f.phantom.pillar if not f.phantom.pillar.is_empty() else PhantomBridge.region(f.map, f.phantom.goal, bridge_cells)
		for pc in goal_region:
			phantom_cells[pc] = true
		phantom_cells[f.phantom.goal] = true
		if f._phantom_chest_cell.x >= 0:
			phantom_cells[f._phantom_chest_cell] = true
	var gimmick_blocked := {}
	if f.area != null:
		for g: Gimmick in f.area.gimmicks:
			if not f.run.is_gimmick_open(g.id) and g.kind in [Gimmick.Kind.CRYSTAL, Gimmick.Kind.PILLAR, Gimmick.Kind.TARGET, Gimmick.Kind.TREE, Gimmick.Kind.ARCH]:
				for gc in (g.guard if g.kind == Gimmick.Kind.ARCH else g.cells + g.guard):
					gimmick_blocked[gc] = true
	var combined_blocked := phantom_cells.duplicate()
	for gc in gimmick_blocked:
		combined_blocked[gc] = true
	var target_pos: Vector2 = aim["point"] if e == null else e.walker.pos
	var raw_c := Hook.ledge(f.map, mv.pos, mv.height, target_pos)
	var c := Hook.ledge(f.map, mv.pos, mv.height, target_pos, combined_blocked)
	var reach_2d := Hook.open_region(f.map, mv.cell(), gimmick_blocked)
	var region_ok := c.x >= 0 and reach_2d.has(c) and not Shrine.is_shrine(f.area.id)
	if not region_ok:
		var msg := "かからない"
		if raw_c.x >= 0:
			if Shrine.is_shrine(f.area.id):
				msg = "祠の石には かからない"
			elif phantom_cells.has(raw_c):
				msg = "記憶の場所へは飛べない"
			else:
				msg = "川や仕掛けは越えられない"
		f._popup_text(aim["point"], int(aim["level"]), msg, Color("b0b8c8"))
		Sfx.play("miss")
		return false
	f.hook.use()
	Sfx.play("hook")
	f._hook_pull = {"from": mv.pos, "h0": mv.height, "to": c, "t": 0.0}
	f.player.controllable = false
	f.bow.cancel()
	return true

static func step_hook(f, delta: float) -> void:
	if f._hook_pull.is_empty():
		return
	var mv: PlayerMover = f.player.mover
	f._hook_pull["t"] += delta
	var wind: bool = f._hook_pull.has("wind")  # 風の輪（祠）で飛んでいる
	var k := clampf(f._hook_pull["t"] / (f._hook_pull["wind"] if wind else Hook.PULL_TIME), 0.0, 1.0)
	var to_pos := HeightMap.cell_center(f._hook_pull["to"])
	var h0: int = f._hook_pull["h0"]
	var h1: int = f.map.get_height(f._hook_pull["to"])
	mv.pos = (f._hook_pull["from"] as Vector2).lerp(to_pos, k)
	f.player.lift_px = (h1 - h0) * StackSprite.LEVEL_PX * k + sin(k * PI) * (22.0 if wind else 6.0)
	if not wind:
		f.hook_rope.show_rope(mv.pos, (h0 * StackSprite.LEVEL_PX) + f.player.lift_px + 8.0, to_pos, h1 * StackSprite.LEVEL_PX, 0.05)
	if k >= 1.0:
		mv.place(f._hook_pull["to"])
		mv.fell = f.map.is_pit(mv.cell())  # 飛んでいる間に、ボスの開けた奈落が着く所に開いた
		f.player.lift_px = 0.0
		f._hook_pull = {}
		if f.area_state.result == AreaState.Result.PLAYING and not f.is_switching() and (f.dialogue == null or not f.dialogue.is_open()):
			f.player.controllable = true
		Sfx.play("land")

static func place_boulders(f, info: Dictionary) -> void:
	f.boulders.clear()
	if f.area.open_flat or not f.area.bosses.is_empty() or f.area.enemies.is_empty():
		return
	var reach := FieldStory.reachable_cells(f, info)
	var avoid := FieldStory.story_avoid(f, info)
	for y in f.map.size.y:
		for x in f.map.size.x:
			var c := Vector2i(x, y)
			if not reach.has(c):
				avoid[c] = true
	for m in f.area.merchants:
		for dy in range(-2, 3):
			for dx in range(-2, 3):
				avoid[m[0] + Vector2i(dx, dy)] = true
	var count := clampi(f.map.size.x * f.map.size.y / BOULDER_CELLS, 1, 3)
	for c in Boulder.spots(f.map, avoid, count, hash(f.area.id)):
		add_boulder(f, c)

static func add_boulder(f, c: Vector2i) -> Boulder:
	var b := Boulder.new(f.map, c)
	var s: StackSprite = f._marker(c, Props.boulder(), 2)
	s.sort_map = f.map
	f.boulders.append([b, s, 0.0])
	return b

static func boulder_here(f) -> Boulder:
	var mv: PlayerMover = f.player.mover
	var best: Boulder = null
	var best_d := BOULDER_REACH
	for r in f.boulders:
		var b: Boulder = r[0]
		if not b.resting() or b.height != mv.height:
			continue
		var d: float = mv.pos.distance_to(b.pos)
		if d < best_d:
			best = b
			best_d = d
	return best

static func push_boulder(f, b: Boulder, d: Vector2) -> bool:
	if not b.push(d):
		f._popup_text(b.pos, b.height, "動かない", Color("b0b8c8"))
		return false
	Sfx.play("rumble", b.pos)
	f.camera.shake(1.0)
	return true

static func hit_boulders(f, point: Vector2, h: int, radius: float, from: Vector2) -> void:
	for r in f.boulders:
		var b: Boulder = r[0]
		if b.resting() and absi(b.height - h) <= 1 and b.pos.distance_to(point) < radius + Boulder.RADIUS * 0.5:
			push_boulder(f, b, b.pos - from)

static func step_boulders(f, delta: float) -> void:
	for i in range(f.boulders.size() - 1, -1, -1):
		var r = f.boulders[i]
		var b: Boulder = r[0]
		var s = r[1]
		if not b.rolling():
			continue
		var before := b.height
		var was := b.pos
		var ev := b.update(delta)
		if is_instance_valid(s) and b.pos != was:
			s.set_meta("rolled", s.get_meta("rolled", 0.0) + b.pos.distance_to(was))
			s.turn = b.dir.angle() - PI / 2
			s.always_redraw = true
			s.set_model(Props.boulder(s.get_meta("rolled")))
		match ev:
			"drop":
				r[2] = float(before - b.height) * StackSprite.LEVEL_PX
				f.camera.shake(1.5)
				Sfx.play("land", b.pos, -2.0)
			"crash":
				boulder_crash(f, b)
			"fall", "sink":
				Sfx.play("splash" if ev == "sink" else "fall", b.pos)
		r[2] = maxf(0.0, r[2] - delta * 220.0)
		if is_instance_valid(s):
			s.world_pos = b.pos
			s.base_height = b.height
			s.lift_px = r[2] + absf(sin(b.pos.x * 0.4 + b.pos.y * 0.4)) * 1.2
		if b.state == Boulder.State.GONE:
			if is_instance_valid(s):
				s.queue_free()
			f.boulders.remove_at(i)
			continue
		boulder_hits(f, b)

static func boulder_hits(f, b: Boulder) -> void:
	var tgts: Array = f.targets()
	for e in tgts:
		if not is_instance_valid(e) or not e.walker.alive or e.walker.flying or e.walker.height != b.height:
			continue
		if e.walker.pos.distance_to(b.pos) > Boulder.RADIUS + f.body_extra(e) or not b.can_hit(e.get_instance_id()):
			continue
		var dmg := b.damage_to(e.walker.max_hp, e is Boss)
		if Charms.has(f.run.inventory, Charms.GLOVES):
			dmg = ceili(dmg * Charms.GLOVES_MULT)
		var col := Color("ffb347") if b.fallen > 0 else Color.WHITE
		if b.fallen > 0:
			f._popup_text(e.walker.pos, e.walker.height + 3, "岩が %d段 落ちた！" % b.fallen, Color("ffd54a"))
		f.damage_target(e, dmg, b.pos - b.dir * 12.0, "", col, "boulder", Boulder.KNOCK)
		f.camera.shake(2.0)
	var mv: PlayerMover = f.player.mover
	if f.area_state.result == AreaState.Result.PLAYING and mv.height == b.height and mv.pos.distance_to(b.pos) < Boulder.RADIUS \
			and b.can_hit("player"):
		f.hurt_player(b.player_damage())

static func boulder_crash(f, b: Boulder) -> void:
	f.camera.shake(3.0)
	Sfx.play("break", b.pos)
	var dust := ImpactDust.new()
	dust.setup(f.camera, b.pos, b.height, 5)
	f._area_root.add_child(dust)
	var at := HeightMap.cell_center(b.crash_cell)
	for g in f._closed_gimmicks():
		if g.kind == Gimmick.Kind.CRACK and g.cells.has(b.crash_cell):
			f.try_open_gimmick(g)
		elif g.kind in [Gimmick.Kind.PILLAR, Gimmick.Kind.GAZE] and g.trigger.has(b.crash_cell):
			f.try_open_gimmick(g)
		elif g.by_bomb(at, 10.0):
			f.try_open_gimmick(g)
