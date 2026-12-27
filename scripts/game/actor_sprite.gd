class_name ActorSprite
extends StackSprite
## イベントシーンの人物の絵（2026-12-22）。SceneActor の位置・向き・姿を描く。
## look：hero 主人公・町の人と ActorModels.PEOPLE の人・king 闇の王（あの夜まで。長い外とう）・king_torn いまの闇の王（外とうが ちぎれている）・king_rest 剣をはなした王・king_empty からっぽの よろい・bright ブライト・eye 目・lantern 灯り・
## giant・snake・magma・roland 地方のぬし（giant_free は手首に くさりの ない巨人、roland_rest は剣を置いた騎士）・boulder 大岩・pebble 小石・bread パン・plate 木の皿（2026-12-26）・
## snakelet 小さくもどった蛇・magmalet 小さくもどった溶岩・eyelet 小さな目・StoryProps.NAMES の物（つつみ・かぶと・くさり・鐘など。2026-12-26）・
## wolf／boar／knight／slime（敵の形）・mote_light／mote_dark（光る玉）・fire 炎・grave 墓。

const ENEMIES := {"wolf": EnemyKind.Kind.WOLF, "boar": EnemyKind.Kind.CHARGER, "knight": EnemyKind.Kind.DARK_KNIGHT,
	"slime": EnemyKind.Kind.WEAK, "ghost": EnemyKind.Kind.GHOST}
## 浮いていて影だけ落とすもの・向きを変えても回さないもの
const PROP_LOOKS := ["lantern", "lantern_off", "fire", "grave", "mote_light", "mote_dark", "bread", "plate", "pebble", "boulder"]
const GIANT := "岩転がしの巨人"
## 地方のぬし（look → BossKind の id。2026-12-26）
const BOSSES := {"giant": GIANT, "giant_free": GIANT, "roland_rest": "廃城の主", "snake": "草むらの大蛇", "magma": "満ち引きする溶岩", "roland": "廃城の主"}

## 闇の王（look → BossModels の variant。2026-12-28）
const KINGS := {"king": "cloak", "king_torn": "", "king_rest": "rest", "king_empty": "empty"}

var actor: SceneActor
var armor := ""
var top_px := 16.0
## 平らな絵だけに出る人（立体の世界には いない。FlatPlay）
var paint_only := false
var _shown_key := ""
var _anim_t := 0.0

func setup(a: SceneActor, cam: StackCamera, map: HeightMap, armor_id := "") -> void:
	actor = a
	camera = cam
	sort_map = map
	armor = armor_id
	sort_by_cell = true
	always_redraw = true
	draw_bias = 2 if a.look == "hero" else 1
	actor.shown_facing = actor.facing
	sync(0.0)

static func scale_of(look: String) -> float:
	if KINGS.has(look) or look in ["bright", "boulder"] or BOSSES.has(look):
		return BossModels.DRAW_SCALE
	if ENEMIES.has(look):
		return EnemyModels.DRAW_SCALE
	if look == "eye":
		return 0.8
	if look == "eyelet":  # 起こした塔の目が、小さくなって ついてくる
		return 0.26
	if look == "snakelet":  # 人の ひざより低い、小さな蛇
		return 0.24
	if look == "magmalet":  # 火口で ねむる、小さな溶岩
		return 0.36
	return Props.VOXEL_SCALE

static func _walk4(pose: String) -> String:
	return String(Figure.ALIAS.get(pose, pose))

