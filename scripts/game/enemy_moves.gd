class_name EnemyMoves
extends RefCounted
## 敵ごとの特技の選び方（_think）と、ため・突進（step_act / after_act / appear_behind）。
## Enemy が状態を持ち、ここは判断と動きだけをまとめる。

static func step_act(e, delta: float, alive_target: bool) -> void:
	if e._act_wind > 0.0:
		e._act_wind -= delta
		if e._act_wind <= 0.0:
			var sfx_name := "dash"
			var atk_kind := "charge"
			if e._act == "spin":
				sfx_name = "spin"
				atk_kind = "spin"
			elif e._act == "sweep":
				sfx_name = "thrust"
				atk_kind = "sweep"
			elif e._act in ["combo", "lunge"]:
				sfx_name = "enemy_swing"
				atk_kind = "swing"
			elif e._act in ["counter", "bash", "horn", "shove"]:
				sfx_name = "enemy_swing"
				atk_kind = "thrust"
			elif e._act == "leap":
				sfx_name = "bite" if e.kind == EnemyKind.Kind.WOLF else "enemy_jump"
				atk_kind = "bite"
			elif e._act == "howl":
				atk_kind = "howl"
			elif e._act_lift > 0.0:
				sfx_name = "enemy_jump"
				atk_kind = "pounce"
			if e._act != "howl" and e._act != "shadow_step":
				Sfx.play(sfx_name, e.walker.pos, -2.0, 0.1)
			if e._act != "dodge" and e._act != "fade_back" and e._act != "shadow_step":
				e._play_atk(atk_kind, maxf(0.22, e._act_len), e._act_dir)
		return
	e._act_t -= delta
	e.walker.dir = e._act_dir
	e.walker.speed_mult = EnemyKind.speed_mult(e.kind) * e._act_speed
	var before: Vector2 = e.walker.pos
	if e._act_speed > 0.0:
		e.walker.step(delta)
	if e._act_r > 0.0 and not e._act_hit and alive_target and e._reaches(e._act_r):
		e._act_hit = true
		e.melee_hit.emit()
	var bumped: bool = e._act_speed > 0.0 and e.walker.pos.distance_to(before) < 0.01
	if e._act_t <= 0.0 or bumped:
		var was: String = e._act
		e._end_act()
		after_act(e, was, bumped)

## 技のあと（続けて動く・ひっくり返る）。
static func after_act(e, was: String, bumped: bool) -> void:
	match was:
		"roll":
			if bumped:
				e.flipped = 1.6  # 壁にぶつかってひっくり返る
				Sfx.play("land", e.walker.pos)
		"ram":
			if bumped:
				e.stunned = 1.6  # 岩ヤギが壁や崖にぶつかって目を回す
				Sfx.play("land", e.walker.pos)
		"lunge", "combo":
			if e.kind == EnemyKind.Kind.MELEE and randf() < 0.5:
				e._retreat = 0.35
		"leap":
			if e.kind == EnemyKind.Kind.WOLF:
				e._retreat = 0.5  # 噛んだら離れて、また回る
		"shadow_step":
			e.lunge_phase = 1
			e._lunge_time = e.POUNCE_WINDUP * 0.5
			e._lunge_dir = e._to_target().normalized()

## 主人公の背中（向きの反対）の dist px 先へ消えて現れる。現れたら true。
static func appear_behind(e, dist: float) -> bool:
	var back: Vector2 = -e.target.mover.facing.normalized()
	for k in [0.0, 0.6, -0.6, 1.2, -1.2]:
		var at: Vector2 = e.target.mover.pos + back.rotated(k) * dist
		var c := HeightMap.world_to_cell(at)
		if not e._open(c) or absi(e.walker.map.get_height(c) - e.target.mover.height) > 1:
			continue
		e.walker.pos = at
		e.walker.height = e.walker.map.get_height(c)
		e._hit_flash = 0.2
		Sfx.play("teleport", at, -6.0)
		e._note("behind")
		return true
	return false

