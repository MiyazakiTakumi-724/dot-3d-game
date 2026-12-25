class_name FieldRequests
extends RefCounted
## 頼みごと（Requests）を画面の中で動かす（2026-12-24）。Field から状態 f を渡して動かす。
## 人の頭の上の印（！頼みたい・？お礼がある）、落とし物を段のかげに置く、できたときの知らせ。

const STEP := 0.25  ## 知らせを確かめる間（秒）
const CHOICES := ["引き受ける", "また今度"]
const FIND_COLOR := Color("fff0a8")

## 頭の上の印を描く（毎フレーム、カメラに合わせて）。
class Marks extends Node2D:
	var f
	func _process(_delta: float) -> void:
		queue_redraw()
	func _draw() -> void:
		if f == null or f.camera == null or FieldScenes.playing(f) or f.in_title:
			return
		var t := Time.get_ticks_msec() / 1000.0
		for p in f._people:
			var m := FieldRequests.mark_for(f, p["person"]["id"])
			if m == "" or not is_instance_valid(p["node"]):
				continue
			var at: Vector2 = f.camera.world_to_screen(p["node"].world_pos, p["node"].base_height * StackSprite.LEVEL_PX + 27.0)
			at = (at + Vector2(0, roundf(sin(t * 3.0)) - 4.0)).round()
			var col := Color("ffd54a") if m == "！" else Color("7cf5a0")
			# 丸い札に、暗い字で（遠くからでも目に入るように）
			draw_circle(at, 6.0, UiText.OUTLINE_COLOR)
			draw_circle(at, 5.0, col)
			var ink := Color("2a1c10")
			if m == "！":
				draw_rect(Rect2(at + Vector2(-1, -3.5), Vector2(2, 4.5)), ink)
				draw_rect(Rect2(at + Vector2(-1, 2), Vector2(2, 1.5)), ink)
			else:
				draw_rect(Rect2(at + Vector2(-2, -3.5), Vector2(4, 1.5)), ink)
				draw_rect(Rect2(at + Vector2(0.5, -3.5), Vector2(1.5, 3)), ink)
				draw_rect(Rect2(at + Vector2(-1, -1), Vector2(1.5, 2)), ink)
				draw_rect(Rect2(at + Vector2(-1, 2), Vector2(1.5, 1.5)), ink)

## その人の頭の上の印。"？" お礼がある（用がある）・"！" 頼みたいことがある・"" なし。
static func mark_for(f, who: String) -> String:
	if not Requests.errand_to(f.run, who).is_empty():
		return "？"
	var cur := Requests.current(f.run, who)
	if not cur.is_empty():
		return "？" if Requests.ready(f.run, cur) else ""
	return "" if Requests.offer(f.run, who, Story.flags(f.run)).is_empty() else "！"

## エリアに入ったとき：印の絵と、落とし物を置く。
static func place(f, info: Dictionary) -> void:
	f._lost_items.clear()
	if not f._people.is_empty():
		var marks := Marks.new()
		marks.f = f
		marks.z_index = 3900
		f._area_root.add_child(marks)
	_place_lost(f, info)

static func _place_lost(f, info: Dictionary) -> void:
	var lost := Requests.lost_in(f.run, f.area.id)
	if lost.is_empty():
		return
	var reach := FieldStory.reachable_cells(f, info)
	var avoid := FieldStory.story_avoid(f, info)
	for r in lost:
		var c := find_cell(f.map, reach, avoid, hash(r["id"]))
		if c.x < 0:
			continue
		var node: StackSprite = f._marker(c, Props.lost_item(), 1)
		f._lost_items.append([c, r, node])

## 落とし物を置くマス：歩いて行けて、はじめの向き（北が上）では手前の段・木・岩・壁にかくれて見えない所。
## 1マスは画面で16px、1段は8pxなので、すぐ南のマスが2段以上高いとかくれる。なければ、行けるマスのどれか。
static func find_cell(map: HeightMap, reach: Dictionary, avoid: Dictionary, seed_v: int) -> Vector2i:
	var best := Vector2i(-1, -1)
	var best_key := 1 << 60
	for c in reach:
		if avoid.has(c) or map.is_water(c) or map.is_pit(c) or map.get_blocker(c) != HeightMap.Blocker.NONE:
			continue
		var key := posmod(hash([seed_v, c.x, c.y]), 1000003)
		if not hidden(map, c):
			key += 10000000
		if key < best_key:
			best_key = key
			best = c
	return best

