class_name Hud
extends Control
## 遊んでいる間の画面の表示（2026-11-25 夜の設計 1章）。
## 左上：いのちのバー（赤）とマナのバー（青）と数、細い経験値のバー、レベル・お金・薬の残り・いまの目標・作りたい装備。
## 下の真ん中：手に持つ物の5つの箱（アイコンと番号。持っていない武器は暗い）。選んでいる物の名前は箱の上。
## 杖を持つと、使える魔法を小さな箱で並べ、待ち時間の間は箱が暗くなって残り秒を出す（マナが足りなければ赤い印）。
## 右上：方位（北が画面のどちらか。カメラを回すと一緒に回る。全体マップの上が北）。2026-11-25 夜の2回目の直しで足した。

const COMPASS_POS := Vector2(294, 24)  ## 2026-11-26：操作の説明を消したので、右上の角へ（いつも出す）
const COMPASS_RADIUS := 10.0

const BAR_POS := Vector2(15, 3)
const BAR_W := 72.0
const BAR_H := 5.0
const SLOT := 20.0
const SLOT_GAP := 3.0
const HOTBAR_Y := 154.0
const SPELL := 18.0

const HP_COLOR := Color("e04a4a")
const MANA_COLOR := Color("3a8ae8")
const EXP_COLOR := Color("e8c84a")
const BAR_BG := Color(0.08, 0.06, 0.08, 0.85)
const SLOT_BG := Color(0.07, 0.08, 0.11, 0.8)

## 魔法の箱の色
const SPELL_COLORS := {
	Magic.Spell.NULL_BOLT: Color("d8d8e8"),
	Magic.Spell.FIREBALL: Color("ff7a2a"),
	Magic.Spell.FIRE_PILLAR: Color("ff4a1a"),
	Magic.Spell.FIRE_RAIN: Color("ffb03a"),
	Magic.Spell.ICE_SHARD: Color("8ad8ff"),
	Magic.Spell.THUNDER: Color("fff04a"),
	Magic.Spell.HEAL: Color("7aff9a"),
}

var field: Node

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(320, 180)

## 右上の小さな知らせ（実績。2026-12-24）。[見出し, 説明] を1つずつ出す。
const TOAST_SECONDS := 4.0
var _toasts: Array = []
var _toast_t := 0.0

func toast(title: String, text: String) -> void:
	_toasts.append([title, text])
	if _toasts.size() == 1:
		_toast_t = TOAST_SECONDS

func _step_toast(delta: float) -> void:
	if not toast_on():
		return
	_toast_t -= delta
	if _toast_t <= 0.0:
		_toasts.pop_front()
		_toast_t = TOAST_SECONDS

