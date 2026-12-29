class_name StoryKing
extends RefCounted
## 闇の王（伯父のガルド）の場面（2026-12-28 作り直し。筋はユーザーの決定、言葉と動きは【提案】。設計は docs/superpowers/specs/2026-12-28-boss-stories.md の5章）。
## 正面からは、剣を振りかぶる冷たい王。うらへまわると、塔の光に のまれた右うでを、左手が つかんで とめている（王の絵 art/sprites/king の hold・strain。
## 2026-12-28 15:32 のユーザーの指摘「何をおさえているの？」で、つかむ先を 剣から 右うでに変え、言葉でも はっきり言う）。
## ・戦う前（intro、その場）：だれなのかは、まだ分からない。
## ・戦いの途中（charm、舞台 ruin）：体力が半分になると、首もとの赤いひもが切れて、対のお守りの もう片方が落ちる。ここで、王がガルドだと知る。
## ・かけらが足りないまま倒した（fall、その場）：かぶとと札が残る。
## ・かけらが12個（garde。late は、あとで かぶとの前に もどったとき）：左手に手を重ねて、剣を地面に。十年前に終わらなかった かくれんぼを、ふたりで終わらせる。
## かぶとは割れず、顔は さいごまで出ない（ユーザーの決定）。外とうは、二人をくるんだときに ちぎれている（king_torn）。
## 場所（FieldScenes.points）：boss 王のいる所・before その前（主人公が立つ）・behind うら・side となり（かぶとが落ちる）。

const S := Vector2(0, 1)
const N := Vector2(0, -1)
const W := Vector2(-1, 0)
const GOLD := StoryScenes.GOLD
const DARK := StoryScenes.DARK
const PALE := StoryScenes.PALE

## はじめて向かいあったとき
const INTRO := "……灯りの においが する……。"
const LEFT_HAND := "左手が、剣を もつ 右うでを\nつかんで、とめて いる。\n……なぜだ？"
const NAMES := {"king": "ガルド", "far": "ガルドの 声", "voice": "ガルドの記憶"}
const CHARM_NAMES := {"voice": "あの日の 伯父さん"}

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
static func intro(pts: Dictionary) -> Array:
	return [
		["spawn", "king", "king_torn", "boss", _dir(pts)], ["bgm", ""], ["walk", "hero", "step_in", 34.0], ["emote", "hero", "!"], ["cam&", "boss", 1.3], ["turn_to", _front(pts), 1.3], ["wait", 0.3],
		["sfx", "growl"], ["shake", 2.0], ["grains", "king", DARK, 36, 34.0, 26.0], ["say", "king", INTRO],
		["pose", "king", "cover"], ["wait", 0.9], ["emote", "hero", "?", 1.0],
		["pose", "king", "hold"], ["sfx", "growl"], ["shake", 2.0], ["grains", "king", DARK, 30, 40.0, 30.0], _aim(pts, 0.8, 2.6), ["wait", 0.3], ["zoom&", 2.0, 0.8], ["wait", 0.7],
		["look", _back(pts)],
		["shiver", "king", 1.8], ["say", "", LEFT_HAND], ["zoom&", 1.0, 0.7], ["turn_to", pts.get("angle", 0.0), 0.9],
		["light", "hero", 46], ["bgm", "last"], ["sfx", "roar"], ["fx", "ring", "king"], ["shake", 3.5], ["wait", 0.7],
		["cam", "hero", 0.6], ["hop", "hero"],
	]

## 王がひざをつき、主人公が前に立つ
static func _kneel(pts: Dictionary) -> Array:
	return [
		["spawn", "king", "king_torn", "boss", _dir(pts)], ["pose", "king", "kneel"], ["cam&", "boss", 0.7], ["shake", 2.5], ["sfx", "stomp"],
		["walk&", "hero", "before", 60.0], ["turn_to", _front(pts), 1.1], ["sync"], ["face", "hero", "king"],
	]

## かけらが足りない：かぶとと、札のはんぶんが残る。
static func fall(pts: Dictionary) -> Array:
	var p: Array = Story.BOSS_BEATS[Story.DARK_KING]
	return _kneel(pts) + [
		["say", "", p[0]], ["shiver", "king", 1.6], ["pose", "king", "grip"], ["wait", 0.4], ["say", "king", p[1]], ["emote", "hero", "!"],
		["pose", "king", "kneel"], ["grains", "king", DARK, 70, 70.0, 34.0, 2.2], ["sfx", "boss_die"], ["vanish&", "king", 1.6], ["shake", 2.0], ["wait", 0.9],
		["spawn", "helmet", "helmet", "boss", _dir(pts)], ["spawn", "tag", "charm_b", ["boss", "before", 0.45], S], ["sfx", "land"], ["zoom&", 1.6, 0.8], ["say", "", p[2]],
		["emote&", "hero", "dots", 1.6], ["say", "", p[3]], ["emote", "hero", "tear", 1.4], ["say", "", p[4]], ["zoom", 1.0, 0.6],
	]

# ---------------------------------------------------------------- 村の跡の広場（舞台 ruin。塔の上の五枚目の絵も、同じ立ち位置を使う）

