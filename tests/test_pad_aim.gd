extends GutTest
## ゲームパッドで狙う（2026-11-29）

func test_cursor_ignores_small_tilt_and_grows_with_tilt():
	assert_eq(PadAim.cursor_step(Vector2(0.1, 0.05), 0.1), Vector2.ZERO, "遊びより小さい傾きは動かない")
	var half := PadAim.cursor_step(Vector2(0.6, 0.0), 0.1)
	var full := PadAim.cursor_step(Vector2(1.0, 0.0), 0.1)
	assert_gt(half.x, 0.0)
	assert_gt(full.x, half.x * 1.5, "大きく傾けるほど速い")
	assert_almost_eq(full.x, PadAim.SPEED * 0.1, 0.01)
	assert_eq(full.y, 0.0)

func test_trigger_presses_once_with_gap():
	var a := PadAim.new()
	assert_eq(a.trigger(0.2), 0)
	assert_eq(a.trigger(0.7), 1, "深く引くと押す")
	assert_eq(a.trigger(0.5), 0, "少し戻しても押したまま")
	assert_eq(a.trigger(0.9), 0)
	assert_eq(a.trigger(0.1), -1, "放す")
	assert_eq(a.trigger(0.1), 0)
