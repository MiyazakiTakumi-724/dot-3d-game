class_name Enemy
extends StackSprite
## 敵の見た目と動き。種類（EnemyKind）で動きが変わる（設計 2026-11-25 の4章、夜に賢くした：balance-pass 4章）。
## ためている間は体が明るく光る（よけるための合図）。形は EnemyModels。
## スライム：近づくと、ためて跳びかかる。ゴブリン：寄って、ためて叩き（melee_hit）、少し下がる。
## 射手：近づかれると離れる。2秒ごとに撃ち（shot）、3回に1回は3発続けて撃つ。盾持ち：ゆっくり向き直り、ためて叩く。
## 影：体が見えず地面の影だけ。近づくと、ためて跳びこむ。コウモリ・蜂：飛んで回り、ときどき狙って急降下する。
## イノシシ：縦か横に並ぶと、ためて突進。壁にぶつかると目を回す。火の玉：寄って、そばでためて弾ける（exploded）。
## 亡霊：足音を聞いて遠くから寄る。すけたり見えたりする。槍兵：少し離れて構え、ためて長く突く（melee_hit）。
## 投石兵：石を山なりに投げる（lobbed。落ちる所は field が影を出す）。近づかれると逃げる。
## 魔術師：ときどき消えて別の所に現れ、3方向に遅い弾を撃つ。甲虫：かたい。鉄球でひっくり返る。
## 擬態箱：宝箱のふりをしていて、近づくか攻撃されると目を覚まし、寄って噛みつく。
##
## 2026-11-26（4回目の直し）：イノシシのほかの敵に技を足した（_think で選び、_act でためてから走る・跳ぶ。走っている間に触れると当たる）。
## 主人公の動きを先読みする（_lead）。数値は【提案】。
## スライム：跳びかかりを2回続けることがある。倒すと小さい2匹に分かれる（split）。
## ゴブリン：先読みして寄る。少し離れていると跳び斬り、遠いとナイフを投げる。落ちてくる矢を横へよける。叩いたあとに続けて斬ることがある。
## 射手：先読みして撃つ。3発を扇に撃つこともある。間合いの間は横へ回る。近づかれると跳び下がる。
## 盾持ち：正面に近いと盾で突き飛ばす。防いだらすぐ叩き返す。背中に回られると速く向き直る。
## 影：ジグザグに寄る。ときどき主人公の背中へ消えて現れ、すぐ跳びこむ。跳びこんだあと下がる。
## コウモリ・蜂：先読みして急降下。コウモリは2回続けることがある。蜂は離れていると針を飛ばす。
## 火の玉：ふらふら寄り、近いと先読みして飛びこむ。剣で叩くとすぐ弾ける（矢で落とす）。
## 亡霊：すけたあと、主人公の背中に現れる。見えている間、のろいの弾を撃つ。
## 槍兵：ための前半は狙いを合わせ続ける。踏みこんで突く。2回続けて突くことがある。近すぎると槍を回して払う。
## 投石兵：先読みして投げる。3回に1回は3つまとめて。近いと突き飛ばす。
## 魔術師：3方向の弾と、先読みの速い弾をかわりばんこ。近いとまわりに弾を撃って消える。スライムを2回まで呼ぶ（summon）。
## 甲虫：縦か横に並ぶと丸まって転がる（壁にぶつかるとひっくり返る）。近いと角で突く。
## 擬態箱：目を覚ますと、跳んで噛みつく。遠いと金貨を3方向に吐く。

signal shot(bullet: Bullet)
signal melee_hit
## 火の玉が弾けた（まわりにダメージ）
signal exploded(pos: Vector2, height: int)
## 投石兵が石を投げた（落ちる所・高さ・着くまでの秒・ダメージ）
signal lobbed(at: Vector2, height: int, delay: float, damage: int)
## スライムが分かれた（倒れた所・高さ）
signal split(pos: Vector2, height: int)
## 魔術師が手下を呼ぶ
signal summon(kind: EnemyKind.Kind, pos: Vector2)
## 突き飛ばされて止まった（落ちた段数とダメージ。2026-11-26 独自の開発1）
signal knocked_down(levels: int, damage: int)

const SHOOT_INTERVAL := 2.0
const SHOOT_RANGE := 140.0
const BULLET_SPEED := 80.0
## 飛ぶ敵が浮いている高さ（px）
const FLY_LIFT := 12.0
## 火の玉がためる時間
const BOMB_FUSE := 0.6
## 跳びかかる（スライム・影）・急降下する（コウモリ・蜂）：ためる秒、跳ぶ秒、速さの倍率、次までの秒
const POUNCE_WINDUP := 0.45
const POUNCE_TIME := 0.35
const POUNCE_SPEED := 3.6
const POUNCE_REST := 1.6
## 槍兵：構える距離、突きの届く距離、ためる秒
const SPEAR_KEEP := 26.0
const SPEAR_REACH := 34.0
const SPEAR_WINDUP := 0.7
## 投石兵：逃げはじめる距離、投げる間、石が着くまで
const LOB_FLEE := 56.0
const LOB_INTERVAL := 2.6
const LOB_FLIGHT := 1.0
const LOB_RANGE := 130.0
## 魔術師：消えて現れる間
const MAGE_BLINK := 4.5
## 射手が離れはじめる距離
const SHOOTER_FLEE := 40.0
## 盾持ちが向き直る速さ（ラジアン／秒）
const SHIELD_TURN := 1.6
## 擬態箱が目を覚ます距離
const MIMIC_WAKE := 22.0
## 狼（2026-11-26、霧の谷）：まわりを回る間合い（px）、遠吠えで速くなる時間と倍率、遠吠えが届く広さ
const WOLF_RING := 40.0
const WOLF_FRENZY := 6.0
const WOLF_FRENZY_SPEED := 1.3
const WOLF_CALL := 160.0
## 黒騎士：向き直る速さ（ラジアン/秒）
const KNIGHT_TURN := 2.2

var walker: EnemyWalker
var kind: EnemyKind.Kind = EnemyKind.Kind.WEAK
var melee := MeleeAttack.new()
var target: Player
## false なら撃たない
var can_shoot := true
var level := 1
## 攻撃力（体当たり・叩く・弾のダメージのもと）
var attack := 1
var _cooldown := SHOOT_INTERVAL
## イノシシの突進：0 なし、1 ためている、2 走っている
var charge_phase := 0
var _charge_time := 0.0
var _charge_dir := Vector2.ZERO
## 火の玉がためている残り秒（負ならためていない）
var _fuse := -1.0
var _bob := 0.0
## 当たったときや技を出すときに少しの間だけ光る（影の敵は、この間だけ体が見える）
var _hit_flash := 0.0  ## 技を出した瞬間の光（構えと同じ白）
var _hurt_flash := 0.0  ## 当たった光（赤）
## 跳びかかり・急降下・突き：0 なし、1 ためている、2 動いている
var lunge_phase := 0
var _lunge_time := 0.0
var _lunge_dir := Vector2.ZERO
var _rest := 1.0
## 叩いたあと下がる残り秒（ゴブリン）
var _retreat := 0.0
## 鉤縄で引き寄せたあとや崖落とし直後の隙（次の攻撃で追撃 1.4倍）。
const EXPOSE_SECONDS := 2.0
const EXPOSE_MULT := 1.4

