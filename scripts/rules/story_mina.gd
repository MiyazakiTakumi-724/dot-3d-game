class_name StoryMina
extends RefCounted
## 幼なじみのミナと、「おもかげ灯し」に目覚めるまで（2026-12-26 夜）。ユーザーの決定：
## ・ミナは主人公といっしょに逃げて、はじまりの町でずっと暮らす。途中までは思い出話が中心。
## ・ぬしを倒すたびに、ブライトの見た絵（人の愚かさ）と考えを聞き、人は滅ぶべきなのか悩んで相談する（ask）。
## ・子守歌の続きがきっかけで、リナから聞いた「灯りには、ともした人の見たものが のこる」を思い出す（song）。
## ・リナがいた頃よりも昔の村の出来事と、リナの記憶から、人の優しさを思い出す（light）。そして、四つの地方の裏を探しに行く（seek）。
## ・裏をぜんぶ見て、塔に挑むと決める（gate・vow）。
## 人の言葉・昔の話の中身・動きは【提案】（Gemini の2つのモデルにも穴を見てもらった）。
##
## 昔の村（_old_fire）：火をうばいに来た人たちに、灯り守は火をわけた。その人たちがつくったのが、はじまりの町。
## リナの記憶（_dan）：パンをぬすんだ少年は、父ダンだった。
## 塔の門で見るもの（_valley）：あの夜、谷でミナが黒い光にのまれかけたとき、主人公は胸の灯りをミナに分けた。二人とも力つきて
## ねむった（だから、走ったあとのことを覚えていない）。黒い王の左手が、二人を外とうでくるんだ（記憶のかけら11）。
##
## 場面は続けて流す：mina_song → mina_light → mina_seek（町のたき火）、mina_gate → mina_vow（塔の門の前）。

const N := Vector2(0, -1)
const S := Vector2(0, 1)
const E := Vector2(1, 0)
const W := Vector2(-1, 0)
const GOLD := StoryScenes.GOLD
const DARK := StoryScenes.DARK
const PALE := StoryScenes.PALE
const BACK := StoryRegions.BACK

const NAMES := {"kid1": "ミナ", "mina": "ミナ", "lina": "母 リナ", "eye": "塔の目", "keeper": "むかしの 灯り守", "r1": "火の 消えた 人", "v1": "村の 男",
	"boy": "少年", "boy2": "少年", "lina_kid": "おさない リナ", "baker": "パン屋", "baker2": "パン屋", "elder2": "村の 長老", "voices": "村の 人たち"}
## 塔の門の前で待っているミナ（Story.PEOPLE の id）
const WHO := "mina_gate"
## 相談できるのは、地方のぬしを1〜3体倒したとき（4体目のあとは song）
const ASK_MAX := 3
## 場面 → 次に続けて流す場面
const NEXT := {"mina_song": "mina_light", "mina_light": "mina_seek", "mina_gate": "mina_vow"}

