class_name Requests
extends RefCounted
## 町の人の頼みごと（2026-12-24 ボリュームを増やす）【提案】。docs/superpowers/specs/2026-12-24-volume-push.md 1章。
## 話を聞いたあとにもう一度話すと頼まれ、引き受けるか選ぶ。できたら同じ人に話すとお礼をもらう。1人につき同時に1つ、上から順に。
##
## goal の種類：
## - kill：引き受けてから kind を n 体倒す（RunState.kills の増えた分）。
## - feat：引き受けてから feat を n 回（崖落とし・高所の一撃など。RunState.feats の増えた分）。
## - item：品物を n 個持っていく（お礼のときに渡す）。
## - find：area に落ちている落とし物を拾う（段のかげに置く。カメラを回すと見える。FieldRequests.find_cell）。
## - talk：who（別の人）と話す。そのときの言葉が pages。
## - done：はじめから数えて feat が n になればよい（祠を抜けるなど、1回きりのこと）。
##
## 進み具合は RunState.flags に入れる（セーブにそのまま入る）：
## "req:<id>" = "on"・"done"、"req_base:<id>" 引き受けたときの数、"req_got:<id>" 拾った・話した、"req_told:<id>" できたと知らせた。

const LIST := [
	{"id": "hana_yarn", "who": "hana", "title": "ハナの 毛糸玉", "when": "", "place": "東の丘陵",
		"goal": {"type": "find", "area": "hills", "name": "毛糸玉"},
		"offer": ["あのね、おとうさんと 丘に 行ったとき、\n毛糸玉を 落としちゃったの。", "崖の かげに ころがっていったから、\nまわりこんで 見ないと 見えないよ。"],
		"wait": ["毛糸玉、東の 丘だよ。\nぐるっと 向きを 変えて さがしてね！"],
		"done": ["わあ、これ！ ハナの！\nありがとう！", "おとうさんの お薬、\nあげていいって！"],
		"reward": [["potion", 3], ["money", 40]]},
	{"id": "granny_herb", "who": "granny", "title": "おばあさんの 薬草", "when": "",
		"goal": {"type": "item", "item": "herb", "n": 5},
		"offer": ["薬を 煎じようと 思ったら、\n薬草が 切れて いてねえ。", "外で 五つ、つんできて\nおくれでないかい。"],
		"wait": ["薬草は、草原の 魔物が\nよく 体に つけてるよ。"],
		"done": ["おお、いい 香りだ。\nさっそく 煎じるとしよう。", "できたてを もって お行き。"],
		"reward": [["potion_m", 2], ["money", 50]]},
	{"id": "sena_ledge", "who": "sena", "title": "崖の狩り", "when": "",
		"goal": {"type": "feat", "feat": "ledge_kill", "n": 3},
		"offer": ["腕を 見てやる。\n狩人の やり方で だ。", "魔物を 崖から 突き落として、\n三体 しとめてこい。", "剣でも 鉄球でも いい。\n大事なのは、立つ 向きだ。"],
		"wait": ["崖を 背にした 魔物を、\n内側から 斬る。それだけだ。"],
		"done": ["……やるな。\n高さを 使えば、力は いらない。", "昔の 相棒の 兵法書だ。\nもう 読む者も いない。持っていけ。"],
		"reward": [["skill_book", 1]]},
	{"id": "mayor_slime", "who": "mayor", "title": "町のまわりの スライム", "when": "",
		"goal": {"type": "kill", "kind": EnemyKind.Kind.WEAK, "n": 8},
		"offer": ["町の 柵の そばまで、\nスライムが 来とるんじゃ。", "八体ほど 減らして\nくれんかのう。"],
		"wait": ["スライムは 丘陵や 草原に おる。\n分かれた 小さいのは 数えんで いいぞ。"],
		"done": ["おお、柵の まわりが 静かに なった。\nこれは 町からの お礼じゃ。"],
		"reward": [["money", 120], ["bomb", 2]]},
	{"id": "miro_ore", "who": "miro", "title": "ミロの はじめての剣", "when": "", "place": "西の山岳",
		"goal": {"type": "item", "item": "iron_ore", "n": 6},
		"offer": ["オレ、自分の 剣を\n打ってみたいんだ！", "でも 親方が、鉄は 自分で\n集めろって 言うんだよな……。", "山の 鉄鉱石を 六つ、\nたのめないか？"],
		"wait": ["鉄鉱石は 西の 山岳だよ。\n六つ、よろしくな！"],
		"done": ["うおお、ぴかぴかの 鉱石！\nこれで 打てる！", "これ、とっておきの やつ。\nおまえに 使ってほしいんだ。"],
		"reward": [["arrow_iron", 20], ["money", 100]]},
	{"id": "sena_shrine", "who": "sena", "title": "山の 祠", "when": "", "place": "山岳・山小屋",
		"goal": {"type": "done", "feat": "shrine_mt", "n": 1},
		"offer": ["山小屋の そばに、\n古い 祠が ある。", "昔からの ためしの 場だ。\n魔物が 近づかぬ よう、\n中を 調べて きてくれ。", "高さと、見る 向き。\nお前なら、抜けられる はずだ。"],
		"wait": ["祠は 山岳の 山小屋だ。\n行きづまったら、向きを 変えて 見ろ。"],
		"done": ["抜けたのか。\n……やはり、腕が いいな。", "礼だ。持っていけ。"],
		"reward": [["skill_book", 1], ["ether", 2]]},
	{"id": "granny_letter", "who": "granny", "title": "マルタへの 手紙", "when": "boss1", "place": "草原・霧見の宿場",
		"goal": {"type": "talk", "who": "marta", "pages": ["おや、わたしに 手紙かい？\n……まあ、あの人からだ。", "若いころ、ふたりで\nこの 宿場を 切り盛り してたのさ。", "「わたしは 元気だよ」って、\n伝えて おくれ。"]},
		"offer": ["草原の むこうの 宿場に、\n古い 友だちが いてね。", "マルタに この 手紙を\n届けて くれないかい。"],
		"wait": ["マルタは 霧見の宿場だよ。\n風車の跡の 東さ。"],
		"done": ["そうかい、そうかい。\n元気で やって いたかい。", "……ありがとうねえ。\nこれは とっておきだよ。"],
		"reward": [["elixir", 1], ["money", 80]]},
	{"id": "hana_bat", "who": "hana", "title": "夜の コウモリ", "when": "boss1",
		"goal": {"type": "kill", "kind": EnemyKind.Kind.FLYER, "n": 5},
		"offer": ["夜に なるとね、コウモリが\n窓を たたくの……。", "おねがい、五ひき\nやっつけて！"],
		"wait": ["コウモリはね、山と 溶岩の ほうから\n来るんだって。弓が いいよ。"],
		"done": ["きのうは ぐっすり ねむれたよ！\nありがとう！"],
		"reward": [["arrow_fire", 20], ["money", 80]]},
	{"id": "miro_high", "who": "miro", "title": "鉄球の 研究", "when": "boss1",
		"goal": {"type": "feat", "feat": "high_kill", "n": 6},
		"offer": ["鉄球ってさ、高い所から 落とすほど\n強いだろ？", "二段より 上から 落として、六体。\nたおしたら 感じを 教えてくれよ！"],
		"wait": ["二段より 上からだぞ。\n崖の 上で 待ちぶせるのが いいかもな。"],
		"done": ["ふむふむ……重さより 高さ、か。\nいい 鉄球が 打てそうだ！", "研究の お礼に、これ やるよ。"],
		"reward": [["refined_shard", 3], ["money", 100]]},
	{"id": "mayor_gazer", "who": "mayor", "title": "動く石像", "when": "boss1", "place": "山岳",
		"goal": {"type": "kill", "kind": EnemyKind.Kind.GAZER, "n": 3},
		"offer": ["山に、動く 石像が 出るそうじゃ。\n旅人が こわがって のう。", "目が 見えとる 間は 石。\n見えん 所で 動きだす とか……。", "三体、くだいて くれんか。"],
		"wait": ["石像の 顔が 見える 間は、\n何を しても 効かんらしいぞ。"],
		"done": ["ほう、うしろから 見て たたくのか。\nわしの 若いころと 同じじゃ。うそじゃが。"],
		"reward": [["money", 200], ["guard", 2]]},
	{"id": "trav_mt_rock", "who": "trav_mt", "title": "落ちてくる 岩", "when": "", "place": "山岳",
		"goal": {"type": "kill", "kind": EnemyKind.Kind.LOBBER, "n": 4},
		"offer": ["上から 岩を 投げてくる やつらが\nいて、先へ 進めないんだ。", "四体ほど 片づけて\nくれたら 助かる。"],
		"wait": ["投石兵は 高い所に いる。\nまわりこんで 登れば こっちの もんさ。"],
		"done": ["おお、道が 静かに なった！\nこれで 越えられそうだ。"],
		"reward": [["feather", 2], ["iron_ore", 4]]},
	{"id": "trav_gr_flute", "who": "trav_gr", "title": "旅の 笛", "when": "", "place": "草原",
		"goal": {"type": "find", "area": "gr_3", "name": "旅の笛"},
		"offer": ["蛇に おどろいて 逃げたとき、\n大事な 笛を 落としちまった。", "この 先の、木や 段の かげの\nどこかだと 思うんだが……。"],
		"wait": ["笛は この先の、木や 段の かげだ。\n見る 向きを 変えて さがしてくれ。"],
		"done": ["これだ、これだ！\n……♪ うん、ちゃんと 鳴る。"],
		"reward": [["scale", 4], ["potion_m", 2]]},
	{"id": "trav_cs_ghost", "who": "trav_cs", "title": "眠れない 夜", "when": "", "place": "廃城",
		"goal": {"type": "kill", "kind": EnemyKind.Kind.GHOST, "n": 4},
		"offer": ["ここで 寝てると、\n亡霊が のぞきに 来るんだ。", "四体、しずめて くれないか。\n魔法が 効くらしい。"],
		"wait": ["亡霊は すけてる 間は 切れない。\n見えるまで 待つんだ。"],
		"done": ["ゆうべは 夢も 見なかったよ。\nありがとう。"],
		"reward": [["ether", 3], ["silver", 3]]},
	{"id": "trav_lv_snow", "who": "trav_lv", "title": "つめたい もの", "when": "",
		"goal": {"type": "item", "item": "snow", "n": 4},
		"offer": ["もう だめだ、あつい……。\nなにか つめたい ものを……。", "山の 雪の結晶が 四つ あれば、\n生き返る んだがなあ。"],
		"wait": ["雪の結晶は、山岳だよ……。\nあつい……。"],
		"done": ["ひゃあ、つめたい！\n生き返った！"],
		"reward": [["fire_stone", 4], ["money", 120]]},
	{"id": "toma_wood", "who": "toma", "title": "宿の 雨もり", "when": "",
		"goal": {"type": "item", "item": "wood", "n": 8},
		"offer": ["霧の せいか、宿の 屋根が\n傷んで 雨もり しちまってね。", "丈夫な枝を 八本、\n集めて きて くれないか。"],
		"wait": ["丈夫な枝なら、\n草原で よく 拾えるよ。"],
		"done": ["こいつは いい 木だ。\n助かるよ、これで 直せる。"],
		"reward": [["money", 160], ["potion_m", 2]]},
	{"id": "luca_song", "who": "luca", "title": "歌の つづき", "when": "", "place": "廃城",
		"goal": {"type": "find", "area": "cs_3", "name": "古い楽譜"},
		"offer": ["あの 歌には、つづきが あるんだ。\n楽譜は 北の 廃城に あるらしい。", "見つけて くれたら、\nいちばんに 歌って あげる。"],
		"wait": ["楽譜は 廃城の 中だよ。\n壁や 段の かげを のぞいてみて。"],
		"done": ["これだ……！ 聞いて。", "♪ 向きを 変えれば 影も 晴れ\n　隠れし 道を 見いだせり", "♪ 忘れし 名さえ 呼び戻る\n　あしたの 空へ 歌よ 響け", "……なんだか、いい 歌だね。"],
		"reward": [["skill_book", 1]]},
	{"id": "marta_locket", "who": "marta", "title": "思い出の ロケット", "when": "boss1", "place": "溶岩",
		"goal": {"type": "find", "area": "lv_3", "name": "銀のロケット"},
		"offer": ["親戚の 子が、忘れの 病の\nときに 落とした 銀のロケットが\n溶岩の 地に あるはずなんだ。", "家族の 絵が 入ってるから、\n見つけて やって くれないかい。"],
		"wait": ["溶岩の地の、岩や 段の かげだと\n思うんだけど……。むりは しないでね。"],
		"done": ["……まちがいない。あの 絵だ。", "ありがとう。\nこれで 忘れずに いられるよ。"],
		"reward": [["elixir", 1], ["silver", 4]]},
	{"id": "nico_mimic", "who": "nico", "title": "歩く 宝箱", "when": "mist",
		"goal": {"type": "kill", "kind": EnemyKind.Kind.MIMIC, "n": 2},
		"offer": ["宝箱を あけたら、噛まれてね。\nおかげで 商売道具が 半分さ。", "擬態箱を 二つ、\nたたきこわして くれないか。"],
		"wait": ["擬態箱は 廃城か 溶岩だ。\nぽつんと ある 宝箱は あやしいぞ。"],
		"done": ["すっきりした！\nこいつは もうけの 一部だ。"],
		"reward": [["power_crystal", 2], ["money", 200]]},
	{"id": "pipi_moss", "who": "pipi", "title": "霧の おみやげ", "when": "mist", "place": "霧の谷",
		"goal": {"type": "item", "item": "mist_moss", "n": 4},
		"offer": ["霧の 谷に 行くの？\nいいなあ！", "あのね、光る こけが あるんだって。\n四つ、おみやげに ほしいな！"],
		"wait": ["光る こけ、四つだよ！\n霧の 谷の だよ！"],
		"done": ["わあ、ほんとに 光ってる！\nかあちゃんに 見せてくる！"],
		"reward": [["swift", 3], ["money", 150]]},
	{"id": "gord_patrol", "who": "gord", "title": "霧の谷の 巡回", "when": "mist", "place": "霧の谷",
		"goal": {"type": "kill", "kind": EnemyKind.Kind.DARK_KNIGHT, "n": 3},
		"offer": ["霧の 谷に、黒い よろいの\n騎士が うろついて いてな。", "行商人が 近づけない そうだ。\n三人ほど、片づけて くれないか。"],
		"wait": ["黒騎士は 正面が かたい。\n鉄球か 魔法で 崩せ。"],
		"done": ["そうか、片づけて くれたか。\nこれで 谷も 少しは 静かになる。", "おれが 使ってた 物だ。\nおまえなら 使いこなせる。"],
		"reward": [["power_crystal", 2], ["guard", 3]]},
]