## 目を回している残り秒（イノシシ）・ひっくり返っている残り秒（甲虫）・体勢崩れ（追撃待ち）
var stunned := 0.0
## 跳ね台ではね飛ばされている間の、浮いている高さ（px）。飛んでいなければ -1（2026-12-29。場所は FieldGimmicks が動かす）
var tossed := -1.0
var flipped := 0.0
var expose := 0.0
## 亡霊がすけているか
var faded := false
var _phase_t := 0.0
## 射手の撃った回数（3回に1回は3発）
var _volleys := 0
var _burst_left := 0
## 石まなこが石になっているか（顔が画面に見えている間。2026-12-24）
var stone := false
## 石まなこが向き直る速さ（ラジアン／秒）
const GAZER_TURN := 2.4
## 岩ヤギが取りたい間合い（px）
const GOAT_NEAR := 24.0
const GOAT_FAR := 96.0
## 盾持ちの向き（盾の向き）
var face := Vector2.DOWN
## 擬態箱が目を覚ましたか
var awake := true
## ボスが呼んだ手下（倒しても落とし物はなく、戻ってもこない）
var minion := false
## 魔術師：消えている残り秒（正なら消えている）、現れる所の候補
var _blink := 0.0
## 主人公に気づいていない間に向かう所（町の襲撃。なければ Vector2.INF）
var lure := Vector2.INF
var _home := Vector2.ZERO
var _orbit := 1.0
## 技（2026-11-26）：ためて（_act_wind）から、向き _act_dir へ _act_t 秒走る（跳ぶ）。_act_r 以内に触れると当たる
## 二つ名（Elite.DATA の id。ふつうの敵は空。2026-12-24）と、光の時計・戻りかけの いのち
var elite := ""
var elite_t := 0.0
var elite_heal := 0.0
var _since_hit := 0.0
## 突き飛ばされて落ちている最中か（その間に倒れたら崖落とし）
var in_knock := false
var field  ## field.gd（落ちてくる矢を調べる incoming_arrow）。テストではないこともある
var _act := ""
var _act_t := 0.0
var _act_wind := 0.0
var _act_dir := Vector2.ZERO
var _act_speed := 1.0
var _act_r := 0.0
var _act_hit := false
var _act_lift := 0.0
var _act_len := 0.0
var _skill_cd := 1.5  ## 技の待ち
var _dodge_cd := 0.0
var _combo := -1.0  ## 叩いたあと続けて斬るまでの秒（ゴブリン）
var _pv := Vector2.ZERO  ## 主人公の速さ（先読み）
var _last_tp := Vector2.INF
var _summons_left := 2
var _was_faded := false
## スライムの分かれた小さい方（もう分かれない）
var small := false
## 使った技の名前（テスト用）
var moves_used: Array = []
## 主人公に気づいているか（2026-11-30 感知範囲の調整。Awareness）。気づいた時に「！」を出す（noticed）
var aware: Awareness
signal noticed

## 狼：遠吠えのあと速い残り時間（秒）と、もう遠吠えしたか
var frenzy := 0.0
var _howled := false
var _walk_dist := 0.0
## 飛び降りの見た目（px）と、その落ちる速さ（px/秒。主人公と同じ）
var _drop_lift := 0.0
const DROP_SPEED := 200.0
var _atk_kind := ""
var _atk_t := 0.0
var _atk_len := 0.0
var _atk_dir := Vector2.DOWN

## 歩く向きと別に、体の向き（face）を持つ種類
const FACING_KINDS := [EnemyKind.Kind.SHIELD, EnemyKind.Kind.SPEAR, EnemyKind.Kind.DARK_KNIGHT, EnemyKind.Kind.GAZER]

func _facing_vec() -> Vector2:
	return face if kind in FACING_KINDS else walker.dir

func _play_atk(kind_name: String, seconds: float, dir := Vector2.ZERO) -> void:
	_atk_kind = kind_name
	_atk_t = seconds
	_atk_len = seconds
	_atk_dir = dir.normalized() if dir.length_squared() > 0.01 else _facing_vec()
	_follow_t = seconds + FOLLOW_TIME

func setup(map: HeightMap, start_cell: Vector2i, start_dir: Vector2, p: Player, cam: StackCamera, enemy_kind: EnemyKind.Kind = EnemyKind.Kind.WEAK, first_shot_delay: float = SHOOT_INTERVAL, enemy_level := 1) -> void:
	kind = enemy_kind
	level = enemy_level
	attack = EnemyKind.attack(kind, level)
	walker = EnemyWalker.new(map, start_cell, start_dir, EnemyKind.hp(kind, level), EnemyKind.climb(kind))
	walker.chase_range = EnemyKind.chase_range(kind)
	walker.speed_mult = EnemyKind.speed_mult(kind)
	walker.flying = EnemyKind.flies(kind)
	aware = Awareness.new(EnemyKind.notice_range(kind))
	can_shoot = kind == EnemyKind.Kind.SHOOTER
	target = p
	camera = cam
	draw_bias = 1
	sort_by_cell = true
	always_redraw = true  # 向きが変わる
	shadow_radius = 7.5 if kind != EnemyKind.Kind.WASP else 4.5
	voxel_scale = EnemyModels.DRAW_SCALE
	walker.touch_radius = EnemyWalker.TOUCH_RADIUS + EnemyModels.BODY_EXTRA
	outline_color = Tint.ENEMY_OUTLINE
	shadow_alpha = Tint.ENEMY_SHADOW
	_cooldown = first_shot_delay
	_home = walker.pos
	face = start_dir.normalized() if start_dir != Vector2.ZERO else Vector2.DOWN
	_orbit = 1.0 if (start_cell.x + start_cell.y) % 2 == 0 else -1.0
	if kind == EnemyKind.Kind.MIMIC:
		awake = false
		voxel_scale = Props.VOXEL_SCALE
		outline_color = Player.OUTLINE_COLOR  # 眠っている擬態箱は宝箱と同じふち（起きると赤黒に）
		shadow_alpha = 0.3
		walker.chase_range = 0.0
		walker.speed_mult = 0.0
	if kind == EnemyKind.Kind.LOBBER or kind == EnemyKind.Kind.MAGE:
		_cooldown = first_shot_delay * 0.6
	_set_sheet(EnemyModels.sheet(kind))
	walker.died.connect(_on_died)
	shot.connect(func(_b):
		if _atk_t <= 0.05:
			_play_atk("cast" if kind == EnemyKind.Kind.MAGE else ("swing" if kind == EnemyKind.Kind.DARK_KNIGHT else "shoot"), 0.22, _to_target()))
	lobbed.connect(func(at, _h, _d, _dmg): _play_atk("throw", 0.28, at - walker.pos))
	melee_hit.connect(func():
		if _atk_t <= 0.05:
			_play_atk("swing", 0.22, _to_target()))

func _on_died() -> void:
	if kind == EnemyKind.Kind.WEAK and not small and not minion:
		split.emit(walker.pos, walker.height)
	queue_free()

## スライムの分かれた小さい方にする（体力は4割、小さく描く）。
func make_small() -> void:
	small = true
	minion = true
	walker.max_hp = maxi(1, int(walker.max_hp * 0.4))
	walker.hp = walker.max_hp
	_set_sheet(EnemyModels.sheet(kind, true))
	shadow_radius = 5.0
	_rest = 0.6

func _sort_map() -> HeightMap:
	return walker.map if walker != null else null

func casts_shadow() -> bool:
	return shadow_radius > 0.0 and kind != EnemyKind.Kind.SHADOW  # 影の敵は、自分が影

## 当たった（赤く光る。影の敵は少しの間だけ姿を見せる）。
func flash() -> void:
	_hurt_flash = 0.25
	_hurt_pose_t = HURT_POSE_TIME

## 浮いているか（剣と鉄球が届かない）。
func airborne() -> bool:
	return EnemyKind.flies(kind)

## 盾が前から防ぐか（from は攻撃してきた所）。
func blocks(from: Vector2) -> bool:
	return EnemyKind.blocks(kind, face, walker.pos, from)

