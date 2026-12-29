class_name FieldGimmicks
extends RefCounted
## 2026-12-29 に入れかえた6つの仕掛けの、遊ぶときの動きと絵（ルールは scripts/rules の TreeFall・LaunchBoard・TwinArch・GrassFire・Flood・Thief）。
## 倒れる大木・跳ね台・重なる門・枯れ草の原・高い池の堤・逃げる小鬼。field.gd が gims に1つ持ち、エリアに入るたびに place で作り直す。
## f は field.gd。どれも、宝を取るためだけでなく、敵にも効く（押しつぶす・はね飛ばす・燃やす・押し流す）。

const GOLD := Color("ffd54a")
const GRAY := Color("b0b8c8")
const KINDS := [Gimmick.Kind.TREE, Gimmick.Kind.LAUNCH, Gimmick.Kind.ARCH, Gimmick.Kind.GRASS, Gimmick.Kind.DAM, Gimmick.Kind.THIEF]

const TREE_KNOCK := 26.0
const LAUNCH_REACH := 15.0       ## 向こうの板のまん中から、この距離の敵がはね飛ぶ
const LAUNCH_STUN := 2.0
const BOARD_SECONDS := 0.45      ## 板が反対へかたむいている秒
const THIEF_STRIDE := 15.0  ## 走る絵が1まわりするあいだに進む距離（px）
const DODGE_SECONDS := 0.8       ## 小鬼が「ひらり」を続けて言わない秒

## 木：id → {g, node, cell, state（stand・fall・lie・stump・open）, t, dir, logs, dead}
var _trees := {}
## 台：id → {g, nodes（手前・支点・向こう）, t（板がかたむいている残り秒）}
var _boards := {}
## 門：id → {g, nodes, glow, at（いま中にいる門。出るまで、また通らない）}
var _arches := {}
## 草：id → {g, fire, nodes（マス → 絵）}
var _grass := {}
## 池：id → {g, nodes}
var _tanks := {}
## 小鬼：id → {g, thief, node, walked, dodge}
var _thieves := {}
## 流れている水：[{g, path, t, wet（マス → 残り秒）, hit（敵 → true）, hero}]
var _floods: Array = []
## 飛んでいる物：[{node, from, to, h0, h1, hop, t, seconds, done}]
var _flights: Array = []
## 宝を落とした所（拾いものの番号 → 場所）。小鬼が落とした宝は、データのマスとちがう所にある
var _dropped := {}
## 飛んでいる間、まだ取れない宝の番号
var _in_air := {}
var _overlay: _Overlay
var _seen_wrong_side := false

static func handles(k: Gimmick.Kind) -> bool:
	return k in KINDS

## 葉のしげらない地方か（大木が枯れ木の絵になる）。
static func is_dead_land(theme: String) -> bool:
	return theme in ["lava", "mist", "castle"]

# ---------------------------------------------------------------- 置く

func clear() -> void:
	for d: Dictionary in [_trees, _boards, _arches, _grass, _tanks, _thieves, _dropped, _in_air]:
		d.clear()
	_floods.clear()
	_flights.clear()
	_overlay = null

## 地形の絵を作る前：かかった大木は、地面としてではなく丸太の絵で見せるので、谷の形に戻しておく。
static func before_terrain(f) -> void:
	for g: Gimmick in f.area.gimmicks:
		if g.kind == Gimmick.Kind.TREE and f.run.is_gimmick_open(g.id):
			g.lower(f.map)

static func after_terrain(f) -> void:
	for g: Gimmick in f.area.gimmicks:
		if g.kind == Gimmick.Kind.TREE and f.run.is_gimmick_open(g.id):
			g.open(f.map)

func place(f) -> void:
	clear()
	var theme: String = f.area.theme
	for g: Gimmick in f.area.gimmicks:
		var opened: bool = f.run.is_gimmick_open(g.id)
		match g.kind:
			Gimmick.Kind.TREE:
				_place_tree(f, g, opened, is_dead_land(theme))
			Gimmick.Kind.LAUNCH:
				_place_board(f, g, opened)
			Gimmick.Kind.ARCH:
				var ns: Array = []
				for c in g.cells:
					var s: StackSprite = f._marker(c, GimmickProps.arch(false), 1)
					s.always_redraw = true
					ns.append(s)
				_arches[g.id] = {"g": g, "nodes": ns, "glow": 0.0, "at": Gimmick.NONE}
			Gimmick.Kind.GRASS:
				_place_grass(f, g)
			Gimmick.Kind.DAM:
				if not opened:
					_place_tank(f, g)
			Gimmick.Kind.THIEF:
				if not opened:
					_place_thief(f, g)
	if not (_arches.is_empty() and _grass.is_empty()):
		_overlay = _Overlay.new()
		_overlay.camera = f.camera
		_overlay.gims = self
		_overlay.map = f.map
		_overlay.z_index = 3950
		f._area_root.add_child(_overlay)

static func turn_of(d: Vector2i) -> float:
	return Vector2(d).angle() - PI / 2

