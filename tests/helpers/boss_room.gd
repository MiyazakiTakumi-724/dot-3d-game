extends GutTest
## ボスの間に入って戦わせる、テスト用の道具（2026-12-26）

const WHERE := {"満ち引きする溶岩": "lv_5", "宝箱の王": "cs_x", "らせん塔の番人": "tw_3"}

var f
var hits := 0

func before_each():
	hits = 0
	seed(5)
	f = load("res://scenes/field.tscn").instantiate()
	add_child_autofree(f)

func after_each():
	get_tree().paused = false

func enter(g: String) -> Boss:
	f.enter_area(WHERE[g], f.world.area(WHERE[g]).bosses[0][0])
	for b in f.bosses:
		b.wake()
	return f.bosses[0]

func stand(c: Vector2i) -> void:
	f.player.mover.place(c)

func run(seconds: float, step := 0.05) -> void:
	for i in maxi(1, roundi(seconds / step)):
		f.player.clear_invulnerable()
		f.player.set_hp(f.player.max_hp)
		for b in f.bosses:
			if is_instance_valid(b) and b.walker.alive:
				b._process(step)
		f._process(step)
		if f.player.hp < f.player.max_hp:
			hits += 1
