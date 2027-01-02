class_name RunState
extends RefCounted
## 冒険の状態。死んでもステージを読み込み直さないので、死んだときに何が残り何が戻るかをここで決める。
## 死んでも持ち物と装備は失わない。お金だけ、半分がその場で消える（取り返せない。2026-12-24 ユーザーの決めたこと）。

var inventory := Inventory.new()
var stats := PlayerStats.new()
## 1周ごとに上がる敵のレベル（1周目の終わりの草原や山岳の敵と、だいたい同じ強さから始まる）【提案】
const CYCLE_LEVELS := 7
## 再戦の一番短い時間（flags の "rematch_best:ボスの名前" → 秒）
const REMATCH_BEST := "rematch_best:"

## 倒したボスの数。1体ごとに世界中の敵のレベルが1上がる（design.md 8章）
var bosses_defeated := 0
## 倒したボスの名前（倒したボスは戻らない）
var _bosses := {}
## 封印を開けるのに要る、4つの地方のボス
const REGION_BOSSES := ["岩転がしの巨人", "草むらの大蛇", "満ち引きする溶岩", "廃城の主"]
var checkpoint_area: String
var checkpoint_cell: Vector2i
## 拾い済みの id（"エリア:番号"）と、開けた門の id。エリアをまたいで覚える
var _picked := {}
var _open_doors := {}
## 開けた仕掛け（Gimmick の id）と、行ったことのあるエリア（全体マップに出す）
var _open_gimmicks := {}
var _visited := {}

## 神秘の塔の封印の門。地方のボスを SEAL_BOSSES 体倒すと開けられる（アプローチ3）
const SEAL_DOOR := "tower_seal"
const SEAL_BOSSES := 4
## ブライトを倒した（ゲームの終わり）
var cleared := false

## ボスの間の前の門（地方の印が SEALS_PER_DOOR 個あると開く）。門の id → 印の id
const BOSS_DOORS := {"mt_boss": "seal_mt", "gr_boss": "seal_gr", "cs_boss": "seal_cs", "lv_boss": "seal_lv"}
const SEALS_PER_DOOR := 3

## 休んだことのあるたき火（エリア → たき火のマス）と、休んだ順（2026-11-26 の4回目の直し：たき火から移動できる）
var _bonfires := {}
var _bonfire_order: Array[String] = []

## 遊んだ時間（秒）。セーブの一覧に出す（2026-11-26 独自の開発1）
var play_time := 0.0
## ストーリーの進み具合（記憶のかけら・頼みごと・話した人など。名前 → 値。2026-11-26 独自の開発1）
var flags := {}
## 倒した敵の数（EnemyKind.Kind → 数）。図鑑に出す（2026-11-26 独自の開発1）
var kills := {}
## 数えていること（名前 → 回数。頼みごとと実績に使う。2026-12-24）：ledge_kill 崖落とし・high_kill 高所の一撃・
## guard_break 構えを崩した・request 頼みごと・rematch ボスとの再戦・shrine_<地方> 祠を抜けた など
var feats := {}
## 何周目か（0 が1周目。2026-12-24）。周が進むと敵とボスが強くなる
var cycle := 0
## ボスを倒したときの、遊んだ時間（秒。ボスの名前 → 秒。2026-12-24 長さを確かめるため。記録のページに出す）
var marks := {}

## 主人公の装い（HeroModel.STYLES の id。★の挑戦の ごほうび、2026-12-24）
var look := Stars.DEFAULT_LOOK
## 鍛冶屋で作りたい装備の id（画面に材料の集まり具合を出す。2026-12-24）。なければ空
var goal := ""
## 今拾った装備がもう持っている物だったとき、代わりにもらった素材 {id: 数}
var last_salvage := {}

## 目標を選ぶ。同じ物をもう一度選ぶと外れる。鍛冶屋で作れない物・持っている物は false。
func set_goal(id: String) -> bool:
	if goal == id:
		goal = ""
		return true
	if not ItemCatalog.exists(id) or Recipes.index_of(id) < 0 or owns_gear(id):
		return false
	goal = id
	return true

## 目標の装備を手に入れていたら、目標を外す。
func check_goal() -> void:
	if goal != "" and inventory.equipment.has(goal):
		goal = ""