func _place_tree(f, g: Gimmick, opened: bool, dead: bool) -> void:
	var c := g.trigger[0]
	var s: StackSprite = f._marker(c, GimmickProps.stump(dead) if opened else GimmickProps.tree(dead), 0 if opened else 1)
	var tr := {"g": g, "node": s, "cell": c, "state": "open" if opened else "stand", "t": 0.0, "dir": g.dir, "logs": [], "dead": dead}
	_trees[g.id] = tr
	if opened:
		_bridge_logs(f, tr)

## 橋になった丸太（谷の底から、歩ける高さまで）。
func _bridge_logs(f, tr: Dictionary) -> void:
	var g: Gimmick = tr["g"]
	for i in g.cells.size():
		var c := g.cells[i]
		var base := g.base_height(i)
		var tall: int = (f.map.get_height(c) - base) * StackSprite.LEVEL_PX
		if g.base_water(i):
			tall = maxi(tall, 6)
		var s: StackSprite = f._marker(c, GimmickProps.log_piece(maxi(tall, 6), i == g.cells.size() - 1, tr["dead"]), 0)
		s.base_height = base
		s.turn = turn_of(g.dir)
		s.refresh()
		tr["logs"].append(s)

func _place_board(f, g: Gimmick, opened: bool) -> void:
	var ns: Array = []
	for part in 3:
		var s: StackSprite = f._marker(g.cells[part], GimmickProps.board(part), 0)
		s.turn = turn_of(g.dir)
		s.refresh()
		ns.append(s)
	var b := {"g": g, "nodes": ns, "t": 0.0, "load": null}
	if not opened:
		var prize: String = f._prize_at(g.prize)
		var cage: StackSprite = f._marker(g.cells[2], Props.around(Props.pickup(prize), "cage", prize) if prize != "" else Props.bars(), 1)
		cage.lift_px = 2.0
		cage.refresh()
		b["load"] = cage
	_boards[g.id] = b

func _place_grass(f, g: Gimmick) -> void:
	var gr := {"g": g, "fire": GrassFire.new(g.cells, g.dir), "nodes": {}, "ash": {}}
	for c in g.cells:
		gr["nodes"][c] = _grass_node(f, g, c)
	_grass[g.id] = gr

func _grass_node(f, g: Gimmick, c: Vector2i) -> StackSprite:
	var s: StackSprite = f._marker(c, GimmickProps.dry_grass(posmod(c.x * 5 + c.y * 3, 3)), 0, false)
	s.turn = turn_of(g.dir)
	s.refresh()
	return s

func _place_tank(f, g: Gimmick) -> void:
	var lo := g.cells[0]
	for c in g.cells:
		lo = Vector2i(mini(lo.x, c.x), mini(lo.y, c.y))
	var ns: Array = []
	for c in g.cells:
		var side := Vector2i(1 if c.x > lo.x else -1, 1 if c.y > lo.y else -1)
		ns.append(f._marker(c, GimmickProps.tank(side.x, side.y, g.dir), 1))
	_tanks[g.id] = {"g": g, "nodes": ns}

func _place_thief(f, g: Gimmick) -> void:
	var t := Thief.new(f.map, g.cells[0])
	t.forbidden = f.area.entry_safe_cells()
	for o: Gimmick in f.area.gimmicks:
		if o != g:
			for c in o.cells + o.trigger + o.guard:
				t.forbidden[c] = true
	for c in f.area.pickups:
		t.forbidden[c[0]] = true
	t.forbidden.erase(t.home)
	var s: StackSprite = f._marker(g.cells[0], GimmickProps.thief().frame("idle", 0), 1)
	s.always_redraw = true
	s.sort_radius = 5.0
	s.shadow_radius = 5.0
	_thieves[g.id] = {"g": g, "thief": t, "node": s, "anim": DirAnim.new(), "walked": 0.0, "dodge": 0.0}

# ---------------------------------------------------------------- 宝

## 拾いもの i の場所（小鬼が落とした宝・ふつうはデータのマスの中心）。
func pickup_pos(f, i: int) -> Vector2:
	return _dropped.get(i, HeightMap.cell_center(f.area.pickups[i][0]))

func pickup_cell(f, i: int) -> Vector2i:
	return HeightMap.world_to_cell(pickup_pos(f, i))

## まだ取れない宝か（閉じた仕掛けの中・飛んでいる途中）。
func sealed(f, i: int) -> bool:
	if _in_air.has(i):
		return true
	for g: Gimmick in f.area.gimmicks:
		if g.prize == f.area.pickups[i][0] and not f.run.is_gimmick_open(g.id):
			return true
	return false

func _prize_index(f, g: Gimmick) -> int:
	for i in f.area.pickups.size():
		if f.area.pickups[i][0] == g.prize and not f.run.is_picked(f.area.pickup_id(i)):
			return i
	return -1

func _show_prize(f, i: int) -> void:
	var node = f._pickup_nodes.get(i)
	if node == null or not is_instance_valid(node):
		return
	node.world_pos = pickup_pos(f, i)
	node.base_height = f.map.get_height(pickup_cell(f, i))
	node.lift_px = 0.0
	node.force_hidden = f.pickup_sealed(i)
	node.refresh()

# ---------------------------------------------------------------- 当たったとき

