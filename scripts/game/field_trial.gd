class_name FieldTrial
extends RefCounted
## 試練の階段（Trial）を画面の中で動かす（2026-12-24）。Field から状態 f を渡して動かす。
## 町の門・始める階を選ぶ・階を作って移る・敵をすべて倒したら加護を選ぶ・次の階への光・倒れたら門の前へ戻る。
## 挑戦の中身は f.trial（Trial。していなければ null）、今の階は f.trial_floor（TrialFloor）。

const CLEAR_WAIT := 0.9      ## 最後の敵を倒してから、加護を選ぶ画面が出るまで
const RESULT_SECONDS := 5.0

const LEAVE_CHOICES := ["つづける", "町へ もどる"]

## 町の門（人を置く前に呼ぶ）。
static func place_gate(f) -> void:
	if f.area.id != Trial.GATE_AREA:
		return
	f.map.set_blocker(Trial.GATE, HeightMap.Blocker.NPC)
	f._marker(Trial.GATE, Props.trial_gate(), 1)
	f._home_lights.append([HeightMap.cell_center(Trial.GATE), f.map.get_height(Trial.GATE) * StackSprite.LEVEL_PX + 14.0, 44.0, 0.6, 0.5])

## 浮いている敵に届く武器（弓か杖）を持っているか。
static func shoots(f) -> bool:
	var eq: Equipment = f.run.inventory.equipment
	return eq.effective(Equipment.Slot.STAFF) > 0 or eq.effective(Equipment.Slot.BOW) > 0

# ---------------------------------------------------------------- 始める・次の階・終わる

## F：門から入る・光に触れて次の階へ・入口から町へ戻る。したら true。
static func try_use(f) -> bool:
	if f.area_state.result != AreaState.Result.PLAYING or f.is_switching():
		return false
	var c: Vector2i = f.player.mover.cell()
	if Trial.near_gate(f.area.id, c):
		ask_start(f)
		return true
	if f.trial == null:
		return false
	if at_goal(f):
		next(f)
		return true
	if at_start(f):
		_ask(f, "leave", "ここで やめて 町へ もどる？\n上った階は、記録に のこる。", LEAVE_CHOICES)
		return true
	return false

static func at_goal(f) -> bool:
	return f.trial != null and f.trial.cleared and f.trial.picks == 0 and _near(f, f.trial_floor.goal)

static func at_start(f) -> bool:
	return f.trial != null and f.player.mover.cell() == f.trial_floor.start

static func _near(f, at: Vector2i) -> bool:
	var d: Vector2i = (f.player.mover.cell() - at).abs()
	return maxi(d.x, d.y) <= 1

static func _ask(f, what: String, prompt: String, choices: Array) -> void:
	f._trial_ask = what
	f.player.controllable = false
	f.dialogue.open_choice(prompt, choices, true, 0.72)

static func ask_start(f) -> void:
	var best: int = f.run.feat(Trial.BEST)
	var opts: Array = []
	for n in shown_starts(best):
		opts.append("%d階から%s" % [n, "　（加護 %dつ）" % ((n - 1) / Trial.BOSS_EVERY * Trial.SKIP_PICKS) if n > 1 else ""])
	opts.append("やめておく")
	var text := "試練の階段に いどむ？\n倒れても、お金は減らない。"
	if best > 0:
		text = "試練の階段　これまでの記録：%d階\n倒れても、お金は減らない。" % best
	_ask(f, "start", text, opts)

## 選べる始めの階（多いと画面に入らないので、上の方から3つと1階）。
static func shown_starts(best: int) -> Array[int]:
	var all := Trial.starts(best)
	if all.size() <= 4:
		return all
	var out: Array[int] = [1]
	out.append_array(all.slice(all.size() - 3))
	return out

## 選ぶ画面で決めた。
static func chosen(f, i: int) -> void:
	var what: String = f._trial_ask
	f._trial_ask = ""
	match what:
		"start":
			var list := shown_starts(f.run.feat(Trial.BEST))
			if i < list.size():
				begin(f, list[i], randi())
		"leave":
			if i == 1:
				leave(f)
		"boon":
			_take_boon(f, i)

static func begin(f, at: int, a_seed: int) -> void:
	f.trial = Trial.begin(at, f.run.feat(Trial.BEST), a_seed)
	f.run.add_feat("trial_runs")
	Sfx.play("seal")
	go(f, at)
	if f.run.feat("trial_runs") <= 2:
		f._trial_hint = true

