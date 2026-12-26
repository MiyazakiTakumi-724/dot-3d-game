class_name StoryMina
extends RefCounted
## 幼なじみのミナと、新しい力「こころ灯り」に目覚めるまで（2026-12-26 夜。20:28 のユーザーの決定で作り直した）。ユーザーの決定：
## ・ミナは主人公といっしょに逃げて、はじまりの町でずっと暮らす。途中までは思い出話が中心。
## ・ぬしを倒すたびに、ブライトの見た絵（人の愚かさ）と考えを聞き、人は滅ぶべきなのか悩んで相談する（ask）。
## ・灯りは、ただでは分けられない（代々受け継いできた意味がなくなるから）。わたせるのは、ひとりから ひとりへだけ。
## ・主人公は、はじめから灯りの中の記憶を見られる（おもかげ灯し。StoryRecall）。灯りをもらう前の日まで見えるのを、ふしぎに思っていた。
## ・大切にされたものや人の心には、もともと小さな灯りがある。母や先祖の記憶を見て、初めてそれに気づく。新しい力は、それが分かるようになる力。
##   自分の灯りの中にいる、母や昔の灯り守の灯りも分かるようになる。
## ・子守歌の続きがきっかけで母の話を思い出し（song）、昔の村の出来事と母の記憶から人の優しさを思い出して（light・last）、四つの地方の裏を探しに行く（seek）。
## ・裏をぜんぶ見て、塔に挑むと決める（gate・vow）。
## 人の言葉・昔の話の中身・動き・力の名前は【提案】（Gemini の2つのモデルにも穴を見てもらった）。
##
## 子守歌の夜（_lullaby）：母が続きを歌う。でも、歌の意味は母も知らない（昔の灯り守は、だれも この力に目覚めなかった。2026-12-27 02:13）。
## いちばん古い冬（_old_winter）：食べ物をうばいに来た人たち。「かえれ」とどなった男が、たおれた子に自分の外とうをかける。その人たちが、はじまりの町をつくった。
## 母の子どものころ（_dan）：見えるはずのない日が見えて、主人公は「これは 母の記憶……なのか？」とうたがう。まいごの子は、谷の霧で親とはぐれた よその子。
## パンをぬすんだダンは、その子に食べさせていた。その子はパン屋に引きとられて、のちに ミナの父になる。絵の中で家のうらへ走りこんだダンが、立体になった その場で見つかる。
## 母のさいごの日（_last）：わすれられると思いながら、わらって灯りをわたしていた。母の小さな灯りも、だれも気づかないまま いっしょに ついてきた。
## 灯りの奥（_behind）：遊ぶ人がうしろを向くと、小さな灯りになった母がいる。母は会えると思っていなかったので、おどろいて泣く。
## そのそばに、主人公自身の小さな灯り（子どもの姿）もいる。だから、もらう前の日が見えていた。
## 塔の門で見るもの（_valley）：あの夜、谷で力つきた主人公を、黒い光がのみこもうとした。灯りを持たないミナが だきしめると、
## 胸に小さな灯りが光って、黒い光がしりぞいた。追いついた黒い王は 剣をふりあげるが、左手が それをおさえ、二人を外とうでくるんで 塔の目から かくした
## （記憶のかけら11。二人が生きていた理由。2026-12-26 22:30）。
##
## 場面は続けて流す：mina_song → mina_light → mina_last → mina_seek（町のたき火）、mina_gate → mina_vow（塔の門の前）。

const N := Vector2(0, -1)
const S := Vector2(0, 1)
const E := Vector2(1, 0)
const W := Vector2(-1, 0)
const GOLD := StoryScenes.GOLD
const DARK := StoryScenes.DARK
const PALE := StoryScenes.PALE
const BACK := StoryRegions.BACK

const NAMES := {"kid1": "ミナ", "mina": "ミナ", "lina": "母 リナ", "eye": "塔の目", "keeper": "むかしの 灯り守", "r1": "となり村の 人", "v1": "村の 男",
	"boy": "おさない ダン", "tot": "まいごの 子", "lina_kid": "おさない リナ", "baker": "パン屋", "king": "黒い王", "voices": "村の 人たち"}
