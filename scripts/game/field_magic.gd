class_name FieldMagic
extends RefCounted
## 弓矢・魔法・道具・爆弾・敵弾の飛行と着弾処理（Field から状態 f を渡して動かす）。

static func magic_aim_at(f, screen: Vector2) -> Dictionary:
	var best = null
	var best_d := 8.0
	for e in f.targets():
		var d := screen.distance_to(f.camera.world_to_screen(e.walker.pos, e.walker.height * StackSprite.LEVEL_PX + 4.0))
		if d < best_d:
			best_d = d
			best = e
	if best != null:
		return {"point": best.walker.pos, "level": best.walker.height, "enemy": best}
	var ground: Vector2 = f.camera.pick_ground(screen, f.map, f.MAX_HEIGHT)
	return {"point": ground, "level": f.map.get_height(HeightMap.world_to_cell(ground)), "enemy": null}

static func spell_point(f, spell: int, aim: Dictionary) -> Vector2:
	var reach := Magic.PILLAR_REACH if spell == Magic.Spell.FIRE_PILLAR else Magic.THUNDER_REACH if spell == Magic.Spell.THUNDER else Magic.RAIN_REACH
	var from: Vector2 = f.player.mover.pos
	var p: Vector2 = aim["point"]
	if p.distance_to(from) > reach:
		p = from + (p - from).normalized() * reach
	return p

static func cast_spell(f, screen = null) -> bool:
	var spell: int = f.current_spell()
	if spell < 0:
		return false
	var cost_mult: float = f.spell_cost_mult()
	if f.mana.value < Magic.cost_of(spell, cost_mult):
		if f.magic.cooldown <= 0.0:
			f.notice("マナが足りない", 1.0)
			Sfx.play("no_mana")
		return false
	if spell == Magic.Spell.HEAL and f.player.hp >= f.player.max_hp:
		return false
	if not f.magic.try_cast(spell, f.mana, cost_mult):
		return false
	f.player.anim.play_cast()
	Sfx.play("fire_cast" if spell in [Magic.Spell.FIREBALL, Magic.Spell.FIRE_PILLAR, Magic.Spell.FIRE_RAIN] else ("heal" if spell == Magic.Spell.HEAL else "magic"))
	var aim := magic_aim_at(f, screen if screen != null else f.get_local_mouse_position())
	match spell:
		Magic.Spell.NULL_BOLT, Magic.Spell.FIREBALL, Magic.Spell.ICE_SHARD:
			launch_bolt(f, spell, aim)
		Magic.Spell.FIRE_PILLAR:
			fire_pillar(f, spell_point(f, spell, aim))
		Magic.Spell.FIRE_RAIN:
			fire_rain(f, spell_point(f, spell, aim))
		Magic.Spell.THUNDER:
			thunder(f, spell_point(f, spell, aim))
		Magic.Spell.HEAL:
			f.player.set_hp(mini(f.player.max_hp, f.player.hp + Magic.HEAL_AMOUNT))
			f._popup_text(f.player.mover.pos, f.player.mover.height, "+%d" % Magic.HEAL_AMOUNT, Color("7ee081"))
	return true

static func thunder(f, point: Vector2) -> void:
	var mv: PlayerMover = f.player.mover
	f._magic_gimmicks(point, Magic.THUNDER_RADIUS)
	for e in f.targets():
		if e.walker.pos.distance_to(point) < Magic.THUNDER_RADIUS + f.body_extra(e) and e.walker.height <= mv.height:
			hit_enemy(f, e, Magic.Spell.THUNDER, mv.height)
	var c := HeightMap.world_to_cell(point)
	if f.run.grave != null and f.run.grave.area_id == f.area.id and c == f.run.grave.cell \
			and Damage.can_hit(mv.height, f.map.get_height(c)):
		f._remove_grave_marker()
		f.run.break_grave()
	var ground: int = f.map.get_height(c) if f.map.in_bounds(c) else 0
	f._effect_sprite(Props.pillar(), point, ground, 0.0, 0.25).modulate = Color(1.2, 1.2, 2.0)
	f.camera.shake(1.5)
	Sfx.play("thunder", point)