static func hidden(map: HeightMap, c: Vector2i) -> bool:
	var s := c + Vector2i(0, 1)
	if not map.in_bounds(s) or map.is_void(s):
		return false
	if map.is_wall(s) and map.get_blocker(s) == HeightMap.Blocker.NONE and map.get_height(s) >= map.get_height(c):
		return true  # 木・岩・石の壁のうしろ
	return not map.is_wall(s) and map.get_height(s) - map.get_height(c) >= 2

## 頼みごとの話をする。したら true。
static func talk(f, p: Dictionary) -> bool:
	var who: Dictionary = p["person"]
	var id: String = who["id"]
	var errand := Requests.errand_to(f.run, id)
	if not errand.is_empty():
		Requests.mark_got(f.run, errand["id"])
		_open(f, p, errand["goal"]["pages"], "")
		return true
	var cur := Requests.current(f.run, id)
	if not cur.is_empty():
		if Requests.ready(f.run, cur):
			_open(f, p, cur["done"], "req_done:" + str(cur["id"]))
			return true
		var key := "req_wait:" + id  # 頼みの話と世間話を、かわるがわる
		f.run.flags[key] = not f.run.flags.get(key, false)
		if f.run.flags[key]:
			_open(f, p, cur["wait"], "")
			return true
		return false
	var next := Requests.offer(f.run, id, Story.flags(f.run))
	if next.is_empty():
		return false
	_open(f, p, next["offer"], "req_offer:" + str(next["id"]))
	return true

static func _open(f, p: Dictionary, pages: Array, then: String) -> void:
	FieldStory.face_hero(f, p)
	FieldStory.open_dialogue(f, p["person"]["name"], pages, false, p["person"]["look"])
	f._after_dialogue = then

## 話し終わった（FieldStory.on_dialogue_done から）。続けて選ぶ画面を出したら true。
static func after(f, then: String) -> bool:
	if then.begins_with("req_offer:"):
		var r := Requests.get_request(then.trim_prefix("req_offer:"))
		f._offered = r["id"]
		f.dialogue.open_choice("「%s」を引き受ける？\nお礼：%s" % [r["title"], Requests.reward_text(r)], CHOICES, true)
		return true
	if then.begins_with("req_done:"):
		var r := Requests.get_request(then.trim_prefix("req_done:"))
		if Requests.complete(f.run, r["id"]):
			f.notice("「%s」のお礼をもらった\n%s" % [r["title"], Requests.reward_text(r)], 4.0)
			Sfx.play("chest")
			f.apply_stats()
			f.autosave()
	return false

## 引き受けるか選んだ。
static func chose(f, i: int) -> void:
	var id: String = f._offered
	f._offered = ""
	if i == 0 and Requests.accept(f.run, id):
		var r := Requests.get_request(id)
		f.notice("頼みごとを引き受けた\n%s" % Requests.goal_text(r), 4.0)
		Sfx.play("item")
		f.autosave()

static func step(f, delta: float) -> void:
	f._request_clock += delta
	for i in range(f._lost_items.size() - 1, -1, -1):
		var l = f._lost_items[i]
		if RunState.can_reach_pickup(f.player.mover.pos, f.player.mover.height, l[0], f.map.get_height(l[0])):
			Requests.mark_got(f.run, l[1]["id"])
			if is_instance_valid(l[2]):
				l[2].queue_free()
			f._lost_items.remove_at(i)
			f.player.anim.play_pickup()
			Sfx.play("item")
			f._request_clock = STEP
	if f._request_clock < STEP:
		return
	f._request_clock = 0.0
	for r in Requests.newly_ready(f.run):
		f.notice("「%s」ができた！\n%sに話しに行こう" % [r["title"], Requests.giver_name(r["who"])], 3.5)
		Sfx.play("level_up", null, -8.0)
		f.autosave()