func _draw_toast() -> void:
	if not toast_on():
		return
	var t: Array = _toasts[0]
	var w := maxf(_font().get_string_size(t[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x, _font().get_string_size(t[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x) + 22.0
	var out := clampf((TOAST_SECONDS - _toast_t) / 0.25, 0.0, 1.0) * clampf(_toast_t / 0.25, 0.0, 1.0)
	var at := Vector2(roundf(320.0 - (w + 4.0) * out), roundf(field.notices.column_y()))
	draw_rect(Rect2(at, Vector2(w, 27)), Color(0.07, 0.06, 0.09, 0.94))
	draw_rect(Rect2(at, Vector2(2, 27)), Color("ffd54a"))
	_text(at + Vector2(6, 11), "★", Color("ffd54a"))
	_text(at + Vector2(18, 11), t[0], Color("ffe9a0"))
	_text(at + Vector2(18, 23), t[1], Color(1, 1, 1, 0.8))

## 実績の知らせは幅が広いので、上の帯（Notices）が消えてから出す（2027-01-02。帯の下へよけると、主人公にかぶさる）。場面や会話の間も待つ。
func toast_on() -> bool:
	return not _toasts.is_empty() and (field == null or not field.notices_hidden() and field.notices.shown().is_empty())

## 実績の知らせが出ている間、下の札（Notices）をずらす高さ。
func toast_height() -> float:
	return 29.0 if toast_on() else 0.0

func _process(_delta: float) -> void:
	_step_toast(_delta / maxf(Engine.time_scale, 0.01))
	_step_goal(_delta / maxf(Engine.time_scale, 0.01))
	_deny_t = maxf(0.0, _deny_t - _delta / maxf(Engine.time_scale, 0.01))
	queue_redraw()

## 持っていない武器の箱を選ぼうとした（2026-11-29）。その箱を少しの間、赤く揺らす。
const DENY_SECONDS := 0.4
var _deny_slot := -1
var _deny_t := 0.0

func deny(i: int) -> void:
	_deny_slot = i
	_deny_t = DENY_SECONDS

## 揺れている箱のずれ（ゲームの座標のpx）。
func deny_offset(i: int) -> Vector2:
	if i != _deny_slot or _deny_t <= 0.0:
		return Vector2.ZERO
	return Vector2(roundf(sin(_deny_t * 60.0) * 2.0 * _deny_t / DENY_SECONDS), 0.0)

func _font() -> Font:
	return UiText.SMALL_FONT

func _text(pos: Vector2, text: String, color := Color.WHITE, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	var f := _font()
	draw_string_outline(f, pos, text, align, width, 10, 2, UiText.OUTLINE_COLOR)
	draw_string(f, pos, text, align, width, 10, color)

func _bar(pos: Vector2, w: float, h: float, rate: float, color: Color) -> void:
	draw_rect(Rect2(pos - Vector2.ONE, Vector2(w + 2, h + 2)), UiText.OUTLINE_COLOR)
	draw_rect(Rect2(pos, Vector2(w, h)), BAR_BG)
	if rate > 0.0:
		draw_rect(Rect2(pos, Vector2(maxf(1.0, w * clampf(rate, 0.0, 1.0)), h)), color)
		draw_rect(Rect2(pos, Vector2(maxf(1.0, w * clampf(rate, 0.0, 1.0)), 1)), color.lightened(0.35))

func _draw() -> void:
	if field == null or field.player == null:
		return
	_draw_status()
	_draw_elites()
	_draw_crouch()
	_draw_hotbar()
	Compass.draw_on(self, COMPASS_POS, north_dir(), COMPASS_RADIUS)
	_draw_toast()

## 二つ名の魔物の頭の上に、名前といのちのバーを出す（気づかれているか、そばにいるとき。2026-12-24）。
func _draw_elites() -> void:
	for e in field.enemies:
		if not is_instance_valid(e) or e.elite == "" or not e.walker.alive:
			continue
		if not e.aware.alert and e.walker.pos.distance_to(field.player.mover.pos) > 72.0:
			continue
		var at: Vector2 = field.camera.world_to_screen(e.walker.pos, e.walker.height * StackSprite.LEVEL_PX + 30.0)
		var c := Elite.color(e.elite)
		_bar((at + Vector2(-14, 0)).round(), 28.0, 2.0, float(e.walker.hp) / maxf(1.0, e.walker.max_hp), c)
		_text((at + Vector2(-50, -2)).round(), Elite.label(e.elite, e.kind), c.lightened(0.4), HORIZONTAL_ALIGNMENT_CENTER, 100)

## しゃがみ／回避ステップの残り時間と再使用ゲージを、足もとに細いバーで出す。
func _draw_crouch() -> void:
	var p: Player = field.player
	var at: Vector2 = field.camera.world_to_screen(p.mover.pos, p.mover.height * StackSprite.LEVEL_PX) + Vector2(-7, 5)
	var c: Crouch = p.crouch
	if p.can_dodge and (p._dodge_t > 0.0 or (p.dodge_cd > 0.0 and not (p.can_crouch and c.crouching))):
		_bar(at.round(), 14.0, 1.0, p.dodge_gauge(), Color("8ad8ff") if p._dodge_t > 0.0 else Color(0.55, 0.56, 0.62))
		return
	if not p.can_crouch or not (c.crouching or c.cooling()):
		return
	_bar(at.round(), 14.0, 1.0, c.gauge(), Color("8ad8ff") if c.crouching else Color(0.55, 0.56, 0.62))

## 北（全体マップの上、ワールドの y が減る向き）が、画面ではどちらか。
func north_dir() -> Vector2:
	return Vector2.UP.rotated(-field.camera.angle)

func _draw_status() -> void:
	var p: Player = field.player
	var run: RunState = field.run
	var mana: Mana = field.mana
	# いのち
	_heart(Vector2(4, 2))
	_bar(BAR_POS, BAR_W, BAR_H, float(p.hp) / maxf(1.0, p.max_hp), HP_COLOR)
	_text(BAR_POS + Vector2(BAR_W + 4, 7), "%d/%d" % [p.hp, p.max_hp])
	# マナ
	_drop(Vector2(4, 11))
	_bar(BAR_POS + Vector2(0, 9), BAR_W, BAR_H, mana.value / maxf(1.0, mana.max_value), MANA_COLOR)
	_text(BAR_POS + Vector2(BAR_W + 4, 16), "%d/%d" % [floori(mana.value), mana.max_value])
	# 経験値とレベル・お金
	var st := run.stats
	_bar(BAR_POS + Vector2(0, 18), BAR_W, 2, float(st.exp_in_level()) / maxf(1.0, st.exp_level_span()), EXP_COLOR)
	var line := "Lv%d　%dG" % [st.level, run.inventory.money]
	if st.points > 0:
		line += "　ポイント%d" % st.points
	_text(Vector2(4, 32), line)
	var buff_strs: Array[String] = []
	var buffs: Buffs = field.buffs
	for k in buffs.active():
		var bname: String = {"atk": "力", "def": "守", "speed": "速"}.get(k, str(k))
		buff_strs.append("%s%d" % [bname, ceili(buffs.remaining(k))])
	var y_extra := 42.0
	if not buff_strs.is_empty():
		_text(Vector2(4, y_extra), "　".join(buff_strs), Color("d8e0f0"))
		y_extra += 11.0
	for l in FieldTrial.hud_lines(field) + FieldStars.hud_lines(field):
		_text(Vector2(4, y_extra), l[0], l[1])
		y_extra += 11.0
	for l in goal_lines() if field.trial == null else []:
		_text(Vector2(4, y_extra), l[0], Color("9ae08a") if l[1] else Color("ffe9a0"))
		y_extra += 11.0
	_draw_story_goal(goal_top(y_extra - 6.0))

## いまの目標（StoryGoal）：暗い箱に「目標」と1〜2行。言葉が変わったときだけ左からすべって出て、数秒で引っこむ（2027-01-03）。
## いつでも、J キー（KeyBinds の goal）でもう一度出せる。
const GOAL_SECONDS := 5.0  ## 出ている時間
const GOAL_FLASH := 1.6    ## 出てすぐ、ふちが光る時間
const GOAL_SLIDE := 0.25   ## すべって出る・引っこむ時間
var _goal: Array[String] = []
var _goal_t := 0.0    ## 見せる残りの時間（見えている間だけ減る）
var _goal_k := 0.0    ## どこまで出ているか（0 画面の外〜1）
var _goal_low := 0.0  ## 帯が出ている間に J で出したとき、帯の下に置く高さ（ふつうは 0）

func story_goal() -> Array[String]:
	return StoryGoal.lines(field.run, field.area.id if field.area != null else "", field.raid != null)

## 目標を出せるところか。帯（大事な知らせ・エリアの名前）に重なるとき・会話や場面やメニューの間は出さない。
func shows_goal() -> bool:
	return not field.notices_hidden() and not field.modal_open() \
		and (field.notices.shown().is_empty() or _goal_low >= field.notices.band_bottom())

func goal_on() -> bool:
	return not _goal.is_empty() and _goal_t > 0.0 and shows_goal()

## 目標をもう一度見せる（J キー）。目標がなければ false。
func call_goal() -> bool:
	if story_goal().is_empty():
		return false
	_goal = story_goal()
	if not goal_on():
		_goal_low = field.notices.band_bottom()
	_goal_t = GOAL_SECONDS
	return true

## 忘れる：次に出せるとき、同じ言葉でももう一度見せる（冒険を始めたとき）。
func forget_goal() -> void:
	_goal = []
	_goal_t = 0.0
	_goal_k = 0.0
	_goal_low = 0.0

func _step_goal(delta: float) -> void:
	if field == null or field.area == null or field.in_title:
		return
	var now := story_goal()
	if now != _goal:
		_goal = now
		_goal_t = GOAL_SECONDS
	if goal_on():
		_goal_t = maxf(0.0, _goal_t - delta)
	_goal_k = move_toward(_goal_k, 1.0 if goal_on() else 0.0, delta / GOAL_SLIDE)
	if _goal_k <= 0.0:
		_goal_low = 0.0

## 箱の上の端。y は、ほかの行の下。
func goal_top(y: float) -> float:
	return maxf(y, _goal_low)

func _draw_story_goal(y: float) -> void:
	if _goal.is_empty() or _goal_k <= 0.0:
		return
	var again := "%s：もう一度見る" % KeyBinds.label("goal")
	var w := 28.0 + Notices.width_of(again, _font(), 10)
	for l in _goal:
		w = maxf(w, Notices.width_of(l, _font(), 10))
	var h := 15.0 + 11.0 * _goal.size()
	var at := Vector2(roundf(4.0 - (w + 20.0) * (1.0 - _goal_k)), y)
	var flash := GOAL_SECONDS - _goal_t < GOAL_FLASH and fmod(_goal_t, 0.4) > 0.2
	draw_rect(Rect2(at, Vector2(w + 12.0, h)), Color(0.07, 0.06, 0.09, 0.82))
	draw_rect(Rect2(at, Vector2(2, h)), Color.WHITE if flash else Color("ffd54a"))
	_text(at + Vector2(6, 11), "目標", Color("ffd54a"))
	_text(at + Vector2(34, 11), again, Color(1, 1, 1, 0.55))
	for i in _goal.size():
		_text(at + Vector2(6, 22 + 11 * i), _goal[i])

## 作りたい装備の目標（2026-12-24）：[文字, そろったか] の行。
func goal_lines() -> Array:
	var run: RunState = field.run
	var rows := run.goal_rows()
	if rows.is_empty():
		return []
	var out: Array = [["作る物：%s" % ItemCatalog.label(run.goal), run.goal_ready()]]
	if run.goal_ready():
		out.append(["　鍛冶屋で作れる！", true])
		return out
	for r in rows:
		out.append(["　%s %d/%d" % [ItemCatalog.name_of(r[0]), r[1], r[2]], r[1] >= r[2]])
	return out

func _heart(at: Vector2) -> void:
	for r in [Rect2(1, 1, 2, 2), Rect2(5, 1, 2, 2), Rect2(0, 2, 8, 3), Rect2(1, 5, 6, 1), Rect2(2, 6, 4, 1), Rect2(3, 7, 2, 1)]:
		draw_rect(Rect2(at + r.position, r.size), HP_COLOR)

func _drop(at: Vector2) -> void:
	for r in [Rect2(3, 0, 2, 2), Rect2(2, 2, 4, 2), Rect2(1, 4, 6, 3), Rect2(2, 7, 4, 1)]:
		draw_rect(Rect2(at + r.position, r.size), MANA_COLOR)

## 手に持つ物の箱の左上の位置（i は0始まり）
static func slot_pos(i: int) -> Vector2:
	var total := 5 * SLOT + 4 * SLOT_GAP
	return Vector2((320.0 - total) * 0.5 + i * (SLOT + SLOT_GAP), HOTBAR_Y)

func _draw_hotbar() -> void:
	var hb: Hotbar = field.hotbar
	for i in Hotbar.SLOTS.size():
		var item: Hotbar.Item = Hotbar.SLOTS[i]
		var info: Dictionary = field.hotbar_slot(item)
		var at := slot_pos(i) + deny_offset(i)
		var sel: bool = item == hb.selected
		var id: String = info.get("id", "")
		var frame := Color("f0e0a0") if sel else (ItemIcons.rank_color(id) if id != "" else Color("3a3f4a"))
		if i == _deny_slot and _deny_t > 0.0:
			frame = Color("ff6b6b")
		draw_rect(Rect2(at - Vector2.ONE, Vector2(SLOT + 2, SLOT + 2)), UiText.OUTLINE_COLOR)
		draw_rect(Rect2(at, Vector2(SLOT, SLOT)), Color(0.18, 0.2, 0.26, 0.92) if sel else SLOT_BG)
		draw_rect(Rect2(at, Vector2(SLOT, SLOT)), frame, false, 1.0)
		if sel:
			draw_rect(Rect2(at + Vector2.ONE, Vector2(SLOT - 2, SLOT - 2)), frame.darkened(0.3), false, 1.0)
		if id != "":
			draw_texture(ItemIcons.texture(id), at + Vector2(2, 2), Color.WHITE if info.get("ok", true) else Color(1, 1, 1, 0.35))
		var cd := float(info.get("cd", 0.0))
		var cd_max := float(info.get("cd_max", 0.0))
		if cd > 0.0 and cd_max > 0.0:
			var rate := clampf(cd / cd_max, 0.0, 1.0)
			draw_rect(Rect2(at, Vector2(SLOT, SLOT * rate)), Color(0, 0, 0, 0.7))
			_text(at + Vector2(0, int(SLOT / 2.0) + 4), str(ceili(cd)), Color("ffe080"), HORIZONTAL_ALIGNMENT_CENTER, SLOT)
		_text(at + Vector2(1, 8), str(i + 1), Color("c8d0e0") if not sel else Color.WHITE)
		if info.has("count"):
			_text(at + Vector2(0, SLOT + 1), str(info["count"]), Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, SLOT)
	# 選んでいる物の名前（箱の上）
	var cur: Dictionary = field.hotbar_slot(hb.selected)
	if hb.selected == Hotbar.Item.STAFF:
		_draw_spells()
	_text(Vector2(0, name_top() + 9.0), cur.get("name", ""), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 320)

## 選んでいる物の名前の上の端。お知らせの小さな枠（Notices）は、このすぐ上に出す。
func name_top() -> float:
	var spells: bool = field.hotbar.selected == Hotbar.Item.STAFF and not field.usable_spells().is_empty()
	return HOTBAR_Y - 12.0 - (SPELL + 5.0 if spells else 0.0)

## 杖の魔法の箱を並べる。
func _draw_spells() -> void:
	var list: Array = field.usable_spells()
	if list.is_empty():
		return
	var magic: Magic = field.magic
	var cur: int = field.current_spell()
	var total := list.size() * SPELL + (list.size() - 1) * 3.0
	var x0 := (320.0 - total) * 0.5
	var y := HOTBAR_Y - SPELL - 5.0
	for i in list.size():
		var sp: int = list[i]
		var at := Vector2(x0 + i * (SPELL + 3.0), y)
		var sel := sp == cur
		var cost := Magic.cost_of(sp, field.spell_cost_mult())
		var lack: bool = field.mana.value < cost
		draw_rect(Rect2(at - Vector2.ONE, Vector2(SPELL + 2, SPELL + 2)), UiText.OUTLINE_COLOR)
		draw_rect(Rect2(at, Vector2(SPELL, SPELL)), SLOT_BG)
		var c: Color = SPELL_COLORS.get(sp, Color.WHITE)
		var orb_c := Color(c, 0.45) if lack else c
		var orb_at := at + Vector2(SPELL * 0.5, 6.0)
		draw_circle(orb_at, 4.2, orb_c)
		draw_circle(orb_at - Vector2(1, 1), 1.6, orb_c.lightened(0.5))
		var left := magic.remaining(sp)
		if left > 0.0 and float(Magic.COOLDOWN.get(sp, 0.0)) > 0.0:
			var rate := left / float(Magic.COOLDOWN[sp])
			draw_rect(Rect2(at, Vector2(SPELL, SPELL * rate)), Color(0, 0, 0, 0.7))
			_text(at + Vector2(0, 12), str(ceili(left)), Color("ffe080"), HORIZONTAL_ALIGNMENT_CENTER, SPELL)
		else:
			_text(at + Vector2(0, SPELL - 1.0), str(cost), Color("ff6b6b") if lack else Color("9ae0ff"), HORIZONTAL_ALIGNMENT_CENTER, SPELL)
		var border := Color("f0e0a0") if sel else (Color("ff4a4a") if lack else Color("4a5060"))
		draw_rect(Rect2(at, Vector2(SPELL, SPELL)), border, false, 1.0)