const LINES := {
	# 相談（ミナ）
	"ask_told": "塔の目が 見せた 絵を、\nミナに 話した。",
	"ask1_a": "おかえり！\nぬしを 倒したって、ほんと？\n……どうしたの？",
	"ask1_b": "……そっか。\nひどいね。",
	"ask1_c": "うまく 言えないから、\nはい。おだんご。\nきょうは 大きいほう、あげる。",
	"ask2_a": "おかえり。\n……また、見たんだね。",
	"ask2_b": "わたしたちも、だれかに\n石を 投げた こと、\nあるのかな。",
	"ask2_c": "……おぼえて ないだけで。",
	"ask3_a": "おかえり。\n……きょうの おだんご、\nあんまり あまく ないの。",
	"ask3_b": "ねえ。……人って、\nいない ほうが いいのかな。",
	"ask3_c": "……ごめん。\nいまの、なし。",
	# 相談（セナ）
	"sena_told": "塔の目が 見せた 絵を、\nセナに 話した。",
	"sena1_a": "……わたしもな。\n石を 投げる がわに、\nいた ことが ある。",
	"sena1_b": "言いわけは、しない。",
	"sena2_a": "答えか。\n……わたしに 聞くな。",
	"sena2_b": "あいつを ひとりで\n行かせた 日から、\nずっと さがしてる。",
	"sena3_a": "……毎朝、うちの 戸の 前に\n薪が 置いて あるんだ。",
	"sena3_b": "だれが 置いてるのか、\n十年 たっても 知らん。",
	"sena3_c": "……答えには なってないな。\nただ、毎朝 あるんだ。",
	# 子守歌
	"song_a": "おかえり。\n……かお、まっしろだよ。",
	"song_told": "塔の目に 聞かれた ことを、\nミナに 話した。",
	"song_b": "……人は、\nほろびた ほうが いい？",
	"song_c": "ちがうよ、って\n言いたいのに。\n……うまく、言えないや。",
	"song_d": "ねむれない ときは、これ。\nリナおばさんの 子守歌。",
	"song_e": "へんな 歌だよね。\nねる まえの 子に、\n『見ておいで』だって。",
	"song_f": "この つづき、\nなんだっけ。\n♪ ともした ひとの……",
	"song_g": "ともした ひとの……\nうーん……。",
	# 村の夕方
	"lamps": "あのころ、夕方に なると、\nみんな ランプを 持って\n火を もらいに 来た。",
	"kid_ask": "リナおばさん。\nそんなに わけたら、\nなくなっちゃうよ？",
	"lina_share": "ふふ、だいじょうぶ。\n灯りはね、\nわけても へらないの。",
	"lina_keep": "それにね。\n灯りには、ともした 人の\n見た ものが のこるのよ。",
	"kid_what": "見た もの？",
	"lina_ask": "そう。だから、まよった ときは\n灯りに 聞いて ごらん。\nきっと、見せて くれるから。",
	# 目覚める
	"wake": "灯りには、ともした 人の\n見た ものが のこる。",
	"glow": "えっ……。\n胸、光ってる。\n……たき火も！",
	"power": "新しい 力「おもかげ灯し」に\n目覚めた！",
	"read": "たき火に 手を かざすと、\nずっと 昔の 冬が\n見えて きた。",
	# 昔の村
	"old_rob": "火を よこせ！\nよこさないなら、\nうばって いくぞ！",
	"old_no": "これは、うちの 火だ！\nかえれ！",
	"old_cold": "……こんなに\nつめたく なって。",
	"old_why": "……なぜだ。\nうばいに 来たんだぞ。",
	"old_share": "灯りはね、\nわけても へらないんだよ。",
	"old_town": "その 人たちは、\nもらった 火を 持って 谷を 出て、\n町を つくった。",
	"old_now": "その 町が、十年前、\n谷の 入口で 見つかった\nふたりの 子を あたためた。",
	# リナの記憶
	"dan_thief": "どろぼう！\nパンを かえせ！",
	"dan_eye": "人は、ぬすむ。\n人は、追う。\n……それだけだ。",
	"dan_eat": "……食え。\nおれは、もう 食った。",
	"dan_lie": "うそ。\nおなか、鳴ってるよ。",
	"dan_call": "おじさん、こっち！\nうらに まわって！",
	"dan_say": "……ばかやろう。\nそれを、早く 言え。",
	"dan_fire": "ふたりとも、おいで。\nまずは、火に あたりな。",
	"dan_wood": "つぎの 朝。\nどの 家の 前にも、\nわった 薪が 積んで あった。",
	"dan_name": "ねえ。\nなまえ、なんて いうの？",
	"dan_dan": "……ダン。",
	# 裏を探しに
	"seek_dan": "……ダンおじさんだ。",
	"seek_tot": "じゃあ、あの ちいさい 子……\nわたしの おとうさんだ。\n拾われた 子だって、聞いた。",
	"seek_me": "おじさんが パンを\nぬすんで なかったら、\nわたし、ここに いないんだ。",
	"seek_ask": "……ねえ。\n塔の目が 見せた 四つの 絵、\nうらからも 見た？",
	"seek_front": "塔からじゃ、\nうらは 見えないもんね。",
	"seek_lamp": "村の 火を わけた ランプが、\nぬしの いた 所の そばに\nまだ のこって いるかも しれない。",
	"seek_key": "%s：おもかげ灯し\n灯りが、ランプの ほうを 教える。\nそばで 使うと、記憶が 見える。",
	"seek_go": "見て おいでよ。\nうらも、おもても！",
	# 塔の門
	"cold": "……さむい。\nからだが、\nうごかないよ……。",
	"dark": "黒い 光が、ミナを\nのみこもうと していた。\n魔物に なった けものの ように。",
	"warm": "……あったかい。",
	"sleep": "ふたつの 灯りは、\nよりそって ねむりに ついた。",
	"gave": "……そっか。\nあの夜、わたしに\nわけて くれたんだ。",
	"ten": "十年、ずっと ここに あったんだね。\nだから ちっとも、\nさむく なかったんだ。",
	"behind": "自分の せなかは、\n自分じゃ 見えないもんね。\n……見せて あげられて、よかった。",
	"vow_ask": "『人は、ほろびた ほうが いい。\nそう 思わないか。』",
	"vow": "しずかに、首を ふった。\n胸の 灯りは、\nもう ゆれなかった。",
	"go": "いって らっしゃい。\nあしたも いっしょに\nあそぼうね。",
}