## 塔の門の前で待っているミナ（Story.PEOPLE の id）
const WHO := "mina_gate"
## 相談できるのは、地方のぬしを1〜3体倒したとき（4体目のあとは song）
const ASK_MAX := 3
## 場面 → 次に続けて流す場面
const NEXT := {"mina_song": "mina_light", "mina_light": "mina_last", "mina_last": "mina_seek", "mina_gate": "mina_vow"}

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
	"sena2_b": "あいつを ひとりで\n行かせた 日から、\nずっと 答えを さがしてる。",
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
	"song_f": "この つづき、なんだっけ。\nいつも ここで、\nねちゃうんだよね。",
	"song_g": "もらう まえの 日も、\nときどき 見えるんでしょ？",
	"song_h": "つづきを 歌って くれた\n夜が、ないか\nさがして みて！",
	# 子守歌の夜（母が、続きを歌う）
	"lull_a": "ミナは、もう ねて いた。\nじぶんも、ねむくて\nたまらなかった。",
	"lull_awake": "……あら。\nまだ、おきてたの？",
	"lull_odd": "ふふ、へんな 歌でしょう。\n灯り守の 胸に、灯りは\nひとつしか ないのにね。",
	"lull_why": "おばあちゃんも、わけは\n知らないって 言ってた。",
	"lull_end": "そこで、ねむって しまった。\n……いままで、\nわすれて いた。",
	# 灯りの奥へ
	"wake": "『胸の おくにも\nひとつずつ』……。",
	"wake_go": "歌の とおりに、奥の 奥へ\nそっと 手を のばした。",
	"glow": "えっ……。\n胸、光ってる。",
	"read": "いつもは まぶしくて\n見えない 奥に、ちいさな\n灯りが かくれて いた。",
	"read_far": "いちばん 遠い 灯りの\n中に、冬の 日が\n見えて きた。",
	# いちばん古い冬
	"old_rob": "食い物を よこせ！\nよこさないなら、\nうばって いくぞ！",
	"old_no": "うちも ぎりぎりだ！\nかえれ！",
	"old_glow": "どなって いた 男の 胸で、\nちいさな 灯りが ゆれた。",
	"old_why": "……なぜだ。\nうばいに 来たんだぞ。",
	"old_kid": "……子どもは、べつだ。",
	"old_pot": "なにを ぼさっと してる！\nおまえらも、はやく\n火に あたれ！",
	"old_town": "春に なって、\nその 人たちは 谷を 出て、\n町を つくった。",
	"old_now": "その 町が、十年前、\n谷の 入口で 見つかった\nふたりの 子を あたためた。",
	# 母の子どものころ
	"dan_name_call": "リナ！\nもう 日が くれるぞ。",
	"dan_her": "……リナ。\n母の、名前だ。",
	"dan_doubt": "これは 母の 記憶……\nなのか？",
	"dan_him": "この 男の子は、ダン。\nのちの、父だ。",
	"dan_alone": "親を なくした ダンは、\n村の はずれで ひとり、\n生きて いた。",
	"dan_thief": "どろぼう！\nパンを かえせ！",
	"dan_where": "……くそっ。\nどこへ 行った！",
	"dan_like": "塔の目が 見るのは、\nきっと、ここまでだ。",
	"dan_lost": "うらには、村の だれも\n知らない、ちいさい 子が\nいた。",
	"dan_tot": "……いいの？",
	"dan_eat": "ぜんぶ 食え。\nおれは、もう 食った。",
	"dan_lie": "うそ。\nおなか、鳴ってるよ。",
	"dan_who": "だ、だれにも 言うな！\n霧の 谷で、親と\nはぐれた 子なんだ。",
	"dan_fear": "見つかったら、\n追い出される。\nよその 子だって。",
	"dan_call": "おじさん、こっち！\nうらに まわって！",
	"dan_say": "……ばかやろう。\nそれを、早く 言え。",
	"dan_home": "……チビ。\n親は、どうした。",
	"dan_none": "きりの なかで、\nいなく なっちゃった。",
	"dan_come": "……そうか。\nなら、うちに 来い。",
	"dan_you": "おまえもだ。\n腹が へったら、ぬすむな。\n……言え。",
	"dan_tot_is": "この まいごの 子は、\nパン屋の 子に なった。\nのちの、ミナの 父だ。",
	"dan_wood": "ダンは、パンの おれいに、\nどの 家の 前にも\nわった 薪を 積んだ。",
	"dan_name": "ねえ。\nなまえ、なんて いうの？",
	"dan_dan": "……ダン。",
	"dan_wed": "この ふたりが、\nじぶんの 父と 母に なる。",
	"dan_before": "母が 灯りを もらうより、\nずっと 前の 日だ。",
	"dan_same": "灯りが 見て いた はずが\nない。……なのに、\nどうして 見える？",
	# 母のさいごの日（母の がわから）
	"last_forget": "（この子は、わたしを\nわすれて しまう。\n声も。……かおも。）",
	"last_smile": "（だから、わらって\nわたそう。）",
	"last_own": "……いいの。\nあなたが 生きてて くれたら、\nそれで。",
	"last_with": "わたした 灯りの あとを、\n母の ちいさな 灯りが\nついて きて いた。",
	"last_unknown": "母も、気づいて\nいなかった。",
	# 灯りの奥
	"behind_a": "くらやみの 中に、\nだれかが いる。",
	"meet_a": "……え？",
	"meet_b": "わたしが……\n見えるの？",
	"meet_c": "わすれられちゃうと、\n思ってた。",
	"meet_d": "……大きく\nなったねえ。",
	"behind_all": "むかしの 灯り守たちも、\nちいさな 灯りに なって、\nここに いた。",
	"behind_odd": "ふしぎね。\nわたしには、いちども\n見えなかったのに。",
	"behind_own": "あら。ほら、そこ。\nちいさい あなたも、\nちゃんと いるよ。",
	"last_mix": "灯りを もらう まえの、\nじぶんの 灯りだった。",
	"last_days": "もらう まえの 日は、\nなくなって いなかった。",
	"last_why": "大きな 灯りが まぶしくて、\n見えて いなかった だけだ。",
	"behind_go": "行って おいで。\nうらも、おもても、\n見て おいで。",
	"power": "新しい 力「こころ灯り」に\n目覚めた！",
	"power_what": "人の 心や、\n大切に された ものに ある、\nちいさな 灯りが 分かる。",
	# 裏を探しに
	"seek_told": "見て きた ことを、\nミナに 話した。",
	"seek_met": "リナおばさんに、\n会えたの……？",
	"seek_good": "……よかった。\nよかったねえ。",
	"seek_dan": "パンを ぬすんだ 子が、\nダンおじさん……。",
	"seek_tot": "食べさせて もらった 子が、\nわたしの おとうさん。",
	"seek_me": "おじさんが いなかったら、\nわたし、ここに\nいないんだ。",
	"seek_face": "……なあに？\nわたしの かお、\nなにか ついてる？",
	"seek_ask": "……ねえ。\n塔の目が 見せた 四つの 絵、\nうらからも 見た？",
	"seek_front": "塔からじゃ、\nうらは 見えないもんね。",
	"seek_thing": "ぬしの いた 所の そばに、\nだれかが 大切に した ものが\nまだ のこって いる はずだ。",
	"seek_key": "%s：こころ灯り\nちいさな 灯りの ほうを 教える。\nそばで 使うと、記憶が 見える。",
	"seek_go": "見て おいでよ。\nうらも、おもても！",
	# 塔の門
	"fall": "ねえ、どうしたの？\n……ねえってば！",
	"dark": "黒い 光が、\n胸の 灯りを\nのみこもうと して いた。",
	"stay": "……だいじょうぶ。\nミナが、いるよ。",
	"hand": "手、はなさないもん。",
	"small": "灯りを 持たない ミナの 胸で、\nちいさな 灯りが 光って いた。",
	"warm": "……あったかいね。",
	"sleep": "ふたりは 手を つないだまま、\nねむりに ついた。",
	"asleep": "ねむった あとの ことも、\n灯りは 見て いた。",
	"put_out": "見つけた。\n……灯りを、消せ。",
	"king_no": "…………。",
	"where": "……どこだ。\n灯りが、見えない。",
	"nobody": "……ここには、\nだれも いない。",
	"hid": "……黒い王が、\nかくして くれてたんだ。\nだから、生きてたんだ。",
	"nothing": "……わたし、あの夜\nなんにも できなかったって、\nずっと 思ってた。",
	"envy": "ずっと、\nうらやましかったのに。",
	"mine": "……あったんだね。\nわたしにも。",
	"see": "自分の 胸は、\n自分じゃ 見えないもんね。\n見つけて くれて、ありがとう。",
	"vow_ask": "『人は、ほろびた ほうが いい。\nそう 思わないか。』",
	"vow": "しずかに、首を ふった。\n胸の 灯りは、\nもう ゆれなかった。",
	"go": "いって らっしゃい。\nあしたも いっしょに\nあそぼうね。",
}

