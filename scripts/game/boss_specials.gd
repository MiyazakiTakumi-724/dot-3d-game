class_name BossSpecials
extends RefCounted
## ボス11体の大技・遠距離お仕置き（_punish_far / _special_move と各固有技）。
## 状態・進行タイマーは Boss（b）が保持し、ここは各ボスの攻撃パターンのみをまとめる。

const GUARD_BEAM := Color(0.55, 0.85, 1.0)  ## らせん塔の番人の光線の色

static func special_move(b, p: Player) -> void:
	match b.group:
		"岩転がしの巨人": sp_giant(b, p)
		"草むらの大蛇": sp_snake(b, p)
		"満ち引きする溶岩": sp_lava(b, p)
		"廃城の主", "闇の王": sp_knight(b, p)
		"岩窟のぬし": sp_golem(b, p)
		"溶岩洞のぬし": sp_salamander(b, p)
		"双子": sp_twin(b, p)
		"らせん塔の番人": sp_guardian(b, p)
		"ブライト": sp_bright(b, p)
		"女王蜂": sp_queen(b, p)
		"宝箱の王": sp_chest(b, p)

## 離れたままでいると、詰めてくる（弓で逃げながら撃ち続けるだけでは勝てない）。
static func punish_far(b, p: Player) -> void:
	b.specials_used.append("punish")
	match b.group:
		"岩転がしの巨人":
			b._telegraph(0.5, b._rain_around.bind(p, 8, 40.0, Props.crack_rock()))
			b._later(1.0, func(): quake_at(b, p))
		"草むらの大蛇":
			start_burrow(b, p)
		"満ち引きする溶岩":
			lava_wave(b, p)
			for i in 3:
				b._later(i * 0.5, b._strike_on.bind(p, 0.8, 11.0, Props.flame(i % 3)))
		"廃城の主", "闇の王":
			b._telegraph(0.4, b._leap_at.bind(p, 0.6, "ring"))
		"岩窟のぬし":
			b._telegraph(0.6, func(): golem_roll(b, p))
		"溶岩洞のぬし":
			b._telegraph(0.35, b._leap_at.bind(p, 0.5, "fire"))
		"双子":
			b._telegraph(0.35, func(): lunge_at(b, p))
		"らせん塔の番人":
			gears(b, p)
			b._later(0.4, b._ring.bind(12, 55.0, randf() * TAU))
		"ブライト":
			b._blink_near(p)
			b._later(0.4, b._fan.bind(p, 80.0, 5, 0.2))
		"女王蜂":
			b._telegraph(0.35, func(): queen_dive(b, p, 0))
		"宝箱の王":
			coin_rain(b, p)
			b._later(0.3, func(): chest_dash(b, p))

# ---------------------------------------------------------------- 高い所の主人公への技（2026-12-26、BossHigh）

## 山なりに投げる。今いる所と、進む先を交互に狙う。
static func high_lob(b, p: Player) -> void:
	b._lobs_done += 1
	var at: Vector2 = p.mover.pos if b._lobs_done % 2 == 1 else b._lead(p, BossHigh.LOB_TIME * 0.8)
	var model := Props.gear() if b.group == "らせん塔の番人" else Props.flame(b._lobs_done % 3)
	b._play_atk("cast", 0.3, p.mover.pos - b.walker.pos)
	b.field.boss_lob(b.walker.pos, b.walker.height, at, BossHigh.LOB_TIME, BossHigh.LOB_RADIUS, b.attack, model)

## 居座られた：足場か居場所を取る。
static func high_reach(b, p: Player) -> void:
	match b.group:
		"満ち引きする溶岩":
			b.specials_used.append("sink")
			_tell(b, "足場がひび割れて沈む！\n別の高い所へ移ろう")
			b._play_atk("cast", 0.4, p.mover.pos - b.walker.pos)
			b.field.boss_sink(p.mover.cell(), b.walker.height, b.attack)
		"らせん塔の番人", "宝箱の王":
			var chest: bool = b.group == "宝箱の王"
			var c := BossHigh.hop_cell(b.walker.map, p.mover.cell(), b.walker.forbidden, 1 if chest else BossHigh.HOP_NEAR)
			if c.x == -9999:
				return
			b.specials_used.append("hop_up")
			b.open_time = maxf(b.open_time, 1.4) if chest else 0.0
			b._telegraph(0.5, b._leap.bind(HeightMap.cell_center(c), 0.7, "bite" if chest else "slam"))

static func _tell(b, text: String) -> void:
	if not b._perch_told and b.field._notice_time <= 0.0:
		b._perch_told = true
		b.field.notice(text, 2.5, Notices.Kind.BAND)