static func has(id: String) -> bool:
	return id in all_ids()

static func all_ids() -> Array:
	return ["mina_ask:1", "mina_ask:2", "mina_ask:3", "sena_ask:1", "sena_ask:2", "sena_ask:3", "mina_song", "mina_light", "mina_seek", "mina_gate", "mina_vow"]

## その場に立つ人（Story.PEOPLE の id）。
static func people(id: String) -> Array:
	if id.begins_with("sena_ask"):
		return ["sena"]
	return [WHO] if id in ["mina_gate", "mina_vow"] else ["mina"]

## 黒い画面から始まる（前の場面から続く）か。
static func black(id: String) -> bool:
	return id in NEXT.values()

## いま、その人に相談できるなら場面の id（なければ ""）。region はたおした地方のぬしの数。
static func ask_due(person_id: String, seen: Dictionary, region: int) -> String:
	if not person_id in ["mina", "sena"] or region < 1 or region > ASK_MAX:
		return ""
	var id := "%s_ask:%d" % [person_id, region]
	return "" if seen.get(StoryScenes.seen_flag(id), false) else id

static func steps(id: String, pages: Array) -> Array:
	if id.contains("_ask:"):
		return _ask(id.get_slice("_", 0), int(id.get_slice(":", 1)))
	match id:
		"mina_song": return _song() + _village()
		"mina_light": return _wake() + _old_fire() + _dan()
		"mina_seek": return _seek()
		"mina_gate": return _call(pages) + _valley()
	return _vow()

# ---------------------------------------------------------------- 相談

## 見た絵のことを、ミナ・セナに話す。ふたりとも、すぐには答えられない。
static func _ask(who: String, n: int) -> Array:
	var t := LINES
	if who == "sena":
		var out: Array = [["face", "sena", "hero"], ["walk", "hero", "sena", 44.0], ["face", "hero", "sena"], ["zoom&", 2.0, 0.8], ["cam&", "sena", 0.8], ["emote&", "hero", "dots", 1.6], ["wait", 0.7], ["say", "", t["sena_told"]], ["face", "sena", S], ["emote", "sena", "dots", 1.6]]
		for k in ["a", "b", "c"]:
			if t.has("sena%d_%s" % [n, k]):
				out.append_array([["say", "sena", t["sena%d_%s" % [n, k]]], ["wait", 0.3]])
		return out + [["face", "sena", "hero"], ["zoom&", 1.0, 0.6], ["cam", "hero", 0.6]]
	var o: Array = [["emote", "mina", "!"], ["walk", "mina", "hero", 78.0], ["face", "hero", "mina"], ["zoom&", 2.0, 0.8], ["cam&", "hero", 0.8], ["say", "mina", t["ask%d_a" % n]], ["face", "hero", S], ["emote", "hero", "dots", 1.6], ["face", "hero", "mina"], ["say", "", t["ask_told"]], ["emote", "mina", "dots", 1.6]]
	match n:
		1:
			o.append_array([["say", "mina", t["ask1_b"]], ["wait", 0.5], ["pose", "mina", "reach"], ["say", "mina", t["ask1_c"]], ["pose", "mina", ""], ["emote&", "hero", "heart", 1.4], ["wait", 0.6]])
		2:
			o.append_array([["face", "mina", S], ["say", "mina", t["ask2_b"]], ["wait", 0.6], ["say", "mina", t["ask2_c"]], ["emote&", "hero", "dots", 1.6], ["wait", 0.8]])
		3:
			o.append_array([["face", "mina", S], ["wait", 0.4], ["say", "mina", t["ask3_b"]], ["emote", "hero", "!"], ["wait", 0.5], ["face", "mina", "hero"], ["say", "mina", t["ask3_c"]], ["emote&", "mina", "tear", 1.6], ["wait", 0.9]])
	return o + [["zoom", 1.0, 0.6]]

# ---------------------------------------------------------------- 子守歌の続き（町のたき火のそば）