## 剣が大木・小鬼にとどいた。from は切った人の場所。
func cut(f, g: Gimmick, from: Vector2) -> void:
	var tr: Dictionary = _trees.get(g.id, {})
	if tr.is_empty() or tr["state"] != "stand":
		return
	var at := HeightMap.cell_center(tr["cell"])
	tr["dir"] = TreeFall.dir_from(from, at)
	tr["state"] = "fall"
	tr["t"] = 0.0
	Sfx.play("snip", at)
	Sfx.play("rumble", at, -6.0)
	f.camera.shake(1.2)
	f._popup_text(at, f.map.get_height(tr["cell"]) + 4, "たおれるぞ！", GOLD)

## 剣を振った（reach は剣の長さの倍率、around は回転斬り）。
func on_sword(f, reach: float, around := false) -> void:
	var mv: PlayerMover = f.player.mover
	for th: Dictionary in _thieves.values():
		var t: Thief = th["thief"]
		if Sword.hits_around(mv.pos, mv.height, t.pos, t.height, reach + 0.25) if around \
				else Sword.hits(mv.pos, mv.height, mv.facing, t.pos, t.height, false, reach + 0.25):
			_catch(f, th)

## 鉄球が着いた。
func on_ball(f, land: Vector2, h: int, levels: int) -> void:
	for b: Dictionary in _boards.values():
		if LaunchBoard.on_board(b["g"], land):
			_launch(f, b, levels)
	for th: Dictionary in _thieves.values():
		if (th["thief"] as Thief).hit_by_ball(land, h, IronBall.HIT_RADIUS):
			_catch(f, th)

func on_bomb(f, at: Vector2, radius: float) -> void:
	for th: Dictionary in _thieves.values():
		if (th["thief"] as Thief).pos.distance_to(at) <= radius + Thief.BODY:
			_catch(f, th)

## 矢と魔法は、小鬼がかわす。
func on_shot(f, at: Vector2, radius: float) -> void:
	for th: Dictionary in _thieves.values():
		var t: Thief = th["thief"]
		if th["dodge"] <= 0.0 and t.state != Thief.State.CAUGHT and t.pos.distance_to(at) <= radius + Thief.BODY + 4.0:
			th["dodge"] = DODGE_SECONDS
			f._popup_text(t.pos, t.height + 2, "ひらり！", GRAY)
			Sfx.play("miss", t.pos)

## 炎が point のまわり radius に当たった。枯れ草に火がつく。
func ignite(f, point: Vector2, radius: float) -> void:
	for gr: Dictionary in _grass.values():
		var fire: GrassFire = gr["fire"]
		for c in fire.touching(point, radius):
			if fire.ignite(c):
				_flame(f, gr, c)

# ---------------------------------------------------------------- 毎フレーム

func step(f, delta: float) -> void:
	for tr: Dictionary in _trees.values():
		_step_tree(f, tr, delta)
	for b: Dictionary in _boards.values():
		if b["t"] > 0.0:
			b["t"] -= delta
			if b["t"] <= 0.0:
				_tilt(b, false)
	for a: Dictionary in _arches.values():
		_step_arch(f, a, delta)
	for gr: Dictionary in _grass.values():
		_step_grass(f, gr, delta)
	for i in range(_floods.size() - 1, -1, -1):
		if _step_flood(f, _floods[i], delta):
			_floods.remove_at(i)
	for th: Dictionary in _thieves.values():
		_step_thief(f, th, delta)
	for i in range(_flights.size() - 1, -1, -1):
		if _step_flight(f, _flights[i], delta):
			_flights.remove_at(i)

func _playing(f) -> bool:
	return f.area_state.result == AreaState.Result.PLAYING

func _dust(f, pos: Vector2, h: int, levels: int) -> void:
	var d := ImpactDust.new()
	d.setup(f.camera, pos, h, levels)
	f._area_root.add_child(d)

# ---- 倒れる大木

func _step_tree(f, tr: Dictionary, delta: float) -> void:
	var node: StackSprite = tr["node"]
	if tr["state"] in ["stand", "open"] or not is_instance_valid(node):
		return
	tr["t"] += delta
	match tr["state"]:
		"fall":
			var k: float = tr["t"] / TreeFall.FALL_TIME
			node.turn = turn_of(tr["dir"])
			node.set_model(GimmickProps.tree_falling(k * k, tr["dead"]))
			node.queue_redraw()
			if k >= 1.0:
				_tree_down(f, tr)
		"lie":
			if tr["t"] >= TreeFall.LIE_TIME:
				for s in tr["logs"]:
					if is_instance_valid(s):
						_dust(f, s.world_pos, s.base_height, 1)
						s.queue_free()
				tr["logs"].clear()
				tr["state"] = "stump"
				tr["t"] = 0.0
		"stump":
			if tr["t"] >= TreeFall.REGROW:
				tr["state"] = "stand"
				node.set_model(GimmickProps.tree(tr["dead"]))
				node.queue_redraw()
				Sfx.play("lift", node.world_pos, -8.0)
				_dust(f, node.world_pos, node.base_height, 2)