static func has(id: String) -> bool:
	return id in all_ids()

static func all_ids() -> Array:
	return ["mina_ask:1", "mina_ask:2", "mina_ask:3", "sena_ask:1", "sena_ask:2", "sena_ask:3", "mina_song", "mina_light", "mina_last", "mina_seek", "mina_gate", "mina_vow"]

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
		"mina_song": return _song() + _lullaby()
		"mina_light": return _wake() + _old_winter() + _dan()
		"mina_last": return _last() + _behind()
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
		["face", "mina", "hero"], ["say", "mina", t["song_e"]], ["face", "mina", S], ["emote", "mina", "dots", 1.6], ["say", "mina", t["song_f"]], ["face", "mina", "hero"], ["say", "mina", t["song_g"]], ["say", "mina", t["song_h"]],
		["emote", "hero", "light", 1.2], ["pose", "hero", "reach"], ["light", "hero", 34], ["sfx", "seal", -8.0], ["wait", 0.6], ["light", "hero", 60], ["sfx", "seal", -4.0], ["wait", 0.7], ["fade", 0.0, 0.8], ["pose", "hero", ""], ["hide", "mina"],
	]

## 子守歌の夜（平らな2D。灯りをもらう前の、自分の記憶）。ミナは もうねている。母が続きを歌う。意味は、母も知らない。
static func _lullaby() -> Array:
	var t := LINES
	return [
		["stage", {"set": "village", "angle": 0.0, "tone": StoryRecall.TONE, "flat": {"grade": "night"}, "bgm": "lullaby", "air": "night", "cam": Vector2(14.4, 8.6), "actors": {
			"lantern": ["lantern", Vector2(14.5, 8.0)], "lina": ["lina", Vector2(14.4, 10.0), S], "hero": ["kid", Vector2(13, 10.6), E, "kneel"], "kid1": ["child", Vector2(15.9, 10.7), S, "down"]}}],
		["emote&", "kid1", "zzz", 2.4], ["wait", 0.6], ["say", "", t["lull_a"]], ["emote&", "lina", "note", 2.4], ["say", "lina", StoryScenes.SONG[1]], ["wait", 0.3], ["emote&", "lina", "note", 2.4], ["say", "lina", StoryScenes.SONG[2]], ["emote", "hero", "?", 1.2],
		["face", "lina", "hero"], ["say", "lina", t["lull_awake"]], ["wait", 0.3], ["f_glow", "lina", 0.6], ["say", "lina", t["lull_odd"]], ["say", "lina", t["lull_why"]], ["f_glow", "lina", 0.0],
		["emote&", "hero", "zzz", 2.0], ["wait", 0.6], ["pose", "hero", "down"], ["wait", 0.5], ["say", "", t["lull_end"]], ["fade", 0.0, 0.9],
	]

# ---------------------------------------------------------------- 灯りの奥へ → いちばん古い冬 → 母の子どものころ

static func _by_the_fire() -> Array:
	return [["alone"], ["air", "night"], ["place", "hero", "fire_a"], ["place", "mina", "fire_b"], ["face", "hero", "fire"], ["face", "mina", "fire"], ["cam", "fire", 0.01], ["zoom", 2.0, 0.01]]

## 歌のとおりに、灯りの奥を見る（灯りの中の記憶を見る力は、はじめから持っている）。
static func _wake() -> Array:
	var t := LINES
	return _by_the_fire() + [
		["bgm", "lullaby"], ["light", "hero", 40], ["fade", 1.0, 0.9], ["wait", 0.5], ["pose", "hero", "reach"], ["say", "", t["wake"]], ["say", "", t["wake_go"]], ["light", "hero", 70], ["sfx", "seal"], ["wait", 0.5], ["emote&", "mina", "!"], ["face", "mina", "hero"], ["say", "mina", t["glow"]],
		["light", "hero", 110], ["flow", "fire", "hero", GOLD, 60], ["say", "", t["read"]], ["say", "", t["read_far"]], ["grains", "hero", GOLD, 80, 40.0, 50.0, 2.2], ["flash", 0.3], ["fade", 0.0, 0.7], ["pose", "hero", ""], ["hide", "mina"],
	]