## 攻撃がどう当たるか（EnemyKind.hit_rule）。
func hit_rule(source: String, from: Vector2) -> String:
	return EnemyKind.hit_rule(kind, source, face, walker.pos, from,
		{"flipped": flipped > 0.0, "faded": faded, "stunned": stunned > 0.0, "stone": stone})

## 目を回し（スタン）させて、進行中の技や歩きを止める。
func stun(seconds: float) -> void:
	stunned = maxf(stunned, seconds)
	_end_act()
	lunge_phase = 0
	charge_phase = 0
	melee.reset()
	if awake:
		walker.speed_mult = EnemyKind.speed_mult(kind)

## 攻撃が当たったあと（甲虫は鉄球でひっくり返る。擬態箱は目を覚ます）。
func on_hit(source: String) -> void:
	_since_hit = 0.0
	aware.hurt()  # 撃たれたら、どこからでも気づいて寄ってくる
	if kind == EnemyKind.Kind.BEETLE and source in ["ball", "bomb", "boulder"]:
		flipped = EnemyKind.FLIP_SECONDS
		_end_act()
	if kind == EnemyKind.Kind.BOMBER and source == "sword" and walker.alive and (_fuse < 0.0 or _fuse > 0.1):
		_fuse = 0.08  # 剣で叩くとすぐ弾ける
		_end_act()
		_note("burst")
	_wake_mimic()

## 盾で防いだ（盾持ちはすぐ叩き返す）。
func on_blocked() -> void:
	if kind == EnemyKind.Kind.SHIELD and _act == "" and stunned <= 0.0:
		_start_act("counter", 0.2, 0.18, 3.2, _to_target().normalized(), 15.0)

func _wake_mimic() -> void:
	if kind == EnemyKind.Kind.MIMIC and not awake:
		awake = true
		Sfx.play("bite", walker.pos)
		walker.chase_range = EnemyKind.chase_range(kind)
		walker.speed_mult = EnemyKind.speed_mult(kind)
		aware.hurt()  # 起きたら、すぐ襲いかかる
		_rest = 0.4
		voxel_scale = EnemyModels.DRAW_SCALE
		outline_color = Tint.ENEMY_OUTLINE
		shadow_alpha = Tint.ENEMY_SHADOW
		_set_sheet(_sheet)

## 体当たりでダメージを与えるか（field が触れたときに使う）。
func touch_hurts() -> bool:
	if not EnemyKind.contact(kind) or faded or stone or flipped > 0.0 or stunned > 0.0:
		return false
	return true

func _to_target() -> Vector2:
	return target.mover.pos - walker.pos

## 攻撃を受けてからの秒。
func since_hit() -> float:
	return _since_hit

func _process(delta: float) -> void:
	_since_hit += delta
	_hit_flash = maxf(0.0, _hit_flash - delta)
	_hurt_flash = maxf(0.0, _hurt_flash - delta)
	_hurt_pose_t = maxf(0.0, _hurt_pose_t - delta)
	_follow_t = maxf(0.0, _follow_t - delta)
	_rest = maxf(0.0, _rest - delta)
	stunned = maxf(0.0, stunned - delta)
	flipped = maxf(0.0, flipped - delta)
	expose = maxf(0.0, expose - delta)
	_skill_cd = maxf(0.0, _skill_cd - delta)
	_dodge_cd = maxf(0.0, _dodge_cd - delta)
	frenzy = maxf(0.0, frenzy - delta)
	_atk_t = maxf(0.0, _atk_t - delta)
	if _atk_t <= 0.0:
		_atk_kind = ""
	var prev_pos := walker.pos
	var prev_height := walker.height
	var prev_lunge := lunge_phase
	var prev_charge := charge_phase
	_track(delta)
	if tossed >= 0.0:
		_end_act()
		_tint(delta)
		world_pos = walker.pos
		base_height = walker.height
		lift_px = tossed
		_walk_dist = 0.0
		super._process(delta)
		return
	if walker.knocking():
		# 突き飛ばされている間は、技も歩きも止まる（2026-11-26 独自の開発1）
		_end_act()
		in_knock = true  # この間に倒れたら、突き飛ばされて倒れた（崖落とし。field がほめる）
		var landed := walker.update_knock(delta)
		in_knock = false
		if landed:
			knocked_down.emit(walker.last_fall_levels, walker.last_fall_damage)
		_tint(delta)
		world_pos = walker.pos
		base_height = walker.height
		lift_px = _fall_look(prev_height, delta)
		_walk_dist = 0.0
		super._process(delta)
		return
	var alive_target := target.hp > 0
	if kind == EnemyKind.Kind.GAZER:
		var now := camera != null and EnemyKind.gazer_seen(face, camera.angle)
		if now != stone:
			stone = now
			_end_act()
			Sfx.play("block" if now else "enemy_windup", walker.pos, -10.0)
	if kind == EnemyKind.Kind.GHOST:
		aware.notice = minf(EnemyKind.hearing(kind, target.crouching), Awareness.SCREEN_CAP)
	# 気づく前は寄らず、技も使わない。気づいたら少し遠くまで追い、見失うと戻る（2026-11-30）
	if awake and alive_target:
		aware.update(delta, _to_target().length())
		if aware.just_noticed:
			noticed.emit()
	elif not alive_target:
		aware.alert = false
	if awake and EnemyKind.chase_range(kind) > 0.0:
		walker.chase_range = aware.chase_range()
	alive_target = alive_target and (aware.alert or not awake)
	if kind == EnemyKind.Kind.GHOST:
		_phase_t += delta
		faded = fmod(_phase_t, EnemyKind.GHOST_SOLID + EnemyKind.GHOST_FADED) >= EnemyKind.GHOST_SOLID
		if _was_faded and not faded and alive_target:
			_appear_behind(22.0)  # すけたあと、主人公の背中に現れる
		_was_faded = faded
	if _act != "" and stunned <= 0.0:
		_step_act(delta, alive_target)
	elif stone:
		walker.tick_slow(delta)  # 石まなこ：見られている間は動かない
	elif stunned <= 0.0 and flipped <= 0.0 and awake and alive_target and _fuse < 0.0 and _blink <= 0.0 and _think(delta):
		pass  # 技を始めた
	elif stunned <= 0.0 and lure != Vector2.INF and not alive_target and flipped <= 0.0 and _fuse < 0.0:
		walker.chase_range = INF
		walker.speed_mult = EnemyKind.speed_mult(kind)
		walker.chase(lure, walker.map.get_height(HeightMap.world_to_cell(lure)))
		walker.step(delta)
	elif stunned <= 0.0:
		_update_kind(delta, alive_target)
	elif kind == EnemyKind.Kind.BOMBER and _fuse >= 0.0:
		_update_kind(delta, alive_target)  # 点火後の爆発までは進める
	if prev_lunge == 1 and lunge_phase == 2:
		_play_atk("thrust" if kind == EnemyKind.Kind.SPEAR else ("dive" if walker.flying else "pounce"),
			0.22 if kind == EnemyKind.Kind.SPEAR else 0.35, _lunge_dir)
	if prev_charge == 1 and charge_phase == 2:
		_play_atk("charge", 0.45, _charge_dir)
	if _combo >= 0.0:
		_combo -= delta
		if _combo < 0.0 and _act == "" and alive_target and stunned <= 0.0:
			_start_act("combo", 0.12, 0.2, 3.0, _to_target().normalized(), 13.0)
	if EnemyKind.melee(kind) and awake and stunned <= 0.0 and _act == "":
		var was_winding := melee.is_winding_up()
		var swung := alive_target and melee.update(delta, walker.pos, walker.height, target.mover.pos, target.mover.height)
		if not was_winding and melee.is_winding_up():
			Sfx.play("enemy_windup", walker.pos, -5.0)
		if was_winding and not melee.is_winding_up():
			Sfx.play("enemy_swing", walker.pos, -2.0)
			_play_atk("swing", 0.22, _to_target())
		if swung:
			melee_hit.emit()
			if kind == EnemyKind.Kind.MELEE and randf() < 0.45:
				_combo = 0.2  # 続けて斬る
		if was_winding and not melee.is_winding_up() and kind == EnemyKind.Kind.MELEE and _combo < 0.0:
			_retreat = 0.5  # 叩いたら少し下がる（当て逃げ）
	if can_shoot and alive_target and _act == "" and stunned <= 0.0 and flipped <= 0.0:
		_update_shooter(delta)
	if (stunned > 0.0 and not stone) or kind == EnemyKind.Kind.MAGE or not awake:
		walker.tick_slow(delta)  # 動かない・気絶中も遅さ時間は減らす
	_tint(delta)
	_bob += delta
	var moved := walker.pos.distance_to(prev_pos)
	_walk_dist = _walk_dist + moved if (moved > 0.01 and not walker.flying) else 0.0
	_still_t = 0.0 if moved > 0.01 else _still_t + delta
	world_pos = walker.pos
	base_height = walker.height
	if walker.flying:
		var low := lunge_phase == 2
		lift_px = (4.0 if low else FLY_LIFT) + sin(_bob * (9.0 if kind == EnemyKind.Kind.WASP else 5.0)) * 2.0
	else:
		lift_px = _fall_look(prev_height, delta)
		if kind in [EnemyKind.Kind.WEAK, EnemyKind.Kind.SHADOW] and lunge_phase == 2:
			lift_px += sin(clampf(_lunge_time / POUNCE_TIME, 0.0, 1.0) * PI) * 7.0
	if _act != "" and _act_wind <= 0.0 and _act_lift > 0.0 and _act_len > 0.0:
		lift_px += sin(clampf(1.0 - _act_t / _act_len, 0.0, 1.0) * PI) * _act_lift
	if _blink > 0.0:
		modulate.a = clampf(absf(_blink - 0.35) / 0.35, 0.0, 1.0)
	else:
		modulate.a = 1.0
	super._process(delta)

