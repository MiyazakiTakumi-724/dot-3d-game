extends GutTest
## 主人公の動き（HeroAnim）。歩いた距離で足を出し、鉄球を放す・拾う・剣を振る・着地の動きを、時間で決める。

var a: HeroAnim

func before_each():
	a = HeroAnim.new()

## 進める（小さく刻む。距離は1秒あたり speed）。
func _run(seconds: float, speed := 0.0) -> void:
	var n := maxi(1, roundi(seconds / 0.01))
	for i in n:
		a.update(seconds / n, speed * seconds / n)

## 止まっている間は立ち姿。歩き出すとすぐ歩く姿になり、足は時間でなく距離で進む
func test_walk_cycle_by_distance():
	assert_eq(a.pose(), "")
	a.update(0.016, 1.0)
	assert_eq(a.pose(), "walk")
	assert_almost_eq(a.walk_phase(), 0.0, 0.01, "歩き出しは、いつも同じ足から")
	a.update(0.016, HeroAnim.STEP_PX * 2.0)
	assert_almost_eq(a.walk_phase(), 0.5, 0.01, "半まわりで、もう片方の足")
	a.update(5.0, HeroAnim.STEP_PX * 2.0)
	assert_almost_eq(a.walk_phase(), 1.0, 0.01, "かかった時間には よらない")
	a.update(0.016, 0.0)
	assert_eq(a.pose(), "")

func test_footsteps_twice_per_cycle():
	var n := 0
	a.update(0.016, 0.1)
	for i in 40:  # 歩く絵の2まわり
		a.update(0.016, HeroAnim.STEP_PX * 0.2)
		n += int(a.stepped)
	assert_eq(n, 4)

## 動きの長さ（TIMES の2つ目）は、絵のコマの時間の合計と同じ（途中で切れたり、止まって見えたりしない）
func test_times_match_the_drawings():
	for p: String in HeroAnim.TIMES:
		var held: String = {"loose": "bow_1", "cast": "staff_fire_3"}.get(p, "sword_1")
		var clip := HeroModel.clip_of(held, p)
		assert_almost_eq(float(HeroAnim.TIMES[p][1]), HeroModel.sheet(held).seconds(clip), 0.011, p)
		assert_lte(float(HeroAnim.TIMES[p][0]), float(HeroAnim.TIMES[p][1]), p)

## 鉄球を放すと、少しの間「両手を前に出した」姿になる（歩いていても）。余韻は、歩き出すと消える
func test_release_pose_for_a_moment():
	a.play_release()
	a.update(0.016, 1.0)
	assert_eq(a.pose(), "release")
	_run(HeroAnim.TIMES["release"][0], 60.0)
	assert_eq(a.pose(), "walk")
	a.update(0.016, 0.0)
	a.play_release()
	_run(HeroAnim.TIMES["release"][0] + 0.05)
	assert_eq(a.pose(), "release", "立ち止まっていれば、余韻まで見せる")
	_run(0.4)
	assert_eq(a.pose(), "")

func test_pickup_crouches_and_returns():
	a.play_pickup()
	assert_eq(a.pose(), "pickup")
	_run(0.3)
	assert_eq(a.pose(), "")
	a.play_swing()
	a.play_pickup()
	assert_eq(a.pose(), "slash", "斬りながら拾っても、斬る姿のまま")

## 続けて振ると3つの振り方が順に出て、また1つ目へ戻る。間があくと1つ目から（2026-12-29、ユーザーの依頼）
func test_three_hit_chain():
	var seen := []
	for i in 4:
		a.play_swing()
		seen.append(a.pose())
		_run(0.4)
	assert_eq(seen, ["slash", "slash2", "slash3", "slash"])
	_run(HeroAnim.CHAIN_WAIT)
	a.play_swing()
	assert_eq(a.pose(), "slash", "間があいたら、はじめから")
	a.play_swing(true)
	assert_eq(a.pose(), "slash3", "落下斬りは、いつも振りおろす")
	assert_almost_eq(a.clock(), 0.0, 0.001, "振るたびに、絵は はじめから")