## リナが生まれるより、ずっと昔の村。食べ物をうばいに来た人たち。どなっていた男が、たおれた子に自分の外とうをかける。
static func _old_winter() -> Array:
	var t := LINES
	return [
		["stage", {"set": "village_old", "air": "snow_night", "tone": 0.45, "cam": Vector2(14.5, 8.8), "angle": 0.16, "bgm": "mist", "actors": {
			"lantern": ["lantern", Vector2(14.5, 7.6)], "keeper": ["ancient", Vector2(14.5, 8.8), S], "v1": ["ancient_red", Vector2(12.6, 9.4), S], "v2": ["ancient_blue", Vector2(16.4, 9.2), S],
			"r1": ["raider", Vector2(13.6, 14.0), N], "r2": ["raider2", Vector2(15.6, 14.2), N], "tot": ["old_kid", Vector2(14.6, 14.6), N]}}],
		["title&", "灯りの いちばん 奥――遠い 昔の 冬", 3.0], ["wait", 1.4], ["walk&", "r1", Vector2(13.4, 11.6), 30.0], ["walk&", "r2", Vector2(15.8, 11.8), 30.0], ["walk&", "tot", Vector2(14.6, 13.2), 18.0], ["wait", 0.9], ["emote&", "v1", "!"], ["emote&", "v2", "!"], ["cam&", Vector2(14.5, 10.4), 1.4], ["sync"], ["wait", 0.3],
		["pose", "r1", "raise"], ["pose", "r2", "raise"], ["emote&", "r1", "anger", 1.6], ["say", "r1", t["old_rob"]], ["pose", "v1", "raise"], ["pose", "v2", "raise"], ["emote&", "v1", "anger", 1.6], ["say", "v1", t["old_no"]], ["shiver&", "r1", 1.4], ["shiver&", "r2", 1.4], ["wait", 0.5],
		# 列のうしろで、子どもが たおれる。だれも、うごけない
		["bgm", ""], ["sfx", "land", -4.0], ["pose", "tot", "down"], ["emote&", "keeper", "!"], ["face", "r1", "tot"], ["face", "r2", "tot"], ["pose", "r1", ""], ["pose", "r2", ""], ["wait", 1.0], ["pose", "v2", ""], ["pose", "v1", ""], ["emote", "v1", "dots", 1.6],
		# どなっていた男が、だまって歩いていって、外とうをかける
		["bgm", "lullaby"], ["zoom&", 2.0, 0.9], ["cam&", Vector2(14.4, 12.2), 1.4], ["walk", "v1", Vector2(14.2, 12.3), 36.0], ["face", "v1", "tot"], ["pose", "v1", "kneel"], ["wait", 0.5], ["pose", "v1", "reach"], ["wait", 0.3], ["morph", "tot", "bundle3"], ["sfx", "rest", -8.0], ["wait", 0.5], ["pose", "v1", "kneel"], ["ember", "v1", 1.0], ["wait", 1.0], ["say", "", t["old_glow"]],
		["face", "r1", "v1"], ["say", "r1", t["old_why"]], ["wait", 0.5], ["say", "v1", t["old_kid"]], ["emote", "r1", "tear", 1.6], ["ember", "r1", 0.8], ["pose", "r1", "kneel"], ["wait", 0.5], ["pose", "v1", ""], ["face", "v1", "r2"], ["hop&", "v1"], ["say", "v1", t["old_pot"]], ["ember", "r2", 0.8], ["ember", "keeper", 0.8], ["ember", "v2", 0.8],
		["zoom&", 1.0, 1.0], ["cam&", Vector2(14.5, 10.6), 1.0], ["walk&", "v2", Vector2(15.6, 12.6), 40.0], ["wait", 1.4],
		["stage", {"set": "hamlet", "air": "dawn", "tone": 0.45, "cam": Vector2(8.5, 8.0), "angle": 0.1, "bgm": "lullaby", "actors": {"f": ["fire", Vector2(8.5, 8.2)], "r1": ["raider", Vector2(6.6, 8.5), E], "r2": ["raider2", Vector2(10.4, 8.5), W], "tot": ["old_kid", Vector2(8.7, 9.6), N], "w1": ["firewood", Vector2(6.8, 6.6)], "w2": ["firewood", Vector2(13.4, 6.6)]}}],
		["light", "f", 100], ["ember", "tot", 0.8, true], ["emote&", "tot", "note"], ["hop&", "tot", 2], ["turn&", 0.3, 6.0], ["say", "", t["old_town"]],
		["stage", {"set": "hamlet", "air": "night", "tone": 0.45, "cam": Vector2(8.5, 8.0), "angle": 0.1, "bgm": "lullaby", "actors": {"f": ["fire", Vector2(8.3, 7.8)], "sena": ["hunter", Vector2(10.4, 9.4), W, "kneel"], "mayor": ["elder", Vector2(6.3, 8.8), E], "granny": ["granny", Vector2(10.2, 7.9), W], "bundle": ["bundle", Vector2(7.8, 9.4), S], "bundle2": ["bundle2", Vector2(9.0, 9.4), S]}}],
		["light", "f", 100], ["pose", "granny", "reach"], ["ember", "sena", 0.8], ["ember", "mayor", 0.8], ["ember", "granny", 0.8], ["emote&", "sena", "tear", 1.8], ["turn&", 0.3, 6.0], ["say", "", t["old_now"]], ["wait", 0.5],
	]