## 目標の材料 [[id, 持っている数, 要る数], ...]。お金は最後。
func goal_rows() -> Array:
	var i := Recipes.index_of(goal)
	if goal == "" or i < 0:
		return []
	var out: Array = []
	var r: Array = Recipes.LIST[i]
	for m in r[2]:
		out.append([m, inventory.count(m), r[2][m]])
	if r[3] > 0:
		out.append([ItemCatalog.MONEY, inventory.money, r[3]])
	return out

func goal_ready() -> bool:
	return goal != "" and goal_rows().all(func(r): return r[1] >= r[2])

func owns_gear(id: String) -> bool:
	return inventory.equipment.has(id)

func feat(id: String) -> int:
	return int(feats.get(id, 0))

func add_feat(id: String, n := 1) -> void:
	feats[id] = feat(id) + n

func _init(cp_area: String, checkpoint: Vector2i) -> void:
	checkpoint_area = cp_area
	checkpoint_cell = checkpoint
	_remember_bonfire(cp_area, checkpoint)

func _remember_bonfire(area_id: String, cell: Vector2i) -> void:
	if not _bonfires.has(area_id):
		_bonfire_order.append(area_id)
	_bonfires[area_id] = cell

## 休んだことのあるたき火のエリア（休んだ順）。
func bonfire_areas() -> Array[String]:
	return _bonfire_order.duplicate()

func bonfire_cell(area_id: String) -> Vector2i:
	return _bonfires.get(area_id, Vector2i(-1, -1))

## 地図の調整でたき火の位置が変わったとき、セーブ済み座標を現在のたき火マスへ合わせる。
func sync_bonfire_cell(area_id: String, cell: Vector2i) -> void:
	if _bonfires.has(area_id):
		_bonfires[area_id] = cell
	if checkpoint_area == area_id:
		checkpoint_cell = cell

## 無効になったたき火の記録（旧セーブの廃止エリアや範囲外座標）を消す。
func remove_bonfire(area_id: String) -> void:
	_bonfires.erase(area_id)
	_bonfire_order.erase(area_id)

## 休んだことのあるたき火へ移る（そこで休んだことになる）。行けなければ false。
func travel_to(area_id: String) -> bool:
	if not _bonfires.has(area_id):
		return false
	set_checkpoint(area_id, _bonfires[area_id])
	return true

## ボスの間の前の門を開けるのに、あと何個の印が要るか（ほかの門は0）。
func seals_left(door_id: String) -> int:
	if not BOSS_DOORS.has(door_id):
		return 0
	return maxi(0, SEALS_PER_DOOR - inventory.count(BOSS_DOORS[door_id]))

## 死んだ：お金の半分（切り捨て）が消える。消えた額を返す。
func on_death() -> int:
	var lost := inventory.money / 2
	inventory.money -= lost
	return lost

## 敵を倒したときの経験値。上がったレベルの数を返す（落とし物は Loot で決める）。
func on_enemy_killed(kind: EnemyKind.Kind, level: int) -> int:
	kills[kind] = int(kills.get(kind, 0)) + 1
	return stats.add_exp(EnemyKind.exp_reward(kind, level))

## ボスを倒した。経験値をもらい、世界の敵のレベルが上がる。上がったレベルの数を返す。
func on_boss_killed(boss_name: String, exp_reward: int) -> int:
	if _bosses.has(boss_name):
		return 0
	_bosses[boss_name] = true
	bosses_defeated += 1
	if not marks.has(boss_name):
		marks[boss_name] = play_time
	return stats.add_exp(exp_reward)

## 真エンドを見終えた。ここだけでクリアになる（ブライトを倒しただけでは、かけらが足りない終わりかもしれない。2027-01-02）。
func finish_story() -> void:
	flags[Story.TRUE_END_FLAG] = true
	cleared = true

## 倒したことを取り消す（悪い終わりのあと、ブライトとはもう一度戦う。2026-11-27）。経験値はそのまま。
func undo_boss(boss_name: String) -> void:
	if not _bosses.has(boss_name):
		return
	_bosses.erase(boss_name)
	marks.erase(boss_name)
	bosses_defeated = maxi(0, bosses_defeated - 1)

func is_boss_defeated(boss_name: String) -> bool:
	return _bosses.has(boss_name)

