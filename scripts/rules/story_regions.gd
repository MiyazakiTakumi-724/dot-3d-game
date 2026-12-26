class_name StoryRegions
extends RefCounted
## 四つの地方の話（2026-12-26 作り直し。筋はユーザーの決定、言葉と動きは【提案】）。どれも、十年前の一夜に落ちた光から始まる。
## ぬしを倒すと（after）、ぬけていく光の中に「塔の目が見た絵」がうつる。平らな2Dの絵（表）で、塔の目に見えるのは「だれが何をしたか」だけ。
## そのまま、ブライトの考えを聞く（StoryScenes の voice）。裏は まだ見えない（2026-12-26 夜のユーザーの決定。前は、ここで すぐ裏が見えた）。
## 「こころ灯り」に目覚めたあと、ぬしの間の手前の、だれかが 大切にしたものの そばで使うと（memory）、遊ぶ人が絵の向きを変えて、
## うしろの立体の世界（裏）と、今のようすを見る。そのあと、その話の人に会うと、続きが動く（truth）。
## 塔の上の最後の場面（StoryScenes の true_prelude）でも、同じ絵（picture）と裏をもう一度使う。

const N := Vector2(0, -1)
const S := Vector2(0, 1)
const E := Vector2(1, 0)
const W := Vector2(-1, 0)
const GOLD := StoryScenes.GOLD
const DARK := StoryScenes.DARK
const FIRE := StoryScenes.FIRE
const PALE := StoryScenes.PALE

const IDS := ["mt", "gr", "lv", "cs"]
const BOSS := {"mt": Story.GIANT, "gr": Story.SNAKE, "lv": Story.LAVA, "cs": Story.LORD}
const LOOK := {"mt": "giant", "gr": "snake", "lv": "magma", "cs": "roland"}
const PLACE := {"mt": "山", "gr": "草原", "lv": "坑道", "cs": "城"}
## 裏を見たあと、つたえる人
const TELL := {"mt": "山の旅人", "gr": "草原の旅人", "lv": "溶岩の旅人", "cs": "宿場のゴード"}
const BACK := PI * 0.86  ## うらが見える向き
const SIDE := PI * 0.46

const NAMES := {"eye": "塔の目", "crowd": "ふもとの 人たち", "man": "ふもとの 男", "f_kid": "小屋の 子",
	"mom": "母", "son": "むすこ", "old_mom": "年を とった 母", "elder": "村の 長老", "villager": "村の 人",
	"foreman": "坑夫頭", "voices": "門の むこうの 声", "m1": "坑夫", "daughter": "坑夫頭の 孫", "widow": "坑夫の 妻",
	"people": "城の 人たち", "p1": "若い 兵士", "king_kid": "小さな 王", "roland": "騎士 ローラン", "guard": "城の 兵士",
	"trav_mt": "山の旅人", "trav_gr": "草原の旅人", "trav_lv": "溶岩の旅人", "gord": "元兵士のゴード"}

const LINES := {
	# 山岳
	"mt_out": "出て いけ、化け物！",
	"mt_you": "ほら、おまえも 投げろ。",
	"mt_eye": "人は、石を 投げた。\n巨人は、岩を 投げかえした。\n……それだけだ。",
	"mt_heap": "巨人の うしろには、\n小石が ひとつずつ、\nだいじに ならべて あった。",
	"mt_sign": "小石 ころころは、\n『来たよ』の あいず。\nちゃんと おぼえた？",
	"mt_bread": "はい、きょうの パン。\n大きいほう、あげるね。",
	"mt_secret": "ここの こと、ないしょだよ。\n見つかったら、おまえ……\nやられちゃうから。",
	"mt_stones": "小屋の 戸の 前に、\n小石が 山に なっていた。",
	"mt_years": "毎日、ひとつ。\n……十年ぶん。",
	# 草原
	"gr_wait": "かあちゃん！\nおいてかないで！",
	"gr_never": "二度と、\n帰ってくるな！",
	"gr_eye": "母は、子を 突き飛ばし、\n捨てた。\n……それだけだ。",
	"gr_ring": "村は、大きな 蛇に\nとりかこまれて いた。",
	"gr_small": "村の 守り神は、\nちいさな 蛇だった。",
	"gr_pray": "守り神さま、どうか。\nもう だれも、\n死なせないで おくれ。",
	"gr_curse": "塔の 目の 光が 落ちて、\n守り神は、大蛇に なった。",
	"gr_shut": "だれも 死なせない ように、\nだれも 外へ 出さない。",
	"gr_only": "蛇が ねむる 夜明けに、\nすきまが あきます。\n……子ども ひとりなら。",
	"gr_leave": "あの子は、あんたを\nおいて 行くまいよ。",
	"gr_hate": "……ええ。\nだから、きらわれます。",
	"gr_sew": "大きく なっても\n着られる ように、\n大きめに 縫った 着がえ。",
	"gr_with": "いっしょに 行こうよ！",
	"gr_here": "ここだよ！\nわたしは、ここに いる！",
	"gr_run": "……走れ。\nふりむくな。",
	"gr_back": "大蛇は、もとの\nちいさな 蛇に\nもどって いた。",
	"gr_open": "やっと、外へ\n出られる ように なった。",
	"gr_mom": "あの 母親は、\nいまも 村に いた。",
	"gr_road": "十年、毎日 道に 立って、\n子の 帰りを\nまって いた。",
	"gr_who": "あの子は、いま\n草原を 旅している。\n……笛を 持った、あの人だ。",
	# 溶岩
	"lv_voice": "頭！ 開けて くれ！\nまだ 中に いるんだ！",
	"lv_eye": "男は、仲間を 閉じこめた。\n声が やむまで、動かなかった。\n……それだけだ。",
	"lv_hear": "頭！ そこに いるんだろ！",
	"lv_child": "じいちゃん……？\nなんの おと？",
	"lv_sorry": "……すまない。\n開けたら、溶岩が\n村まで 来ちまう。",
	"lv_lie": "七人は、みずから 残った。\n村を 守った 英雄だ。",
	"lv_hands": "門の うちがわに、\n手の あとが いくつも。",
	# 廃城
	"cs_meet": "王さまに 会わせろ！\nなぜ 出て こない！",
	"cs_traitor": "うらぎり者！\nこんな 城、すてて やる！",
	"cs_eye": "騎士は、王を 閉じこめ、\n民に 剣を ふった。\n……それだけだ。",
	"cs_room": "戸の うらには、\n小さな 墓と 王冠。\n王は、もう いなかった。",
	"cs_gone": "陛下。\nみな、出て いきました。",
	"cs_none": "……ひとりも、\n斬って おりません。",
	"cs_dont": "ローラン。\n……みんなには、言わないで。",
	"cs_light": "まどの あかりが あれば、\nみんな、がんばれるから。",
	"cs_window": "見ろ、王さまの 窓だ！\nまだ 起きて おられるぞ！",
	"cs_crown": "小さな 墓に、小さな 王冠。\n窓の 灯りは、まだ ついていた。",
	# だれかが 大切に したもの（memory のはじめ）
	# 裏の話を、まだ知らない人に聞かせる（主人公は話さないので、地の文で。2026-12-26 夜の見直し）
	"told_trav": "見て きた ことを、\n旅人に 話した。",
	"told_gord": "見て きた ことを、\nゴードに 話した。",
	"mt_thing": "つるつるの 小石に、\nちいさな 灯りが\nのこって いた。",
	"gr_thing": "何度も つくろった\n着がえに、ちいさな\n灯りが のこって いた。",
	"lv_thing": "ひざの 形の 石に、\nちいさな 灯りが\nのこって いた。",
	"cs_thing": "窓べの ランプに、\n油の 火では ない\n灯りが のこって いた。",
}

## 場面の id（mt_after・gr_truth など）を作れるか。
static func has(id: String) -> bool:
	return id in all_ids()

