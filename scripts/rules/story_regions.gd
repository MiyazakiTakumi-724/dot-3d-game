class_name StoryRegions
extends RefCounted
## 四つの地方の調査エピソードの共通基盤（『俺は勇者じゃない！』第1部 `*_after`・第2部 `*_memory`/`*_truth`）。
## ・第1部（after）：ぬしから霧がほどけ、表の記憶（過去の青年の優しい断片と、塔の目が見た表面的な絵）を見る。ネタバレなし。
## ・第2部（memory）：中盤の反転後、記憶の残滓視で4つの痕跡（mt_4/gr_4/lv_4/cs_4）を調べると、
##   忘却の病の犠牲と、目が4つの美徳（勇気・慈愛・献身・誇り）を選別して奪っていた真相、闇の騎士の過去の加担が明かされる。
## ・第2部（truth）：各地の証人（山の旅人・草原の旅人・溶岩の旅人・宿場のゴード）へ伝え、最後に1つだけ自分の手で供える（go）。

const N := Vector2(0, -1)
const S := Vector2(0, 1)
const GOLD := StoryScenes.GOLD
const DARK := StoryScenes.DARK

const IDS := ["mt", "gr", "lv", "cs"]
const BOSS := {"mt": Story.GIANT, "gr": Story.SNAKE, "lv": Story.LAVA, "cs": Story.LORD}
const LOOK := {"mt": "giant", "gr": "snake", "lv": "magma", "cs": "roland"}
const PLACE := {"mt": "山", "gr": "草原", "lv": "火口", "cs": "城"}
## 裏を見たあと、つたえる人
const TELL := {"mt": "山の旅人", "gr": "草原の旅人", "lv": "溶岩の旅人", "cs": "宿場のゴード"}
const BACK := PI * 0.86  ## うらが見える向き

static var LINES := _merged("LINES", {
	"told_trav": "見て きた ことを、\n旅人に 話した。",
	"told_gord": "見て きた ことを、\nゴードに 話した。",
})
static var NAMES := _merged("NAMES", {
	"eye": "ブライト",
	"hero": "主人公",
	"real_hero": "本物の勇者",
	"past_hero": "記憶の青年",
	"knight": "闇の騎士",
	"voice": "だれかの 声",
})

## その地方の話（LINES・NAMES・UNSEEN と、people・hidden・stage・echo_stage・echo・front・short_front・back・short_back・now・truth を持つ）。
static func tale(r: String) -> GDScript:
	match r:
		"mt": return StoryMountain
		"gr": return StorySnake
		"lv": return StoryBell
	return StoryCastle

static func _merged(what: String, out: Dictionary) -> Dictionary:
	for r in IDS:
		out.merge(tale(r).get_script_constant_map()[what])
	return out

## 塔の目から見えない所
static func unseen(r: String) -> Rect2i:
	return tale(r).get_script_constant_map()["UNSEEN"]

## 場面の id（mt_after・gr_memory・cs_truth など）を作れるか。
static func has(id: String) -> bool:
	return id in all_ids()

static func all_ids() -> Array:
	return [
		"mt_after", "mt_memory", "mt_truth",
		"gr_after", "gr_memory", "gr_truth",
		"lv_after", "lv_memory", "lv_truth",
		"cs_after", "cs_memory", "cs_truth",
	]

## その地方の、ぬしを倒したあとの場面の id（地方のぬしでなければ ""）。
static func after_id(group: String) -> String:
	for r in IDS:
		if BOSS[r] == group:
			return r + "_after"
	return ""

static func page(pages: Array, idx: int, fallback: String) -> String:
	return String(pages[idx]) if idx < pages.size() and String(pages[idx]) != "" else fallback

static func steps(id: String, pages: Array) -> Array:
	var r := id.get_slice("_", 0)
	if id.ends_with("_truth"):
		return tale(r).truth(pages)
	return memory(r) if id.ends_with("_memory") else after(r, pages)

