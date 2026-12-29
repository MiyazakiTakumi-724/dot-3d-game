class_name StoryEnding
extends RefCounted
## 塔の上の、さいごの場面と三つの終わり（2026-12-26 作り直し。筋はユーザーの決定「10年あけて作る」、言葉と動きは【提案】）。
## ブライトは、塔の目が見た四つの絵を出す。遊ぶ人は、一つずつ うらへまわって見せる。五枚目は「おまえは、伯父を 斬った」。
## ・かけらが足りない（bad_end）：五枚目の うらが欠けていて、見せられない。
## ・そろっている（true_prelude）：重なったふたりの手と、地面にささった剣。四つの絵のうらを見せてきた主人公が、さいごに自分のうらを見せる。ブライトは、五つが同じ夜のことだと気づく。
## ・壊す（end_break）：瞳の力がなくなり、世界は はじまりと同じ平らな絵にもどる。自分の足で、家のうらへ まわる。
## ・眠らせる（end_sleep）：ふたをするのではなく、ときどき起こして、いっしょに うらを見に行く。
## 2026-12-26（20:28 のユーザーの決定で直した）：灯りは分けられない。塔の目には、人の胸の小さな灯りを見せる（_hearts）。
## 壊したあとも、もとからあった自分の小さな灯りは のこる。眠らせたあとの村の火は、ミナが薪で つぐ。
## ctx：lava（show・hide・""。溶岩の旅人に、見たことを話したか）・again（悪い終わりを もう見た）・got（かけらの数）・near（いちばん近い幻の橋のあるエリアの名前）

const N := Vector2(0, -1)
const S := Vector2(0, 1)
const E := Vector2(1, 0)
const W := Vector2(-1, 0)
const GOLD := StoryScenes.GOLD
const DARK := StoryScenes.DARK
const PALE := StoryScenes.PALE
const BACK := StoryRegions.BACK

const LINES := {
	"saw": "わたしは、見た。\n人が 人に した ことを、\nぜんぶ。",
	"mt": "人は、友を\nくさりで つないだ。",
	"gr": "母は、子を\n捨てた。",
	"lv": "人は、気に 入らぬ 者を\n追い出した。",
	"cs": "騎士は、飢えた 民から\n麦を 取りあげた。",
	"lava_show": "……あの 旅人は、泣いたぞ。\nなぜ、話した。",
	"lava_hide": "……おまえは、だまって いたな。\nなぜだ。",
	"shown": "胸の 灯りで、\n四つの 絵の うらを\n塔の目に 見せた。",
	"doubt": "……なんだ、これは。\nわたしは、こんな ものを\n見て いない。",
	"again": "……また、来たか。\n四つの 絵の うらなら、\nもう 見た。",
	"fifth": "だが、これは どうだ。",
	"cut": "おまえは、\n伯父を 斬った。\n……それだけだ。",
	"near": "いちばん 近い 幻の橋は、\n『%s』に ある。",
	"wake": "……また、大勢で\n巨人を 引いて いるぞ。",
	"seen": "……そうか。\n見える ものが、\nすべてでは なかったか。",
	"first": "塔の目を はじめて\n眠らせた 人の 記憶が、\nこの 灯りに のこって いた。",
	"hearts": "人の 胸の ちいさな 灯りを、\n塔の目に 見せた。",
	"many": "……こんなに、\nあったのか。",
	"above": "上からは、\nひとつも 見えなかった。",
	"lina": "……もう、だいじょうぶね。",
	"lina_ok": "わたしの ことは、\nわすれても いいのよ。",
	"back": "わすれて いた 日が、\nひとつずつ もどって きた。",
	"face": "父の 顔。母の 声。\n……もう、わすれない。",
	"told_mina": "思い出した ことを、\nミナに 話した。",
	"right": "……うん。うん。\nぜんぶ、あってる！",
	"charm": "ガルドの 墓には、\nひとつに 戻った\n対の お守りを。",
	"cloak": "ガルドおじさん。\nこれ、返すね。\n……あったかかったよ。",
	"hide": "ね、かくれんぼ しよ！\nわたし、かくれる ほう！",
	"lina_see": "ふふ。\nちゃんと、見てるわよ。",
	"dim": "灯りは、これからも 大きく なる。\nもらう 前の 日は、また\n見えなく なって いく。",
	"forget": "わすれても いいよ。\nわたしが、おぼえてる。",
	"tell": "あのね。むかし、\nリナおばさんがね……",
	"own": "胸の いちばん 奥に、\nちいさな 灯りが ひとつ のこった。\nもとから あった、きみの 灯りだ。",
	"turn": "見て！\nやっと、わたしの 番！",
	"keeper": "もう いいよ。\nすこし、おやすみ。",
	"keeper2": "あしたの ぶんは、\nわたしが 歩いて\n見て くるから。",
	"lid": "……あれは、ふたでは\nなかったのか。",
	# 目がさめたわけ（2026-12-26 夜の見直し）：火は消えていなかった。見てきたことを、だれも話しに来なくなった
	"told": "むかしは、歌と いっしょに\n見て きた ことを\n話して くれた。",
	"woke": "いつからか、火と 歌だけに\nなった。……それで、\n目が さめた。",
}
const GRAVES := Vector2(14.5, 5.0)  ## お墓の ならび（父・母・ガルド・みんな）
const FAREWELL := Vector2(12.3, 8.7)  ## 母と 二度目に わかれる所（広場の火の 西がわ）
const FIFTH_TITLE := "塔の目が 見た 焼けた 村"

