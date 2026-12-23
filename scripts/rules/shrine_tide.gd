class_name ShrineTide
extends RefCounted
## 満ち引きする溶岩（火口の炉、2026-12-24）【提案】。決まった順に高さが変わり、くり返す。溶岩の高さより低い床が沈む。

## 次に高くなるまで、この秒を切ったら知らせる
const WARN := 1.0

var steps: Array = []
var time := 0.0

static func from_data(d: Array) -> ShrineTide:
	var t := ShrineTide.new()
	t.steps = d
	return t

func period() -> float:
	var sum := 0.0
	for s in steps:
		sum += s[1]
	return sum

func _index(t: float) -> Array:
	var left := fposmod(t, period())
	for i in steps.size():
		if left < steps[i][1]:
			return [i, steps[i][1] - left]
		left -= steps[i][1]
	return [0, steps[0][1]]

func level_at(t: float) -> int:
	return steps[_index(t)[0]][0]

func level() -> int:
	return level_at(time)

func max_level() -> int:
	var h := 0
	for s in steps:
		h = maxi(h, s[0])
	return h

func covers(h: int) -> bool:
	return h < level()

## もうすぐ高くなるか（ふちが光る・音）。
func rising_soon() -> bool:
	var i := _index(time)
	return i[1] <= WARN and steps[(i[0] + 1) % steps.size()][0] > steps[i[0]][0]