static func get_request(id: String) -> Dictionary:
	for r in LIST:
		if r["id"] == id:
			return r
	return {}

static func state(run: RunState, id: String) -> String:
	return str(run.flags.get("req:" + id, ""))

static func active(run: RunState) -> Array:
	return LIST.filter(func(r): return state(run, r["id"]) == "on")

static func done_count(run: RunState) -> int:
	return LIST.filter(func(r): return state(run, r["id"]) == "done").size()

## who が頼んでいて、まだお礼をもらっていないもの。なければ空。
static func current(run: RunState, who: String) -> Dictionary:
	for r in LIST:
		if r["who"] == who and state(run, r["id"]) == "on":
			return r
	return {}

## who がこれから頼むもの（頼まれている間は次を頼まない）。なければ空。
static func offer(run: RunState, who: String, story_flags: Dictionary) -> Dictionary:
	if not current(run, who).is_empty():
		return {}
	for r in LIST:
		if r["who"] == who and state(run, r["id"]) == "":
			if r["when"] == "" or story_flags.get(r["when"], false):
				return r
	return {}

static func _counter(run: RunState, goal: Dictionary) -> int:
	match goal["type"]:
		"kill":
			return int(run.kills.get(goal["kind"], 0))
		"feat", "done":
			return run.feat(goal["feat"])
	return 0

