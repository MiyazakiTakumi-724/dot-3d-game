extends RefCounted
## model_sheet.gd が並べる模型。

const NO := Color(0, 0, 0, 0)

static func rows(set_name: String, only: String, opt: Dictionary) -> Array:
	var angles: Array = []
	for a in String(opt["angles"]).split(","):
		angles.append(float(a))
	var out: Array = []
	match set_name:
		"enemies":
			for k in EnemyKind.Kind.values():
				if only != "" and not str(EnemyKind.Kind.keys()[k]).to_lower() in only.split(","):
					continue
				var row: Array = []
				for pose in EnemyModels.ALL_POSES:
					var t := Time.get_ticks_usec()
					var m := EnemyModels.model(k, true, pose)
					if pose == "":
						print("ms ", EnemyKind.Kind.keys()[k], " ", (Time.get_ticks_usec() - t) / 1000.0)
					row.append([m, angles[0], EnemyModels.DRAW_SCALE * 2.0, Tint.ENEMY_OUTLINE])
				for a in angles.slice(1):
					row.append([EnemyModels.model(k), a, EnemyModels.DRAW_SCALE * 2.0, Tint.ENEMY_OUTLINE])
				out.append(row)
		"bosses":
			for g in ["岩転がしの巨人", "岩窟のぬし", "草むらの大蛇", "満ち引きする溶岩", "廃城の主", "闇の王", "溶岩洞のぬし", "双子", "らせん塔の番人", "ブライト", "女王蜂", "宝箱の王"]:
				if only != "" and not g in only.split(","):
					continue
				var row: Array = []
				var v: String = opt.get("variant", "")
				var poses: Array = String(opt.get("poses", ",walk0,wind,hit,follow,cast,hurt")).split(",")
				for pose in poses:
					var t := Time.get_ticks_usec()
					var m := BossModels.model(g, v, pose)
					if pose == "wind":
						print("ms ", g, " ", (Time.get_ticks_usec() - t) / 1000.0)
					row.append([m, angles[0], 1.0, Tint.ENEMY_OUTLINE])
				for a in angles.slice(1):
					row.append([BossModels.model(g, v, poses[0]), a, 1.0, Tint.ENEMY_OUTLINE])
				out.append(row)
		"people":
			for p in ActorModels.PEOPLE.keys():
				if only == "" or p in only.split(","):
					var row: Array = []
					for pose in ["", "step_l", "pass_l", "raise", "reach", "sword", "kneel", "down"]:
						row.append([ActorModels.person(p, pose), angles[0], 1.0, Player.OUTLINE_COLOR])
					row.append([ActorModels.person(p), angles[-1], 1.0, Player.OUTLINE_COLOR])
					out.append(row)
		"hero":
			for h in ["", "sword_1", "bow_1", "staff_fire_3", "ball_1"]:
				var row: Array = []
				for pose in ["", "step_l", "pass_l"] + (HeroModel.item_poses(h) if h != "" else ["hurt", "dodge"] + HeroModel.ITEMLESS_POSES):
					for a in angles:
						row.append([HeroModel.build(h, "", pose), a, 1.0, Player.OUTLINE_COLOR])
				out.append(row)
		"props":
			var list := ["bonfire", "brazier", "chest", "chest_open", "grave", "gate", "statue", "crack_rock", "target", "seal", "bars", "plate", "crystal", "signboard", "boulder", "eye_rune", "home_bed", "home_lamp", "house_lantern", "pillar_support", "gaze_statue", "home_bookshelf", "home_desk", "home_table", "home_plant", "home_rug", "pillar"]
			var row: Array = []
			for n in list:
				if only == "" or n in only.split(","):
					row.append([Callable(Props, n).call(), angles[0], 1.0, NO])
					if row.size() == int(opt["cols"]):
						out.append(row)
						row = []
			if not row.is_empty():
				out.append(row)
		"gimmicks":  # 2026-12-29 に入れかえた仕掛け
			var list: Array = [["tree"], ["tree", true], ["tree_falling", 0.34], ["tree_falling", 0.67], ["tree_falling", 1.0], ["stump"],
				["log_piece", 16], ["log_piece", 16, true], ["log_piece", 8, true, true], ["board", 0], ["board", 1], ["board", 2], ["board", 0, true], ["board", 2, true],
				["arch"], ["arch", true], ["dry_grass", 0], ["dry_grass", 1], ["ash", 0], ["tank", -1, -1, Vector2i(0, 1)], ["tank", 1, 1, Vector2i(0, 1)], ["wave", 0],
				["thief"], ["thief", "walk0"], ["thief", "walk1"], ["thief", "pant"]]
			var row: Array = []
			for n: Array in list:
				if only == "" or n[0] in only.split(","):
					for a in angles:
						row.append([Callable(GimmickProps, n[0]).callv(n.slice(1)), a, 1.0, Player.OUTLINE_COLOR])
				if row.size() >= int(opt["cols"]):
					out.append(row)
					row = []
			if not row.is_empty():
				out.append(row)
		"story":
			var row: Array = []
			for n in StoryProps.NAMES + TaleProps.NAMES:
				if only == "" or n in only.split(","):
					for a in angles:
						row.append([StoryProps.model(n), a, 1.0, Player.OUTLINE_COLOR])
				if row.size() >= int(opt["cols"]):
					out.append(row)
					row = []
			if not row.is_empty():
				out.append(row)
		"terrain":
			var list := [Terrain.tree_model(0), Terrain.tree_model(1), Terrain.pine_model(0), Terrain.deadtree_model(0), Terrain.bush_model(0), Terrain.rock_model(0), Terrain.rock_model(1), Terrain.rock_model(2), Terrain.tree_model(2), Terrain.wall_model(), Terrain.tallgrass_model(0), Terrain.stonewall_model(0), Terrain.stonewall_model(1), Terrain.stonewall_model(2), Terrain.column_model(0), Terrain.well_model(), Terrain.house_model(0, 0, 0), Terrain.house_model(1, 1, 0)]
			for i in range(0, list.size(), int(opt["cols"])):
				out.append(list.slice(i, i + int(opt["cols"])).map(func(m): return [m, angles[0], 1.0, NO]))
	return out