static func steps(id: String, ctx: Dictionary) -> Array:
	match id:
		"bad_end":
			ctx = ctx.duplicate()
			ctx["got"] = mini(ctx.get("got", 0), Story.FRAGMENTS.size() - 1)
			return _opening(Story.BAD_ENDING[0], ctx) + _fifth(ctx) + _bad(ctx)
		"true_prelude": return _opening(Story.TRUE_PRELUDE[0], ctx) + _fifth(ctx) + _true()
		"end_break": return _break()
	return _sleep()

static func _top(state: String, o := {}) -> Array:
	var st := {"cam": Vector2(6, 4.5), "bgm": "last", "actors": {"eye": ["eye", Vector2(6, 4), S, state, 6.0], "hero": ["hero", Vector2(6, 7), N]}}
	st.merge(o, true)
	return StoryScenes._eye_stage(state, st)

# ---------------------------------------------------------------- 四枚の絵

static func _opening(first: String, ctx: Dictionary) -> Array:
	var t := LINES
	var out: Array = [
		_top("half"), ["shiver", "eye", 1.6], ["wait", 0.6], ["pose", "eye", "closed"], ["wait", 0.9], ["pose", "eye", "open"], ["sfx", "flash"], ["shake", 3.0], ["emote&", "hero", "!"], ["say", "", first]]
	if ctx.get("again", false):  # 二度目は、すぐ さいごの絵へ
		return out + [["say", "eye", t["again"]], ["face", "eye", S], ["say", "eye", t["fifth"]], ["fx", "beam", "eye"], ["flash", 0.3]]
	out.append_array([["say", "eye", t["saw"]], ["fx", "beam", "eye"], ["sfx", "seal"], ["flash", 0.3]])
	for r: String in StoryRegions.IDS:
		out.append_array([StoryRegions.picture(r), ["wait", 0.5]] + StoryRegions.short_front(r))
		out.append_array([["say", "eye", t[r]], ["f_turn", BACK]] + StoryRegions.tale(r).short_back())
		if r == "lv" and t.has("lava_" + String(ctx.get("lava", ""))):
			out.append(["say", "eye", t["lava_" + ctx["lava"]]])
	return out + [_top("open"), ["light", "hero", 60], ["flow", "hero", "eye", GOLD, 40], ["say", "", t["shown"]], ["shiver", "eye", 1.4], ["say", "eye", t["doubt"]], ["face", "eye", S], ["wait", 0.3], ["say", "eye", t["fifth"]], ["fx", "beam", "eye"], ["sfx", "seal"], ["flash", 0.3]]

# ---------------------------------------------------------------- 五枚目：おまえは、伯父を 斬った

const KING_AT := StoryKing.AT  ## 灯りの村の跡の広場（戦った所と同じ。主人公は、左手に手を重ねた所 StoryKing.HAND に立つ）

## 12の光の枠。持っているかけらの数だけ、ともっている。
static func frames(got: int, at: Callable) -> Array:
	var out := []
	for i in Story.FRAGMENTS.size():
		var p: Array = at.call(i)  # [場所, 高さ]
		var id := "frame%d" % (i + 1)
		out.append_array([["spawn", id, "frame" if i < got else "frame_dark", p[0], S], ["float", id, p[1], 0.01], ["appear&", id, 0.4]])
		if i % 3 == 2:
			out.append_array([["sfx", "emote_up", -14.0], ["wait", 0.16]])
	return out