static func accept(run: RunState, id: String) -> bool:
	var r := get_request(id)
	if r.is_empty() or state(run, id) != "":
		return false
	run.flags["req:" + id] = "on"
	run.flags["req_base:" + id] = _counter(run, r["goal"]) if r["goal"]["type"] != "done" else 0
	return true

## 目あての数。
static func need(r: Dictionary) -> int:
	return int(r["goal"].get("n", 1))

## 今までの数（need まで）。
static func progress(run: RunState, r: Dictionary) -> int:
	var g: Dictionary = r["goal"]
	var id: String = r["id"]
	var n := 0
	match g["type"]:
		"kill", "feat", "done":
			n = _counter(run, g) - int(run.flags.get("req_base:" + id, 0))
		"item":
			n = run.inventory.count(g["item"])
		"find", "talk":
			n = 1 if run.flags.get("req_got:" + id, false) else 0
	return clampi(n, 0, need(r))

static func ready(run: RunState, r: Dictionary) -> bool:
	return state(run, r["id"]) == "on" and progress(run, r) >= need(r)

## お礼をもらう。まだできていなければ false。
static func complete(run: RunState, id: String) -> bool:
	var r := get_request(id)
	if r.is_empty() or not ready(run, r):
		return false
	if r["goal"]["type"] == "item" and not run.inventory.take(r["goal"]["item"], need(r)):
		return false
	run.flags["req:" + id] = "done"
	for w in r["reward"]:
		run.inventory.add(w[0], w[1])
	run.add_feat("request")
	return true

