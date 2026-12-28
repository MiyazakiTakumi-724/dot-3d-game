class_name Boss
extends StackSprite
## ボス（2026-11-25 の設計 5章。夜に作り直した：balance-pass 5章）。名前で戦い方が変わる。数値は BossKind。
## 近づくと動き出す（wake）。倒したボスは戻らない（field.gd が RunState.on_boss_killed で覚える）。死んだら体力が戻る（エリアを作り直すので）。
## 体力が半分を切ると2段目（phase 2）になり、攻撃が増える。攻撃の入り方は hit_rule（敵と同じ言葉）。
##
## 岩転がしの巨人：岩棚から岩を投げる（3回に1回は3つに分かれる）。同じ高さで踏みつけ。2段目：下の地面を端から端へ大岩を転がす。
## 草むらの大蛇：カメラの向きが合うときだけ見える。噛みつき、尾で払う（まわり）。2段目：もぐって足元から出る（影が先に出る）、毒の息。
## 満ち引きする溶岩：満ち引き、引いたとき火を3方向に吐く（そのときだけ攻撃が効く）。2段目：満ち引きが速く、地面から火柱（先に印）。
## 廃城の主：足音で追い、横に広く斬る（しゃがむか高い所でよける）。2段目：まっすぐ突進する。亡霊を呼ぶ。
## 岩窟のぬし：ゆっくり寄って叩く、まわりに岩を落とす。2段目：丸まって転がる。壁にぶつかると目を回す（その間は2倍）。
## 溶岩洞のぬし：走り回り、通った跡が燃える。2段目：跳びかかり、着いた所のまわりに炎の輪。
## 双子：片方がいつも、カメラから見てもう片方の真後ろに隠れる。2段目：隠れる方が入れ替わる。片方が倒れると、残りが怒って速くなる。
## らせん塔の番人：ゆっくり回り、正面に立つと撃つ。背中だけ効く。2段目：回る向きが変わり、まわりを薙ぐ。
## ブライト：背中の目が光をためて画面を白くする。背中だけ効く。2段目：光の雨（落ちる所に印）、影を呼ぶ。
## 女王蜂：浮いている（剣・鉄球は届かない）。針を3本撃ち、蜂を呼ぶ。2段目：急降下して、しばらく地面に降りる（その間は剣も届く）。
## 宝箱の王：にせものの宝箱（BossDecoy）にまぎれ、本物だけが噛みつく。ときどき入れ替わる（2段目は速い）。
##   本物は背中に金のしっぽがある（カメラを回すと見分けられる）。
##
## 2026-11-25 夜（2回目の直し）に、どのボスにも技を足した（docs/superpowers/specs/2026-11-25-tuning-2.md 5章）：
## 巨人：地面を叩いて、主人公の足元に奈落を開ける（ひびが出てから開く。落ちると死ぬ）。2段目は巨人から主人公へ向かう列。
## 大蛇：少し離れると、ためて突進して噛みつく。2段目：地面から出たとき、まわりの土が盛り上がる（輪の印）。
## 溶岩：引いたとき、溶岩の玉も落とす（印が先）。2段目：炎の車輪が部屋を端から端へ転がる。
## 廃城の主：離れると、剣を振って3方向に衝撃波。2段目：地面を割る（主人公へ向かう印の列）。
## 岩窟のぬし：ときどき地響きで、まわりに奈落を開ける。2段目：大岩を転がしてくる。
## 溶岩洞のぬし：離れると、ためて火を5方向に吐く。2段目：火の雨。
## 双子：前に立つ方が、ためて突進する。2段目：後ろの方も3方向に撃つ。
## 番人：床に十字の印が出て、火柱が立つ（2段目は斜めの十字と交互）。
## ブライト：ときどき別の所へ消えて現れる（背中を取り直す）。2段目：回る光の柱の列。
## 女王蜂：ときどき針を8方向に撃つ。2段目：急降下して降りたときにも8方向。
## 宝箱の王：ときどき本物だけが口を開けて金貨を吐く（見分ける合図にもなる）。2段目：擬態箱を1つ呼ぶ。
##
## 2026-11-26（4回目の直し）：どのボスにも大技を4〜6つ足した（_special_move。数秒ごとに、段と距離に合う技を前と違うものから選ぶ。
## 大技の前は体が光る（_tele）。連続技は _later で少しあとに動きを入れる）。離れたまま FAR_LIMIT 秒たつと、詰めてくる技（_punish_far）を使う。
## 構え（BossGuard）を剣・鉄球・爆弾で削りきると崩れて目を回す（弓で逃げながら撃ち続けるだけでは勝てない）。

## 2026-12-26：寄ってこないボス（番人・溶岩・宝箱の王）は、主人公が高い所に居座ると、山なりの技を使い、足場か居場所を取りに来る（BossHigh）。

const WAKE_RANGE := 120.0
const SNAKE_VIEW := 1.1  ## 大蛇が見えるカメラの角度の幅（ラジアン、片側）
const LAVA_CYCLE := 10.0
const LAVA_FLOOD := 4.0  ## 1回の満ち引きのうち、満ちている秒数
const LAVA_CYCLE_2 := 7.0  ## 2段目の満ち引き
const LAVA_FLOOD_2 := 3.0
const LAVA_LOW := 1  ## この高さまでが溶岩につかる
const BRIGHT_CHARGE := 1.0
const BRIGHT_FLASH := 1.5
const BRIGHT_PERIOD := 4.5
## 呼んだ手下の数の上限
const MAX_MINIONS := 3
## 宝箱の王：にせものの数、入れ替わるまでの秒（1段目・2段目）、本物が噛みつく距離
const DECOYS := 4
const CHEST_SHUFFLE := 6.0
const CHEST_SHUFFLE_2 := 3.5
const CHEST_BITE := 24.0
## 目を回している秒（岩窟のぬしが壁にぶつかったとき）
const STUN_SECONDS := 2.5
## 女王蜂が浮いている高さ（px）と、急降下のあと地面にいる秒
const QUEEN_LIFT := 14.0
const QUEEN_LANDED := 1.8
## 巨人・岩窟のぬしが奈落を開ける間（秒）。ひびが出てから開くまで、開いている秒
const GIANT_QUAKE := 7.0
const GIANT_QUAKE_2 := 5.5
const GOLEM_QUAKE := 8.0
const PIT_WARN := 1.3
const PIT_OPEN := 5.0

var boss_name := ""
var group := ""
var walker: EnemyWalker
var attack := 1
var active := false
## field.gd（hurt_player・boss_shot・boss_strike・boss_roll・spawn_minion・add_boss_part・flash_screen・effect_at・notice・player・camera）
var field: Node
## 双子のもう片方
var partner: Boss
## 双子の後ろに隠れる方
var hider := false
## 1段目・2段目
var phase := 1
## 目を回している残り秒（その間は2倍入る）
var stunned := 0.0
## 双子の片方が倒れて怒っている
var enraged := false
## 宝箱の王のにせもの
var decoys: Array = []
## 宝箱の王が口を開けている残り秒
var open_time := 0.0
## 女王蜂が地面に降りている残り秒（その間は剣と鉄球も届く）
var landed := 0.0
## 大蛇がもぐっている残り秒（その間は攻撃が効かない）
var burrow := 0.0

var _t := 0.0
var _vis_t := 0.0
var _cool := 1.5
var _wind := -1.0  ## ためている残り秒（負ならためていない）
var _wind_kind := ""
var _hit_flash := 0.0  ## 当たった光（赤）
var _visible_body := true
var _rocks: Array = []  # 岩窟のぬしの落とす岩 [位置, 残り秒]
var _trail_clock := 0.0
var _home := Vector2.ZERO
var _turn := 0.0  ## 番人・ブライトの向き（ラジアン）
var _spin := 1.0  ## 番人の回る向き
var _view_angle := 0.0  ## 大蛇が見えるカメラの角度
var _glow := false  ## ブライトが光をためている
var _moves := 0  ## 攻撃の回数（3回に1回の技など）
var _clock1 := 0.0  ## 1段目から使う、足した技の時計（2026-11-25 夜の2回目の直し）
var _clock2 := 0.0  ## 2段目の技の時計
var _clock3 := 0.0  ## 2段目に足した技の時計
var _summon := 0.0  ## 手下を呼ぶ時計
var _dash_dir := Vector2.ZERO
var _dash_time := 0.0  ## 突進・転がり・跳びかかりの残り秒
var _leap_from := Vector2.ZERO
var _leap_to := Vector2.ZERO
var _burrow_spot := Vector2.ZERO
var _burrow_mark: StackSprite
var _shuffle := CHEST_SHUFFLE
var _minions: Array = []
var _base_speed := 1.0
## 大技（2026-11-26）
const FAR_RANGE := 96.0  ## これより離れている時間を数える
const FAR_LIMIT := 4.0  ## 離れたままこれだけたつと詰めてくる
const SPECIAL_MIN := 3.0
const SPECIAL_MAX := 5.0
var _far_t := 0.0
var _special := 4.0
var _perch := 0.0  ## 主人公が自分より高い所にいる秒（BossHigh）
var _lob_cd := 1.0
var _lobs_done := 0
var _perched := false  ## 宝箱の王が高い所へ跳び乗っている
var _perch_told := false
var _last_special := ""
var _tele := 0.0  ## 大技の前に光っている残り秒（その間は動かない）
var _plan: Array = []  ## [残り秒, Callable]：少しあとにする動き（連続技）
var _pv := Vector2.ZERO  ## 主人公の速さ（先読みに使う）
var _last_ppos := Vector2.INF
var _leap_time := 0.0  ## 跳んでいる残り秒
var _leap_total := 0.5
var _leap_land := ""
var _rush_t := 0.0  ## まっすぐ走る残り秒（体当たり）
var _rush_mult := 4.0
var _orbit_t := 0.0  ## 主人公のまわりを回る残り秒
var _orbit_end: Callable
var _orbit_dir := 1.0
## 使った大技の名前（テスト用）
var specials_used: Array = []
## 構え（崩し、2026-11-26）。剣・鉄球・爆弾で削りきると崩れて目を回す
var guard: BossGuard
var _walk_dist := 0.0
var _atk_kind := ""
var _atk_last := ""
var _atk_t := 0.0
var _atk_len := 0.0
var _atk_dir := Vector2.DOWN

