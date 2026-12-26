extends GutTest
## 場面の人が、画面の上の黒い帯や、下の言葉の箱で見切れないようにする（SceneFrame。2026-12-27 のユーザーの指摘
## 「リナのリアクションが上に見切れてた。見切れてるとこないか他にも探して」）。

const SAFE := Rect2(4, 14, 312, 100)

func _one(x: float, top: float, feet: float, must := true) -> Dictionary:
	return {"x0": x - 7.0, "x1": x + 7.0, "top": top, "chest": lerpf(top, feet, 0.6), "feet": feet, "must": must}

func test_nothing_moves_when_everyone_fits():
	assert_eq(SceneFrame.settle([_one(160, 40, 70)], SAFE, Vector2.ZERO), Vector2.ZERO)

func test_a_cut_head_pulls_the_picture_down():
	assert_eq(SceneFrame.settle([_one(160, 4, 40)], SAFE, Vector2.ZERO), Vector2(0, 10))

func test_feet_behind_the_words_push_the_picture_up():
	assert_eq(SceneFrame.settle([_one(160, 80, 120)], SAFE, Vector2.ZERO), Vector2(0, -6))

func test_the_head_wins_over_the_feet():
	assert_eq(SceneFrame.settle([_one(160, 4, 150)], SAFE, Vector2.ZERO).y, 10.0, "大きいぬしは、顔を見せる")

func test_the_picture_stays_where_it_was_settled():
	assert_eq(SceneFrame.settle([_one(160, 40, 70)], SAFE, Vector2(0, 10)), Vector2(0, 10), "印が消えても、がくがく戻らない")
	assert_eq(SceneFrame.settle([_one(160, 40, 110)], SAFE, Vector2(0, 10)), Vector2(0, 4), "収まらない分だけ戻す")

func test_listeners_are_shown_when_there_is_room():
	assert_eq(SceneFrame.settle([_one(160, 40, 70), _one(200, 6, 36, false)], SAFE, Vector2.ZERO).y, 8.0)
	assert_eq(SceneFrame.settle([_one(160, 74, 112), _one(200, 6, 36, false)], SAFE, Vector2.ZERO).y, 8.0, "話す人の足もとより、聞く人の頭")
	assert_eq(SceneFrame.settle([_one(160, 74, 112), _one(200, -30, 20, false)], SAFE, Vector2.ZERO).y, 0.0, "ほとんど外にいる人までは追わない")

func test_sides_too():
	assert_eq(SceneFrame.settle([_one(6, 40, 70)], SAFE, Vector2.ZERO).x, 5.0)
	assert_eq(SceneFrame.settle([_one(316, 40, 70)], SAFE, Vector2.ZERO).x, -7.0)

## 画面の外から声だけ聞こえる人を、カメラが追いかけない。
func test_a_voice_from_outside_is_left_outside():
	assert_eq(SceneFrame.settle([_one(-60, 40, 70)], SAFE, Vector2.ZERO), Vector2.ZERO)
	assert_eq(SceneFrame.settle([_one(160, -120, -80)], SAFE, Vector2.ZERO), Vector2.ZERO)