## area_id に落ちている、引き受けていてまだ拾っていない落とし物の頼みごと。
static func lost_in(run: RunState, area_id: String) -> Array:
	return active(run).filter(func(r): return r["goal"]["type"] == "find" and r["goal"]["area"] == area_id \
		and not run.flags.get("req_got:" + str(r["id"]), false))

static func mark_got(run: RunState, id: String) -> void:
	run.flags["req_got:" + id] = true

## who と話すことが目あての、引き受けている頼みごと（まだ話していないもの）。
static func errand_to(run: RunState, who: String) -> Dictionary:
	for r in active(run):
		if r["goal"]["type"] == "talk" and r["goal"]["who"] == who and not run.flags.get("req_got:" + str(r["id"]), false):
			return r
	return {}

## できたばかりで、まだ知らせていないもの（返したら知らせたことにする）。
static func newly_ready(run: RunState) -> Array:
	var out := []
	for r in active(run):
		var key := "req_told:" + str(r["id"])
		if ready(run, r) and not run.flags.get(key, false):
			run.flags[key] = true
			out.append(r)
	return out

static func reward_text(r: Dictionary) -> String:
	var parts := []
	for w in r["reward"]:
		parts.append("お金 %d" % w[1] if w[0] == ItemCatalog.MONEY else "%s ×%d" % [ItemCatalog.name_of(w[0]), w[1]])
	return "・".join(parts)