## その場に立つ人（場面の id → 町の人の id）。
static func people(id: String) -> Array:
	if id.ends_with("_memory"):
		return [LightMemory.CLUES[id.get_slice("_", 0)][1]]
	return {"mt_truth": ["trav_mt"], "gr_truth": ["trav_gr"], "lv_truth": ["trav_lv"], "cs_truth": ["gord"]}.get(id, [])

# ---------------------------------------------------------------- 形：ぬしから霧がほどける → 表の絵（→ ブライトの声）

static func after(r: String, p: Array) -> Array:
	return _fall(r, p) + front(r)

## 第2部：痕跡に残った記憶の断片に触れる（表の絵 → 回転して裏の真相 → いま）。
static func memory(r: String) -> Array:
	var id: String = LightMemory.CLUES[r][1]
	return [
		["walk", "hero", id, 40.0], ["face", "hero", id], ["zoom&", 2.0, 0.9], ["cam&", id, 0.9], ["ember", id, 0.6, true], ["pose", "hero", "reach"], ["light", "hero", 40], ["wait", 0.6], ["ember", id, 1.0], ["sfx", "seal", -4.0], ["light", id, 60], ["flow", id, "hero", GOLD, 50], ["wait", 0.9], ["bgm", "lullaby"], ["wait", 0.5],
		["say", "", LINES[r + "_thing"]], ["pose", "hero", ""], ["sfx", "flash", -6.0], ["fx", "beam", id], ["flash", 0.35],
		picture(r), ["title&", "塔の目が 見た %s" % PLACE[r], 2.0], ["wait", 0.5],
	] + short_front(r) + [["say", "eye", LINES[r + "_eye"]], ["f_turn", BACK]] + back(r) + now(r)

## 倒れたぬしから黒い霧がほどけ、記憶の断片が浮かぶ（その場）。
static func _fall(r: String, p: Array) -> Array:
	var look: String = LOOK[r]
	return [
		["bgm", ""], ["spawn", "lord", look, "boss", S], ["pose", "lord", "kneel"], ["face", "lord", "hero"], ["face", "hero", "boss"], ["cam", "boss", 0.8],
		["shiver", "lord", 1.8], ["grains", "boss", DARK, 60, 30.0, 50.0, 2.4], ["sfx", "seal", -8.0], ["wait", 0.5], ["say", "", p[0]],
		["sfx", "flash", -6.0], ["fx", "beam", "boss"], ["emote&", "hero", "!"], ["say", "", p[1]],
	]

## 塔の目が見た絵の舞台。立体になっても絵の中の人は同じ場所に立ち、見えない所（unseen）にいた物だけが新しく見える。
static func picture(r: String) -> Array:
	var t := tale(r)
	var hidden: Dictionary = t.hidden()
	var actors: Dictionary = t.people()
	actors.merge(hidden)
	var st := {"actors": actors}
	st.merge(t.stage())
	return _flat(r, st, hidden.keys())

static func _flat(r: String, st: Dictionary, solid: Array) -> Array:
	st.merge({"angle": 0.0, "bgm": "mist", "flat": {"lens": 1.0, "tint": 0.9, "solid": solid, "unseen": [unseen(r)], "carpet": [8, 9]}})
	return ["stage", st]

## 表（第1部：過去の青年の優しい断片 → 塔の目が見た表面的な絵）。ネタバレなし。
static func front(r: String) -> Array:
	var t := tale(r)
	var out: Array = [_flat(r, t.echo_stage(), []), ["title&", "遠い日の 断片――%s" % PLACE[r], 2.2], ["wait", 0.5]] + t.echo()
	out.append_array([picture(r), ["title&", "塔の目が 見た %s" % PLACE[r], 2.2], ["wait", 0.5]])
	return out + t.front() + [["say", "eye", LINES[r + "_eye"]]]

## 表のみじかい形（memory と StoryEnding で使用）。
static func short_front(r: String) -> Array:
	return tale(r).short_front()

## 裏（第2部：忘却の病・美徳の選別・闇の騎士の加担・本物の勇者の足跡）。
static func back(r: String) -> Array:
	return tale(r).back()

static func now(r: String) -> Array:
	return tale(r).now()
