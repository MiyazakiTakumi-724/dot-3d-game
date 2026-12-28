class_name StoryRegions
extends RefCounted
## 四つの地方の話の、共通の形（2026-12-26。中身は 2026-12-28 に作り直し、地方ごとのファイルに分けた）。どれも、十年前の一夜に落ちた光から始まる。
## 山岳 StoryMountain・草原 StorySnake・溶岩 StoryBell・廃城 StoryCastle。設計は docs/superpowers/specs/2026-12-28-boss-stories.md。
## ぬしを倒すと（after）、ぬけていく光の中に「塔の目が見た絵」がうつる。平らな2Dの絵（表）で、塔の目に見えるのは「だれが何をしたか」だけ。
## そのまま、ブライトの考えを聞く（StoryScenes の voice）。裏は まだ見えない（2026-12-26 夜のユーザーの決定）。
## 「こころ灯り」に目覚めたあと、ぬしの間の手前の、だれかが 大切にしたものの そばで使うと（memory）、遊ぶ人が絵の向きを変えて、
## うしろの立体の世界（裏）と、今のようすを見る。そのあと、その話の人に会うと、続きが動く（truth）。続きでは、遊ぶ人が自分の手で 1つだけ何かをする（go）。
## 塔の上の最後の場面（StoryEnding の true_prelude）でも、同じ絵（picture）と裏をもう一度使う。

const N := Vector2(0, -1)
const S := Vector2(0, 1)
const GOLD := StoryScenes.GOLD
const DARK := StoryScenes.DARK

const IDS := ["mt", "gr", "lv", "cs"]
const BOSS := {"mt": Story.GIANT, "gr": Story.SNAKE, "lv": Story.LAVA, "cs": Story.LORD}
const LOOK := {"mt": "giant", "gr": "snake", "lv": "magma", "cs": "roland"}
const PLACE := {"mt": "山", "gr": "草原", "lv": "町", "cs": "城"}
## 裏を見たあと、つたえる人
const TELL := {"mt": "山の旅人", "gr": "草原の旅人", "lv": "溶岩の旅人", "cs": "宿場のゴード"}
const BACK := PI * 0.86  ## うらが見える向き

static var LINES := _merged("LINES", {
	# 裏の話を、まだ知らない人に聞かせる（主人公は話さないので、地の文で。2026-12-26 夜の見直し）
	"told_trav": "見て きた ことを、\n旅人に 話した。",
	"told_gord": "見て きた ことを、\nゴードに 話した。",
})
static var NAMES := _merged("NAMES", {"eye": "塔の目"})

## その地方の話（LINES・NAMES・UNSEEN と、people・hidden・stage・front・short_front・back・now・truth を持つ）。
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
	var r := id.get_slice("_", 0)
	match id:
		"mt_tale": return StoryMountain.tale(pages)
		"lv_show": return StoryBell.show(StoryBell.SHOW)
		"lv_hide": return StoryBell.hide(StoryBell.HIDE)
	if id.ends_with("_truth"):
		return tale(r).truth(pages)
	return memory(r) if id.ends_with("_memory") else after(r, pages)

## その場に立つ人（場面の id → 町の人の id）。
static func people(id: String) -> Array:
	if id.ends_with("_memory"):
		return [LightMemory.CLUES[id.get_slice("_", 0)][1]]
	return {"mt_tale": ["trav_mt"], "mt_truth": ["trav_mt"], "gr_truth": ["trav_gr"], "lv_truth": ["trav_lv"], "lv_show": ["trav_lv"], "lv_hide": ["trav_lv"], "cs_truth": ["gord"]}.get(id, [])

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
## 塔の目に見えない所（unseen）は、絵では まっくら。立体になると、そこに いた人や物（hidden）が 見える。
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

## 表（塔の目が見た絵。2D）
static func front(r: String) -> Array:
	var title := ["title&", "塔の目が 見た %s（十年前）" % PLACE[r], 2.6]
	var out: Array = [picture(r), title, ["wait", 0.6]]
	if r == "mt":  # 山岳だけは、くさりの前の昼（人と友だちだった所）から
		out = [_flat(r, StoryMountain.friends_stage(), []), title, ["wait", 0.6]] + StoryMountain.friends() + [picture(r), ["title&", "なん日か あと――", 2.0], ["wait", 0.6]]
	return out + tale(r).front() + [["say", "eye", LINES[r + "_eye"]]]

## 表のみじかい形：塔の目が見た、その一瞬（大切なものの記憶と、塔の上の最後の場面で使う）。
static func short_front(r: String) -> Array:
	return tale(r).short_front()

## 裏（灯りの瞳で見た世界。立体）
static func back(r: String) -> Array:
	return tale(r).back()

static func now(r: String) -> Array:
	return tale(r).now()

# ---------------------------------------------------------------- 溶岩の旅人に、話すか だまっているか

const LV_CHOICE := "旅人に――"
const LV_CHOICES := StoryBell.CHOICES
const LV_CHOICE_IDS := ["show", "hide"]
const LV_FLAG := "lv_gate"
