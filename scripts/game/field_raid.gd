class_name FieldRaid
extends RefCounted
## 町への襲撃（TownRaid）を画面の中で動かす（2027-01-02）。Field から状態 f を渡して動かす。
## 町へ戻る → 夕食の場面 → 戦い（町の人は家の中。ハナとおばあさんだけが外にいる）→ 守りきったらあとの場面。
## 戦いの間は、町を出る・休む・買い物・帰りの羽は使えない。やられても、守りきれなくても、戦いのはじめから。

const BITE := 0.9  ## そばの魔物が、ふたりにおそいかかる間（秒）
const REWARD_MONEY := 200
const REWARD_ITEM := ["potion_m", 2]
const CHEERS := ["勇者様、がんばれ！", "ひとりじゃ、ないよ！", "ばあちゃん、手、はなさないで！", "もうちょっとだよ！"]

## ふたりの頭の上のゲージと、画面の外にいる魔物・ふたりの方向の印。
class Marks extends Node2D:
	var f
	const EDGE := Rect2(10, 26, 300, 118)
	func _process(_delta: float) -> void:
		queue_redraw()
	func _draw() -> void:
		if f == null or f.raid == null or FieldScenes.playing(f) or f.camera == null:
			return
		var mid := (HeightMap.cell_center(TownRaid.HANA) + HeightMap.cell_center(TownRaid.GRANNY)) / 2.0
		var at: Vector2 = (f.camera.world_to_screen(mid, f.map.get_height(TownRaid.HANA) * StackSprite.LEVEL_PX + 30.0)).round()
		var r: float = f.raid.rate()
		var col := Color("7cf5a0") if r > 0.5 else (Color("ffd54a") if r > 0.25 else Color("ff5a4a"))
		if EDGE.has_point(at):
			draw_rect(Rect2(at - Vector2(19, 3), Vector2(38, 6)), Color(0.06, 0.05, 0.08, 0.9))
			draw_rect(Rect2(at - Vector2(18, 2), Vector2(roundf(36.0 * r), 4)), col)
		else:
			_arrow(at, col, 5.0)
		for e in f.enemies:
			if is_instance_valid(e) and e.walker.alive:
				var p: Vector2 = f.camera.world_to_screen(e.walker.pos, e.walker.height * StackSprite.LEVEL_PX + 8.0)
				if not EDGE.has_point(p):
					_arrow(p, Color("ff5a4a"), 3.5)
	## 画面のはしに、そちらを向いた三角を出す。
	func _arrow(to: Vector2, col: Color, r: float) -> void:
		var c := to.clamp(EDGE.position, EDGE.end)
		var d := (to - EDGE.get_center()).normalized()
		var n := d.orthogonal()
		draw_colored_polygon(PackedVector2Array([c + d * (r + 2.0), c - d * r + n * (r + 1.0), c - d * r - n * (r + 1.0)]), Color(0.06, 0.05, 0.08, 0.9))
		draw_colored_polygon(PackedVector2Array([c + d * r, c - d * (r - 1.5) + n * (r - 0.5), c - d * (r - 1.5) - n * (r - 0.5)]), col)

## 町にいて、起きるときなら始める（FieldScenes.step から）。始めたら true。
static func begin(f) -> bool:
	if f.raid != null or f.area.id != TownRaid.AREA or not TownRaid.due(f.run):
		return false
	f._title_time = 0.0
	if f._campfire_cell.x >= 0:
		f.run.set_checkpoint(TownRaid.AREA, f._campfire_cell)  # やめても、続きはこの町から
	if f.run.flags.get(StoryScenes.seen_flag("raid_dinner"), false):
		restart(f)
		return true
	var soup: bool = not f.run.flags.get(StoryScenes.seen_flag("mina_ask:1"), false)
	f.run.flags[StoryScenes.seen_flag("raid_dinner")] = true
	f.run.flags[StoryScenes.seen_flag("mina_ask:1")] = true
	FieldScenes.play(f, "raid_dinner", {"soup": soup}, func(): restart(f))
	return true

## 戦いのはじめから（場面のあと・やり直し）。
static func restart(f, raid: TownRaid = null) -> void:
	f.raid = raid if raid != null else TownRaid.new()
	f.enter_area(TownRaid.AREA, TownRaid.START)
	f.player.set_hp(f.player.max_hp)
	f._title_time = 0.0
	f.notice("ハナとおばあさんを守れ", 3.0, Notices.Kind.BAND)

## 戦いの間か（F で話す・休む・門を開けるなどを止める）。
static func busy(f) -> bool:
	return f.raid != null

static func refuse(f) -> void:
	f.notice("……今は、それどころじゃない", 1.5)