static func _song() -> Array:
	var t := LINES
	return [
		["emote", "mina", "!"], ["walk", "mina", "hero", 78.0], ["face", "hero", "mina"], ["zoom&", 2.0, 0.8], ["cam&", "hero", 0.8], ["say", "mina", t["song_a"]], ["emote", "hero", "dots", 1.6], ["say", "", t["song_told"]], ["wait", 0.3], ["say", "mina", t["song_b"]],
		["face", "mina", S], ["emote", "mina", "dots", 1.8], ["say", "mina", t["song_c"]], ["fade", 0.0, 0.8],
		# 夜、たき火のそばで
		["alone"], ["air", "night"], ["bgm", ""], ["place", "hero", "fire_a"], ["place", "mina", "fire_b"], ["face", "hero", "fire"], ["face", "mina", "fire"], ["cam", "fire", 0.01], ["zoom", 2.0, 0.01], ["fade", 1.0, 0.9], ["wait", 1.0],
		["face", "mina", "hero"], ["say", "mina", t["song_d"]], ["bgm", "lullaby"], ["face", "mina", "fire"], ["emote&", "mina", "note", 2.2], ["say", "mina", StoryScenes.SONG[1]], ["wait", 0.6],
		["face", "mina", "hero"], ["say", "mina", t["song_e"]], ["say", "mina", t["song_f"]], ["face", "mina", S], ["emote", "mina", "dots", 1.6], ["say", "mina", t["song_g"]],
		["emote", "hero", "!"], ["light", "hero", 34], ["sfx", "seal", -8.0], ["wait", 0.6], ["light", "hero", 60], ["sfx", "seal", -4.0], ["emote&", "hero", "light", 1.6], ["wait", 0.7], ["fade", 0.0, 0.8], ["hide", "mina"],
	]

## 村の夕方（平らな2D）。みんなが火をもらいに来る。リナが、灯りに のこるものの話をして、続きを歌う。
static func _village() -> Array:
	var t := LINES
	var out: Array = [
		["stage", {"set": "village_back", "angle": 0.0, "flat": {"grade": "eve1"}, "bgm": "lullaby", "air": "dusk", "cam": Vector2(9, 8.0), "actors": {
			"lantern": ["lantern", Vector2(9.5, 8.0)], "lina": ["lina", Vector2(8.2, 8.4), E], "hero": ["kid", Vector2(7.2, 9.4), E], "kid1": ["child", Vector2(8.4, 10.2), N],
			"a1": ["granny", Vector2(4, 9), E], "a2": ["smith", Vector2(15, 9), W], "a3": ["elder", Vector2(13, 12), N]}}],
		["f_lamp", "lantern"], ["wait", 0.5], ["say", "", t["lamps"]],
	]
	# 火をわけるたびに、村が少しずつ明るくなる
	for row in [["a2", Vector2(11.2, 8.2), Vector2(14.4, 8.6), "eve1"], ["a3", Vector2(10.8, 9.6), Vector2(12.4, 11.2), "eve2"], ["a1", Vector2(9.4, 10.2), Vector2(5.4, 10.6), "eve3"]]:
		out.append_array([["walk", row[0], row[1], 84.0], ["face", row[0], "lantern"], ["pose", "lina", "reach"], ["f_orb", "lantern", row[0], 0.7], ["sfx", "seal", -9.0], ["f_lamp", row[0]], ["f_grade&", row[3], 0.6], ["pose", "lina", ""], ["walk&", row[0], row[2], 60.0], ["wait", 0.2]])
	return out + [
		["face", "kid1", "lina"], ["hop&", "kid1"], ["say", "kid1", t["kid_ask"]], ["face", "lina", "kid1"], ["emote&", "lina", "note"], ["say", "lina", t["lina_share"]],
		["f_orb", "lantern", "kid1", 0.7], ["f_lamp", "kid1"], ["f_orb&", "lantern", "hero", 0.7], ["f_lamp", "hero"], ["f_grade&", "dusk", 0.8], ["hop&", "kid1", 2], ["wait", 0.5],
		["face", "lina", "hero"], ["face", "hero", "lina"], ["say", "lina", t["lina_keep"]], ["emote&", "hero", "?", 1.0], ["say", "kid1", t["kid_what"]], ["say", "lina", t["lina_ask"]], ["face", "lina", S], ["emote&", "lina", "note", 2.4], ["say", "lina", StoryScenes.SONG[2]], ["emote&", "hero", "heart", 1.6], ["wait", 1.4], ["fade", 0.0, 0.9],
	]

# ---------------------------------------------------------------- 目覚める → 昔の村 → リナの記憶

static func _by_the_fire() -> Array:
	return [["alone"], ["air", "night"], ["place", "hero", "fire_a"], ["place", "mina", "fire_b"], ["face", "hero", "fire"], ["face", "mina", "fire"], ["cam", "fire", 0.01], ["zoom", 2.0, 0.01]]

