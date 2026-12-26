class_name StoryKing
extends RefCounted
## 闇の王（伯父のガルド）の場面（2026-12-26 作り直し。筋はユーザーの決定「10年あけて作る」、言葉と動きは【提案】）。
## 正面からは、剣を振りかぶる冷たい王。うらへまわると、左手が自分の剣をつかんで はなさない。
## 合図は、はじまりの村のかくれんぼと同じ「目をかくす」しぐさ（姿 cover）と「見える ものが、すべてじゃない」。
## 場所（FieldScenes.points）：boss 王のいる所・before その前（主人公が立つ）・behind うら・side となり（かぶとが落ちる）。

const S := Vector2(0, 1)
const N := Vector2(0, -1)
const GOLD := StoryScenes.GOLD
const DARK := StoryScenes.DARK
const PALE := StoryScenes.PALE

## はじめて向かいあったとき
const INTRO := "……灯りの においが する……。"
const INTRO_FRAGS := "……その 灯り……。\n……リ……ナ……？"
const LEFT_HAND := "左手が、剣を つかんで\nふるえている。"
const NAMES := {"bare": "ガルド", "far": "ガルドの声"}

## その側（v：見る物から見た向き）に立って見るときの、カメラの角度。
static func angle_from(v: Vector2) -> float:
	return atan2(-v.x, v.y)

static func _dir(pts: Dictionary) -> Vector2:
	var d := Vector2(pts.get("before", Vector2i(0, 1))) - Vector2(pts.get("boss", Vector2i.ZERO))
	return d.normalized() if d.length() > 0.1 else S

static func _front(pts: Dictionary) -> float:
	return angle_from(_dir(pts)) + 0.16

static func _back(pts: Dictionary) -> float:
	return angle_from(-_dir(pts)) - 0.42

## 大きい王が、寄っても画面に収まるように、頭の高さを見る。
static func _aim(pts: Dictionary, sec := 0.8, up := 1.6) -> Array:
	return ["cam&", "boss", sec, float(pts.get("level", 0)) + up]

## 戦う前：目をかくすしぐさ → 振りかぶる → うらから見ると、左手が止めている。
static func intro(frags: bool, pts: Dictionary) -> Array:
	return [
		["spawn", "king", "king", "boss", _dir(pts)], ["bgm", ""], ["walk", "hero", "step_in", 34.0], ["emote", "hero", "!"], ["cam&", "boss", 1.3], ["turn_to", _front(pts), 1.3], ["wait", 0.3],
		["sfx", "growl"], ["shake", 2.0], ["grains", "king", DARK, 36, 34.0, 26.0], ["say", "king", INTRO_FRAGS if frags else INTRO],
		["pose", "king", "cover"], ["wait", 0.9], ["emote", "hero", "?", 1.0],
		["pose", "king", "hold"], ["sfx", "growl"], ["shake", 2.0], ["grains", "king", DARK, 30, 40.0, 30.0], ["zoom&", 2.0, 0.8], _aim(pts, 0.8, 2.6), ["wait", 0.5],
		["look", _back(pts), "うらから 見てみよう（%s・%s・右ドラッグ）" % [KeyBinds.label("cam_left"), KeyBinds.label("cam_right")], {"sec": 9.0}],
		["shiver", "king", 1.8], ["emote&", "hero", "!"], ["say", "", LEFT_HAND], ["zoom&", 1.0, 0.7], ["turn_to", pts.get("angle", 0.0), 0.9],
		["light", "hero", 46], ["bgm", "last"], ["sfx", "roar"], ["fx", "ring", "king"], ["shake", 3.5], ["wait", 0.7],
		["cam", "hero", 0.6], ["hop", "hero"],
	]

## 王がひざをつき、主人公が前に立つ
static func _kneel(pts: Dictionary) -> Array:
	return [
		["spawn", "king", "king", "boss", _dir(pts)], ["pose", "king", "kneel"], ["cam&", "boss", 0.7], ["shake", 2.5], ["sfx", "stomp"],
		["walk&", "hero", "before", 60.0], ["turn_to", _front(pts), 1.1], ["sync"], ["face", "hero", "king"],
	]

## かけらが足りない：かぶとは割れずに残る。
static func fall(pts: Dictionary) -> Array:
	var p: Array = Story.BOSS_BEATS[Story.DARK_KING]
	return _kneel(pts) + [
		["say", "", p[0]], ["shiver", "king", 1.6], ["pose", "king", "cover"], ["wait", 0.4], ["say", "", p[1]], ["emote", "hero", "!"],
		["pose", "king", "kneel"], ["grains", "king", DARK, 70, 70.0, 34.0, 2.2], ["sfx", "boss_die"], ["vanish&", "king", 1.6], ["shake", 2.0], ["wait", 0.9],
		["spawn", "helmet", "helmet", "boss", _dir(pts)], ["sfx", "land"], ["zoom&", 2.0, 0.8], ["say", "", p[2]],
		["emote&", "hero", "dots", 1.6], ["say", "", p[3]], ["zoom", 1.0, 0.6],
	]