## 母の子どものころ（灯りをもらう前の日なので、はじめは平らな絵）。おもてから見れば「ぬすんだ子」。うらへまわると、その子は 自分では食べていない。
## 絵に見えていた人は、立体になっても同じ場所にいる（2026-12-27 のユーザーの指摘）。ダンは絵の中でパン屋のうらへ走りこみ、立体になると その場で見つかる。
## 新しく見えるのは、うらにかくれていた まいごの子だけ。うらへまわってからは、人の胸の小さな灯りが、かすかに見える。
const BREAD_BACK := Vector2(19.3, 1.9)  ## パン屋のうら（ダンが かくれる所）
static func _dan() -> Array:
	var t := LINES
	return [
		["stage", {"set": "village", "air": "dusk", "angle": 0.0, "cam": Vector2(15, 8.4), "bgm": "lullaby", "actors": {
			"lantern": ["lantern", Vector2(14.5, 8.0)], "lina_kid": ["lina_kid", Vector2(13, 9.6), S], "boy": ["dan_kid", Vector2(16.8, 9.4), N], "baker": ["baker", Vector2(19.6, 6.7), S],
			"tot": ["tot", BREAD_BACK + Vector2(1.1, 0), W, "kneel"]},
			"flat": {"grade": "dusk", "solid": ["tot"]}}],
		# だれが だれか：名前をよばれて、母だと分かる。見えるはずのない日
		["title&", "だれかの、子どもの ころ", 2.6], ["wait", 1.2], ["emote&", "lina_kid", "note", 1.6], ["say", "baker", t["dan_name_call"]], ["face", "lina_kid", "baker"], ["hop&", "lina_kid"], ["cam", Vector2(13.4, 9.2), 0.8], ["say", "", t["dan_her"]], ["say", "", t["dan_doubt"]],
		["cam", Vector2(16.4, 8.6), 0.9], ["emote&", "boy", "dots", 6.0], ["say", "", t["dan_him"]], ["say", "", t["dan_alone"]], ["bgm", "mist"],
		# パンをとって、パン屋の家のうらへ走りこむ
		["watch", "boy", ["lina_kid"]], ["face", "baker", E], ["cam&", Vector2(17.4, 6.6), 0.9], ["walk", "boy", Vector2(18.4, 7.0), 70.0], ["face", "boy", E], ["pose", "boy", "raise"], ["sfx", "land", -10.0], ["wait", 0.4], ["pose", "boy", ""], ["face", "baker", "boy"], ["emote&", "baker", "!"], ["say", "baker", t["dan_thief"]],
		["walk&", "baker", Vector2(17.9, 7.0), 60.0], ["cam&", Vector2(17.4, 5.4), 1.2], ["walk", "boy", Vector2(16.8, 7.0), 120.0], ["walk", "boy", Vector2(16.8, 1.9), 120.0], ["walk", "boy", BREAD_BACK, 110.0], ["face", "boy", E],
		["face", "baker", W], ["wait", 0.3], ["face", "baker", S], ["emote&", "baker", "anger", 1.6], ["say", "baker", t["dan_where"]], ["watch", ""], ["walk", "lina_kid", Vector2(16.4, 7.4), 60.0], ["face", "lina_kid", N], ["emote", "lina_kid", "?", 1.2],
		["say", "", t["dan_like"]], ["f_turn", BACK, Story.turn_hint()],
		# 走りこんだ その場所で、まいごの子に、ぬすんだパンを食べさせている
		["bgm", "lullaby_sad"], ["zoom&", 2.0, 0.9], ["cam", BREAD_BACK + Vector2(0.4, 0.3), 0.9], ["pose", "boy", "reach"], ["spawn", "bread", "bread", BREAD_BACK + Vector2(0.55, 0.1), S], ["say", "", t["dan_lost"]], ["say", "tot", t["dan_tot"]], ["say", "boy", t["dan_eat"]], ["ember", "boy", 0.8], ["pose", "boy", ""], ["pose", "tot", "reach"], ["wait", 0.4], ["hide", "bread"], ["pose", "tot", ""], ["emote", "tot", "heart", 1.4], ["face", "boy", N], ["emote", "boy", "dots", 1.4],
		["cam&", BREAD_BACK + Vector2(-0.6, 0.3), 0.8], ["walk", "lina_kid", Vector2(16.8, 7.0), 90.0], ["walk", "lina_kid", Vector2(16.8, 1.9), 110.0], ["walk", "lina_kid", Vector2(17.8, 1.9), 50.0], ["face", "lina_kid", "boy"], ["say", "lina_kid", t["dan_lie"]], ["emote&", "boy", "!"], ["face", "boy", "lina_kid"], ["say", "boy", t["dan_who"]], ["say", "boy", t["dan_fear"]], ["emote", "lina_kid", "dots", 1.4],
		["ember", "lina_kid", 0.8], ["face", "lina_kid", S], ["pose", "lina_kid", "raise"], ["say", "lina_kid", t["dan_call"]], ["pose", "lina_kid", ""], ["emote&", "boy", "!"],
		# パン屋が うらへまわる。どなろうとして、やめる
		["zoom&", 1.0, 0.8], ["watch", "baker", ["lina_kid", "boy", "tot"]], ["walk&", "lina_kid", BREAD_BACK + Vector2(-0.6, -0.7), 40.0], ["walk", "baker", Vector2(16.8, 7.0), 90.0], ["walk", "baker", Vector2(16.8, 2.0), 90.0], ["walk", "baker", BREAD_BACK + Vector2(-1.5, 0.1), 80.0], ["face", "baker", "boy"], ["pose", "baker", "raise"], ["wait", 0.6], ["face", "baker", "tot"], ["emote", "baker", "dots", 1.4], ["pose", "baker", ""], ["zoom&", 2.0, 0.8], ["cam&", BREAD_BACK + Vector2(-0.2, 0.3), 0.8], ["say", "baker", t["dan_say"]], ["ember", "baker", 0.8],
		["pose", "tot", ""], ["say", "baker", t["dan_home"]], ["say", "tot", t["dan_none"]], ["emote&", "tot", "tear", 1.8], ["emote", "baker", "dots", 1.4], ["say", "baker", t["dan_come"]], ["pose", "baker", "reach"], ["emote&", "tot", "heart", 1.8], ["wait", 0.6], ["pose", "baker", ""], ["face", "baker", "boy"], ["say", "baker", t["dan_you"]], ["emote", "boy", "tear", 1.8], ["say", "", t["dan_tot_is"]], ["fade", 0.0, 0.7],
		["stage", {"set": "village", "air": "dawn", "tone": 0.35, "cam": Vector2(13.6, 7.6), "angle": -0.14, "bgm": "title", "actors": {"lantern": ["lantern", Vector2(14.5, 8.0)], "boy": ["dan_kid", Vector2(12.6, 9.4), S], "log": ["firewood", Vector2(12.6, 10.2)], "tot": ["tot", Vector2(18.4, 7.6), S], "lina_kid": ["lina_kid", Vector2(10, 6.6), S],
			"w1": ["firewood", Vector2(8.4, 6.4)], "w2": ["firewood", Vector2(18.4, 6.4)], "w3": ["firewood", Vector2(21.2, 6.4)], "baker": ["baker", Vector2(19.6, 7.2), W]}}],
		["title&", "つぎの 朝――", 2.0], ["pose", "boy", "raise"], ["wait", 0.4], ["pose", "boy", ""], ["sfx", "strike", -8.0], ["shake", 0.5], ["wait", 0.5], ["pose", "boy", "raise"], ["wait", 0.4], ["pose", "boy", ""], ["sfx", "strike", -8.0], ["shake", 0.5], ["watch", "boy", ["baker", "tot", "lina_kid"]], ["emote&", "baker", "!"], ["hop&", "tot", 2], ["say", "", t["dan_wood"]],
		["walk", "lina_kid", Vector2(11.4, 8.6), 50.0], ["face", "lina_kid", "boy"], ["face", "boy", "lina_kid"], ["zoom&", 2.0, 0.9], ["cam", Vector2(12.2, 9.0), 0.9], ["say", "lina_kid", t["dan_name"]], ["face", "boy", S], ["emote", "boy", "dots", 1.6], ["face", "boy", "lina_kid"], ["say", "boy", t["dan_dan"]], ["emote&", "lina_kid", "heart", 1.8], ["ember", "boy", 0.8], ["ember", "lina_kid", 0.8], ["wait", 1.6], ["say", "", t["dan_wed"]], ["say", "", t["dan_before"]], ["say", "", t["dan_same"]], ["fade", 0.0, 0.9],
	]