static func _fifth(ctx: Dictionary) -> Array:
	var got: int = ctx.get("got", Story.FRAGMENTS.size())
	var full := got >= Story.FRAGMENTS.size()
	var actors := StoryScenes.ruin_actors({"king": ["king_torn", KING_AT, S], "me": ["hero", StoryKing.HAND + Vector2(1.6, -0.6), W]})
	var out: Array = [
		["stage", {"set": "ruin", "air": "castle", "cam": KING_AT + Vector2(0, 0.6), "angle": 0.0, "bgm": "mist", "actors": actors, "flat": {"lens": 1.0, "tint": 0.9}}],
		["title&", FIFTH_TITLE, 2.4], ["wait", 0.7], ["pose", "me", "raise"], ["wait", 0.45], ["hop&", "me"], ["walk", "me", StoryKing.HAND, 90.0], ["face", "me", "king"], ["pose", "me", "raise"], ["sfx", "sword"], ["flash", 0.15], ["shake", 2.0], ["shiver", "king", 0.7], ["wait", 0.4],
		["say", "eye", LINES["cut"]], ["f_turn", BACK], ["bgm", ""], ["cam&", KING_AT + Vector2(0.4, 0.6), 0.8], ["wait", 0.5],
	]
	out.append_array(frames(got, func(i: int) -> Array: return [KING_AT + Vector2((i % 6 - 2.5) * 1.5, -1.8), 40.0 if i < 6 else 12.0]))
	if not full:
		return out + [["wait", 0.7], ["shiver&", "king", 1.0], ["emote", "king", "?", 1.2]]
	for i in Story.FRAGMENTS.size():
		out.append_array([["flow", "frame%d" % (i + 1), "king", GOLD, 5], ["vanish&", "frame%d" % (i + 1), 0.7]])
	return out + [
		["sfx", "seal"], ["wait", 0.6], ["pose", "king", "strain"], ["pose", "me", "reach"], ["bgm", "lullaby_sad"], ["zoom&", 1.7, 0.9], ["cam&", KING_AT + Vector2(0.2, 1.35), 0.9], ["wait", 0.9], ["shiver", "king", 1.6], ["wait", 1.2],
		["morph", "king", "king_rest"], ["pose", "king", "kneel"], ["face", "king", "me"], ["spawn", "sword", "sword_stand", StoryKing.SWORD, S], ["sfx", "stomp"], ["shake", 1.2], ["light", "me", 40], ["wait", 0.8], ["say", "eye", Story.TRUE_PRELUDE[1]],
		# 二人をくるんで、谷の入口へ。ガルドのほった墓。どちらも、上からは見えなかった
		StoryValley.door_stage({"tone": 0.6, "angle": BACK, "zoom": 1.6, "cam": Vector2(6.2, 6.2)}), ["light", "a", 40], ["wait", 1.8],
		["stage", {"set": "ruin", "air": "mist", "tone": 0.6, "cam": Vector2(14.5, 6.4), "angle": 0.0, "bgm": "lullaby_sad", "actors": StoryScenes.ruin_actors({"king": ["king_torn", GRAVES + Vector2(-1.2, 1.5), N, "kneel"]})}],
		["grains", "king", PALE, 60, 90.0, 14.0, 2.4], ["wait", 1.8],
	]

# ---------------------------------------------------------------- かけらが足りない

static func _bad(ctx: Dictionary) -> Array:
	var p: Array = Story.BAD_ENDING
	var out: Array = [
		["say", "eye", p[1]], _top("open"), ["say", "eye", p[2]], ["turn&", 0.4, 5.0], ["say", "eye", p[3]],
		["light", "hero", 120], ["fx", "beam", "hero"], ["flow", "eye", "hero", GOLD, 80], ["shiver", "hero", 2.4], ["pose", "hero", "kneel"], ["flash", 0.8], ["say", "", p[4]],
		["fx", "beam", "hero"], ["pose", "hero", "down"], ["light", "hero", 0], ["vanish", "hero", 1.2], ["fade", 0.0, 1.0], ["title", p[5], 3.0],
		["stage", {"set": "mist", "air": "night", "cam": Vector2(8, 6.55), "zoom": 2.0, "bgm": "mist", "tone": 0.6, "actors": {"hero": ["hero", Vector2(8, 6.6), W, "down"]}}], ["light", "hero", 34], ["wait", 0.5],
	]
	out.append_array(frames(ctx.get("got", 0), func(i: int) -> Array: return [Vector2(8, 6.6) + Vector2.from_angle(i * TAU / 12.0 - PI * 0.5) * Vector2(3.0, 1.5), 7.0]))
	out.append_array([
		["say", "", p[6]], ["bgm", "lullaby_sad"], ["say", "far", p[7]], ["emote&", "hero", "light", 1.6], ["light", "hero", 70], ["pose", "hero", "kneel"], ["say", "", p[8]]])
	if String(ctx.get("near", "")) != "":
		out.append(["say", "", LINES["near"] % ctx["near"]])
	return out + [["pose", "hero", ""], ["say", "", p[9]]]

