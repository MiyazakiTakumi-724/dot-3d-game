class_name FieldAfter
extends RefCounted
## クリアのあとの遊び（2026-12-24）【提案】。docs/superpowers/specs/2026-12-24-volume-push.md 3章・4章。
## 周回（つづきの周）・ボスとの再戦・難しい難易度で敵を丈夫に・実績の知らせ。Field から状態 f を渡して動かす。

const CYCLE := "@cycle"          ## たき火の画面の行の id
const REMATCH := "@rematch:"     ## このあとにボスの名前
const RUSH := "@rush"            ## ぬしの連戦（2026-12-24、BossRush）
const RUSH_MIN := 3              ## 連戦は、この数の ぬしを倒していれば出す
const CYCLE_CHOICES := ["次の周を はじめる", "やめておく"]
const HARD_HP := 1.25
const REMATCH_POWER := 3         ## 再戦のボスは、この数だけ多く倒したときと同じ強さ
const REMATCH_MONEY := 200
const CHECK := 1.0               ## 実績を確かめる間（秒）

## ボスのいるエリア（ボスの名前 → エリアの id）。
static func boss_areas(world: WorldMap) -> Dictionary:
	var out := {}
	for id in world.ids():
		for b in world.area(id).bosses:
			out[BossKind.group(b[1])] = id
	return out

## たき火の画面に足す行 [id, 文字]。クリアしていなければ空。
static func menu_rows(run: RunState, world: WorldMap) -> Array:
	var out := []
	if not run.can_start_cycle():
		return out
	out.append([CYCLE, "★ %d周目を はじめる" % (run.cycle + 2)])
	var areas := boss_areas(world)
	var rush := BossRush.of(run, areas)
	if rush.list.size() >= RUSH_MIN:
		out.append([RUSH, "★ ぬしの連戦（%d体）" % rush.list.size()])
	for g in BossKind.DATA:
		if run.is_boss_defeated(g) and areas.has(g):
			out.append([REMATCH + str(g), "再戦：%s" % BossKind.title(g, true)])
	return out

## たき火の画面で選ばれた行が、ここの行なら行う。したら true。
static func chosen(f, id: String) -> bool:
	if id == CYCLE:
		f._cycle_asked = true
		f.dialogue.open_choice("%d周目：敵が強くなり、ぬしや宝箱が 元に戻る。\nレベル・持ち物・記憶のかけらは 残る。" % (f.run.cycle + 2), CYCLE_CHOICES, true)
		f.player.controllable = false
		return true
	if id == RUSH:
		start_rush(f)
		return true
	if id.begins_with(REMATCH):
		start_rematch(f, id.trim_prefix(REMATCH))
		return true
	return false

static func cycle_chosen(f, i: int) -> void:
	f._cycle_asked = false
	if i != 0 or not f.run.can_start_cycle():
		return
	var info: Dictionary = Continent.load_map(f.world.area(Continent.START_AREA))[1]
	f.run.start_cycle(Continent.START_AREA, info["checkpoint"])
	f._reset_session()
	f.enter_area(Continent.START_AREA, f.run.respawn_cell())
	f._after_load()
	f.autosave()
	Sfx.play("level_up")
	f.notice("%d周目が はじまった\n魔物たちが 強くなっている" % (f.run.cycle + 1), 5.0, Notices.Kind.BAND)

static func start_rematch(f, g: String) -> bool:
	var id: String = boss_areas(f.world).get(g, "")
	if id == "" or not f.run.can_start_cycle() or not f.run.is_boss_defeated(g):
		return false
	var a: AreaDef = f.world.area(id)
	var ex: ExitDef = a.exits[0]
	var cells := ex.cells(a.size())
	f._rematch = g
	f._rematch_time = 0.0
	f._rematch_safe = true
	Sfx.play("teleport")
	f._start_switch({"area": id, "cell": cells[cells.size() / 2] - ex.outward() * 2})
	return true

# ---------------------------------------------------------------- ぬしの連戦（2026-12-24）

static func start_rush(f) -> bool:
	var rush := BossRush.of(f.run, boss_areas(f.world))
	if rush.list.is_empty() or not start_rematch(f, rush.list[0]):
		return false
	f._rush = rush
	f.notice("ぬしの連戦　%d体\n1体倒すごとに いのちが少し戻る" % rush.list.size(), 4.0, Notices.Kind.BAND)
	return true