## 段を下りた・崖から落ちたとき、上から落ちて見せる浮き（px）。すぐ下の段に描くと、落ちたと分からない（2026-12-22）。
func _fall_look(from_h: int, delta: float) -> float:
	if walker.height < from_h:
		_drop_lift += (from_h - walker.height) * LEVEL_PX
	_drop_lift = maxf(0.0, _drop_lift - DROP_SPEED * delta)
	return _drop_lift

## 種類ごとのふだんの動き（技を使っていないとき）。
func _update_kind(delta: float, alive_target: bool) -> void:
	match kind:
		EnemyKind.Kind.CHARGER:
			if stunned <= 0.0:
				_update_charge(delta, alive_target)
		EnemyKind.Kind.BOMBER:
			if _fuse >= 0.0:
				_fuse -= delta
				if _fuse < 0.0:
					exploded.emit(walker.pos, walker.height)
					walker.take_damage(walker.hp)
					return
			else:
				_walk(delta, alive_target)
				if alive_target and walker.pos.distance_to(target.mover.pos) < EnemyKind.BOMB_TRIGGER \
						and absi(walker.height - target.mover.height) <= 1 and Damage.can_hit(walker.height, target.mover.height):
					_fuse = BOMB_FUSE
		EnemyKind.Kind.WEAK, EnemyKind.Kind.SHADOW:
			_update_pounce(delta, alive_target, 30.0 if kind == EnemyKind.Kind.WEAK else 40.0)
		EnemyKind.Kind.FLYER, EnemyKind.Kind.WASP:
			_update_flyer(delta, alive_target)
		EnemyKind.Kind.SHOOTER:
			_keep_away(delta, alive_target, SHOOTER_FLEE)
		EnemyKind.Kind.LOBBER:
			_keep_away(delta, alive_target, LOB_FLEE)
			_update_lob(delta, alive_target)
		EnemyKind.Kind.MAGE:
			_update_mage(delta, alive_target)
		EnemyKind.Kind.SPEAR:
			_update_spear(delta, alive_target)
		EnemyKind.Kind.BEETLE:
			if flipped <= 0.0:
				_walk(delta, alive_target)
		EnemyKind.Kind.MIMIC:
			if not awake:
				if alive_target and _to_target().length() < MIMIC_WAKE:
					_wake_mimic()
			elif _rest <= 0.0 and not melee.is_winding_up():
				_walk(delta, alive_target)
		EnemyKind.Kind.MELEE:
			if _retreat > 0.0:
				_retreat -= delta
				walker.dir = -_to_target().normalized()
				walker.step(delta)
			elif not melee.is_winding_up():
				_walk(delta, alive_target)
		EnemyKind.Kind.WOLF:
			_update_wolf(delta, alive_target)
		EnemyKind.Kind.DARK_KNIGHT:
			face = Vector2.from_angle(rotate_toward(face.angle(), _to_target().angle(), KNIGHT_TURN * delta))
			if not melee.is_winding_up():
				_walk(delta, alive_target)
		EnemyKind.Kind.GAZER:
			if alive_target:
				face = Vector2.from_angle(rotate_toward(face.angle(), _to_target().angle(), GAZER_TURN * delta))
				_walk(delta, alive_target)
			# 気づく前は、向きを変えずに立っている
		EnemyKind.Kind.GOAT:
			# 高い所を取ってから突っこむ。もう高い所にいるか、登る所がなければ寄る
			if alive_target and walker.height <= target.mover.height \
					and walker.seek_high_ground(target.mover.pos, target.mover.height + 1, GOAT_NEAR, GOAT_FAR):
				walker.step(delta)
			else:
				_walk(delta, alive_target)
		EnemyKind.Kind.SHIELD:
			var behind := face.dot(_to_target().normalized()) < -0.3
			face = Vector2.from_angle(rotate_toward(face.angle(), _to_target().angle(), SHIELD_TURN * (1.8 if behind else 1.0) * delta))
			if not melee.is_winding_up():
				_walk(delta, alive_target)
		_:
			_walk(delta, alive_target)

## 狼：見つけたら間合い（WOLF_RING）を保ってまわりを回り、跳びかかる時を待つ。噛んだら少し離れる。
func _update_wolf(delta: float, alive_target: bool) -> void:
	walker.speed_mult = EnemyKind.speed_mult(kind) * (WOLF_FRENZY_SPEED if frenzy > 0.0 else 1.0)
	var to := _to_target()
	var d := to.length()
	if _retreat > 0.0:
		_retreat -= delta
		walker.dir = -to.normalized()
	elif alive_target and d < walker.chase_range and absi(target.mover.height - walker.height) > walker.climb:
		walker.chase(target.mover.pos, target.mover.height)  # 高い所の相手へは、段を回りこんで詰める
	elif alive_target and d < walker.chase_range and d > 0.1:
		if int(_bob / 3.0) != int((_bob - delta) / 3.0):
			_orbit = -_orbit  # ときどき回る向きを変える
		var keep := clampf((d - WOLF_RING) / 20.0, -0.8, 0.8)
		walker.dir = (to.normalized().orthogonal() * _orbit + to.normalized() * keep).normalized()
	walker.step(delta)