static func all_ids() -> Array:
	return ["mt_tale", "mt_after", "mt_memory", "mt_truth", "gr_after", "gr_memory", "gr_truth", "lv_after", "lv_memory", "lv_truth", "lv_show", "lv_hide", "cs_after", "cs_memory", "cs_truth"]

## その地方の、ぬしを倒したあとの場面の id（地方のぬしでなければ ""）。
static func after_id(group: String) -> String:
	for r in IDS:
		if BOSS[r] == group:
			return r + "_after"
	return ""

static func steps(id: String, pages: Array) -> Array:
	match id:
		"mt_tale": return _mt_tale(pages)
		"mt_truth": return _mt_truth(pages)
		"gr_truth": return _gr_truth(pages)
		"lv_truth": return _lv_truth(pages)
		"lv_show": return _lv_show(LV_SHOW)
		"lv_hide": return _lv_hide(LV_HIDE)
		"cs_truth": return _cs_truth(pages)
	if id.ends_with("_memory"):
		return memory(id.get_slice("_", 0))
	return after(id.get_slice("_", 0), pages)

## その場に立つ人（場面の id → 町の人の id）。
static func people(id: String) -> Array:
	if id.ends_with("_memory"):
		return [LightMemory.CLUES[id.get_slice("_", 0)][1]]
	return {"mt_tale": ["trav_mt"], "mt_truth": ["trav_mt"], "gr_truth": ["trav_gr"], "lv_truth": ["trav_lv"], "lv_hide": ["trav_lv"], "cs_truth": ["gord"]}.get(id, [])

# ---------------------------------------------------------------- 形：ぬしから光がぬける → 塔の目の絵（→ ブライトの声）

static func after(r: String, p: Array) -> Array:
	return _fall(r, p) + front(r)

## だれかが 大切に したものの 小さな灯りにふれて、その人の記憶を見る（こころ灯り）：塔の目の絵の うらへまわる → うら → 今。
static func memory(r: String) -> Array:
	var id: String = LightMemory.CLUES[r][1]
	return [
		["walk", "hero", id, 40.0], ["face", "hero", id], ["zoom&", 2.0, 0.9], ["cam&", id, 0.9], ["ember", id, 0.6, true], ["pose", "hero", "reach"], ["light", "hero", 40], ["wait", 0.6], ["ember", id, 1.0], ["sfx", "seal", -4.0], ["light", id, 60], ["flow", id, "hero", GOLD, 50], ["wait", 0.9], ["bgm", "lullaby"], ["wait", 0.5],
		["say", "", LINES[r + "_thing"]], ["pose", "hero", ""], ["sfx", "flash", -6.0], ["fx", "beam", id], ["flash", 0.35],
		picture(r), ["title&", "塔の目が 見た %s" % PLACE[r], 2.0], ["wait", 0.5],
	] + short_front(r) + [["say", "eye", LINES[r + "_eye"]], ["f_turn", BACK]] + back(r) + now(r)

## 倒れたぬしから黒い光がぬけ、その中に、塔の目の見た絵がうつる（その場）。
static func _fall(r: String, p: Array) -> Array:
	var look: String = LOOK[r]
	return [
		["bgm", ""], ["spawn", "lord", look, "boss", S], ["pose", "lord", "kneel"], ["face", "lord", "hero"], ["face", "hero", "boss"], ["cam", "boss", 0.8],
		["shiver", "lord", 1.8], ["grains", "boss", DARK, 60, 30.0, 50.0, 2.4], ["sfx", "seal", -8.0], ["wait", 0.5], ["say", "", p[0]],
		["sfx", "flash", -6.0], ["fx", "beam", "boss"], ["emote&", "hero", "!"], ["say", "", p[1]],
	]

## 塔の目が見た絵の舞台（2026-12-27 作り直し）。立体になっても、絵の中の人は 同じ場所に 同じ姿でいる。
## 塔の目に見えない所（UNSEEN）は、絵では まっくら。立体になると、そこに いた人や物（_hidden）が 見える。
static func picture(r: String) -> Array:
	var set_name: String = {"mt": "giant_back_old", "gr": "snake_village", "lv": "mine_gate", "cs": "king_room"}[r]
	var hidden := _hidden(r)
	var actors := _people(r)
	actors.merge(hidden)
	var st := {"set": set_name, "air": "dusk", "angle": 0.0, "bgm": "mist", "actors": actors,
		"flat": {"lens": 1.0, "tint": 0.9, "solid": hidden.keys(), "unseen": [UNSEEN[r]], "carpet": [8, 9]}}
	st.merge({"mt": {"cam": Vector2(4.6, 8.6), "cam_h": 10}, "gr": {"cam": Vector2(11.5, 11.6)}, "lv": {"cam": Vector2(9.5, 9.5), "air": "lava"}, "cs": {"cam": Vector2(8.5, 9.6), "air": "castle"}}[r], true)
	return ["stage", st]

## 塔の目から見えない所：巨人のうしろ・土手のむこうの村・鉄の門のむこう・戸のむこうの部屋
const UNSEEN := {"mt": Rect2i(-12, -12, 48, 17), "gr": Rect2i(-12, -12, 48, 21), "lv": Rect2i(-12, -12, 48, 19), "cs": Rect2i(-12, -12, 48, 18)}
const GIANT_AT := Vector2(2.6, 5.2)
const MOM_AT := Vector2(11.5, 9.8)
const SON_AT := Vector2(11.5, 11)
const SON_DOWN := Vector2(11.5, 13)  ## つきとばされた所
const WRAP_AT := Vector2(13.0, 13.4)

## 絵の中の人（立体でも、同じ所にいる）
static func _people(r: String) -> Dictionary:
	match r:
		"mt":
			return {"beast": ["giant", GIANT_AT, S], "v1": ["smith", Vector2(4, 11), N], "man": ["elder", Vector2(6, 11.4), N], "v3": ["miner", Vector2(2, 11.4), N], "f_kid": ["mt_kid", Vector2(5, 11.9), N]}
		"gr":
			return {"mom": ["young", MOM_AT, S], "son": ["gr_kid", SON_AT, N]}
		"lv":
			return {"gate": ["irongate", Vector2(9.5, 7.6)], "foreman": ["foreman", Vector2(9.5, 9.6), N]}
	return {"door": ["door", Vector2(8.5, 6.4)], "roland": ["roland", Vector2(8.5, 8.4), S], "p1": ["smith", Vector2(6, 12), N], "people": ["granny", Vector2(8.5, 12.6), N], "p3": ["miner", Vector2(11, 12), N], "p4": ["young", Vector2(4.6, 12.8), N]}

## 塔の目から見えない所にいた人や物
static func _hidden(r: String) -> Dictionary:
	match r:
		"mt":
			return heap()
		"gr":
			var out := ring(GAP, true)
			out.merge({"g1": ["elder", Vector2(9, 4.6), S], "g2": ["smith", Vector2(14, 4.6), S]})
			return out
		"lv":
			return {"m1": ["miner", Vector2(9, 6.4), S], "m2": ["miner", Vector2(10.2, 6.4), S], "m3": ["miner", Vector2(8, 5.9), S], "m4": ["miner", Vector2(11.2, 5.9), S],
				"m5": ["miner", Vector2(7.2, 5.1), N], "m6": ["miner", Vector2(9.6, 5.3), S], "m7": ["miner", Vector2(12.2, 5.2), N], "l1": ["fire", Vector2(6, 3.9)], "l2": ["fire", Vector2(13, 3.9)]}
	return {"grave": ["grave", Vector2(6, 3.4)], "crown": ["crown", Vector2(6, 3.45), S, "", 22.0], "window": ["lamp_off", Vector2(10.8, 5.2)]}

## 巨人のうしろの小石。子どもが ころがした「来たよ」を、ひとつずつ ならべてある
static func heap() -> Dictionary:
	var out := {}
	for i in 9:
		out["s%d" % i] = ["pebble", Vector2(1.5 + (i % 5) * 0.55 + (0.27 if i >= 5 else 0.0), 3.3 + (0.5 if i >= 5 else 0.0))]
	return out

