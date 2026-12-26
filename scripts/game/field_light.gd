class_name FieldLight
extends RefCounted
## 灯りわけ（LightShare）を、遊んでいる流れに入れる（2026-12-26 夜）。Field から状態 f を渡して動かす。

const GOLD := Color(1.0, 0.86, 0.45)
const MOTES := 14  ## 輪のふちに浮かぶ光の粒の数
const MOTE_LIFT := 3.0

static func awake(f) -> bool:
	return LightShare.awake(f.run.flags)

## 足もとに灯りを置く。
static func use(f) -> bool:
	if f.area_state.result != AreaState.Result.PLAYING or f.is_switching() or not f.player.controllable or f.in_title or f.modal_open() or not awake(f):
		return false
	var mv: PlayerMover = f.player.mover
	if not f.light.ready():
		return false
	if f.mana.value < LightShare.COST:
		f.notice("マナが足りない", 1.0)
		return false
	f.light.place(f.map, mv.pos, mv.height, f.mana)
	_clear(f)
	var at := HeightMap.world_to_cell(mv.pos)
	var s: StackSprite = f._marker(at, Props.flame(0), 3, false)
	s.world_pos = mv.pos
	s.base_height = mv.height
	s.refresh()
	f._light_nodes.append(s)
	for i in MOTES:
		var p: Vector2 = mv.pos + Vector2.from_angle(TAU * i / MOTES) * (f.light.radius - 2.0)
		var c := HeightMap.world_to_cell(p)
		if not f.map.in_bounds(c) or f.map.is_wall(c) or f.map.is_void(c) or f.map.is_pit(c) or f.map.get_height(c) > mv.height:
			continue  # 灯りの とどかない所（高い所・壁）には、粒も出さない
		var m: StackSprite = f._marker(c, Props.light_mote(), 3, false)
		m.world_pos = p
		m.lift_px = MOTE_LIFT
		m.refresh()
		f._light_nodes.append(m)
	f.shockwave(mv.pos, mv.height, f.light.radius, GOLD)
	Sfx.play("seal", mv.pos)
	return true

## 毎フレーム：魔物をにぶらせ、見えている幻の橋を つなぎとめる。
static func step(f, delta: float) -> void:
	if f.light.update(delta):
		_clear(f)
		Sfx.play("rest", f.light.pos, -10.0)
	if f.phantom != null:
		f.phantom.held = f.light.holds(f.phantom)
	if not f.light.active:
		return
	for e in f.enemies:
		if is_instance_valid(e) and e.walker.alive and f.light.lights(e.walker.pos, e.walker.height):
			e.walker.slow(LightShare.SLOW)
	var t: float = f._arrow_blink
	for i in f._light_nodes.size():
		var n: StackSprite = f._light_nodes[i]
		if not is_instance_valid(n):
			continue
		n.modulate.a = 0.35 + 0.65 * f.light.strength()
		if i == 0:
			n.set_model(Props.flame(int(t * 8.0) % 3))
		else:
			n.lift_px = MOTE_LIFT + 2.0 * sin(t * 3.0 + i * 1.7)
			n.refresh()

## ボスの構えを削る倍率（灯りの輪の中なら、削れやすい）。
static func guard_mult(f, e) -> float:
	return LightShare.GUARD_MULT if e is Boss and f.light.lights(e.walker.pos, e.walker.height) else 1.0

## 画面の明かり（field._update_lights）。
static func add_lights(f, list: Array, flick: float) -> void:
	if f.light.active:
		var k: float = f.light.strength()
		list.append([f.light.pos, f.light.height * StackSprite.LEVEL_PX + 6.0, f.light.radius * 1.5 * flick, 0.5 + 0.6 * k, 0.4 + 0.8 * k])

## エリアを替えたとき・倒れたときに片付ける（待ち時間は残る）。
static func reset(f) -> void:
	f.light.put_out()
	_clear(f)

static func _clear(f) -> void:
	for n in f._light_nodes:
		if is_instance_valid(n):
			n.queue_free()
	f._light_nodes.clear()