func _play_atk(kind_name: String, seconds: float, dir := Vector2.ZERO) -> void:
	_atk_kind = kind_name
	_atk_t = seconds
	_atk_len = seconds
	_atk_dir = dir.normalized() if dir.length_squared() > 0.01 else facing()
	_atk_last = kind_name
	_follow_t = seconds + FOLLOW_TIME

func setup(f: Node, name_: String, cell: Vector2i, map: HeightMap, cam: StackCamera, defeated := 0) -> void:
	field = f
	boss_name = name_
	group = BossKind.group(name_)
	camera = cam
	attack = BossKind.attack(name_, defeated)
	var hp := BossKind.hp(name_, defeated)
	walker = EnemyWalker.new(map, cell, Vector2.DOWN, hp, 1)
	guard = BossGuard.new(hp, BossGuard.WEAK.get(group, ""))
	walker.chase_range = 400.0
	_home = walker.pos
	match group:
		"岩転がしの巨人":
			walker.climb = 0  # 岩棚から下りない
			walker.chase_range = 64.0
		"草むらの大蛇":
			walker.speed_mult = 1.6
		"満ち引きする溶岩":
			walker.speed_mult = 0.0
		"廃城の主":
			walker.speed_mult = 1.1
		"闇の王":
			walker.speed_mult = 1.25
		"岩窟のぬし":
			walker.speed_mult = 0.6
		"溶岩洞のぬし":
			walker.speed_mult = 2.4
		"らせん塔の番人", "ブライト":
			walker.speed_mult = 0.0
		"女王蜂":
			walker.flying = true
			walker.speed_mult = 1.4
		"宝箱の王":
			walker.speed_mult = 0.0
			walker.chase_range = 0.0
	_base_speed = walker.speed_mult
	sort_by_cell = true
	sort_radius = 22.0 if group == "草むらの大蛇" else (5.0 if group == "宝箱の王" else 12.0)
	always_redraw = true
	draw_bias = 1
	shadow_radius = 16.0 if group != "宝箱の王" else 12.0
	voxel_scale = BossModels.DRAW_SCALE
	walker.touch_radius = EnemyWalker.TOUCH_RADIUS + BossModels.TOUCH_EXTRA
	outline_color = Tint.ENEMY_OUTLINE
	shadow_alpha = Tint.ENEMY_SHADOW
	set_model(BossModels.model(group))
	world_pos = walker.pos  # 動き出す前に始まるイベントシーンでも、正しい所に見えるように
	base_height = walker.height
	walker.died.connect(_on_died)

func _on_died() -> void:
	for d in decoys:
		if is_instance_valid(d):
			d.queue_free()
	decoys.clear()
	if is_instance_valid(_burrow_mark):
		_burrow_mark.queue_free()
	queue_free()

## 画面をゆらし、地響きの音を鳴らす（2026-11-26）。
func _boom(amount: float) -> void:
	field.camera.shake(amount)
	Sfx.play("stomp" if amount >= 2.5 else "land", walker.pos)

## 近づいたら動き出す。宝箱の王は、にせものを並べる。
func wake() -> void:
	if active:
		return
	active = true
	Sfx.play("roar", walker.pos)
	if group == "宝箱の王":
		_refill_decoys()
	elif group == "双子" and is_instance_valid(partner) and not partner.active:
		partner.wake()

## 背中の向き（番人・ブライト）。前は _turn。宝箱の王は前（+y）を向いたまま。
func facing() -> Vector2:
	if group in ["らせん塔の番人", "ブライト"]:
		return Vector2.from_angle(_turn)
	if group == "宝箱の王":
		return Vector2.DOWN
	return walker.dir

func _sort_map() -> HeightMap:
	return walker.map if walker != null else null

func casts_shadow() -> bool:
	return shadow_radius > 0.0 and burrow <= 0.0  # もぐっている間は、足元の印だけ

func flash() -> void:
	_hit_flash = 0.2

## 攻撃が防がれるか。背中にしか効かないボスは、正面と横からを防ぐ。溶岩は満ちている間は効かない。大蛇は見えない間ともぐっている間は効かない。
func blocks(from: Vector2) -> bool:
	match group:
		"らせん塔の番人", "ブライト":
			return facing().dot((from - walker.pos).normalized()) > -0.4
		"満ち引きする溶岩":
			return _lava_flooded()
		"草むらの大蛇":
			return not _visible_body or burrow > 0.0
	return false

func blocks_ball(land: Vector2) -> bool:
	return blocks(land)

## 浮いているか（女王蜂。降りている間は浮いていない）
func airborne() -> bool:
	return group == "女王蜂" and landed <= 0.0

## 攻撃（source：sword・arrow・magic・ball・bomb）がどう当たるか。field.damage_target が使う（EnemyKind.hit_rule と同じ言葉）。
func hit_rule(source: String, from: Vector2) -> String:
	if airborne() and source in ["sword", "ball"]:
		return "miss"
	var blocked := blocks_ball(from) if source in ["ball", "bomb", "boulder"] else blocks(from)
	if blocked:
		return "block"
	if stunned > 0.0:
		return "weak"
	return ""

## 構えを通したダメージ（field.damage_target が使う）。構えを削りきると崩れて目を回す（STAGGER 秒、その間は×2）。
func guard_damage(source: String, dmg: int, poise_mult := 1.0) -> int:
	if stunned > 0.0:
		return dmg
	var out := maxi(1, roundi(dmg * guard.mult(source)))
	if guard.hit(source, dmg, poise_mult):
		stunned = BossGuard.STAGGER
		_interrupt()
		_boom(2.0)
	return out

## 崩れたとき：ためている技・連続技・走り・跳びをやめる（跳んでいたら、着く所に下ろす）。
func _interrupt() -> void:
	_wind = -1.0
	_dash_time = 0.0
	_rush_t = 0.0
	_orbit_t = 0.0
	_tele = 0.0
	_dives_left = 0
	_plan.clear()
	if _leap_time > 0.0:
		_leap_time = 0.0
		walker.pos = _leap_to
		_fix_height()
	if _wind_kind in ["leaping", "rolling", "diving"]:
		_wind_kind = ""
	walker.speed_mult = _base_speed

## 足場ごと高さ h の地面へ落ちた（BossLedge）。体勢を崩して目を回し、しばらくしてから岩棚へ跳んで戻る。落ちたダメージを返す。
const LEDGE_FALL_RATE := 0.08  ## 落ちたときのダメージ（最大いのちの割合）【提案】
const LEDGE_DOWN := 5.0  ## 目を回したあと、岩棚へ戻ろうとするまでの秒
var _fall_lift := 0.0
func fall_with_ledge(at: Vector2, h: int) -> int:
	_interrupt()
	_fall_lift = maxf(0.0, (walker.height - h) * LEVEL_PX)
	walker.pos = at
	walker.height = h
	guard.break_now()
	stunned = BossGuard.STAGGER
	_left_home = true
	_special = LEDGE_DOWN
	_far_t = 0.0
	flash()
	var dmg := maxi(1, int(walker.max_hp * LEDGE_FALL_RATE))
	walker.take_damage(dmg)
	return dmg

## 攻撃が当たったあと（宝箱の王は口を開けて噛み返し、すぐ入れ替わる）。
func on_hit(_source: String) -> void:
	if group == "宝箱の王" and active:
		open_time = maxf(open_time, 1.0)
		_cool = 0.0
		_shuffle = minf(_shuffle, 0.8)

## 体当たりでダメージを与えるか（宝箱のふりをしている間・もぐっている間・目を回している間は与えない）
func touch_hurts() -> bool:
	if not active:
		return false
	if group == "宝箱の王":
		return open_time > 0.0
	if group == "草むらの大蛇" and burrow > 0.0:
		return false
	return stunned <= 0.0

## 1回の満ち引きは、引いている間から始まる（入ってすぐ溶岩につからないように）。2段目は速い。
func _lava_flooded() -> bool:
	var cycle := LAVA_CYCLE if phase == 1 else LAVA_CYCLE_2
	var flood := LAVA_FLOOD if phase == 1 else LAVA_FLOOD_2
	return fmod(_t, cycle) >= cycle - flood

## 溶岩が満ちているか（field が床のダメージに使う）
func lava_flooded() -> bool:
	return group == "満ち引きする溶岩" and active and _lava_flooded()

func _player() -> Player:
	return field.player

## 双子は2体の体力の合計で段を決める。
func _phase_hp() -> Vector2i:
	if group == "双子" and partner != null and is_instance_valid(partner):
		return Vector2i(walker.hp + partner.walker.hp, walker.max_hp + partner.walker.max_hp)
	return Vector2i(walker.hp, walker.max_hp)

func _check_phase() -> void:
	if phase == 2:
		return
	var h := _phase_hp()
	if BossKind.phase(h.x, h.y) == 2:
		phase = 2
		_clock2 = 0.0
		_boom(3.0)
		Sfx.play("phase")
		Sfx.play("roar", walker.pos)
		if (group != "双子" or not hider) and group != "闇の王":
			field.notice("%sが怒った！" % group, 2.0)
		match group:
			"廃城の主":
				_call_minions(EnemyKind.Kind.GHOST, 2)
			"闇の王":  # 首もとから 対のお守りの片方が落ちる（2026-12-28）。狼は、そのあとに来る
				FieldScenes.charm(field, func(): _call_minions(EnemyKind.Kind.WOLF, 2))
			"宝箱の王":
				_shuffle = minf(_shuffle, 0.5)