static func hit_enemy(f, e, spell: int, from_h: int) -> bool:
	if not Damage.can_hit(from_h, e.walker.height):
		return false
	var dmg := Damage.magic(f.current_attack(), Magic.POWER[spell], f.run.stats.points_in(PlayerStats.Stat.MAGIC))
	if not f.damage_target(e, dmg, f.player.mover.pos, "", Color.WHITE, "magic"):
		return false
	if spell == Magic.Spell.ICE_SHARD:
		e.walker.slow(Magic.SLOW_SECONDS)
	return true

static func launch_bolt(f, spell: int, aim: Dictionary) -> void:
	var mv: PlayerMover = f.player.mover
	var p := Pellet.new()
	p.aim(mv.pos, mv.height * StackSprite.LEVEL_PX + 5.0, aim["point"], aim["level"] * StackSprite.LEVEL_PX + 4.0)
	var s := StackSprite.new()
	s.camera = f.camera
	s.sort_by_cell = true
	s.sort_map = f.map
	s.sort_radius = 2.0
	s.draw_bias = 3
	s.voxel_scale = Props.VOXEL_SCALE
	s.set_model(Props.bolt(spell == Magic.Spell.FIREBALL))
	if spell == Magic.Spell.ICE_SHARD:
		s.modulate = Color(0.6, 0.9, 1.6)
	f._area_root.add_child(s)
	f._bolts.append([p, s, spell, mv.height])
	place_bolt(p, s)

static func place_bolt(p: Pellet, s: StackSprite) -> void:
	s.world_pos = p.pos
	s.base_height = maxi(0, int(floor(p.z / StackSprite.LEVEL_PX)))
	s.lift_px = p.z - s.base_height * StackSprite.LEVEL_PX
	s.refresh()

static func step_bolts(f, delta: float) -> void:
	var playing: bool = f.area_state.result == AreaState.Result.PLAYING
	var tgts: Array = f.targets() if playing else []
	for i in range(f._bolts.size() - 1, -1, -1):
		var p: Pellet = f._bolts[i][0]
		var s: StackSprite = f._bolts[i][1]
		var spell: int = f._bolts[i][2]
		var from_h: int = f._bolts[i][3]
		p.step(delta, f.map)
		if p.alive and playing:
			for e in tgts:
				if Damage.can_hit(from_h, e.walker.height) and p.hits_body(e.walker.pos, e.walker.height, f.body_extra(e)):
					if spell != Magic.Spell.FIREBALL:
						hit_enemy(f, e, spell, from_h)
					p.alive = false
					break
		if not p.alive:
			if playing:
				f._magic_gimmicks(p.pos, 4.0)
			if playing and spell == Magic.Spell.FIREBALL:
				explode(f, p.pos, p.z, from_h)
			if playing and f.run.grave != null and f.run.grave.area_id == f.area.id and p.hit_grave == f.run.grave.cell:
				f._remove_grave_marker()
				f.run.break_grave()
			s.queue_free()
			f._bolts.remove_at(i)
			continue
		place_bolt(p, s)

static func explode(f, pos: Vector2, z: float, from_h: int) -> void:
	Sfx.play("magic_hit", pos)
	f._burn_gimmicks(pos, Magic.FIREBALL_RADIUS)
	for e in f.targets():
		if e.walker.pos.distance_to(pos) < Magic.FIREBALL_RADIUS + f.body_extra(e) \
				and absf(e.walker.height * StackSprite.LEVEL_PX + 4.0 - z) <= 12.0 + f.body_extra(e) * 0.5:
			if hit_enemy(f, e, Magic.Spell.FIREBALL, from_h):
				e.walker.burn(Magic.BURN_SECONDS)
	var c := HeightMap.world_to_cell(pos)
	if f.map.in_bounds(c) and not f.map.is_wall(c) and z - f.map.get_height(c) * StackSprite.LEVEL_PX < 10.0 \
			and Damage.can_hit(from_h, f.map.get_height(c)):
		var s: StackSprite = f._effect_sprite(Props.flame(f.rng.randi() % 3), pos, f.map.get_height(c), 0.0, Magic.FIRE_PATCH_SECONDS)
		f._fires.append([pos, f.map.get_height(c), Magic.FIRE_PATCH_SECONDS, s])