## 回転斬りは1回転する。振る絵そのものは、向きを変えない
func test_spin_turns_once():
	a.play_swing()
	assert_eq(a.twist(), 0.0)
	a.play_spin(0.4)
	assert_eq(a.pose(), "slash")
	a.update(0.2, 0.0)
	assert_almost_eq(a.twist(), PI, 0.01)
	a.update(0.3, 0.0)
	assert_eq(a.twist(), 0.0)
	assert_eq(a.pose(), "")

func test_land_only_when_standing():
	a.play_land()
	assert_eq(a.pose(), "land")
	a.update(0.016, 1.0)
	assert_eq(a.pose(), "walk", "歩き出したら待たせない")
	a.play_land()
	assert_eq(a.pose(), "walk")

## 弓を溜めている間は引く姿。溜めきると引ききった姿。歩きながらも引ける。放すと放した姿
func test_bow_draw_and_loose():
	a.set_charge(0.5)
	assert_eq(a.pose(), "draw")
	a.set_charge(1.0)
	assert_eq(a.pose(), "draw_full")
	a.update(0.016, 1.0)
	assert_eq(a.pose(), "draw_walk")
	a.update(0.016, 0.0)
	a.set_charge(-1.0)
	a.play_loose()
	assert_eq(a.pose(), "loose")
	_run(0.5)
	assert_eq(a.pose(), "")

## 杖をふるう・薬を飲む・門を押す姿は、それぞれ少しの間。杖の先が光る
func test_cast_drink_push():
	a.play_cast()
	assert_eq(a.pose(), "cast")
	assert_gt(a.cast_flash(), 0.0)
	_run(0.5)
	assert_eq(a.pose(), "")
	assert_eq(a.cast_flash(), 0.0)
	a.play_drink()
	assert_eq(a.pose(), "drink")
	assert_gte(a.drink_progress(), 0.0)
	_run(1.0)
	assert_lt(a.drink_progress(), 0.0)
	a.play_push()
	assert_eq(a.pose(), "push")

## よじ登っている間は両手を上げ、進むほど体が上がる
func test_climb_pose_lifts():
	a.set_climb(0.5)
	assert_eq(a.pose(), "climb")
	assert_gt(a.climb_lift(), 0.0)
	a.set_climb(0.0)
	assert_eq(a.climb_lift(), 0.0)

## ダメージを受けると一瞬赤く光り、のけぞる。攻撃の途中なら、攻撃の姿のまま
func test_hurt_flash_and_recoil():
	a.play_hurt()
	assert_gt(a.hurt_flash(), 0.0)
	assert_eq(a.pose(), "hurt")
	a.play_swing()
	assert_eq(a.pose(), "slash")
	_run(0.6)
	assert_eq(a.hurt_flash(), 0.0)
	assert_eq(a.pose(), "")

func test_crouch_and_drop():
	a.set_crouch(true)
	assert_eq(a.pose(), "crouch")
	a.update(0.016, 1.0)
	assert_eq(a.pose(), "sneak")
	a.set_dropping(true)
	assert_eq(a.pose(), "fall")
	a.set_dodge(true)
	assert_eq(a.pose(), "dodge")

## 倒れると、ひざをついてから横たわる（歩いても変わらない）。奈落に落ちるときは両手を上げる。再開で元に戻る
func test_die_and_revive():
	a.play_die()
	a.update(0.05, 0.0)
	assert_eq(a.pose(), "die")
	a.update(HeroAnim.DIE_TIME, 3.0)
	assert_eq(a.pose(), "down")
	a.revive()
	assert_eq(a.pose(), "")
	a.play_fall()
	assert_eq(a.pose(), "fall")
	a.revive()
	assert_eq(a.pose(), "")