static func quake_at(b, p: Player) -> void:
	b._boom(3.0)
	b.field.boss_pits(b._quake_cells(p), b.PIT_WARN, b.PIT_OPEN - 1.0)

static func sp_giant(b, p: Player) -> void:
	if b._left_home:
		b._left_home = false
		b._choose(["go_home"])
		b._telegraph(0.4, b._leap_home.bind(0.8))
		return
	var opts := ["rock_rain", "volley", "shock_ring"]
	if b.phase == 2:
		opts.append("leap_down")
	match b._choose(opts):
		"rock_rain":
			b._telegraph(0.6, b._rain_around.bind(p, 6 if b.phase == 1 else 9, 34.0, Props.crack_rock()))
		"volley":
			b._tele = 0.4
			for i in 3:
				b._later(0.4 + i * 0.35, b._aimed_shot.bind(p, 0.6, 72.0))
		"shock_ring":
			b._telegraph(0.7, func(): giant_ring(b))
		"leap_down":
			b._left_home = true
			b._telegraph(0.6, b._leap_at.bind(p, 0.8, "slam"))
			b._later(6.0, b._leap_home.bind(0.8))

static func giant_ring(b) -> void:
	b._boom(3.5)
	b._ring_wave(b.walker.pos, [32.0, 48.0, 64.0, 80.0], 14, randf() * TAU, 0.5, 0.3)

static func sp_snake(b, p: Player) -> void:
	var opts := ["double_lunge", "coil", "spit"]
	if b.phase == 2:
		opts.append("tail_combo")
	match b._choose(opts):
		"double_lunge":
			b._telegraph(0.4, func(): lunge_at(b, p))
			b._later(1.2, func(): lunge_at(b, p))
		"coil":
			b._orbit(1.6, func(): lunge_at(b, p))
		"spit":
			b._tele = 0.4
			for i in 3:
				b._later(0.4 + i * 0.25, b._strike_on.bind(p, 0.9, 11.0, Props.rain_ring(11.0)))
		"tail_combo":
			b._telegraph(0.5, b._sweep.bind(26.0))
			b._later(1.0, b._sweep.bind(30.0))
			b._later(1.5, b._sweep.bind(36.0))

static func lunge_at(b, p: Player) -> void:
	b._dash_dir = (p.mover.pos - b.walker.pos).normalized()
	b._dash_time = 0.45

static func start_burrow(b, p: Player) -> void:
	b.specials_used.append("burrow")
	b.burrow = 1.6
	b._burrow_spot = p.mover.pos
	b._burrow_mark = b.field.effect_at(Props.aim_shadow(), b._burrow_spot, p.mover.height, 1.6)
	b._burrow_mark.set_meta("steady", true)

static func sp_lava(b, p: Player) -> void:
	var opts := ["spiral", "lava_hand", "eruption"]
	if b.phase == 2:
		opts.append("bombers")
	match b._choose(opts):
		"spiral":
			b._tele = 0.5
			var base := randf() * TAU
			var arms := 1 if b.phase == 1 else 2
			for i in 16:
				for a in arms:
					b._later(0.5 + i * 0.09, b._shoot_dir.bind(base + i * 0.4 + a * PI, 60.0))
		"lava_hand":
			for i in 3:
				b._later(i * 0.5, b._strike_on.bind(p, 0.8, 11.0, Props.flame(i % 3)))
		"eruption":
			for i in 8:
				var at: Vector2 = b._home + Vector2.from_angle(i * TAU / 8.0 + randf() * 0.4) * randf_range(30.0, 90.0)
				b._strike(at, randf_range(0.9, 1.5), 11.0, Props.flame(i % 3))
		"bombers":
			b._call_minions(EnemyKind.Kind.BOMBER, 2)

static func lava_wave(b, p: Player) -> void:
	b._moves += 1
	var horizontal: bool = b._moves % 2 == 0
	var map: HeightMap = b.walker.map
	var far := Vector2(map.size.x * HeightMap.CELL_PX - 4.0, p.mover.pos.y) if horizontal else Vector2(p.mover.pos.x, map.size.y * HeightMap.CELL_PX - 4.0)
	b.field.boss_roll(far, Vector2(-1, 0) if horizontal else Vector2(0, -1), b.attack, Props.flame(2))