## n 階へ移る。
static func go(f, n: int) -> void:
	var t: Trial = f.trial
	var fl := _ready_floor(f, n)
	t.floor_no = n
	t.cleared = false
	t.law = t.law_for(n, shoots(f), fl.layout)
	f.trial_floor = fl
	fl.area.title = floor_title(t, fl)
	fl.area.air = Trial.air_of(n, t.law, fl.area.theme)
	f._start_switch({"area": fl.area.id, "cell": fl.start})

## 画面の確認のために、その階へすぐ入る（--trial=<階>）。
static func show_floor(f, n: int) -> void:
	f.trial = Trial.begin(1, 0, 5)
	go(f, n)
	f.enter_area(f.trial_floor.area.id, f.trial_floor.start)
	f._switch_phase = 0
	f._fade.color.a = 0.0
	f._area_root.process_mode = Node.PROCESS_MODE_INHERIT
	f.player.controllable = true

static func floor_title(t: Trial, fl: TrialFloor) -> String:
	var text := "%d階" % t.floor_no
	if not fl.area.bosses.is_empty():
		text += "　ぬしの まぼろし"
	elif Trial.is_elite_floor(t.floor_no):
		text += "　二つ名の魔物"
	elif t.law != "":
		text += "　%s\n%s" % [Trial.LAWS[t.law][0], Trial.LAWS[t.law][1]]
	return text

## 階を作って世界に足す（次の階は、模型を先に作れるよう早めに作っておく）。
static func _ready_floor(f, n: int) -> TrialFloor:
	if f._trial_next.has(n):
		return f._trial_next[n]
	var defeated: Array = BossKind.DATA.keys().filter(func(b): return f.run.is_boss_defeated(b) or f.run.cycle > 0)
	var fl: TrialFloor = f.trial.make_floor(n, shoots(f), defeated)
	f._trial_next[n] = fl
	f.world.add_hidden(fl.area)
	return fl

static func next(f) -> void:
	Sfx.play("teleport")
	go(f, f.trial.floor_no + 1)

static func leave(f) -> void:
	f._start_switch({"area": Trial.GATE_AREA, "cell": Trial.step_cell()})

## エリアに入るとき（enter_area のはじめ）：試練の外へ出たら、挑戦はおわり。
static func on_enter(f, id: String) -> void:
	if f.trial == null:
		return
	if not Trial.is_trial(id):
		var t: Trial = f.trial
		var top := t.floor_no if t.cleared else t.floor_no - 1
		f.trial = null
		f.trial_floor = null
		for n in f._trial_next:
			f.world.remove(Trial.area_id(n))
		f._trial_next.clear()
		if top >= t.from:
			f.notice("試練の階段　%d階まで 上った%s\n倒した魔物 %d" % [top, "！　新しい記録" if top > t.best_before else "（記録 %d階）" % f.run.feat(Trial.BEST), t.kills], RESULT_SECONDS, Notices.Kind.BAND)
		return
	for n in f._trial_next.keys():
		if n < f.trial.floor_no:  # 通りすぎた階は捨てる
			f.world.remove(Trial.area_id(n))
			f._trial_next.erase(n)

## 倒れたあとに戻る所。試練の中でなければ空。
static func back(f) -> Dictionary:
	return {"area": Trial.GATE_AREA, "cell": Trial.step_cell()} if f.trial != null else {}

# ---------------------------------------------------------------- 部屋

static func place(f) -> void:
	f._shrine_bridges.clear()
	f._shrine = {}
	f._trial_wait = CLEAR_WAIT
	f._trial_safe = f.trial_floor.start
	f._trial_beam = null
	var fl: TrialFloor = f.trial_floor
	for c in fl.lamps:
		f.map.set_blocker(c, HeightMap.Blocker.NPC)
		f._marker(c, Props.eye_lamp(), 1)
		f._home_lights.append([HeightMap.cell_center(c), f.map.get_height(c) * StackSprite.LEVEL_PX + 13.0, FieldShrine.LAMP_RADIUS * (0.55 if f.trial.law == "dark" else 1.0), 0.75, 0.6])
	f._marker(fl.start, Props.door_mat(), 0, false)
	var ring: StackSprite = f._marker(fl.goal, Props.warn_mark(9.0, 0), 0, false)
	ring.modulate = Color(0.45, 0.75, 1.0, 0.8)
	if not fl.tide.is_empty():
		FieldShrine._place_tide(f, {"tide": fl.tide})
	if f.trial.cleared:
		_show_beam(f)