static func _wake() -> Array:
	var t := LINES
	return _by_the_fire() + [
		["bgm", "lullaby"], ["light", "hero", 40], ["fade", 1.0, 0.9], ["wait", 0.5], ["say", "", t["wake"]], ["light", "hero", 70], ["sfx", "seal"], ["wait", 0.5], ["emote&", "mina", "!"], ["face", "mina", "hero"], ["say", "mina", t["glow"]],
		["pose", "hero", "raise"], ["fx", "beam", "hero"], ["fx", "ring", "hero"], ["sfx", "flash"], ["flash", 0.4], ["shake", 2.0], ["light", "hero", 130], ["grains", "hero", GOLD, 80, 50.0, 40.0, 2.2], ["wait", 0.8], ["sfx", "chest"], ["say", "", t["power"]], ["pose", "hero", ""],
		["face", "hero", "fire"], ["pose", "hero", "reach"], ["light", "hero", 70], ["flow", "fire", "hero", GOLD, 60], ["say", "", t["read"]], ["grains", "fire", GOLD, 80, 40.0, 50.0, 2.2], ["flash", 0.3], ["fade", 0.0, 0.7], ["hide", "mina"],
	]

## リナが生まれるより、ずっと昔の村。火をうばいに来た人たちに、灯り守は火をわけた。
static func _old_fire() -> Array:
	var t := LINES
	return [
		["stage", {"set": "village_old", "air": "snow_night", "tone": 0.45, "cam": Vector2(9.5, 9.6), "angle": 0.16, "bgm": "mist", "actors": {
			"lantern": ["lantern", Vector2(9.5, 7.6)], "keeper": ["ancient", Vector2(9.5, 8.8), N], "v1": ["ancient_red", Vector2(7.6, 9.0), S], "v2": ["ancient_blue", Vector2(11.4, 9.0), S],
			"r1": ["raider", Vector2(8.6, 14.0), N], "r2": ["raider2", Vector2(10.6, 14.2), N], "tot": ["old_kid", Vector2(9.6, 14.6), N]}}],
		["title&", "灯りに のこる、いちばん 古い 冬", 3.0], ["wait", 1.4], ["walk&", "r1", Vector2(8.4, 11.6), 30.0], ["walk&", "r2", Vector2(10.8, 11.8), 30.0], ["walk&", "tot", Vector2(9.6, 13.2), 18.0], ["wait", 0.9], ["emote&", "v1", "!"], ["emote&", "v2", "!"], ["face", "keeper", S], ["sync"],
		["pose", "r1", "raise"], ["pose", "r2", "raise"], ["emote&", "r1", "anger", 1.6], ["say", "r1", t["old_rob"]], ["pose", "v1", "raise"], ["pose", "v2", "raise"], ["emote&", "v1", "anger", 1.6], ["say", "v1", t["old_no"]], ["shiver&", "r1", 1.4], ["shiver&", "r2", 1.4], ["wait", 0.5],
		# 列のうしろで、子どもが たおれる
		["bgm", ""], ["sfx", "land", -4.0], ["pose", "tot", "down"], ["emote&", "keeper", "!"], ["face", "r1", "tot"], ["face", "r2", "tot"], ["pose", "r1", ""], ["pose", "r2", ""], ["wait", 0.6],
		["bgm", "lullaby"], ["zoom&", 2.0, 0.9], ["cam&", Vector2(9.6, 12.2), 1.2], ["walk", "keeper", Vector2(9.6, 12.4), 44.0], ["pose", "keeper", "kneel"], ["say", "keeper", t["old_cold"]], ["wait", 0.3], ["pose", "keeper", "reach"], ["flow", "lantern", "tot", GOLD, 60], ["sfx", "seal"], ["wait", 0.9], ["light", "tot", 60], ["wait", 0.6], ["pose", "tot", "kneel"], ["emote", "tot", "light", 1.4], ["pose", "keeper", ""],
		["face", "r1", "keeper"], ["say", "r1", t["old_why"]], ["face", "keeper", "r1"], ["say", "keeper", t["old_share"]], ["pose", "r1", "kneel"], ["emote", "r1", "tear", 1.6], ["pose", "r2", "kneel"], ["pose", "v1", ""], ["pose", "v2", ""],
		["zoom&", 1.0, 1.0], ["cam&", Vector2(9.5, 10.2), 1.0], ["flow", "lantern", "r1", GOLD, 40], ["flow", "lantern", "r2", GOLD, 40], ["wait", 0.7], ["light", "r1", 46], ["light", "r2", 46], ["sfx", "seal", -4.0], ["wait", 1.0],
		["stage", {"set": "plain", "air": "dawn", "tone": 0.45, "cam": Vector2(8.5, 7.0), "angle": 0.1, "bgm": "lullaby", "actors": {"f": ["fire", Vector2(8.5, 7.0)], "r1": ["raider", Vector2(6.8, 7.2), E], "r2": ["raider2", Vector2(10.2, 7.2), W], "tot": ["old_kid", Vector2(8.5, 8.8), N], "w1": ["firewood", Vector2(5.6, 5.6)], "w2": ["firewood", Vector2(11.4, 5.6)]}}],
		["light", "f", 100], ["emote&", "tot", "note"], ["hop&", "tot", 2], ["turn&", 0.3, 6.0], ["say", "", t["old_town"]],
		["stage", {"set": "plain", "air": "night", "tone": 0.45, "cam": Vector2(8.5, 7.0), "angle": 0.1, "bgm": "lullaby", "actors": {"f": ["fire", Vector2(8.5, 6.6)], "sena": ["hunter", Vector2(8.5, 9.4), N, "kneel"], "mayor": ["elder", Vector2(6.2, 7.4), E], "granny": ["granny", Vector2(10.9, 7.2), W], "bundle": ["bundle", Vector2(7.9, 8.0), S], "bundle2": ["bundle2", Vector2(9.1, 8.0), S]}}],
		["light", "f", 100], ["pose", "granny", "reach"], ["emote&", "sena", "tear", 1.8], ["turn&", 0.3, 6.0], ["say", "", t["old_now"]], ["wait", 0.5],
	]