static func step_fires(f, delta: float) -> void:
	var tgts: Array = f.targets() if not f._fires.is_empty() else []
	for i in range(f._fires.size() - 1, -1, -1):
		var fl = f._fires[i]
		fl[2] -= delta
		if fl[2] <= 0.0:
			f._fires.remove_at(i)
			continue
		for e in tgts:
			if e.walker.height == fl[1] and e.walker.pos.distance_to(fl[0]) < 10.0 \
					and not e.walker.is_burning():
				e.walker.burn(Magic.BURN_SECONDS)

static func fire_pillar(f, point: Vector2) -> void:
	var mv: PlayerMover = f.player.mover
	f._burn_gimmicks(point, Magic.PILLAR_RADIUS)
	f._magic_gimmicks(point, Magic.PILLAR_RADIUS)
	for e in f.targets():
		if e.walker.pos.distance_to(point) < Magic.PILLAR_RADIUS + f.body_extra(e):
			if hit_enemy(f, e, Magic.Spell.FIRE_PILLAR, mv.height):
				e.walker.burn(Magic.BURN_SECONDS)
	var c := HeightMap.world_to_cell(point)
	if f.run.grave != null and f.run.grave.area_id == f.area.id and c == f.run.grave.cell \
			and Damage.can_hit(mv.height, f.map.get_height(c)):
		f._remove_grave_marker()
		f.run.break_grave()
	var ground: int = f.map.get_height(c) if f.map.in_bounds(c) else 0
	f._effect_sprite(Props.pillar(), point, ground, 0.0, 0.4)
	Sfx.play("fire", point)

static func fire_rain(f, point: Vector2) -> void:
	var mv: PlayerMover = f.player.mover
	var c := HeightMap.world_to_cell(point)
	var ground: int = f.map.get_height(c) if f.map.in_bounds(c) else mv.height
	var r := Magic.rain_radius(mv.height, ground)
	f._burn_gimmicks(point, r)
	f._magic_gimmicks(point, r)
	for e in f.targets():
		if e.walker.height <= mv.height and e.walker.pos.distance_to(point) < r + f.body_extra(e):
			hit_enemy(f, e, Magic.Spell.FIRE_RAIN, mv.height)
	if f.run.grave != null and f.run.grave.area_id == f.area.id:
		var gc: Vector2i = f.run.grave.cell
		if HeightMap.cell_center(gc).distance_to(point) < r and Damage.can_hit(mv.height, f.map.get_height(gc)):
			f._remove_grave_marker()
			f.run.break_grave()
	f._effect_sprite(Props.rain_ring(r), point, ground, 0.0, 0.5)
	Sfx.play("fire", point)
	for k in 5:
		var off: Vector2 = Vector2.from_angle(f.rng.randf() * TAU) * f.rng.randf() * r
		var fc := HeightMap.world_to_cell(point + off)
		if f.map.in_bounds(fc) and not f.map.is_wall(fc) and f.map.get_height(fc) <= mv.height:
			f._effect_sprite(Props.flame(f.rng.randi() % 3), point + off, f.map.get_height(fc), 0.0, 0.5)

static func fire_arrow(f, kind: Arrow.Kind, r: float, target: Vector2) -> void:
	var mv: PlayerMover = f.player.mover
	var land := Bow.landing(mv.pos, mv.height, target, r, f.map, f._bow_range())
	var land_h: int = f.map.get_height(HeightMap.world_to_cell(land))
	var a := Arrow.new()
	a.kind = kind
	a.rate = r
	a.from_h = mv.height
	a.launch(mv.pos, mv.height * StackSprite.LEVEL_PX + 6.0, land, land_h * StackSprite.LEVEL_PX)
	var dmg := Damage.bow(f.current_attack(), r, Arrow.MULT[kind], f.run.stats.points_in(PlayerStats.Stat.BOW), 0)
	var s := StackSprite.new()
	s.camera = f.camera
	s.sort_by_cell = true
	s.sort_map = f.map
	s.sort_radius = 2.0
	s.draw_bias = 3
	s.shadow_radius = 1.5
	s.always_redraw = true
	s.voxel_scale = Props.VOXEL_SCALE
	s.outline_color = Player.OUTLINE_COLOR
	s.turn = a.direction().angle() - PI / 2
	f._area_root.add_child(s)
	var bow_id: String = f.run.inventory.equipment.current(Equipment.Slot.BOW)
	f._shots.append([a, s, dmg, mv.pos, bow_id])
	place_shot(a, s)

