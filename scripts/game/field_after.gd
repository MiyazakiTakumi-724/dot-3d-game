class_name FieldAfter
extends RefCounted
## クリアのあとの遊び（2026-12-24）【提案】。docs/superpowers/specs/2026-12-24-volume-push.md 3章・4章。
## 周回（つづきの周）・ボスとの再戦・難しい難易度で敵を丈夫に・実績の知らせ。Field から状態 f を渡して動かす。

const CYCLE := "@cycle"          ## たき火の画面の行の id
const REMATCH := "@rematch:"     ## このあとにボスの名前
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
	for g in BossKind.DATA:
		if run.is_boss_defeated(g) and areas.has(g):
			out.append([REMATCH + str(g), "再戦：%s" % g])
	return out

## たき火の画面で選ばれた行が、ここの行なら行う。したら true。
static func chosen(f, id: String) -> bool:
	if id == CYCLE:
		f._cycle_asked = true
		f.dialogue.open_choice("%d周目：敵が強くなり、ぬしや宝箱が 元に戻る。\nレベル・持ち物・記憶のかけらは 残る。" % (f.run.cycle + 2), CYCLE_CHOICES, true)
		f.player.controllable = false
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
	f.notice("%d周目が はじまった\n魔物たちが 強くなっている" % (f.run.cycle + 1), 5.0)

static func start_rematch(f, g: String) -> bool:
	var id: String = boss_areas(f.world).get(g, "")
	if id == "" or not f.run.can_start_cycle() or not f.run.is_boss_defeated(g):
		return false
	var a: AreaDef = f.world.area(id)
	var ex: ExitDef = a.exits[0]
	var cells := ex.cells(a.size())
	f._rematch = g
	f._rematch_time = 0.0
	Sfx.play("teleport")
	f._start_switch({"area": id, "cell": cells[cells.size() / 2] - ex.outward() * 2})
	return true

## 今、置くボスか（倒していないか、再戦の相手）。
static func should_spawn(f, g: String) -> bool:
	return not f.run.is_boss_defeated(g) or f._rematch == g

static func boss_power(f) -> int:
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
	var mat: String = BossKind.drops(g)[0][0]
	f._drop_loot(cell, [[mat, 1], [ItemCatalog.MONEY, REMATCH_MONEY]])
	f.camera.shake(4.0)
	f.notice("%sに もう一度 勝った！\n%d秒%s" % [g, ceili(f._rematch_time), "　最短！" if new_best else "（最短 %d秒）" % ceili(best)], 5.0)
	f.autosave()

## 難しいでは、敵とボスの体力が多い（置いたときに決まる）。
static func toughen(f, w: EnemyWalker) -> void:
	if f.settings.difficulty == GameSettings.HARD:
		w.max_hp = roundi(w.max_hp * HARD_HP)
		w.hp = w.max_hp

static func step(f, delta: float) -> void:
	if f._rematch != "":
		f._rematch_time += delta
	f._achieve_clock += delta
	if f._achieve_clock < CHECK:
		return
	f._achieve_clock = 0.0
	var got: Array = f.achievements.check(f.run)
	if got.is_empty():
		return
	for a in got:
		f.hud.toast("実績　%s" % a[1], a[2])
		SteamBridge.unlock(a[0])
	Sfx.play("level_up", null, -10.0)
	if f._real_run():
		f.achievements.save_file()
