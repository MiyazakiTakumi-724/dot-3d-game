class_name StoryEnding
extends RefCounted
## 塔の上の終盤と2つのエンディング（『俺は勇者じゃない！』）。
## 旧最終選択肢（目を壊す／瞳で眠らせる）は撤廃し、記憶のかけら数による2結末に一本化した。
## ・かけら不足エンド（bad_end）：ブライト撃破後も本物の勇者の意識には届かず、真実を言えないまま町を去る。
##   終了後は最終戦前のたき火へ巻き戻り、全体マップに未回収かけらの印が点灯する。
## ・真エンド（true_end）：12個のかけらが共鳴して本物の勇者と対面し、許しと承認を得て町へ帰還。
##   村人たちへの告白直前でタイトル『俺は勇者じゃない！』を回収する（選択肢の停止なし）。
## ctx：again（かけら不足エンドをすでに見た）・got（集めたかけらの数）・near（最寄りの未回収かけらエリア名）

const N := Vector2(0, -1)
const S := Vector2(0, 1)
const E := Vector2(1, 0)
const W := Vector2(-1, 0)
const GOLD := StoryScenes.GOLD
const DARK := StoryScenes.DARK
const PALE := StoryScenes.PALE

const LINES := {
	"near": "いちばん近い記憶のかけらは、\n『%s』にある。",
}

static func steps(id: String, ctx: Dictionary) -> Array:
	if id == "bad_end":
		var safe_ctx := ctx.duplicate()
		safe_ctx["got"] = clampi(int(safe_ctx.get("got", 0)), 0, Story.FRAGMENTS.size() - 1)
		return _bad_end(safe_ctx)
	return _true_end(ctx.get("raid", false))

static func _top(state: String, o := {}) -> Array:
	var st := {
		"set": "tower_top",
		"air": "omen",
		"cam": Vector2(6.0, 5.2),
		"angle": 0.0,
		"bgm": "last",
		"actors": {
			"eye": ["eye", Vector2(6.0, 4.0), S, state, 6.0],
			"hero": ["hero", Vector2(6.0, 7.0), N],
		},
	}
	st.merge(o, true)
	return ["stage", st]

## 12の光の枠。集めたかけらの数だけ点灯し、足りない分は暗い枠のまま浮かぶ。
static func frames(got: int, at: Callable) -> Array:
	var out := []
	for i in Story.FRAGMENTS.size():
		var p: Array = at.call(i)
		var id := "frame%d" % (i + 1)
		out.append_array([
			["spawn", id, "frame" if i < got else "frame_dark", p[0], S],
			["float", id, p[1], 0.01],
			["appear&", id, 0.35],
		])
		if i % 3 == 2:
			out.append_array([["sfx", "emote_up", -14.0], ["wait", 0.12]])
	return out

static func _town_actors(more := {}) -> Dictionary:
	var out := {
		"lantern": ["lantern", Vector2(14.5, 7.2)],
		"mayor": ["elder", Vector2(14.5, 8.2), S],
		"mina": ["mina", Vector2(13.4, 8.9), S],
		"sena": ["hunter", Vector2(15.6, 8.9), S],
		"hana": ["child", Vector2(12.2, 9.2), S],
		"granny": ["granny", Vector2(16.8, 9.2), S],
		"hero": ["hero", Vector2(14.5, 11.4), N],
	}
	out.merge(more, true)
	return out

# ---------------------------------------------------------------- かけら不足エンド

static func _bad_end(ctx: Dictionary) -> Array:
	var p: Array = Story.BAD_ENDING
	var got: int = ctx["got"]
	var again := bool(ctx.get("again", false))
	var near := String(ctx.get("near", ""))
	var out: Array = [
		_top("open"),
		["shiver", "eye", 1.2],
		["pose", "eye", "crack"],
		["sfx", "crack"],
		["shake", 2.0],
		["say", "", p[0]],
	]
	out.append_array(frames(got, func(i: int) -> Array:
		return [Vector2(6.0, 5.2) + Vector2.from_angle(i * TAU / 12.0 - PI * 0.5) * Vector2(3.1, 1.8), 16.0 if i < got else 8.0]
	))
	out.append_array([
		["wait", 0.5],
		["say", "eye", p[1]],
	])
	if not again:
		out.append(["say", "eye", p[2]])
	out.append_array([
		["say", "eye", p[3]],
		["fx", "beam", "eye"],
		["flash", 0.6],
		["shake", 2.8],
		["grains", "eye", DARK, 60, 48.0, 32.0, 2.0],
		["vanish&", "eye", 1.0],
		["air", "dawn"],
		["say", "", p[4]],
		["fade", 0.0, 1.0],
		["title", p[5], 2.6],
		# 忘却の霧が解けた町：感謝されるほど、真実を言えないまま去っていく
		["stage", {
			"set": "village",
			"air": "dusk",
			"cam": Vector2(14.5, 9.6),
			"angle": 0.0,
			"bgm": "lullaby_sad",
			"actors": _town_actors(),
		}],
		["light", "lantern", 64],
		["hop&", "hana"],
		["emote&", "mayor", "heart", 1.4],
		["emote&", "mina", "heart", 1.4],
		["say", "", p[6]],
		["wait", 0.4],
		["face", "hero", S],
		["emote", "hero", "dots", 1.2],
		["say", "hero", p[7]],
		["walk&", "hero", Vector2(14.5, 14.8), 32.0],
		["wait", 0.8],
		["say", "", p[8]],
		["fade", 0.0, 0.8],
		# 巻き戻り前の霧：残った暗い枠と地図への案内
		["stage", {
			"set": "mist",
			"air": "night",
			"cam": Vector2(8.0, 5.5),
			"angle": 0.0,
			"bgm": "mist",
			"tone": 0.55,
			"actors": {"hero": ["hero", Vector2(8.0, 5.5), S, "down"]},
		}],
		["light", "hero", 36],
		["wait", 0.4],
	])
	out.append_array(frames(got, func(i: int) -> Array:
		return [Vector2(8.0, 5.5) + Vector2.from_angle(i * TAU / 12.0 - PI * 0.5) * Vector2(2.8, 1.3), 10.0 if i < got else 5.0]
	))
	out.append_array([
		["emote&", "hero", "light", 1.4],
		["light", "hero", 56],
		["pose", "hero", "kneel"],
	])
	if near != "":
		out.append(["say", "", LINES["near"] % near])
	out.append_array([
		["pose", "hero", ""],
		["say", "", p[9]],
		["fade", 0.0, 0.8],
	])
	return out