# ---------------------------------------------------------------- そろっている：このあと、選ぶ

static func _true() -> Array:
	var p: Array = Story.TRUE_PRELUDE
	return [
		_top("open", {"bgm": "title", "air": "tower"}), ["shiver", "eye", 1.6], ["pose", "eye", "half"], ["turn&", 0.4, 7.0], ["say", "eye", p[2]], ["wait", 0.4], ["say", "eye", p[3]], ["wait", 0.5],
		# はじめの灯り守が、この目を眠らせた夜（灯りの奥に のこっていた記憶。2026-12-26 夜）
		["emote&", "hero", "light", 1.4], ["pose", "hero", "raise"], ["light", "hero", 90], ["flow", "hero", "eye", GOLD, 60], ["say", "", LINES["first"]], ["flash", 0.3],
		["stage", {"set": "tower_top", "air": "night", "tone": 0.45, "cam": Vector2(6, 4.8), "angle": 0.12, "bgm": "lullaby", "actors": {"eye": ["eye", Vector2(6, 4), S, "half", 6.0], "keeper": ["ancient", Vector2(6, 9), N]}}],
		["shiver&", "eye", 1.4], ["light", "keeper", 60], ["walk", "keeper", Vector2(6, 6.4), 26.0], ["pose", "keeper", "reach"], ["say", "keeper", LINES["keeper"]], ["wait", 0.3], ["say", "keeper", LINES["keeper2"]], ["emote&", "keeper", "note", 2.2], ["say", "keeper", StoryScenes.SONG[0]], ["flow", "keeper", "eye", GOLD, 40], ["pose", "eye", "closed"], ["emote", "eye", "zzz", 1.8],
		_top("half", {"bgm": "title", "air": "tower"}), ["wait", 0.5], ["say", "eye", LINES["lid"]], ["emote&", "hero", "light", 1.4], ["wait", 0.4],
		# むかしは、だれかが となりで話してくれた。いつからか来なくなって、火だけが のこり、目がさめた
		["stage", {"set": "tower_top", "air": "night", "tone": 0.45, "cam": Vector2(6, 4.8), "angle": -0.12, "bgm": "lullaby", "actors": {"eye": ["eye", Vector2(6, 4), S, "closed", 6.0], "keeper": ["ancient", Vector2(6, 6.4), N, "kneel"], "fire": ["lantern", Vector2(8.2, 6.2)]}}],
		["light", "keeper", 50], ["light", "fire", 44], ["emote&", "keeper", "note", 2.4], ["say", "eye", LINES["told"]], ["light", "keeper", 0], ["vanish", "keeper", 1.4], ["bgm", ""], ["wait", 1.0], ["say", "eye", LINES["woke"]], ["pose", "eye", "half"], ["wait", 0.5], ["pose", "eye", "open"], ["shiver", "eye", 0.8], ["wait", 0.6],
	] + _hearts() + [
		_top("half", {"bgm": "title", "air": "tower"}), ["wait", 0.4],
		["sfx", "crack"], ["shake", 2.0], ["pose", "eye", "crack"], ["emote&", "hero", "!"], ["say", "eye", p[4]], ["float&", "eye", 3.0, 1.6], ["walk", "hero", Vector2(6, 6.4), 24.0], ["say", "eye", p[5]], ["light", "hero", 60], ["say", "", p[6]],
	]

## 塔の目に見せる人たち（これまでに会った人と、ぬしたち） [見た目, 場所]
const HEARTS := [["traveler", Vector2(4.6, 5.8)], ["giant", Vector2(1.9, 5.6)], ["young", Vector2(10.9, 6.4)], ["snakelet", Vector2(13.5, 4.7)], ["magmalet", Vector2(12.2, 5.7)], ["miner", Vector2(11.3, 4.7)], ["roland", Vector2(15.3, 5.8)], ["smith", Vector2(6.4, 6.3)], ["granny", Vector2(3.8, 4.5)],
	["child", Vector2(5.7, 4.8)], ["elder", Vector2(3.3, 7.1)], ["merchant0", Vector2(5.1, 7.2)], ["hunter", Vector2(12.5, 7.2)], ["mina", Vector2(9.7, 7.1)], ["raider", Vector2(14.0, 7.1)]]