## base_level（その敵のレベル）の敵が、今出てくるときのレベル。
func enemy_level(base_level: int) -> int:
	return base_level + bosses_defeated + cycle_levels()

## 周が進んだ分の敵のレベル（1周ごとに CYCLE_LEVELS。2026-12-24）。
func cycle_levels() -> int:
	return cycle * CYCLE_LEVELS

## ボスの強さに使う数（倒したボスの数と、周の分）。
func boss_power() -> int:
	return bosses_defeated + cycle_levels()

## 読んだセーブのクリア済みが正しいかを確かめる。旧版のクリア済み（最後に選んだ ending がある）は真エンド扱い。
## 前の版は倒した瞬間にクリア済みにしていたので、終わりを見ていないセーブは、つづきから終わりの場面を流す（StoryPending）。
func _check_cleared() -> void:
	if not cleared:
		return
	var seen: bool = flags.get(Story.TRUE_END_FLAG, false) and Story.fragment_count(flags) >= Story.FRAGMENTS.size()
	if flags.has("ending") or seen:
		flags[Story.TRUE_END_FLAG] = true
		return
	cleared = false
	flags.erase(Story.TRUE_END_FLAG)
	StoryPending.put(flags, Story.BRIGHT)

## 次の周を始められるか（本当の終わりを見ている）。
func can_start_cycle() -> bool:
	return cleared

## 次の周へ：ボス・宝箱・門・仕掛け・頼みごとが元に戻り、敵が強くなる。レベル・装備・持ち物・記憶のかけら・装飾品は残る。
## たき火は、はじまりの町（home_area・home_cell）だけになる。
func start_cycle(home_area: String, home_cell: Vector2i) -> void:
	cycle += 1
	cleared = false
	_bosses.clear()
	bosses_defeated = 0
	_picked.clear()
	_open_doors.clear()
	_open_gimmicks.clear()
	_bonfires.clear()
	_bonfire_order.clear()
	set_checkpoint(home_area, home_cell)
	marks.clear()
	for id in RunState.BOSS_DOORS.values() + [Story.KEEPSAKE]:
		inventory.take(id, inventory.count(id))
	for k in flags.keys():
		if not (String(k).begins_with("frag_") or String(k).begins_with("hint_sign:") or String(k).begins_with(REMATCH_BEST)):
			flags.erase(k)
	for k in feats.keys():
		if String(k).begins_with("shrine_"):
			feats.erase(k)

## 拾えるもの（品物の id と数）を拾う。一度拾ったものは死んでも復活しないので、2回目は false。
func collect(id: String, item: String, amount: int) -> bool:
	if _picked.has(id):
		return false
	_picked[id] = true
	take_drop(item, amount)
	return true

const SPARE_CHARM := "skill_book"  ## もう持っている装飾品の代わりにもらえるもの

## 拾ったものを持ち物に入れる（敵の落とし物は拾い済みとして覚えないので、こちらを直接使う）。
## もう持っている装備は、素材に変わる（last_salvage。2026-12-24）。
func take_drop(item: String, amount: int) -> void:
	last_salvage = {}
	if ItemCatalog.exists(item) and owns_gear(item):
		last_salvage = Recipes.salvage(item)
		for m in last_salvage:
			inventory.add(m, last_salvage[m])
		return
	if Charms.is_charm(item) and Charms.has(inventory, item):
		last_salvage = {SPARE_CHARM: 1}  # 2周目のダンジョンなど。同じ装飾品は1つあれば足りる
		inventory.add(SPARE_CHARM, 1)
		return
	inventory.add(item, amount)
	RareDrops.got(self, item)
	check_goal()

func is_picked(id: String) -> bool:
	return _picked.has(id)

func open_door(id: String) -> void:
	_open_doors[id] = true

func is_door_open(id: String) -> bool:
	return _open_doors.has(id)

## その門を今開けられるか（アプローチ3）。
## 塔の封印：4地方のぬし ／ 霧の門：闇の騎士 ／ 古砦の霧：黒騎士の割れた紋章 ／ 最上階：闇の騎士＋忘却の番人＋4つの断片＋決意。
func can_open_door(id: String) -> bool:
	if id == SEAL_DOOR:
		return seal_broken()
	if id == Story.MIST_DOOR:
		return mist_bosses_left() == 0
	if id == Story.KEEP_DOOR:
		return inventory.count(Story.KEEPSAKE) > 0
	if id == Story.TOP_DOOR:
		return tower_top_unlocked()
	return seals_left(id) == 0