func _process(delta: float) -> void:
	_hit_flash = maxf(0.0, _hit_flash - delta)
	_vis_t += delta
	_atk_t = maxf(0.0, _atk_t - delta)
	_follow_t = maxf(0.0, _follow_t - delta)
	_ready_t = _ready_t + delta if _wind >= 0.0 or _tele > 0.0 else 0.0
	if _atk_t <= 0.0:
		_atk_kind = ""
	stunned = maxf(0.0, stunned - delta)
	if active:
		guard.update(delta)
	open_time = maxf(0.0, open_time - delta)
	var p := _player()
	if not active and p.mover.pos.distance_to(walker.pos) < WAKE_RANGE:
		wake()
	if active and walker.alive:
		_check_phase()
		if not posts.is_empty():
			_check_posts()
		if group == "双子" and not enraged and partner != null and (not is_instance_valid(partner) or not partner.walker.alive):
			enraged = true
			hider = false
			_base_speed *= 1.6
			walker.speed_mult = _base_speed
			field.notice("双子の片方が倒れた\nもう片方が怒っている！", 2.0)
	var prev_pos := walker.pos
	if active and walker.alive and p.hp > 0 and stunned <= 0.0:
		_t += delta
		_cool -= delta * (1.6 if enraged else 1.0)
		_clock1 += delta
		_clock2 += delta
		if phase == 2:
			_clock3 += delta
		_summon += delta
		_track(delta, p)
		_step_plan(delta)
		if not _generic_motion(delta, p):
			_far_t = _far_t + delta if _dist(p) > FAR_RANGE else maxf(0.0, _far_t - delta * 2.0)
			_special -= delta * (1.35 if phase == 2 else 1.0)
			_step_perch(delta, p)
			if _free():
				if _far_t >= FAR_LIMIT:
					_far_t = 0.0
					_special = maxf(_special, 2.0)
					_punish_far(p)
				elif _special <= 0.0:
					_special = randf_range(SPECIAL_MIN, SPECIAL_MAX)
					_special_move(p)
			if _tele <= 0.0:
				_dispatch(delta, p)
	var moved := walker.pos.distance_to(prev_pos)
	_walk_dist = _walk_dist + moved if moved > 0.01 else 0.0
	if group in ["満ち引きする溶岩", "らせん塔の番人", "ブライト", "宝箱の王"] or stunned > 0.0:
		walker.tick_slow(delta)
	_step_rocks(delta)
	_look()
	super._process(delta)

## 主人公が高い所に居座っているか数え、山なりの技と、足場か居場所を取る技を使う（2026-12-26、BossHigh）。
func _step_perch(delta: float, p: Player) -> void:
	if not BossHigh.LIMIT.has(group):
		return
	var above: bool = p.mover.height > walker.height and _dist(p) < BossHigh.RANGE
	_perch = BossHigh.perch(_perch, delta, above)
	_lob_cd -= delta
	if not above or not _free():
		return
	if _perch >= BossHigh.LIMIT[group]:
		_perch = 0.0
		_special = maxf(_special, 1.5)
		BossSpecials.high_reach(self, p)
	elif BossHigh.LOB_EVERY.has(group) and _lob_cd <= 0.0:
		_lob_cd = BossHigh.LOB_EVERY[group][phase - 1]
		BossSpecials.high_lob(self, p)

## らせん塔の番人の持ち場（BossPosts、下から順）。いのちが減ると、塔の外周を次の持ち場へ跳んで登る（2026-12-22）。
var posts: Array[Vector2i] = []
var post := 0

func set_posts(cells: Array[Vector2i]) -> void:
	posts = cells
	post = 0
	if not posts.is_empty():
		walker.pos = HeightMap.cell_center(posts[0])
		_fix_height()

func _check_posts() -> void:
	if post >= posts.size() - 1 or _leap_time > 0.0 or stunned > 0.0:
		return  # 崩れている間は逃げない（崩した得を取り上げない）
	if BossPosts.index_for(float(walker.hp) / walker.max_hp, posts.size()) <= post:
		return
	post += 1
	_interrupt()
	if field._notice_time <= 0.0:  # 「怒った！」が出ている間は、それを消さない
		field.notice("番人が塔の上へ登った\n外周を登って追いかけよう", 2.5)
	_leap(HeightMap.cell_center(posts[post]), 1.0, "ring")

func _dispatch(delta: float, p: Player) -> void:
	match group:
		"岩転がしの巨人": _giant(delta, p)
		"草むらの大蛇": _snake(delta, p)
		"満ち引きする溶岩": _lava(delta, p)
		"廃城の主", "闇の王": _knight(delta, p)
		"岩窟のぬし": _golem(delta, p)
		"溶岩洞のぬし": _salamander(delta, p)
		"双子": _twin(delta, p)
		"らせん塔の番人": _guardian(delta, p)
		"ブライト": _bright(delta, p)
		"女王蜂": _queen(delta, p)
		"宝箱の王": _chest_king(delta, p)

## 色と姿（当たったら赤、ためている間は白く点滅（Tint）。目を回していると黄色く点滅。2段目は少し赤い）。
func _look() -> void:
	if _hit_flash > 0.0:
		flash_color = Tint.HURT_COLOR
		white_flash = Tint.hurt_flash(_hit_flash)
		self_modulate = Color.WHITE
	elif _wind >= 0.0 or _glow or _tele > 0.0:
		flash_color = Color.WHITE
		white_flash = Tint.windup_flash(_t)
		self_modulate = Tint.windup(_t)
	else:
		flash_color = Color.WHITE
		white_flash = 0.0
		if stunned > 0.0:
			self_modulate = Color(1.3, 1.2, 0.6) if int(_vis_t * 8.0) % 2 == 0 else Color.WHITE
		elif walker.is_poisoned():
			self_modulate = Color(1.4, 0.8, 0.6) if walker.is_burning() else Color(0.7, 1.3, 0.6)
		elif walker.is_slowed():
			self_modulate = Color(0.7, 0.9, 1.5)
		elif phase == 2:
			self_modulate = Color(1.15, 0.9, 0.9)
		else:
			self_modulate = Color.WHITE
	world_pos = walker.pos
	base_height = walker.height
	turn = facing().angle() - PI / 2
	lift_px = 0.0
	if group == "女王蜂":
		lift_px = 2.0 if landed > 0.0 else QUEEN_LIFT + sin(_t * 6.0) * 2.0
	elif group == "溶岩洞のぬし" and _wind_kind == "leaping":
		var k := clampf(1.0 - _dash_time / 0.5, 0.0, 1.0)
		lift_px = sin(k * PI) * 26.0
	if _leap_time > 0.0:
		lift_px = sin(clampf(1.0 - _leap_time / _leap_total, 0.0, 1.0) * PI) * 30.0
	if _fall_lift > 0.0:
		_fall_lift = maxf(0.0, _fall_lift - Enemy.DROP_SPEED * get_process_delta_time())
		lift_px = maxf(lift_px, _fall_lift)
	_show_pose()

const HIT_PART := 0.4  ## 攻撃の動きのうち、当てる姿の割合（残りは振り抜いた姿）
const FOLLOW_TIME := 0.22  ## 攻撃が終わったあとも、振り抜いた姿で止まっている時間
const COVER_TIME := 0.28  ## 闇の王が、攻撃の前に目をかくしている時間（ための長さは変わらない）
var _follow_t := 0.0
var _ready_t := 0.0  ## ためはじめてからの秒
var _shown := "?"

## 今の形（variant）。
func variant_name() -> String:
	if group == "岩窟のぬし":
		return "curl" if _wind_kind == "rolling" or stunned > 0.0 else ""
	if group == "宝箱の王":
		return "open" if open_time > 0.0 or _wind >= 0.0 else ""
	return ""

## 今の姿（BossModels.POSES。2026-12-23）：目を回す ＞ 構え ＞ 当てる・振り抜く ＞ 走る・歩く。
func pose_name() -> String:
	if stunned > 0.0:
		return "hurt"
	if _wind >= 0.0 or _tele > 0.0:
		if group == Story.DARK_KING:  # かくれんぼの合図のあと、振りかぶる。うらから見ると、左手が右うでを つかんで とめている（2026-12-26）
			return "cover" if _ready_t < COVER_TIME else "hold"
		return "wind"
	if _leap_time > 0.0 or _wind_kind == "leaping" and _dash_time > 0.0:
		return "hit"
	if _atk_t > 0.0 and _atk_len > 0.0:
		if _atk_kind == "cast":
			return "cast"
		if not (_atk_kind == "charge" and _walk_dist > 0.01):
			return "hit" if 1.0 - _atk_t / _atk_len < HIT_PART else "follow"
	elif _glow:
		return "cast"
	elif _follow_t > 0.0:
		return "follow" if _atk_last != "cast" else "cast"
	var beat := BossModels.beat(group)
	if beat > 0.0:
		return EnemyModels.WALK[int(_vis_t * beat) % 4]
	if _walk_dist <= 0.01:
		return ""
	return EnemyModels.WALK[int(_walk_dist / BossModels.stride(group)) % 4]

func _show_pose() -> void:
	fx_reach = 30.0 if _atk_t > 0.0 and _atk_kind == "slam" else 0.0  # たたきつけの輪が、手前の地面に切られないように
	var v := variant_name()
	var pose := pose_name() if v != "curl" and not (group == "宝箱の王" and v == "") else ""
	var key := v + "/" + pose
	if key != _shown:
		_shown = key
		set_model(BossModels.model(group, v, pose))