## 大蛇の輪：村をかこむ胴。gap は南（道の出口）のあき（0〜1、輪に対する割合）。
const RING_C := Vector2(11.5, 4.0)
const RING_R := Vector2(10.4, 3.5)  ## 家と土手に めりこまない大きさ（2026-12-27）
const RING_N := 28
const GAP := 0.2
const HEAD_AT := 0.925  ## 頭（目をとじて ねむっている）
const TAIL_AT := 0.055

## shut は、頭の目をとじているか。頭と しっぽは 胴とつながる（2026-12-26 夜。輪が一ぴきの大蛇だと分かるように）。
static func ring(gap: float, shut := false) -> Dictionary:
	var out := {}
	for i in RING_N:
		var t := (i + 0.5) / RING_N
		if t < gap * 0.5 or t > 1.0 - gap * 0.5:
			continue
		out["coil%d" % i] = ["coil", ring_at(t), ring_dir(t)]
	out["head"] = ["snake_head_shut" if shut else "snake_head", ring_at(HEAD_AT), ring_dir(HEAD_AT)]
	out["tail"] = ["snake_tail", ring_at(TAIL_AT), -ring_dir(TAIL_AT)]
	return out

## 輪の上の点（t は南の道の出口から、西まわりに 0〜1）。だ円の上を、同じ長さで進む。
static func ring_at(t: float) -> Vector2:
	var a := _ring_angle(t)
	return RING_C + Vector2(cos(a), sin(a)) * RING_R

static func ring_dir(t: float) -> Vector2:
	return (ring_at(fposmod(t + 0.01, 1.0)) - ring_at(fposmod(t - 0.01, 1.0))).normalized()

static func _ring_angle(t: float) -> float:
	var total := 0.0
	var steps_ := 90
	var lens: Array[float] = [0.0]
	for i in steps_:
		var a := PI * 0.5 + TAU * (i + 0.5) / steps_
		total += Vector2(sin(a) * RING_R.x, cos(a) * RING_R.y).length()
		lens.append(total)
	var want := t * total
	for i in steps_:
		if lens[i + 1] >= want:
			return PI * 0.5 + TAU * (i + (want - lens[i]) / (lens[i + 1] - lens[i])) / steps_
	return PI * 0.5

# ---------------------------------------------------------------- 表（塔の目が見た絵。2D）

static func front(r: String) -> Array:
	var t := LINES
	var out: Array = [picture(r), ["title&", "塔の目が 見た %s（十年前）" % PLACE[r], 2.6], ["wait", 0.6]]
	match r:
		"mt":
			out.append_array([
				["watch", "beast", ["v1", "v3"]], ["emote&", "v1", "anger", 1.4], ["hop&", "v1"], ["throw", "v1", "beast"], ["wait", 0.55], ["sfx", "land"], ["shiver", "beast", 0.4], ["say", "crowd", t["mt_out"]], ["hop&", "v3"], ["throw", "v3", "beast"], ["wait", 0.55], ["sfx", "land"], ["shiver", "beast", 0.4],
				["face", "man", W], ["walk", "man", Vector2(6, 11.9), 40.0], ["say", "man", t["mt_you"]], ["face", "f_kid", E], ["emote", "f_kid", "dots", 1.2], ["face", "f_kid", N], ["wait", 0.3], ["pose", "f_kid", "raise"], ["throw", "f_kid", "beast", "pebble", 0.7], ["wait", 0.7], ["sfx", "land"], ["pose", "f_kid", ""], ["emote", "beast", "!"],
				["pose", "beast", "raise"], ["sfx", "roar"], ["shake", 2.0], ["wait", 0.5], ["pose", "beast", ""], ["throw", "beast", Vector2(4, 9.8), "boulder", 0.6], ["wait", 0.6], ["sfx", "stomp"], ["shake", 3.5], ["emote&", "v1", "!"], ["emote&", "v3", "!"],
				["walk&", "v1", Vector2(4, 17), 90.0], ["walk&", "man", Vector2(6, 17), 80.0], ["walk&", "v3", Vector2(2, 17), 90.0], ["walk&", "f_kid", Vector2(5, 17), 80.0], ["wait", 0.9],
				["say", "eye", t["mt_eye"]]])
		"gr":
			out.append_array([
				["emote&", "son", "tear", 1.4], ["hop&", "son", 2], ["say", "son", t["gr_wait"]], ["pose", "mom", "raise"], ["wait", 0.35], ["sfx", "land"], ["shake", 0.8], ["pose", "mom", ""], ["walk", "son", SON_DOWN, 150.0], ["pose", "son", "down"], ["wait", 0.4], ["pose", "mom", "raise"], ["throw", "mom", WRAP_AT, "wrap", 0.6], ["wait", 0.3], ["pose", "mom", ""], ["wait", 0.4], ["spawn", "wrap", "wrap", WRAP_AT, S], ["sfx", "land", -8.0], ["say", "mom", t["gr_never"]],
				["face", "mom", N], ["wait", 0.6], ["pose", "son", ""], ["emote", "son", "tear", 1.6], ["walk&", "mom", Vector2(11.5, 7), 26.0], ["walk", "son", Vector2(11.5, 19), 60.0],
				["say", "eye", t["gr_eye"]]])
		"lv":
			out.append_array([
				["sfx", "strike", -4.0], ["shake", 1.2], ["wait", 0.35], ["sfx", "strike", -4.0], ["shake", 1.2], ["say", "voices", t["lv_voice"]], ["pose", "foreman", "raise"], ["wait", 0.4], ["sfx", "door"], ["shake", 1.5], ["pose", "foreman", ""], ["wait", 0.4],
				["face", "foreman", S], ["walk", "foreman", Vector2(9.5, 9), 20.0], ["face", "foreman", S], ["sfx", "strike", -6.0], ["shake", 1.2], ["wait", 0.5], ["sfx", "strike", -9.0], ["wait", 0.8], ["sfx", "strike", -14.0], ["wait", 1.2],
				["say", "eye", t["lv_eye"]]])
		"cs":
			out.append_array([
				["watch", "roland", ["p1", "people", "p3", "p4"]], ["emote&", "p1", "anger", 1.6], ["emote&", "p3", "anger", 1.6], ["say", "people", t["cs_meet"]], ["walk&", "p1", Vector2(7, 10.6), 40.0], ["walk&", "p3", Vector2(10, 10.6), 40.0], ["walk", "people", Vector2(8.5, 11), 40.0], ["wait", 0.2],
				["pose", "roland", "raise"], ["wait", 0.45], ["sfx", "enemy_swing"], ["flash", 0.1], ["shake", 2.0], ["pose", "p1", "kneel"], ["pose", "p3", "kneel"], ["pose", "people", "kneel"], ["pose", "p4", "kneel"], ["wait", 0.6], ["pose", "roland", ""], ["emote&", "p1", "!"], ["wait", 0.5],
				["pose", "p1", ""], ["pose", "p3", ""], ["pose", "people", ""], ["pose", "p4", ""], ["emote&", "p1", "anger", 1.4], ["say", "p1", t["cs_traitor"]],
				["walk&", "p1", Vector2(6, 17), 70.0], ["walk&", "p3", Vector2(11, 17), 70.0], ["walk&", "p4", Vector2(4, 17), 60.0], ["walk", "people", Vector2(8.5, 17), 60.0], ["wait", 0.3],
				["say", "eye", t["cs_eye"]]])
	return out