## こころ灯りで、人の胸の小さな灯りを見せる。上からは見えなかったもの（2026-12-26 夜）。
static func _hearts() -> Array:
	var actors := {"eye": ["eye", Vector2(8.5, 4.4), S, "half", 6.0], "hero": ["hero", Vector2(8.5, 6.5), N]}
	for i in HEARTS.size():
		actors["h%d" % i] = [HEARTS[i][0], HEARTS[i][1], N]
	var out: Array = [["stage", {"set": "void", "air": "void", "cam": Vector2(8.5, 5.0), "angle": 0.0, "bgm": "lullaby", "dark": true, "actors": actors}]]
	for i in HEARTS.size():
		out.append(["hide", "h%d" % i])
	out.append_array([["light", "hero", 52], ["ember", "hero", 1.0], ["fade", 1.0, 0.8], ["pose", "hero", "raise"], ["sfx", "seal"], ["grains", "hero", GOLD, 60, 70.0, 20.0, 2.2], ["wait", 0.6]])
	for i in HEARTS.size():
		out.append_array([["appear&", "h%d" % i, 0.6], ["ember", "h%d" % i, 1.0], ["light", "h%d" % i, 26], ["sfx", "emote_up", -18.0], ["wait", 0.14]])
	return out + [["pose", "hero", ""], ["say", "", LINES["hearts"]], ["pose", "eye", "open"], ["shiver&", "eye", 1.2], ["turn&", 0.3, 6.0], ["wait", 0.8], ["say", "eye", LINES["many"]], ["wait", 0.4], ["say", "eye", LINES["above"]], ["fade", 0.0, 0.7]]

# ---------------------------------------------------------------- 目を壊す

static func _flat(set_name: String, grade: String, actors: Dictionary, o := {}) -> Array:
	var st := {"set": set_name, "angle": 0.0, "actors": actors, "flat": {"grade": grade}}
	st.merge(o, true)
	return ["stage", st]

## 二つの終わりの、お墓のまわり（ガルドの墓は、母のとなりに つくった）
static func _graves(more := {}, lit := false) -> Dictionary:
	var out := StoryScenes.ruin_actors({"g4": ["grave", GRAVES + Vector2(0.5, 0.0)]}, lit)
	out.merge(more, true)
	return out

## 花をそなえ、ガルドの墓に、ひとつに戻った対のお守りを置き、黒い外とうを返す（塔の門の前の「返しに 行こうね」のつづき。二つの終わりの どちらでも）
static func _offer(words: String) -> Array:
	return [
		["cam&", GRAVES + Vector2(0, 2.2), 1.2], ["walk&", "mina", GRAVES + Vector2(1.6, 1.8), 40.0], ["walk", "hero", GRAVES + Vector2(-0.9, 1.7), 40.0], ["sync"], ["face", "hero", N], ["face", "mina", N],
		["spawn", "fl1", "flowers", GRAVES + Vector2(-1.5, 0.8)], ["spawn", "fl2", "flowers", GRAVES + Vector2(-0.5, 0.8)], ["sfx", "land", -10.0], ["pose", "hero", "kneel"], ["say", "", words],
		["pose", "hero", ""], ["walk", "hero", GRAVES + Vector2(-0.35, 1.7), 24.0], ["face", "hero", N], ["pose", "hero", "kneel"], ["spawn", "charm", "charm_set", GRAVES + Vector2(0.4, 0.7), S], ["sfx", "seal", -8.0], ["light", "charm", 26], ["say", "", LINES["charm"]], ["light", "charm", 0],
		["pose", "mina", "kneel"], ["spawn", "cloak", "cloak", GRAVES + Vector2(1.1, 0.85), S], ["appear", "cloak", 0.5], ["ember", "cloak", 0.8], ["say", "mina", LINES["cloak"]], ["wait", 0.5], ["pose", "mina", ""], ["pose", "hero", ""]]

