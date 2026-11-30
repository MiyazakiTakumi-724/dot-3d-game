extends GutTest
## 幻の橋の瞳の印から立ちのぼる光の粒（2026-11-29）

func test_motes_rise_and_fade_in_and_out():
	var s: RuneShimmer = autofree(RuneShimmer.new())
	for i in RuneShimmer.MOTES:
		var m := s.mote(i)
		assert_lte((m[0] as Vector2).y, 3.0, "粒は印より上へ")
		assert_between(float(m[1]), 0.0, 1.0)
	var y0: float = (s.mote(0)[0] as Vector2).y
	s._t = RuneShimmer.PERIOD * 0.3
	assert_lt((s.mote(0)[0] as Vector2).y, y0, "時間がたつと上がる")