## 表のみじかい形：塔の目が見た、その一瞬（ランプの記憶と、塔の上の最後の場面で使う）。
static func short_front(r: String) -> Array:
	match r:
		"mt":
			return [["hop&", "v1"], ["throw", "v1", "beast"], ["hop&", "v3"], ["throw", "v3", "beast"], ["wait", 0.55], ["sfx", "land"], ["shiver&", "beast", 0.6]]
		"gr":
			return [["pose", "mom", "raise"], ["wait", 0.35], ["sfx", "land"], ["pose", "mom", ""], ["walk", "son", SON_DOWN, 150.0], ["pose", "son", "down"]]
		"lv":
			return [["sfx", "strike", -6.0], ["shake", 1.0], ["wait", 0.4], ["sfx", "strike", -9.0], ["face", "foreman", S], ["walk", "foreman", Vector2(9.5, 9), 20.0], ["face", "foreman", S]]
	return [["pose", "roland", "raise"], ["wait", 0.45], ["sfx", "enemy_swing"], ["flash", 0.1], ["shake", 2.0], ["pose", "p1", "kneel"], ["pose", "p3", "kneel"], ["pose", "people", "kneel"], ["wait", 0.4]]

# ---------------------------------------------------------------- 裏（灯りの瞳で見た世界。立体）

static func back(r: String) -> Array:
	match r:
		"mt": return _mt_back()
		"gr": return _gr_back()
		"lv": return _lv_back()
	return _cs_back()

static func _mt_back() -> Array:
	var t := LINES
	var day := heap()
	day.merge({"beast": ["giant", GIANT_AT, E, "kneel"], "f_kid": ["mt_kid", Vector2(5.6, 5.2), W]})
	var there := _people("mt")
	there.merge(heap())
	return [
		# 同じ とき、同じ所を、巨人のうしろから
		["bgm", "lullaby_sad"], ["zoom&", 1.4, 0.9], ["cam", Vector2(2.7, 4.9), 0.9], ["light", "s2", 40], ["wait", 0.4], ["say", "", t["mt_heap"]], ["wait", 0.3], ["fade", 0.0, 0.7],
		["stage", {"set": "giant_back_old", "air": "dusk", "cam": Vector2(4.0, 5.0), "angle": BACK, "zoom": 2.0, "bgm": "lullaby", "actors": day}],
		["title&", "その 前の 日――", 2.0], ["wait", 0.6],
		["hop", "f_kid"], ["pose", "f_kid", "reach"], ["roll", "f_kid", "beast", "pebble", 0.9], ["wait", 0.9], ["sfx", "land", -12.0], ["pose", "f_kid", ""], ["emote", "beast", "note"], ["pose", "beast", "reach"], ["roll", "beast", "f_kid", "pebble", 1.0], ["wait", 1.0], ["pose", "beast", "kneel"], ["hop", "f_kid", 2],
		["say", "f_kid", t["mt_sign"]], ["emote", "beast", "heart", 1.4], ["walk", "f_kid", Vector2(4.6, 5.2), 34.0], ["spawn", "bread", "bread", Vector2(4.0, 5.3), S], ["ember", "f_kid", 0.8], ["say", "f_kid", t["mt_bread"]], ["pose", "beast", "reach"], ["ember", "beast", 0.8], ["wait", 0.5], ["hide", "bread"], ["pose", "beast", "kneel"], ["emote", "beast", "note", 1.4],
		["face", "f_kid", S], ["emote", "f_kid", "dots", 1.2], ["face", "f_kid", "beast"], ["say", "f_kid", t["mt_secret"]], ["wait", 0.4], ["fade", 0.0, 0.7],
		# 絵と同じ日を、巨人のうしろから見る：石が飛んでくる＝「来たよ」
		["stage", {"set": "giant_back_old", "air": "omen", "tone": 0.5, "cam": Vector2(3.4, 7.6), "cam_h": 8, "angle": PI, "bgm": "lullaby_sad", "actors": there}],
		["title&", "そして、あの日――", 2.0], ["watch", "beast", ["v1", "v3"]],
		["hop&", "v1"], ["throw", "v1", "beast"], ["wait", 0.5], ["sfx", "land"], ["emote", "beast", "?", 0.9], ["hop&", "v3"], ["throw", "v3", "beast"], ["wait", 0.5], ["sfx", "land"], ["emote", "beast", "note", 1.2], ["hop", "beast"],
		["cam", Vector2(4.6, 10.8), 0.9], ["face", "man", W], ["walk", "man", Vector2(6, 11.9), 40.0], ["say", "man", t["mt_you"]], ["face", "f_kid", E], ["emote", "f_kid", "dots", 1.2], ["face", "f_kid", N],
		["pose", "f_kid", "raise"], ["cam&", Vector2(3.4, 7.6), 0.9, 8], ["throw", "f_kid", "beast", "pebble", 0.8], ["wait", 0.9], ["sfx", "land"], ["emote", "beast", "heart", 1.6], ["pose", "f_kid", ""], ["pose", "beast", "reach"], ["wait", 0.6],
		["sfx", "flash"], ["fx", "dark", "beast"], ["grains", "beast", DARK, 70, 50.0, 40.0, 2.0], ["shiver", "beast", 1.4], ["wait", 0.8], ["pose", "beast", "raise"], ["throw", "beast", Vector2(4, 9.8), "boulder", 0.6], ["wait", 0.6], ["fx", "ring", Vector2(4, 9.8)], ["sfx", "stomp"], ["shake", 4.0],
		["pose", "beast", ""], ["walk&", "v1", Vector2(4, 17), 90.0], ["walk&", "man", Vector2(6, 17), 80.0], ["walk&", "v3", Vector2(2, 17), 90.0], ["cam&", Vector2(4.4, 9.4), 0.9, 9], ["wait", 0.7], ["emote", "f_kid", "tear", 1.2], ["walk", "f_kid", Vector2(5, 17), 70.0], ["cam&", Vector2(3.4, 6.6), 1.0, 7], ["emote", "beast", "?", 1.4], ["pose", "beast", "kneel"], ["wait", 0.8],
	]