## 地面に着いた：先にいた敵を押しつぶす。橋になる向きなら、谷にかかる。
func _tree_down(f, tr: Dictionary) -> void:
	var g: Gimmick = tr["g"]
	var c: Vector2i = tr["cell"]
	var d: Vector2i = tr["dir"]
	var h: int = f.map.get_height(c)
	var lane := TreeFall.lane(f.map, c, d)
	var node: StackSprite = tr["node"]
	node.turn = 0.0
	node.set_model(GimmickProps.stump(tr["dead"]))
	node.queue_redraw()
	f.camera.shake(3.5)
	Sfx.play("break", node.world_pos)
	for i in lane.size():
		_dust(f, HeightMap.cell_center(lane[i]), f.map.get_height(lane[i]), 4)
	_leaves(f, c + d * 2, h, tr["dead"])
	if _playing(f):
		for e in f.targets():
			if e.walker.height > h or not _in_lane(e.walker.pos, lane, f.body_extra(e)):
				continue
			f._popup_text(e.walker.pos, e.walker.height + 3, "押しつぶした！", GOLD)
			f.damage_target(e, TreeFall.damage(e.walker.max_hp, not (e is Enemy)), HeightMap.cell_center(c), "", GOLD, "boulder", TREE_KNOCK)
			if e is Enemy and e.walker.alive:
				e.stun(1.2)
	if d == g.dir and _playing(f):
		tr["state"] = "open"
		f.open_gimmick(g)
		return
	tr["state"] = "lie"
	tr["t"] = 0.0
	for i in lane.size():
		var s: StackSprite = f._marker(lane[i], GimmickProps.log_piece(8, i == lane.size() - 1, tr["dead"]), 1)
		s.turn = turn_of(d)
		s.refresh()
		tr["logs"].append(s)
	f.notice("大木が 倒れた！\nむこうの 高台へ 倒せば、橋に なりそうだ", 2.5)

static func _in_lane(p: Vector2, lane: Array[Vector2i], extra: float) -> bool:
	for c in lane:
		var lo := Vector2(c) * HeightMap.CELL_PX
		if p.distance_to(p.clamp(lo, lo + Vector2.ONE * HeightMap.CELL_PX)) <= 2.0 + extra:
			return true
	return false

func _leaves(f, c: Vector2i, h: int, dead: bool) -> void:
	var col := Color("6fbf52") if not dead else Color("8a7a6c")
	var s := HitSpark.new()
	s.setup(f.camera, HeightMap.cell_center(c), h * StackSprite.LEVEL_PX + 6.0, 2.0, col)
	f._area_root.add_child(s)

# ---- 跳ね台

func _tilt(b: Dictionary, hit: bool) -> void:
	for part in 3:
		var s: StackSprite = b["nodes"][part]
		if is_instance_valid(s):
			s.set_model(GimmickProps.board(part, hit))
			s.queue_redraw()

func _launch(f, b: Dictionary, levels: int) -> void:
	var g: Gimmick = b["g"]
	var far := g.cells[2]
	var at := HeightMap.cell_center(far)
	var h: int = f.map.get_height(far)
	b["t"] = BOARD_SECONDS
	_tilt(b, true)
	Sfx.play("switch", at)
	f.camera.shake(1.0 + levels * 0.8)
	var load = b["load"]
	if load != null and is_instance_valid(load):
		if levels >= LaunchBoard.OPEN_LEVELS:
			var i := _prize_index(f, g)
			b["load"] = null
			if i >= 0:
				_in_air[i] = true
			Sfx.play("throw", at)
			_flights.append({"node": load, "from": at, "to": HeightMap.cell_center(g.prize), "h0": h, "h1": f.map.get_height(g.prize),
				"hop": LaunchBoard.hop_px(levels) + 10.0, "t": 0.0, "seconds": LaunchBoard.FLY_TIME, "done": _cage_down.bind(i)})
			f.open_gimmick(g)
		else:
			_flights.append({"node": load, "from": at, "to": at, "h0": h, "h1": h, "hop": LaunchBoard.hop_px(levels), "t": 0.0,
				"seconds": 0.35, "done": Callable()})
			f.notice("おりが 少し はねた。\nもっと 高い所から 鉄球を 落とそう", 2.5)
	for e in f.targets():
		if e is Enemy and not e.airborne() and not e.walker.flying and absi(e.walker.height - h) <= 0 \
				and e.walker.pos.distance_to(at) <= LAUNCH_REACH + f.body_extra(e):
			_throw_enemy(f, g, e, maxi(1, levels))

## おりが着いて こわれ、宝が出る。
func _cage_down(f, fl: Dictionary, i: int) -> void:
	_in_air.erase(i)
	if is_instance_valid(fl["node"]):
		fl["node"].queue_free()
	_dust(f, fl["to"], fl["h1"], 3)
	Sfx.play("break", fl["to"])
	f.camera.shake(1.5)
	if i >= 0:
		_show_prize(f, i)