## 塔の封印が解けたか（四つの地方のぬしを倒した）。
func seal_broken() -> bool:
	return seal_bosses_left() == 0

## 塔の最上階に挑むと決めたか。四つの断片と忘却の番人を確かめ、ミナと話すと決める。
func tower_resolved() -> bool:
	return cleared or flags.get(LightMemory.RESOLVE, false) or flags.get(Story.BAD_END_FLAG, false)

## 塔の最上階の封印（tower_top）が開いているか。
func tower_top_unlocked() -> bool:
	return is_boss_defeated(Story.DARK_KING) and is_boss_defeated(Story.GUARDIAN) and LightMemory.all_seen(flags) and tower_resolved()

## 霧の門（霧の谷への門）を開けるのに、あと何体倒せばよいか（闇の騎士を倒したときだけ 0）。
func mist_bosses_left() -> int:
	return 0 if is_boss_defeated(Story.DARK_KING) else 1

## 封印を解くのに、あと何体の地方のボスを倒せばよいか。
func seal_bosses_left() -> int:
	var n := 0
	for b in REGION_BOSSES:
		if not _bosses.has(b):
			n += 1
	return n

func open_gimmick(id: String) -> void:
	_open_gimmicks[id] = true

## 仕掛けを元に戻す（ダンジョンにもう一度いどむとき。2026-12-24）。
func close_gimmick(id: String) -> void:
	_open_gimmicks.erase(id)

func is_gimmick_open(id: String) -> bool:
	return _open_gimmicks.has(id)

func visit(area_id: String) -> void:
	_visited[area_id] = true

func has_visited(area_id: String) -> bool:
	return _visited.has(area_id)

func visited_ids() -> Array:
	return _visited.keys()

## たき火で休むと、死んだときに戻る所がそこになる。
func set_checkpoint(area_id: String, cell: Vector2i) -> void:
	checkpoint_area = area_id
	checkpoint_cell = cell
	_remember_bonfire(area_id, cell)

## 死んだあと再開するマス（たき火のすぐ南。地図を作るときに空けておく）。
func respawn_cell() -> Vector2i:
	return checkpoint_cell + Vector2i(0, 1)

## チェックポイントのマスか、その周り8マスにいるか。ここにいると全回復する。
## 落ちているものを拾える距離（マスの中心から）。
const PICK_RADIUS := 14.0

## pos（高さ h）に立って、cell（高さ cell_h）に落ちているものに手が届くか。
static func can_reach_pickup(pos: Vector2, h: int, cell: Vector2i, cell_h: int) -> bool:
	return h == cell_h and pos.distance_to(HeightMap.cell_center(cell)) <= PICK_RADIUS

func is_near_checkpoint(area_id: String, cell: Vector2i) -> bool:
	return area_id == checkpoint_area and absi(cell.x - checkpoint_cell.x) <= 1 and absi(cell.y - checkpoint_cell.y) <= 1


# ---------------------------------------------------------------- セーブとロード（2026-11-26 独自の開発1）

const SAVE_VERSION := 1

static func _cells_to(d: Dictionary) -> Dictionary:
	var out := {}
	for k in d:
		var c: Vector2i = d[k]
		out[k] = [c.x, c.y]
	return out

## 冒険の状態を JSON にできる形にする。
func to_dict() -> Dictionary:
	var kill_out := {}
	for k in kills:
		kill_out[str(int(k))] = kills[k]
	return {
		"version": SAVE_VERSION,
		"inventory": inventory.to_dict(),
		"stats": stats.to_dict(),
		"bosses": _bosses.keys(),
		"bosses_defeated": bosses_defeated,
		"checkpoint_area": checkpoint_area,
		"checkpoint_cell": [checkpoint_cell.x, checkpoint_cell.y],
		"picked": _picked.keys(),
		"doors": _open_doors.keys(),
		"gimmicks": _open_gimmicks.keys(),
		"visited": _visited.keys(),
		"bonfires": _cells_to(_bonfires),
		"bonfire_order": _bonfire_order.duplicate(),
		"cleared": cleared,
		"play_time": play_time,
		"flags": flags.duplicate(true),
		"kills": kill_out,
		"feats": feats.duplicate(),
		"cycle": cycle,
		"goal": goal,
		"look": look,
		"marks": marks.duplicate(),
	}