## 大蛇の裏：①輪（村は かこまれていた）→ ②二日前：小さな守り神が、塔の光で大蛇になる → ③前の夜：母は、きらわれると決める
## → ④あの朝：つきとばす・着がえを投げる・蛇を引きとめる。順番は、わけ → したこと（2026-12-26 22:30 のユーザーの指摘）。
static func _gr_back() -> Array:
	var t := LINES
	var out: Array = [
		["bgm", "lullaby_sad"], ["cam", Vector2(11.5, 5.4), 1.0], ["sfx", "growl"], ["shake", 1.5], ["emote&", "g1", "dots", 1.6], ["wait", 0.6], ["say", "", t["gr_ring"]],
		["stage", {"set": "snake_village", "air": "night", "tone": 0.6, "cam": Vector2(11.8, 4.8), "angle": BACK, "zoom": 2.0, "bgm": "lullaby", "actors": {"god": ["snakelet", Vector2(11.0, 4.9), E], "elder": ["elder", Vector2(13, 4.8), W, "kneel"], "g3": ["granny", Vector2(13.6, 5.8), W, "kneel"], "f": ["fire", Vector2(12.2, 3.4)]}}],
		["title&", "その 二日 前――", 2.2], ["light", "f", 90], ["wait", 0.9], ["say", "", t["gr_small"]], ["say", "elder", t["gr_pray"]], ["emote", "god", "heart", 1.6], ["hop", "god"],
		["bgm", ""], ["sfx", "flash"], ["fx", "beam", "god"], ["flash", 0.25], ["pose", "elder", ""], ["pose", "g3", ""], ["emote&", "elder", "!"], ["grains", "god", DARK, 60, 40.0, 40.0], ["shiver", "god", 1.2], ["wait", 0.8], ["say", "", t["gr_curse"]], ["zoom&", 1.0, 0.8], ["cam&", Vector2(11.5, 5.4), 0.8], ["bgm", "mist"], ["sfx", "roar"], ["shake", 3.0],
	]
	# 頭が村のまわりを ひとまわりして、胴が そのあとに のこる
	var coils := range(RING_N).filter(func(i: int) -> bool: return (i + 0.5) / RING_N >= GAP * 0.5 and (i + 0.5) / RING_N <= 1.0 - GAP * 0.5)
	out.append_array([["hide", "god"], ["spawn", "tail", "snake_tail", ring_at(TAIL_AT), -ring_dir(TAIL_AT)], ["appear&", "tail", 0.2], ["spawn", "head", "snake_head", ring_at(0.1), ring_dir(0.1)], ["appear&", "head", 0.2], ["watch", "head", ["elder", "g3"]]])
	for i: int in coils:
		var u := (i + 0.5) / RING_N
		out.append_array([["walk", "head", ring_at(u + 0.06), 260.0], ["spawn", "coil%d" % i, "coil", ring_at(u), ring_dir(u)]])
	out.append_array([["face", "head", ring_dir(HEAD_AT)], ["sfx", "quake"], ["shake", 2.0], ["wait", 0.6], ["say", "", t["gr_shut"]]])
	var night := ring(GAP, true)
	night.merge({"mom": ["young", Vector2(9.6, 5.2), W, "kneel"], "son": ["gr_kid", Vector2(7.6, 5.4), S, "down"], "wrap": ["wrap", Vector2(8.7, 5.5), S], "elder": ["elder", Vector2(11.4, 5.4), W], "f": ["fire", Vector2(9.6, 3.6)]})
	out.append_array([
		["stage", {"set": "snake_village", "air": "night", "tone": 0.6, "cam": Vector2(9.6, 5.0), "angle": BACK, "zoom": 2.0, "bgm": "lullaby_sad", "actors": night}],
		["title&", "その つぎの 夜――", 2.2], ["light", "f", 90], ["emote&", "son", "zzz", 2.4], ["wait", 1.0], ["pose", "mom", ""], ["face", "mom", "elder"], ["say", "mom", t["gr_only"]], ["say", "elder", t["gr_leave"]], ["face", "mom", "son"], ["emote", "mom", "dots", 1.6], ["say", "mom", t["gr_hate"]], ["emote&", "elder", "tear", 1.6],
		["pose", "mom", "kneel"], ["cam&", Vector2(8.7, 5.2), 0.8], ["ember", "mom", 0.9], ["wait", 0.6], ["say", "", t["gr_sew"]], ["wait", 0.4],
	])
	var dawn := ring(GAP, true)
	dawn.merge({"mom": ["young", MOM_AT, S], "son": ["gr_kid", SON_AT, N], "wrap": ["wrap", MOM_AT + Vector2(0.7, -0.1), S], "g1": ["elder", Vector2(9.4, 5.2), S]})
	out.append_array([
		["stage", {"set": "snake_village", "air": "dawn", "tone": 0.4, "cam": Vector2(11.5, 10.9), "angle": BACK, "zoom": 2.0, "bgm": "lullaby_sad", "actors": dawn}],
		["title&", "そして、あの朝――", 2.2], ["wait", 0.8], ["say", "son", t["gr_with"]], ["face", "mom", N], ["emote", "mom", "dots", 1.6], ["face", "mom", S], ["wait", 0.5], ["pose", "mom", "reach"], ["sfx", "land"], ["shake", 0.8], ["walk", "son", SON_DOWN, 150.0], ["pose", "son", "down"], ["hide", "wrap"], ["pose", "mom", "raise"], ["throw", "mom", WRAP_AT, "wrap", 0.6], ["wait", 0.3], ["pose", "mom", ""], ["wait", 0.3], ["spawn", "wrap2", "wrap", WRAP_AT, S], ["sfx", "land", -8.0], ["ember", "mom", 0.9], ["say", "mom", t["gr_never"]],
		["face", "mom", N], ["emote", "mom", "tear", 1.8], ["pose", "son", ""], ["walk&", "son", Vector2(11.5, 16.2), 60.0],
		# 蛇が目をさまし、子を追おうとする。母がよびとめる
		["zoom&", 1.0, 0.7], ["cam&", Vector2(11.5, 7.0), 0.7], ["morph", "head", "snake_head"], ["sfx", "roar"], ["shake", 2.0], ["emote&", "mom", "!"], ["emote&", "g1", "!"], ["watch", "head", ["g1"]], ["walk", "mom", Vector2(10.6, 5.6), 100.0], ["walk&", "head", Vector2(13.0, 6.8), 40.0], ["face", "mom", "head"], ["pose", "mom", "raise"], ["say", "mom", t["gr_here"]], ["sync"], ["face", "head", "mom"], ["hide", "son"], ["wait", 0.7], ["face", "head", ring_dir(0.96)],
		["walk&", "head", ring_at(0.99), 30.0], ["spawn", "coil_a", "coil", ring_at(0.905), ring_dir(0.905)], ["spawn", "coil_b", "coil", ring_at(0.94), ring_dir(0.94)], ["appear&", "coil_a", 0.5], ["appear&", "coil_b", 0.5], ["sync"], ["sfx", "quake"], ["shake", 2.0], ["pose", "mom", ""], ["wait", 0.6],
		["zoom&", 2.0, 0.9], ["cam&", Vector2(10.8, 6.0), 0.9], ["face", "mom", S], ["wait", 0.6], ["say", "mom", t["gr_run"]], ["wait", 0.6],
	])
	return out

static func _lv_back() -> Array:
	var t := LINES
	return [
		["still", ["foreman", "m1", "m2", "m3", "m4", "m5", "m6", "m7"], true],  # 石の戸の うちと そと。たがいに 見えない
		["bgm", "last"], ["cam", Vector2(9.5, 5.6), 0.8], ["light", "l1", 90], ["light", "l2", 90], ["hop&", "m2", 2], ["sfx", "strike"], ["shake", 1.0], ["hop&", "m1", 2], ["emote&", "m5", "!"], ["emote&", "m7", "!"], ["wait", 0.4], ["sfx", "strike"], ["say", "m1", t["lv_hear"]],
		["sfx", "quake"], ["shake", 2.5], ["spawn", "l3", "fire", Vector2(8, 4.2)], ["spawn", "l4", "fire", Vector2(11, 4.2)], ["walk&", "m5", Vector2(8.4, 5.6), 70.0], ["walk&", "m7", Vector2(10.8, 5.6), 70.0], ["pose", "m1", "raise"], ["pose", "m2", "raise"], ["sfx", "strike"], ["wait", 0.3], ["sfx", "strike"], ["wait", 0.5],
		# 戸のこちらがわ：頭の うしろには、村と 孫
		["turn_to&", SIDE, 2.0], ["zoom&", 1.6, 1.6], ["cam", Vector2(9.7, 8.4), 2.0], ["hop&", "m2", 2], ["sfx", "strike", -4.0], ["shake", 0.8], ["shiver", "foreman", 1.0], ["emote", "foreman", "dots", 1.2], ["spawn", "daughter", "child", Vector2(8.4, 15.6), N], ["walk", "daughter", Vector2(9.2, 11.2), 52.0], ["say", "daughter", t["lv_child"]], ["face", "foreman", "daughter"], ["wait", 0.7], ["sfx", "strike", -4.0], ["wait", 0.4],
		["face", "foreman", N], ["wait", 0.5], ["pose", "foreman", "kneel"], ["bgm", ""], ["ember", "foreman", 0.8], ["say", "foreman", t["lv_sorry"]], ["sfx", "strike", -10.0], ["wait", 0.9], ["sfx", "strike", -16.0], ["wait", 1.4], ["fade", 0.0, 0.8],
		# 朝：七人の英雄
		["stage", {"set": "mine_gate", "air": "dusk", "tone": 0.6, "cam": Vector2(9.0, 11.6), "angle": 0.3, "bgm": "lullaby_sad", "actors": {"stone": ["monument", Vector2(7, 10.4)], "gate": ["irongate", Vector2(9.5, 7.6)], "foreman": ["foreman", Vector2(8.4, 11.2), S], "widow": ["young", Vector2(7, 13), N], "w2": ["granny", Vector2(8.4, 13.4), N], "w3": ["smith", Vector2(10, 13), N], "b": ["child", Vector2(6, 12.6), N], "fl": ["flowers", Vector2(7, 11.2)]}}],
		["title&", "つぎの 朝――", 2.0], ["wait", 0.8], ["say", "foreman", t["lv_lie"]], ["pose", "w2", "kneel"], ["pose", "widow", "kneel"], ["emote&", "widow", "tear", 1.6], ["pose", "b", "raise"], ["emote", "b", "light", 1.4], ["pose", "b", ""],
		["pose", "w2", ""], ["pose", "widow", ""], ["walk&", "w2", Vector2(8.4, 16), 34.0], ["walk&", "w3", Vector2(10, 16), 34.0], ["walk&", "widow", Vector2(6.4, 16), 34.0], ["walk&", "b", Vector2(6, 16), 40.0], ["wait", 1.2], ["face", "foreman", "gate"], ["zoom&", 2.0, 1.2], ["cam&", "foreman", 1.2], ["wait", 0.6], ["pose", "foreman", "kneel"], ["emote", "foreman", "tear", 1.8], ["wait", 0.5],
	]