# ---------------------------------------------------------------- 母のさいごの日 → 灯りの奥（新しい力に目覚める）

## 母が灯りをわたした日を、母のがわから見る。わすれられると思いながら、わらっていた。立ち位置は、はじまり（StoryOpening）と同じ。
static func _last() -> Array:
	var t := LINES
	return [
		["stage", {"set": "village", "air": "burn", "tone": 0.35, "cam": Vector2(12.2, 7.4), "angle": -0.16, "zoom": 2.0, "bgm": "lullaby_sad", "actors": {"lantern": ["lantern_off", Vector2(14.5, 8.0)], "lina": ["lina", Vector2(12.9, 7.4), W, "kneel"], "hero": ["kid", Vector2(11.6, 7.4), E], "kid1": ["child", Vector2(10.3, 7.7), E],
			"f1": ["fire", Vector2(8, 9)], "f2": ["fire", Vector2(18, 6.6)], "dan": ["dan", Vector2(14.4, 10.2), S, "down"]}}],
		["title&", "母の、さいごの 日", 3.0], ["light", "lina", 60], ["ember", "lina", 1.0, true], ["shiver", "hero", 1.4], ["wait", 1.2], ["say", "lina", t["last_forget"]], ["face", "lina", E], ["emote", "lina", "tear", 1.8], ["face", "lina", "hero"], ["say", "lina", t["last_smile"]], ["emote", "lina", "heart", 1.6],
		["pose", "lina", "reach"], ["flow", "lina", "hero", GOLD, 70], ["light", "lina", 0], ["light", "hero", 70], ["sfx", "seal"], ["wait", 1.1], ["face", "hero", W], ["wait", 0.2], ["face", "hero", E], ["wait", 0.2], ["face", "hero", W], ["wait", 0.2], ["face", "hero", "lina"], ["emote&", "hero", "tear", 1.8], ["say", "lina", t["last_own"]],
		["ember", "lina", 0.0], ["flow", "lina", "hero", PALE, 14], ["sfx", "emote_up", -12.0], ["wait", 1.0], ["ember", "hero", 1.0], ["say", "", t["last_with"]], ["say", "", t["last_unknown"]], ["wait", 0.3], ["fade", 0.0, 0.8],
	]

## 灯りの中にいる人たち [見た目, 場所]。はじめの灯り守が いちばん奥。
const KEEPERS := [["lina", Vector2(8.5, 8.6)], ["keeper_old", Vector2(7.1, 8.5)], ["keeper_man", Vector2(9.9, 8.5)], ["keeper_maid", Vector2(5.9, 9.1)], ["keeper_man", Vector2(8.5, 9.5)], ["keeper_old", Vector2(11.1, 9.1)], ["ancient", Vector2(7.2, 10.2)], ["ancient", Vector2(9.8, 10.2)]]

## 灯りの奥：まっくらな中で、遊ぶ人が うしろを向く。小さな灯りになった母がいる。母は、会えると思っていなかった。
## そのあと、昔の灯り守たちと、主人公自身の小さな灯り（子どもの姿）が見える。
static func _behind() -> Array:
	var t := LINES
	var actors := {"hero": ["hero", Vector2(8.5, 6.6), N], "own": ["kid", Vector2(8.8, 6.9), S]}
	for i in range(1, KEEPERS.size()):
		actors["k%d" % i] = [KEEPERS[i][0], KEEPERS[i][1], N]
	actors["lina"] = [KEEPERS[0][0], KEEPERS[0][1], S]
	var others := range(1, KEEPERS.size()).map(func(i): return "k%d" % i)
	var out: Array = [["stage", {"set": "void", "air": "void", "cam": Vector2(8.5, 6.6), "angle": 0.0, "bgm": "", "dark": true, "actors": actors}]]
	for id in ["lina", "own"] + others:
		out.append(["hide", id])
	out.append_array([["still", ["lina"], true], ["light", "hero", 44], ["fade", 1.0, 1.0], ["wait", 0.8], ["face", "hero", E], ["wait", 0.3], ["face", "hero", W], ["wait", 0.3], ["face", "hero", N], ["emote", "hero", "dots", 1.4], ["say", "", t["behind_a"]],
		["look", PI, "うしろを ふりかえろう　（%s・%s か 右ドラッグ）" % [KeyBinds.label("cam_left"), KeyBinds.label("cam_right")], {"tol": 0.6, "sec": 14.0, "light": "hero"}],
		# 母は、むこうを向いて立っている。気づいて、ふりむく
		["cam&", Vector2(8.8, 7.6), 1.6], ["appear&", "lina", 1.2], ["ember", "lina", 1.0], ["sfx", "emote_up", -16.0], ["wait", 1.2], ["emote&", "hero", "!"], ["face", "hero", "lina"], ["wait", 0.6], ["zoom&", 2.0, 1.0], ["walk", "hero", Vector2(9.7, 7.9), 26.0], ["face", "hero", "lina"], ["emote", "lina", "?", 1.0], ["face", "lina", "hero"], ["still", ["lina"], false], ["emote&", "lina", "!"], ["bgm", "lullaby"], ["say", "lina", t["meet_a"]], ["wait", 0.5], ["say", "lina", t["meet_b"]],
		["hop", "hero"], ["emote", "lina", "tear", 2.2], ["say", "lina", t["meet_c"]], ["walk", "lina", Vector2(8.6, 7.9), 20.0], ["face", "lina", "hero"], ["pose", "lina", "reach"], ["emote&", "hero", "tear", 2.2], ["wait", 0.6], ["say", "lina", t["meet_d"]], ["emote&", "lina", "heart", 2.0], ["wait", 1.6], ["pose", "lina", ""],
		["zoom&", 1.0, 1.0], ["cam&", Vector2(8.5, 8.9), 1.4], ["still", others, true]])
	for i in others.size():
		out.append_array([["appear&", others[i], 0.8], ["ember", others[i], 1.0], ["sfx", "emote_up", -15.0 + i], ["wait", 0.3]])
	return out + [
		["face", "lina", S], ["emote", "lina", "!"], ["wait", 0.4], ["say", "", t["behind_all"]], ["face", "lina", "hero"], ["say", "lina", t["behind_odd"]],
		# 主人公自身の小さな灯り
		["zoom&", 2.0, 0.9], ["cam&", Vector2(9.0, 7.4), 0.9], ["appear&", "own", 1.0], ["ember", "own", 1.0], ["sfx", "seal", -6.0], ["face", "lina", "own"], ["say", "lina", t["behind_own"]], ["face", "hero", "own"], ["emote&", "hero", "!"], ["face", "own", "hero"], ["hop&", "own"], ["wait", 0.6], ["say", "", t["last_mix"]], ["say", "", t["last_days"]], ["say", "", t["last_why"]], ["emote&", "own", "heart", 1.8], ["wait", 0.8],
		["face", "hero", "lina"], ["face", "lina", "hero"], ["say", "lina", t["behind_go"]], ["emote&", "lina", "heart", 2.0], ["wait", 0.8],
		["zoom&", 1.0, 0.8], ["cam&", Vector2(8.5, 8.4), 0.8], ["ember", "hero", 1.0], ["pose", "hero", "raise"], ["fx", "ring", "hero"], ["sfx", "flash"], ["flash", 0.3], ["light", "hero", 130], ["grains", "hero", GOLD, 80, 60.0, 40.0, 2.4], ["wait", 0.8], ["sfx", "chest"], ["say", "", t["power"]], ["say", "", t["power_what"]], ["pose", "hero", ""], ["fade", 0.0, 0.9],
	]