func _throw_enemy(f, g: Gimmick, e: Enemy, levels: int) -> void:
	var from := HeightMap.cell_center(e.walker.cell())
	var to_cell := LaunchBoard.landing(f.map, e.walker.cell(), g.dir, LaunchBoard.cells_for(levels), e.walker.height)
	var h0 := e.walker.height
	var h1: int = f.map.get_height(to_cell)
	e.stun(LAUNCH_STUN)
	f._popup_text(e.walker.pos, h0 + 3, "はね飛ばした！", GOLD)
	_flights.append({"enemy": e, "from": from, "to": HeightMap.cell_center(to_cell), "h0": h0, "h1": h1, "hop": LaunchBoard.hop_px(levels),
		"t": 0.0, "seconds": LaunchBoard.FLY_TIME, "levels": levels, "done": _enemy_down})

func _enemy_down(f, fl: Dictionary) -> void:
	var e = fl["enemy"]
	if not is_instance_valid(e) or not e.walker.alive:
		return
	e.tossed = -1.0
	_dust(f, e.walker.pos, e.walker.height, 3)
	if _playing(f):
		f.damage_target(e, LaunchBoard.damage(e.walker.max_hp, fl["levels"] + maxi(0, fl["h0"] - fl["h1"])), fl["from"], "", GOLD, "boulder", 0.0)

## 飛んでいる物を進める。着いたら true。
func _step_flight(f, fl: Dictionary, delta: float) -> bool:
	fl["t"] += delta
	var k := clampf(fl["t"] / fl["seconds"], 0.0, 1.0)
	var pos: Vector2 = (fl["from"] as Vector2).lerp(fl["to"], k)
	var up: float = lerpf(float(fl["h0"]), float(fl["h1"]), k) * StackSprite.LEVEL_PX + 4.0 * float(fl["hop"]) * k * (1.0 - k)
	var hh: int = fl["h1"] if k >= 0.5 else fl["h0"]
	if fl.has("enemy"):
		var e = fl["enemy"]
		if not is_instance_valid(e) or not e.walker.alive:
			return true
		e.walker.pos = pos
		e.walker.height = hh
		e.tossed = maxf(0.0, up - hh * StackSprite.LEVEL_PX)
	else:
		var s = fl["node"]
		if not is_instance_valid(s):
			return true
		s.world_pos = pos
		s.base_height = hh
		s.lift_px = up - hh * StackSprite.LEVEL_PX
	if k < 1.0:
		return false
	var done: Callable = fl["done"]
	if done.is_valid():
		done.call(f, fl)
	return true

# ---- 重なる門

func _step_arch(f, a: Dictionary, delta: float) -> void:
	var g: Gimmick = a["g"]
	var p := HeightMap.cell_center(g.cells[0])
	var q := HeightMap.cell_center(g.cells[1])
	var on: bool = TwinArch.linked(f.camera.angle, p, q) or f.run.is_gimmick_open(g.id)
	a["glow"] = 1.0 if on else TwinArch.glow(f.camera.angle, p, q)
	for s: StackSprite in a["nodes"]:
		if is_instance_valid(s):
			s.turn = f.camera.angle
			if s.get_meta("lit", false) != on:
				s.set_meta("lit", on)
				s.set_model(GimmickProps.arch(on))
				s.queue_redraw()
				if on and s == a["nodes"][0]:
					Sfx.play("seal", s.world_pos, -6.0)
	if not _playing(f) or not f.player.controllable:
		return
	var mv: PlayerMover = f.player.mover
	var c := mv.cell()
	if a["at"] != Gimmick.NONE:
		if c != a["at"]:
			a["at"] = Gimmick.NONE  # 門から出た
		return
	if not on or not g.cells.has(c) or mv.height != f.map.get_height(c) or mv.pos.distance_to(HeightMap.cell_center(c)) > 6.0:
		return
	var to := g.other(c)
	a["at"] = to
	f.effect_at(Props.rain_ring(12.0), HeightMap.cell_center(c), mv.height, 0.4)
	mv.place(to)
	f.effect_at(Props.rain_ring(12.0), HeightMap.cell_center(to), mv.height, 0.4)
	Sfx.play("teleport", mv.pos)
	if not f.run.is_gimmick_open(g.id):
		f.open_gimmick(g)

# ---- 枯れ草の原

func _flame(f, gr: Dictionary, c: Vector2i) -> void:
	var pos := HeightMap.cell_center(c)
	var h: int = f.map.get_height(c)
	for off in [Vector2(-3.5, 1.5), Vector2(3.5, -2.0)]:
		var s: StackSprite = f._effect_sprite(Props.flame(f.rng.randi() % 3), pos + off, h, 0.0, GrassFire.BURN)
		s.set_meta("hold", true)
	Sfx.play("burn", pos, -4.0)
	var g: Gimmick = gr["g"]
	if c == g.prize and not f.run.is_gimmick_open(g.id):
		f.open_gimmick(g)