## ためてから攻撃する。ためが終わったら kind を返す（なければ ""）。ためている間は、ほかの技は始まらない。
func _windup(delta: float, seconds: float, kind: String, start: bool) -> String:
	if _wind < 0.0:
		if start and _cool <= 0.0:
			_wind = seconds
			_wind_kind = kind
			Sfx.play("growl", walker.pos, -5.0, 0.15)  # ためる合図
		return ""
	if _wind_kind != kind:
		return ""
	_wind -= delta
	if _wind < 0.0:
		_cool = 1.2
		_moves += 1
		var ak := "cast"
		if kind in ["stomp", "slam"]:
			ak = "slam"
		elif kind in ["sweep", "swipe", "tail"]:
			ak = "sweep"
		elif kind == "spin":
			ak = "spin"
		elif kind in ["bite", "lunge", "hit"]:
			ak = "bite"
		elif kind in ["dash", "charge", "roll", "dive"]:
			ak = "charge"
		elif kind == "leap":
			ak = "leap"
		_play_atk(ak, 0.34, _player().mover.pos - walker.pos)
		return _wind_kind
	return ""

func _chase(delta: float, p: Player) -> void:
	if _wind >= 0.0 or _dash_time > 0.0 or _tele > 0.0:
		return  # ためている間は動かない
	walker.chase(p.mover.pos, p.mover.height)
	walker.step(delta)

func _dist(p: Player) -> float:
	return walker.pos.distance_to(p.mover.pos)

func _near(p: Player, r: float) -> bool:
	return _dist(p) < r and Damage.can_hit(walker.height, p.mover.height) and walker.height - p.mover.height <= 1

func _throw(p: Player, speed := 70.0, spread := 0.0) -> void:
	if _atk_t <= 0.05:
		_play_atk("cast", 0.24, p.mover.pos - walker.pos)
	var b := Bullet.new()
	var to := p.mover.pos
	if spread != 0.0:
		to = walker.pos + (p.mover.pos - walker.pos).rotated(spread)
	b.aim(walker.pos, walker.height, to, p.mover.height, speed)
	b.damage = attack
	field.boss_shot(b)

## 扇のように n 方向へ撃つ。
func _fan(p: Player, speed: float, n := 3, width := 0.35) -> void:
	for i in n:
		_throw(p, speed, (i - (n - 1) * 0.5) * width)

## 手下を呼ぶ（いる数が MAX_MINIONS より少ないときだけ）。
func _call_minions(kind: EnemyKind.Kind, n: int) -> void:
	for i in n:
		if minion_count() >= MAX_MINIONS:
			return
		var at := walker.pos + Vector2.from_angle(randf() * TAU) * 24.0
		var e = field.spawn_minion(kind, at)
		if e != null:
			_minions.append(e)

func minion_count() -> int:
	_minions = _minions.filter(func(e): return is_instance_valid(e) and e.walker.alive)
	return _minions.size()

## まっすぐ走る（突進・転がり・急降下）。壁にぶつかると止まり、true を返す。
func _dash(delta: float, mult: float) -> bool:
	if walker.speed_mult != mult:
		Sfx.play("dash", walker.pos)  # 走りだした
	_dash_time -= delta
	walker.dir = _dash_dir
	walker.speed_mult = mult
	var before := walker.pos
	walker.step(delta)
	var bumped := walker.pos.distance_to(before) < 0.01 or walker.dir != _dash_dir
	if bumped or _dash_time <= 0.0:
		_dash_time = 0.0
		walker.speed_mult = _base_speed
	return bumped

# ---------------------------------------------------------------- それぞれの戦い方

func _giant(delta: float, p: Player) -> void:
	_chase(delta, p)
	var same := p.mover.height == walker.height
	if _windup(delta, 0.8, "stomp", same and _dist(p) < 36.0) == "stomp":
		field.shockwave(walker.pos, walker.height, 30.0)
		_boom(3.0)
		if _dist(p) < 30.0 and p.mover.height == walker.height:
			field.hurt_player(attack)
	if not same and _cool <= 0.0 and _wind < 0.0 and Damage.can_hit(walker.height, p.mover.height):
		_cool = 2.2
		_moves += 1
		if _moves % 3 == 0:
			_fan(p, 60.0)  # 3つに分かれる岩
		else:
			_throw(p, 60.0)
	# 2段目：下の地面を、端から端へ大岩を転がす（横によける）
	if phase == 2 and _clock2 >= 5.0:
		_clock2 = 0.0
		_moves += 1
		var map := walker.map
		var horizontal := _moves % 2 == 0
		var row := p.mover.pos
		var far := _moves % 4 >= 2
		var start := Vector2(4.0, row.y) if horizontal else Vector2(row.x, 4.0)
		if far:
			start = Vector2(map.size.x * HeightMap.CELL_PX - 4.0, row.y) if horizontal else Vector2(row.x, map.size.y * HeightMap.CELL_PX - 4.0)
		var dir := Vector2(1, 0) if horizontal else Vector2(0, 1)
		field.boss_roll(start, -dir if far else dir, attack)
	# 地割れ：地面を叩いて、主人公の足元に奈落を開ける（ひびが出てから開く）。2段目は巨人から主人公へ向かう列も
	if _clock1 >= (GIANT_QUAKE if phase == 1 else GIANT_QUAKE_2) and _wind < 0.0:
		_clock1 = 0.0
		_boom(3.5)
		field.shockwave(walker.pos, walker.height, 30.0)
		field.boss_pits(_quake_cells(p), PIT_WARN, PIT_OPEN)

## 巨人の地割れで開くマス。1段目は主人公の足元を含む2×2、2段目はそれに巨人から主人公へ向かう列を足す。
func _quake_cells(p: Player) -> Array:
	var pc := p.mover.cell()
	var off := Vector2i(-1 if randf() < 0.5 else 0, -1 if randf() < 0.5 else 0)
	var cells: Array = []
	for dx in 2:
		for dy in 2:
			cells.append(pc + off + Vector2i(dx, dy))
	if phase == 2:
		var d := (p.mover.pos - walker.pos).normalized()
		for k in range(2, 9):
			cells.append(HeightMap.world_to_cell(walker.pos + d * k * HeightMap.CELL_PX))
	return cells

func _snake(delta: float, p: Player) -> void:
	if int(_t / 6.0) != int((_t - delta) / 6.0):
		_view_angle = wrapf(_view_angle + PI * 0.75, -PI, PI)  # 見える向きが替わる
	var cam_angle: float = field.camera.angle
	_visible_body = absf(wrapf(cam_angle - _view_angle, -PI, PI)) < SNAKE_VIEW
	# 2段目：もぐって、主人公の足元から出る。影が追ってきて、止まってから出る
	if burrow > 0.0:
		burrow -= delta
		if burrow > 0.5:
			_burrow_spot = p.mover.pos
		if is_instance_valid(_burrow_mark):
			_burrow_mark.world_pos = _burrow_spot
		if burrow <= 0.0:
			burrow = 0.0
			if is_instance_valid(_burrow_mark):
				_burrow_mark.queue_free()
			var c := HeightMap.world_to_cell(_burrow_spot)
			var map := walker.map
			if map.in_bounds(c) and not map.is_wall(c) and not map.is_pit(c) and not map.is_water(c):
				walker.pos = _burrow_spot
				walker.height = map.get_height(c)
			field.shockwave(walker.pos, walker.height, 14.0)
			_boom(2.5)
			if _near(p, 14.0):
				field.hurt_player(attack)
			_cool = 1.0
			# 2段目：出たところのまわりの土が盛り上がる（輪の印。少しあとに当たる）
			for i in 6:
				field.boss_strike(walker.pos + Vector2.from_angle(i * TAU / 6.0) * 26.0, 0.7, 9.0, attack, Props.rain_ring(10.0))
		return
	if _dash_time > 0.0:
		_dash(delta, 4.0)  # 突進して噛みつく
		if _near(p, 14.0):
			field.hurt_player(attack)
			_dash_time = 0.0
			walker.speed_mult = _base_speed
		return
	if phase == 2 and _clock2 >= 7.0 and _wind < 0.0:
		_clock2 = 0.0
		burrow = 1.6
		_burrow_spot = p.mover.pos
		_burrow_mark = field.effect_at(Props.aim_shadow(), _burrow_spot, p.mover.height, 1.6)
		_burrow_mark.set_meta("steady", true)
		return
	_chase(delta, p)
	var tail := _moves % 3 == 2
	if _windup(delta, 0.7 if tail else 0.6, "tail" if tail else "bite", _near(p, 22.0)) != "":
		if tail:
			field.shockwave(walker.pos, walker.height, 26.0)  # 尾で払う（まわり）
			if _near(p, 28.0):
				field.hurt_player(attack)
		elif _near(p, 24.0):
			field.hurt_player(attack)
	# 少し離れていると、ためて突進して噛みつく（見えているときだけ）
	if _windup(delta, 0.6, "lunge", _visible_body and _clock1 >= 4.0 and _dist(p) > 34.0 and _dist(p) < 80.0) == "lunge":
		_clock1 = 0.0
		_dash_dir = (p.mover.pos - walker.pos).normalized()
		_dash_time = 0.45
	# 2段目：離れていると毒の息（遅い弾を5方向）
	if phase == 2 and _cool <= 0.0 and _wind < 0.0 and _dist(p) > 40.0 and _visible_body:
		_cool = 3.5
		_fan(p, 42.0, 5, 0.25)