static func _cs_back() -> Array:
	var t := LINES
	return [
		# 戸の うら：王は、もう いない
		["still", ["roland", "p1", "people", "p3", "p4"], true], ["bgm", "lullaby_sad"], ["zoom&", 2.0, 0.9], ["cam", Vector2(7.4, 4.2), 0.9], ["light", "grave", 40], ["wait", 0.4], ["say", "", t["cs_room"]],
		# 人が 出ていったあと、ローランが ひとりで 入ってくる
		["pose", "p1", ""], ["pose", "p3", ""], ["pose", "people", ""], ["pose", "p4", ""], ["cam&", Vector2(8.5, 8.0), 1.0], ["walk&", "p1", Vector2(6, 17), 70.0], ["walk&", "p3", Vector2(11, 17), 70.0], ["walk&", "p4", Vector2(4, 17), 60.0], ["walk&", "people", Vector2(8.5, 17), 60.0], ["wait", 1.2], ["pose", "roland", ""], ["wait", 0.6], ["emote", "roland", "dots", 1.4],
		["face", "roland", N], ["sfx", "door"], ["hide", "door"], ["cam&", Vector2(9.2, 4.6), 1.4], ["walk", "roland", Vector2(8.5, 5.2), 34.0], ["spawn", "door", "door", Vector2(8.5, 6.4)], ["sfx", "door", -6.0], ["walk", "roland", Vector2(9.8, 4.4), 28.0], ["face", "roland", "window"], ["pose", "roland", "reach"], ["wait", 0.6], ["morph", "window", "lamp"], ["light", "window", 60], ["sfx", "seal", -6.0], ["pose", "roland", ""], ["wait", 0.5],
		["cam&", Vector2(7.8, 4.6), 1.6], ["walk", "roland", Vector2(7.8, 3.8), 24.0], ["face", "roland", "grave"], ["pose", "roland", "kneel"], ["ember", "roland", 0.8], ["say", "roland", t["cs_gone"]], ["wait", 0.3], ["say", "roland", t["cs_none"]], ["wait", 0.6],
		# 囲まれた城の夜：小さな王の たのみ
		["stage", {"set": "king_room", "air": "night", "tone": 0.6, "cam": Vector2(7.8, 4.4), "angle": BACK, "zoom": 2.0, "bgm": "lullaby", "actors": {"door": ["door", Vector2(8.5, 6.4)], "bed": ["bed", Vector2(6.4, 3.4)], "king_kid": ["king_kid", Vector2(6.45, 3.5), E, "kneel", 9.0], "roland": ["roland", Vector2(8.8, 3.8), W, "kneel"], "window": ["lamp", Vector2(10.8, 5.2)], "g1": ["smith", Vector2(6, 10), N], "guard": ["dan", Vector2(9.5, 10.6), N], "g3": ["miner", Vector2(12, 10), N]}}],
		["still", ["g1", "guard", "g3"], true],  # 広間の兵には、部屋の 声は 聞こえない
		["title&", "その まえ、城が かこまれた 夜――", 2.0], ["light", "window", 60], ["sfx", "howl", -14.0], ["shiver", "king_kid", 1.0], ["wait", 0.6], ["say", "king_kid", t["cs_dont"]], ["face", "king_kid", "window"], ["say", "king_kid", t["cs_light"]], ["face", "king_kid", "roland"], ["shiver", "king_kid", 1.0], ["wait", 0.7], ["emote", "roland", "dots", 1.6],
		["zoom&", 1.0, 1.0], ["turn_to&", 0.35, 1.8], ["cam", Vector2(9.4, 9.0), 1.8], ["watch", "window", ["g1", "guard", "g3"]], ["still", ["g1", "guard", "g3"], false], ["face", "guard", "window"], ["hop&", "guard"], ["say", "guard", t["cs_window"]], ["emote&", "g1", "light", 1.6], ["hop&", "g3", 2], ["pose", "g1", "raise"], ["pose", "g3", "raise"], ["wait", 1.2],
	]

# ---------------------------------------------------------------- 今

static func now(r: String) -> Array:
	var t := LINES
	match r:
		"mt":
			return [
				["stage", {"set": "giant_back_old", "air": "dusk", "cam": Vector2(7.4, 4.6), "angle": PI * 0.66, "bgm": "lullaby", "actors": {"hero": ["hero", Vector2(2.4, 5), E], "beast": ["giant", Vector2(11.6, 4.2), W, "kneel"],
					"s1": ["pebble", Vector2(7.6, 4.3)], "s2": ["pebble", Vector2(8.1, 4.6)], "s3": ["pebble", Vector2(8.5, 4.2)], "s4": ["cairn", Vector2(8.0, 4.1)], "s5": ["pebble", Vector2(7.8, 4.9)], "s6": ["cairn", Vector2(8.4, 4.5)], "s7": ["pebble", Vector2(8.7, 4.8)]}}],
				["title&", "いま――", 1.8],
				["walk", "hero", Vector2(6.4, 5.0), 40.0], ["wait", 0.5], ["light", "s2", 40], ["cam", Vector2(9.4, 4.9), 1.0], ["say", "", t["mt_stones"]], ["pose", "beast", "reach"], ["roll", "beast", Vector2(7.3, 4.6), "pebble", 1.0], ["wait", 1.0], ["spawn", "s8", "pebble", Vector2(7.3, 4.6)], ["pose", "beast", "kneel"], ["wait", 0.6], ["zoom&", 1.6, 1.0], ["cam", Vector2(12.0, 4.8), 1.0], ["wait", 0.3], ["emote", "beast", "dots", 1.6], ["ember", "beast", 0.8], ["say", "", t["mt_years"]],
				["zoom&", 1.0, 2.0], ["cam&", Vector2(9.4, 4.9), 2.0], ["turn", 0.35, 2.4],
			]
		"gr":
			return [
				["stage", {"set": "snake_village", "air": "dawn", "cam": Vector2(11.5, 7.3), "angle": BACK, "bgm": "title", "actors": {"hero": ["hero", Vector2(11.5, 12), N], "god": ["snakelet", Vector2(14.2, 6.6), W], "villager": ["smith", Vector2(10.4, 8.6), S], "elder": ["elder", Vector2(8.2, 6.4), E], "old_mom": ["granny", Vector2(15.4, 6.2), S], "g2": ["miner", Vector2(12.8, 9.6), S]}}],
				["title&", "いま――", 1.8],
				["still", ["old_mom"], true], ["emote&", "villager", "note"], ["walk&", "g2", Vector2(13.4, 13.4), 34.0], ["hop&", "elder"], ["walk", "hero", Vector2(11.5, 9.8), 40.0], ["face", "villager", "hero"], ["say", "villager", t["gr_open"]], ["walk&", "villager", Vector2(9.6, 13.4), 40.0], ["walk&", "hero", Vector2(12.0, 8.0), 40.0], ["wait", 0.4],
				["zoom&", 1.7, 1.2], ["cam", Vector2(13.6, 7.1), 1.2], ["say", "", t["gr_back"]], ["hop", "god"], ["cam", Vector2(14.1, 7.0), 1.0], ["emote", "old_mom", "dots", 2.0], ["ember", "old_mom", 0.8], ["say", "", t["gr_mom"]], ["say", "", t["gr_road"]], ["wait", 0.6], ["zoom", 1.0, 1.2], ["face", "hero", "old_mom"], ["emote", "hero", "!"], ["say", "", t["gr_who"]],
			]
		"lv":
			return [
				["stage", {"set": "mine_gate_cold", "air": "dusk", "cam": Vector2(9.5, 5.8), "angle": BACK, "bgm": "", "actors": {"hero": ["hero", Vector2(5, 3.6), E], "gate": ["irongate_hands", Vector2(9.5, 7.6)]}}],
				["title&", "いま――", 1.8],
				["walk", "hero", Vector2(9.4, 5.2), 40.0], ["face", "hero", "gate"], ["light", "hero", 46], ["emote", "hero", "!"], ["zoom&", 2.0, 1.2], ["cam", Vector2(9.5, 7.6), 1.2], ["bgm", "lullaby_sad"], ["say", "", t["lv_hands"]], ["walk", "hero", Vector2(10.2, 6.6), 26.0], ["face", "hero", S], ["pose", "hero", "reach"], ["wait", 1.6],
			]
	return [
		["stage", {"set": "king_room", "air": "castle", "cam": Vector2(9.0, 5.0), "angle": BACK, "bgm": "lullaby_sad", "actors": {"door": ["door", Vector2(8.5, 6.4)], "grave": ["grave", Vector2(6, 3.4)], "crown": ["crown", Vector2(6, 3.45), S, "", 22.0], "window": ["lamp", Vector2(10.8, 5.2)], "roland": ["roland", Vector2(9.9, 4.0), Vector2(0.6, 1), "kneel"], "hero": ["hero", Vector2(8.5, 5.4), N]}}],
		["title&", "いま――", 1.8],
		["light", "window", 64], ["walk", "hero", Vector2(7.4, 4.6), 30.0], ["face", "hero", "grave"], ["zoom&", 2.0, 1.2], ["cam", Vector2(8.4, 4.8), 1.2], ["say", "", t["cs_crown"]], ["face", "hero", "roland"], ["ember", "roland", 0.8], ["wait", 0.8], ["emote", "roland", "dots", 1.6],
	]