static func _break() -> Array:
	var p: Array = Story.ENDING_BREAK
	var here := {"hero": ["hero", FAREWELL, N], "mina": ["mina", FAREWELL + Vector2(-1.6, 0.8), E]}
	return [
		_top("crack", {"bgm": "tower", "air": "tower"}), ["wait", 0.4], ["say", "eye", p[0]], ["walk", "hero", Vector2(6, 6.0), 22.0], ["say", "", p[1]],
		["pose", "hero", "raise"], ["wait", 0.7], ["pose", "hero", ""], ["hop", "hero"], ["sfx", "sword"], ["flash", 0.6], ["shake", 4.0], ["sfx", "break"], ["grains", "eye", GOLD, 120, 90.0, 60.0, 2.4], ["vanish&", "eye", 1.0], ["say", "", p[2]],
		["stage", {"set": "plain", "air": "omen", "cam": Vector2(8.5, 7.5), "bgm": "title", "actors": {"b1": ["knight", Vector2(5, 7), S], "b2": ["ghost", Vector2(12, 7), S], "b3": ["wolf", Vector2(8.5, 9), S]}}],
		["wait", 0.4], ["air", "dawn"], ["flash", 0.4], ["grains", "b1", DARK, 30, 50.0, 50.0], ["grains", "b2", DARK, 30, 50.0, 50.0], ["emote&", "b1", "?"], ["hop&", "b3", 2], ["walk&", "b2", Vector2(14, 9), 20.0], ["say", "", p[3]],
		# 受け継いだ灯り（昔の灯り守たちと、母）が空へのぼる。母とは、二度目の別れ
		["stage", {"set": "ruin", "air": "dawn", "cam": Vector2(13.6, 8.4), "angle": 0.2, "bgm": "title", "actors": _graves({"hero": ["hero", FAREWELL + Vector2(1.6, 3.2), N], "mina": ["mina", FAREWELL + Vector2(0.2, 4.0), N]})}], ["light", "hero", 50], ["walk&", "mina", here["mina"][1], 28.0], ["walk", "hero", here["hero"][1], 28.0], ["sync"], ["wait", 0.4]] + _rise() + [["light", "hero", 0], ["say", "", p[4]], ["flash", 0.5],
		# 世界は はじまりの日と同じ、平らな絵にもどる。もとからあった、自分の小さな灯りは のこる
		_flat("ruin", "day", _graves(here), {"cam": Vector2(13.6, 8.4), "bgm": "town"}), ["emote", "hero", "!", 1.0], ["ember", "hero", 1.0], ["wait", 0.6], ["say", "", LINES["own"]], ["say", "", LINES["back"]], ["fade", 0.0, 0.6],
		# わすれていた日：みんなが、こちらを見て わらっている
		_flat("village", "dusk", {"lantern": ["lantern", VillagePlaces.FIRE], "dan": ["dan", Vector2(13.4, 9.4), S], "lina": ["lina", Vector2(15.4, 9.4), S], "garde": ["garde", Vector2(17.2, 9.8), W], "child": ["mina_kid", Vector2(12.0, 10.6), E], "me": ["kid", Vector2(14.4, 12.4), N]}, {"cam": Vector2(14.5, 10.4), "bgm": "lullaby"}),
		["wait", 0.7], ["emote&", "child", "note", 1.4], ["hop&", "child", 2], ["face", "garde", "me"], ["face", "child", "me"], ["walk", "me", Vector2(14.4, 10.6), 40.0], ["emote&", "dan", "heart", 1.8], ["emote&", "lina", "heart", 1.8], ["wait", 0.6], ["say", "", LINES["face"]], ["wait", 0.4], ["fade", 0.0, 0.7],
		_flat("ruin", "day", _graves(here), {"cam": Vector2(13.6, 8.4), "bgm": "town"}), ["emote&", "hero", "tear", 1.6], ["wait", 0.6],
		# これまで話してくれたのはミナ。こんどは、主人公が話す番
		["face", "hero", "mina"], ["emote", "hero", "note", 1.4], ["say", "", LINES["told_mina"]], ["emote&", "mina", "tear", 1.8], ["say", "mina", LINES["right"]], ["hop&", "mina"], ["emote", "hero", "heart", 1.4]] + _offer(p[5]) + [
		# 伯父さんが いつも かくれていた所に、ミナが かくれる
		["ember", "hero", 0.0], ["hop", "mina"], ["face", "mina", "hero"], ["say", "mina", LINES["hide"]], ["face", "hero", S], ["walk", "mina", Vector2(16.6, 7.6), 80.0], ["fade", 0.0, 0.5], ["hide", "mina"], ["place", "mina", StoryOpening.HIDE], ["face", "mina", S], ["show", "mina"], ["wait", 0.6], ["fade", 1.0, 0.5], ["face", "hero", W], ["wait", 0.3], ["face", "hero", E], ["emote", "hero", "?", 1.0],
		["say", "", p[6]], ["go", StoryOpening.HIDE + E * 1.3, "歩いて、家の うらへ まわろう", {"range": 12.0, "sec": 25.0}],
		["cam&", Vector2(11, 3.6), 0.9], ["face", "hero", W], ["emote&", "hero", "!"], ["emote", "mina", "!"], ["face", "mina", "hero"], ["bgm", "lullaby"], ["hop", "mina", 2], ["say", "mina", p[7]], ["emote&", "hero", "heart", 1.8], ["wait", 1.2],
		_flat("village", "day", {"lantern": ["lantern", VillagePlaces.FIRE], "sena": ["hunter", Vector2(14.5, 9.8), S], "hero": ["hero", Vector2(14.5, 14), N], "mayor": ["elder", Vector2(17, 8), S], "hana": ["child", Vector2(12, 8.6), S], "granny": ["granny", Vector2(11, 7), S], "mina": ["mina", Vector2(15.6, 14.4), N]}, {"cam": Vector2(14.5, 9.6), "bgm": "town"}),
		["emote&", "hana", "!"], ["walk&", "mina", Vector2(16, 12.2), 46.0], ["walk&", "sena", Vector2(14.5, 10.6)], ["walk", "hero", Vector2(14.5, 11.9), 46.0], ["emote", "sena", "heart"], ["say", "sena", p[8]],
		["walk&", "hana", Vector2(13, 11.4), 60.0], ["face", "hero", "sena"], ["hop", "sena"], ["say", "sena", p[9]], ["emote&", "hana", "note"], ["hop&", "hana", 3], ["emote&", "hero", "heart", 1.8], ["wait", 2.0],
		["fade", 0.0, 1.0], ["title", p[10], 4.0],
	]