func _lava(delta: float, p: Player) -> void:
	var flooded := _lava_flooded()
	_visible_body = not flooded
	if flooded:
		_trail_clock += delta
		if _trail_clock >= 0.35:
			_trail_clock = 0.0
			var off := Vector2.from_angle(randf() * TAU) * randf() * 120.0
			var c := HeightMap.world_to_cell(_home + off)
			if walker.map.in_bounds(c) and walker.map.get_height(c) <= LAVA_LOW and not walker.map.is_wall(c):
				field.effect_at(Props.flame(randi() % 3), HeightMap.cell_center(c), walker.map.get_height(c), 0.6)
	elif _cool <= 0.0:
		_cool = 1.6
		_moves += 1
		_fan(p, 80.0)  # 火を3方向に吐く
		if _moves % 2 == 0:
			# 溶岩の玉も落とす（主人公の所と、そのそば。印が先に出る）
			field.boss_strike(p.mover.pos, 1.1, 10.0, attack, Props.flame(0))
			field.boss_strike(p.mover.pos + Vector2.from_angle(randf() * TAU) * 20.0, 1.1, 10.0, attack, Props.flame(1))
	# 2段目：地面から火柱（先に印が出る）
	if phase == 2 and _clock2 >= 3.0:
		_clock2 = 0.0
		for i in 3:
			var at := p.mover.pos + (Vector2.ZERO if i == 0 else Vector2.from_angle(randf() * TAU) * randf_range(12.0, 26.0))
			field.boss_strike(at, 0.9, 10.0, attack, Props.pillar())
	# 2段目：炎の車輪が、主人公のいる列を端から端へ転がる
	if phase == 2 and _clock3 >= 6.0:
		_clock3 = 0.0
		_moves += 1
		var horizontal := _moves % 2 == 0
		var start := Vector2(4.0, p.mover.pos.y) if horizontal else Vector2(p.mover.pos.x, 4.0)
		field.boss_roll(start, Vector2(1, 0) if horizontal else Vector2(0, 1), attack, Props.flame(2))

func _knight(delta: float, p: Player) -> void:
	walker.chase_range = 60.0 if p.crouching else 240.0  # 足音で追ってくる
	if _dash_time > 0.0:
		_dash(delta, 4.5)
		if _near(p, 12.0):
			field.hurt_player(attack)
			_dash_time = 0.0
			walker.speed_mult = _base_speed
		return
	_chase(delta, p)
	if _windup(delta, 0.9, "sweep", _dist(p) < 30.0) == "sweep":
		field.shockwave(walker.pos, walker.height, 34.0)
		# 横に広く斬る。しゃがむか、騎士より高い所にいればよけられる
		if _near(p, 36.0) and not p.crouching:
			field.hurt_player(attack)
	# 離れていると、剣を振って3方向に衝撃波
	if _windup(delta, 0.7, "wave", _clock1 >= 5.0 and _dist(p) > 44.0 and _dist(p) < 120.0 and Damage.can_hit(walker.height, p.mover.height)) == "wave":
		_clock1 = 0.0
		_fan(p, 65.0, 3, 0.3)
	# 2段目：地面を割る（主人公へ向かう印の列が、手前から順に弾ける）
	if phase == 2 and _clock3 >= 6.0 and _wind < 0.0:
		_clock3 = 0.0
		var d := (p.mover.pos - walker.pos).normalized()
		for k in range(1, 7):
			field.boss_strike(walker.pos + d * k * 14.0, 0.5 + k * 0.12, 9.0, attack, Props.rain_ring(10.0))
	# 2段目：離れているとまっすぐ突進する。亡霊を呼ぶ
	if phase == 2:
		if _windup(delta, 0.6, "dash", _dist(p) > 40.0 and _dist(p) < 140.0 and p.mover.height == walker.height) == "dash":
			_dash_dir = (p.mover.pos - walker.pos).normalized()
			_dash_time = 0.7
		if _summon >= 14.0:
			_summon = 0.0
			_call_minions(EnemyKind.Kind.GHOST if group == "廃城の主" else EnemyKind.Kind.WOLF, 2)

func _golem(delta: float, p: Player) -> void:
	if _wind_kind == "rolling" and _dash_time > 0.0:
		var bumped := _dash(delta, 5.0)
		if _near(p, 12.0):
			field.hurt_player(attack)
		if bumped:
			stunned = STUN_SECONDS  # 壁にぶつかって目を回す（その間は2倍）
			_boom(3.0)
			field.shockwave(walker.pos, walker.height, 16.0)
		if _dash_time <= 0.0:
			_wind_kind = ""
		return
	_chase(delta, p)
	if _windup(delta, 0.8, "slam", _dist(p) < 26.0) == "slam":
		_boom(3.0)
		field.shockwave(walker.pos, walker.height, 24.0)
		if _near(p, 26.0):
			field.hurt_player(attack)
	if int(_t / 4.0) != int((_t - delta) / 4.0):
		for i in 3:
			var at := p.mover.pos + Vector2.from_angle(randf() * TAU) * randf() * 28.0
			var c := HeightMap.world_to_cell(at)
			if not walker.map.in_bounds(c):
				continue
			var s: StackSprite = field.effect_at(Props.aim_shadow(), at, walker.map.get_height(c), 1.0)
			s.set_meta("steady", true)
			_rocks.append([at, 1.0])
	# 地響き：ときどき地面を揺らして、まわり（2〜3マス先）に奈落を開ける
	if _clock1 >= GOLEM_QUAKE and _wind < 0.0 and _dist(p) < 100.0:
		_clock1 = 0.0
		_boom(3.0)
		var cells: Array = []
		var c0 := walker.cell()
		for i in 6:
			var a := randf() * TAU
			cells.append(c0 + Vector2i((Vector2.from_angle(a) * randf_range(2.0, 3.5)).round()))
		cells.append(p.mover.cell())
		field.boss_pits(cells, PIT_WARN, PIT_OPEN - 1.0)
	# 2段目：大岩を、主人公の方へまっすぐ転がしてくる
	if phase == 2 and _clock3 >= 7.0 and _wind < 0.0:
		_clock3 = 0.0
		var d := p.mover.pos - walker.pos
		var roll_dir := Vector2(signf(d.x), 0) if absf(d.x) > absf(d.y) else Vector2(0, signf(d.y))
		field.boss_roll(walker.pos, Vector2.DOWN if roll_dir == Vector2.ZERO else roll_dir, attack)
	# 2段目：丸まって、主人公の方へ転がる（縦か横にまっすぐ）
	if phase == 2 and _windup(delta, 0.8, "roll", _dist(p) > 30.0 and _clock2 >= 4.0) == "roll":
		_clock2 = 0.0
		var d := p.mover.pos - walker.pos
		_dash_dir = Vector2(signf(d.x), 0) if absf(d.x) > absf(d.y) else Vector2(0, signf(d.y))
		if _dash_dir == Vector2.ZERO:
			_dash_dir = Vector2.DOWN
		_dash_time = 2.0
		_wind_kind = "rolling"

func _step_rocks(delta: float) -> void:
	for i in range(_rocks.size() - 1, -1, -1):
		_rocks[i][1] -= delta
		if _rocks[i][1] > 0.0:
			continue
		var at: Vector2 = _rocks[i][0]
		_rocks.remove_at(i)
		var c := HeightMap.world_to_cell(at)
		var rh := walker.map.get_height(c) if walker.map.in_bounds(c) else walker.height
		field.effect_at(Props.rain_ring(10.0), at, rh, 0.25)
		var p := _player()
		if p.hp > 0 and p.mover.pos.distance_to(at) < 11.0 \
				and Damage.can_hit(rh, p.mover.height) and rh - p.mover.height <= 1:
			field.hurt_player(maxi(1, attack / 2))

func _salamander(delta: float, p: Player) -> void:
	if _wind_kind == "leaping" and _dash_time > 0.0:
		_dash_time -= delta
		var k := clampf(1.0 - _dash_time / 0.5, 0.0, 1.0)
		walker.pos = _leap_from.lerp(_leap_to, k)
		var c := walker.cell()
		if walker.map.in_bounds(c):
			walker.height = walker.map.get_height(c)
		if _dash_time <= 0.0:
			_wind_kind = ""
			_boom(2.5)
			for i in 8:  # 着いた所のまわりに炎の輪
				var a := i * TAU / 8.0
				field.boss_fire(walker.pos + Vector2.from_angle(a) * 18.0, walker.height, 2.5, maxi(1, attack / 2))
			if _near(p, 14.0):
				field.hurt_player(attack)
		return
	_chase(delta, p)
	_trail_clock += delta
	if _trail_clock >= 0.25:
		_trail_clock = 0.0
		field.boss_fire(walker.pos, walker.height, 3.0, maxi(1, attack / 2))  # 通った跡が燃える
	# 離れていると、ためて火を5方向に吐く
	if _windup(delta, 0.5, "breath", _clock1 >= 4.0 and _dist(p) > 30.0 and _dist(p) < 100.0) == "breath":
		_clock1 = 0.0
		_fan(p, 70.0, 5, 0.22)
	# 2段目：火の雨（主人公のまわりに印が出て、少しあとに落ちる）
	if phase == 2 and _clock3 >= 5.0:
		_clock3 = 0.0
		for i in 3:
			var at := p.mover.pos + (Vector2.ZERO if i == 0 else Vector2.from_angle(randf() * TAU) * randf_range(14.0, 28.0))
			field.boss_strike(at, 1.0, 10.0, attack, Props.flame(i % 3))
	# 2段目：ためて跳びかかる
	if phase == 2 and _windup(delta, 0.5, "leap", _clock2 >= 4.0 and _dist(p) < 100.0) == "leap":
		_clock2 = 0.0
		_leap_from = walker.pos
		_leap_to = p.mover.pos
		var c := HeightMap.world_to_cell(_leap_to)
		var map := walker.map
		if not map.in_bounds(c) or map.is_wall(c) or map.is_pit(c) or map.is_water(c):
			_leap_to = walker.pos
		_dash_time = 0.5
		_wind_kind = "leaping"

