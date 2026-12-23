extends SceneTree
## 遊ぶ長さの見積もり（2026-12-24）。地図の道のり・敵の数・言葉の量から計算する。人が遊んだ時間ではない。
## godot --headless --path . -s tools/length_report.gd
## 置いた仮の数（ここを変えて試す）：
const FIGHT := 14.0      ## 敵1体（気づく・間合いを取る・倒す・拾う）の秒
const BOSS := 150.0      ## ボス1回の秒
const RETRY := 1.6       ## ボスに挑む回数
const READ := 7.0        ## 1秒に読む文字
const LOOK := 1.35       ## まっすぐ歩けない・見まわす分の倍率
const PICK := 3.0        ## 拾いもの・仕掛け1つの秒
const MENU := 25.0       ## エリア1つあたりの、店・装備・地図を見る秒
const ROOM := 150.0      ## 祠の1部屋を解く秒
const REQUEST := 120.0   ## 頼みごと1つ（話しに行く・戻る。目あての敵や物は寄り道の中で済む分もある）

func _init() -> void:
	var w := Continent.build()
	var all := {}
	for id in w.ids():
		all[id] = true
	var main := _main_areas(w)
	var text := _story_chars()
	print("本筋で通るエリア %d / %d、言葉 %d 文字" % [main.size(), all.size(), text])
	var a := _seconds(w, main, 0.6, 0.0) + 8 * BOSS * RETRY + text * 0.6 / READ
	var b := _seconds(w, all, 1.0, 1.0) + BossKind.DATA.size() * BOSS * RETRY + text / READ
	var more := Shrine.room_ids().size() * ROOM + Requests.LIST.size() * REQUEST
	print("本筋だけ        %s" % SaveGame.time_text(a))
	print("寄り道もすべて  %s（足す前の版）" % SaveGame.time_text(b))
	print("＋祠・頼みごと  %s（今の版）" % SaveGame.time_text(b + more))
	quit()

## 本筋：町から、地方のぬし・闇の王・塔のボスまでの道と、門に要る印のあるエリア。
func _main_areas(w: WorldMap) -> Dictionary:
	var from := {Continent.START_AREA: ""}
	var line := [Continent.START_AREA]
	while not line.is_empty():
		var id: String = line.pop_front()
		for ex in w.area(id).exits:
			if not from.has(ex.target):
				from[ex.target] = id
				line.append(ex.target)
	var goals := []
	for id in w.ids():
		var ar := w.area(id)
		if ar.bosses.any(func(b): return not BossKind.group(b[1]) in Achievements.HIDDEN_BOSSES) \
				or ar.pickups.any(func(p): return ItemCatalog.is_key(p[1])):
			goals.append(id)
	var out := {}
	for g in goals:
		while g != "":
			out[g] = true
			g = from[g]
	return out

func _seconds(w: WorldMap, areas: Dictionary, fights: float, picks: float) -> float:
	var t := 0.0
	for id in areas:
		var ar := w.area(id)
		var m: HeightMap = Continent.load_map(ar)[0]
		for g in ar.gimmicks:
			g.open(m)
		var stops: Array[Vector2i] = []
		for ex in ar.exits:
			stops.append(Trails.exit_middle(m, ex))
		if picks > 0.0:
			for p in ar.pickups:
				stops.append(p[0])
			for e in ar.enemies:
				stops.append(e[0])
		t += _tour(m, stops) * HeightMap.CELL_PX / Player.SPEED * LOOK * (1.0 if picks > 0.0 else 1.5)
		t += ar.enemies.size() * FIGHT * fights + (ar.pickups.size() + ar.gimmicks.size()) * PICK * picks + MENU
	return t

## 一番近い所から順にまわる道のり（マス）。
func _tour(m: HeightMap, stops: Array[Vector2i]) -> float:
	if stops.is_empty():
		return 0.0
	var left := stops.duplicate()
	var at: Vector2i = left.pop_front()
	var sum := 0.0
	while not left.is_empty():
		var dist := {at: 0}
		var line := [at]
		var hit := Vector2i(-1, -1)
		while not line.is_empty() and hit.x < 0:
			var c: Vector2i = line.pop_front()
			if left.has(c):
				hit = c
				break
			for d in HeightPath.DIRS:
				var n: Vector2i = c + d
				if dist.has(n) or not m.in_bounds(n) or m.is_wall(n) or m.is_water(n) or m.is_pit(n):
					continue
				if HeightPath.can_step(m.get_height(c), m.get_height(n), 1, 3):
					dist[n] = dist[c] + 1
					line.append(n)
		if hit.x < 0:
			left.pop_front()  # 歩いて行けない所（隠しもの）は数えない
			continue
		sum += dist[hit]
		left.erase(hit)
		at = hit
	return sum

func _story_chars() -> int:
	var n := 0
	for id in Story.PEOPLE:
		for p in Story.people(id):
			for t in p["talk"]:
				for page in t[1]:
					n += String(page).length()
	for page in Story.PROLOGUE + Story.FRAGMENTS:
		n += String(page).length()
	for g in Story.BOSS_BEATS:
		for page in Story.BOSS_BEATS[g]:
			n += String(page).length()
	return n
