class_name FlatPlay
extends RefCounted
## 場面を、昔のRPGのような平らなドット絵で見せる（2026-12-26 の見本）。人の動きや言葉は、立体の場面と同じ命令がそのまま使える。
## 舞台の "flat" に {solid 立体だけに出る人の列, paint 絵だけに出る人の列, grade 色, tint, lens, carpet 城の石畳を赤いじゅうたんにする列, unseen 絵では まっくらな所（Rect2i の列）} を入れると、平らな絵で始まる。足した命令：
## f_grade 色の名前 [秒]／f_orb 人 人 [秒]（光がわたる）／f_glow 人 強さ／
## f_star 始まり 終わり [秒]（画面の点から点へ、流れ星）／
## f_sky 1か0（村から見上げた夜の塔の絵を出す・消す。暗くしている間に使う）／f_torch 窓 [秒]（ガルドのたいまつが、塔の窓に見える。0〜4 は窓、5 はてっぺん、-1 は消える）／
## f_eye 1か0（塔の目がひらく・とじる）／
## f_rise 人 [秒]（その人から輪が広がり、輪の中が立体に変わる）／f_turn 角度 案内（遊ぶ人が回すと、絵がうすい板だと分かる）

const GRADES := {"day": Color(1, 1, 1), "dusk": Color(1.04, 0.86, 0.74), "eve1": Color(0.56, 0.47, 0.66), "eve2": Color(0.7, 0.58, 0.68), "eve3": Color(0.86, 0.72, 0.71), "night": Color(0.46, 0.52, 0.94), "omen": Color(0.62, 0.5, 0.86), "burn": Color(0.92, 0.5, 0.44)}
const STEPS := 4.0  ## 色は、この段数でぱっぱっと変わる

var scene: Cutscene
var card: FlatCard

func setup(c: Cutscene, layer: CanvasLayer) -> void:
	scene = c
	_new_card(layer, 0)

func _new_card(layer: Node, at: int) -> void:
	card = FlatCard.new()
	card.visible = false
	layer.add_child(card)
	layer.move_child(card, at)

func is_on() -> bool:
	return card.visible

func open(o: Dictionary, map: HeightMap, deco: Dictionary) -> void:
	close()
	card.visible = true
	card.stage.setup(scene, map, deco)
	card.stage.carpet = o.get("carpet", [])
	card.stage.solid_only = o.get("solid", [])
	card.stage.unseen = o.get("unseen", [])
	for id in o.get("paint", []):
		if scene._actors.has(id):
			scene._actors[id].paint_only = true
			scene._actors[id].sync(0.0)
	card.lens = o.get("lens", 0.0)
	card.tint = o.get("tint", 0.0)
	card.grade = GRADES[o.get("grade", "day")]
	scene.box.set_retro(true)
	scene.overlay.bars_want = 0.0
	scene.overlay.bars = 0.0
	scene.overlay.head_up = 7.0
	card.update(0.0)

func close() -> void:
	if card.visible:
		var layer := card.get_parent()
		var old := card
		_new_card(layer, old.get_index())
		old.queue_free()
		scene.box.set_retro(false)
		scene.overlay.head_up = 0.0
		scene.overlay.bars_want = 1.0
	scene.camera.rise_r = INF

func update(real: float) -> void:
	if card.visible:
		card.update(real)

## 昔のRPGの人は、ななめに歩かない。横と縦だけの道にする。
## 曲がる角は、長いほうへ先に歩く形にするが、家や木に ぶつかるなら もう片方、どちらもだめなら マスをたどって回りこむ。
static func square(from: Vector2, path: Array[Vector2], map: HeightMap = null) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var p := from
	for to in path:
		if absf(to.x - p.x) > 1.0 and absf(to.y - p.y) > 1.0:
			var across := Vector2(to.x, p.y)
			var down := Vector2(p.x, to.y)
			var corners := [across, down] if absf(to.x - p.x) > absf(to.y - p.y) else [down, across]
			var walls := corners.map(func(c: Vector2) -> int: return _walls(map, p, c, to))
			if mini(walls[0], walls[1]) > 0:
				var way := HeightPath.find(map, HeightMap.world_to_cell(p), HeightMap.world_to_cell(to), 1, 3)
				if not way.is_empty():
					var cells: Array[Vector2] = []
					cells.assign(way.map(func(c: Vector2i) -> Vector2: return HeightMap.cell_center(c)))
					out.append_array(square(p, cells))
					p = cells[-1]
					corners = [Vector2(to.x, p.y)]
					walls = [0, 0]
			out.append(corners[0 if walls[0] <= walls[-1] else 1])
		out.append(to)
		p = to
	return out