## 胸から、灯りがいくつも空へのぼっていく。さいごに、母が あらわれて、いっしょに のぼっていく。
static func _rise() -> Array:
	var out: Array = [["ember", "hero", 1.0], ["wait", 0.5]]
	for i in 6:
		var id := "up%d" % i
		out.append_array([["spawn", id, "mote_light", FAREWELL + Vector2(sin(i * 2.4) * 0.5, cos(i * 2.4) * 0.3)], ["float&", id, 96.0, 3.4], ["vanish&", id, 3.4], ["sfx", "emote_up", -16.0 + i], ["wait", 0.28]])
	return out + [["wait", 0.7], ["zoom&", 2.0, 1.2], ["cam&", FAREWELL + Vector2(0, -0.8), 1.2], ["bgm", "lullaby"], ["spawn", "lina", "lina", FAREWELL + Vector2(0.3, -1.7), S], ["appear&", "lina", 1.2], ["light", "lina", 60], ["ember", "lina", 1.0], ["emote&", "hero", "!"], ["wait", 1.0],
		["say", "lina", LINES["lina"]], ["pose", "hero", "reach"], ["say", "lina", LINES["lina_ok"]], ["pose", "hero", ""],
		["face", "hero", W], ["wait", 0.25], ["face", "hero", E], ["wait", 0.25], ["face", "hero", W], ["wait", 0.25], ["face", "hero", N], ["emote&", "hero", "tear", 1.8], ["emote", "lina", "heart", 1.6],
		["grains", "lina", GOLD, 80, 30.0, 70.0, 2.4], ["float&", "lina", 90.0, 3.0], ["vanish", "lina", 2.4], ["light", "lina", 0], ["pose", "hero", "raise"], ["wait", 0.9], ["pose", "hero", ""], ["zoom&", 1.0, 1.0], ["cam&", Vector2(13.6, 8.4), 1.0], ["wait", 0.6]]

# ---------------------------------------------------------------- 瞳で眠らせる

## ふもとの子どもたちと ムートの、つなひき（塔の目が見た「くさりで引く」絵と、同じ場所・同じ向き）。
static func _tug() -> Dictionary:
	var out := {"beast": ["giant_free", StoryMountain.GIANT_AT, N], "k1": ["child", Vector2(7.7, 7.4), N], "k2": ["mt_kid", Vector2(9.3, 7.9), N], "friend": ["traveler", Vector2(7.7, 6.2), N], "k3": ["gr_kid", Vector2(9.3, 6.7), N],
		"hero": ["hero", Vector2(11.8, 10.2), Vector2(-1, -0.6)], "eyelet": ["eyelet", Vector2(12.8, 9.9), Vector2(-1, -0.6), "open", 12.0]}
	for i in 5:
		out["r%d" % i] = ["cord", StoryMountain.GIANT_AT + Vector2(0, -1.4 - i), N]
	return out

## みんなで引くと、ムートが わざと よろけて ついてくる。
static func _heave() -> Array:
	var out: Array = [["sfx", "push"]]
	var all := _tug()
	for id in all:
		if not id in ["hero", "eyelet"]:
			out.append(["walk&", id, all[id][1] + N * 1.0, 22.0])
	return out + [["sync"], ["sfx", "land"], ["pose", "beast", "kneel"], ["shake", 1.0]]

