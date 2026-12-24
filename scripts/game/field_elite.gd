class_name FieldElite
extends RefCounted
## 二つ名の魔物（Elite）を画面に出す（2026-12-24）。Field から状態 f を渡して動かす。

## エリアの敵を置いたあと：1体までを、二つ名にする。
static func roll(f) -> void:
	if Shrine.is_shrine(f.area.id) or Trial.is_trial(f.area.id):
		return
	for e in f.enemies:
		if Elite.can_be(e.kind) and f.rng.randf() < Elite.chance(f.run):
			make(f, e, Elite.pick(f.rng))
			return

## 敵 e を二つ名にする：強く、大きく、色のふちで光る。
static func make(f, e: Enemy, id: String) -> void:
	var d: Array = Elite.DATA[id]
	e.elite = id
	e.walker.max_hp = roundi(e.walker.max_hp * d[1])
	e.walker.hp = e.walker.max_hp
	e.attack = roundi(e.attack * d[2])
	e.walker.haste *= d[3]
	e.walker.touch_radius *= Elite.SIZE
	e.voxel_scale *= Elite.SIZE
	e.outline_color = Elite.color(id)
	e.queue_redraw()
	if f.is_inside_tree():
		f._popup_text(e.walker.pos, e.walker.height + 3, Elite.label(id, e.kind), Elite.color(id))

static func step(f, delta: float) -> void:
	for e in f.enemies:
		if is_instance_valid(e) and e.elite != "" and e.walker.alive:
			e.elite_t += delta
			var c := Elite.color(e.elite)
			e.outline_color = c.lerp(Color.WHITE, 0.25 + 0.25 * sin(e.elite_t * 5.0))
			if e.elite == "eater" and e.since_hit() > Elite.REGEN_WAIT:
				e.elite_heal += e.walker.max_hp * Elite.REGEN * delta
				var n := int(e.elite_heal)
				e.elite_heal -= n
				e.walker.hp = mini(e.walker.max_hp, e.walker.hp + n)

## 二つ名の敵を倒した：経験値と落とし物を足す。
static func defeated(f, e: Enemy, region: String, level: int) -> Array:
	f.run.add_feat("elite_kill")
	f.notice("%sを倒した！" % Elite.label(e.elite, e.kind), 3.0)
	Sfx.play("skill", e.walker.pos)
	f.camera.shake(2.5)
	if f.run.stats.add_exp(EnemyKind.exp_reward(e.kind, level) * (Elite.EXP_MULT - 1)) > 0:
		f.level_up_fx()
	return Elite.bonus(e.kind, region, level)