static func _show_beam(f) -> void:
	var goal: Vector2i = f.trial_floor.goal
	f._trial_beam = f._marker(goal, Props.light_beam(Color(0.55, 0.85, 1.0)), 2, false)
	f._home_lights.append([HeightMap.cell_center(goal), f.map.get_height(goal) * StackSprite.LEVEL_PX + 12.0, 60.0, 0.9, 0.9])

## 敵を置いたあと：掟と二つ名を入れ、入口のそばには入らせない。
static func ready_enemies(f) -> void:
	if f.trial == null:
		return
	var keep := {}
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			keep[f.trial_floor.start + Vector2i(dx, dy)] = true
	for e in f.enemies:
		e.walker.forbidden = keep
		match f.trial.law:
			"gale":
				e.walker.haste *= 1.35
			"stone":
				e.walker.max_hp = roundi(e.walker.max_hp * 1.5)
				e.walker.hp = e.walker.max_hp
			"hunt":
				e.aware.hunt()
	for b in f.bosses:
		b.walker.forbidden = keep
	if Trial.is_elite_floor(f.trial.floor_no) and f.trial_floor.area.bosses.is_empty():
		for e in f.enemies:
			if Elite.can_be(e.kind):
				FieldElite.make(f, e, Elite.pick(f.trial.rng))
				break

static func left(f) -> int:
	var n := 0
	for e in f.enemies + f.bosses:
		if is_instance_valid(e) and e.walker.alive:
			n += 1
	return n

static func step(f, delta: float) -> void:
	if f.trial == null or f.trial_floor == null or not Trial.is_trial(f.area.id):
		return
	if f._shrine.has("tide"):
		FieldShrine._step_tide(f, delta)
	if f.is_switching() or f.area_state.result != AreaState.Result.PLAYING or f.player.hp <= 0:
		return
	var mv: PlayerMover = f.player.mover
	if not mv.fell and f._hook_pull.is_empty() and not f.map.is_pit(mv.cell()):
		f._trial_safe = mv.cell()
	if f.trial.cleared:
		if f.trial.picks > 0 and f._trial_ask == "":
			ask_boon(f)
		return
	if f.trial.picks > 0 and f._trial_ask == "":
		ask_boon(f)  # 途中の階から始めたときの、先にもらう加護
		return
	if left(f) > 0:
		f._trial_wait = CLEAR_WAIT
		if f._trial_hint and f._title_time <= 0.0:
			f._trial_hint = false
			f.notice("部屋の魔物を すべて倒すと\n奥に光がともり、次の階へ上れる", 4.0, Notices.Kind.BAND)
		return
	f._trial_wait -= delta
	if f._trial_wait <= 0.0:
		_clear(f)

static func _clear(f) -> void:
	var t: Trial = f.trial
	var n := t.floor_no
	var first: bool = t.clear(f.run)
	f.player.set_hp(mini(f.player.max_hp, f.player.hp + ceili(f.player.max_hp * Trial.HEAL_PER_FLOOR)))
	var got: Array = Trial.clear_reward(n)
	var extra: Array = Trial.first_reward(n) if first else []
	for r in got + extra:
		f.run.take_drop(r[0], r[1])
	for r in extra:
		f.hud.toast("はじめて %d階を こえた" % n, "%sを 手に入れた" % _named(r))
	f.trial_reward = got + extra
	_show_beam(f)
	f.shockwave(HeightMap.cell_center(f.trial_floor.goal), f.map.get_height(f.trial_floor.goal), 26.0, Color(0.6, 0.85, 1.0))
	Sfx.play("level_up")
	f.apply_stats()
	_ready_floor(f, n + 1)
	f._queue_warm()
	f.autosave()

static func _named(r: Array) -> String:
	return "%dG" % r[1] if r[0] == ItemCatalog.MONEY else ItemCatalog.label(r[0]) + (" ×%d" % r[1] if r[1] > 1 else "")

static func ask_boon(f) -> void:
	var t: Trial = f.trial
	var text := "記憶の加護を 1つ えらぶ"
	if t.cleared:
		text = "%d階を こえた！　%s\n%s" % [t.floor_no, "　".join(f.trial_reward.map(func(r): return _named(r))), text]
	if t.picks > 1:
		text += "　（あと %dつ）" % t.picks
	_ask(f, "boon", text, t.offer().map(func(b): return Trial.boon_text(b) + ("　×%d" % t.boon(b) if t.boon(b) > 0 else "")))