static func place_shot(a: Arrow, s: StackSprite) -> void:
	var m := Props.arrow_model(a.kind, atan(a.slope()))
	if not s.has_meta("model") or s.get_meta("model") != m:
		s.set_meta("model", m)
		s.set_model(m)
	var hp := a.height_px() - Props.ARROW_BOX.z / 2.0 * Props.VOXEL_SCALE
	s.world_pos = a.pos()
	s.base_height = int(floor(hp / StackSprite.LEVEL_PX))
	s.lift_px = hp - s.base_height * StackSprite.LEVEL_PX
	s.refresh()

static func stick_arrow(f, a: Arrow) -> void:
	var c := HeightMap.world_to_cell(a.to)
	if not f.map.in_bounds(c) or f.map.is_water(c) or f.map.is_pit(c) or f.map.is_wall(c):
		return
	var m := Props.arrow_model(a.kind, -Props.PITCH_MAX)
	var s: StackSprite = f._effect_sprite(m, a.to, f.map.get_height(c), -Props.ARROW_BOX.z * 0.25 * Props.VOXEL_SCALE, f.STUCK_ARROW_SECONDS)
	s.outline_color = Player.OUTLINE_COLOR
	s.turn = a.direction().angle() - PI / 2
	s.set_meta("steady", true)

static func step_shots(f, delta: float) -> void:
	for i in range(f._shots.size() - 1, -1, -1):
		var entry: Array = f._shots[i]
		var a: Arrow = entry[0]
		var s: StackSprite = entry[1]
		var dmg: int = entry[2]
		var from: Vector2 = entry[3]
		var bow_id: String = entry[4] if entry.size() > 4 else ""
		if not a.update(delta):
			place_shot(a, s)
			continue
		s.queue_free()
		f._shots.remove_at(i)
		stick_arrow(f, a)
		arrow_landed(f, a, dmg, from, bow_id)

static func arrow_landed(f, a: Arrow, dmg: int, from := Vector2.ZERO, bow_id := "") -> void:
	if f.area_state.result != AreaState.Result.PLAYING:
		return
	var used_bow: String = bow_id if bow_id != "" else f.run.inventory.equipment.current(Equipment.Slot.BOW)
	for g in f._closed_gimmicks():
		if g.by_arrow(a.to):
			f.try_open_gimmick(g)
	var c := HeightMap.world_to_cell(a.to)
	if not f.map.in_bounds(c):
		return
	var water_or_pit: bool = f.map.is_water(c) or f.map.is_pit(c)
	var land_h: int = f.map.get_height(c)
	for e in f.targets():
		var hit_ok := false
		if e.walker.flying:
			hit_ok = Damage.can_hit(a.from_h, e.walker.height) and a.to.distance_to(e.walker.pos) <= Arrow.HIT_RADIUS + f.body_extra(e)
		elif not water_or_pit:
			hit_ok = Damage.can_hit(a.from_h, land_h) and Arrow.hits(a.to, land_h, e.walker.pos, e.walker.height, f.body_extra(e))
		if hit_ok:
			if f.damage_target(e, dmg, from, used_bow, Color.WHITE, "arrow"):
				if a.kind == Arrow.Kind.POISON:
					e.walker.poison(Arrow.POISON_SECONDS)
				elif a.kind == Arrow.Kind.FIRE:
					e.walker.burn(Magic.BURN_SECONDS)
				break
			if not (e is Enemy and e.faded):
				break
	if water_or_pit:
		return
	if f.run.grave != null and f.run.grave.area_id == f.area.id and IronBall.touches_cell(a.to, f.run.grave.cell) \
			and Damage.can_hit(a.from_h, f.map.get_height(f.run.grave.cell)):
		f._remove_grave_marker()
		f.run.break_grave()