func _twin(delta: float, p: Player) -> void:
	# 2段目：隠れる方が5秒ごとに入れ替わる（突進・ための途中は待ってから）
	if phase == 2 and not enraged and partner != null and is_instance_valid(partner) and not hider and _clock2 >= 5.0 \
			and _free() and partner._free():
		_clock2 = 0.0
		hider = true
		partner.hider = false
		partner._clock2 = 0.0
	if _dash_time > 0.0:
		_dash(delta, 4.0)  # 前に立つ方の突進
		if _near(p, 14.0):
			field.hurt_player(attack)
			_dash_time = 0.0
			walker.speed_mult = _base_speed
		return
	if hider and partner != null and is_instance_valid(partner) and partner.walker.alive:
		# カメラから見て、相手の真後ろ（画面の奥）に回りこむ
		var back: Vector2 = field.camera.screen_dir_to_world(Vector2.UP) * 18.0
		var spot: Vector2 = partner.walker.pos + back
		var d: Vector2 = spot - walker.pos
		if d.length() > 2.0:
			walker.dir = d.normalized()
			walker.step(delta)
	else:
		_chase(delta, p)
	if _windup(delta, 0.5, "hit", _near(p, 20.0)) == "hit":
		if _near(p, 22.0):
			field.hurt_player(attack)
	# 前に立つ方は、少し離れると、ためて突進する
	if not hider and _windup(delta, 0.6, "charge", _clock1 >= 5.0 and _dist(p) > 30.0 and _dist(p) < 100.0) == "charge":
		_clock1 = 0.0
		_dash_dir = (p.mover.pos - walker.pos).normalized()
		_dash_time = 0.45
	if (hider or enraged) and _cool <= 0.0 and _wind < 0.0:
		_cool = 2.5
		if enraged or phase == 2:
			_fan(p, 75.0)  # 2段目は後ろの方も3方向
		else:
			_throw(p, 70.0)

func _guardian(delta: float, p: Player) -> void:
	# 2段目：回る向きが5秒ごとに変わり、速くなる
	if phase == 2 and int(_t / 5.0) != int((_t - delta) / 5.0):
		_spin = -_spin
	_turn = wrapf(_turn + (0.6 if phase == 1 else 1.0) * _spin * delta, -PI, PI)  # ゆっくり回る
	var to_p := (p.mover.pos - walker.pos)
	if _cool <= 0.0 and _wind < 0.0 and to_p.length() < 140.0 and facing().dot(to_p.normalized()) > 0.6:
		_cool = 1.8
		_throw(p, 75.0)
	if _windup(delta, 0.7, "swipe", to_p.length() < 24.0) == "swipe":
		if _near(p, 26.0):
			field.hurt_player(attack)
	# 床に十字の印が出て、少しあとに火柱が立つ（2段目はまっすぐの十字と斜めの十字が交互）
	if _clock1 >= 6.0:
		_clock1 = 0.0
		_moves += 1
		var tilt := PI / 4.0 if phase == 2 and _moves % 2 == 0 else 0.0
		for k in 4:
			var d := Vector2.from_angle(k * PI / 2.0 + tilt)
			for r in [2, 3, 4]:
				field.boss_strike(walker.pos + d * r * HeightMap.CELL_PX, 1.1, 8.0, attack, Props.pillar())
	# 2段目：ためて、まわりを薙ぐ（離れればよけられる）
	if phase == 2 and _windup(delta, 0.9, "spin", _clock2 >= 6.0 and to_p.length() < 60.0) == "spin":
		_clock2 = 0.0
		field.shockwave(walker.pos, walker.height, 32.0)
		if _near(p, 34.0):
			field.hurt_player(attack)

func _bright(delta: float, p: Player) -> void:
	# ゆっくり主人公の方を向く（背中の目は反対を向く）
	var want := (p.mover.pos - walker.pos).angle()
	_turn = rotate_toward(_turn, want, 0.5 * delta)
	var phase_t := fmod(_t, BRIGHT_PERIOD)
	var charging := phase_t > BRIGHT_PERIOD - BRIGHT_CHARGE
	_glow = charging  # 光をためている間は光って見える
	if int(_t / BRIGHT_PERIOD) != int((_t - delta) / BRIGHT_PERIOD):
		# 光る瞬間：背中の目が画面の手前を向いていたら、画面が白くなる
		var toward_viewer: Vector2 = field.camera.screen_dir_to_world(Vector2.DOWN)
		if (-facing()).dot(toward_viewer) > 0.5:
			field.flash_screen(BRIGHT_FLASH)
	if not charging and _cool <= 0.0:
		_cool = 1.6
		_throw(p, 80.0)
	# ときどき消えて、別の所に現れる（背中を取り直さなければならない）
	if _clock1 >= 10.0 and not charging:
		_clock1 = 0.0
		_teleport()
	# 2段目：光の雨（落ちる所に印）と、影を呼ぶ
	if phase == 2:
		if _clock2 >= 5.0:
			_clock2 = 0.0
			for i in 5:
				var at := p.mover.pos + (Vector2.ZERO if i == 0 else Vector2.from_angle(i * TAU / 4.0 + randf()) * randf_range(14.0, 30.0))
				field.boss_strike(at, 1.0, 10.0, attack, Props.light_beam())
		if _summon >= 12.0:
			_summon = 0.0
			_call_minions(EnemyKind.Kind.SHADOW, 2)
		# 回る光の柱の列（4方向へ、手前から順に）
		if _clock3 >= 7.0:
			_clock3 = 0.0
			_moves += 1
			var base := _moves * 0.5
			for k in 4:
				var d := Vector2.from_angle(base + k * PI / 2.0)
				for r in range(1, 5):
					field.boss_strike(walker.pos + d * r * 14.0, 0.6 + r * 0.15, 8.0, attack, Props.light_beam())

## ブライトが別の所へ移る（もとの所のまわりの、同じ高さで歩けるマス）。煙が出る。
func _teleport() -> void:
	var map := walker.map
	var c0 := HeightMap.world_to_cell(_home)
	for i in 20:
		var c := c0 + Vector2i(randi_range(-4, 4), randi_range(-3, 3))
		if c == walker.cell() or not map.in_bounds(c) or map.is_wall(c) or map.is_pit(c) or map.is_water(c) or walker.forbidden.has(c):
			continue
		if map.get_height(c) != walker.height:
			continue
		field.shockwave(walker.pos, walker.height, 14.0)
		Sfx.play("teleport", walker.pos)
		walker.pos = HeightMap.cell_center(c)
		field.shockwave(walker.pos, walker.height, 14.0)
		return

func _queen(delta: float, p: Player) -> void:
	if landed > 0.0:
		landed -= delta  # 急降下のあと、しばらく地面にいる（剣も届く）
		return
	if _wind_kind == "diving" and _dash_time > 0.0:
		_dash(delta, 3.5)
		if _dist(p) < 12.0:
			field.hurt_player(attack)
		if _dash_time <= 0.0 and _dives_left > 0:
			_dives_left -= 1
			_dash_dir = (_lead(p, 0.3) - walker.pos).normalized()
			_dash_time = 0.6
			return
		if _dash_time <= 0.0:
			_wind_kind = ""
			var cur := walker.cell()
			var map := walker.map
			if not map.in_bounds(cur) or map.is_wall(cur) or map.is_pit(cur) or map.is_water(cur) or walker.forbidden.has(cur):
				var safe := _landing_cell(walker.pos)
				if safe.x != -9999:
					walker.pos = HeightMap.cell_center(safe)
			_fix_height()
			landed = QUEEN_LANDED
			field.shockwave(walker.pos, walker.height, 14.0)
			_fan(p, 60.0, 8, TAU / 8.0)  # 降りたときにも針を8方向
		return
	# 主人公のまわりを回る
	var d := p.mover.pos - walker.pos
	if _wind < 0.0 and d.length() > 0.1:
		var tangent := d.normalized().orthogonal()
		var radial := d.normalized() * clampf((d.length() - 48.0) / 16.0, -1.0, 1.0)
		walker.dir = (tangent + radial).normalized()
		walker.step(delta)
	if _cool <= 0.0 and _wind < 0.0 and d.length() < 150.0:
		_cool = 1.8
		_fan(p, 70.0)  # 針を3本
	if _summon >= 9.0:
		_summon = 0.0
		_call_minions(EnemyKind.Kind.WASP, 2)
	# ときどき針を8方向に撃つ
	if _clock1 >= 7.0 and _wind < 0.0:
		_clock1 = 0.0
		_fan(p, 60.0, 8, TAU / 8.0)
	# 2段目：ためて急降下
	if phase == 2 and _windup(delta, 0.5, "dive", _clock2 >= 5.0 and d.length() < 110.0) == "dive":
		_clock2 = 0.0
		_dash_dir = (p.mover.pos - walker.pos).normalized()
		_dash_time = 0.6
		_wind_kind = "diving"

func _chest_king(delta: float, p: Player) -> void:
	_shuffle -= delta
	if _shuffle <= 0.0 and _wind < 0.0:
		_shuffle = CHEST_SHUFFLE if phase == 1 else CHEST_SHUFFLE_2
		_shuffle_places()
		return
	# ときどき本物だけが口を開けて、金貨を3方向に吐く（見分ける合図にもなる）
	if _clock1 >= 5.0 and _wind < 0.0:
		_clock1 = 0.0
		open_time = maxf(open_time, 0.7)
		_fan(p, 55.0, 3, 0.35)
	# 2段目：擬態箱を1つ呼ぶ（いる間は呼ばない）
	if phase == 2 and _clock3 >= 12.0 and minion_count() == 0:
		_clock3 = 0.0
		_call_minions(EnemyKind.Kind.MIMIC, 1)
	# 本物だけが噛みつく
	if _windup(delta, 0.5, "bite", _dist(p) < CHEST_BITE - 2.0 and absi(p.mover.height - walker.height) <= 1) == "bite":
		open_time = 0.8
		field.shockwave(walker.pos, walker.height, 16.0)
		if _near(p, CHEST_BITE):
			field.hurt_player(attack)