## 遠吠え：自分と、近くの狼が少しの間速くなる（群れで襲う）。
func _howl() -> void:
	frenzy = WOLF_FRENZY
	Sfx.play("howl", walker.pos, -6.0)
	var list = field.get("enemies") if field != null else null
	if list == null:
		return
	for e in list:
		if is_instance_valid(e) and e != self and e.kind == EnemyKind.Kind.WOLF and e.walker.pos.distance_to(walker.pos) < WOLF_CALL:
			e.frenzy = WOLF_FRENZY
			e._howled = true

## ためている間は体を白く点滅させる（よけるための合図）。当たったら赤（Tint）。毒は緑、やけどは赤、遅いと青。
func _tint(delta := 0.0) -> void:
	_show_pose(delta)
	var winding := melee.is_winding_up() or charge_phase == 1 or lunge_phase == 1 or (_fuse >= 0.0 and int(_fuse * 12.0) % 2 == 0) \
		or (_act != "" and _act_wind > 0.0)
	if _hurt_flash > 0.0:
		flash_color = Tint.HURT_COLOR
		white_flash = Tint.hurt_flash(_hurt_flash)
		self_modulate = Color.WHITE
	elif winding or _hit_flash > 0.0:
		flash_color = Color.WHITE
		white_flash = Tint.windup_flash(_bob) if winding else 0.75
		self_modulate = Tint.windup(_bob) if winding else Tint.WIND_A
	else:
		flash_color = Color.WHITE
		white_flash = 0.0
		if stunned > 0.0 or flipped > 0.0:
			self_modulate = Color(1.3, 1.2, 0.6) if int(_bob * 6.0) % 2 == 0 else Color(1, 1, 1)
		elif walker.is_poisoned():
			self_modulate = Color(1.4, 0.8, 0.6) if walker.is_burning() else Color(0.7, 1.3, 0.6)
		elif walker.is_slowed():
			self_modulate = Color(0.7, 0.9, 1.5)
		elif expose > 0.0:
			self_modulate = Color(0.85, 1.25, 1.35) if int(_bob * 8.0) % 2 == 0 else Color(1, 1, 1)
		else:
			self_modulate = Color.WHITE
	if stone and _hurt_flash <= 0.0:
		self_modulate = Color(0.62, 0.64, 0.7)
	if kind == EnemyKind.Kind.GHOST:
		self_modulate.a = 0.25 if faded else 0.75

## ふつうに歩く（近ければ寄っていく）。
func _walk(delta: float, alive_target: bool) -> void:
	if alive_target and walker.chase_range > 0.0:
		var goal := target.mover.pos
		if kind == EnemyKind.Kind.MELEE:
			goal = _lead(0.5)  # 先読みして回りこむ
			var gc := HeightMap.world_to_cell(goal)
			if not _open(gc) or walker.map.get_height(gc) != target.mover.height:
				goal = target.mover.pos  # 崖の外や壁の中は先読みしない
		walker.chase(goal, target.mover.height)
		var d := _to_target().length()
		if kind in [EnemyKind.Kind.SHADOW, EnemyKind.Kind.BOMBER] and d > 26.0 and d < walker.chase_range and not walker.following():
			# ジグザグ・ふらふら寄る
			var side := _to_target().normalized().orthogonal() * sin(_bob * (6.0 if kind == EnemyKind.Kind.SHADOW else 3.5)) * 0.9
			walker.dir = (_to_target().normalized() + side).normalized()
	walker.step(delta)

## 撃つ敵：相手が高い所にいて撃てないとき、撃てる高さの所まで登る（2026-12-22 の見直し）。登っていれば true。
func _climb_to_shoot(near: float, delta: float) -> bool:
	if Damage.can_hit(walker.height, target.mover.height):
		return false
	if not walker.seek_high_ground(target.mover.pos, target.mover.height, near + 8.0, SHOOT_RANGE - 20.0):
		return false
	walker.speed_mult = EnemyKind.speed_mult(kind)
	walker.step(delta)
	if moves_used.is_empty() or moves_used[-1] != "high_ground":
		_note("high_ground")
	return true

## 相手が近いと離れ、遠ければ往復する（射手・投石兵）。
func _keep_away(delta: float, alive_target: bool, flee: float) -> void:
	var d := _to_target()
	walker.hold_high = true  # 見おろせる所を守る
	if alive_target and _climb_to_shoot(flee, delta):
		return
	if alive_target and d.length() < flee and absi(target.mover.height - walker.height) <= 2:
		walker.dir = -d.normalized()
		walker.speed_mult = EnemyKind.speed_mult(kind) * 1.2
		walker.hold_high = false  # 近づかれたら、段を下りてでも離れる
	elif alive_target and kind == EnemyKind.Kind.SHOOTER and d.length() < flee + 70.0:
		# 間合いの間は横へ回る（ときどき向きを変える）
		if int(_bob / 2.5) != int((_bob - delta) / 2.5):
			_orbit = -_orbit
		walker.dir = (d.normalized().orthogonal() * _orbit + d.normalized() * clampf((d.length() - flee - 30.0) / 30.0, -0.6, 0.6)).normalized()
		walker.speed_mult = EnemyKind.speed_mult(kind)
	else:
		walker.speed_mult = EnemyKind.speed_mult(kind)
	walker.step(delta)

## スライム・影：近づくと、ためて跳びかかる（跳んでいる間に触れると体当たり）。
func _update_pounce(delta: float, alive_target: bool, trigger: float) -> void:
	match lunge_phase:
		0:
			var d := _to_target()
			if alive_target and _rest <= 0.0 and d.length() < trigger and target.mover.height == walker.height:
				lunge_phase = 1
				_lunge_time = 0.0
				_lunge_dir = (_lead(POUNCE_WINDUP * 0.6) - walker.pos).normalized()
				_note("pounce")
				walker.dir = _lunge_dir
				Sfx.play("enemy_windup", walker.pos, -6.0)
			else:
				_walk(delta, alive_target)
		1:
			_lunge_time += delta
			if _lunge_time >= POUNCE_WINDUP:
				lunge_phase = 2
				_lunge_time = 0.0
				walker.speed_mult = EnemyKind.speed_mult(kind) * POUNCE_SPEED
				Sfx.play("slime" if kind == EnemyKind.Kind.WEAK else "enemy_jump", walker.pos)
		2:
			_lunge_time += delta
			walker.dir = _lunge_dir
			walker.step(delta)
			if _lunge_time >= POUNCE_TIME:
				lunge_phase = 0
				_rest = POUNCE_REST
				walker.speed_mult = EnemyKind.speed_mult(kind)
				if kind == EnemyKind.Kind.WEAK and randf() < 0.45:
					_rest = 0.15  # もう1回跳ぶ
					_note("hop2")
				elif kind == EnemyKind.Kind.SHADOW:
					_start_act("fade_back", 0.0, 0.4, 2.0, -_to_target())  # 跳びこんだあと下がる

## コウモリ・蜂：相手のまわりを回り、ときどき狙って急降下し、また離れる。
func _update_flyer(delta: float, alive_target: bool) -> void:
	var d := _to_target()
	match lunge_phase:
		0:
			if alive_target and d.length() < walker.chase_range:
				var radius := 36.0 if kind == EnemyKind.Kind.FLYER else 26.0
				var tangent := d.normalized().orthogonal() * _orbit
				var radial := d.normalized() * clampf((d.length() - radius) / 16.0, -1.0, 1.0)
				walker.dir = (tangent + radial).normalized()
				walker.step(delta)
				if _rest <= 0.0:
					lunge_phase = 1
					_lunge_time = 0.0
			else:
				walker.step(delta)
		1:
			_lunge_time += delta
			if _lunge_time >= (0.35 if kind == EnemyKind.Kind.FLYER else 0.25):
				lunge_phase = 2
				_lunge_time = 0.0
				_lunge_dir = (_lead(0.3) - walker.pos).normalized()
				walker.speed_mult = EnemyKind.speed_mult(kind) * 3.2
				Sfx.play("wing", walker.pos)
				_note("dive")
		2:
			_lunge_time += delta
			walker.dir = _lunge_dir
			walker.step(delta)
			if _lunge_time >= 0.5:
				lunge_phase = 0
				_rest = 2.6 if kind == EnemyKind.Kind.FLYER else 1.8
				_orbit = -_orbit
				walker.speed_mult = EnemyKind.speed_mult(kind)
				if kind == EnemyKind.Kind.FLYER and randf() < 0.4:
					_rest = 0.4  # もう1回急降下する
					_note("dive2")

