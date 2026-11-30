extends GutTest
## 敵が主人公に気づく・見失う（2026-11-30 感知範囲の調整）。

func test_notices_within_range_only():
	var a := Awareness.new(60.0)
	assert_false(a.update(0.1, 80.0))
	assert_true(a.update(0.1, 50.0))
	assert_true(a.just_noticed)
	a.update(0.1, 50.0)
	assert_false(a.just_noticed)  # 気づいた合図は1回だけ

## 一度気づくと、見つける距離の外へ少し出たくらいでは あきらめない
func test_keeps_chasing_a_bit_farther():
	var a := Awareness.new(60.0)
	a.update(0.1, 50.0)
	assert_true(a.update(1.0, 90.0))  # 60 × 1.6 = 96 まで追う
	assert_almost_eq(a.chase_range(), 96.0, 0.01)

## 追う距離の外に しばらくいると見失い、ふだんの歩き方に戻る
func test_gives_up_after_a_while():
	var a := Awareness.new(60.0)
	a.update(0.1, 50.0)
	assert_true(a.update(Awareness.GIVE_UP - 0.1, 150.0))
	assert_false(a.update(0.2, 150.0))
	assert_eq(a.chase_range(), 0.0)

## 遠くから撃たれても、撃たれたら気づいて寄ってくる
func test_hurt_makes_it_notice_from_anywhere():
	var a := Awareness.new(60.0)
	a.hurt()
	assert_true(a.update(0.1, 300.0))
	assert_true(a.just_noticed)
	assert_gt(a.chase_range(), 300.0)
	assert_true(a.update(Awareness.HURT_ALERT - 0.2, 300.0))  # 撃たれて少しの間は追い続ける
	assert_true(a.update(0.3, 300.0))  # 撃たれた分が切れても、すぐには あきらめない
	assert_false(a.update(Awareness.GIVE_UP, 300.0))

## 画面の外からは気づかない（見つける距離は画面の半分の高さくらいまで）
func test_notice_range_is_capped_to_the_screen():
	for k in EnemyKind.Kind.values():
		assert_lte(EnemyKind.notice_range(k), Awareness.SCREEN_CAP, EnemyKind.name_of(k))
		assert_gt(EnemyKind.notice_range(k), 0.0, EnemyKind.name_of(k))
