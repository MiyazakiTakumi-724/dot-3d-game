class_name ShrineLift
extends RefCounted
## 向きでせり上がる石（古城のからくり蔵、2026-12-24）【提案】。青（NS）は北か南、赤（EW）は東か西を画面の上にすると上がる。
## 乗っている主人公・鉄球・敵も、いっしょに上がり下がりする。

enum Axis { NS, EW }
## 向きの境目で行ったり来たりしないためのゆとり
const HOLD := 0.12

var cell := Vector2i.ZERO
var axis := Axis.NS
var low := 0
var high := 0

static func from_data(d: Array) -> ShrineLift:
	var l := ShrineLift.new()
	l.cell = d[0]
	l.axis = Axis[d[1]]
	l.low = d[2]
	l.high = d[3]
	return l

## 今どちらの向きで見ているか。before は前の向き（境目では変えない）。before が負なら近い方。
static func view_axis(angle: float, before := -1) -> int:
	var d := absf(cos(angle)) - absf(sin(angle))
	if before >= 0 and absf(d) < HOLD:
		return before
	return Axis.NS if d >= 0.0 else Axis.EW

func height_for(view: int) -> int:
	return high if view == axis else low

func apply(m: HeightMap, view: int) -> void:
	m.set_height(cell, height_for(view))