static func _keys_set(a) -> Dictionary:
	var out := {}
	if a is Array:
		for k in a:
			out[str(k)] = true
	return out

## 前の版のセーブにある、家の収納や墓石の中身を手元に戻す（どちらも 2026-12-24 になくした）。
func _take_back(box) -> void:
	if not box is Dictionary:
		return
	inventory.money += maxi(0, int(box.get("money", 0)))
	var c = box.get("counts", {})
	if c is Dictionary:
		for id in c:
			inventory.add(str(id), int(c[id]))
	for key in ["gear", "equipment"]:
		var list = box.get(key, [])
		if list is Array:
			for id in list:
				inventory.equipment.gain(str(id))

## ロード：中身だけを入れ替える（画面が持っている stats・inventory の参照はそのまま）。
func load_dict(d: Dictionary) -> void:
	inventory.load_dict(d.get("inventory", {}))
	for id in Charms.ALL:  # 前の版では、2周目に同じ装飾品が重なった（2026-12-24）
		var spare := inventory.count(id) - 1
		if spare > 0:
			inventory.take(id, spare)
			inventory.add(SPARE_CHARM, spare)
	_take_back(d.get("storage", null))
	_take_back(d.get("grave", null))
	stats.load_dict(d.get("stats", {}))
	_bosses = _keys_set(d.get("bosses", []))
	bosses_defeated = int(d.get("bosses_defeated", _bosses.size()))
	checkpoint_area = str(d.get("checkpoint_area", checkpoint_area))
	var cc = d.get("checkpoint_cell", [checkpoint_cell.x, checkpoint_cell.y])
	if cc is Array and cc.size() >= 2:
		checkpoint_cell = Vector2i(maxi(0, int(cc[0])), maxi(0, int(cc[1])))
	_picked = _keys_set(d.get("picked", []))
	_open_doors = _keys_set(d.get("doors", []))
	_open_gimmicks = _keys_set(d.get("gimmicks", []))
	_visited = _keys_set(d.get("visited", []))
	_bonfires = {}
	var bf = d.get("bonfires", {})
	if bf is Dictionary:
		for k in bf:
			var v = bf[k]
			if v is Array and v.size() >= 2:
				_bonfires[str(k)] = Vector2i(maxi(0, int(v[0])), maxi(0, int(v[1])))
	_bonfire_order.clear()
	var order = d.get("bonfire_order", [])
	if order is Array:
		for k in order:
			var sk := str(k)
			if _bonfires.has(sk) and not _bonfire_order.has(sk):
				_bonfire_order.append(sk)
	for k in _bonfires:
		if not _bonfire_order.has(k):
			_bonfire_order.append(k)
	_remember_bonfire(checkpoint_area, checkpoint_cell)
	cleared = bool(d.get("cleared", false))
	play_time = float(d.get("play_time", 0.0))
	var raw_flags = d.get("flags", {})
	flags = raw_flags.duplicate(true) if raw_flags is Dictionary else {}
	# 旧版（灯りの瞳）のセーブ互換：garde_known → truth_revealed・light_memory、旧クリア済み → true_end
	if bool(flags.get("garde_known", false)) or is_boss_defeated(Story.DARK_KING):
		if not flags.has(Story.REVEAL_FLAG):
			flags[Story.REVEAL_FLAG] = true
		if not flags.has(LightMemory.FLAG):
			flags[LightMemory.FLAG] = true
	_check_cleared()
	kills = {}
	var kd = d.get("kills", {})
	if kd is Dictionary:
		for k in kd:
			kills[int(k)] = int(kd[k])
	feats = {}
	var fd = d.get("feats", {})
	if fd is Dictionary:
		for k in fd:
			feats[str(k)] = int(fd[k])
	cycle = maxi(0, int(d.get("cycle", 0)))
	goal = str(d.get("goal", ""))
	look = str(d.get("look", ""))
	if not look in Stars.looks(self):
		look = Stars.DEFAULT_LOOK
	if Recipes.index_of(goal) < 0:
		goal = ""
	marks = {}
	var md = d.get("marks", {})
	if md is Dictionary:
		for k in md:
			marks[str(k)] = float(md[k])