## 技を選ぶ。始めたら true（このフレームはふだんの動きをしない）。
static func think(e, delta: float) -> bool:
	var to: Vector2 = e._to_target()
	var d := to.length()
	var same: bool = absi(e.target.mover.height - e.walker.height) <= 1 and Damage.can_hit(e.walker.height, e.target.mover.height)
	match e.kind:
		EnemyKind.Kind.MELEE:
			if e._dodge_cd <= 0.0 and e.field != null and e.field.has_method("incoming_arrow"):
				var land: Vector2 = e.field.incoming_arrow(e.walker.pos, 14.0)
				if land != Vector2.INF:
					e._dodge_cd = 1.4
					if randf() < 0.75:
						var away: Vector2 = (e.walker.pos - land)
						var side := to.normalized().orthogonal()
						if away.length() > 0.1 and side.dot(away) < 0.0:
							side = -side
						e._start_act("dodge", 0.0, 0.25, 3.2, side)
						return true
			if e._skill_cd <= 0.0 and same and d > 22.0 and d < 52.0 and e._retreat <= 0.0:
				e._skill_cd = 2.2
				e._start_act("lunge", 0.35, 0.3, 3.6, e._lead(0.45) - e.walker.pos, 13.0, 6.0)
				return true
			if e._skill_cd <= 0.0 and same and d > 64.0 and d < 130.0:
				e._skill_cd = 2.8
				e._hit_flash = 0.15
				e._shoot_at(e._lead(d / 110.0), 110.0)  # ナイフを投げる
				e._note("knife")
				return false
		EnemyKind.Kind.SHOOTER:
			if e._skill_cd <= 0.0 and d < 22.0:
				e._skill_cd = 3.0
				e._start_act("leap_back", 0.05, 0.3, 3.5, -to, 0.0, 8.0)
				return true
		EnemyKind.Kind.SHIELD:
			var front: bool = e.face.normalized().dot(to.normalized()) > 0.7
			if e._skill_cd <= 0.0 and same and front and d < 30.0 and d > 10.0:
				e._skill_cd = 2.6
				e._start_act("bash", 0.4, 0.25, 3.5, to, 14.0)
				return true
		EnemyKind.Kind.SHADOW:
			if e._skill_cd <= 0.0 and d > 34.0 and d < 96.0 and e.lunge_phase == 0:
				e._skill_cd = 5.0
				if appear_behind(e, 26.0):
					e._start_act("shadow_step", 0.0, 0.01, 0.0, e._to_target())
					return true
		EnemyKind.Kind.FLYER, EnemyKind.Kind.WASP:
			if e.kind == EnemyKind.Kind.WASP and e._skill_cd <= 0.0 and d > 40.0 and d < 110.0 and e.lunge_phase == 0:
				e._skill_cd = 2.6
				e._hit_flash = 0.12
				e._shoot_at(e._lead(d / 95.0), 95.0)  # 針を飛ばす
				e._note("sting")
		EnemyKind.Kind.BOMBER:
			if e._skill_cd <= 0.0 and same and d > 20.0 and d < 56.0:
				e._skill_cd = 3.0
				e._start_act("rush", 0.25, 0.45, 3.0, e._lead(0.4) - e.walker.pos)
				return true
		EnemyKind.Kind.GHOST:
			if not e.faded and e._skill_cd <= 0.0 and d > 30.0 and d < 110.0:
				e._skill_cd = 3.5
				e._hit_flash = 0.15
				e._shoot_at(e._lead(d / 50.0), 50.0)  # のろいの弾
				e._note("curse")
		EnemyKind.Kind.SPEAR:
			if e._skill_cd <= 0.0 and same and d < 15.0 and e.lunge_phase == 0:
				e._skill_cd = 2.5
				e._start_act("sweep", 0.45, 0.05, 0.0, to, 24.0)
				return true
		EnemyKind.Kind.LOBBER:
			if e._skill_cd <= 0.0 and same and d < 18.0:
				e._skill_cd = 2.5
				e._start_act("shove", 0.3, 0.15, 2.5, to, 14.0)
				return true
		EnemyKind.Kind.MAGE:
			if e._skill_cd <= 0.0 and d < 34.0:
				e._skill_cd = 4.0
				for i in 8:
					var b := Bullet.new()
					b.aim(e.walker.pos, e.walker.height, e.walker.pos + Vector2.from_angle(i * TAU / 8.0) * 40.0, e.walker.height, 55.0)
					b.damage = e.attack
					e.shot.emit(b)
				e._note("nova")
				e._play_atk("cast", 0.28, to)
				e._blink = 0.7  # まわりに撃って消える
				e._phase_t = 0.0
				return true
			if e._summons_left > 0 and e._phase_t >= e.MAGE_BLINK * 0.8 and d < 110.0 and randf() < (1.0 - pow(0.55, delta)):
				e._summons_left -= 1
				e.summon.emit(EnemyKind.Kind.WEAK, e.walker.pos + Vector2.from_angle(randf() * TAU) * 18.0)
				e._note("summon")
		EnemyKind.Kind.BEETLE:
			var lined := absf(to.x) < 8.0 or absf(to.y) < 8.0
			if e._skill_cd <= 0.0 and same and lined and d > 24.0 and d < 90.0:
				e._skill_cd = 3.5
				var dir := Vector2(signf(to.x), 0) if absf(to.x) > absf(to.y) else Vector2(0, signf(to.y))
				if dir == Vector2.ZERO:
					dir = Vector2.DOWN
				e._start_act("roll", 0.5, 0.9, 3.2, dir, 12.0)
				return true
			if e._skill_cd <= 0.0 and same and d < 18.0:
				e._skill_cd = 2.0
				e._start_act("horn", 0.35, 0.15, 2.5, to, 14.0)
				return true
		EnemyKind.Kind.MIMIC:
			if e._skill_cd <= 0.0 and same and d > 24.0 and d < 60.0:
				e._skill_cd = 2.5
				e._start_act("leap", 0.35, 0.45, 3.2, e._lead(0.4) - e.walker.pos, 14.0, 14.0)
				return true
			if e._skill_cd <= 0.0 and d > 64.0 and d < 120.0:
				e._skill_cd = 3.0
				for a in [-0.35, 0.0, 0.35]:
					e._shoot_at(e.walker.pos + to.rotated(a), 60.0)  # 金貨を吐く
				e._note("coins")
		EnemyKind.Kind.WOLF:
			if not e._howled and d < e.walker.chase_range:
				e._howled = true
				e._howl()
				e._start_act("howl", 0.45, 0.05, 0.0, to)
				return true
			if e._skill_cd <= 0.0 and same and d > 22.0 and d < 64.0 and e._retreat <= 0.0:
				e._skill_cd = randf_range(1.6, 2.4)
				e._start_act("leap", 0.3, 0.32, 3.8, e._lead(0.4) - e.walker.pos, 13.0, 7.0)
				return true
		EnemyKind.Kind.GAZER:
			if e._skill_cd <= 0.0 and same and d < 22.0:
				e._skill_cd = 2.2
				e._start_act("shove", 0.45, 0.2, 2.6, to, 15.0)  # 体ごと倒れこむ
				return true
		EnemyKind.Kind.GOAT:
			var dh: int = e.walker.height - e.target.mover.height
			if e._skill_cd <= 0.0 and dh >= 0 and dh <= 2 and d > 20.0 and d < 84.0:
				e._skill_cd = 2.8
				e._start_act("ram", 0.55, 0.5, 3.6, e._lead(0.35) - e.walker.pos, 14.0, 6.0 + dh * 4.0)
				return true
		EnemyKind.Kind.DARK_KNIGHT:
			if e._skill_cd <= 0.0 and same and d < 18.0:
				e._skill_cd = 2.6
				e._start_act("spin", 0.5, 0.05, 0.0, to, 24.0)  # 回転斬り（しゃがんでも当たる。離れてよける）
				return true
			if e._skill_cd <= 0.0 and same and d > 40.0 and d < 84.0:
				e._skill_cd = 3.0
				e._start_act("charge", 0.55, 0.45, 3.4, e._lead(0.3) - e.walker.pos, 15.0)
				return true
			if e._skill_cd <= 0.0 and d >= 84.0 and d < 170.0:
				e._skill_cd = 3.2
				e._hit_flash = 0.2
				var aim: Vector2 = e._lead(d / 70.0) - e.walker.pos
				for a in [-0.3, 0.0, 0.3]:
					e._shoot_at(e.walker.pos + aim.rotated(a), 70.0)  # 剣の衝撃波（離れて弓で撃つ相手に）
				e._note("wave")
	return false