# ---------------------------------------------------------------- 話の続き（その地方の人に会う）

## 山小屋の旅人がする、巨人のうわさ。はじめは その場、途中から舞台。
static func _mt_tale(p: Array) -> Array:
	var id := "trav_mt"
	return [
		["emote", id, "!"], ["cam&", id, 0.6], ["face", id, "hero"], ["walk&", "hero", id, 40.0], ["say", id, p[0]], ["sync"], ["emote&", id, "dots", 1.4],
		["stage", {"set": "giant_back", "air": "omen", "cam": Vector2(8.5, 9.6), "cam_h": 17, "angle": 0.0, "bgm": "mountain", "actors": {
			"giant": ["giant", Vector2(8.5, 8.2), S], "t1": ["merchant0", Vector2(6.6, 13.2), N], "t2": ["smith", Vector2(8.2, 13.6), N]}}],
		["walk&", "t1", Vector2(6.8, 11.6), 26.0], ["walk&", "t2", Vector2(8.4, 11.9), 26.0], ["wait", 0.9], ["sfx", "growl"], ["shake", 2.0], ["pose", "giant", "raise"], ["wait", 0.6], ["pose", "giant", "sword"],
		["throw", "giant", Vector2(8, 10.8), "boulder", 0.6], ["emote&", "t1", "!"], ["emote&", "t2", "!"], ["wait", 0.6], ["fx", "ring", Vector2(8, 10.8)], ["shake", 3.5], ["sfx", "stomp"],
		["walk&", "t1", Vector2(2, 13), 90.0], ["walk&", "t2", Vector2(15, 13), 90.0], ["pose", "giant", ""], ["say", id, p[1]], ["turn&", 0.3, 4.0], ["emote&", "giant", "dots", 1.8], ["say", id, p[2]],
	]

## 巨人のことを、山の旅人（小屋の子）に話す → ふたりがまた会う。
static func _mt_truth(p: Array) -> Array:
	var id := "trav_mt"
	return [
		["emote", id, "!"], ["cam&", id, 0.6], ["face", id, "hero"], ["walk", "hero", id, 44.0], ["face", "hero", id], ["emote&", "hero", "light", 1.6], ["say", "", LINES["told_trav"]], ["bgm", "lullaby_sad"], ["emote", id, "!"], ["say", id, p[0]], ["face", id, S],
		["zoom&", 2.0, 1.0], ["cam", id, 0.8], ["say", id, p[1]], ["emote", id, "dots", 1.4], ["say", id, p[2]], ["say", id, p[3]], ["face", id, "hero"], ["emote", id, "tear", 1.6], ["say", id, p[4]],
		# 子どものころと同じ向き、同じ場所で
		["stage", {"set": "giant_back_old", "air": "dusk", "cam": Vector2(5.6, 5.4), "angle": BACK, "bgm": "", "actors": {"giant": ["giant", Vector2(2.6, 4.8), W, "kneel"], id: ["traveler", Vector2(12, 5), W], "hero": ["hero", Vector2(13, 5), W],
			"s1": ["pebble", Vector2(6.6, 4.2)], "s2": ["pebble", Vector2(6.2, 4.4)], "s4": ["cairn", Vector2(6.4, 4.7)], "s6": ["cairn", Vector2(6.9, 4.6)]}}],
		["walk&", "hero", Vector2(9.4, 5.2), 34.0], ["walk", id, Vector2(5.4, 5.0), 40.0], ["face", id, "giant"], ["emote", id, "dots", 1.6], ["zoom&", 2.0, 1.2], ["cam", Vector2(4.0, 5.4), 1.2], ["pose", id, "kneel"], ["wait", 0.5], ["roll", id, "giant", "pebble", 1.3], ["wait", 1.3], ["sfx", "land", -12.0], ["wait", 2.0],
		["emote", "giant", "!"], ["pose", "giant", ""], ["face", "giant", id], ["wait", 1.0], ["pose", "giant", "kneel"], ["wait", 0.4], ["pose", "giant", "reach"], ["roll", "giant", id, "pebble", 1.3], ["wait", 1.3], ["sfx", "land", -12.0], ["pose", "giant", "kneel"],
		["bgm", "lullaby"], ["pose", id, ""], ["emote", id, "tear", 1.6], ["say", id, p[5]], ["emote", "giant", "heart", 1.8], ["walk", id, "giant", 34.0], ["spawn", "bread", "bread", Vector2(3.6, 5.5)], ["pose", id, "kneel"], ["emote&", "giant", "note", 1.6], ["wait", 0.6],
		["zoom&", 1.0, 2.4], ["turn", -0.35, 2.8],
	]