func _step_grass(f, gr: Dictionary, delta: float) -> void:
	var fire: GrassFire = gr["fire"]
	for c in fire.update(delta):
		_flame(f, gr, c)
	var nodes: Dictionary = gr["nodes"]
	var ash: Dictionary = gr["ash"]
	for c in fire.cells:
		var gone := fire.burnt(c)
		if gone and nodes.has(c):
			nodes[c].queue_free()
			nodes.erase(c)
			ash[c] = f._marker(c, GimmickProps.ash(posmod(c.x + c.y * 2, 3)), 0, false)
		elif not gone and not fire.burning(c) and not nodes.has(c):  # また生えた
			nodes[c] = _grass_node(f, gr["g"], c)
			if ash.has(c):
				ash[c].queue_free()
				ash.erase(c)
	if not fire.any_burning() or not _playing(f):
		return
	for e in f.targets():
		var c: Vector2i = e.walker.cell()
		if fire.burning(c) and e.walker.height == f.map.get_height(c) and not e.walker.flying and not e.walker.is_burning():
			f.damage_target(e, GrassFire.damage(e.walker.max_hp, not (e is Enemy)), HeightMap.cell_center(c), "", Color("ff9a52"), "boulder", 0.0)
			e.walker.burn(Magic.BURN_SECONDS)
	var mv: PlayerMover = f.player.mover
	if fire.burning(mv.cell()) and f.hurt_player(GrassFire.HERO_ATTACK):
		f.notice("あつい！ 火は 風下へ 広がる。\n風上から 火を つけよう", 2.0)

# ---- 高い池の堤

func _flood_from(f, g: Gimmick, path: Dictionary) -> void:
	_floods.append({"g": g, "path": path, "t": 0.0, "wet": {}, "hit": {}, "hero": 0.0})

## 水を進める。流れ終わったら true。
func _step_flood(f, fl: Dictionary, delta: float) -> bool:
	var g: Gimmick = fl["g"]
	fl["t"] += delta
	var path: Dictionary = fl["path"]
	var wet: Dictionary = fl["wet"]
	var dir := Vector2(g.dir)
	for c: Vector2i in path:
		if fl["t"] >= path[c] and not wet.has(c):
			wet[c] = Flood.STAY
			if f.map.is_pit(c) or f.map.is_water(c):
				continue
			var s: StackSprite = f._effect_sprite(GimmickProps.wave(posmod(c.x + c.y * 2, 3)), HeightMap.cell_center(c), f.map.get_height(c), 0.0, Flood.STAY)
			s.turn = turn_of(g.dir)
			s.set_meta("steady", true)
			s.refresh()
	for c: Vector2i in wet:
		wet[c] -= delta
	if _playing(f):
		for e in f.targets():
			if fl["hit"].has(e) or e.walker.flying or wet.get(e.walker.cell(), 0.0) <= 0.0 or e.walker.height > f.map.get_height(e.walker.cell()):
				continue
			fl["hit"][e] = true
			f._popup_text(e.walker.pos, e.walker.height + 2, "押し流した！", GOLD)
			f.damage_target(e, Flood.damage(e.walker.max_hp, not (e is Enemy)), e.walker.pos - dir * 16.0, "", Color("8fd8ff"), "boulder", Flood.PUSH)
		var mv: PlayerMover = f.player.mover
		if wet.get(mv.cell(), 0.0) > 0.0 and fl["hero"] < Flood.HERO_PUSH and f.player.controllable:
			var go := minf(90.0 * delta, Flood.HERO_PUSH - fl["hero"])
			fl["hero"] += go
			var facing := mv.facing
			mv.move(dir * go)
			mv.facing = facing
	return fl["t"] > Flood.STAY + Flood.STEP_TIME * (Flood.LENGTH + 6)

# ---- 逃げる小鬼

func _step_thief(f, th: Dictionary, delta: float) -> void:
	var t: Thief = th["thief"]
	th["dodge"] = maxf(0.0, th["dodge"] - delta)
	if t.state == Thief.State.CAUGHT or not is_instance_valid(th["node"]):
		return  # つかまったあとは、絵がもう消えている（型の付いた変数に入れるとエラーになる）
	var s: StackSprite = th["node"]
	var mv: PlayerMover = f.player.mover
	var was := t.state
	var before := t.pos
	if _playing(f):
		t.update(delta, mv.pos, mv.height)
	th["walked"] += t.pos.distance_to(before)
	if was == Thief.State.WAIT and t.state == Thief.State.RUN:
		f._popup_text(t.pos, t.height + 3, "！", GOLD)
		Sfx.play("coin", t.pos)
	elif was == Thief.State.RUN and t.state == Thief.State.PANT:
		f._popup_text(t.pos, t.height + 3, "ぜえ ぜえ…", GRAY)
	var anim: DirAnim = th["anim"]
	anim.step("pant" if t.state == Thief.State.PANT else ("walk" if t.moving() else ""), delta)
	s.world_pos = t.pos
	s.base_height = t.height
	s.turn = t.facing.angle() - PI / 2
	s.set_model(anim.pick(GimmickProps.thief(), th["walked"] / THIEF_STRIDE))
	if _playing(f) and t.touched(mv.pos, mv.height):
		_catch(f, th)

func _catch(f, th: Dictionary) -> void:
	var t: Thief = th["thief"]
	if t.state == Thief.State.CAUGHT or not _playing(f):
		return
	t.catch_it()
	var g: Gimmick = th["g"]
	var i := _prize_index(f, g)
	if i >= 0:
		_dropped[i] = HeightMap.cell_center(t.cell())
	if is_instance_valid(th["node"]):
		th["node"].queue_free()
	_dust(f, t.pos, t.height, 4)
	f.open_gimmick(g)