static func use_tool(f) -> bool:
	var inv: Inventory = f.run.inventory
	var id := inv.current_tool()
	if id == "":
		f.notice("道具を持っていない\nお店で買えるし、鍛冶屋でも作れる", 1.5)
		return false
	var d: Dictionary = ItemCatalog.TOOLS[id]
	if d.has("heal") and f.heal_cooldown > 0.0:
		f.notice("回復道具は あと%d秒で使えます" % ceili(f.heal_cooldown), 1.2)
		Sfx.play("ui_close")
		return false
	if d.has("stat_point"):
		f.run.stats.points += int(d["stat_point"])
		f.player.anim.play_drink()
		Sfx.play("heal")
		f.notice("%s：力のポイント＋%d" % [ItemCatalog.name_of(id), d["stat_point"]], 2.0)
	elif d.has("buffs"):
		f.player.set_hp(f.player.max_hp)
		f.mana.value = f.mana.max_value
		for bf: Array in d["buffs"]:
			f.buffs.add(bf[0], bf[1], bf[2])
		if d.has("heal"):
			f.heal_cooldown = f.heal_cooldown_max()
		f.player.anim.play_drink()
		Sfx.play("drink")
		Sfx.play("heal")
		f.notice("%s：%s" % [ItemCatalog.name_of(id), d["info"]], 2.0)
	elif d.has("heal"):
		if f.player.hp >= f.player.max_hp:
			return false
		var amount: int = f.player.max_hp if d["heal"] < 0 else int(d["heal"])
		if d["heal"] > 0 and f.run.stats.skills_in(PlayerStats.Stat.VITALITY) >= 1:
			amount = maxi(amount + 1, roundi(amount * 1.25))  # 回復の心得
		f.player.set_hp(mini(f.player.max_hp, f.player.hp + amount))
		f.heal_cooldown = f.heal_cooldown_max()
		f.player.anim.play_drink()
		Sfx.play("drink")
		Sfx.play("heal")
	elif d.has("mana"):
		if f.mana.value >= f.mana.max_value:
			return false
		f.mana.value = minf(f.mana.max_value, f.mana.value + d["mana"])
		f.player.anim.play_drink()
		Sfx.play("drink")
	elif d.has("buff"):
		var bf: Array = d["buff"]
		f.buffs.add(bf[0], bf[1], bf[2])
		f.player.anim.play_drink()
		Sfx.play("drink")
		f.notice("%s：%s" % [ItemCatalog.name_of(id), d["info"]], 1.5)
	elif d.has("warp"):
		inv.take(id, 1)
		f.notice("帰りの羽で、たき火へ戻った", 2.0)
		Sfx.play("teleport")
		f._start_switch({"area": f.run.checkpoint_area, "cell": f.run.respawn_cell()})
		return true
	elif d.has("bomb"):
		throw_bomb(f, f._aim_point(), d["bomb"])
	inv.take(id, 1)
	return true

static func throw_bomb(f, point: Vector2, power: int) -> void:
	var from: Vector2 = f.player.mover.pos
	if point.distance_to(from) > 64.0:
		point = from + (point - from).normalized() * 64.0
	var c := HeightMap.world_to_cell(point)
	var h: int = f.map.get_height(c) if f.map.in_bounds(c) else f.player.mover.height
	var s: StackSprite = f._effect_sprite(Props.pickup("bomb"), point, h, 0.0, 1.0)
	s.set_meta("steady", true)
	f._bombs.append([point, h, 1.0, power, f.player.mover.height])
	Sfx.play("throw")

static func step_bombs(f, delta: float) -> void:
	for i in range(f._bombs.size() - 1, -1, -1):
		f._bombs[i][2] -= delta
		if f._bombs[i][2] > 0.0:
			continue
		var b = f._bombs[i]
		f._bombs.remove_at(i)
		f.camera.shake(3.0)
		f._effect_sprite(Props.rain_ring(20.0), b[0], b[1], 0.0, 0.4)
		Sfx.play("explosion", b[0])
		f._burn_gimmicks(b[0], 20.0)
		for e in f.targets():
			if e.walker.pos.distance_to(b[0]) < 20.0 + f.body_extra(e) and absi(e.walker.height - b[1]) <= 1 and Damage.can_hit(b[4], e.walker.height):
				f.damage_target(e, b[3], b[0], "", Color("ffb347"), "bomb")
		for g in f._closed_gimmicks():
			if (g.kind == Gimmick.Kind.CRACK and g.by_ball(b[0], 1)) or g.by_bomb(b[0], 20.0):
				f.try_open_gimmick(g)
		f._hit_boulders(b[0], b[1], 20.0, b[0])
		FieldHazards.hit_ledges(f, b[0], b[1])