## 大蛇のことを、草原の旅人（追い出された子）に話す → 村へ帰る。
static func _gr_truth(p: Array) -> Array:
	var id := "trav_gr"
	return [
		["emote", id, "!"], ["cam&", id, 0.6], ["face", id, "hero"], ["walk", "hero", id, 44.0], ["face", "hero", id], ["emote&", "hero", "light", 1.6], ["say", "", LINES["told_trav"]], ["bgm", "lullaby_sad"], ["emote", id, "!"], ["say", id, p[0]], ["say", id, p[1]], ["face", id, S], ["emote", id, "dots", 1.6],
		["zoom&", 2.0, 1.0], ["cam", id, 0.8], ["say", id, p[2]], ["say", id, p[3]], ["wait", 0.3],
		["stage", {"set": "snake_village", "air": "dawn", "cam": Vector2(11.5, 10), "angle": 0.35, "bgm": "", "actors": {id: ["traveler", Vector2(11.5, 14.6), N], "hero": ["hero", Vector2(12.6, 15.4), N], "old_mom": ["granny", Vector2(12.4, 5.6), E], "elder": ["elder", Vector2(8, 6), E], "g2": ["miner", Vector2(15, 5), W], "god": ["snakelet", Vector2(13.6, 5.2), W]}}],
		["walk&", "hero", Vector2(12.6, 12.4), 34.0], ["walk", id, Vector2(11.5, 11), 34.0], ["emote", id, "dots", 1.4], ["pose", id, "reach"], ["bgm", "lullaby"], ["emote&", id, "note", 2.0], ["wait", 1.2], ["cam&", Vector2(11.8, 6.8), 1.6], ["wait", 0.6], ["emote", "old_mom", "!"], ["face", "old_mom", S], ["pose", id, ""],
		["walk&", id, Vector2(11.5, 7.6), 50.0], ["walk", "old_mom", Vector2(11.9, 6.2), 24.0], ["sync"], ["face", "old_mom", id], ["face", id, "old_mom"], ["zoom&", 2.0, 1.0], ["cam", Vector2(11.7, 6.9), 1.0], ["wait", 0.4], ["say", "old_mom", p[4]], ["emote", "old_mom", "tear", 1.6], ["walk", id, "old_mom", 30.0], ["say", id, p[5]], ["emote&", "old_mom", "heart", 1.8], ["wait", 0.8],
		["zoom&", 1.0, 1.4], ["cam", Vector2(10.4, 6.6), 1.4], ["face", "elder", S], ["emote", "elder", "dots", 1.2], ["say", "elder", p[6]], ["walk&", "g2", Vector2(12, 8.6), 34.0], ["turn", 0.3, 2.0],
	]

## 溶岩の旅人（七人のひとりの むすこ）が聞く。終わったら、門を見せるか、首をふるかを選ぶ（FieldScenes）。
static func _lv_truth(p: Array) -> Array:
	var id := "trav_lv"
	return [
		["emote", id, "!"], ["cam&", id, 0.6], ["face", id, "hero"], ["walk", "hero", id, 44.0], ["face", "hero", id], ["say", id, p[0]], ["bgm", "lullaby_sad"], ["face", id, S], ["emote", id, "dots", 1.4], ["say", id, p[1]],
		["zoom&", 2.0, 1.0], ["cam", id, 0.8], ["wait", 0.4], ["face", id, "hero"], ["say", id, p[2]], ["emote", "hero", "dots", 1.4],
	]

const LV_CHOICE := "旅人に――"
const LV_CHOICES := ["門を 見せる", "首を ふる"]
const LV_CHOICE_IDS := ["show", "hide"]
const LV_FLAG := "lv_gate"
const LV_SHOW := ["……開けてくれって、\nたたいてたんだな。親父。", "頭は、知ってて だまってた。\n死ぬまで ずっと、ひとりで。", "……ばかやろう。", "花、もう ひとつ いるな。\n八人ぶんだ。"]
const LV_HIDE := ["……そうか。", "なら、いいんだ。\n親父は 英雄だ。\nそれで、いい。", "……あんた、\nうそが へただな。"]

static func _lv_show(p: Array) -> Array:
	var id := "trav_lv"
	return [
		["stage", {"set": "mine_gate_cold", "air": "dusk", "cam": Vector2(9.5, 6.0), "angle": BACK, "bgm": "lullaby_sad", "actors": {"gate": ["irongate_hands", Vector2(9.5, 7.6)], id: ["traveler", Vector2(6, 4), E], "hero": ["hero", Vector2(5.4, 3.4), E]}}],
		["walk&", "hero", Vector2(7.6, 4.6), 34.0], ["walk", id, Vector2(9.4, 5.6), 34.0], ["face", id, "gate"], ["emote", id, "!"], ["wait", 0.8], ["walk", id, Vector2(9.4, 6.5), 20.0], ["zoom&", 2.0, 1.2], ["cam", Vector2(9.4, 7.2), 1.2], ["pose", id, "reach"], ["wait", 0.8], ["say", id, p[0]],
		["pose", id, ""], ["emote", id, "dots", 1.6], ["say", id, p[1]], ["pose", id, "raise"], ["wait", 0.3], ["sfx", "strike", -4.0], ["shake", 0.8], ["pose", id, "kneel"], ["emote", id, "tear", 1.8], ["say", id, p[2]], ["wait", 0.8], ["pose", id, ""], ["face", id, "hero"], ["say", id, p[3]],
		["zoom&", 1.0, 1.6], ["turn", 0.3, 2.0],
	]

static func _lv_hide(p: Array) -> Array:
	var id := "trav_lv"
	return [
		["cam", id, 0.4], ["face", "hero", S], ["wait", 0.2], ["face", "hero", E], ["wait", 0.2], ["face", "hero", id], ["bgm", "lullaby_sad"], ["say", id, p[0]], ["face", id, S], ["emote", id, "dots", 2.0], ["say", id, p[1]], ["wait", 0.8], ["face", id, "hero"], ["say", id, p[2]], ["hop", id], ["wait", 0.4],
	]

## ローランのことを、元兵士のゴードに話す → ゴードが城へ行き、騎士が自分で灯りを消す。
static func _cs_truth(p: Array) -> Array:
	var id := "gord"
	return [
		["emote", id, "!"], ["cam&", id, 0.6], ["face", id, "hero"], ["walk", "hero", id, 44.0], ["face", "hero", id], ["emote&", "hero", "light", 1.4], ["say", "", LINES["told_gord"]], ["bgm", "lullaby_sad"], ["emote", id, "?"], ["say", id, p[0]], ["say", id, p[1]],
		["zoom&", 2.0, 1.0], ["cam", id, 0.8], ["face", id, S], ["emote", id, "dots", 1.6], ["say", id, p[2]], ["say", id, p[3]], ["wait", 0.3],
		["stage", {"set": "king_room", "air": "night", "cam": Vector2(9.0, 5.2), "angle": BACK, "bgm": "", "actors": {"grave": ["grave", Vector2(6, 3.4)], "crown": ["crown", Vector2(6, 3.45), S, "", 22.0], "window": ["lamp", Vector2(10.8, 5.2)], "roland": ["roland", Vector2(9.9, 4.0), Vector2(0.6, 1), "kneel"], id: ["smith", Vector2(8.5, 9.4), N], "hero": ["hero", Vector2(8.5, 10.6), N]}}],
		["light", "window", 70], ["walk&", "hero", Vector2(7.4, 5.0), 30.0], ["walk", id, Vector2(8.8, 5.0), 34.0], ["face", id, "roland"], ["wait", 0.5], ["zoom&", 2.0, 1.2], ["cam", Vector2(9.2, 5.0), 1.2], ["say", id, p[4]], ["emote", "roland", "!"], ["wait", 0.5], ["pose", "roland", ""], ["face", "roland", id], ["wait", 0.6], ["say", id, p[5]],
		["bgm", "lullaby"], ["face", "roland", "grave"], ["wait", 1.0], ["walk", "roland", Vector2(10.4, 4.4), 20.0], ["face", "roland", "window"], ["emote", "roland", "dots", 1.6], ["pose", "roland", "reach"], ["wait", 0.7], ["morph", "window", "lamp_off"], ["light", "window", 0], ["sfx", "rest"], ["wait", 0.6], ["pose", "roland", ""],
		["zoom&", 1.0, 1.4], ["cam&", Vector2(8.2, 4.8), 1.4], ["walk", "roland", Vector2(7.8, 3.8), 20.0], ["face", "roland", "grave"], ["pose", "roland", "kneel"], ["air", "dawn"], ["grains", "roland", PALE, 60, 40.0, 50.0, 2.4], ["sfx", "seal", -8.0], ["vanish&", "roland", 2.4], ["wait", 1.4], ["face", id, "grave"], ["pose", id, "raise"], ["wait", 0.5], ["pose", id, ""], ["say", id, p[6]],
		["turn", 0.3, 2.4],
	]
