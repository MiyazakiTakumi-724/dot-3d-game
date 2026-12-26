class_name FieldVillage
extends RefCounted
## 灯りの村の跡（エリア mv_5。2026-12-27）の、歩ける所だけの物：開いたままの裏口・もえつきた広場の火・裏口をふさぐ黒い霧。
## 場所は VillagePlaces。火は、闇の王を倒すと ともる。

const FOG_FADE := 1.6  ## 霧が晴れる秒

## エリアを作ったとき（field.enter_area から）。
static func place(f) -> void:
	if f.area.id != VillagePlaces.AREA:
		return
	_put(f, StoryProps.model("backgate_open"), Vector2(VillagePlaces.GATE))
	var lit: bool = f.run.is_boss_defeated(Story.DARK_KING)
	f.village_fire = _put(f, ActorModels.lantern(lit), VillagePlaces.FIRE)
	for x in [floori(VillagePlaces.FIRE.x), ceili(VillagePlaces.FIRE.x)]:
		f.map.set_blocker(VillagePlaces.field_cell(Vector2i(x, int(VillagePlaces.FIRE.y))), HeightMap.Blocker.NPC)
	if lit:
		_shine(f)

## 闇の王を倒した：広場の火が、十年ぶりに ともる。
static func relight(f) -> void:
	if f.area.id != VillagePlaces.AREA or not is_instance_valid(f.village_fire):
		return
	f.village_fire.set_model(ActorModels.lantern(true))
	Sfx.play("fire", f.village_fire.world_pos)
	_shine(f)

## 門の霧を、ゆっくり うずまかせる（_close_gate から。i は何番目か）。
static func drift(s: StackSprite, i: int) -> void:
	s.modulate.a = 0.8
	s.always_redraw = true
	s.shadow_radius = 0.0
	var from := i * 1.7
	s.turn = from
	s.create_tween().set_loops().tween_property(s, "turn", from + (TAU if i % 2 == 0 else -TAU), 16.0).from(from)

## 門の霧（_close_gate の絵）を、うすくして消す。
static func clear_fog(nodes: Array) -> void:
	for s in nodes:
		if is_instance_valid(s):
			var t: Tween = s.create_tween()
			t.tween_property(s, "modulate:a", 0.0, FOG_FADE)
			t.tween_callback(s.queue_free)

static func _put(f, model: VoxelModel, at: Vector2) -> StackSprite:
	var s: StackSprite = f._marker(VillagePlaces.field_cell(Vector2i(at)), model, 1)
	s.world_pos = HeightMap.cell_center(VillagePlaces.OFFSET) + at * HeightMap.CELL_PX
	s.refresh()
	return s

static func _shine(f) -> void:
	f._home_lights.append([f.village_fire.world_pos, f.village_fire.base_height * StackSprite.LEVEL_PX + 10.0, 78.0, 0.95, 0.85])