## リナの記憶。塔から見れば「ぬすんだ子」。うらへまわると、その子は 自分では食べていない。
static func _dan() -> Array:
	var t := LINES
	return [
		["stage", {"set": "village", "air": "dusk", "angle": 0.0, "cam": Vector2(6.4, 6.6), "bgm": "mist", "actors": {
			"lantern": ["lantern", Vector2(9.5, 8.0)], "boy": ["dan_kid", Vector2(12.4, 7.0), N], "baker": ["smith", Vector2(14.4, 6.8), W], "elder": ["elder", Vector2(13, 9), W],
			"boy2": ["dan_kid", Vector2(4.2, 1.9), E], "tot2": ["tot", Vector2(5.4, 1.9), W, "kneel"], "lina_kid": ["lina_kid", Vector2(8.0, 3.4), N], "baker2": ["smith", Vector2(8.2, 6.8), N], "elder2": ["elder", Vector2(9.8, 5.6), N]},
			"flat": {"lens": 1.0, "tint": 0.9, "solid": ["boy2", "tot2", "lina_kid", "baker2", "elder2"], "paint": ["boy", "baker", "elder"]}}],
		["title&", "母 リナの 灯りに のこる、子どもの ころ", 3.0], ["wait", 1.2], ["pose", "boy", "raise"], ["sfx", "land", -10.0], ["wait", 0.4], ["pose", "boy", ""], ["emote&", "baker", "!"], ["say", "baker", t["dan_thief"]], ["walk&", "boy", Vector2(2.2, 7.0), 110.0], ["walk&", "elder", Vector2(8.0, 9.0), 60.0], ["wait", 0.3], ["walk", "baker", Vector2(5.6, 7.0), 84.0], ["emote&", "baker", "anger", 1.6], ["walk", "boy", Vector2(2.0, 4.6), 90.0], ["wait", 0.3],
		["say", "eye", t["dan_eye"]], ["f_turn", BACK, StoryRegions.turn_hint()],
		["bgm", "lullaby_sad"], ["zoom&", 2.0, 0.9], ["cam", Vector2(5.2, 2.2), 0.9], ["pose", "boy2", "reach"], ["spawn", "bread", "bread", Vector2(4.85, 2.0), S], ["wait", 0.5], ["say", "boy2", t["dan_eat"]], ["pose", "boy2", ""], ["pose", "tot2", "reach"], ["wait", 0.4], ["hide", "bread"], ["pose", "tot2", ""], ["emote", "tot2", "heart", 1.4], ["face", "boy2", N], ["emote", "boy2", "dots", 1.4],
		["walk", "lina_kid", Vector2(7.4, 2.2), 50.0], ["face", "lina_kid", "boy2"], ["emote", "boy2", "!"], ["walk&", "boy2", Vector2(5.9, 2.1), 90.0], ["say", "lina_kid", t["dan_lie"]], ["wait", 0.3], ["face", "lina_kid", E], ["pose", "lina_kid", "raise"], ["say", "lina_kid", t["dan_call"]], ["pose", "lina_kid", ""],
		["zoom&", 1.0, 0.8], ["cam&", Vector2(6.8, 2.8), 0.8], ["walk&", "elder2", Vector2(9.6, 2.8), 80.0], ["walk", "baker2", Vector2(8.6, 2.2), 80.0], ["face", "baker2", "boy2"], ["pose", "baker2", "raise"], ["wait", 0.5], ["emote", "baker2", "dots", 1.4], ["pose", "baker2", ""], ["zoom&", 2.0, 0.8], ["cam&", Vector2(6.8, 2.4), 0.8], ["say", "baker2", t["dan_say"]], ["walk", "baker2", Vector2(7.0, 1.8), 40.0], ["pose", "baker2", "reach"], ["spawn", "bread", "bread", Vector2(6.4, 2.0), S], ["emote&", "tot2", "note", 1.6], ["wait", 0.6],
		["pose", "baker2", ""], ["say", "elder2", t["dan_fire"]], ["emote", "boy2", "tear", 1.8], ["wait", 0.4],
		["stage", {"set": "village", "air": "dawn", "tone": 0.35, "cam": Vector2(8.6, 7.6), "angle": -0.14, "bgm": "title", "actors": {"lantern": ["lantern", Vector2(9.5, 8.0)], "boy": ["dan_kid", Vector2(7.6, 9.4), S], "log": ["firewood", Vector2(7.6, 10.2)], "tot": ["tot", Vector2(10.8, 9.2), W], "lina_kid": ["lina_kid", Vector2(5, 6.6), S],
			"w1": ["firewood", Vector2(3.4, 6.4)], "w2": ["firewood", Vector2(13.4, 6.4)], "w3": ["firewood", Vector2(16.2, 6.4)], "baker": ["smith", Vector2(14.6, 6.8), S]}}],
		["title&", "つぎの 朝――", 2.0], ["pose", "boy", "raise"], ["wait", 0.4], ["pose", "boy", ""], ["sfx", "strike", -8.0], ["shake", 0.5], ["wait", 0.5], ["pose", "boy", "raise"], ["wait", 0.4], ["pose", "boy", ""], ["sfx", "strike", -8.0], ["shake", 0.5], ["emote&", "baker", "!"], ["say", "", t["dan_wood"]],
		["walk", "lina_kid", Vector2(6.4, 8.6), 50.0], ["face", "lina_kid", "boy"], ["face", "boy", "lina_kid"], ["zoom&", 2.0, 0.9], ["cam", Vector2(7.2, 9.0), 0.9], ["say", "lina_kid", t["dan_name"]], ["face", "boy", S], ["emote", "boy", "dots", 1.6], ["face", "boy", "lina_kid"], ["say", "boy", t["dan_dan"]], ["emote&", "lina_kid", "heart", 1.8], ["wait", 1.6], ["fade", 0.0, 0.9],
	]