## 何をするか（記録のページ）。
static func goal_text(r: Dictionary) -> String:
	var g: Dictionary = r["goal"]
	var where: String = ("（%s）" % r["place"]) if r.has("place") else ""
	match g["type"]:
		"kill":
			return "%sを%d体倒す%s" % [EnemyKind.name_of(g["kind"]), g["n"], where]
		"feat", "done":
			return FEAT_TEXT.get(g["feat"], "") % ([g["n"]] if g["type"] == "feat" else []) + where
		"item":
			return "%sを%d個 持っていく%s" % [ItemCatalog.name_of(g["item"]), g["n"], where]
		"find":
			return "%sを探す%s" % [g["name"], where]
		"talk":
			return "%sに会う%s" % [giver_name(g["who"]), where]
	return ""

const FEAT_TEXT := {"ledge_kill": "崖から落として%d体倒す", "high_kill": "2段以上から落とした鉄球で%d体倒す", "shrine_mt": "山の祠を抜ける"}

static func giver_name(who: String) -> String:
	for area_id in Story.PEOPLE:
		for p in Story.PEOPLE[area_id]:
			if p["id"] == who:
				return p["name"]
	return ""

## 記録のページの行 [文字, うすく出すか]。
static func journal_rows(run: RunState) -> Array:
	var out: Array = [["頼みごと　%d / %d" % [done_count(run), LIST.size()], false]]
	for r in active(run):
		var ok := ready(run, r)
		out.append(["%s%s\n　%s　%d/%d\n　%s%s" % ["★ " if ok else "・", r["title"], goal_text(r), progress(run, r), need(r),
			giver_name(r["who"]), "に話して お礼をもらおう" if ok else "の頼み"], false])
	if active(run).is_empty():
		out.append(["今、引き受けている頼みごとはない。\n頭の上に「！」のある人に話してみよう。", false])
	for r in LIST:
		if state(run, r["id"]) == "done":
			out.append(["済　%s（%s）" % [r["title"], giver_name(r["who"])], true])
	return out
