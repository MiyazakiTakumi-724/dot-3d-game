class_name RunState
extends RefCounted
## 冒険の状態。死んでもステージを読み込み直さないので、死んだときに何が残り何が戻るかをここで決める。
## 死んでも変わらないもの：拾い済みのもの、開けた扉、レベル・経験値・振り分け（stats）、お金の半分。

var inventory := Inventory.new()
var storage := Storage.new()
var stats := PlayerStats.new()
## 倒したボスの数。1体ごとに世界中の敵のレベルが1上がる（design.md 8章）
var bosses_defeated := 0
## 倒したボスの名前（倒したボスは戻らない）
var _bosses := {}
## 封印を開けるのに要る、4つの地方のボス
const REGION_BOSSES := ["岩転がしの巨人", "草むらの大蛇", "満ち引きする溶岩", "廃城の主"]
var grave: Gravestone = null
var checkpoint_area: String
var checkpoint_cell: Vector2i
## 拾い済みの id（"エリア:番号"）と、開けた門の id。エリアをまたいで覚える
var _picked := {}
var _open_doors := {}
## 開けた仕掛け（Gimmick の id）と、行ったことのあるエリア（全体マップに出す）
var _open_gimmicks := {}
var _visited := {}

## 神秘の塔の封印の門。地方のボスを SEAL_BOSSES 体と、闇の王を倒すと開けられる（2026-11-25 の設計。闇の王は 2026-11-27 ユーザーの決めたこと）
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

## 死んだときの持ち物の移し替え。お金は半分（切り捨て）、ほかの持ち物（素材・道具・矢・ランク2以上の装備）はすべて墓石へ。
## 古い墓石は中身ごと消え、新しい墓石だけが残る。
func on_death(area_id: String, death_cell: Vector2i) -> Gravestone:
	var g := Gravestone.new()
	g.area_id = area_id
	g.cell = death_cell
	g.money = inventory.money / 2
	g.counts = {}
	var keep := {}
	for id in inventory.counts:
		if ItemCatalog.is_key(id):
			keep[id] = inventory.counts[id]  # 地方の印は墓石に入れない
		else:
			g.counts[id] = inventory.counts[id]
	inventory.counts = keep
	g.equipment = inventory.equipment.take_for_grave()
	inventory.money -= g.money
	grave = g
	return g

func break_grave() -> void:
	if grave == null:
		return
	inventory.money += grave.money
	for id in grave.counts:
		inventory.add(id, grave.counts[id])
	inventory.equipment.restore(grave.equipment)
	grave = null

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
	if boss_name == "ブライト":
		cleared = true
	return stats.add_exp(exp_reward)

## 倒したことを取り消す（悪い終わりのあと、ブライトとはもう一度戦う。2026-11-27）。経験値はそのまま。
func undo_boss(boss_name: String) -> void:
	if not _bosses.has(boss_name):
		return
	_bosses.erase(boss_name)
	bosses_defeated = maxi(0, bosses_defeated - 1)
	if boss_name == "ブライト":
		cleared = false

func is_boss_defeated(boss_name: String) -> bool:
	return _bosses.has(boss_name)

## base_level（その敵のレベル）の敵が、今出てくるときのレベル。
func enemy_level(base_level: int) -> int:
	return base_level + bosses_defeated

## 拾えるもの（品物の id と数）を拾う。一度拾ったものは死んでも復活しないので、2回目は false。
func collect(id: String, item: String, amount: int) -> bool:
	if _picked.has(id):
		return false
	_picked[id] = true
	take_drop(item, amount)
	return true

## 拾ったものを持ち物に入れる（敵の落とし物は拾い済みとして覚えないので、こちらを直接使う）。
func take_drop(item: String, amount: int) -> void:
	inventory.add(item, amount)

func is_picked(id: String) -> bool:
	return _picked.has(id)

func open_door(id: String) -> void:
	_open_doors[id] = true

func is_door_open(id: String) -> bool:
	return _open_doors.has(id)

## その門を今開けられるか。封印の門はボスを倒した数、ボスの間の前の門は地方の印の数で決まる。
func can_open_door(id: String) -> bool:
	if id == SEAL_DOOR:
		return seal_bosses_left() == 0 and is_boss_defeated(Story.DARK_KING)
	if id == Story.MIST_DOOR:
		return mist_bosses_left() == 0
	if id == Story.KEEP_DOOR:
		return inventory.count(Story.KEEPSAKE) > 0
	return seals_left(id) == 0

## 霧の門（霧の谷への門、2026-11-26）を開けるのに、あと何体の地方のぬしを倒せばよいか。
func mist_bosses_left() -> int:
	return maxi(0, Story.MIST_BOSSES - (REGION_BOSSES.size() - seal_bosses_left()))

## 封印を解くのに、あと何体の地方のボスを倒せばよいか。
func seal_bosses_left() -> int:
	var n := 0
	for b in REGION_BOSSES:
		if not _bosses.has(b):
			n += 1
	return n

func open_gimmick(id: String) -> void:
	_open_gimmicks[id] = true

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
		"storage": storage.to_dict(),
		"stats": stats.to_dict(),
		"bosses": _bosses.keys(),
		"bosses_defeated": bosses_defeated,
		"grave": grave.to_dict() if grave != null else null,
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
	}

static func _keys_set(a) -> Dictionary:
	var out := {}
	if a is Array:
		for k in a:
			out[str(k)] = true
	return out

## ロード：中身だけを入れ替える（画面が持っている stats・inventory の参照はそのまま）。
func load_dict(d: Dictionary) -> void:
	inventory.load_dict(d.get("inventory", {}))
	storage.load_dict(d.get("storage", {}))
	stats.load_dict(d.get("stats", {}))
	_bosses = _keys_set(d.get("bosses", []))
	bosses_defeated = int(d.get("bosses_defeated", _bosses.size()))
	var g = d.get("grave", null)
	grave = Gravestone.from_dict(g) if g is Dictionary else null
	checkpoint_area = str(d.get("checkpoint_area", checkpoint_area))
	var cc = d.get("checkpoint_cell", [checkpoint_cell.x, checkpoint_cell.y])
	if cc is Array and cc.size() >= 2:
		checkpoint_cell = Vector2i(int(cc[0]), int(cc[1]))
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
				_bonfires[str(k)] = Vector2i(int(v[0]), int(v[1]))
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
	flags = (d.get("flags", {}) as Dictionary).duplicate(true)
	kills = {}
	var kd: Dictionary = d.get("kills", {})
	for k in kd:
		kills[int(k)] = int(kd[k])