## にせものを DECOYS 個にそろえる（まわりの平らで歩けるマスに）。
func _refill_decoys() -> void:
	decoys = decoys.filter(func(d): return is_instance_valid(d) and d.walker.alive)
	var used := {walker.cell(): true}
	for d in decoys:
		used[d.walker.cell()] = true
	for c in _chest_spots():
		if decoys.size() >= DECOYS:
			break
		if used.has(c):
			continue
		used[c] = true
		var d := BossDecoy.new()
		d.setup(walker.map, c, camera)
		field.add_boss_part(d)
		decoys.append(d)

## 宝箱を置けるマス（もとの所のまわり、同じ高さで歩ける所）。毎回まぜる。
func _chest_spots() -> Array:
	var out := []
	var c0 := HeightMap.world_to_cell(_home)
	var map := walker.map
	for dy in range(-3, 4):
		for dx in range(-4, 5):
			var c := c0 + Vector2i(dx, dy)
			if (dx + dy) % 2 != 0 or c == c0:
				continue
			if not map.in_bounds(c) or map.is_wall(c) or map.is_pit(c) or map.is_water(c) or walker.forbidden.has(c):
				continue
			if map.get_height(c) != map.get_height(c0):
				continue
			out.append(c)
	out.shuffle()
	return out

## 本物とにせものが場所を入れ替える（煙が出る）。壊れたにせものは足りない分だけ戻る。
func _shuffle_places() -> void:
	_refill_decoys()
	var here := walker.cell()
	if _perched:  # 高い所から、にせもののいる床へ戻る
		_perched = false
		for c in _chest_spots():
			if not decoys.any(func(d) -> bool: return d.walker.cell() == c):
				here = c
				break
	var cells := [here]
	for d in decoys:
		cells.append(d.walker.cell())
	cells.shuffle()
	walker.pos = HeightMap.cell_center(cells[0])
	walker.height = walker.map.get_height(cells[0])
	for i in decoys.size():
		decoys[i].move_to(cells[i + 1])
	for c in cells:
		field.effect_at(Props.rain_ring(8.0), HeightMap.cell_center(c), walker.map.get_height(c), 0.25)

# ---------------------------------------------------------------- 大技（2026-11-26 の4回目の直し）

## 大技を始めてよいか（ためている・走っている・跳んでいる・もぐっている間は始めない）。
func _free() -> bool:
	return _wind < 0.0 and _dash_time <= 0.0 and _tele <= 0.0 and _leap_time <= 0.0 and _rush_t <= 0.0 \
		and _orbit_t <= 0.0 and burrow <= 0.0 and landed <= 0.0 and not (_wind_kind in ["leaping", "rolling", "diving"])

## 主人公の速さを覚える（先読みに使う）。
func _track(delta: float, p: Player) -> void:
	if _last_ppos != Vector2.INF and delta > 0.0:
		var v := (p.mover.pos - _last_ppos) / delta
		if v.length() < 200.0:
			_pv = _pv.lerp(v, clampf(delta * 6.0, 0.0, 1.0))
	_last_ppos = p.mover.pos

## t 秒後に主人公がいそうな所。
func _lead(p: Player, t: float) -> Vector2:
	return p.mover.pos + _pv * t

func _later(t: float, f: Callable) -> void:
	_plan.append([t, f])

func _step_plan(delta: float) -> void:
	var i := 0
	while i < _plan.size():
		_plan[i][0] -= delta
		if _plan[i][0] <= 0.0:
			var f: Callable = _plan[i][1]
			_plan.remove_at(i)
			if walker.alive and stunned <= 0.0 and f.is_valid():
				f.call()
		else:
			i += 1

## 体を光らせて t 秒ためてから f をする（その間は動かない）。
func _telegraph(t: float, f: Callable) -> void:
	_tele = t
	Sfx.play("growl", walker.pos, -4.0, 0.15)
	_later(t, f)

## 跳ぶ・走る・回る（大技の動き）。動いている間は true（ふだんの戦い方はしない）。
func _generic_motion(delta: float, p: Player) -> bool:
	_tele = maxf(0.0, _tele - delta)
	if _leap_time > 0.0:
		_leap_time -= delta
		var k := clampf(1.0 - _leap_time / _leap_total, 0.0, 1.0)
		walker.pos = _leap_from.lerp(_leap_to, k)
		if _leap_time <= 0.0:
			_leap_time = 0.0
			walker.pos = _leap_to
			_fix_height()
			_land(p)
		return true
	if _rush_t > 0.0:
		_rush_t -= delta
		walker.dir = _dash_dir
		walker.speed_mult = _rush_mult
		var before := walker.pos
		walker.step(delta)
		if _near(p, 14.0):
			field.hurt_player(attack)
		if walker.pos.distance_to(before) < 0.01 or _rush_t <= 0.0:
			_rush_t = 0.0
			walker.speed_mult = _base_speed
		return true
	if _orbit_t > 0.0:
		_orbit_t -= delta
		var d := p.mover.pos - walker.pos
		if d.length() > 0.1:
			var tangent := d.normalized().orthogonal() * _orbit_dir
			var radial := d.normalized() * clampf((d.length() - 40.0) / 16.0, -1.0, 1.0)
			walker.dir = (tangent + radial).normalized()
			walker.speed_mult = maxf(_base_speed, 1.0) * 1.8
			walker.step(delta)
		if _orbit_t <= 0.0:
			walker.speed_mult = _base_speed
			if _orbit_end.is_valid():
				_orbit_end.call()
		return true
	return false

func _fix_height() -> void:
	var c := walker.cell()
	if walker.map.in_bounds(c):
		walker.height = maxi(0, walker.map.get_height(c))

## 降りられるマス（to のマスか、そのまわり）。なければ (-9999, -9999)。
func _landing_cell(to: Vector2) -> Vector2i:
	var map := walker.map
	var c0 := HeightMap.world_to_cell(to)
	for off in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)]:
		var c: Vector2i = c0 + off
		if map.in_bounds(c) and not map.is_wall(c) and not map.is_pit(c) and not map.is_water(c) and not walker.forbidden.has(c):
			return c
	return Vector2i(-9999, -9999)

## to へ跳ぶ（seconds 秒。着く所に影が出る）。着いたら land の技。跳べなければ false。
func _leap(to: Vector2, seconds: float, land: String) -> bool:
	var c := _landing_cell(to)
	if c.x == -9999:
		return false
	_leap_from = walker.pos
	_leap_to = to if HeightMap.world_to_cell(to) == c else HeightMap.cell_center(c)
	_leap_total = seconds
	_leap_time = seconds
	_leap_land = land
	Sfx.play("enemy_jump", walker.pos)
	var s: StackSprite = field.effect_at(Props.aim_shadow(), _leap_to, walker.map.get_height(c), seconds)
	if s != null:
		s.set_meta("steady", true)
	return true

func _leap_at(p: Player, seconds: float, land: String) -> void:
	_leap(_lead(p, seconds * 0.5), seconds, land)

func _leap_home(seconds: float) -> void:
	_left_home = false
	_leap(_home, seconds, "slam")

## 跳んで着いた（まわりに衝撃。land で技が足される）。
func _land(p: Player) -> void:
	_boom(3.0)
	_play_atk("slam", 0.36, p.mover.pos - walker.pos)
	field.shockwave(walker.pos, walker.height, 28.0)
	if _near(p, 26.0):
		field.hurt_player(attack)
	match _leap_land:
		"fire":
			for i in 8:
				field.boss_fire(walker.pos + Vector2.from_angle(i * TAU / 8.0) * 18.0, walker.height, 2.5, maxi(1, attack / 2))
		"ring":
			_ring(8, 60.0, randf() * TAU)
		"bite":  # 宝箱の王：跳び乗って噛みつく。口が開いたままなので、反撃できる
			_perched = true
			open_time = 1.8
			_shuffle = maxf(_shuffle, 2.2)
		"quake":
			var cells: Array = []
			var c0 := walker.cell()
			for i in 6:
				cells.append(c0 + Vector2i((Vector2.from_angle(i * TAU / 6.0 + randf() * 0.5) * randf_range(2.0, 3.0)).round()))
			field.boss_pits(cells, PIT_WARN, PIT_OPEN - 1.5)

## まっすぐ走る（体当たり）。
func _rush(dir: Vector2, seconds: float, mult: float) -> void:
	if dir == Vector2.ZERO:
		return
	_dash_dir = dir.normalized()
	_rush_t = seconds
	_rush_mult = mult
	_play_atk("charge", seconds, _dash_dir)
	Sfx.play("dash", walker.pos)

func _rush_at(p: Player, seconds: float, mult: float) -> void:
	_rush(p.mover.pos - walker.pos, seconds, mult)

## 主人公のまわりを seconds 秒回り、そのあと end をする。
func _orbit(seconds: float, end: Callable) -> void:
	_orbit_t = seconds
	_orbit_end = end
	_orbit_dir = -1.0 if randf() < 0.5 else 1.0

## 向き angle へ弾を撃つ（高さは主人公の低い方へ合わせる）。
func _shoot_dir(angle: float, speed: float) -> void:
	if _atk_t <= 0.05:
		_play_atk("cast", 0.24, Vector2.from_angle(angle))
	var p := _player()
	var b := Bullet.new()
	b.aim(walker.pos, walker.height, walker.pos + Vector2.from_angle(angle) * 60.0, mini(walker.height, p.mover.height), speed)
	b.damage = attack
	field.boss_shot(b)

## まわり n 方向へ弾を撃つ。
func _ring(n: int, speed: float, offset := 0.0) -> void:
	for i in n:
		_shoot_dir(offset + i * TAU / n, speed)

## to へ弾を撃つ。
func _throw_at(to: Vector2, speed: float) -> void:
	var p := _player()
	if not Damage.can_hit(walker.height, p.mover.height):
		return
	var b := Bullet.new()
	b.aim(walker.pos, walker.height, to, p.mover.height, speed)
	b.damage = attack
	field.boss_shot(b)