static func sp_knight(b, p: Player) -> void:
	var opts := ["combo", "leap_slash", "wave5"]
	if b.phase == 2:
		opts.append("swords")
	if b.group == "闇の王":
		opts.append_array(["dark_ring", "blink_slash"])
	match b._choose(opts):
		"combo":
			b._telegraph(0.45, b._sweep.bind(34.0, true))
			b._later(0.5, b._rush_at.bind(p, 0.18, 3.5))
			b._later(0.85, b._sweep.bind(34.0, true))
			b._later(1.25, func(): thrust(b, p))
		"leap_slash":
			b._telegraph(0.5, b._leap_at.bind(p, 0.6, "ring"))
		"wave5":
			b._telegraph(0.5, b._fan.bind(p, 65.0, 5, 0.25))
		"swords":
			var c := p.mover.pos
			for k in 4:
				b._strike(c + Vector2.from_angle(k * PI / 2.0 + PI / 4.0) * 22.0, 0.9, 9.0, Props.dark_pillar())
			b._strike(c, 1.3, 10.0, Props.dark_pillar())
		"dark_ring":
			b._telegraph(0.5, b._ring.bind(12, 60.0, randf() * TAU))
			b._later(1.0, b._ring.bind(12, 60.0, randf() * TAU))
		"blink_slash":
			b._telegraph(0.35, b._blink_near.bind(p))
			b._later(0.75, b._sweep.bind(34.0, true))

static func thrust(b, p: Player) -> void:
	b._strike_line(b.walker.pos, p.mover.pos - b.walker.pos, 4, 14.0, 0.25, 0.06, 8.0, Props.rain_ring(8.0))

static func sp_golem(b, p: Player) -> void:
	var opts := ["boulder_toss", "cage", "shoulder"]
	if b.phase == 2:
		opts.append("leap_quake")
	match b._choose(opts):
		"boulder_toss":
			b._telegraph(0.6, func(): boulders(b, p))
		"cage":
			b._telegraph(0.5, func(): cage(b, p))
		"shoulder":
			b._telegraph(0.5, b._rush_at.bind(p, 0.5, 4.0))
		"leap_quake":
			b._telegraph(0.6, b._leap_at.bind(p, 0.8, "quake"))

static func boulders(b, p: Player) -> void:
	var c: Vector2 = b._lead(p, 1.0)
	var side: Vector2 = (c - b.walker.pos).normalized().orthogonal() * 22.0
	for off in [Vector2.ZERO, side, -side]:
		b._strike(c + off, 1.2, 12.0, Props.crack_rock())

static func cage(b, p: Player) -> void:
	var c := p.mover.pos
	var gap := randf() * TAU
	var radii := [36.0, 24.0, 12.0]
	for j in radii.size():
		var r: float = radii[j]
		var count: int = [10, 7, 4][j]
		for i in count:
			var a: float = i * TAU / count
			if j < 2 and absf(wrapf(a - gap, -PI, PI)) < 0.5:
				continue
			b._strike(c + Vector2.from_angle(a) * r, 1.0 + j * 0.4, 9.0, Props.crack_rock())

static func golem_roll(b, p: Player) -> void:
	var d: Vector2 = p.mover.pos - b.walker.pos
	b._dash_dir = Vector2(signf(d.x), 0) if absf(d.x) > absf(d.y) else Vector2(0, signf(d.y))
	if b._dash_dir == Vector2.ZERO:
		b._dash_dir = Vector2.DOWN
	b._dash_time = 2.0
	b._wind_kind = "rolling"

static func sp_salamander(b, p: Player) -> void:
	match b._choose(["flamethrower", "fire_line", "tail_spin", "leap"]):
		"flamethrower":
			b._tele = 0.4
			var base: float = (p.mover.pos - b.walker.pos).angle()
			for i in 12:
				b._later(0.4 + i * 0.1, b._shoot_dir.bind(base - 0.6 + i * 0.11, 85.0))
		"fire_line":
			var d: Vector2 = (p.mover.pos - b.walker.pos).normalized()
			for k in range(1, 9):
				b._later(k * 0.08, b._fire_at.bind(b.walker.pos + d * k * 12.0))
		"tail_spin":
			b._telegraph(0.6, b._sweep.bind(30.0))
			b._later(0.65, b._ring.bind(8, 60.0, randf() * TAU))
		"leap":
			b._telegraph(0.35, b._leap_at.bind(p, 0.5, "fire"))

static func sp_twin(b, p: Player) -> void:
	if b.hider and not b.enraged:
		b._choose(["ring6"])
		b._telegraph(0.4, b._ring.bind(6, 65.0, (p.mover.pos - b.walker.pos).angle()))
		b._later(0.9, b._ring.bind(6, 65.0, (p.mover.pos - b.walker.pos).angle() + PI / 6.0))
		return
	match b._choose(["double_charge", "ring6", "flank"]):
		"double_charge":
			b._telegraph(0.4, func(): lunge_at(b, p))
			b._later(1.2, func(): lunge_at(b, p))
		"ring6":
			b._telegraph(0.4, b._ring.bind(6, 65.0, 0.0))
			b._later(0.9, b._ring.bind(6, 65.0, PI / 6.0))
		"flank":
			var other: Vector2 = b.partner.walker.pos if b.partner != null and is_instance_valid(b.partner) else b.walker.pos
			var away := (p.mover.pos - other)
			away = away.normalized() if away.length() > 0.1 else Vector2.RIGHT
			b._telegraph(0.3, b._leap.bind(p.mover.pos + away * 36.0, 0.5, "ring"))

