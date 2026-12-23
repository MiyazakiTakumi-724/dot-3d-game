class_name ShrineTwin
extends RefCounted
## 写し身（写し身の社、2026-12-24）【提案】。主人公と同じ入力で歩くが、カメラの向きに関係なく、上を押すといつも北へ歩く。
## 段の決まりは主人公のはじめと同じ（1段登る・3段まで飛び降りる）。

var mover: PlayerMover
var _touch := 0.0
## 触れた敵を斬る間（秒）と届く距離（px）
const HIT_EVERY := 0.6
const HIT_RANGE := 14.0

static func make(m: HeightMap, at: Vector2i) -> ShrineTwin:
	var t := ShrineTwin.new()
	t.mover = PlayerMover.new(m, MovementRules.new())
	t.mover.place(at)
	return t

## walk は主人公の入力（画面の向き × 速さ px/秒）。
func step(walk: Vector2, delta: float) -> void:
	_touch = maxf(0.0, _touch - delta)
	if walk != Vector2.ZERO:
		mover.move(walk * delta, delta)

func on_pair(g: Gimmick, hero: Vector2i) -> bool:
	return g.kind == Gimmick.Kind.TWIN and hero == g.trigger[0] and mover.cell() == g.trigger[1]

## at の敵を斬れるか（斬ったら、次まで HIT_EVERY 秒待つ）。
func try_hit(at: Vector2, h: int) -> bool:
	if _touch > 0.0 or absi(h - mover.height) > 0 or at.distance_to(mover.pos) > HIT_RANGE:
		return false
	_touch = HIT_EVERY
	return true