## 槍兵：少し離れて構え、ためてから長く突く（向きはためはじめで決まる。横へよければ当たらない）。
func _update_spear(delta: float, alive_target: bool) -> void:
	var d := _to_target()
	match lunge_phase:
		0:
			if alive_target and d.length() < walker.chase_range and absi(target.mover.height - walker.height) <= 1:
				if d.length() > SPEAR_KEEP + 4.0:
					walker.chase(target.mover.pos, target.mover.height)
					walker.step(delta)
				elif d.length() < SPEAR_KEEP - 8.0:
					walker.dir = -d.normalized()
					walker.step(delta)
				face = d.normalized() if not walker.following() else walker.dir
				if _rest <= 0.0 and d.length() < SPEAR_REACH:
					lunge_phase = 1
					_lunge_time = 0.0
					_lunge_dir = d.normalized()
					face = _lunge_dir
					Sfx.play("enemy_windup", walker.pos, -5.0)
			else:
				if alive_target:
					walker.chase(target.mover.pos, target.mover.height)  # 高い所にいる相手へは、段を回りこむ
				walker.step(delta)
				if walker.dir != Vector2.ZERO:
					face = walker.dir
		1:
			_lunge_time += delta
			if _lunge_time < SPEAR_WINDUP * 0.55 and alive_target:
				_lunge_dir = (_lead(SPEAR_WINDUP - _lunge_time) - walker.pos).normalized()  # 狙いを合わせ続ける
				face = _lunge_dir
			if _lunge_time >= SPEAR_WINDUP:
				lunge_phase = 2
				_lunge_time = 0.0
				Sfx.play("thrust", walker.pos, -4.0)
				_note("thrust")
				# 踏みこんで突く
				var c := HeightMap.world_to_cell(walker.pos + _lunge_dir * 10.0)
				if walker.can_enter(c):
					walker.pos += _lunge_dir * 10.0
					walker.height = maxi(0, walker.map.get_height(HeightMap.world_to_cell(walker.pos)))
				if spear_hits(walker.pos, walker.height, _lunge_dir, target.mover.pos, target.mover.height):
					melee_hit.emit()
		2:
			_lunge_time += delta
			if _lunge_time >= 0.2:
				lunge_phase = 0
				_rest = 1.6
				if randf() < 0.4:
					_rest = 0.0  # もう1回突く（ためは短い）
					lunge_phase = 1
					_lunge_time = SPEAR_WINDUP * 0.45
					_note("thrust2")

## 槍の突きが当たるか：向き dir の左右およそ25°、SPEAR_REACH まで。同じ高さか1段下。
static func spear_hits(at: Vector2, h: int, dir: Vector2, p: Vector2, ph: int) -> bool:
	var d := p - at
	if d.length() > SPEAR_REACH or not Damage.can_hit(h, ph) or h - ph > 1:
		return false
	return d.length() < 4.0 or dir.normalized().dot(d.normalized()) > 0.9

## 投石兵：相手のいる所へ石を山なりに投げる（壁を越える。落ちる所は field が影で出す）。
func _update_lob(delta: float, alive_target: bool) -> void:
	_cooldown -= delta
	if not alive_target or _cooldown > 0.0:
		return
	var d := _to_target()
	if d.length() <= LOB_RANGE and Damage.can_hit(walker.height, target.mover.height):
		_cooldown = LOB_INTERVAL
		_hit_flash = 0.15
		_volleys += 1
		var at := _lead(LOB_FLIGHT * 0.8)  # 先読みして投げる
		lobbed.emit(at, target.mover.height, LOB_FLIGHT, attack)
		if _volleys % 3 == 0:
			var side := d.normalized().orthogonal() * 18.0
			lobbed.emit(at + side, target.mover.height, LOB_FLIGHT + 0.15, attack)
			lobbed.emit(at - side, target.mover.height, LOB_FLIGHT + 0.3, attack)
			_note("volley")

## 魔術師：ときどき消えて別の所に現れ、3方向に遅い弾を撃つ。
func _update_mage(delta: float, alive_target: bool) -> void:
	if _blink > 0.0:
		var before := _blink
		_blink -= delta
		if before > 0.35 and _blink <= 0.35:
			_teleport()
		return
	_cooldown -= delta
	_phase_t += delta
	if _phase_t >= MAGE_BLINK and alive_target and _to_target().length() < 110.0:
		_phase_t = 0.0
		_blink = 0.7
		return
	var d := _to_target()
	if alive_target and _cooldown <= 0.0 and d.length() < SHOOT_RANGE and Damage.can_hit(walker.height, target.mover.height):
		_cooldown = 2.4
		_volleys += 1
		if _volleys % 2 == 0:
			_shoot_at(_lead(d.length() / 90.0), 90.0)  # 先読みの速い弾
			_note("bolt")
			return
		for a in [-0.4, 0.0, 0.4]:
			var b := Bullet.new()
			b.aim(walker.pos, walker.height, walker.pos + d.rotated(a), target.mover.height, 46.0)
			b.damage = attack
			shot.emit(b)

## 魔術師が、もとの所のまわりの、相手から少し離れた歩けるマスへ移る。
func _teleport() -> void:
	var map := walker.map
	var best := walker.pos
	var best_score := -1.0
	for i in 12:
		var c := HeightMap.world_to_cell(_home) + Vector2i(randi_range(-4, 4), randi_range(-4, 4))
		if not map.in_bounds(c) or map.is_wall(c) or map.is_pit(c) or map.is_water(c) or walker.forbidden.has(c):
			continue
		var p := HeightMap.cell_center(c)
		var dist := p.distance_to(target.mover.pos)
		var score := 100.0 - absf(dist - 64.0)
		if Damage.can_hit(maxi(0, map.get_height(c)), target.mover.height):
			score += 60.0  # 撃ちおろせる高い所へ現れる（2026-12-22）
		if dist > 32.0 and score > best_score:
			best_score = score
			best = p
	walker.pos = best
	walker.height = maxi(0, map.get_height(walker.cell()))
	Sfx.play("teleport", best, -4.0)

## 射手：2秒ごとに撃つ。3回に1回は、0.2秒おきに3発続けて撃つ。
func _update_shooter(delta: float) -> void:
	_cooldown -= delta
	var to_player := _to_target()
	# 自分より高い所にいる相手は撃たない（下から上へは当たらない）
	if _cooldown > 0.0 or to_player.length() > SHOOT_RANGE or not Damage.can_hit(walker.height, target.mover.height):
		return
	if _burst_left > 0:
		_burst_left -= 1
		_cooldown = 0.2 if _burst_left > 0 else SHOOT_INTERVAL
	else:
		_volleys += 1
		if _volleys % 3 == 0:
			_burst_left = 2
			_cooldown = 0.2
		else:
			_cooldown = SHOOT_INTERVAL
	# 先読みして、相手の体へまっすぐ撃つ。高い所からなら下まで届き、下からだと崖に当たりやすい
	var aim := _lead(to_player.length() / BULLET_SPEED)
	var spread := _burst_left == 0 and _volleys % 4 == 2
	for a in ([-0.3, 0.0, 0.3] if spread else [0.0]):
		var b := Bullet.new()
		b.aim(walker.pos, walker.height, walker.pos + (aim - walker.pos).rotated(a), target.mover.height, BULLET_SPEED)
		b.damage = attack
		shot.emit(b)
	if spread:
		_note("spread")