## 先読みして撃つ。
func _aimed_shot(p: Player, lead: float, speed: float) -> void:
	_throw_at(_lead(p, lead), speed)

## 少しあとに落ちる攻撃（印が先に出る）。
func _strike(at: Vector2, delay: float, r: float, model: VoxelModel = null) -> void:
	field.boss_strike(at, delay, r, attack, model if model != null else Props.rain_ring(r))

## 主人公の今いる所に落ちる攻撃。
func _strike_on(p: Player, delay: float, r: float, model: VoxelModel) -> void:
	_strike(p.mover.pos, delay, r, model)

## from から dir へ n 個並ぶ攻撃（手前から順に落ちる）。
func _strike_line(from: Vector2, dir: Vector2, n: int, spacing: float, d0: float, dstep: float, r: float, model: VoxelModel) -> void:
	var d := dir.normalized()
	for k in range(1, n + 1):
		_strike(from + d * k * spacing, d0 + k * dstep, r, model)

## center のまわりの輪（radii の順に外へ広がる）。gap の向きだけ空いている（そこへ逃げる）。
func _ring_wave(center: Vector2, radii: Array, n: int, gap: float, d0: float, dstep: float, model: VoxelModel = null) -> void:
	for j in radii.size():
		var r: float = radii[j]
		var count := maxi(5, int(n * r / radii[radii.size() - 1]))
		for i in count:
			var a := i * TAU / count
			if absf(wrapf(a - gap, -PI, PI)) < 0.45:
				continue
			_strike(center + Vector2.from_angle(a) * r, d0 + j * dstep, 9.0, model)

## 主人公のまわりに石や光が降る（先読みした所のまわり）。
func _rain_around(p: Player, n: int, spread: float, model: VoxelModel) -> void:
	var c := _lead(p, 0.6)
	for i in n:
		var at := c if i == 0 else c + Vector2.from_angle(randf() * TAU) * randf_range(10.0, spread)
		_strike(at, randf_range(0.8, 1.4), 10.0, model)

## 尾や腕でまわりを払う。
func _sweep(r: float, low_dodge := false) -> void:
	var p := _player()
	_play_atk("spin" if group in ["らせん塔の番人", "闇の王", "廃城の主"] else "sweep", 0.34, p.mover.pos - walker.pos)
	field.effect_at(Props.rain_ring(r), walker.pos, walker.height, 0.25)
	Sfx.play("sword", walker.pos)
	if _near(p, r + 2.0) and not (low_dodge and p.crouching):
		field.hurt_player(attack)

## 前と違う大技を選ぶ（テスト用に覚える）。
func _choose(opts: Array) -> String:
	var pool := opts.filter(func(o): return o != _last_special)
	if pool.is_empty():
		pool = opts
	var pick: String = pool[randi() % pool.size()]
	_last_special = pick
	specials_used.append(pick)
	return pick

## 炎を置く（燃える跡）。
func _fire_at(at: Vector2) -> void:
	var c := HeightMap.world_to_cell(at)
	if walker.map.in_bounds(c) and not walker.map.is_wall(c):
		field.boss_fire(at, walker.map.get_height(c), 2.5, maxi(1, attack / 2))

## 主人公のそば（2〜3マス）の歩けるマスへ消えて現れる。
func _blink_near(p: Player) -> void:
	var map := walker.map
	for i in 24:
		var at := p.mover.pos + Vector2.from_angle(randf() * TAU) * randf_range(32.0, 48.0)
		var c := HeightMap.world_to_cell(at)
		if not map.in_bounds(c) or map.is_wall(c) or map.is_pit(c) or map.is_water(c) or walker.forbidden.has(c):
			continue
		if absi(map.get_height(c) - p.mover.height) > 1:
			continue
		field.shockwave(walker.pos, walker.height, 14.0)
		Sfx.play("teleport", walker.pos)
		walker.pos = HeightMap.cell_center(c)
		_fix_height()
		field.shockwave(walker.pos, walker.height, 14.0)
		return

## ボスごとの大技。
var _left_home := false  ## 巨人が岩棚から跳び降りている
var _dives_left := 0

func _special_move(p: Player) -> void:
	BossSpecials.special_move(self, p)

## 離れたままでいると、詰めてくる（弓で逃げながら撃ち続けるだけでは勝てない）。
func _punish_far(p: Player) -> void:
	BossSpecials.punish_far(self, p)

func _start_burrow(p: Player) -> void:
	BossSpecials.start_burrow(self, p)

func _lava_wave(p: Player) -> void:
	BossSpecials.lava_wave(self, p)

func _queen_dive(p: Player, more: int) -> void:
	BossSpecials.queen_dive(self, p, more)


func _anim_pose() -> Array:
	var rot := turn - camera.angle
	var stretch := 1.0
	var offset := Vector2.ZERO
	var screen_face := facing().rotated(-camera.angle)
	if group == "満ち引きする溶岩":
		stretch *= 1.0 + sin(_t * 3.0) * 0.06
	elif group in ["草むらの大蛇", "溶岩洞のぬし"]:
		if _walk_dist > 0.01:
			var freq := 0.35 if group == "溶岩洞のぬし" else 0.26
			rot += sin(_walk_dist * freq) * 0.22
			offset.y -= absf(sin(_walk_dist * freq)) * 1.1
	elif group in ["双子", "ブライト", "らせん塔の番人"]:
		offset.y -= 1.5 + sin(_vis_t * 3.0) * 1.5
		if _walk_dist > 0.01 or _orbit_t > 0.0:
			rot += sin(_t * 5.0) * 0.08
	elif group == "女王蜂":
		offset.y -= sin(_vis_t * 5.0) * 1.0
		if _walk_dist > 0.01:
			rot += sin(_t * 4.5) * 0.1
	elif group == "宝箱の王":
		if active:
			stretch *= 1.0 + sin(_t * 4.5) * 0.04
		if open_time > 0.0:
			offset.y -= absf(sin(_t * 10.0)) * 1.4
	elif _walk_dist > 0.01:
		var step := sin(_walk_dist * 0.28)
		rot += step * 0.04
		offset.y -= absf(step) * 0.8
	if _wind_kind == "rolling" and _dash_time > 0.0:
		rot += _t * 14.0
		stretch *= 0.92
	elif _dash_time > 0.0 or _rush_t > 0.0:
		offset += screen_face * 2.5
	if _leap_time > 0.0 or _wind_kind == "leaping":
		stretch *= 1.04
	if _wind >= 0.0 or _tele > 0.0:
		offset -= screen_face * 1.6
		offset.x += sin(_t * 45.0) * 0.6  # 力をためて震える
	if _atk_t > 0.0 and _atk_len > 0.0:
		var p := clampf(1.0 - _atk_t / _atk_len, 0.0, 1.0)
		var adir := _atk_dir.rotated(-camera.angle)
		match _atk_kind:
			"slam":
				stretch *= (1.06 if p < 0.2 else (0.9 if p < 0.5 else 1.0))
				offset.y -= sin(p * PI) * 3.5
			"sweep", "spin":
				rot += p * TAU if _atk_kind == "spin" else lerpf(-0.6, 0.6, p)
				offset += adir * sin(p * PI) * 4.5
			"bite", "lunge":
				offset += adir * sin(p * PI) * 5.0
			"charge", "leap":
				offset += adir * sin(p * PI) * 4.0
			"cast":
				offset.y -= sin(p * PI) * 3.0
	offset = (offset * StackCamera.PIXEL_SCALE).round() / StackCamera.PIXEL_SCALE
	return [rot, stretch, offset]

func _draw_attack_fx() -> void:
	if _atk_t <= 0.0 or _atk_len <= 0.0:
		return
	var p := clampf(1.0 - _atk_t / _atk_len, 0.0, 1.0)
	var a_fade := 1.0 - p * 0.55
	var adir := _atk_dir.rotated(-camera.angle)
	var a := adir.angle()
	var mid_y := -clampf(_count * layer_step() * 0.45, 5.0, 12.0)
	match _atk_kind:
		"slam":
			draw_arc(Vector2(0, 0), 10.0 + p * 18.0, 0.0, TAU, 20, Color(1.0, 0.72, 0.35, (1.0 - p) * 0.75), 2.5)
		"sweep", "spin":
			var span := TAU if _atk_kind == "spin" else 2.2
			var col := Color(0.75, 0.45, 1.0, 0.65 * a_fade) if group == "闇の王" else Color(1.0, 0.55, 0.35, 0.65 * a_fade)
			draw_arc(Vector2(0, mid_y), 20.0, a - span * 0.5, a + span * 0.5, 18, col, 4.0)
			draw_arc(Vector2(0, mid_y), 19.5, a - span * 0.5, a + span * 0.5, 18, Color(1.0, 0.96, 0.9, 0.9 * a_fade), 1.6)
		"bite":
			draw_arc(Vector2(0, mid_y) + adir * 10.0, 9.0, a - 1.0, a + 1.0, 10, Color(1.0, 0.35, 0.35, 0.85 * a_fade), 3.0)
		"cast":
			draw_circle(Vector2(0, mid_y) + adir * 9.0, 3.0 + 3.5 * (1.0 - p), Color(1.0, 0.88, 0.5, 0.6 * a_fade))

func _draw() -> void:
	if camera == null:
		return
	if burrow > 0.0:
		return  # もぐっている間は、足元の影（印）だけ
	if not _visible_body and group in ["草むらの大蛇", "満ち引きする溶岩"]:
		_draw_shadow()  # 大蛇は見えない向きのとき、溶岩は満ちている間は、影だけ
		return
	_drawn_angle = camera.angle
	_draw_shadow()
	var pose := _anim_pose()
	_draw_stack(pose[0], 0, pose[1], pose[2])
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_attack_fx()