## 動く絵（描く順を足元でそろえる。field.overlap_sprites）。
func sprites() -> Array:
	var out: Array = []
	for th: Dictionary in _thieves.values():
		if is_instance_valid(th["node"]) and not th["node"].is_queued_for_deletion():
			out.append(th["node"])
	for fl in _flights:
		if fl.has("node") and is_instance_valid(fl["node"]) and not fl["node"].is_queued_for_deletion():
			out.append(fl["node"])
	return out

# ---------------------------------------------------------------- 画面の確認（--gimmick=<id>）

## 仕掛けを使う所に立ち、0.6秒後に、遊ぶときと同じ操作（剣・鉄球・炎・爆弾・歩く）で動かす。
## 効き目が見えるように、近くの敵を2体、当たる所へ連れてくる。立つマスを返す。
func show_off(f, id: String, act: bool) -> Vector2i:
	var g: Gimmick = null
	for o: Gimmick in f.area.gimmicks:
		if o.id == id:
			g = o
	if g == null:
		return f.player.mover.cell()
	var inv: Inventory = f.run.inventory
	for item in ["sword_1", "staff_fire_3"]:
		inv.equipment.gain(item)
	f.apply_stats()
	var mv: PlayerMover = f.player.mover
	var stand := g.cells[0]
	var foes: Array[Vector2i] = []
	var slot := Hotbar.Item.IRON_BALL
	var go := Callable()
	match g.kind:
		Gimmick.Kind.TREE:
			stand = g.trigger[0] - g.dir
			foes = [g.trigger[0] + g.dir * 2]
			slot = Hotbar.Item.SWORD
			go = func():
				mv.facing = Vector2(g.dir)
				f.swing_sword()
		Gimmick.Kind.LAUNCH:
			stand = g.cells[0] - g.dir
			foes = [g.cells[2] + Vector2i(g.dir.y, g.dir.x)]
			go = func(): f.ball.rules_ball.drop_at(mv, f.map, HeightMap.cell_center(g.cells[0]))
		Gimmick.Kind.ARCH:  # カメラを重なる向きまで回して、門へ歩いて入る
			var view := TwinArch.view_angle(HeightMap.cell_center(g.cells[0]), HeightMap.cell_center(g.cells[1]))
			f.camera.angle = view + 0.9
			stand = g.cells[0] + Vector2i(1, 1)
			go = func():
				var t: Tween = f.create_tween()
				t.tween_property(f.camera, "angle", view, 1.2)
				t.tween_interval(0.5)
				t.tween_method(func(_k): _walk_to(mv, HeightMap.cell_center(g.cells[0])), 0.0, 1.0, 0.6)
		Gimmick.Kind.GRASS:
			stand = g.cells[0] - g.dir * 2
			foes = [g.cells[0] + g.dir * 2, g.prize]
			slot = Hotbar.Item.STAFF
			go = func():
				f.player.anim.play_cast()
				ignite(f, HeightMap.cell_center(g.cells[0]), 2.0)
		Gimmick.Kind.DAM:
			stand = g.cells[0] - g.dir * 3
			var side := Vector2i(g.dir.y, g.dir.x)
			for c: Vector2i in [g.trigger[0] - side * 3, g.trigger[1] + side * 3]:  # 流れが見える、横がわ
				if f._walkable(c + g.dir) and f.map.get_height(c + g.dir) == f.map.get_height(g.cells[0]):
					stand = c + g.dir
			foes = [g.trigger[0] + g.dir * 2, g.trigger[1] + g.dir * 3]
			go = func(): FieldMagic.throw_bomb(f, HeightMap.cell_center(g.cells[0]) - Vector2(g.dir) * 12.0, 30)
		Gimmick.Kind.THIEF:  # 追いかけて、息が切れたところをつかまえる
			for d: Vector2i in HeightPath.DIRS:
				if f._walkable(g.cells[0] + d * 3):
					stand = g.cells[0] + d * 3
			go = func():
				var t: Tween = f.create_tween()
				t.tween_method(func(_k):
					if _thieves.has(g.id) and _thieves[g.id]["thief"].state != Thief.State.CAUGHT:
						_walk_to(mv, _thieves[g.id]["thief"].pos), 0.0, 1.0, 8.0)
	f.hotbar.select_slot(slot + 1, inv.equipment)
	mv.facing = Vector2(g.dir) if g.dir != Vector2i.ZERO else Vector2.DOWN
	f._start_hint_time = 0.0
	var n := 0
	for e in f.enemies:
		if n < foes.size() and not e.walker.flying:
			e.walker.pos = HeightMap.cell_center(foes[n])
			e.walker.height = f.map.get_height(foes[n])
			e.stun(20.0)
			n += 1
	if act and go.is_valid():
		f.get_tree().create_timer(0.6).timeout.connect(go)
	return stand

static func _walk_to(mv: PlayerMover, to: Vector2) -> void:
	mv.move((to - mv.pos).limit_length(2.0))