## イノシシ：同じ高さで縦か横に並ぶと、ためてから、その向きへ速く走る。時間で止まる。壁にぶつかると目を回す。
func _update_charge(delta: float, alive_target := true) -> void:
	match charge_phase:
		0:
			var d := _to_target()
			var lined := absf(d.x) < 6.0 or absf(d.y) < 6.0
			if alive_target and lined and d.length() < EnemyKind.CHARGE_RANGE and target.mover.height == walker.height:
				charge_phase = 1
				_charge_time = 0.0
				_charge_dir = Vector2(signf(d.x), 0) if absf(d.x) > absf(d.y) else Vector2(0, signf(d.y))
				if _charge_dir == Vector2.ZERO:
					_charge_dir = Vector2.DOWN
				walker.dir = _charge_dir
				Sfx.play("enemy_windup", walker.pos, -4.0)
			else:
				walker.step(delta)
		1:
			_charge_time += delta
			if _charge_time >= EnemyKind.CHARGE_WINDUP:
				charge_phase = 2
				_charge_time = 0.0
				walker.speed_mult = EnemyKind.CHARGE_SPEED_MULT
				Sfx.play("growl", walker.pos)
		2:
			_charge_time += delta
			walker.dir = _charge_dir
			var before := walker.pos
			walker.step(delta)
			var bumped := walker.pos.distance_to(before) < 0.01 or walker.dir != _charge_dir
			if _charge_time >= EnemyKind.CHARGE_SECONDS or bumped:
				charge_phase = 0
				walker.speed_mult = EnemyKind.speed_mult(kind)
				if bumped:
					stunned = EnemyKind.STUN_SECONDS

# ---------------------------------------------------------------- 技（2026-11-26 の4回目の直し）

func _note(move: String) -> void:
	moves_used.append(move)

## 主人公の速さを覚える（先読み）。
func _track(delta: float) -> void:
	if target == null:
		return
	if _last_tp != Vector2.INF and delta > 0.0:
		var v := (target.mover.pos - _last_tp) / delta
		if v.length() < 200.0:
			_pv = _pv.lerp(v, clampf(delta * 6.0, 0.0, 1.0))
	_last_tp = target.mover.pos

## t 秒後に主人公がいそうな所。
func _lead(t: float) -> Vector2:
	return target.mover.pos + _pv * t

## ためて（wind 秒、体が光る）から、dir へ time 秒走る（速さの倍率 speed）。r が0より大きければ、走っている間に触れると当たる。lift は跳ぶ高さ。
func _start_act(name_: String, wind: float, time: float, speed: float, dir: Vector2, r := 0.0, lift := 0.0) -> void:
	_act = name_
	_act_wind = wind
	_act_t = time
	_act_len = time
	_act_speed = speed
	_act_dir = dir.normalized() if dir != Vector2.ZERO else walker.dir
	_act_r = r
	_act_hit = false
	_act_lift = lift
	walker.dir = _act_dir
	if kind in FACING_KINDS:
		face = _act_dir
	if wind >= 0.25:
		Sfx.play("enemy_windup", walker.pos, -5.0)
	_note(name_)

func _step_act(delta: float, alive_target: bool) -> void:
	EnemyMoves.step_act(self, delta, alive_target)

## 主人公に届くか（同じ高さか1段下まで。下から上へは届かない）。
func _reaches(r: float) -> bool:
	var ph := target.mover.height
	return walker.pos.distance_to(target.mover.pos) <= r and Damage.can_hit(walker.height, ph) and walker.height - ph <= 1

func _end_act() -> void:
	if _act == "":
		return
	_act = ""
	_act_wind = 0.0
	walker.speed_mult = EnemyKind.speed_mult(kind)

## 弾を撃つ（to へ、主人公の高さへ）。
func _shoot_at(to: Vector2, speed: float) -> void:
	if not Damage.can_hit(walker.height, target.mover.height):
		return
	var b := Bullet.new()
	b.aim(walker.pos, walker.height, to, target.mover.height, speed)
	b.damage = attack
	shot.emit(b)

## 歩けるマスか（主人公の背中へ現れるときなど）。
func _open(c: Vector2i) -> bool:
	var map := walker.map
	return map.in_bounds(c) and not map.is_wall(c) and not map.is_pit(c) and not map.is_water(c) and not walker.forbidden.has(c)

## 主人公の背中（向きの反対）の dist px 先へ消えて現れる。現れたら true。
func _appear_behind(dist: float) -> bool:
	return EnemyMoves.appear_behind(self, dist)

## 技を選ぶ。始めたら true（このフレームはふだんの動きをしない）。
func _think(delta: float) -> bool:
	return EnemyMoves.think(self, delta)

## 模型を描く向き（倒したときの姿 DefeatFx にも使う）。
func face_turn() -> float:
	var dir := face if kind in FACING_KINDS else walker.dir
	return dir.angle() - PI / 2

## 向きごとの絵（2026-12-29）と、そのどのコマを見せるか。
var _sheet: DirSheet
var _anim := DirAnim.new()
var _still_t := 9.0  ## 動かなくなってからの秒（一瞬止まっただけでは、立ち姿に戻さない）
var _top := 0  ## 立ち姿の高さ（絵の点の数）

## 二つ名の魔物：大きく描き直した絵にする（引きのばすと、点の大きさがそろわない）。まわりの光の色は glow_rim。
func make_big() -> void:
	_set_sheet(EnemyModels.big_sheet(kind))

func _set_sheet(s: DirSheet) -> void:
	_sheet = s
	_top = s.frame(DirAnim.clip_for(s, ""), 0).size.z
	if not awake and kind == EnemyKind.Kind.MIMIC:
		set_model(Props.chest())  # 宝箱のふりをしている間は、本物の宝箱と同じ絵
		return
	_show_pose(0.0)

## 今の姿（DirAnim の姿の名前）。痛い ＞ 攻撃（当てる→余韻）＞ 構え ＞ 歩く・羽ばたく ＞ 立つ。
## 攻撃の姿は、最初の3割で一気に振り抜き、残りは余韻を見せる（桜井さん：モーション）。
const HIT_PART := 0.35
const POSED_ATTACKS := ["swing", "sweep", "spin", "thrust", "bite", "pounce", "charge", "dive", "throw", "cast", "shoot"]
const HURT_POSE_TIME := 0.2
const FOLLOW_TIME := 0.16  ## 攻撃が終わったあとも、振り抜いた姿で止まっている時間
const DRAW_TIME := 0.45  ## 撃つ・投げる・魔法の前に、構えの姿を見せる時間
var _hurt_pose_t := 0.0
var _follow_t := 0.0

func pose_name() -> String:
	if stone:
		return "follow"  # 目を見開いたまま固まる
	if stunned > 0.0 or flipped > 0.0 or walker.knocking():
		return "hurt"
	if _atk_t > 0.0 and _atk_len > 0.0 and _atk_kind in POSED_ATTACKS:
		if _atk_kind == "charge" and _walk_dist > 0.01:
			return "walk"  # 突進は、走る
		return "hit" if 1.0 - _atk_t / _atk_len < HIT_PART else "follow"
	if is_winding():
		return "wind"
	if _atk_t > 0.0 and _atk_kind == "howl":
		return "wind"
	if _hurt_pose_t > 0.0:
		return "hurt"
	if _follow_t > 0.0 and _act == "" and lunge_phase == 0 and charge_phase == 0 and _atk_dir != Vector2.ZERO:
		return "follow"
	return _walk_pose()

