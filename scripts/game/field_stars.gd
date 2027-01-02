class_name FieldStars
extends RefCounted
## ★の挑戦（Stars）と地方の踏破率（Completion）を画面の中で動かす（2026-12-24）。Field から状態 f を渡して動かす。
## ダンジョンの時間と無傷・魔物の★の知らせ・ごほうびの受け取り・装い。

## ダンジョンの門から入った：時間と傷を数えはじめる。一度抜けたダンジョンは、仕掛けと敵を元に戻す。
static func start_dungeon(f, d: Dictionary) -> void:
	var key: String = d["key"]
	if Stars.dungeon(f.run, key)[0]:
		for i in (d["rooms"] as Array).size():
			var id := Shrine.room_id(key, i)
			f.roster.revive(id)
			for g in f.world.area(id).gimmicks:
				f.run.close_gimmick(g.id)
	f._dungeon_run = {"key": key, "time": 0.0, "safe": true}

## ダンジョンの外へ出た（抜けずに）：数えるのをやめる。
static func on_enter(f, id: String) -> void:
	if not f._dungeon_run.is_empty() and not Shrine.is_shrine(id):
		f._dungeon_run = {}

## 最後の光に触れた。記録を付けて、知らせる。
static func finish_dungeon(f, d: Dictionary) -> void:
	var run: RunState = f.run
	var key: String = d["key"]
	var before := Stars.dungeon(run, key)
	if run.feat(Shrine.feat(d)) == 0:
		run.add_feat(Shrine.feat(d))
	run.feats[Stars.dungeon_done(key)] = 1
	var r: Dictionary = f._dungeon_run
	f._dungeon_run = {}
	if r.is_empty():
		f.notice("%sを抜けた！" % d["name"], 3.0, Notices.Kind.BAND)
		return
	var t := maxi(1, ceili(r["time"]))
	var best := run.feat(Stars.dungeon_best(key))
	var new_best := best == 0 or t < best
	if new_best:
		run.feats[Stars.dungeon_best(key)] = t
	if r["safe"]:
		run.feats[Stars.dungeon_safe(key)] = 1
	var now := Stars.dungeon(run, key)
	var text := "%sを抜けた！　%s\n%s%s%s" % [d["name"], Stars.text(now), Stars._time(t),
		"（最短）" if new_best and best > 0 else "", "　無傷！" if r["safe"] else ""]
	if Stars.count(before) == 0:
		text += "　%s以内・無傷なら ★が増える" % Stars._time(Stars.DUNGEON_TIME[key])
	f.notice(text, 5.0, Notices.Kind.BAND)

## 主人公がダメージを受けた（無傷の★は、もう取れない）。
static func on_hurt(f) -> void:
	if not f._dungeon_run.is_empty():
		f._dungeon_run["safe"] = false
	f._rematch_safe = false

## 敵を倒したあと：種類の★が増えたら知らせる。
static func on_kill(f, kind: int) -> void:
	if int(f.run.kills.get(kind, 0)) in Stars.KILL_TIERS:
		var n := Stars.kind_stars(f.run, kind)
		f.hud.toast("魔物の★　%s %s" % [EnemyKind.name_of(kind), "★".repeat(n)], "この魔物への ダメージ＋%d%%" % roundi(n * Stars.MASTERY * 100))

## 種類の★の分を足したダメージ（小さい数でも効くように、端数は くじで上げる）。
static func damage(f, kind: int, dmg: int) -> int:
	var m := Stars.mastery(f.run, kind)
	return dmg if m <= 1.0 else floori(dmg * m + f.rng.randf())

static func step(f, delta: float) -> void:
	if not f._dungeon_run.is_empty() and not f.is_switching():
		f._dungeon_run["time"] += delta

## 1秒ごと（FieldAfter から）：ごほうび を受け取る。
static func claim(f) -> void:
	for r in Completion.claim(f.run, f.world):
		f.hud.toast("踏破！　%s　100%%" % r, "%s・%dG を手に入れた" % [ItemCatalog.name_of(Completion.REWARD[0][0]) + "×%d" % Completion.REWARD[0][1], Completion.REWARD[1][1]])
		Sfx.play("level_up", null, -8.0)
	for r in Stars.claim(f.run):
		f.hud.toast("★が %d たまった" % r[0], "%sを 手に入れた" % Stars.reward_text(r))
		Sfx.play("level_up", null, -8.0)

## 選んでいる装いを、主人公の姿に入れる。
static func apply_look(f) -> void:
	if HeroModel.style == f.run.look:
		return
	HeroModel.style = f.run.look
	f.player._apply_model()
	if f.menu != null:
		f.menu.refresh()

## 画面の左上に出す行 [文字, 色]：再戦・連戦・一度抜けたダンジョンの時間。
static func hud_lines(f) -> Array:
	if f._rematch != "":
		var g: String = f._rematch
		var head := "再戦　%s" % g
		if f._rush != null:
			head = "連戦 %d/%d　%s" % [f._rush.won + 1, f._rush.list.size(), g]
		return [[head, Color("9fe0ff")], _clock(f._rematch_time, Stars.boss_time(g), f._rematch_safe)]
	if not f._dungeon_run.is_empty() and Stars.dungeon(f.run, f._dungeon_run["key"])[0]:
		return [_clock(f._dungeon_run["time"], Stars.DUNGEON_TIME[f._dungeon_run["key"]], f._dungeon_run["safe"])]
	return []

static func _clock(t: float, goal: int, safe: bool) -> Array:
	return ["%s / %s%s" % [Stars._time(int(t)), Stars._time(goal), "　無傷" if safe else ""], Color("ffe9a0") if t <= goal else Color(1, 1, 1, 0.6)]