## a から角 c を通って b まで歩くと、いくつの壁のマスを通るか（a と b のマスは数えない）
static func _walls(map: HeightMap, a: Vector2, c: Vector2, b: Vector2) -> int:
	if map == null:
		return 0
	var ends := [HeightMap.world_to_cell(a), HeightMap.world_to_cell(b)]
	var hit := {}
	for leg in [[a, c], [c, b]]:
		var n := maxi(1, ceili(leg[0].distance_to(leg[1]) / 4.0))
		for i in n + 1:
			var cell := HeightMap.world_to_cell(leg[0].lerp(leg[1], float(i) / n))
			if cell not in ends and map.is_wall(cell):
				hit[cell] = true
	return hit.size()

func begin(step: Array) -> Dictionary:
	var arg := func(i: int, default): return step[i] if step.size() > i else default
	match step[0]:
		"f_grade":
			var c0 := card.grade
			var c1: Color = GRADES[step[1]]
			var on := card
			return Cutscene._tween(arg.call(2, 0.8), func(k: float):
				if is_instance_valid(on):
					on.grade = c0.lerp(c1, ceilf(k * STEPS) / STEPS))
		"f_orb":
			card.stage.orbs.append([step[1], step[2], 0.0, arg.call(3, 1.2)])
			Sfx.play("seal", null, -4.0)
			return Cutscene._tween(arg.call(3, 1.2), func(_k: float): pass)
		"f_star":
			card.stage.stars.append([step[1], step[2], 0.0, arg.call(3, 1.1)])
			Sfx.play("seal", null, -9.0, 0.2)
			return Cutscene._tween(arg.call(3, 1.1), func(_k: float): pass)
		"f_sky":  # 夜の色は、絵のほうに入っている
			card.stage.sky = {"on": bool(step[1]), "torch": -1, "eye": false}
			if step[1]:
				card.grade = GRADES["day"]
		"f_torch":  # 窓と窓の間は、壁のかげで見えない
			var m := card.stage
			m.sky["torch"] = -1
			return Cutscene._tween(arg.call(2, 0.9), func(k: float):
				if is_instance_valid(m) and k >= 1.0:
					m.sky["torch"] = step[1])
		"f_eye":
			card.stage.sky["eye"] = bool(step[1])
		"f_glow":
			card.stage.glow[step[1]] = step[2]
		"f_rise":
			return _rise(step[1], arg.call(2, 2.4))
		"f_turn":
			return _turn(step[1], arg.call(2, ""), arg.call(3, 12.0))
	return {}

## who から輪が広がり、輪の中が立体の世界に変わる。
func _rise(who: String, seconds: float) -> Dictionary:
	var cam := scene.camera
	var a := scene.actor(who)
	cam.rise_from = a.pos
	cam.rise_floor = a.height * StackSprite.LEVEL_PX
	cam.rise_r = 0.0
	return Cutscene._tween(seconds, func(k: float):
		if k >= 1.0:
			close()
			return
		if not card.visible:
			return
		var r := 300.0 * k * (0.3 + 0.7 * k)
		card.hole_at = card.stage.at(a.pos, a.height * StackSprite.LEVEL_PX)
		card.hole = r
		cam.rise_r = r + 26.0)

## 遊ぶ人がカメラを回す。絵は板になって細くなり、うしろの立体の世界が見えてくる。
func _turn(to: float, hint: String, limit: float) -> Dictionary:
	var cam := scene.camera
	var from := cam.angle
	var span := angle_difference(from, to)
	var look := scene._op_look(to, hint, {"tol": 0.3, "sec": limit})
	return Cutscene._task(func(d: float) -> bool:
		var done: bool = look["tick"].call(d)
		var k := clampf(angle_difference(from, cam.angle) / span, 0.0, 1.0)
		var turned := minf(1.0, k * absf(span) / (PI * 0.5))  # 90度回したところで、板は真横になって見えなくなる
		if card.visible:
			card.angle = turned * PI * 0.5 * signf(span)
			card.size_k = lerpf(1.0, 0.74, smoothstep(0.0, 0.25, turned))
			card.lens = 1.0 - smoothstep(0.0, 0.15, turned) if card.lens > 0.0 else 0.0
			if turned >= 1.0 or done:
				close()
		return done, func():
			look["finish"].call()
			close())