func is_winding() -> bool:
	return melee.is_winding_up() or charge_phase == 1 or lunge_phase == 1 or _fuse >= 0.0 or (_act != "" and _act_wind > 0.0) \
		or _about_to_shoot()

## もうすぐ撃つ・投げる（弓を引く・岩をかかげる姿を見せる）。
func _about_to_shoot() -> bool:
	return kind in [EnemyKind.Kind.SHOOTER, EnemyKind.Kind.LOBBER, EnemyKind.Kind.MAGE] and aware != null and aware.alert \
		and _cooldown < DRAW_TIME and target != null and _to_target().length() < SHOOT_RANGE and Damage.can_hit(walker.height, target.mover.height)

func _walk_pose() -> String:
	if EnemyModels.floats(kind):
		return "walk" if _still_t < 0.15 else ""
	return "walk" if _walk_dist > 0.01 else ""

## 歩く動きの、どこまで来たか（1で1まわり）。歩く種類は進んだ距離、羽ばたく・ゆらめく種類は時間で決まる。
func walk_phase() -> float:
	if EnemyModels.floats(kind):
		return _bob / _sheet.seconds(DirAnim.clip_for(_sheet, "walk"))
	return _walk_dist / EnemyModels.stride(kind)

func _show_pose(delta: float) -> void:
	if not awake and kind == EnemyKind.Kind.MIMIC:
		return
	_anim.step(pose_name(), delta)
	set_model(_anim.pick(_sheet, walk_phase()))

## 描く向きと、絵のずれ。体の動きは絵の中にあるので、ここでは、踏みこみ・震えと、体ごと回る技だけ。
func _anim_pose(face_angle: float) -> Array:
	var rot := face_angle - camera.angle
	var offset := Vector2.ZERO
	var screen_face := _facing_vec().rotated(-camera.angle)
	if _act == "roll":
		rot += _bob * 14.0
	var winding := melee.is_winding_up() or charge_phase == 1 or lunge_phase == 1 or (_act != "" and _act_wind > 0.0)
	if winding:
		offset -= screen_face * 1.0
		offset.x += sin(_bob * 60.0) * 0.5  # 力をためて小さく震える
	if _fuse >= 0.0:
		offset.x += sin(_bob * 50.0) * 1.0
	if _atk_t > 0.0 and _atk_len > 0.0:
		var p := clampf(1.0 - _atk_t / _atk_len, 0.0, 1.0)
		var adir := _atk_dir.rotated(-camera.angle)
		match _atk_kind:
			"spin":
				rot += p * TAU
				offset += adir * sin(p * PI) * 3.0
			"swing", "sweep":
				offset += adir * sin(p * PI) * 3.0
			"thrust":
				offset += adir * sin(p * PI) * 4.5
			"bite", "pounce", "charge", "dive":
				offset += adir * sin(p * PI) * 3.2
			"throw":
				offset += adir * sin(p * PI) * 2.5
			"shoot":
				offset -= adir * (1.0 - p) * 2.0
	offset = (offset * StackCamera.PIXEL_SCALE).round() / StackCamera.PIXEL_SCALE
	return [rot, 1.0, offset]

## 立ち姿の一番上の輪切りの番号（体力のバーなどを出す高さ。姿が変わっても動かさない）。
func top_layers() -> int:
	return _top

func _draw_attack_fx(n: int) -> void:
	if _atk_t <= 0.0 or _atk_len <= 0.0:
		return
	var p := clampf(1.0 - _atk_t / _atk_len, 0.0, 1.0)
	var a_fade := 1.0 - p * 0.55
	var adir := _atk_dir.rotated(-camera.angle)
	var a := adir.angle()
	var mid_y := -clampf(n * layer_step() * 0.45, 3.0, 8.0)
	if kind in EnemyModels.ARC_IN_PICTURE and _atk_kind in ["swing", "sweep", "spin"]:
		return
	match _atk_kind:
		"swing":
			draw_arc(Vector2(0, mid_y), 13.5, a - 1.0, a + 1.0, 10, Color(1.0, 0.55, 0.35, 0.65 * a_fade), 3.0)
			draw_arc(Vector2(0, mid_y), 13.0, a - 1.0 * (1.0 - 0.3 * p), a + 1.0, 10, Color(1.0, 0.96, 0.88, 0.9 * a_fade), 1.4)
		"spin", "sweep":
			var span := TAU if _atk_kind == "spin" else 2.2
			draw_arc(Vector2(0, mid_y), 15.5, a - span * 0.5, a + span * 0.5, 16, Color(0.85, 0.55, 1.0, 0.6 * a_fade), 3.0)
			draw_arc(Vector2(0, mid_y), 15.0, a - span * 0.5, a + span * 0.5, 16, Color(1.0, 1.0, 1.0, 0.9 * a_fade), 1.4)
		"thrust":
			var from := Vector2(0, mid_y) + adir * 4.0
			var tip := from + adir * (6.0 + 13.0 * sin(p * PI))
			draw_line(from, tip, Color(0.75, 0.88, 1.0, 0.7 * a_fade), 2.5)
			draw_line(from + adir * 2.0, tip, Color(1.0, 1.0, 1.0, 0.95 * a_fade), 1.2)
		"bite":
			draw_arc(Vector2(0, mid_y) + adir * 7.0, 6.0, a - 0.9, a + 0.9, 8, Color(1.0, 0.4, 0.4, 0.85 * a_fade), 2.2)
		"cast":
			draw_circle(Vector2(0, mid_y) + adir * 6.0, 2.0 + 2.5 * (1.0 - p), Color(0.65, 0.85, 1.0, 0.65 * a_fade))
		"shoot", "throw":
			draw_circle(Vector2(0, mid_y) + adir * 6.0, 2.2 * (1.0 - p), Color(1.0, 0.92, 0.65, 0.8 * a_fade))
		"howl":
			draw_arc(Vector2(0, mid_y - 2.0), 5.0 + p * 14.0, 0.0, TAU, 16, Color(1.0, 0.85, 0.45, (1.0 - p) * 0.75), 1.5)

func _draw() -> void:
	if camera == null:
		return
	var face_angle := face_turn()
	if kind == EnemyKind.Kind.SHADOW:
		# 影の敵は体が見えない（地面の影だけ）。当たった直後と、ためている間だけ姿が出る
		draw_circle(Vector2.ZERO, 6.0, Color(0, 0, 0, 0.45))
		if _hit_flash <= 0.0 and _hurt_flash <= 0.0 and lunge_phase != 1 and _atk_t <= 0.0:
			return
	else:
		_draw_shadow()
	var pose := _anim_pose(face_angle)
	var flip := flipped > 0.0
	var n := top_layers()
	_draw_stack(pose[0], 0, pose[1], pose[2], flip)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_attack_fx(n)
	var top := -n * layer_step()
	if stunned > 0.0 or flip:
		for k in 3:
			var a := _bob * 5.0 + k * TAU / 3.0
			draw_rect(Rect2(Vector2(cos(a) * 5.0, top - 3.0 + sin(a) * 1.5) - Vector2.ONE, Vector2(2, 2)), Color("ffe066"))
	# 傷ついたら頭の上に体力のバーを出す（擬態箱は目を覚ますまで出さない）
	if walker.alive and walker.hp < walker.max_hp and awake:
		var y := top - 6.0
		draw_rect(Rect2(-6, y, 12, 2), Color(0.1, 0.05, 0.05))
		draw_rect(Rect2(-6, y, 12.0 * walker.hp / walker.max_hp, 2), Color("e74c3c"))
