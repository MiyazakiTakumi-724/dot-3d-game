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
	{"id": "hana_yarn", "who": "hana", "title": "ハナの毛糸玉", "when": "", "place": "東の丘陵",
		"goal": {"type": "find", "area": "hills", "name": "毛糸玉"},
		"offer": ["あのね、おとうさんと丘に行ったとき、\n毛糸玉を落としちゃったの。", "崖のかげにころがっていったから、\nまわりこんで見ないと見えないよ。"],
		"wait": ["毛糸玉、東の丘だよ。\nぐるっと向きを変えてさがしてね！"],
		"done": ["わあ、これ！ ハナの！\nありがとう！", "おとうさんのお薬、\nあげていいって！"],
		"reward": [["potion", 3], ["money", 40]]},
	{"id": "granny_herb", "who": "granny", "title": "おばあさんの薬草", "when": "",
		"goal": {"type": "item", "item": "herb", "n": 5},
		"offer": ["薬を煎じようと思ったら、\n薬草が切れていてねえ。", "外で五つ、つんできて\nおくれでないかい。"],
		"wait": ["薬草は、草原の魔物が\nよく体につけてるよ。"],
		"done": ["おお、いい香りだ。\nさっそく煎じるとしよう。", "できたてをもってお行き。"],
		"reward": [["potion_m", 2], ["money", 50]]},
	{"id": "sena_ledge", "who": "sena", "title": "崖の狩り", "when": "",
		"goal": {"type": "feat", "feat": "ledge_kill", "n": 3},
		"offer": ["腕を見てやる。\n狩人のやり方でだ。", "魔物を崖から突き落として、\n三体しとめてこい。", "剣でも鉄球でもいい。\n大事なのは、立つ向きだ。"],
		"wait": ["崖を背にした魔物を、\n内側から斬る。それだけだ。"],
		"done": ["……やるな。\n高さを使えば、力はいらない。", "昔の相棒の兵法書だ。\nもう読む者もいない。持っていけ。"],
		"reward": [["skill_book", 1]]},
	{"id": "mayor_slime", "who": "mayor", "title": "町のまわりのスライム", "when": "",
		"goal": {"type": "kill", "kind": EnemyKind.Kind.WEAK, "n": 8},
		"offer": ["町の柵のそばまで、\nスライムが来とるんじゃ。", "八体ほど減らして\nくれんかのう。"],
		"wait": ["スライムは丘陵や草原におる。\n分かれた小さいのは数えんでいいぞ。"],
		"done": ["おお、柵のまわりが静かになった。\nこれは町からのお礼じゃ。"],
		"reward": [["money", 120], ["bomb", 2]]},
	{"id": "miro_ore", "who": "miro", "title": "ミロのはじめての剣", "when": "", "place": "西の山岳",
		"goal": {"type": "item", "item": "iron_ore", "n": 6},
		"offer": ["オレ、自分の剣を\n打ってみたいんだ！", "でも親方が、鉄は自分で\n集めろって言うんだよな……。", "山の鉄鉱石を六つ、\nたのめないか？"],
		"wait": ["鉄鉱石は西の山岳だよ。\n六つ、よろしくな！"],
		"done": ["うおお、ぴかぴかの鉱石！\nこれで打てる！", "これ、とっておきのやつ。\nおまえに使ってほしいんだ。"],
		"reward": [["arrow_iron", 20], ["money", 100]]},
	{"id": "sena_shrine", "who": "sena", "title": "山の祠", "when": "", "place": "山岳・山小屋",
		"goal": {"type": "done", "feat": "shrine_mt", "n": 1},
		"offer": ["山小屋のそばに、\n古い祠がある。", "昔からのためしの場だ。\n魔物が近づかぬよう、\n中を調べてきてくれ。", "高さと、見る向き。\nお前なら、抜けられるはずだ。"],
		"wait": ["祠は山岳の山小屋だ。\n行きづまったら、向きを変えて見ろ。"],
		"done": ["抜けたのか。\n……やはり、腕がいいな。", "礼だ。持っていけ。"],
		"reward": [["skill_book", 1], ["ether", 2]]},
	{"id": "granny_letter", "who": "granny", "title": "マルタへの手紙", "when": "boss1", "place": "草原・霧見の宿場",
		"goal": {"type": "talk", "who": "marta", "pages": ["おや、わたしに手紙かい？\n……まあ、あの人からだ。", "若いころ、ふたりで\nこの宿場を切り盛りしてたのさ。", "「わたしは元気だよ」って、\n伝えておくれ。"]},
		"offer": ["草原のむこうの宿場に、\n古い友だちがいてね。", "マルタにこの手紙を\n届けてくれないかい。"],
		"wait": ["マルタは霧見の宿場だよ。\n風車の跡の東さ。"],
		"done": ["そうかい、そうかい。\n元気でやっていたかい。", "……ありがとうねえ。\nこれはとっておきだよ。"],
		"reward": [["elixir", 1], ["money", 80]]},
	{"id": "hana_bat", "who": "hana", "title": "夜のコウモリ", "when": "boss1",
		"goal": {"type": "kill", "kind": EnemyKind.Kind.FLYER, "n": 5},
		"offer": ["夜になるとね、コウモリが\n窓をたたくの……。", "おねがい、五ひき\nやっつけて！"],
		"wait": ["コウモリはね、山と溶岩のほうから\n来るんだって。弓がいいよ。"],
		"done": ["きのうはぐっすりねむれたよ！\nありがとう！"],
		"reward": [["arrow_fire", 20], ["money", 80]]},
	{"id": "miro_high", "who": "miro", "title": "鉄球の研究", "when": "boss1",
		"goal": {"type": "feat", "feat": "high_kill", "n": 6},
		"offer": ["鉄球ってさ、高い所から落とすほど\n強いだろ？", "二段より上から落として、六体。\nたおしたら感じを教えてくれよ！"],
		"wait": ["二段より上からだぞ。\n崖の上で待ちぶせるのがいいかもな。"],
		"done": ["ふむふむ……重さより高さ、か。\nいい鉄球が打てそうだ！", "研究のお礼に、これやるよ。"],
		"reward": [["refined_shard", 3], ["money", 100]]},
	{"id": "mayor_gazer", "who": "mayor", "title": "動く石像", "when": "boss1", "place": "山岳",
		"goal": {"type": "kill", "kind": EnemyKind.Kind.GAZER, "n": 3},
		"offer": ["山に、動く石像が出るそうじゃ。\n旅人がこわがってのう。", "目が見えとる間は石。\n見えん所で動きだすとか……。", "三体、くだいてくれんか。"],
		"wait": ["石像の顔が見える間は、\n何をしても効かんらしいぞ。"],
		"done": ["ほう、うしろから見てたたくのか。\nわしの若いころと同じじゃ。うそじゃが。"],
		"reward": [["money", 200], ["guard", 2]]},
	{"id": "trav_mt_rock", "who": "trav_mt", "title": "落ちてくる岩", "when": "", "place": "山岳",
		"goal": {"type": "kill", "kind": EnemyKind.Kind.LOBBER, "n": 4},
		"offer": ["上から岩を投げてくるやつらが\nいて、先へ進めないんだ。", "四体ほど片づけて\nくれたら助かる。"],
		"wait": ["投石兵は高い所にいる。\nまわりこんで登ればこっちのもんさ。"],
		"done": ["おお、道が静かになった！\nこれで越えられそうだ。"],
		"reward": [["feather", 2], ["iron_ore", 4]]},
	{"id": "trav_gr_flute", "who": "trav_gr", "title": "旅の笛", "when": "", "place": "草原",
		"goal": {"type": "find", "area": "gr_3", "name": "旅の笛"},
		"offer": ["蛇におどろいて逃げたとき、\n大事な笛を落としちまった。", "この先の、木や段のかげの\nどこかだと思うんだが……。"],
		"wait": ["笛はこの先の、木や段のかげだ。\n見る向きを変えてさがしてくれ。"],
		"done": ["これだ、これだ！\n……♪ うん、ちゃんと 鳴る。"],
		"reward": [["scale", 4], ["potion_m", 2]]},
	{"id": "trav_cs_ghost", "who": "trav_cs", "title": "眠れない夜", "when": "", "place": "廃城",
		"goal": {"type": "kill", "kind": EnemyKind.Kind.GHOST, "n": 4},
		"offer": ["ここで寝てると、\n亡霊がのぞきに来るんだ。", "四体、しずめてくれないか。\n魔法が効くらしい。"],
		"wait": ["亡霊はすけてる間は切れない。\n見えるまで待つんだ。"],
		"done": ["ゆうべは夢も見なかったよ。\nありがとう。"],
		"reward": [["ether", 3], ["silver", 3]]},
	{"id": "trav_lv_snow", "who": "trav_lv", "title": "つめたいもの", "when": "",
		"goal": {"type": "item", "item": "snow", "n": 4},
		"offer": ["もうだめだ、あつい……。\nなにかつめたいものを……。", "山の雪の結晶が四つあれば、\n生き返るんだがなあ。"],
		"wait": ["雪の結晶は、山岳だよ……。\nあつい……。"],
		"done": ["ひゃあ、つめたい！\n生き返った！"],
		"reward": [["fire_stone", 4], ["money", 120]]},
	{"id": "toma_wood", "who": "toma", "title": "宿の雨もり", "when": "",
		"goal": {"type": "item", "item": "wood", "n": 8},
		"offer": ["霧のせいか、宿の屋根が\n傷んで雨もりしちまってね。", "丈夫な枝を八本、\n集めてきてくれないか。"],
		"wait": ["丈夫な枝なら、\n草原でよく拾えるよ。"],
		"done": ["こいつはいい木だ。\n助かるよ、これで直せる。"],
		"reward": [["money", 160], ["potion_m", 2]]},
	{"id": "luca_song", "who": "luca", "title": "歌のつづき", "when": "", "place": "廃城",
		"goal": {"type": "find", "area": "cs_3", "name": "古い楽譜"},
		"offer": ["あの歌には、つづきがあるんだ。\n楽譜は北の廃城にあるらしい。", "見つけてくれたら、\nいちばんに歌ってあげる。"],
		"wait": ["楽譜は廃城の中だよ。\n壁や段のかげをのぞいてみて。"],
		"done": ["これだ……！ 聞いて。", "♪ 向きを 変えれば 影も 晴れ\n　隠れし 道を 見いだせり", "♪ 忘れし 名さえ 呼び戻る\n　あしたの 空へ 歌よ 響け", "……なんだか、いい歌だね。"],
		"reward": [["skill_book", 1]]},
	{"id": "marta_locket", "who": "marta", "title": "思い出のロケット", "when": "boss1", "place": "溶岩",
		"goal": {"type": "find", "area": "lv_3", "name": "銀のロケット"},
		"offer": ["親戚の子が、忘れの病の\nときに落とした銀のロケットが\n溶岩の地にあるはずなんだ。", "家族の絵が入ってるから、\n見つけてやってくれないかい。"],
		"wait": ["溶岩の地の、岩や段のかげだと\n思うんだけど……。むりはしないでね。"],
		"done": ["……まちがいない。あの絵だ。", "ありがとう。\nこれで忘れずにいられるよ。"],
		"reward": [["elixir", 1], ["silver", 4]]},
	{"id": "nico_mimic", "who": "nico", "title": "歩く宝箱", "when": "mist",
		"goal": {"type": "kill", "kind": EnemyKind.Kind.MIMIC, "n": 2},
		"offer": ["宝箱をあけたら、噛まれてね。\nおかげで商売道具が半分さ。", "擬態箱を二つ、\nたたきこわしてくれないか。"],
		"wait": ["擬態箱は廃城か溶岩だ。\nぽつんとある宝箱はあやしいぞ。"],
		"done": ["すっきりした！\nこいつはもうけの一部だ。"],
		"reward": [["power_crystal", 2], ["money", 200]]},
	{"id": "pipi_moss", "who": "pipi", "title": "霧のおみやげ", "when": "mist", "place": "霧の谷",
		"goal": {"type": "item", "item": "mist_moss", "n": 4},
		"offer": ["霧の谷に行くの？\nいいなあ！", "あのね、光るこけがあるんだって。\n四つ、おみやげにほしいな！"],
		"wait": ["光るこけ、四つだよ！\n霧の谷のだよ！"],
		"done": ["わあ、ほんとに光ってる！\nかあちゃんに見せてくる！"],
		"reward": [["swift", 3], ["money", 150]]},
	{"id": "gord_patrol", "who": "gord", "title": "霧の谷の巡回", "when": "mist", "place": "霧の谷",
		"goal": {"type": "kill", "kind": EnemyKind.Kind.DARK_KNIGHT, "n": 3},
		"offer": ["霧の谷に、黒いよろいの\n騎士がうろついていてな。", "行商人が近づけないそうだ。\n三人ほど、片づけてくれないか。"],
		"wait": ["黒騎士は正面がかたい。\n鉄球か魔法で崩せ。"],
		"done": ["そうか、片づけてくれたか。\nこれで谷も少しは静かになる。", "おれが使ってた物だ。\nおまえなら使いこなせる。"],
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
			return "%sを%d個持っていく%s" % [ItemCatalog.name_of(g["item"]), g["n"], where]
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
			giver_name(r["who"]), "に話してお礼をもらおう" if ok else "の頼み"], false])
	if active(run).is_empty():
		out.append(["今、引き受けている頼みごとはない。\n頭の上に「！」のある人に話してみよう。", false])
	for r in LIST:
		if state(run, r["id"]) == "done":
			out.append(["済　%s（%s）" % [r["title"], giver_name(r["who"])], true])
	return out
