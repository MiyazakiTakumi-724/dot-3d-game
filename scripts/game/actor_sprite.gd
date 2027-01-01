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
## 地方のぬしと闇の王（look → art/sprites の名前）。小さくもどった蛇と溶岩は、小さく描き直した絵
const BOSSES := {"giant": "mute", "giant_free": "mute_free", "roland": "roland", "roland_rest": "roland_rest", "snake": "snake", "magma": "igna",
	"bright": "bright", "snakelet": "snakelet", "magmalet": "magmalet", "chrono": "chrono", "lux": "lux", "nox": "nox"}
const KINGS := {"king": "king_cloak", "king_torn": "king", "king_rest": "king_rest", "king_empty": "king_empty"}
const LETS := ["snakelet", "magmalet"]
## 場面の姿 → 絵の姿。ぬしや敵には、人と同じ姿の絵がないので、いちばん近い動きを使う
const BOSS_POSE := {"raise": "wind", "sword": "hit", "reach": "cast", "kneel": "hurt", "down": "hurt"}
const ENEMY_POSE := {"raise": "wind", "sword": "wind", "reach": "hit", "kneel": "hurt", "down": "hurt"}
const STRIDE := 20.0  ## 人が歩く絵の1まわりで進む距離（px）
const WALKS := ["step_l", "pass_l", "step_r", "pass_r"]

var actor: SceneActor
var armor := ""
var top_px := 16.0
## 平らな絵だけに出る人（立体の世界には いない。FlatPlay）
var paint_only := false
var _shown_key := ""
var _anim_t := 0.0
var _anim := DirAnim.new()

func setup(a: SceneActor, cam: StackCamera, map: HeightMap, armor_id := "") -> void:
	actor = a
	camera = cam
	sort_map = map
	armor = armor_id
	sort_by_cell = true
	always_redraw = true
	draw_bias = 2 if a.look == "hero" else 1
	actor.shown_facing = actor.facing
	_anim.hold = true
	sync(0.0)

static func scale_of(look: String) -> float:
	if look == "eye":
		return 0.8
	if look == "eyelet":  # 起こした塔の目が、小さくなって ついてくる
		return 0.26
	return Props.VOXEL_SCALE

## 向きごとの絵で描く人か。物（灯り・目・つつみなど）は null。
static func sheet_for(look: String, armor_id := "") -> DirSheet:
	if look == "hero":
		return HeroModel.sheet("", armor_id)
	if KINGS.has(look):
		return DirSheet.of(KINGS[look])
	if BOSSES.has(look):
		return DirSheet.of(BOSSES[look])
	if ENEMIES.has(look):
		return EnemyModels.sheet(ENEMIES[look])
	return ActorModels.sheet(look) if ActorModels.has_person(look) else null

## 場面の姿 pose のときに使う、絵の姿（DirAnim）。歩いているときは "walk"。
static func pose_of(look: String, pose: String, s: DirSheet) -> String:
	if pose in WALKS:
		return "walk"
	if look == "hero":
		return HeroModel.clip_of("", pose)
	if s.has_clip(pose) or pose == "":
		return pose
	if KINGS.has(look):
		return {"reach": "cast" if s.has_clip("cast") else "raise", "down": "kneel"}.get(pose, "")
	if look == "bright":
		return {"raise": "cast", "reach": "hit"}.get(pose, BOSS_POSE.get(pose, pose))
	if BOSSES.has(look):
		return BOSS_POSE.get(pose, pose)
	if ENEMIES.has(look):
		return ENEMY_POSE.get(pose, pose)
	return pose

## 1コマの模型（投げる物・平らな絵のもと・テスト）。動いている人は sync が、時間で動く絵を選ぶ。
static func model_for(look: String, pose: String, armor_id := "", frame := 0) -> VoxelModel:
	var s := sheet_for(look, armor_id)
	if s != null:
		return HeroModel.build("", armor_id, pose) if look == "hero" else DirAnim.still(s, pose if pose in WALKS else pose_of(look, pose, s))
	if StoryProps.has(look):
		return StoryProps.model(look)
	match look:
		"boulder":
			return BossModels.model("", "boulder")
		"bread", "plate", "pebble":
			return ActorModels.thing(look)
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
	if pose in WALKS:
		pose = "walk"
	var s := sheet_for(actor.look, armor)
	var frame := int(_anim_t * 8.0) % 3 if actor.look == "fire" else 0
	var key := "%s/%s/%d" % [actor.look, pose, frame]
	if key != _shown_key:
		_shown_key = key
		voxel_scale = scale_of(actor.look)
		var m := model_for(actor.look, "" if pose == "walk" else pose, armor, frame)
		if s == null:
			set_model(m)
		var ne := m.non_empty()
		top_px = (ne[-1] if not ne.is_empty() else 30) * voxel_scale
		outline_color = Color(0, 0, 0, 0) if actor.look in ["fire", "mote_light", "mote_dark"] else Player.OUTLINE_COLOR
		shadow_radius = _shadow_of(actor.look)
	if s != null:
		_anim.step(pose_of(actor.look, pose, s) if pose != "walk" else ("none_walk" if actor.look == "hero" else "walk"), delta)
		if actor.look == "hero" and pose == "walk":
			set_model(s.frame("none_walk", int(fposmod(actor.walked() / STRIDE, 1.0) * s.count("none_walk"))))
		else:
			set_model(_anim.pick(s, actor.walked() / stride_of(actor.look)))
	world_pos = actor.pos
	base_height = actor.height
	lift_px = actor.lift()
	force_hidden = actor.hidden or actor.alpha <= 0.01 or paint_only
	modulate.a = actor.alpha

static func stride_of(look: String) -> float:
	return 26.0 if BOSSES.has(look) and not look in LETS else STRIDE

static func _shadow_of(look: String) -> float:
	if look in ["fire", "lantern", "lantern_off", "grave", "bread", "plate"] or StoryProps.no_shadow(look):
		return 0.0
	if look == "eye":
		return 14.0
	return 16.0 if BOSSES.has(look) and not look in LETS else (8.0 if KINGS.has(look) else 4.0)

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