## かけらがそろっている：かぶとが割れて、ガルドの顔。
static func garde(pts: Dictionary) -> Array:
	var p: Array = Story.GARDE_BEAT
	return _kneel(pts) + [
		["zoom&", 2.0, 0.8], _aim(pts), ["shiver", "king", 1.4], ["wait", 1.0], ["sfx", "crack"], ["flash", 0.3], ["grains", "king", DARK, 60, 60.0, 34.0],
		["hide", "king"], ["spawn", "bare", "king_bare", "boss", _dir(pts)], ["pose", "bare", "kneel"], ["throw", "king", "side", "helmet", 0.6], ["wait", 0.6],
		["spawn", "helmet", "helmet_back", "side", _dir(pts)], ["sfx", "land"], ["bgm", "lullaby_sad"], ["say", "", p[0]],
	] + _behind(p, pts)

## あとでかけらをそろえて、村の跡の かぶとの前に もどったとき。
static func late(pts: Dictionary) -> Array:
	var p: Array = Story.GARDE_LATE
	return [
		["spawn", "helmet", "helmet", "boss", _dir(pts)], ["cam&", "helmet", 0.7], ["walk&", "hero", "before", 60.0], ["turn_to", _front(pts), 1.1], ["sync"], ["face", "hero", "helmet"], ["zoom&", 2.0, 0.8],
		["light", "hero", 70], ["sfx", "seal"], ["flow", "hero", "helmet", GOLD, 60], ["bgm", "lullaby_sad"], ["say", "", p[0]],
		["flash", 0.3], ["hide", "helmet"], ["spawn", "bare", "king_bare", "boss", _dir(pts)], ["pose", "bare", "kneel"], ["light", "hero", 0], _aim(pts), ["appear", "bare", 1.4],
		["spawn", "helmet", "helmet_back", "side", _dir(pts)],
	] + _behind(p, pts)

## 「見える ものが……」。うらへまわると、左手が剣をつかんでいる。からっぽのよろいが光になり、かぶとをセナへ。
static func _behind(p: Array, pts: Dictionary) -> Array:
	return [
		["pose", "bare", ""], ["wait", 0.3], ["say", "bare", p[1]], ["pose", "bare", "cover"], ["wait", 0.4], ["say", "bare", p[2]], ["emote", "hero", "!"],
		["pose", "bare", "hold"], ["zoom", 1.0, 0.5], ["go", "behind", "うらへ まわろう", {"range": 15.0, "sec": 14.0}],
		["face", "hero", "bare"], _aim(pts, 0.8, 1.0), ["zoom&", 2.0, 0.9], ["turn_to", _back(pts), 1.4], ["shiver", "bare", 1.6], ["say", "", p[3]],
		["emote", "hero", "tear", 1.4], ["say", "bare", p[4]], ["pose", "bare", ""], ["sfx", "land"], ["wait", 0.4], ["say", "bare", p[5]],
		["light", "bare", 60], ["grains", "bare", GOLD, 90, 26.0, 60.0, 2.6], ["sfx", "seal"], ["vanish&", "bare", 2.4], ["say", "", p[6]], ["light", "bare", 0],
		["cam&", "helmet", 0.7], ["walk", "hero", "helmet", 40.0], ["face", "hero", "helmet"], ["pose", "hero", "kneel"], ["emote", "hero", "light", 1.4], ["say", "", p[7]],
		["stage", {"set": "mist", "air": "mist", "cam": Vector2(6.6, 4.4), "angle": 0.1, "bgm": "lullaby_sad",
			"actors": {"sena": ["hunter", Vector2(4.6, 5.4), S], "hero": ["hero", Vector2(12.6, 5.4), Vector2(-1, 0)]}}],
		["walk&", "hero", Vector2(7.4, 5.4), 46.0], ["wait", 0.9], ["face", "sena", "hero"], ["emote", "sena", "!"], ["sync"],
		["zoom&", 2.0, 0.8], ["pose", "hero", "reach"], ["spawn", "helmet", "helmet_back", Vector2(6.3, 5.4), S], ["sfx", "land"], ["pose", "hero", ""], ["wait", 0.7],
		["walk", "sena", Vector2(5.4, 5.4), 26.0], ["pose", "sena", "kneel"], ["air", "dawn"], ["wait", 0.6], ["pose", "sena", "reach"], ["emote", "sena", "tear", 1.6], ["say", "sena", p[8]], ["wait", 0.5],
	]