## 町のたき火のそばに戻る。四つの絵のうらを、見に行くことにする。
static func _seek() -> Array:
	var t := LINES
	return _by_the_fire() + [
		["bgm", "lullaby"], ["light", "hero", 44], ["face", "mina", "hero"], ["fade", 1.0, 0.9], ["emote", "hero", "tear", 1.8], ["say", "mina", t["seek_dan"]], ["wait", 0.4], ["say", "mina", t["seek_tot"]], ["say", "mina", t["seek_me"]], ["emote&", "hero", "heart", 1.6], ["face", "mina", "fire"], ["wait", 1.0],
		["face", "mina", "hero"], ["say", "mina", t["seek_ask"]], ["emote", "hero", "!"], ["say", "mina", t["seek_front"]], ["emote&", "hero", "light", 1.6], ["light", "hero", 60], ["say", "", t["seek_lamp"]], ["sfx", "chest"], ["say", "", t["seek_key"] % KeyBinds.label("light")],
		["zoom&", 1.0, 1.0], ["air", "dawn"], ["bgm", "town"], ["hop&", "mina", 2], ["say", "mina", t["seek_go"]], ["emote&", "hero", "light", 1.4], ["fade", 0.0, 0.7], ["hide", "mina"], ["wait", 0.2], ["fade", 1.0, 0.6],
	]

# ---------------------------------------------------------------- 塔の門の前：あの夜の谷 → 決意

## ミナが呼びとめて、自分の灯りも見てほしいと言う。
static func _call(pages: Array) -> Array:
	var out: Array = [["emote", WHO, "!"], ["follow", WHO], ["walk", WHO, "hero", 70.0], ["face", "hero", WHO]]
	for i in pages.size():
		if i == 1:
			out.append_array([["emote&", WHO, "dots", 1.4], ["wait", 0.5]])
		out.append(["say", WHO, pages[i]])
	return out + [["zoom&", 2.0, 0.8], ["cam&", "hero", 0.8], ["pose", "hero", "reach"], ["light", "hero", 44], ["wait", 0.5], ["light", WHO, 34], ["sfx", "seal", -4.0], ["emote&", WHO, "!"], ["flow", WHO, "hero", GOLD, 50], ["wait", 1.0], ["flash", 0.3], ["bgm", ""], ["fade", 0.0, 0.8], ["title", "――あの夜の、つづき――", 2.6]]