const AT := Vector2(VillagePlaces.KING)
const HERO_AT := AT + Vector2(0, 2.1)  ## 主人公が、王の前に立つ所
const BEHIND := AT + Vector2(0.4, -1.9)  ## うらへ まわった所
const HAND := AT + Vector2(1.2, -0.45)  ## 王の左手に、手がとどく所
const SWORD := AT + Vector2(-1.35, 0.3)  ## ふたりで剣をつき立てた所（王の右手の下。うらから見て、だれにも かくれない）
const FACE := 0.16  ## 正面から見る向き
const BACK := StoryRegions.BACK

static func _plaza(actors: Dictionary, o := {}) -> Array:
	var st := {"set": "ruin", "air": "castle", "cam": AT + Vector2(0, 0.25), "angle": FACE, "bgm": "mist", "actors": StoryScenes.ruin_actors(actors)}
	st.merge(o, true)
	return ["stage", st]

## 戦いの途中：赤いひもが切れて、札が落ちる。割れ目が合い、あの日の一言が よみがえる。
static func charm() -> Array:
	var p: Array = Story.CHARM_BEAT
	var drop := AT + Vector2(-0.5, 1.1)
	return [
		_plaza({"king": ["king_torn", AT, S], "hero": ["hero", HERO_AT, N]}, {"bgm": "", "zoom": 1.3, "cam": AT + Vector2(0, -0.35)}),
		["shiver&", "king", 0.8], ["sfx", "crack"], ["spawn", "half2", "charm_b", drop, S], ["float", "half2", 26.0, 0.01], ["float", "half2", 0.0, 0.45], ["sfx", "land", -4.0], ["emote&", "hero", "!"], ["say", "", p[0]],
		# 主人公の片方が光って、となりに ならぶ
		["light", "hero", 46], ["sfx", "seal"], ["spawn", "half", "charm", HERO_AT + Vector2(-0.2, -0.3), S], ["float", "half", 14.0, 0.3], ["zoom&", 2.4, 0.9], ["cam&", drop + Vector2(0.1, -0.7), 0.9], ["float&", "half2", 14.0, 0.8], ["walk", "half", drop + Vector2(-0.4, 0), 18.0], ["wait", 0.3], ["walk", "half", drop + Vector2(-0.02, 0), 8.0],
		["light", "half2", 34], ["grains", "half2", GOLD, 24, 16.0, 18.0], ["flash", 0.12], ["say", "", p[1]], ["bgm", "lullaby_sad"], ["tone&", 0.6, 0.5], ["say", "voice", p[2]], ["tone&", 0.0, 0.5],
		["zoom&", 1.3, 0.8], ["cam&", AT + Vector2(0, -0.35), 0.8], ["hide", "half"], ["light", "hero", 0], ["float&", "half2", 0.0, 0.3], ["shiver", "king", 1.4], ["say", "king", p[3]], ["emote", "hero", "!"], ["say", "", p[4]],
		["walk", "king", AT + Vector2(0, 0.35), 20.0], ["pose", "king", "kneel"], ["wait", 0.35], ["hide", "half2"], ["light", "half2", 0], ["pose", "king", "grip"], ["sfx", "item"], ["shiver", "king", 1.0], ["say", "", p[5]],
		["bgm", "last"], ["pose", "king", "raise"], ["sfx", "roar"], ["fx", "ring", "king"], ["shake", 3.0], ["wait", 0.4],
	]

## かけらがそろっている：黒くぬられていた記憶が開き、かくれんぼのつづきが始まる。
static func garde() -> Array:
	return _open() + _hands(Story.GARDE_BEAT)

## あとでかけらをそろえて、村の跡の かぶとの前に もどったとき：あの日の黒い王が よみがえる。
static func late(pts: Dictionary) -> Array:
	var p: Array = Story.GARDE_LATE
	return [
		["spawn", "helmet", "helmet", "boss", _dir(pts)], ["cam&", "helmet", 0.7], ["walk&", "hero", "before", 60.0], ["turn_to", _front(pts), 1.1], ["sync"], ["face", "hero", "helmet"], ["zoom&", 2.0, 0.8],
		["light", "hero", 70], ["sfx", "seal"], ["flow", "hero", "helmet", GOLD, 60], ["bgm", "lullaby_sad"], ["wait", 0.9], ["flash", 0.3],
	] + _open() + _hands(p)

## 見えなかった記憶が開く：谷で二人をくるんだ左手・墓と霧（かけら11・12。ここまでは まっくらだった所）。
static func _open() -> Array:
	var p: Array = Story.GARDE_OPEN
	return [
		["fade", 0.0, 0.5], ["light", "hero", 0], ["bgm", "lullaby_sad"], ["say", "", p[0]],
		StoryValley.wrap_stage({"tone": 0.7, "zoom": 1.6, "dark": true}), ["fade", 1.0, 0.6], ["shiver", "king", 1.0]] + StoryValley.cover_up() + [["say", "voice", p[1]], ["fade", 0.0, 0.5],
		["stage", {"set": "ruin", "air": "mist", "tone": 0.7, "cam": Vector2(14.5, 6.4), "angle": 0.0, "bgm": "lullaby_sad", "dark": true, "actors": StoryScenes.ruin_actors({"king": ["king_torn", Vector2(VillagePlaces.GRAVE_DAN) + Vector2(0.3, 1.5), N, "kneel"]})}],
		["fade", 1.0, 0.6], ["sfx", "land", -8.0], ["shiver", "king", 1.0], ["grains", "king", PALE, 90, 90.0, 14.0, 2.6], ["say", "voice", p[2]],
	]