static func model_for(look: String, pose: String, armor_id := "", frame := 0) -> VoxelModel:
	if look == "hero":
		var p: String = {"raise": "climb", "reach": "push", "sword": ""}.get(pose, pose)
		return HeroModel.build("", armor_id, p)
	if KINGS.has(look):
		return BossModels.model("闇の王", KINGS[look], {"sword": "follow", "raise": "wind", "reach": "cast"}.get(pose, _walk4(pose)))
	if BOSSES.has(look):
		return BossModels.model(BOSSES[look], {"giant_free": "free", "roland_rest": "rest"}.get(look, ""), {"raise": "wind", "sword": "hit", "reach": "cast", "kneel": "kneel" if look.begins_with("roland") else "hurt"}.get(pose, _walk4(pose)))
	if look in ["snakelet", "magmalet"]:
		return BossModels.model(BOSSES["snake" if look == "snakelet" else "magma"], "", {"kneel": "hurt"}.get(pose, _walk4(pose)))
	if StoryProps.has(look):
		return StoryProps.model(look)
	if look == "boulder":
		return BossModels.model(GIANT, "boulder", "")
	if look in ["bread", "plate", "pebble"]:
		return ActorModels.thing(look)
	if look == "bright":
		return BossModels.model("ブライト", "", {"raise": "cast", "reach": "hit", "kneel": "hurt"}.get(pose, _walk4(pose)))
	if ENEMIES.has(look):
		return EnemyModels.model(ENEMIES[look], true, {"kneel": "hurt", "raise": "wind", "sword": "wind"}.get(pose, _walk4(pose)))
	match look:
		"eye", "eyelet":
			return ActorModels.eye(pose if pose != "" else "open")
		"lantern":
			return ActorModels.lantern(true)
		"lantern_off":
			return ActorModels.lantern(false)
		"fire":
			return Props.flame(frame)
		"grave":
			return Props.grave()
		"mote_light":
			return ActorModels.mote(Color("ffd860"))
		"mote_dark":
			return ActorModels.mote(Color("4a2a78"))
	return ActorModels.person(look, pose)

func sync(delta: float) -> void:
	_anim_t += delta
	var pose := actor.shown_pose()
	var frame := int(_anim_t * 8.0) % 3 if actor.look == "fire" else 0
	var key := "%s/%s/%d" % [actor.look, pose, frame]
	if key != _shown_key:
		_shown_key = key
		voxel_scale = scale_of(actor.look)
		var m := model_for(actor.look, pose, armor, frame)
		set_model(m)
		var ne := m.non_empty()
		top_px = (ne[-1] if not ne.is_empty() else 30) * voxel_scale
		outline_color = Color(0, 0, 0, 0) if actor.look in ["fire", "mote_light", "mote_dark"] else (Tint.ENEMY_OUTLINE if ENEMIES.has(actor.look) or KINGS.has(actor.look) or BOSSES.has(actor.look) else Player.OUTLINE_COLOR)
		shadow_radius = 0.0 if actor.look in ["fire", "lantern", "lantern_off", "grave", "bread", "plate"] or StoryProps.no_shadow(actor.look) else (14.0 if actor.look == "eye" else (16.0 if BOSSES.has(actor.look) else (8.0 if voxel_scale > 0.6 else 4.0)))
	world_pos = actor.pos
	base_height = actor.height
	lift_px = actor.lift()
	force_hidden = actor.hidden or actor.alpha <= 0.01 or paint_only
	modulate.a = actor.alpha

## 頭の上（感情の印と名前を出す所。画面の座標）。
func head() -> Vector2:
	return position - Vector2(0, (6.0 if actor.pose == "down" else top_px))

## 胸の高さ（小さな灯りを出す所。絵の足元から）。
func chest_px() -> float:
	if actor.pose == "down":
		return 5.0
	return top_px * HeartLights.CHEST * (0.8 if actor.pose == "kneel" else 1.0)

func _draw() -> void:
	if camera == null or actor == null:
		return
	_drawn_angle = camera.angle
	_draw_shadow()
	var rot := -camera.angle
	if not actor.look in PROP_LOOKS and not (StoryProps.has(actor.look) and not StoryProps.turns(actor.look)):
		rot += actor.shown_facing.angle() - PI / 2
	if actor.pose == "down" and not actor.is_walking():
		# 倒れた姿は、画面の上でいつも横に寝かせる（主人公と同じ）
		rot = -PI / 2 if actor.shown_facing.rotated(-camera.angle).x >= 0.0 else PI / 2
	_draw_stack(rot, 0, 1.0, Vector2(actor.jitter(), 0))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