static func parry_bullets(f, around := false, reach := 1.0) -> int:
	var mv: PlayerMover = f.player.mover
	var hit := 0
	for entry in f._bullets:
		var b: Bullet = entry[0]
		var s: StackSprite = entry[1]
		if not b.alive or b.reflected:
			continue
		var rel: float = b.get_z() - mv.height * float(StackSprite.LEVEL_PX)
		if rel < -4.0 or rel > 12.0:
			continue
		var in_range := b.pos.distance_to(mv.pos) <= Sword.REACH * reach + 6.0 if around else Sword.hits(mv.pos, mv.height, mv.facing, b.pos, mv.height, false, reach + 6.0 / Sword.REACH)
		if not in_range:
			continue
		var spd := maxf(b.vel.length() * 1.5, 90.0)
		var old_vel := b.vel
		var dir: Vector2 = (-b.vel.normalized() if b.vel.length_squared() > 0.01 else (b.pos - mv.pos).normalized()) if around else mv.facing.normalized()
		if dir.length_squared() < 0.01:
			dir = Vector2.RIGHT
		b.z = b.get_z()
		b.vel = dir * spd
		b.slope = -b.slope if dir.dot(old_vel) < 0.0 else 0.0
		b.height = mv.height
		b.reflected = true
		if s != null:
			s.modulate = Color("8ad8ff")
		hit += 1
	if hit > 0:
		Sfx.play("block", mv.pos)
		f._popup_text(mv.pos, mv.height + 1, "弾き返し！", Color("8ad8ff"))
	return hit

static func step_bullets(f, delta: float) -> void:
	var playing: bool = f.area_state.result == AreaState.Result.PLAYING
	var tgts: Array = f.targets() if playing and not f._bullets.is_empty() else []
	for i in range(f._bullets.size() - 1, -1, -1):
		var b: Bullet = f._bullets[i][0]
		var s: StackSprite = f._bullets[i][1]
		b.step(delta, f.map)
		if playing and b.alive and b.reflected:
			var bh: int = roundi((b.get_z() - Bullet.CENTER_PX) / float(StackSprite.LEVEL_PX))
			var back := b.vel.normalized() * 12.0 if b.vel.length_squared() > 0.01 else Vector2.ZERO
			for e in tgts:
				if e.walker.alive and absi(bh - e.walker.height) <= 1 and b.pos.distance_to(e.walker.pos) < 8.0 + f.body_extra(e):
					b.alive = false
					var dmg := maxi(b.damage, maxi(1, f.current_attack() / 2))
					f.damage_target(e, dmg, b.pos - back, "", Color("8ad8ff"), "magic")
					break
		elif playing and b.alive and f.player.hp > 0 and not f.player.crouching and not f.player.is_invulnerable() and b.hits(f.player.mover.pos, f.player.mover.height, f.BULLET_HIT_RADIUS):
			b.alive = false
			f.hurt_player(b.damage)
		if not b.alive or not f.map.in_bounds(HeightMap.world_to_cell(b.pos)):
			s.queue_free()
			f._bullets.remove_at(i)
			continue
		s.world_pos = b.pos
		place_bullet_sprite(b, s)

static func on_enemy_shot(f, b: Bullet) -> void:
	if f.area_state.result != AreaState.Result.PLAYING or f.is_switching():
		return
	var s := StackSprite.new()
	s.camera = f.camera
	s.world_pos = b.pos
	place_bullet_sprite(b, s)
	s.draw_bias = 3
	s.sort_by_cell = true
	s.sort_map = f.map
	s.sort_radius = 2.0
	s.voxel_scale = Props.VOXEL_SCALE
	s.set_model(Props.bullet())
	s.refresh()
	f._area_root.add_child(s)
	f._bullets.append([b, s])
	Sfx.play("enemy_shoot", b.pos)

static func place_bullet_sprite(b: Bullet, s: StackSprite) -> void:
	var z := b.get_z()
	s.base_height = maxi(0, floori(z / StackSprite.LEVEL_PX))
	s.lift_px = z - s.base_height * StackSprite.LEVEL_PX - 1.0