static func _take_boon(f, i: int) -> void:
	var t: Trial = f.trial
	if t == null or t.offers.is_empty():
		return
	var id: String = t.offers[clampi(i, 0, t.offers.size() - 1)]
	var hp_before: int = f.player.max_hp
	t.take(id)
	f.apply_stats()
	match id:
		"heal":
			f.player.set_hp(mini(f.player.max_hp, f.player.hp + ceili(f.player.max_hp * 0.5)))
		"hp":
			f.player.set_hp(mini(f.player.max_hp, f.player.hp + f.player.max_hp - hp_before))
	Sfx.play("skill")
	f._popup_text(f.player.mover.pos, f.player.mover.height + 3, Trial.BOONS[id][0], Color("ffe9a0"))

# ---------------------------------------------------------------- 戦いの間

static func on_kill(f) -> void:
	if f.trial == null:
		return
	f.trial.kills += 1
	heal(f, 3 * f.trial.boon("leech"))

static func heal(f, n: int) -> void:
	if n > 0 and f.player.hp > 0:
		f.player.set_hp(mini(f.player.max_hp, f.player.hp + n))

## 奈落に落ちた：いのちが減って、足場に戻る。戻れたら true。
static func rescue(f) -> bool:
	if f.trial == null or not f.player.mover.fell:
		return false
	var dmg := maxi(1, ceili(f.player.max_hp * Trial.FALL_HURT))
	Sfx.play("fall")
	f._cancel_hook()
	f.player.mover.place(f._trial_safe)
	if f.map.is_pit(f._trial_safe):
		f.player.mover.place(f.trial_floor.start)
	f._popup(f.player.mover.pos, f.player.mover.height, dmg, Color("ff6b6b"))
	f.camera.shake(2.0)
	f.player.clear_invulnerable()
	f.player.take_hit(dmg)
	return true

## 倒れたとき、よみがえりの加護があれば立ち上がる。
static func revive(f) -> bool:
	if f.trial == null or not f.trial.can_revive():
		return false
	f.trial.revives_used += 1
	f.player.set_hp(maxi(1, f.player.max_hp / 2))
	f.player.clear_invulnerable()
	f.player.anim.revive()
	f.player._dodge_invuln = 2.0
	f.flash_screen(0.4)
	f.shockwave(f.player.mover.pos, f.player.mover.height, 40.0, Color(1.0, 0.9, 0.55))
	f._popup_text(f.player.mover.pos, f.player.mover.height + 3, "よみがえりの加護！", Color("ffe9a0"))
	Sfx.play("level_up")
	return true

## ぬし の まぼろしを倒した（物語は進めない）。
static func boss_down(f, g: String, cell: Vector2i) -> void:
	f.trial.kills += 1
	f.run.add_feat("trial_boss")
	f._drop_loot(cell, [[ItemCatalog.MONEY, 100 + 10 * f.trial.floor_no], [BossKind.drops(g)[0][0], 1]])
	f.camera.shake(4.0)
	f.notice("%sの まぼろしが 消えた" % BossKind.title(g), 3.0, Notices.Kind.BAND)

# ---------------------------------------------------------------- 言葉

static func message(f) -> String:
	var c: Vector2i = f.player.mover.cell()
	if Trial.near_gate(f.area.id, c):
		var best: int = f.run.feat(Trial.BEST)
		return f._k("interact") + "：試練の階段に いどむ" + ("\n一番高く 上った階：%d階" % best if best > 0 else "")
	if f.trial == null:
		return ""
	if at_goal(f):
		return f._k("interact") + "：光に触れて %d階へ" % (f.trial.floor_no + 1)
	if at_start(f) and (f.trial.cleared or f.trial.floor_no == f.trial.from):
		return f._k("interact") + "：町へ もどる"
	return ""

static func death_text(f) -> String:
	return "試練は ここまで\n%d階まで 上った\n門の前へ もどる" % (f.trial.floor_no - 1)

## 画面の左上に出す行 [文字, 色]。
static func hud_lines(f) -> Array:
	if f.trial == null or f.trial_floor == null:
		return []
	var t: Trial = f.trial
	var out: Array = [[t.title(left(f)), Color("9fe0ff")]]
	if t.law != "" and not t.cleared:
		out.append([Trial.LAWS[t.law][0], Color("ffb98a")])
	var parts: Array[String] = []
	for b in Trial.BOONS:
		if t.boon(b) > 0 and b != "heal":
			parts.append("%s%d" % [Trial.BOONS[b][0].left(1), t.boon(b)])
	if not parts.is_empty():
		out.append(["加護 " + " ".join(parts), Color("ffe9a0")])
	return out
