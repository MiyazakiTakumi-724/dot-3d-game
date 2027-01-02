class_name TownRaid
extends RefCounted
## 町への襲撃（2027-01-02）。地方のぬしを2体倒したあと、町に戻ると起きる。ハナとおばあさんを守って戦う。
## だれも死なない。ふたりが囲まれて動けなくなるか、主人公が倒れたら、この戦いのはじめからやり直す。
## ここは波の順番と、ふたりの無事のゲージだけ。画面の中で動かすのは FieldRaid、前後の場面は StoryRaid。数値は【提案】。

## 守りきったことを覚える run.flags のキー
const DONE := "raid_done"
const REGION := 2
const AREA := "town"

## 主人公のはじめのマスと、ふたりのいるマス（南に3段高い台地のふち。上から鉄球を落とせる）
const START := Vector2i(18, 17)
const HANA := Vector2i(20, 20)
const GRANNY := Vector2i(21, 20)
## 魔物が囲むマス（ふたりのいるマスには入れない）
const RING := [Vector2i(19, 20), Vector2i(20, 19), Vector2i(21, 19), Vector2i(22, 20), Vector2i(20, 21), Vector2i(21, 21)]
## 魔物の入ってくる所。北はセナが止めている
const GATES := {
	"e": [Vector2i(33, 15), Vector2i(33, 16), Vector2i(33, 17)],
	"w": [Vector2i(3, 15), Vector2i(3, 16), Vector2i(3, 17)],
}
const GATE_NAMES := {"e": "東", "w": "西"}

## 波：say はじめに出す言葉、foes は [種類, 入口, 何秒後]
const WAVES := [
	{"say": "東から、魔物が来る", "foes": [
		[EnemyKind.Kind.WEAK, "e", 0.0], [EnemyKind.Kind.WEAK, "e", 1.0], [EnemyKind.Kind.WEAK, "e", 3.5]]},
	{"say": "東から、また来る", "foes": [
		[EnemyKind.Kind.MELEE, "e", 0.0], [EnemyKind.Kind.MELEE, "e", 2.0], [EnemyKind.Kind.WEAK, "e", 5.0]]},
	{"say": "こんどは、西だ", "foes": [
		[EnemyKind.Kind.MELEE, "w", 0.0], [EnemyKind.Kind.WEAK, "w", 1.5], [EnemyKind.Kind.MELEE, "w", 5.0]]},
	{"say": "両方から来る！", "foes": [
		[EnemyKind.Kind.CHARGER, "e", 0.0], [EnemyKind.Kind.WEAK, "w", 2.0], [EnemyKind.Kind.MELEE, "w", 5.0], [EnemyKind.Kind.WEAK, "e", 8.0]]},
]
## 波をしのぐと、家の窓からミナが薬を投げてくれる（最大いのちのこの割合だけ戻る。この間は休めないので、全部戻す）
const MEDICINE := 1.0
## 波と波の間（はじめは、少し長く待つ）
const FIRST_WAIT := 2.5
const WAIT := 2.0

## ふたりの無事：1体に囲まれていると、この秒でなくなる（2体なら半分）。だれもそばにいなければ、ゆっくり戻る
const HOLD_SECONDS := 20.0
const CALM := 0.25
## 「そばにいる」距離（px）
const REACH := 30.0

var wave := -1
## やり直した回数。町を出て鍛えられないので、1回ごとに魔物のレベルを1つ下げ、2回目からは波ごとの数も減らす（だれでも先へ進めるように）
var tries := 0
var _wait := FIRST_WAIT
var _clock := 0.0
var _next := 0
var _hold := HOLD_SECONDS

## 次に町へ戻ると起きるか。闇の騎士を倒したあと（前のセーブ）では起きない。
static func due(run: RunState) -> bool:
	return Story.region_count(run) >= REGION and not run.flags.get(DONE, false) and not Story.midpoint(run)

## 1フレーム進める。alive は残っている魔物の数。いま出す魔物（WAVES の foes の1つ）を返す。
func step(delta: float, alive: int) -> Array:
	var out := []
	if wave < 0 or _cleared(alive):
		if wave >= WAVES.size() - 1:
			return out
		_wait -= delta
		if _wait > 0.0:
			return out
		wave += 1
		_wait = WAIT
		_clock = 0.0
		_next = 0
	var now := foes()
	while _next < now.size() and now[_next][2] <= _clock + 0.0001:
		out.append(now[_next])
		_next += 1
	_clock += delta
	return out

func _cleared(alive: int) -> bool:
	return wave >= 0 and alive <= 0 and _next >= foes().size()

## いまの波の魔物。2回やり直したら1体、3回なら2体減る（少なくとも2体）。
func foes() -> Array:
	var all: Array = WAVES[wave]["foes"]
	return all.slice(0, maxi(2, all.size() - maxi(0, tries - 1)))

## i 番目の魔物が囲みに行くマス（近い3つに分かれる）。
static func ring_cell(from: Vector2, i: int) -> Vector2i:
	var cells := RING.duplicate()
	cells.sort_custom(func(a, b): return HeightMap.cell_center(a).distance_squared_to(from) < HeightMap.cell_center(b).distance_squared_to(from))
	return cells[i % 3]

func won(alive: int) -> bool:
	return wave == WAVES.size() - 1 and _cleared(alive)

## near 体の魔物に囲まれている間、ふたりの無事が減る。
func press(delta: float, near: int) -> void:
	if lost():
		return
	_hold = clampf(_hold - delta * near if near > 0 else _hold + delta * CALM, 0.0, HOLD_SECONDS)

## やり直しのあとの戦い（波とゲージは、はじめから）。
func again() -> TownRaid:
	var out := TownRaid.new()
	out.tries = tries + 1
	return out

func foe_level(base: int) -> int:
	return maxi(1, base - tries)

func rate() -> float:
	return _hold / HOLD_SECONDS

func lost() -> bool:
	return _hold <= 0.0