# ---------------------------------------------------------------- 真エンド（12/12）

## raid は、町の襲撃を守りきったか。
static func _true_end(raid: bool) -> Array:
	var p: Array = Story.TRUE_ENDING
	var out: Array = [
		_top("crack", {"air": "tower"}),
		["sfx", "crack"],
		["shake", 2.6],
		["flash", 0.45],
		["grains", "eye", GOLD, 90, 48.0, 40.0, 2.2],
		["vanish&", "eye", 1.2],
	]
	out.append_array(frames(Story.FRAGMENTS.size(), func(i: int) -> Array:
		return [Vector2(6.0, 5.2) + Vector2.from_angle(i * TAU / 12.0 - PI * 0.5) * Vector2(3.1, 1.8), 18.0]
	))
	out.append_array([
		["say", "", p[0]],
		["fade", 0.0, 0.9],
		# 記憶の領域：本物の勇者の意識との対面
		["stage", {
			"set": "void",
			"air": "void",
			"cam": Vector2(8.4, 7.6),
			"angle": 0.0,
			"bgm": "lullaby",
			"dark": true,
			"actors": {
				"hero": ["hero", Vector2(7.0, 8.0), E],
				"real_hero": ["hero", Vector2(9.8, 8.0), W],
			},
		}],
		["light", "hero", 38],
		["light", "real_hero", 68],
		["ember", "real_hero", 1.0],
		["fade", 1.0, 0.9],
	])
	out.append_array(frames(Story.FRAGMENTS.size(), func(i: int) -> Array:
		return [Vector2(8.4, 7.2) + Vector2.from_angle(PI + i * PI / 11.0) * Vector2(4.4, 2.2), 18.0]
	))
	out.append_array([
		["say", "", p[1]],
		["say", "real_hero", p[2]],
		["pose", "hero", "kneel"],
		["emote&", "hero", "tear", 1.6],
		["say", "hero", p[3]],
		["say", "hero", p[4]],
		["wait", 0.6],
		["say", "hero", p[5]],
		["wait", 1.2],
		["walk", "real_hero", Vector2(8.3, 8.0), 24.0],
		["say", "real_hero", Story.TRUE_ENDING_RAID if raid else p[6]],
		["pose", "real_hero", "reach"],
		["say", "real_hero", p[7]],
		["emote&", "hero", "!", 1.2],
		["pose", "hero", ""],
		["light", "hero", 60],
		["ember", "hero", 1.0],
		["say", "hero", p[8]],
		["say", "real_hero", p[9]],
		["grains", "real_hero", GOLD, 70, 30.0, 52.0, 2.4],
		["vanish&", "real_hero", 1.8],
		["light", "real_hero", 0],
		["wait", 0.5],
		["say", "hero", p[10]],
		["fade", 0.0, 1.0],
		# はじまりの町への帰還 → 告白直前のタイトル回収
		["stage", {
			"set": "village",
			"air": "dawn",
			"cam": Vector2(14.5, 9.6),
			"angle": 0.0,
			"bgm": "title",
			"actors": _town_actors(),
		}],
		["light", "lantern", 70],
		["ember", "hero", 0.8],
		["say", "", p[11]],
		["walk&", "mina", Vector2(13.8, 10.2), 46.0],
		["walk&", "sena", Vector2(15.2, 10.2), 46.0],
		["walk", "hero", Vector2(14.5, 10.8), 28.0],
		["sync"],
		["hop&", "hana"],
		["emote&", "mayor", "heart", 1.5],
		["say", "mayor", p[12]],
		["emote&", "mina", "tear", 1.5],
		["say", "mina", p[13]],
		["bgm", ""],
		["wait", 0.6],
		["zoom&", 1.35, 0.8],
		["cam&", Vector2(14.5, 10.4), 0.8],
		["wait", 0.5],
		["emote", "hero", "dots", 1.0],
		["say", "hero", p[14]],
		["wait", 0.5],
		["fade", 0.0, 0.9],
		["title", p[15], 3.8],
	])
	return out