## エリアに入るとき：再戦の ぬしの間でなければ、再戦も連戦もおわり（逃げた・倒れた）。
static func on_enter(f, id: String) -> void:
	if f._rematch != "" and boss_areas(f.world).get(f._rematch, "") != id:
		f._rematch = ""
	if f._rush != null and f._rematch == "":
		var rush: BossRush = f._rush
		f._rush = null
		if not rush.finished():
			f.notice("ぬしの連戦は ここまで\n%d体に 勝った（記録 %d体）" % [rush.won, f.run.feat(BossRush.BEST_COUNT)], 4.0, Notices.Kind.BAND)

static func _rush_won(f, g: String, best_text: String) -> void:
	var rush: BossRush = f._rush
	var got := rush.win(f.run, f._rematch_time, f.settings.difficulty == GameSettings.HARD)
	f.player.set_hp(mini(f.player.max_hp, f.player.hp + ceili(f.player.max_hp * BossRush.HEAL)))
	f.mana.value = f.mana.max_value
	f.apply_stats()
	if rush.finished():
		f._rush = null
		f.shockwave(f.player.mover.pos, f.player.mover.height, 60.0, Color(1.0, 0.9, 0.55))
		Sfx.play("level_up")
		f.notice("%d体の ぬしに 勝ちぬいた！\n%s　%s" % [rush.list.size(), Stars._time(ceili(rush.time)), "　".join(got.map(func(p): return FieldTrial._named(p)))], 6.0, Notices.Kind.BAND)
	else:
		f.notice("%sに 勝った！　%s\nつぎは　%s" % [BossKind.given(g, true), best_text, BossKind.title(rush.current(), true)], BossRush.WAIT, Notices.Kind.BAND)

static func _step_rush(f, delta: float) -> void:
	if f._rush == null or f._rush.wait <= 0.0 or f.is_switching() or f.player.hp <= 0:
		return
	f._rush.wait -= delta
	if f._rush.wait <= 0.0:
		start_rematch(f, f._rush.current())

## 今、置くボスか（倒していないか、再戦の相手）。
static func should_spawn(f, g: String) -> bool:
	return not f.run.is_boss_defeated(g) or f._rematch == g or f.trial != null

static func boss_power(f) -> int:
	if f.trial != null:
		return maxi(0, Trial.level(f.trial.floor_no) - 2)
	return f.run.boss_power() + (REMATCH_POWER if f._rematch != "" else 0)

## 再戦のボスを倒した。物語は進めず、お礼と時間だけ。
static func rematch_won(f, g: String, cell: Vector2i) -> void:
	f._rematch = ""
	f.run.add_feat("rematch")
	var key: String = RunState.REMATCH_BEST + g
	var best := float(f.run.flags.get(key, 0.0))
	var new_best: bool = best <= 0.0 or f._rematch_time < best
	if new_best:
		f.run.flags[key] = f._rematch_time
	if f._rematch_safe:
		f.run.feats[Stars.boss_safe(g)] = 1
	f.camera.shake(4.0)
	var best_text := "%d秒%s%s" % [ceili(f._rematch_time), "　最短！" if new_best else "（最短 %d秒）" % ceili(best), "　無傷！" if f._rematch_safe else ""]
	if f._rush != null:
		_rush_won(f, g, best_text)
		f.autosave()
		return
	var mat: String = BossKind.drops(g)[0][0]
	f._drop_loot(cell, [[mat, 1], [ItemCatalog.MONEY, REMATCH_MONEY]])
	f.notice("%sに もう一度 勝った！　%s\n%s" % [BossKind.given(g, true), Stars.text(Stars.boss(f.run, g)), best_text], 5.0, Notices.Kind.BAND)
	f.autosave()

## 難しいでは、敵とボスの体力が多い（置いたときに決まる）。
static func toughen(f, w: EnemyWalker) -> void:
	if f.settings.difficulty == GameSettings.HARD:
		w.max_hp = roundi(w.max_hp * HARD_HP)
		w.hp = w.max_hp

static func step(f, delta: float) -> void:
	if f._rematch != "":
		f._rematch_time += delta
	_step_rush(f, delta)
	f._achieve_clock += delta
	if f._achieve_clock < CHECK:
		return
	f._achieve_clock = 0.0
	if StoryPending.group(f.run.flags) != "":  # ボスのあとの場面を見終えるまで待つ（かけら不足エンドなら、ブライトは倒していないことになる）
		return
	FieldStars.claim(f)
	var got: Array = f.achievements.check(f.run)
	if got.is_empty():
		return
	for a in got:
		f.hud.toast("実績　%s" % a[1], a[2])
		SteamBridge.unlock(a[0])
	Sfx.play("level_up", null, -10.0)
	if f._real_run():
		f.achievements.save_file()