static func sp_guardian(b, p: Player) -> void:
	var opts := ["laser", "gears", "ring12"]
	if b.phase == 2:
		opts.append("double_laser")
	match b._choose(opts):
		"laser", "double_laser":
			b._tele = 0.6
			var beams := 2 if b._last_special == "double_laser" else 1
			for k in 8:
				for bm in beams:
					var angle: float = b._turn + k * 0.3 * b._spin + bm * PI
					b._later(0.6 + k * 0.15, func(): beam(b, angle, 0.45))
		"gears":
			gears(b, p)
		"ring12":
			b._telegraph(0.4, b._ring.bind(12, 55.0, randf() * TAU))
			b._later(1.0, b._ring.bind(12, 55.0, randf() * TAU))

static func beam(b, angle: float, delay: float) -> void:
	b._strike_line(b.walker.pos, Vector2.from_angle(angle), 5, HeightMap.CELL_PX, delay, 0.0, 8.0, Props.light_beam(GUARD_BEAM))

static func gears(b, p: Player) -> void:
	b.field.boss_roll(Vector2(4.0, p.mover.pos.y), Vector2(1, 0), b.attack)
	b.field.boss_roll(Vector2(p.mover.pos.x, 4.0), Vector2(0, 1), b.attack)

static func sp_bright(b, p: Player) -> void:
	var opts := ["light_ring", "homing", "dark_hands", "blink"]
	if b.phase == 2:
		opts.append("star")
	match b._choose(opts):
		"light_ring":
			b._telegraph(0.5, b._ring.bind(16, 50.0, 0.0))
			b._later(1.0, b._ring.bind(16, 50.0, TAU / 32.0))
		"homing":
			for i in 5:
				b._later(i * 0.25, b._aimed_shot.bind(p, 0.4, 85.0))
		"dark_hands":
			for i in 3:
				b._later(i * 0.5, b._strike_on.bind(p, 0.8, 11.0, Props.dark_pillar()))
		"blink":
			b._blink_near(p)
			b._later(0.4, b._fan.bind(p, 80.0, 5, 0.2))
		"star":
			for k in 8:
				b._strike_line(b.walker.pos, Vector2.from_angle(k * TAU / 8.0 + randf() * 0.2), 5, 14.0, 0.6, 0.12, 8.0, Props.light_beam())

static func sp_queen(b, p: Player) -> void:
	var opts := ["dive", "sting_rain", "spiral"]
	if b.phase == 2:
		opts.append_array(["triple_dive", "guards"])
	match b._choose(opts):
		"dive":
			b._telegraph(0.4, func(): queen_dive(b, p, 0))
		"triple_dive":
			b._telegraph(0.4, func(): queen_dive(b, p, 2))
		"sting_rain":
			b._tele = 0.3
			b._rain_around(p, 6, 30.0, Props.rain_ring(10.0))
		"spiral":
			b._tele = 0.3
			var base := randf() * TAU
			for i in 12:
				b._later(0.3 + i * 0.1, b._shoot_dir.bind(base + i * 0.52, 65.0))
		"guards":
			b._call_minions(EnemyKind.Kind.WASP, 2)

static func queen_dive(b, p: Player, more: int) -> void:
	b._dives_left = more
	b._dash_dir = (b._lead(p, 0.3) - b.walker.pos).normalized()
	b._dash_time = 0.6
	b._wind_kind = "diving"

static func sp_chest(b, p: Player) -> void:
	var opts := ["coin_rain", "chest_dash", "shuffle"]
	if b.phase == 2:
		opts.append("fake_spit")
	match b._choose(opts):
		"coin_rain":
			coin_rain(b, p)
		"chest_dash":
			chest_dash(b, p)
		"shuffle":
			b._shuffle = 0.0
		"fake_spit":
			b.open_time = maxf(b.open_time, 0.6)
			for d in b.decoys:
				if is_instance_valid(d) and d.walker.alive:
					var bullet := Bullet.new()
					bullet.aim(d.walker.pos, d.walker.height, p.mover.pos, p.mover.height, 55.0)
					bullet.damage = b.attack
					b.field.boss_shot(bullet)

static func coin_rain(b, p: Player) -> void:
	b.open_time = maxf(b.open_time, 0.8)
	b._rain_around(p, 7, 32.0, Props.pickup("money"))

static func chest_dash(b, p: Player) -> void:
	b.open_time = maxf(b.open_time, 1.2)
	b._telegraph(0.35, b._rush_at.bind(p, 0.6, 4.0))