# ---------------------------------------------------------------- 開いたとき（field.gd の open_gimmick から）

## 開ける前に、地図の形から決めておくこと（水の流れる道）。
func before_open(f, g: Gimmick) -> void:
	if g.kind == Gimmick.Kind.DAM:
		_flood_from(f, g, Flood.path(f.map, g.cells, g.dir))

func opened(f, g: Gimmick) -> void:
	var i := _prize_index(f, g) if g.prize != Gimmick.NONE else -1
	match g.kind:
		Gimmick.Kind.TREE:
			f.notice("大木が 倒れて、\nむこうへ 橋が かかった！", 2.0)
			Sfx.play("bridge")
			var tr: Dictionary = _trees[g.id]
			tr["state"] = "open"
			tr["node"].draw_bias = 0
			_bridge_logs(f, tr)
			_lift_with_ground(f, g.cells)
		Gimmick.Kind.LAUNCH:
			f.notice("おりが 飛んだ！", 1.5)
		Gimmick.Kind.ARCH:
			f.notice("二つの 門が つながった！\nもう いつでも 通れる", 2.5)
		Gimmick.Kind.GRASS:
			f.notice("草の 下から 宝が 出てきた！", 2.0)
			Sfx.play("chest", HeightMap.cell_center(g.prize), -4.0)
		Gimmick.Kind.DAM:
			f.notice("堤が こわれて、\n水が あふれた！", 2.0)
			f.camera.shake(3.5)
			Sfx.play("break")
			Sfx.play("splash", HeightMap.cell_center(g.cells[0]))
			Sfx.play("rumble")
			for s in _tanks.get(g.id, {}).get("nodes", []):
				if is_instance_valid(s):
					s.queue_free()
			_tanks.erase(g.id)
			for c in g.cells:
				_dust(f, HeightMap.cell_center(c), f.map.get_height(c), 5)
		Gimmick.Kind.THIEF:
			f.notice("小鬼を つかまえた！\n宝を 落としていった", 2.0)
			Sfx.play("coin")
	if i >= 0:
		_show_prize(f, i)

## 谷に橋がかかったとき、そこにいた人と敵を、橋の上へ上げる。
static func _lift_with_ground(f, cells: Array[Vector2i]) -> void:
	var mv: PlayerMover = f.player.mover
	if cells.has(mv.cell()):
		mv.height = f.map.get_height(mv.cell())
	for e in f.targets():
		if not e.walker.flying and cells.has(e.walker.cell()):
			e.walker.height = f.map.get_height(e.walker.cell())

## 門の上の光の柱と、枯れ草の上を吹く風。
class _Overlay extends Node2D:
	const RUNE := Color("7cf5ff")
	var camera: StackCamera
	var map: HeightMap
	var gims: FieldGimmicks
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		if camera == null or gims == null:
			return
		for a: Dictionary in gims._arches.values():
			_beams(a)
		for gr: Dictionary in gims._grass.values():
			_wind(gr)

	func _beams(a: Dictionary) -> void:
		var g: Gimmick = a["g"]
		var k: float = a["glow"]
		var pulse := 0.8 + 0.2 * sin(_t * 4.0)
		for c in g.cells:
			var foot := camera.world_to_screen(HeightMap.cell_center(c), map.get_height(c) * StackSprite.LEVEL_PX + 25.0).round()
			var tall := 14.0 + 46.0 * k
			for y in int(tall / 2.0):
				var fade := 1.0 - y * 2.0 / tall
				draw_rect(Rect2(foot.x - 1.5, foot.y - y * 2.0 - 2.0, 3.0, 1.0), Color(RUNE, (0.18 + 0.6 * k) * fade * pulse))

	func _wind(gr: Dictionary) -> void:
		var g: Gimmick = gr["g"]
		var dir := Vector2(g.dir)
		var lo := Vector2(g.cells[0])
		var hi := lo
		for c in g.cells:
			lo = lo.min(Vector2(c))
			hi = hi.max(Vector2(c) + Vector2.ONE)
		lo *= HeightMap.CELL_PX
		hi *= HeightMap.CELL_PX
		var mid := (lo + hi) * 0.5
		var half := (hi - lo) * 0.5
		var along := absf(dir.x) * half.x + absf(dir.y) * half.y + 10.0
		var across := absf(dir.y) * half.x + absf(dir.x) * half.y
		var side := Vector2(dir.y, dir.x)
		var h: float = map.get_height(g.cells[0]) * StackSprite.LEVEL_PX
		for i in 5:
			var phase := fposmod(_t * 0.55 + i * 0.37, 1.0)
			var p := mid + dir * lerpf(-along, along, phase) + side * across * (fposmod(i * 0.618, 1.0) * 1.8 - 0.9)
			var a := 0.55 * sin(phase * PI)
			for n in 6:
				var q := camera.world_to_screen(p - dir * n * 1.6, h + 13.0 + sin(phase * 9.0 + i + n * 0.3) * 1.5).round()
				draw_rect(Rect2(q, Vector2(1.0, 0.5)), Color(1, 1, 0.92, a * (1.0 - n / 6.0)))