## 左手に手を重ねる → 剣を地面に → 「もう いいよ」 → からっぽのよろい → セナ → 札が合わさる。
static func _hands(p: Array) -> Array:
	return [
		_plaza({"king": ["king_torn", AT, S, "strain"], "hero": ["hero", HERO_AT, N]}, {"bgm": ""}), ["sfx", "stomp"], ["shake", 2.0], ["shiver&", "king", 1.6], ["zoom&", 1.4, 0.9], ["cam&", AT + Vector2(0, -0.4), 0.9], ["say", "", p[0]], ["shiver&", "king", 2.0],
		["zoom", 1.0, 0.5], ["go", BEHIND, "うらへ まわろう", {"range": 15.0, "sec": 14.0}],
		["face", "hero", "king"], ["turn_to&", BACK, 1.4], ["cam&", AT + Vector2(0.2, 1.35), 1.2], ["zoom", 1.7, 1.4], ["shiver&", "king", 2.4], ["say", "", p[1]], ["walk", "hero", HAND, 20.0], ["face", "hero", "king"], ["pose", "hero", "reach"], ["light", "hero", 40], ["sfx", "seal"], ["say", "", p[2]],
		["bgm", "lullaby_sad"], ["emote", "king", "!"], ["say", "king", p[3]], ["wait", 0.3],
		["morph", "king", "king_rest"], ["pose", "king", "kneel"], ["spawn", "sword", "sword_stand", SWORD, S], ["sfx", "stomp"], ["shake", 1.6], ["say", "", p[4]],
		["fx", "dark", "king"], ["grains", "king", DARK, 70, 26.0, 70.0, 1.8], ["wait", 0.5], ["sfx", "crack"], ["flash", 0.3], ["say", "", p[5]], ["light", "hero", 0], ["pose", "hero", ""],
		["face", "king", "hero"], ["wait", 0.6], ["say", "king", p[6]], ["emote&", "hero", "tear", 1.6], ["say", "king", p[7]], ["say", "king", p[8]],
		# 十年前と おなじ数え方。画面は まっくらになり、声と子守歌だけ
		["bgm", "lullaby"], ["pose", "hero", "cover"], ["say", "", p[9]], ["fade", 0.0, 1.0], ["say", "", p[10]], ["wait", 0.8], ["say", "far", p[11]],
		["morph", "king", "king_empty"], ["pose", "king", "kneel"], ["face", "king", S], ["pose", "hero", ""], ["wait", 0.5], ["light", "king", 60], ["fade", 1.0, 1.2], ["sfx", "seal"], ["grains", "king", GOLD, 110, 26.0, 80.0, 3.0], ["wait", 1.0], ["say", "", p[12]], ["light", "king", 0], ["emote", "hero", "tear", 1.6],
		# セナが、裏口から走ってくる
		["air", "dawn"], ["zoom&", 1.2, 1.0], ["cam&", AT + Vector2(-0.2, 1.6), 1.0], ["spawn", "sena", "hunter", AT + Vector2(-1.6, -6.4), S], ["walk", "sena", AT + Vector2(-1.7, -1.1), 84.0], ["face", "hero", "sena"], ["face", "sena", "king"], ["emote", "sena", "!"], ["wait", 0.5], ["face", "sena", "hero"], ["say", "sena", p[13]], ["face", "sena", "king"], ["emote&", "sena", "tear", 1.8], ["say", "sena", p[14]],
		# 帰ってきたら、もとの ひとつに 戻す
		["face", "hero", "king"], ["pose", "hero", "kneel"], ["wait", 0.5], ["pose", "hero", "raise"], ["spawn", "half", "charm", HAND + Vector2(-0.45, 0.1), S], ["float", "half", 20.0, 0.01], ["spawn", "half2", "charm_b", HAND + Vector2(0.45, 0.1), S], ["float", "half2", 20.0, 0.01], ["wait", 0.5],
		["walk&", "half", HAND + Vector2(0, 0.1), 10.0], ["walk", "half2", HAND + Vector2(0, 0.1), 10.0], ["hide", "half"], ["hide", "half2"], ["spawn", "tag", "charm_whole", HAND + Vector2(0, 0.1), S], ["float", "tag", 20.0, 0.01], ["sfx", "chest"], ["flash", 0.15], ["light", "tag", 50], ["grains", "tag", GOLD, 40], ["say", "", p[15]],
		["face", "sena", "king"], ["pose", "sena", "kneel"], ["say", "sena", p[16]], ["wait", 1.2],
	]
