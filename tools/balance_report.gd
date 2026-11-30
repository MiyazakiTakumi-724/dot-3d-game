extends SceneTree
## 数値の見直しに使う表（2026-11-27）。エリアごとの敵の数・レベル（倒したボスの数を足す前）・体力・攻撃力・経験値を出す。
## godot --headless --path . -s tools/balance_report.gd

func _init() -> void:
	var w := Continent.build()
	var by_region := {}
	for id in w.ids():
		var a: AreaDef = w.area(id)
		if not by_region.has(a.region):
			by_region[a.region] = []
		by_region[a.region].append(a)
	for r in by_region:
		print("== %s（基本のレベル %d）" % [r, Loot.region_level(r)])
		for a: AreaDef in by_region[r]:
			var kinds := {}
			var lv := []
			var hp := 0
			var atk := 0
			var ex := 0
			for d in a.enemies:
				var k: EnemyKind.Kind = d[2]
				var l: int = d[3] if d.size() > 3 else 1
				kinds[EnemyKind.name_of(k)] = kinds.get(EnemyKind.name_of(k), 0) + 1
				lv.append(l)
				hp += EnemyKind.hp(k, l)
				atk = maxi(atk, EnemyKind.attack(k, l))
				ex += EnemyKind.exp_reward(k, l)
			var boss := ""
			for b in a.bosses:
				boss += " ボス:" + String(b[1])
			print("  %-5s %-14s 敵%2d lv%s 体力計%4d 攻撃最大%2d 経験%4d %s%s" % [a.id, a.title, a.enemies.size(), str(lv), hp, atk, ex, str(kinds), boss])
	quit()
