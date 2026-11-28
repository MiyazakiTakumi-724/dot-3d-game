class_name PadAim
extends RefCounted
## ゲームパッドで狙う（2026-11-29、桜井さんの原則 #195 のあと）。
## このゲームの狙いはマウスのカーソル（鉄球を落とす所・剣を振る向き・弓と魔法）なので、
## 右スティックでカーソルを動かし、RT（右のトリガー）を左クリックにする。PadCursor がこれを使う。

## スティックを倒しきったときのカーソルの速さ（画面の px/秒。画面の幅は640）
const SPEED := 440.0
const DEADZONE := 0.2
## トリガーを押した・放したとみなす深さ（間をあけて、ぶれで何度も押さない）
const TRIGGER_ON := 0.55
const TRIGGER_OFF := 0.35

var trigger_down := false

## スティックの傾きから、この時間に動かすカーソルの量。小さく傾けるとゆっくり（細かく狙える）。
static func cursor_step(stick: Vector2, delta: float) -> Vector2:
	var l := stick.length()
	if l < DEADZONE:
		return Vector2.ZERO
	var k := minf((l - DEADZONE) / (1.0 - DEADZONE), 1.0)
	return stick / l * k * k * SPEED * delta

## トリガーの深さから、押し始め +1・放した -1・変わらない 0。
func trigger(value: float) -> int:
	if not trigger_down and value >= TRIGGER_ON:
		trigger_down = true
		return 1
	if trigger_down and value <= TRIGGER_OFF:
		trigger_down = false
		return -1
	return 0