## あの夜の谷。言葉を減らして、動きで見せる：ころぶ → 黒い光 → 灯りを分ける → 二人とも ねむる → 黒い王の左手。
static func _valley() -> Array:
	var t := LINES
	return [
		["stage", {"set": "mist", "air": "night", "cam": Vector2(5, 5.6), "angle": -0.2, "bgm": "mist", "actors": {"hero": ["kid", Vector2(2.4, 5.5), E], "kid1": ["child", Vector2(1.4, 6.0), E]}}],
		["light", "hero", 46], ["walk&", "hero", Vector2(8.4, 5.5), 62.0], ["cam&", Vector2(6.6, 5.6), 1.6], ["walk", "kid1", Vector2(5.8, 6.0), 62.0], ["sfx", "land", -6.0], ["pose", "kid1", "kneel"], ["shiver", "kid1", 0.5], ["wait", 0.4],
		["fx", "dark", "kid1"], ["sfx", "growl", -8.0], ["grains", "kid1", DARK, 50, 26.0, 24.0, 2.4], ["shiver", "kid1", 3.0], ["emote", "hero", "!"], ["face", "hero", "kid1"], ["pose", "kid1", "down"], ["grains", "kid1", DARK, 50, 22.0, 20.0, 2.6], ["say", "kid1", t["cold"]],
		["walk", "hero", Vector2(7.0, 6.0), 96.0], ["face", "hero", "kid1"], ["pose", "hero", "kneel"], ["emote", "hero", "tear", 1.2], ["say", "", t["dark"]],
		["zoom&", 2.0, 0.8], ["cam&", Vector2(6.4, 5.9), 0.8], ["light", "hero", 74], ["wait", 0.7], ["pose", "hero", "reach"], ["flow", "hero", "kid1", GOLD, 60], ["sfx", "seal"], ["wait", 0.8], ["light", "kid1", 56], ["flash", 0.2], ["grains", "kid1", DARK, 40, 14.0, 46.0, 1.4], ["grains", "kid1", GOLD, 40, 20.0, 26.0, 2.0],
		["bgm", "lullaby"], ["pose", "kid1", "kneel"], ["wait", 0.6], ["emote&", "kid1", "light", 1.4], ["say", "kid1", t["warm"]], ["emote", "hero", "heart", 1.2],
		["shiver", "hero", 0.8], ["light", "hero", 30], ["light", "kid1", 30], ["pose", "hero", "down"], ["sfx", "land", -10.0], ["wait", 0.5], ["pose", "kid1", "down"], ["wait", 0.6], ["light", "hero", 20], ["light", "kid1", 20], ["say", "", t["sleep"]],
		["zoom&", 1.0, 1.4], ["cam&", Vector2(8.0, 5.4), 1.4], ["bgm", "lullaby_sad"], ["spawn", "king", "king", Vector2(13.4, 5.2), W], ["walk", "king", Vector2(8.4, 5.6), 30.0], ["wait", 0.4], ["pose", "king", "kneel"], ["shiver", "king", 1.4], ["wait", 1.4], ["fade", 0.0, 1.2],
	]

## 塔の門の前に戻る。人は、ほろびたほうがいいのか。答えが、胸の中にある。
static func _vow() -> Array:
	var t := LINES
	return [
		["air", "dusk"], ["walk", WHO, "hero", 240.0], ["cam", "hero", 0.01], ["zoom", 2.0, 0.01], ["face", "hero", WHO], ["face", WHO, "hero"], ["bgm", "lullaby"], ["fade", 1.0, 0.9], ["light", "hero", 34], ["light", WHO, 34], ["emote&", "hero", "tear", 1.8], ["wait", 0.8],
		["say", WHO, t["gave"]], ["emote&", WHO, "tear", 1.6], ["say", WHO, t["ten"]], ["say", WHO, t["behind"]], ["wait", 0.4],
		["bgm", ""], ["face", "hero", "gate"], ["zoom&", 1.0, 0.9], ["wait", 0.6], ["say", "eye", t["vow_ask"]], ["emote", "hero", "dots", 1.4], ["face", "hero", W], ["wait", 0.25], ["face", "hero", E], ["wait", 0.25], ["face", "hero", W], ["wait", 0.25], ["face", "hero", "gate"],
		["bgm", "title"], ["pose", "hero", "raise"], ["fx", "ring", "hero"], ["sfx", "flash", -4.0], ["flash", 0.25], ["light", "hero", 120], ["grains", "hero", GOLD, 60, 40.0, 40.0, 2.2], ["say", "", t["vow"]], ["pose", "hero", ""], ["light", "hero", 60],
		["face", "hero", WHO], ["hop&", WHO, 2], ["say", WHO, t["go"]], ["emote", "hero", "heart", 1.6],
	]