## 町のたき火のそばに戻る。主人公には、もうミナの胸の灯りが見えている（ミナは気づかない）。四つの絵のうらを、見に行くことにする。
static func _seek() -> Array:
	var t := LINES
	return _by_the_fire() + [
		["bgm", "lullaby"], ["light", "hero", 44], ["face", "mina", "hero"], ["fade", 1.0, 0.9], ["say", "", t["seek_told"]], ["say", "mina", t["seek_met"]], ["hop", "hero"], ["emote&", "mina", "tear", 1.8], ["say", "mina", t["seek_good"]], ["wait", 0.5], ["emote", "mina", "dots", 1.4], ["say", "mina", t["seek_dan"]], ["wait", 0.4], ["say", "mina", t["seek_tot"]], ["say", "mina", t["seek_me"]], ["face", "mina", "fire"], ["wait", 0.6],
		["face", "hero", "mina"], ["ember", "mina", 0.9], ["sfx", "seal", -8.0], ["wait", 0.7], ["emote", "hero", "!"], ["wait", 0.5], ["face", "mina", "hero"], ["say", "mina", t["seek_face"]], ["face", "hero", W], ["wait", 0.2], ["face", "hero", E], ["wait", 0.2], ["face", "hero", W], ["wait", 0.2], ["face", "hero", "mina"], ["emote&", "hero", "heart", 1.6], ["wait", 0.7],
		["say", "mina", t["seek_ask"]], ["emote", "hero", "!"], ["say", "mina", t["seek_front"]], ["emote&", "hero", "light", 1.6], ["light", "hero", 60], ["say", "", t["seek_thing"]], ["sfx", "chest"], ["say", "", t["seek_key"] % KeyBinds.label("light")],
		["zoom&", 1.0, 1.0], ["air", "dawn"], ["bgm", "town"], ["ember", "mina", 0.0], ["hop&", "mina", 2], ["say", "mina", t["seek_go"]], ["emote&", "hero", "light", 1.4], ["fade", 0.0, 0.7], ["hide", "mina"], ["wait", 0.2], ["fade", 1.0, 0.6],
	]

# ---------------------------------------------------------------- 塔の門の前：あの夜の谷 → 決意

## ミナが呼びとめて、わたしの胸にもあるのか、と聞く。主人公がうなずくと、あの夜を見てほしいと言う。
static func _call(pages: Array) -> Array:
	var out: Array = [["emote", WHO, "!"], ["follow", WHO], ["walk", WHO, "hero", 70.0], ["face", "hero", WHO]]
	for i in pages.size():
		if i == 1:
			out.append_array([["emote&", WHO, "dots", 1.4], ["wait", 0.5]])
		if i == 3:
			out.append_array([["ember", WHO, 0.9], ["wait", 0.5], ["emote", "hero", "light", 1.4], ["hop", "hero"], ["emote&", WHO, "!"], ["wait", 0.5]])
		out.append(["say", WHO, pages[i]])
	return out + [["zoom&", 2.0, 0.8], ["cam&", "hero", 0.8], ["pose", "hero", "reach"], ["light", "hero", 44], ["wait", 0.5], ["light", WHO, 34], ["sfx", "seal", -4.0], ["flow", WHO, "hero", GOLD, 50], ["wait", 1.0], ["flash", 0.3], ["bgm", ""], ["fade", 0.0, 0.8], ["title", "――あの夜の、つづき――", 2.6]]

