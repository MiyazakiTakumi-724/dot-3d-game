class_name HeroAnim
extends RefCounted
## 主人公の動き。今どの姿（HeroModel.clip_of の pose）の、はじめから何秒目（clock）かを決める。描画に依存しないので単体テストできる。
## 歩く：歩いた距離で足を出す（足が滑って見えないよう、時間でなく距離で進める。walk_phase）。
## 少しの間だけの動き（鉄球を放す・拾う・剣を振る・弓を放す・杖をふるう・薬を飲む・門を押す・着地）は play_* で始める。
## どの動きも、見せきる時間（CORE）と、立ち止まっていれば見せる余韻（FULL まで）がある。歩き出すと余韻は消える（操作を待たせない）。
## 剣は、続けて振ると slash → slash2 → slash3 と変わる（2026-12-29、ユーザーの「連続攻撃したとき用に3つ」）。
## 倒れる（play_die）・奈落に落ちる（play_fall）は、revive まで続く。
## 姿の優先：倒れる・落ちる ＞ 回避 ＞ 少しの間の動き ＞ のけぞる ＞ よじ登る ＞ 弓を溜める ＞ 落ちている ＞ 着地 ＞ しゃがむ ＞ 歩く・立つ。

const STEP_PX := 5.0  ## 足を1回出すあいだに進む距離（ゲームの座標のpx）。4回で、歩く絵が1まわり
const SNEAK_PX := 3.5
## 姿 → [見せきる秒, 終わりまでの秒]。終わりまでの秒は、絵のコマの時間の合計（test_hero_anim が、絵と合うか確かめる）
const TIMES := {
	"slash": [0.20, 0.42], "slash2": [0.205, 0.43], "slash3": [0.275, 0.525], "release": [0.18, 0.41], "pickup": [0.14, 0.21],
	"loose": [0.12, 0.40], "cast": [0.20, 0.40], "drink": [0.45, 0.765], "land": [0.0, 0.22], "push": [0.36, 0.36],
}
const CHAIN := ["slash", "slash2", "slash3"]
const CHAIN_WAIT := 0.65  ## 前に振ってからこの秒のうちに振ると、次の振り方になる
const CAST_TIME := 0.3  ## 杖の先が光っている時間
const DRINK_TIME := 0.5  ## 薬のきらめきが上る時間
const HURT_TIME := 0.25  ## ダメージで赤く光る時間
const HURT_POSE := [0.17, 0.29]  ## のけぞる姿
const CLIMB_LIFT_PX := 6.0  ## よじ登りきる直前に、体が上がる量
const DIE_TIME := 0.9  ## 倒れて横たわるまで

enum Down { NONE, DYING, FALLING }

var _walk_dist := 0.0
var _moving := false
var _action := ""
var _action_t := 0.0  ## はじまってからの秒
var _spin_t := 0.0
var _spin_len := 0.0
var _hurt_t := 9.0  ## 当たってからの秒
var _swing_ago := 9.0
var _swings := 0
var _dodging := false
var _crouching := false
var _dropping := false
var _charge := -1.0
var _climb := 0.0
var _down := Down.NONE
var _down_t := 0.0
var _last_pose := "?"
var _pose_t := 0.0

## このフレームに足を地面に着いたか（足音を鳴らすのに使う。2026-11-26）
var stepped := false

## 毎フレーム。moved_px はこのフレームに歩いた距離（止まっていれば0）。
func update(delta: float, moved_px: float) -> void:
	_action_t += delta
	_spin_t = maxf(0.0, _spin_t - delta)
	_hurt_t += delta
	_swing_ago += delta
	if _down != Down.NONE:
		_down_t += delta
	stepped = false
	if moved_px > 0.01:
		if _moving:
			var before := int(_walk_dist / _step_px())
			_walk_dist += moved_px
			var now := int(_walk_dist / _step_px())
			stepped = now != before and now % 2 == 0 and pose() in ["walk", "sneak", "draw_walk"]  # 足が地面に着いた
		_moving = true
	else:
		_moving = false
		_walk_dist = 0.0
	if _action != "" and _action_t >= TIMES[_action][0 if _moving else 1]:
		_action = ""
	var p := pose()
	_pose_t = _pose_t + delta if p == _last_pose else 0.0
	_last_pose = p

func _step_px() -> float:
	return SNEAK_PX if _crouching else STEP_PX

func _play(action: String) -> void:
	_action = action
	_action_t = 0.0

func play_release() -> void:
	_play("release")

func play_pickup() -> void:
	if _action != "" and _action in CHAIN:
		return  # 斬りながら近くの鉄球を拾っても、斬る姿のまま
	_play("pickup")