## エリアを作ったとき（enter_area の最後）：ふたりを置いて、夕方の空気にする。
static func place(f) -> void:
	if f.raid == null:
		return
	if f.area.id != TownRaid.AREA:
		f.raid = null
		return
	f.atmosphere.set_theme("dusk")
	f._raid_folk = []
	for who in [["child", TownRaid.HANA], ["granny", TownRaid.GRANNY]]:
		f.map.set_blocker(who[1], HeightMap.Blocker.NPC)
		var n: StackSprite = f._marker(who[1], FieldStory.person_model(who[0]), 1)
		f._keepers.append([n, FolkAnim.new(who[0], hash(who[0]))])
		f._raid_folk.append(n)
	var marks := Marks.new()
	marks.f = f
	marks.z_index = 3900
	f._area_root.add_child(marks)
	f._raid_bite = 0.0

static func _foes(f) -> Array:
	return f.enemies.filter(func(e): return is_instance_valid(e) and e.walker.alive)

static func step(f, delta: float) -> void:
	if f.raid == null or f.area_state.result != AreaState.Result.PLAYING or FieldScenes.playing(f):
		return
	var raid: TownRaid = f.raid
	var foes := _foes(f)
	var was := raid.wave
	for foe in raid.step(delta, foes.size()):
		_spawn(f, foe)
	if raid.wave != was:
		f.notice(TownRaid.WAVES[raid.wave]["say"], 2.5, Notices.Kind.BAND)
		Sfx.play("growl", null, -4.0)
		if was >= 0 and f.player.hp < f.player.max_hp:
			f.player.set_hp(mini(f.player.max_hp, f.player.hp + ceili(f.player.max_hp * TownRaid.MEDICINE)))
			f._popup_text(f.player.mover.pos, f.player.mover.height + 2, "ミナの薬", Color("9af08a"))
			Sfx.play("drink", null, -4.0)
		f._popup_text(HeightMap.cell_center(TownRaid.HANA), f.map.get_height(TownRaid.HANA) + 2, CHEERS[raid.wave % CHEERS.size()], Color("fff0c0"))
	var near := []
	for e: Enemy in _foes(f):
		if e.lure == Vector2.INF:  # 分かれたスライムにも付ける
			e.lure = HeightMap.cell_center(TownRaid.ring_cell(e.walker.pos, f.enemies.find(e)))
		if not e.aware.alert and e.stunned <= 0.0 and e.walker.pos.distance_to(_nearest(e.walker.pos)) <= TownRaid.REACH:
			near.append(e)
	raid.press(delta, near.size())
	f._raid_bite -= delta
	if not near.is_empty() and f._raid_bite <= 0.0:
		f._raid_bite = BITE
		for e: Enemy in near:
			e._play_atk("swing", 0.22, _nearest(e.walker.pos) - e.walker.pos)
		for n: StackSprite in f._raid_folk:
			n.hit_shake(0.3)
		Sfx.play("enemy_swing", HeightMap.cell_center(TownRaid.HANA), -4.0)
	if raid.lost():
		_fail(f)
	elif raid.won(_foes(f).size()):
		_win(f)

## ふたりのうち、近いほうの場所。
static func _nearest(p: Vector2) -> Vector2:
	var a := HeightMap.cell_center(TownRaid.HANA)
	var b := HeightMap.cell_center(TownRaid.GRANNY)
	return a if p.distance_to(a) <= p.distance_to(b) else b

static func _spawn(f, foe: Array) -> void:
	var cells: Array = TownRaid.GATES[foe[1]]
	var e: Enemy = f.spawn_minion(foe[0], HeightMap.cell_center(cells[f.enemies.size() % cells.size()]), false)
	if e != null:
		e.walker.forbidden = {}  # 町の入口から入ってくる

## ふたりが囲まれて動けなくなった：暗くして、戦いのはじめから。
static func _fail(f) -> void:
	f.raid = f.raid.again()
	f.notice("……守りきれなかった。\nもう一度だ", 3.0, Notices.Kind.BAND)
	Sfx.play("die")
	f._start_switch({"area": TownRaid.AREA, "cell": TownRaid.START})

## やられたあと（respawn）：戦いのはじめから。していなければ false。
static func back(f) -> bool:
	if f.raid == null:
		return false
	restart(f, f.raid.again())
	return true

static func _win(f) -> void:
	f.raid = null
	f.run.flags[TownRaid.DONE] = true
	f.run.flags[StoryScenes.seen_flag("raid_safe")] = true
	f.run.inventory.money += REWARD_MONEY
	f.run.inventory.add(REWARD_ITEM[0], REWARD_ITEM[1])
	f.autosave()
	FieldScenes.play(f, "raid_safe", {}, func():
		f.enter_area(TownRaid.AREA, TownRaid.START)
		f.player.set_hp(f.player.max_hp)
		f._title_time = 0.0
		f.notice("町の人から、お礼をもらった\n%dG　%s×%d" % [REWARD_MONEY, ItemCatalog.name_of(REWARD_ITEM[0]), REWARD_ITEM[1]], 4.0, Notices.Kind.BAND)
		f.autosave())