## あの夜の谷（ミナの胸の灯りに のこっていた記憶）。言葉を減らして、動きで見せる：主人公が力つきる → 黒い光 → ミナは逃げずに だきしめる
## → ミナの胸に小さな灯り → 黒い光がしりぞく → 二人とも ねむる → 黒い王の左手。
static func _valley() -> Array:
	var t := LINES
	return [
		["stage", {"set": "mist", "air": "night", "cam": Vector2(5, 5.6), "angle": -0.2, "bgm": "mist", "actors": {"hero": ["kid", Vector2(2.4, 5.5), E], "kid1": ["child", Vector2(1.4, 6.1), E]}}],
		["light", "hero", 46], ["walk&", "kid1", Vector2(5.6, 6.1), 62.0], ["cam&", Vector2(6.6, 5.6), 1.6], ["walk", "hero", Vector2(6.6, 5.6), 62.0], ["sfx", "land", -6.0], ["pose", "hero", "kneel"], ["light", "hero", 30], ["shiver", "hero", 1.2], ["pose", "hero", "down"], ["sfx", "land", -8.0], ["emote", "kid1", "!"], ["face", "kid1", "hero"], ["say", "kid1", t["fall"]],
		["fx", "dark", "hero"], ["sfx", "growl", -8.0], ["light", "hero", 18], ["grains", "hero", DARK, 60, 26.0, 24.0, 2.4], ["wait", 0.7], ["grains", "hero", DARK, 50, 22.0, 20.0, 2.6], ["say", "", t["dark"]],
		# こわい。うしろを見る。それでも、そばへ行く
		["shiver&", "kid1", 2.6], ["sfx", "howl", -8.0], ["face", "kid1", E], ["emote", "kid1", "tear", 1.6], ["wait", 0.6], ["face", "kid1", "hero"], ["wait", 0.4],
		["zoom&", 2.0, 0.9], ["cam&", Vector2(6.3, 5.9), 0.9], ["grains", "hero", DARK, 40, 20.0, 20.0, 2.6], ["walk", "kid1", Vector2(6.0, 6.0), 26.0], ["face", "kid1", "hero"], ["pose", "kid1", "kneel"], ["say", "kid1", t["stay"]], ["pose", "kid1", "reach"], ["wait", 0.4], ["say", "kid1", t["hand"]],
		["bgm", "lullaby"], ["ember", "kid1", 1.0], ["sfx", "seal"], ["light", "kid1", 50], ["wait", 0.9], ["flash", 0.15], ["grains", "hero", DARK, 50, 70.0, 40.0, 1.3], ["light", "hero", 44], ["ember", "hero", 0.7], ["wait", 0.8], ["say", "", t["small"]],
		["emote&", "kid1", "note", 1.8], ["say", "kid1", t["warm"]], ["wait", 0.4], ["pose", "kid1", "kneel"], ["shiver", "kid1", 0.6], ["pose", "kid1", "down"], ["ember", "kid1", 0.7], ["wait", 0.6], ["light", "hero", 26], ["light", "kid1", 26], ["say", "", t["sleep"]],
		["say", "", t["asleep"]],
		# 追ってきた黒い王が、西から来る。塔の目が、消せと言う
		["bgm", "mist"], ["zoom&", 1.0, 1.2], ["cam&", Vector2(5.2, 5.4), 1.2], ["sfx", "stomp", -8.0], ["spawn", "king", "king", Vector2(0.8, 5.3), E], ["walk", "king", Vector2(3.9, 5.6), 30.0], ["sfx", "stomp", -4.0], ["shake", 1.0], ["say", "eye", t["put_out"]], ["pose", "king", "raise"], ["sfx", "enemy_windup", -2.0], ["shiver", "king", 1.2], ["wait", 1.0],
		# 左手が、ふりあげた剣を おさえる
		["bgm", ""], ["zoom&", 1.6, 0.9], ["cam&", Vector2(4.8, 4.9), 0.9], ["pose", "king", "hold"], ["sfx", "block", -4.0], ["shiver", "king", 2.0], ["wait", 1.6], ["say", "king", t["king_no"]],
		# 外とうで、二人の灯りをかくす
		["bgm", "lullaby_sad"], ["pose", "king", ""], ["walk", "king", Vector2(5.0, 5.6), 20.0], ["face", "king", "hero"], ["pose", "king", "kneel"], ["wait", 0.7], ["morph", "hero", "bundle"], ["sfx", "rest", -8.0], ["light", "hero", 0], ["ember", "hero", 0.0], ["wait", 0.5], ["morph", "kid1", "bundle2"], ["sfx", "rest", -8.0], ["light", "kid1", 0], ["ember", "kid1", 0.0], ["wait", 0.9],
		["say", "eye", t["where"]], ["wait", 0.5], ["pose", "king", ""], ["face", "king", W], ["wait", 0.4], ["say", "king", t["nobody"]], ["zoom&", 1.0, 1.6], ["walk", "king", Vector2(1.6, 5.3), 26.0], ["wait", 0.6], ["fade", 0.0, 1.2],
	]

## 塔の門の前に戻る。人は、ほろびたほうがいいのか。答えが、胸の中にある。
static func _vow() -> Array:
	var t := LINES
	return [
		["air", "dusk"], ["walk", WHO, "hero", 240.0], ["cam", "hero", 0.01], ["zoom", 2.0, 0.01], ["face", "hero", WHO], ["face", WHO, "hero"], ["bgm", "lullaby"], ["fade", 1.0, 0.9], ["light", "hero", 34], ["light", WHO, 34], ["ember", WHO, 1.0, true], ["emote&", "hero", "tear", 1.8], ["wait", 0.8],
		["say", WHO, t["hid"]], ["emote&", "hero", "dots", 1.6], ["wait", 0.8], ["face", WHO, S], ["say", WHO, t["nothing"]], ["emote", WHO, "tear", 1.6], ["face", WHO, "hero"], ["say", WHO, t["envy"]], ["wait", 0.4], ["say", WHO, t["mine"]], ["emote&", "hero", "heart", 1.6], ["say", WHO, t["see"]], ["wait", 0.4],
		["bgm", ""], ["face", "hero", "gate"], ["zoom&", 1.0, 0.9], ["wait", 0.6], ["say", "", t["vow_ask"]], ["emote", "hero", "dots", 1.4], ["face", "hero", W], ["wait", 0.25], ["face", "hero", E], ["wait", 0.25], ["face", "hero", W], ["wait", 0.25], ["face", "hero", "gate"],
		["bgm", "title"], ["pose", "hero", "raise"], ["fx", "ring", "hero"], ["sfx", "flash", -4.0], ["flash", 0.25], ["light", "hero", 120], ["grains", "hero", GOLD, 60, 40.0, 40.0, 2.2], ["say", "", t["vow"]], ["pose", "hero", ""], ["light", "hero", 60],
		["face", "hero", WHO], ["hop&", WHO, 2], ["say", WHO, t["go"]], ["emote", "hero", "heart", 1.6],
	]