## 剣を振る。続けて振ると、振り方が替わる。heavy（飛び降りながらの落下斬り）は、いつも頭の上から振りおろす。
func play_swing(heavy := false) -> void:
	_swings = _swings + 1 if _swing_ago < CHAIN_WAIT else 0
	if heavy:
		_swings = 2
	_swing_ago = 0.0
	_spin_t = 0.0
	_play(CHAIN[_swings % CHAIN.size()])

## 回転斬り（seconds の間に1回転）。
func play_spin(seconds: float) -> void:
	_action = ""
	_spin_t = seconds
	_spin_len = seconds

## 弓を放した。
func play_loose() -> void:
	_play("loose")

func play_cast() -> void:
	_play("cast")

func play_drink() -> void:
	_play("drink")

func play_push() -> void:
	_play("push")

func play_hurt() -> void:
	_hurt_t = 0.0

func play_land() -> void:
	if _action == "" and not _moving:
		_play("land")

## 回避ステップの間か。毎フレーム渡す。
func set_dodge(on: bool) -> void:
	_dodging = on

## しゃがんでいるか。毎フレーム渡す。
func set_crouch(on: bool) -> void:
	_crouching = on

## 段から飛び降りて、落ちている間か。毎フレーム渡す。
func set_dropping(on: bool) -> void:
	_dropping = on

## 弓のチャージ率（Bow.rate。溜めていなければ負）。毎フレーム渡す。
func set_charge(rate: float) -> void:
	_charge = rate

## よじ登りの進み具合（0〜1。PlayerMover.climb_progress）。毎フレーム渡す。
func set_climb(progress: float) -> void:
	_climb = clampf(progress, 0.0, 1.0)

## 倒れる（ひざをついてから横たわる）。
func play_die() -> void:
	_down = Down.DYING
	_down_t = 0.0

## 奈落に落ちる（両手を上げる）。
func play_fall() -> void:
	_down = Down.FALLING
	_down_t = 0.0

## 再開。すべての動きを止めて立ち姿に戻る。
func revive() -> void:
	_down = Down.NONE
	_action = ""
	_spin_t = 0.0
	_hurt_t = 9.0
	_swing_ago = 9.0
	_dodging = false
	_crouching = false
	_dropping = false
	_charge = -1.0
	_climb = 0.0
	_moving = false
	_walk_dist = 0.0

## 今の姿（HeroModel.clip_of の pose）。"" は立ち姿。
func pose() -> String:
	match _down:
		Down.DYING:
			return "down" if _down_t >= DIE_TIME else "die"
		Down.FALLING:
			return "fall"
	if _dodging:
		return "dodge"
	if _spin_t > 0.0:
		return "slash"
	if _action != "":
		return _action
	if _hurt_t < HURT_POSE[0 if _moving else 1]:
		return "hurt"
	if _climb > 0.0:
		return "climb"
	if _charge >= 0.0:
		return "draw_walk" if _moving else ("draw_full" if _charge >= 1.0 else "draw")
	if _dropping:
		return "fall"
	if _crouching:
		return "sneak" if _moving else "crouch"
	return "walk" if _moving else ""

## 今の姿がはじまってからの秒（絵のコマを選ぶ）。
func clock() -> float:
	if _down != Down.NONE:
		return _down_t
	var p := pose()
	if _spin_t > 0.0:
		return 0.08  # 剣を横いっぱいに振った姿のまま、体ごと回る
	if _action != "" and p == _action:
		return _action_t
	if p == "hurt":
		return _hurt_t
	return _pose_t if p == _last_pose else 0.0

## 歩く動きの、どこまで来たか（1で1まわり）。
func walk_phase() -> float:
	return _walk_dist / (_step_px() * 4.0)

## 向きに足す回転（ラジアン）。回転斬りだけ（ほかの体のひねりは、絵の中にある）。
func twist() -> float:
	if _down != Down.NONE or _spin_t <= 0.0:
		return 0.0
	var k := 1.0 - _spin_t / _spin_len
	return TAU * (k + 0.08 * sin(TAU * k))

## よじ登りで体が上がる量（ゲームの座標のpx）。
func climb_lift() -> float:
	return CLIMB_LIFT_PX * _climb if _down == Down.NONE else 0.0

## 杖の先の光の強さ（0〜1）。
func cast_flash() -> float:
	return maxf(0.0, 1.0 - _action_t / CAST_TIME) if _action == "cast" else 0.0

## ダメージの赤い光の強さ（0〜1）。
func hurt_flash() -> float:
	return maxf(0.0, 1.0 - _hurt_t / HURT_TIME)

## 薬を飲んでいる進み具合（0〜1。飲んでいなければ負）。回復のきらめきに使う。
func drink_progress() -> float:
	return _action_t / DRINK_TIME if _action == "drink" and _action_t < DRINK_TIME else -1.0