static func _sleep() -> Array:
	var p: Array = Story.ENDING_SLEEP
	return [
		_top("crack", {"bgm": "tower", "air": "tower"}), ["light", "hero", 80], ["emote", "hero", "light", 1.4], ["say", "", p[0]], ["say", "eye", p[1]],
		["walk", "hero", Vector2(6, 5.8), 20.0], ["pose", "hero", "kneel"], ["emote&", "hero", "note", 1.6], ["say", "", p[2]], ["emote&", "eye", "!", 1.0], ["say", "eye", p[3]], ["pose", "eye", "half"], ["say", "eye", p[4]],
		["wait", 0.5], ["pose", "eye", "closed"], ["sfx", "rest"], ["emote&", "eye", "zzz", 2.4], ["air", "dawn"], ["bgm", "lullaby"], ["say", "", p[5]],
		["stage", {"set": "ruin", "air": "dawn", "cam": Vector2(14.5, 8.4), "angle": 0.2, "bgm": "title", "actors": _graves({"hero": ["hero", Vector2(14.5, 11.8), N], "mina": ["mina", Vector2(15.8, 12.4), N], "log": ["firewood", Vector2(13.2, 8.6)]})}],
		# 火をつぐのは、ミナの番（灯りは分けられないが、火は 薪で つげる）
		["walk&", "mina", Vector2(15.4, 9.8), 32.0], ["walk", "hero", Vector2(13.4, 10.0), 30.0], ["sync"], ["face", "hero", "lantern"], ["face", "mina", "lantern"], ["pose", "mina", "reach"], ["wait", 0.5], ["sfx", "strike", -14.0], ["wait", 0.4], ["sfx", "fire", -6.0], ["morph", "lantern", "lantern"], ["light", "lantern", 80], ["grains", "lantern", GOLD, 40], ["wait", 0.5], ["pose", "mina", ""], ["face", "mina", "hero"], ["hop&", "mina", 2], ["say", "mina", LINES["turn"]], ["emote&", "hero", "heart", 1.6], ["say", "", p[6]],
	] + _offer(p[7]) + [
		["spawn", "sena", "hunter", Vector2(13.6, 13.6), N], ["walk", "sena", GRAVES + Vector2(-0.8, 3.0), 60.0], ["face", "hero", "sena"], ["face", "mina", "sena"], ["emote", "hero", "!"], ["hop", "sena"], ["say", "sena", p[8]],
		["bgm", "lullaby"], ["light", "hero", 50], ["ember", "hero", 1.0], ["say", "lina", LINES["lina_see"]], ["emote&", "hero", "heart", 1.8], ["wait", 0.8],
		# ある日：目を起こして、いっしょに うらを見に行く
		["stage", {"set": "foothill", "air": "dusk", "cam": Vector2(8.8, 9.4), "angle": 0.0, "bgm": "lullaby", "actors": _tug()}],
		["title&", "ある日――", 2.2], ["wait", 0.6], ["sfx", "push"], ["shiver&", "beast", 0.8], ["hop&", "k1"], ["hop&", "friend"], ["wait", 0.5], ["hop", "eyelet"], ["say", "eye", LINES["wake"]], ["emote", "hero", "light", 1.2],
		["look", BACK], ["turn_to&", PI * 0.66, 0.9], ["zoom&", 1.25, 0.9], ["cam", Vector2(8.5, 8.6), 0.9], ["emote&", "k1", "note", 1.8], ["emote&", "k2", "note", 1.8], ["emote&", "friend", "note", 1.8], ["hop&", "k2", 2], ["wait", 0.7], ["emote", "beast", "heart", 1.6]] + _heave() + [
		["emote&", "k1", "heart", 1.6], ["hop&", "k1", 3], ["hop&", "k2", 3], ["say", "eye", LINES["seen"]], ["zoom&", 1.0, 2.4], ["turn&", 0.5, 4.0], ["say", "", p[9]], ["sync"], ["fade", 0.0, 0.8],
		# さいごは、火のそば。わすれていく分は、そばにいる人が おぼえている（はじまりの、母の言葉のとおり）
		["stage", {"set": "ruin", "air": "night", "cam": Vector2(14.4, 9.0), "angle": -0.2, "zoom": 2.0, "bgm": "lullaby", "actors": _graves({"hero": ["hero", Vector2(13.4, 9.6), E, "kneel"], "mina": ["mina", Vector2(15.4, 9.6), W, "kneel"], "charm": ["charm_set", GRAVES + Vector2(0.4, 0.7), S], "cloak": ["cloak", GRAVES + Vector2(1.1, 0.85), S]}, true)}],
		["light", "lantern", 90], ["ember", "hero", 0.8], ["wait", 0.8], ["say", "", LINES["dim"]], ["emote", "hero", "dots", 1.6], ["face", "hero", "mina"], ["say", "mina", LINES["forget"]], ["emote&", "hero", "tear", 1.4], ["wait", 0.5], ["say", "mina", LINES["tell"]], ["emote&", "mina", "note", 2.0], ["emote&", "hero", "heart", 2.0], ["zoom&", 1.0, 3.0], ["turn&", 0.25, 6.0], ["wait", 2.6],
		["fade", 0.0, 1.4], ["title", p[10], 4.0],
	]
