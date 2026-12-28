extends Node2D
## 試作3：1つの大陸のエリアを歩いて行き来する（メインシーン）。
## 今いるエリアの地形・敵・印だけを _area_root の下に作る。矢印の出口から外へ歩くと、画面を暗くして
## 今のエリアを片付け、となりのエリアを作る。エリアをまたいで残るもの（持ち物・拾い済み・開けた門・
## 敵の復活時間）は RunState と EnemyRoster が持つ。死んでもシーンは読み込み直さず、野営地のたき火から再開する。
## 操作：矢印/WASD 移動、左クリック 手に持つアイテムを使う（鉄球はカーソルの場所、届くのは1.5マス）、
## 1/2 手に持つアイテムを選ぶ、Tab インベントリ、F 門を開ける、右ドラッグ or Q/E カメラ回転。鉄球は上を歩いて拾う。

const FADE_SECONDS := 0.2  ## 切り替えで暗くする時間（明るくするのも同じ）
const TITLE_SECONDS := 2.0  ## エリアに入ったとき名前を出しておく時間
const BULLET_HIT_RADIUS := 6.0
const FALL_SINK_PX := 40.0  ## 奈落に落ちる演出で沈む量（0.5秒で）
const MAX_HEIGHT := 8
const LEVEL_UP_SECONDS := 3.0
## 設定（簡単モードなど）。インベントリ画面の「設定」のページで変える
var settings := GameSettings.new()

var world: WorldMap
var area: AreaDef
var map: HeightMap
var rules := MovementRules.new()
var run: RunState
var roster := EnemyRoster.new()
var area_state := AreaState.new()
## 試練の階段（2026-12-24、FieldTrial）：挑戦の中身（していなければ null）・今の階・先に作った階（番号 → TrialFloor）・
## 選ぶ画面で聞いていること・最後の敵を倒してからの待ち・落ちたときに戻るマス・次の階への光・最後にもらったごほうび
var trial: Trial
var trial_floor: TrialFloor
var trial_reward: Array = []
var _trial_next := {}
var _trial_ask := ""
var _lava_ask := false  ## 溶岩の旅人への答えを選んでいる（FieldScenes.lava_chosen）
var _trial_wait := 0.0
var _trial_hint := false
var _trial_safe := Vector2i.ZERO
var _trial_beam: StackSprite
var hotbar := Hotbar.new()
var menu: InventoryMenu
var camera: StackCamera
var player: Player
var ball: Ball
## 鉄球が落ちる点に出す、地面の影のような印
var aim_marker: StackSprite
var enemies: Array[Enemy] = []
## 手に持っている鉄球のランク（Equipment）。落としている間は落としたときのまま
var ball_rank := 1

var _enemy_index := {}  # Enemy → area.enemies の番号
var _area_root: Node2D
var _bullets: Array = []  # [Bullet, StackSprite]
var _pickup_nodes := {}  # 拾いものの番号 → StackSprite
var _gate_nodes := {}  # 門の id → [StackSprite]
var _arrows: Array[StackSprite] = []
## たき火（炎の形を時間で替えて、ゆらめかせる）
var _bonfire_node: StackSprite
## 暗い地方の石の壁や柱の上のかがり火（2026-11-26 の4回目の直し）：[スプライト, マス, 高さのpx]
var _braziers: Array = []
## かがり火を置く地方と、置く物の上の高さ（px）
const BRAZIER_THEMES := ["castle", "tower", "mist"]
const BRAZIER_ON := {"stonewall": 20.0, "column": 32.0}
const MAX_BRAZIERS := 10
var _bonfire_frame := 0
## このエリアのたき火のマス（なければ (-1, -1)）。近づくと、死んだときに戻る所がここになる
var _campfire_cell := Vector2i(-1, -1)
## 地形の絵を置く所（橋が下りたときなどに作り直す）
var _terrain_root: Node2D
var _deco := {}
## 仕掛けの小物（id → StackSprite の列）。的は開けた後も残す
var _gimmick_nodes := {}
var _target_nodes := {}
## 商人とボスの像 [マス, 言葉]（近づくと真ん中に出す）
var _talkers: Array = []
var map_view: WorldMapView
var _fade: ColorRect
## 切り替えの段階：0 なし、1 暗くしている、2 明るくしている
var _switch_phase := 0
var _switch_time := 0.0
var _switch_to := {}
var _title_time := 0.0
## 今死んで消えたお金（やられたときの画面に出す）
var _lost_money := 0
## 始めたときに、どうすればよいかを出しておく残り秒数
var _start_hint_time := 8.0
var _boss_bar: Control  ## 下：戦っているボスの名前と体力
var _boss_fill: ColorRect
var _boss_label: Label
var _guard_fill: ColorRect  ## ボスの構え（崩し）
var _status: Label  ## 左上：体力・持ち物・手に持つアイテム（文字。画面には出さず、hud が描く）
var hud: Hud  ## いのちとマナのバー・手に持つ物の箱・杖の魔法の待ち時間
## 画面全体の空気：雲の影・地方の暗さと明かり・舞うもの（2026-11-26）
var atmosphere: Atmosphere
## 今のエリアの溶岩のマス（明かりにする）
var _lava_cells: Array[Vector2i] = []
## 頼みごと（2026-12-24、FieldRequests）：落とし物 [マス, 頼みごと, 絵]・引き受けるか聞いている id・知らせを確かめる時計
var _lost_items: Array = []
## 祠の幻の橋（FieldShrine）
var _shrine_bridges: Array = []
## 祠の部屋の仕掛け（風の輪・上がる石・溶岩・写し身。FieldShrine が入れる）
var _shrine := {}
## クリアのあと（FieldAfter）：再戦中のボスの名前と時間、周回の確かめを出しているか、実績
var _rematch := ""
var _rematch_time := 0.0
var _rematch_safe := true  ## 再戦で、まだ傷を受けていないか（2026-12-24 ★の挑戦）
## ぬしの連戦（していなければ null）と、いどんでいるダンジョン {key, time, safe}（2026-12-24）
var _rush: BossRush
var _dungeon_run := {}
var _cycle_asked := false
var achievements := Achievements.new()
var _achieve_clock := 0.0
var _offered := ""
var _request_clock := 0.0
var _message: Label  ## 真ん中：エリアの名前・門のヒント・やられた
var _popups: Control  ## ダメージの数字を置く所（エリアを切り替えると片付ける）
## 真ん中に少しの間だけ出す知らせ（レベルアップ・武器を手に入れたなど）
var _notice_text := ""
var _notice_time := 0.0
const HEAL_COOLDOWN := 10.0
const HEAL_COOLDOWN_FAST := 8.0

var sword := Sword.new()
var bow := Bow.new()
var magic := Magic.new()
var mana := Mana.new()
var heal_cooldown := 0.0
var _guts_ready := true
var _last_stat_hp := -1
var _last_stat_mana := -1
var _boss_group_max := {}

func heal_cooldown_max() -> float:
	return HEAL_COOLDOWN_FAST if run.stats.skills_in(PlayerStats.Stat.VITALITY) >= 2 else HEAL_COOLDOWN
var _bolts: Array = []  # 飛んでいる魔法の弾 [Pellet, StackSprite, 魔法, 使った段]
var _fires: Array = []  # 火の玉の落ちた所の火 [位置, 段, 残り秒, StackSprite]
var _effects: Array = []  # 少しの間だけ出す絵（火柱・炎の雨）[StackSprite, 残り秒]
## 敵の落とし物（このエリアにいる間だけ）[マス, 品物の id, 数, StackSprite]
var _drops: Array = []
## 道具の薬で少しの間だけ強くなる（つよさ・守り・足）
var buffs := Buffs.new()
## ヒットストップ（2026-11-29）。当たった瞬間に世界をほとんど止める
var hitstop := HitStop.new()
## 次に倒れたら大きくほめる敵 → ほめる言葉（高い所からの鉄球・崖落とし）
var _praise := {}
## 防具の特色「いのちの回復」の時計
var _regen_clock := 0.0
## お店・鍛冶屋の画面（商人のそばで F）
var shop_menu: ShopMenu
## たき火から移動する画面（2026-11-26 の4回目の直し）
var travel_menu: TravelMenu
## 主人公の家の明かり [位置, 高さpx, 半径px, 強さ, 輝き]
var _home_lights: Array = []
var village_fire: StackSprite  ## 灯りの村の跡の、広場の火（FieldVillage）
## バッドエンド後に全体マップの印を知らせる案内フラグ
var _bad_end_notice := false
## 話す・読む画面（2026-11-26、ストーリー）
var dialogue: DialogueBox
## イベントシーン（2026-12-22）。人が動いて見せる場面
var cutscene: Cutscene
## 着いたとき・近づいたときの場面を始めるか（テストと画面の確認では、ふだん始めない）
var scenes_on := false
var _last_boss_cell := Vector2i(-1, -1)
## 今話している町の人の絵
var _talker: StackSprite = null
## 曲（2026-11-27）。テスト（headless）と画面の確認では鳴らさない（null）
var bgm: Bgm = null
## エリアの人・看板・墓 {cell, person, node}
var _people: Array = []
## ボスを倒したあとに出す言葉 [残り秒, 名前, ページ, full]
var _story_queue: Array = []
## 今の話が終わったらすること（"final_choice" 最後の選択・"bad_end" 悪い終わりのあと。2026-11-27）
var _after_dialogue := ""
## このエリアのボス
var bosses: Array[Boss] = []
## 投げた爆弾 [位置, 高さ, 残り秒, StackSprite]
var _bombs: Array = []
## 画面を白くする光（ブライト）。設定で弱められる
var _flash: ColorRect
var _flash_time := 0.0
var rng := RandomNumberGenerator.new()
## 魔法の弾の照準（狙う高さに浮かぶ輪）。地面の影は aim_marker
var aim_reticle: StackSprite
## セーブの枠（1〜3。0 はセーブしない：テストと画面の確認）。2026-11-26 独自の開発1
var save_slot := 0
## タイトル画面を出している間（うしろで町をカメラが回る）
var in_title := false
var title_menu: TitleMenu
var pause_menu: PauseMenu
const TITLE_TURN := 0.12  ## タイトル画面でカメラが回る速さ（1秒あたりのラジアン）
var _ui_layer: CanvasLayer
## 鉤縄（2026-11-26 独自の開発1）
var hook := Hook.new()
## 胸の灯りの力（2026-12-26。FieldLight）と、飛んでいる光の粒 [StackSprite, 元, 先, 経った秒]
var light := LightMemory.new()
## 人の心や、大切なものの、小さな灯り（遊んでいる画面の絵）
var heart_lights: HeartLights
var _light_nodes: Array = []
var hook_rope: HookRope
var _hook_pull := {}  # 体を引き上げている間：{"from": 位置, "h0": 段, "to": マス, "t": 秒}
var _shots: Array = []  # 飛んでいる矢 [Arrow, StackSprite, ダメージ]
const STUCK_ARROW_SECONDS := 0.8  ## 落ちた矢を地面に刺さったまま見せる時間
var _arrow_blink := 0.0
## まだ作っていない、ほかのエリアのモデルの名前（遊んでいる間に少しずつ作る）
var _warm_queue: Array[String] = []
var _pose_queue: Array = []  # [名前, 組む関数, しまう関数]。先に作っておく敵とボスの姿（後ろから取る）
var _pose_task := -1
var _pose_out: Array = []
var _terrain_task := -1  ## となりのエリアの地形の模型を作っている別のスレッド（-1 はなし）
var _terrain_out: Array = []

func _ready() -> void:
	visible = true  # シーン編集で親ノードが非表示になってもゲーム世界を必ず描く
	world = Continent.build()
	if _real_run():
		achievements.load_file()
		settings.load_file()  # 保存した設定（2026-11-26 独自の開発1）。テストと画面の確認では読まない
		InventoryMenu.apply_window(settings.fullscreen)
	settings.keys.apply()  # キーの割り当てを InputMap へ（2026-11-29）
	var pad := PadCursor.new()  # ゲームパッドの狙い・RT・十字キー（2026-11-29）
	add_child(pad)
	pad.slot_step.connect(_pad_slot_step)
	Sfx.attach(self)  # 効果音を鳴らす所（2026-11-26）
	Sfx.level = settings.sfx_level
	Bgm.level = settings.bgm_level
	if DisplayServer.get_name() != "headless" and not _screenshot_mode():
		bgm = Bgm.new()
		add_child(bgm)
		bgm.warm(["lullaby"] + Bgm.THEME_TRACKS.values() + ["boss", "last", "lullaby_sad", "lullaby_end"])  # 子守歌は、始めてすぐ流れる
	if DisplayServer.get_name() != "headless" and not _real_run():
		var mode := DisplayServer.window_get_mode()
		settings.fullscreen = mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	var camp_info: Dictionary = Continent.load_map(world.area(Continent.START_AREA))[1]
	run = RunState.new(Continent.START_AREA, camp_info["checkpoint"])
	camera = StackCamera.new()
	camera.shake_enabled = settings.shake
	add_child(camera)
	Terrain.add_background(self)
	atmosphere = Atmosphere.new()
	add_child(atmosphere)
	atmosphere.setup(camera)
	_area_root = Node2D.new()
	add_child(_area_root)

	player = Player.new()
	add_child(player)
	ball = Ball.new()
	ball.rules_ball.landed.connect(_on_ball_landed)
	add_child(ball)
	heart_lights = HeartLights.new()
	heart_lights.camera = camera
	add_child(heart_lights)
	add_child(OverlapSorter.new(self))
	aim_marker = StackSprite.new()
	aim_marker.camera = camera
	aim_marker.sort_by_cell = true
	aim_marker.draw_bias = 1
	aim_marker.voxel_scale = Props.VOXEL_SCALE
	aim_marker.set_model(Props.aim_shadow())
	aim_marker.force_hidden = true
	add_child(aim_marker)
	aim_reticle = StackSprite.new()
	aim_reticle.camera = camera
	aim_reticle.draw_bias = 4
	aim_reticle.force_hidden = true
	aim_reticle.voxel_scale = Props.VOXEL_SCALE
	aim_reticle.set_model(Props.aim_ring())
	add_child(aim_reticle)
	rng.randomize()
	hook_rope = HookRope.new()
	hook_rope.camera = camera
	hook_rope.visible = false
	add_child(hook_rope)

	enter_area(Continent.START_AREA, Continent.START_CELL)
	player.setup(map, rules, Continent.START_CELL, camera)
	apply_stats()
	player.set_hp(player.max_hp)
	ball.setup(player, map, rules, camera)
	camera.follow(player.mover.pos, player.mover.height * StackSprite.LEVEL_PX, 1.0)
	_title_time = 0.0  # 始めは名前より操作のヒントを出す

	_build_ui()
	menu = InventoryMenu.new()
	menu.setup(run, settings)
	menu.close_requested.connect(close_inventory)
	menu.stats_changed.connect(apply_stats)
	menu.skill_learned.connect(_on_skill_learned)
	menu.settings_changed.connect(_on_settings_changed)
	menu.journal.achievements = achievements
	menu.journal.world = world
	menu.journal.look_changed.connect(func(): FieldStars.apply_look(self))
	add_child(menu)
	shop_menu = ShopMenu.new()
	shop_menu.setup(run)
	shop_menu.bought.connect(_on_bought)
	shop_menu.sold.connect(_on_sold)
	shop_menu.forged.connect(func(_id):
		Sfx.play("craft")
		Sfx.play("skill", null, -6.0)
		apply_stats())
	add_child(shop_menu)
	travel_menu = TravelMenu.new()
	travel_menu.setup(run, world)
	travel_menu.chosen.connect(_on_travel)
	add_child(travel_menu)
	dialogue = DialogueBox.new()
	dialogue.setup()
	dialogue.finished.connect(_on_dialogue_done)
	dialogue.chose.connect(_on_dialogue_chose)
	dialogue.page_shown.connect(func(): if _talker != null: FieldStory.bounce(self, _talker))
	add_child(dialogue)
	cutscene = Cutscene.new()
	add_child(cutscene)
	cutscene.setup(self)
	scenes_on = _real_run()
	var map_layer := CanvasLayer.new()
	map_layer.layer = 5
	add_child(map_layer)
	map_view = WorldMapView.new()
	map_view.setup(world, run)
	map_layer.add_child(map_view)
	pause_menu = PauseMenu.new()
	pause_menu.setup(settings)
	pause_menu.settings_changed.connect(_on_settings_changed)
	pause_menu.to_title.connect(_pause_to_title)
	pause_menu.quit_game.connect(_pause_quit)
	add_child(pause_menu)
	title_menu = TitleMenu.new()
	title_menu.setup(settings)
	title_menu.settings_changed.connect(_on_settings_changed)
	title_menu.start_new.connect(start_new_game)
	title_menu.load_slot.connect(load_game)
	title_menu.quit_game.connect(func(): get_tree().quit())
	add_child(title_menu)
	StackCamera.apply_pixel_scale(self)
	warm_hero_looks()
	_maybe_screenshot()
	if _real_run():
		show_title()

## エリアを作り直す。今のエリアの地形・敵・弾・印を片付け、id のエリアを cell から始める。
## 地面の見た目ごとの足音（2026-11-26）
const STEP_SOUNDS := {"shrine": "step_stone", "grass": "step_grass", "mountain": "step_gravel", "lava": "step_gravel", "castle": "step_stone", "tower": "step_stone", "town": "step_stone", "home": "step_stone", "mist": "step_grass"}

## 土の道を描く地方（町と塔は石畳）
const TRAIL_THEMES := ["grass", "mountain", "lava", "castle", "mist"]

func _cancel_hook() -> void:
	_hook_pull.clear()
	if is_instance_valid(hook_rope):
		hook_rope.visible = false
	if is_instance_valid(player):
		player.lift_px = 0.0

func enter_area(id: String, cell: Vector2i) -> void:
	_cancel_hook()
	FieldLight.reset(self)
	for e in enemies:
		if is_instance_valid(e):
			if e.shot.is_connected(_on_enemy_shot):
				e.shot.disconnect(_on_enemy_shot)
			e.set_process(false)
	FieldTrial.on_enter(self, id)
	enemies.clear()
	_guts_ready = true
	_enemy_index.clear()
	_bullets.clear()
	_shots.clear()
	_bolts.clear()
	_fires.clear()
	_effects.clear()
	_drops.clear()
	_bombs.clear()
	_lobs.clear()
	_hot.clear()
	_rollers.clear()
	_strikes.clear()
	_arcs.clear()
	_sinks.clear()  # 地図は読み込み直すので、沈んだ高台も元に戻る
	_ledges.clear()
	_ledge_hinted = false
	_pits_tmp.clear()  # 地図は読み込み直すので、開いた奈落も元に戻る
	for b in bosses:
		if is_instance_valid(b):
			b.set_process(false)
	bosses.clear()
	bow.cancel()
	_pickup_nodes.clear()
	_gate_nodes.clear()
	_gimmick_nodes.clear()
	_target_nodes.clear()
	_talkers.clear()
	_people.clear()
	_arrows.clear()
	_home_lights.clear()
	_gaze_cd.clear()
	_gaze_beams.clear()
	_gaze_overlay = null
	if _popups != null:
		for c in _popups.get_children():
			c.queue_free()
	for c in _area_root.get_children():
		_area_root.remove_child(c)
		c.queue_free()

	var is_home := HomeArea.is_home(id)
	area = HomeArea.build_area(id) if is_home else world.area(id)
	FieldAfter.on_enter(self, id)
	FieldStars.on_enter(self, id)
	player.step_sound = STEP_SOUNDS.get(area.theme, "step_grass")
	if atmosphere != null:
		atmosphere.set_theme(Shrine.air(area))
	if not is_home and not Shrine.is_room(id):
		run.visit(id)
	var loaded := Continent.load_map(area)
	map = loaded[0]
	var info: Dictionary = loaded[1]
	_deco = info["deco"]
	_lava_cells.clear()
	for k in _deco:
		if k is Vector2i and _deco[k] == "lava":
			_lava_cells.append(k)
	for g in area.gimmicks:
		if run.is_gimmick_open(g.id):
			_apply_open(g)
	if player.mover != null:
		# 部屋の仕掛けは主人公の場所を見て作るので、先に置く（前のエリアのマスのままだった。2026-12-24）
		player.mover.map = map
		player.mover.place(cell)
	_plan_phantom(info)
	if area.theme in TRAIL_THEMES and not Shrine.is_room(id) and not _deco.has("paths"):
		# 出口とたき火をつなぐ土の道（見た目だけ。2026-11-26 の4回目の直し）
		_deco["paths"] = Trails.cells(map, area.exits, info.get("checkpoint", Vector2i(-1, -1)))
	if area.theme in ["mist", "tower", "castle"] and not Shrine.is_room(id) and not _deco.has("puddles"):
		_deco["puddles"] = _puddle_cells(map, _deco)
	_terrain_root = Node2D.new()
	_area_root.add_child(_terrain_root)
	Terrain.build(map, camera, _terrain_root, _deco)
	_sync_occluder_map()
	_bonfire_node = null
	_campfire_cell = Vector2i(-1, -1)
	if info.has("checkpoint"):
		_campfire_cell = info["checkpoint"]
		_bonfire_node = _marker(info["checkpoint"], Props.bonfire(), 1)
	_place_braziers()
	_place_gimmicks()
	_place_talkers(info)
	_shrine_bridges.clear()
	_shrine = {}
	FieldShrine.place_gate(self)
	FieldTrial.place_gate(self)
	FieldVillage.place(self)
	_place_story(info)
	FieldRequests.place(self, info)
	_place_boulders(info)
	_place_phantom()
	if HomeArea.TOWNS.has(id):
		_marker(HomeArea.step_cell(id), Props.door_mat(), 0, false)
		var lc := HomeArea.lantern_cell(id)
		if map.in_bounds(lc) and not map.is_wall(lc) and map.get_blocker(lc) == HeightMap.Blocker.NONE:
			map.set_blocker(lc, HeightMap.Blocker.NPC)
			_marker(lc, Props.house_lantern(), 1)
			_home_lights.append([HeightMap.cell_center(lc), map.get_height(lc) * StackSprite.LEVEL_PX + 10.0, 56.0, 0.7, 0.8])
	elif is_home:
		_marker(HomeArea.RUG_CELL, Props.home_rug(), 0, false)
		_marker(HomeArea.BOOKSHELF_CELL, Props.home_bookshelf(), 1)
		_marker(HomeArea.DESK_CELL, Props.home_desk(), 1)
		_marker(HomeArea.BED_CELL, Props.home_bed(), 1)
		_marker(HomeArea.LAMP_CELL, Props.home_lamp(), 1)
		_marker(HomeArea.PLANT_CELL, Props.home_plant(), 1)
		_marker(HomeArea.TABLE_CELL, Props.home_table(), 1)
		_marker(HomeArea.EXIT_DOOR_CELL, Props.door_mat(), 0, false)
		_home_lights.append([HeightMap.cell_center(HomeArea.LAMP_CELL), map.get_height(HomeArea.LAMP_CELL) * StackSprite.LEVEL_PX + 10.0, 96.0, 0.95, 0.85])
		_home_lights.append([HeightMap.cell_center(HomeArea.DESK_CELL), map.get_height(HomeArea.DESK_CELL) * StackSprite.LEVEL_PX + 11.0, 62.0, 0.72, 0.65])
	for i in area.pickups.size():
		var p = area.pickups[i]
		if not run.is_picked(area.pickup_id(i)):
			_pickup_nodes[i] = _marker(p[0], Props.pickup(p[1]), 1)
			_pickup_nodes[i].force_hidden = pickup_sealed(i)  # かごや茨の模型の中に、いっしょに描いてある
			_pickup_nodes[i].refresh()
		elif is_chest(p[1]):
			_marker(p[0], Props.chest_open(), 1)  # 開けた宝箱は、開いたまま残す
	for ex in area.exits:
		if ex.door_id != "" and not run.is_door_open(ex.door_id):
			_close_gate(ex)
		else:
			_add_arrows(ex)
	_spawn_enemies()
	_spawn_bosses()
	FieldTrial.ready_enemies(self)
	FieldElite.roll(self)

	if player.mover != null:
		player.mover.map = map
		player.mover.place(cell)
		player.mover.edge_push = Vector2i.ZERO  # 着いたとたんに戻らないように
		camera.focus = player.mover.pos
		camera.focus_height = player.mover.height * StackSprite.LEVEL_PX
	if ball.player != null:
		ball.map = map
		ball.rules_ball.return_to_hand()  # 地面に置いたままの鉄球は手元に戻る
	aim_marker.sort_map = map
	_title_time = TITLE_SECONDS
	_queue_warm()
	autosave()

## となりのエリアのモデルを作る順番に並べる（warm は後ろから取る）。エリアが多いので、遠いエリアは入るときに作る。
func _queue_warm() -> void:
	var near: Array[String] = []
	var exits: Array = world.area(HomeArea.town_of(area.id)).exits if HomeArea.is_home(area.id) else area.exits
	for ex in exits:
		if not near.has(ex.target):
			near.append(ex.target)
	for n in _trial_next:
		if Trial.area_id(n) != area.id:
			near.append(Trial.area_id(n))
	var seen := {}
	_warm_queue.clear()
	_pose_queue.clear()
	for id in near + [area.id]:  # 後ろから取るので、今いるエリアの敵が先
		if HomeArea.is_home(id):  # 家の中に敵はいない（world にもない）
			continue
		var a := world.area(id)
		for b in a.bosses:
			var g := BossKind.group(b[1])
			var made := [["", BossModels.poses_of(g)]] if g != "宝箱の王" else [["open", BossModels.POSES], ["", [""]], ["decoy", [""]]]
			if g == "岩窟のぬし":
				made.append(["curl", [""]])
			for v in made:
				for pose in v[1]:
					if not run.is_boss_defeated(g) and not BossModels.is_cached(g, v[0], pose):
						_pose_queue.append([BossModels.key_of(g, v[0], pose), BossModels.build.bind(g, v[0], pose), BossModels.store])
		var kinds := {}
		for d in a.enemies:
			kinds[d[2]] = true
		for k in kinds:
			for i in range(EnemyModels.ALL_POSES.size() - 1, -1, -1):
				var pose: String = EnemyModels.ALL_POSES[i]
				if not EnemyModels.is_cached(k, pose):
					_pose_queue.append([EnemyModels.key_of(k, pose), EnemyModels.build.bind(k, pose), EnemyModels.store])
	for id in near:
		var loaded := Continent.load_map(world.area(id))
		for k in Terrain.model_keys(loaded[0], loaded[1]["deco"]):
			if not Terrain.is_cached(k) and not seen.has(k):
				seen[k] = true
				_warm_queue.append(k)

## 敵とボスの姿を1つずつ、別のスレッドで先に組んでおく（大きいボスは1つ0.1秒以上かかるので、遊んでいる間に止めない。2026-12-23）。
func _warm_pose() -> void:
	if _pose_task >= 0:
		if not WorkerThreadPool.is_task_completed(_pose_task):
			return
		_finish_pose_task()
	if not _pose_queue.is_empty():
		var it: Array = _pose_queue.pop_back()
		_pose_out = [null, it]
		_pose_task = WorkerThreadPool.add_task(_build_pose.bind(_pose_out))

static func _build_pose(out: Array) -> void:
	out[0] = ((out[1][1] as Callable).call() as VoxelGrid).model()

func _finish_pose_task() -> void:
	WorkerThreadPool.wait_for_task_completion(_pose_task)
	_pose_task = -1
	var m: VoxelModel = _pose_out[0]
	if m != null:
		(_pose_out[1][2] as Callable).call(_pose_out[1][0], m)
		m.atlas()
	_pose_out = []

## 地形の模型も1つずつ、別のスレッドで作る（1つ50〜100ミリ秒かかる物があり、歩いている間に何度も止まっていた。2026-12-24）。
func _warm_terrain() -> void:
	if _terrain_task >= 0:
		if not WorkerThreadPool.is_task_completed(_terrain_task):
			return
		WorkerThreadPool.wait_for_task_completion(_terrain_task)
		_terrain_task = -1
		var m: VoxelModel = _terrain_out[1]
		m.atlas()
		Terrain.store(_terrain_out[0], m)
		_terrain_out = []
	while not _warm_queue.is_empty():
		var key: String = _warm_queue.pop_back()
		if not Terrain.is_cached(key):
			_terrain_out = [key, null]
			_terrain_task = WorkerThreadPool.add_task(_build_terrain.bind(_terrain_out))
			return

static func _build_terrain(out: Array) -> void:
	var m := Terrain.make(out[0])
	m.non_empty()
	out[1] = m

func _exit_tree() -> void:
	if _pose_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_pose_task)
		_pose_task = -1
	if _terrain_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_terrain_task)
		_terrain_task = -1

func warm_left() -> int:
	return _warm_queue.size() + (1 if _terrain_task >= 0 else 0)

func _spawn_enemies() -> void:
	var safe := area.entry_safe_cells()
	for i in area.enemies.size():
		if trial == null and not roster.present(area.id, i):
			continue
		var d = area.enemies[i]
		var e := Enemy.new()
		var lv: int = d[3] if trial != null else run.enemy_level(d[3] if d.size() > 3 else 1)
		e.setup(map, d[0], d[1], player, camera, d[2], Enemy.SHOOT_INTERVAL, lv)
		e.walker.forbidden = safe
		e.shot.connect(_on_enemy_shot)
		e.melee_hit.connect(_on_melee_hit.bind(e))
		e.exploded.connect(_on_enemy_exploded.bind(e))
		e.lobbed.connect(_on_enemy_lobbed.bind(e))
		FieldAfter.toughen(self, e.walker)
		_wire_enemy(e)
		e.walker.died.connect(_on_enemy_died.bind(area.id, i, e.kind, lv, e.walker))
		_area_root.add_child(e)
		enemies.append(e)
		_enemy_index[e] = i

## まだ倒していないボスを置く。双子は2体で1つ（片方はもう片方の後ろに隠れる）。
func _spawn_bosses() -> void:
	_boss_group_max.clear()
	var twins: Array[Boss] = []
	for d in area.bosses:
		var g := BossKind.group(d[1])
		if not FieldAfter.should_spawn(self, g):
			continue
		var b := Boss.new()
		b.setup(self, d[1], d[0], map, camera, FieldAfter.boss_power(self))
		FieldAfter.toughen(self, b.walker)
		b.walker.forbidden = area.entry_safe_cells()
		b.walker.died.connect(_on_boss_part_died.bind(b))
		_area_root.add_child(b)
		bosses.append(b)
		_boss_group_max[g] = int(_boss_group_max.get(g, 0)) + b.walker.max_hp
		if g == "双子":
			twins.append(b)
		elif g == "岩転がしの巨人":
			FieldHazards.place_ledges(self, d[0])
		elif g == "らせん塔の番人":
			b.set_posts(BossPosts.along(map, _lowest_entry(), d[0]))
	if twins.size() == 2:
		twins[0].partner = twins[1]
		twins[1].partner = twins[0]
		twins[1].hider = true

## 一番低い出入口の前のマス（らせん塔の下の入口）。
func _lowest_entry() -> Vector2i:
	var best := Vector2i.ZERO
	var low := 999
	for c: Vector2i in area.entry_safe_cells():
		if HeightPath.open(map, c, {}) and not map.is_void(c) and map.get_height(c) < low:
			low = map.get_height(c)
			best = c
	return best

## ボスの1体が倒れた。双子は2体とも倒したら。落とし物はランク4の品物とボスの素材。
func _on_boss_part_died(b: Boss) -> void:
	var g := b.group
	for o in bosses:
		if is_instance_valid(o) and o != b and o.group == g and o.walker.alive:
			return
	var cell := b.walker.cell()
	if trial != null:
		FieldTrial.boss_down(self, g, cell)
		return
	if _rematch == g:
		FieldAfter.rematch_won(self, g, cell)
		return
	if g == Story.BRIGHT and settings.difficulty == GameSettings.HARD and Story.true_route(Story.flags(run)):
		run.add_feat("hard_clear")
	_drop_loot(cell, BossKind.drops(g))
	var seal_before := run.seal_broken()
	var levels := run.on_boss_killed(g, BossKind.exp_reward(g))
	camera.shake(4.0)
	var fl := Story.flags(run)
	if g == Story.BRIGHT:
		if Story.true_route(fl):
			notice("ブライトを倒した！", 4.0)
	elif not seal_before and run.seal_broken():
		notice("%sを倒した！\n神秘の塔の封印が解けた（町の南西の門）" % BossKind.title(g, fl["garde_known"]), 6.0)
	elif g in RunState.REGION_BOSSES and run.mist_bosses_left() == 0 and RunState.REGION_BOSSES.size() - run.seal_bosses_left() == Story.MIST_BOSSES:
		notice("%sを倒した！\n霧の谷の霧が薄くなった（草原・沼の小道の南）" % BossKind.title(g, fl["garde_known"]), 6.0)
	elif levels > 0:
		notice("%sを倒した！\nレベル%dになった　%s：ポイントを振る" % [BossKind.title(g, fl["garde_known"]), run.stats.level, _k("inventory")], 5.0)
	else:
		notice("%sを倒した！" % BossKind.title(g, fl["garde_known"]), 4.0)
	# ストーリー：倒したあとの言葉（ブライトは終わりの言葉）と、ブライトの心の声（2026-11-27）
	_last_boss_cell = cell
	FieldScenes.queue_boss(self, g, fl)  # イベントシーン（2026-12-22）
	if g == Story.DARK_KING:
		FieldVillage.relight(self)
	apply_stats()
	if not (g == Story.BRIGHT and not Story.true_route(fl)):
		autosave()

## ボスが手下を呼ぶ（廃城の主の亡霊・女王蜂の蜂・ブライトの影）。手下は倒しても落とし物も経験値もなく、戻ってもこない。
func spawn_minion(kind: EnemyKind.Kind, at: Vector2) -> Enemy:
	var c := HeightMap.world_to_cell(at)
	if not map.in_bounds(c) or map.is_wall(c) or map.is_pit(c) or map.is_water(c):
		return null
	var e := Enemy.new()
	var lv := Trial.level(trial.floor_no) if trial != null else run.enemy_level(Loot.region_level(area.region))
	e.setup(map, c, Vector2.DOWN, player, camera, kind, Enemy.SHOOT_INTERVAL, lv)
	e.minion = true
	e.walker.forbidden = area.entry_safe_cells()
	e.shot.connect(_on_enemy_shot)
	e.melee_hit.connect(_on_melee_hit.bind(e))
	e.exploded.connect(_on_enemy_exploded.bind(e))
	e.lobbed.connect(_on_enemy_lobbed.bind(e))
	_wire_enemy(e)
	e.aware.hurt()  # 呼ばれた手下は、はじめから主人公に気づいている
	_area_root.add_child(e)
	enemies.append(e)
	_effect_sprite(Props.rain_ring(8.0), e.walker.pos, e.walker.height, 0.0, 0.3)
	return e

## 敵の技（2026-11-26）に要るつなぎ：落ちてくる矢を調べる・スライムが分かれる・魔術師が呼ぶ。
func _wire_enemy(e: Enemy) -> void:
	e.field = self
	e.walker.died.connect(_on_enemy_defeated.bind(e))
	e.knocked_down.connect(_on_enemy_knocked.bind(e))
	e.split.connect(_on_slime_split)
	e.summon.connect(_on_enemy_summon)
	e.noticed.connect(_on_enemy_noticed.bind(e))

## 敵が主人公に気づいた（2026-11-30）。頭の上に「！」を出す。
func _on_enemy_noticed(e: Enemy) -> void:
	if not is_instance_valid(e) or not e.walker.alive:
		return
	_popup_text(e.walker.pos, e.walker.height, "！", Color("ffcf4a"))
	Sfx.play("warn", e.walker.pos, -12.0)

## 倒した敵の最後の姿（DefeatFx）。敵そのものは、このあと消える（Enemy._on_died の queue_free）。
## 高い所から鉄球で倒した・崖から落として倒したときは、大きく飛ばしてほめる（#095）。
func _on_enemy_defeated(e: Enemy) -> void:
	if is_instance_valid(e) and e.walker.fell_into_pit:
		run.add_feat("ledge_kill")
	if not is_instance_valid(e) or e.camera == null or is_switching() or e.walker.fell_into_pit:
		return  # 奈落に落ちた敵は、そのまま見えなくなる
	if e.in_knock and e.walker.last_fall_levels > 0:
		_praise[e] = "崖落とし！"
	var big := _praise.has(e)
	var fx := DefeatFx.new()
	fx.setup_from(e, e.walker.pos - player.mover.pos, e.face_turn(), big)
	_area_root.add_child(fx)
	if big:
		run.add_feat("ledge_kill" if e.in_knock else "high_kill")
		_popup_text(e.walker.pos, e.walker.height + 4, _praise[e], Color("ffd54a"))
		Sfx.play("level_up", e.walker.pos, -8.0)
	_praise.erase(e)

## スライムが倒れて、小さい2匹に分かれる（落とし物も経験値もない）。
func _on_slime_split(pos: Vector2, _h: int) -> void:
	if area_state.result != AreaState.Result.PLAYING or is_switching():
		return
	for k in 2:
		var at := pos + Vector2(-6.0 if k == 0 else 6.0, 0.0)
		var s := spawn_minion(EnemyKind.Kind.WEAK, at)
		if s == null:
			s = spawn_minion(EnemyKind.Kind.WEAK, pos)
		if s != null:
			s.make_small()

func _on_enemy_summon(kind: EnemyKind.Kind, at: Vector2) -> void:
	if area_state.result == AreaState.Result.PLAYING and not is_switching():
		spawn_minion(kind, at)

## 飛んでいる矢のうち、pos から r 以内に落ちるものの落ちる所（なければ Vector2.INF）。ゴブリンがよけるのに使う。
func incoming_arrow(pos: Vector2, r: float) -> Vector2:
	for sh in _shots:
		var a: Arrow = sh[0]
		if a.to.distance_to(pos) < r:
			return a.to
	return Vector2.INF

## ボスの体の一部（宝箱の王のにせものなど）をエリアに置く。
func add_boss_part(n: Node) -> void:
	_area_root.add_child(n)

## 少しあとに落ちてくる攻撃（溶岩の火柱・ブライトの光の雨）。落ちる所に印が出て、delay 秒後にそこにいるとダメージ。
## 印は当たる広さの赤い輪で、中の円が落ちるまでに広がる（2026-11-27）。岩は上から落ちてきて、柱は地面から立ち上がり、炎はゆらめく。
## 落ちると衝撃の輪が広がり、そばなら画面がゆれる。
var _strikes: Array = []  # [位置, 高さ, 残り秒, 広さ, ダメージ, 落ちたときの絵, 印の絵, はじめの秒, 落ちてくる岩の絵]
## 落ちた攻撃の数（テスト用）
var strikes_done := 0
## 画面の確認（--strikes）で、攻撃の絵をその時のまま止める
var _fx_frozen := false
const STRIKE_FALL := 0.3  ## 岩が見えてから落ちるまでの秒数
const STRIKE_FALL_PX := 90.0  ## 岩が見えはじめる高さ
func boss_strike(at: Vector2, delay: float, radius: float, dmg: int, model: VoxelModel) -> void:
	FieldHazards.boss_strike(self, at, delay, radius, dmg, model)

## 山なりに投げる攻撃（落ちる所に印。高い所にも届く。2026-12-26）
var _arcs: Array = []  # [絵, 投げた所, 投げた高さ(px), 落ちる所, 落ちる高さ(px), 残り秒, 全部の秒]
func boss_lob(from: Vector2, from_h: int, at: Vector2, delay: float, radius: float, dmg: int, model: VoxelModel) -> void:
	FieldHazards.boss_lob(self, from, from_h, at, delay, radius, dmg, model)

## 少しの間だけ沈む高台（満ち引きする溶岩。2026-12-26）
var _sinks: Array = []  # {"cells", "warn"（ひびの残り秒）, "left"（沈んでいる残り秒）, "marks", "dmg"}
func boss_sink(center: Vector2i, floor_h: int, dmg: int) -> bool:
	return FieldHazards.boss_sink(self, center, floor_h, dmg)

func strikes_count() -> int:
	return _strikes.size()

func _step_strikes(delta: float) -> void:
	FieldHazards.step_strikes(self, delta)

## 落ちた攻撃の絵：炎はゆらめき、背の高い柱は地面から立ち上がり、岩は土ぼこりを上げる。どれも衝撃の輪が広がる。
func _strike_landed(model: VoxelModel, at: Vector2, h: int, radius: float) -> void:
	FieldHazards.strike_landed(self, model, at, h, radius)

## 広がる衝撃の輪（落ちた攻撃・ボスがまわりを払う・踏みつける）。r まで 0.2 秒で広がって消える。
func shockwave(at: Vector2, h: int, r: float, tint := Color(1.0, 0.92, 0.75)) -> StackSprite:
	var frames := [Props.shock_ring(r * 0.4, tint), Props.shock_ring(r * 0.7, tint), Props.shock_ring(r, tint)]
	var s := _effect_sprite(frames[0], at, h, 0.0, 0.3)
	s.set_meta("steady", true)
	_animate(s, frames, 0.07, false)
	return s

## 出している絵の模型を、step 秒ごとに frames の順に替える（loop なら最後のあと最初へ戻る）。
func _animate(s: StackSprite, frames: Array, step: float, loop: bool) -> void:
	for e in _effects:
		if e[0] == s:
			e.append_array([frames, step, loop, 0.0])
			return

## 転がる大岩（岩転がしの巨人の2段目）。まっすぐ転がり、低い所へは落ち、高い所や壁で止まって砕ける。
var _rollers: Array = []  # [位置, 向き, 待ち秒, ダメージ, 絵, 高さ]
const ROLL_SPEED := 90.0
const ROLL_WAIT := 0.7
func boss_roll(from: Vector2, dir: Vector2, dmg: int, model: VoxelModel = null) -> void:
	FieldHazards.boss_roll(self, from, dir, dmg, model)

func rollers_count() -> int:
	return _rollers.size()

func _step_rollers(delta: float) -> void:
	FieldHazards.step_rollers(self, delta)

## 少しの間だけ開く奈落（岩転がしの巨人・岩窟のぬし。2026-11-25 夜の2回目の直し）。
var _ledges: Array = []  # 巨人の岩棚の もろい足場 [マスの配列, ひびの絵の配列]（BossLedge）
var _ledge_hinted := false
var _pits_tmp: Array = []  # [マスの配列, ひびの残り秒, 開いている残り秒, 絵の配列]
func boss_pits(cells: Array, warn: float, open_for: float) -> int:
	return FieldHazards.boss_pits(self, cells, warn, open_for)

## 今開いている奈落のマスの数（テスト用）
func open_pits() -> int:
	var n := 0
	for p in _pits_tmp:
		if p[1] <= 0.0:
			n += p[0].size()
	return n

func _step_pits(delta: float) -> void:
	FieldHazards.step_pits(self, delta)

## 燃えている床の数（テスト用）
func hot_count() -> int:
	return _hot.size()

## ボスの弾（巨人の岩・火の息など）。敵の弾と同じに飛ぶ。
func boss_shot(b: Bullet) -> void:
	_on_enemy_shot(b)

## ボスの攻撃の絵などを少しの間だけ置く（boss.gd から）。
func effect_at(model: VoxelModel, pos: Vector2, h: int, seconds: float) -> StackSprite:
	return _effect_sprite(model, pos, h, 0.0, seconds)

## 燃える跡（溶岩洞のぬし）。入るとダメージ。
var _hot: Array = []  # [位置, 高さ, 残り秒, ダメージ]
var _hot_clock := 0.0
func boss_fire(pos: Vector2, h: int, seconds: float, dmg: int) -> void:
	_effect_sprite(Props.flame(rng.randi() % 3), pos, h, 0.0, seconds)
	Sfx.play("fire", pos, -8.0)
	_hot.append([pos, h, seconds, dmg])

func _step_boss_floor(delta: float) -> void:
	FieldHazards.step_boss_floor(self, delta)

## 戦っているボス（体力のバーを出す）。いなければ null。
func active_boss() -> Boss:
	for b in bosses:
		if is_instance_valid(b) and b.active and b.walker.alive:
			return b
	return null

func enemy_index(e: Enemy) -> int:
	return _enemy_index.get(e, -1)

## そのエリアの番号の敵が、今いるか（倒されていない）。
func has_enemy(index: int) -> bool:
	for e in enemies:
		if is_instance_valid(e) and e.walker.alive and _enemy_index.get(e, -1) == index:
			return true
	return false

func _on_enemy_died(area_id: String, index: int, kind: EnemyKind.Kind, level: int, w: EnemyWalker) -> void:
	if trial == null:
		roster.kill(area_id, index)
	if area_id == area.id:
		# 試練の階段の落とし物は、今の世界の進み具合より先の素材にならないようにする
		var drops := Loot.roll_kind(kind, area.region, mini(level, run.enemy_level(3)) if trial != null else level, rng, loot_mult())
		for e in enemies:
			if is_instance_valid(e) and e.walker == w and e.elite != "":
				drops.append_array(FieldElite.defeated(self, e, area.region, level))
		var rare := RareDrops.roll(run, kind, level, rng)
		if rare != "":
			drops.append([rare, 1])
			notice("%sが めずらしい装備を落とした！" % EnemyKind.name_of(kind), 3.0)
			Sfx.play("skill")
		_drop_loot(w.cell(), drops)
	if Charms.has(run.inventory, Charms.MIRROR):
		mana.value = minf(float(mana.max_value), mana.value + Charms.MIRROR_MANA)  # 写し身の鏡
	if Charms.has(run.inventory, Charms.CUP):
		FieldTrial.heal(self, Charms.CUP_HEAL)  # 灯り守の杯
	FieldTrial.on_kill(self)
	if run.on_enemy_killed(kind, level) > 0:
		level_up_fx()
		apply_stats()
	FieldStars.on_kill(self, kind)

## レベルが上がった：光の輪と言葉と音（#095）。振っていないポイントの数も出す。
func level_up_fx() -> void:
	notice("レベル%dになった！\nポイント %d　%s：ポイントを振る" % [run.stats.level, run.stats.points, _k("inventory")])
	Sfx.play("level_up")
	var fx := LevelUpFx.new()
	fx.setup(camera, player)
	_popups.add_child(fx)

## 落とし物を、そのマスとまわりの空いたマスに置く。
func _drop_loot(cell: Vector2i, drops: Array) -> void:
	var spots: Array[Vector2i] = [cell]
	for d in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
		spots.append(cell + d)
	var k := 0
	for d in drops:
		while k < spots.size() and not _drop_ok(spots[k]):
			k += 1
		spawn_drop(spots[mini(k, spots.size() - 1)] if k < spots.size() else cell, d[0], d[1])
		k += 1

func _drop_ok(c: Vector2i) -> bool:
	return map.in_bounds(c) and not map.is_wall(c) and not map.is_pit(c) and not map.is_water(c)

## 敵が落とし物をする割合（狩人の弓の特色）。
func loot_mult() -> float:
	return float(run.inventory.equipment.trait_of(Equipment.Slot.BOW, "loot", 1.0))

## 火の玉が弾けた：まわりのプレイヤーにダメージ。
func _on_enemy_exploded(pos: Vector2, h: int, e: Enemy) -> void:
	_effect_sprite(Props.rain_ring(EnemyKind.BOMB_RADIUS), pos, h, 0.0, 0.4)
	camera.shake(2.0)
	Sfx.play("explosion", pos)
	if area_state.result == AreaState.Result.PLAYING and not is_switching() \
			and player.mover.pos.distance_to(pos) < EnemyKind.BOMB_RADIUS \
			and Damage.can_hit(h, player.mover.height) and h - player.mover.height <= 1:
		hurt_player(e.attack)

## 投石兵の石：[落ちる所, 高さ, 残り秒, 全部の秒, ダメージ, 石の絵, 投げた所, 投げた高さ]
var _lobs: Array = []

## 投石兵が石を投げた：落ちる所に影を出し、石を山なりに飛ばす。着いたときにそこにいるとダメージ。
func _on_enemy_lobbed(at: Vector2, h: int, delay: float, dmg: int, e: Enemy) -> void:
	if area_state.result != AreaState.Result.PLAYING or is_switching():
		return
	var c := HeightMap.world_to_cell(at)
	var ground := map.get_height(c) if map.in_bounds(c) else h
	_effect_sprite(Props.aim_shadow(), at, ground, 0.0, delay).set_meta("steady", true)
	var stone := _effect_sprite(Props.bullet(), e.walker.pos, e.walker.height, 6.0, delay)
	stone.modulate = Color(0.75, 0.7, 0.62)
	stone.set_meta("steady", true)
	_lobs.append([at, ground, delay, delay, dmg, stone, e.walker.pos, e.walker.height])
	Sfx.play("throw", e.walker.pos)

func _step_lobs(delta: float) -> void:
	for i in range(_lobs.size() - 1, -1, -1):
		var l = _lobs[i]
		l[2] -= delta
		var t := clampf(1.0 - l[2] / l[3], 0.0, 1.0)
		var stone = l[5]  # 消えているかもしれないので型を付けない
		if is_instance_valid(stone):
			stone.world_pos = (l[6] as Vector2).lerp(l[0], t)
			var hy := lerpf(l[7] * StackSprite.LEVEL_PX, l[1] * StackSprite.LEVEL_PX, t) + 6.0 + sin(t * PI) * 34.0
			stone.base_height = l[1]
			stone.lift_px = hy - l[1] * StackSprite.LEVEL_PX
		if l[2] > 0.0:
			continue
		_lobs.remove_at(i)
		_effect_sprite(Props.rain_ring(10.0), l[0], l[1], 0.0, 0.25)
		Sfx.play("arrow_hit", l[0])
		if area_state.result == AreaState.Result.PLAYING and player.mover.pos.distance_to(l[0]) < 11.0 \
				and Damage.can_hit(l[1], player.mover.height) and l[1] - player.mover.height <= 1:
			hurt_player(l[4])

## 画面の真ん中に、少しの間だけ知らせを出す。
## 手に持つ物を数字で選ぶ。持っていない武器なら、箱を揺らして、どこで手に入るかを出す（#104 ノーリアクションを排除せよ）。
func select_slot(n: int) -> bool:
	if hotbar.select_slot(n, run.inventory.equipment):
		return true
	if n >= 1 and n <= Hotbar.SLOTS.size():
		hud.deny(n - 1)
		Sfx.play("no_mana")
		notice("%sをまだ持っていない\n町の武器屋や宝箱などで手に入る" % MISSING_NAMES.get(Hotbar.SLOTS[n - 1], "それ"), 1.6)
	return false

const MISSING_NAMES := {Hotbar.Item.SWORD: "剣", Hotbar.Item.BOW: "弓", Hotbar.Item.STAFF: "杖"}

## ゲームパッドの十字キー下：持っている物だけを順に持ちかえる。
func _pad_slot_step(d: int) -> void:
	if in_title or get_tree().paused or area_state.result != AreaState.Result.PLAYING or modal_open() or (dialogue != null and dialogue.is_open()) or FieldScenes.playing(self) or is_switching():
		return
	if hotbar.step(d, run.inventory.equipment):
		Sfx.play("ui_click", null, -8.0)

func notice(text: String, seconds := LEVEL_UP_SECONDS) -> void:
	_notice_text = text
	_notice_time = seconds

func _on_melee_hit(e: Enemy) -> void:
	if area_state.result == AreaState.Result.PLAYING and not is_switching():
		hurt_player(e.attack)

## 敵の攻撃（攻撃力 enemy_attack）を受ける。無敵の間は受けない。受けたら true。
func hurt_player(enemy_attack: int) -> bool:
	var dmg := Damage.enemy_hit(enemy_attack, settings.easy_mode, defense(), settings.difficulty == GameSettings.HARD)
	if dmg > 1 and Charms.has(run.inventory, Charms.CREST):
		dmg = maxi(1, roundi(dmg * Charms.CREST_HURT))
	var guts := false
	if run.stats.skills_in(PlayerStats.Stat.VITALITY) >= 3 and _guts_ready and player.hp > 0 and not player.is_invulnerable() and dmg >= player.hp:
		dmg = maxi(1, player.hp - 1) if player.hp > 1 else 0
		guts = true
	if not player.take_hit(dmg):
		return false
	FieldStars.on_hurt(self)
	if guts:
		_guts_ready = false
		_popup_text(player.mover.pos, player.mover.height + 1, "食いしばり！", Color("7aff9a"))
	else:
		_popup(player.mover.pos, player.mover.height, dmg, Color("ff6b6b"))
	Sfx.play("hurt")
	hitstop.hit(HitStop.PLAYER_HURT)
	return true

## 守り：防具の特色と守りの薬。
func defense() -> int:
	return int(run.inventory.equipment.armor_bonus("def") + buffs.value("def")) + (trial.def() if trial != null else 0)

## ステータス（レベル・振り分け・技能）と防具を、体力の最大・足の速さ・段差の決まりに反映する。
## 最大が増えた分は今の体力も増える。毎フレーム呼んでよい（防具を売ったときなども、これで合う）。
func apply_stats() -> void:
	var move_skills := run.stats.skills_in(PlayerStats.Stat.MOVE)
	player.can_dodge = move_skills >= 3
	player.can_crouch = move_skills >= 1
	player.can_run_bow = _bow_skills() >= 2
	rules.max_drop = 3 + (1 if move_skills >= 2 else 0)  # 受け身
	var inv := run.inventory
	if Charms.has(inv, Charms.CAPE):
		rules.max_drop += Charms.CAPE_DROP  # 羽根のマント
	player.mover.slow_climb = false
	player.mover.climb_seconds = PlayerMover.CLIMB_SECONDS
	var eq := run.inventory.equipment
	var stat_hp := run.stats.max_hp(0)
	var new_max := run.stats.max_hp(eq.armor_hp())
	if trial != null:
		new_max = roundi(new_max * trial.hp_mult())
	var next_hp := player.hp
	if _last_stat_hp >= 0 and stat_hp > _last_stat_hp and next_hp > 0:
		next_hp += stat_hp - _last_stat_hp
	_last_stat_hp = stat_hp
	player.max_hp = new_max
	player.set_hp(mini(next_hp, new_max))
	player.speed_mult = run.stats.move_speed_mult() * (1.0 + eq.armor_bonus("speed") + buffs.value("speed") + (Charms.ANKLET_SPEED if Charms.has(inv, Charms.ANKLET) else 0.0) + (trial.speed() if trial != null else 0.0))
	var stat_mana := run.stats.max_mana()
	var total_mana := stat_mana + int(eq.armor_bonus("mana")) + int(eq.trait_of(Equipment.Slot.STAFF, "mana", 0))
	if _last_stat_mana >= 0 and stat_mana > _last_stat_mana:
		mana.value += stat_mana - _last_stat_mana
	_last_stat_mana = stat_mana
	mana.set_max(total_mana, false)

## 手に持っている武器を足した攻撃力。
## ランクのほかに、品物の特色「つよさ＋」と力の薬も足す。
func current_attack() -> int:
	var id := held_item()
	var extra := int(ItemCatalog.trait_value(id, "atk", 0)) + int(buffs.value("atk")) + (trial.atk() if trial != null else 0)
	return run.stats.attack(run.inventory.equipment.attack_of(id) + extra)

## 手に持っている武器の品物の id（鉄球は落としている間も、落とした鉄球）。
func held_item() -> String:
	match hotbar.selected:
		Hotbar.Item.IRON_BALL:
			return ball.rules_ball.item
		Hotbar.Item.SWORD, Hotbar.Item.BOW, Hotbar.Item.STAFF:
			return run.inventory.equipment.current(Hotbar.WEAPON_SLOT[hotbar.selected])
	return ""

## 武器の特色（毒・やけど・遅くする・吸いとる）を、当たった敵に与える。
func _apply_traits(e, id: String) -> void:
	var w: EnemyWalker = e.walker
	if float(ItemCatalog.trait_value(id, "poison", 0)) > 0.0:
		w.poison(Arrow.POISON_SECONDS)
	if float(ItemCatalog.trait_value(id, "burn", 0)) > 0.0:
		w.burn(Magic.BURN_SECONDS)
	if float(ItemCatalog.trait_value(id, "slow", 0)) > 0.0:
		w.slow(Magic.SLOW_SECONDS)
	var drain := int(ItemCatalog.trait_value(id, "drain", 0))
	if drain > 0 and player.hp > 0:
		player.set_hp(mini(player.max_hp, player.hp + drain))
	if e.has_method("flash"):
		e.flash()

## 手に持っている鉄球のランクと品物を、装備に合わせる（落としている間は替えない）。
func _sync_ball_rank() -> void:
	if ball.rules_ball.state != IronBall.State.HELD:
		return
	ball_rank = run.inventory.equipment.effective(Equipment.Slot.BALL)
	ball.rules_ball.set_strong(ball_rank >= 2)
	ball.rules_ball.set_item(run.inventory.equipment.current(Equipment.Slot.BALL))

## 攻撃が当たる相手（敵とボス）。どれも walker（EnemyWalker）と blocks(from)・flash() を持つ。
func targets() -> Array:
	var out := []
	for e in enemies:
		if is_instance_valid(e) and e.walker.alive:
			out.append(e)
	for b in bosses:
		if is_instance_valid(b) and b.walker.alive and b.active:
			out.append(b)
			for d in b.decoys:
				if is_instance_valid(d) and d.walker.alive:
					out.append(d)
	return out

## 攻撃を当てる。入ったら true。source は "sword"・"arrow"・"magic"・"ball"・"bomb"。id は武器の品物（特色を与える）。
## 敵の種類とようすで、入り方が変わる（敵は EnemyKind.hit_rule、ボスは Boss.hit_rule）：
## 浮いている敵に剣と鉄球は「とどかない」、すけている亡霊は「すりぬけた」、盾の正面は「ふせいだ」、
## 甲虫のかたい殻は1だけ（「かたい」）、目を回しているイノシシは2倍。
## 敵・ボスの体が大きい分、攻撃が当たる範囲を広げる量（px。2026-11-26 に敵とボスを大きくした）。
static func body_extra(e) -> float:
	if e is Boss:
		return BossModels.BODY_EXTRA
	if e is Enemy:
		return EnemyModels.BODY_EXTRA
	return 0.0

## 攻撃で敵を突き飛ばす距離（px。2026-11-26 独自の開発1）。矢と魔法は押さない（剣・鉄球・爆弾の役目）。
const KNOCK_DIST := {"sword": 12.0, "ball": 14.0, "bomb": 24.0}
const KNOCK_THRUST := 22.0
const KNOCK_FALL_SLASH := 18.0
const KNOCK_SPIN := 16.0

func damage_target(e, dmg: int, from: Vector2, id := "", color := Color.WHITE, source := "sword", knock := -1.0, high_drop := false) -> bool:
	var rule: String = e.hit_rule(source, from)
	var gray := Color("b0b8c8")
	if rule == "block" and high_drop and e is Enemy and e.kind == EnemyKind.Kind.SHIELD:
		rule = "weak"
		e.stun(1.5)
		_popup_text(e.walker.pos, e.walker.height + 3, "盾砕き！", Color("ffd54a"))
	match rule:
		"miss":
			_popup_text(e.walker.pos, e.walker.height, "とどかない", gray)
			Sfx.play("miss", e.walker.pos)
			return false
		"pass":
			_popup_text(e.walker.pos, e.walker.height, "すりぬけた", gray)
			Sfx.play("miss", e.walker.pos)
			return false
		"block":
			_popup_text(e.walker.pos, e.walker.height, "ふせいだ", gray)
			Sfx.play("block", e.walker.pos)
			if e.has_method("on_blocked"):
				e.on_blocked()
			return false
		"armor":
			dmg = 1
			_popup_text(e.walker.pos, e.walker.height, "かたい", gray)
			color = gray
			Sfx.play("block", e.walker.pos)
		"weak":
			dmg *= 2
			color = Color("ffd54a")
			Sfx.play("weak", e.walker.pos)
		_:
			Sfx.play("arrow_hit" if source == "arrow" else "hit", e.walker.pos)
	# 武器の得意・不得意（2026-11-26）。ふつうの敵は種類ごと、ボスは構え（崩し）
	var atk_skills := run.stats.skills_in(PlayerStats.Stat.ATTACK)
	var staggered: bool = (e is Enemy and (e.stunned > 0.0 or e.flipped > 0.0 or e.expose > 0.0)) \
		or (e is Boss and (e.guard.broken() or e.stunned > 0.0))
	if e is Enemy:
		var aff := EnemyKind.affinity(e.kind, source)
		if aff > 1.0:
			dmg = maxi(1, roundi(dmg * aff))
			_popup_text(e.walker.pos, e.walker.height + 2, "弱点！", Color("ffb347"))
			if color == Color.WHITE:
				color = Color("ffb347")
		elif aff < 1.0:
			dmg = maxi(1, roundi(dmg * aff))
			_popup_text(e.walker.pos, e.walker.height + 2, "効きにくい", gray)
		if rule != "armor":
			dmg = FieldStars.damage(self, e.kind, dmg)  # たくさん倒した魔物ほど、少し強く当たる（2026-12-24）
	elif e is Boss:
		var before_broken: bool = e.guard.broken()
		var weak_hit: bool = not before_broken and e.guard.weak_source == source
		var poise := (2.0 if high_drop else 1.0) * (1.4 if atk_skills >= 1 else 1.0)
		dmg = e.guard_damage(source, dmg, poise)
		if high_drop:
			_popup_text(e.walker.pos, e.walker.height + 2, "高所の一撃！", Color("ffd54a"))
		if not before_broken and e.guard.broken():
			_popup_text(e.walker.pos, e.walker.height + 3, "崩した！", Color("ffd54a"))
			run.add_feat("guard_break")
			Sfx.play("weak", e.walker.pos)
			camera.shake(2.0)
		elif weak_hit:
			_popup_text(e.walker.pos, e.walker.height + 2, "弱点！", Color("ffd54a"))
			Sfx.play("weak", e.walker.pos)
			if color == Color.WHITE:
				color = Color("ffd54a")
		elif e.guard.mult(source) < 1.0:
			_popup_text(e.walker.pos, e.walker.height + 2, "構えている", gray)
	if trial != null and rule != "armor":
		dmg = maxi(1, roundi(dmg * trial.damage_mult(source, maxi(player.mover.height - e.walker.height, 1 if high_drop else 0))))
	if rule != "armor" and player.hp <= player.max_hp * Charms.EMBER_HP and Charms.has(run.inventory, Charms.EMBER):
		dmg = maxi(dmg + 1, roundi(dmg * Charms.EMBER_MULT))  # 熾火の心臓
	if atk_skills >= 3 and staggered and rule != "armor":
		dmg = maxi(dmg + 1, roundi(dmg * 1.25))  # 追い打ち
		if color == Color.WHITE:
			color = Color("ffd54a")
	if atk_skills >= 2 and rule != "armor" and rng.randf() < 0.18:
		dmg = maxi(dmg + 1, roundi(dmg * 1.5))  # 会心の一撃
		_popup_text(e.walker.pos, e.walker.height + 3, "会心！", Color("ffd54a"))
		Sfx.play("weak", e.walker.pos)
		color = Color("ffd54a")
	if e is Enemy and e.expose > 0.0:
		dmg = maxi(1, roundi(dmg * Enemy.EXPOSE_MULT))
		e.expose = 0.0
		_popup_text(e.walker.pos, e.walker.height + 3, "追撃！", Color("7cf5ff"))
		Sfx.play("weak", e.walker.pos)
		if color == Color.WHITE:
			color = Color("ffd54a")
	e.walker.take_damage(dmg)
	var killed: bool = not e.walker.alive
	if killed:
		Sfx.play("boss_die" if e is Boss else "enemy_die", e.walker.pos)
	_impact(e, from, dmg, killed, rule == "armor")
	_popup(e.walker.pos, e.walker.height, dmg, color)
	if id != "":
		_apply_traits(e, id)
	elif e.has_method("flash"):
		e.flash()
	e.on_hit(source)
	var kd := (knock if knock >= 0.0 else float(KNOCK_DIST.get(source, 0.0))) * (1.25 if atk_skills >= 1 else 1.0)
	_knock(e, from, kd)
	return true

## 当たった瞬間の手応え（2026-11-29、桜井さんの原則 #003・#047・#130）：世界をほんの少し止め、
## 受けた敵を横に震わせ、当たった所に火花を出す。ボスを倒したら長く止めて画面を光らせる。
func _impact(e, from: Vector2, dmg: int, killed: bool, hard := false) -> void:
	var boss_down: bool = killed and e is Boss
	var stop := HitStop.BOSS_KILL if boss_down else HitStop.for_hit(dmg, 0, killed)
	hitstop.hit(stop)
	if e.has_method("hit_shake"):
		e.hit_shake(stop, 1.0 if not hard else 0.5)
	var to: Vector2 = e.walker.pos
	var toward := (from - to).normalized() if from.distance_to(to) > 1.0 else Vector2.ZERO
	var spark := HitSpark.new()
	spark.setup(camera, to + toward * 4.0, e.walker.height * StackSprite.LEVEL_PX + 8.0 + body_extra(e) * 0.5 + e.lift_px,
			clampf(0.6 + dmg * 0.04, 0.6, 1.6) * (1.6 if boss_down else 1.0), Color("ffd54a") if killed else Color.WHITE)
	_popups.add_child(spark)
	if boss_down:
		flash_screen(0.35)
		camera.shake(5.0)

## 敵を from から離れる向きへ突き飛ばす。崖から落とすと痛い（EnemyWalker.knock）。
func _knock(e, from: Vector2, dist: float) -> void:
	if not (e is Enemy) or not e.walker.alive:
		return
	dist *= EnemyKind.knock_mult(e.kind)
	if Charms.has(run.inventory, Charms.GLOVES):
		dist *= Charms.GLOVES_MULT
	if trial != null:
		dist *= trial.push_mult()
	if e.elite != "":
		dist *= Elite.DATA[e.elite][4]
	if dist <= 0.0:
		return
	var d: Vector2 = e.walker.pos - from
	if d.length() < 2.0:
		d = e.walker.pos - player.mover.pos  # 真上に落ちた鉄球などは、主人公から離れる向き
	e.walker.knock(d, dist)

## 突き飛ばされた敵が止まった。段差から落ちていれば、落ちた段数で痛い。
func _on_enemy_knocked(levels: int, dmg: int, e: Enemy) -> void:
	if not is_instance_valid(e):
		return
	if trial != null and dmg > 0 and e.walker.alive and trial.push_mult() > 1.0:
		var more := roundi(dmg * (trial.push_mult() - 1.0))
		e.walker.take_damage(more)
		dmg += more
	if levels >= 1 and e.walker.alive and not e.walker.fell_into_pit:
		e.expose = maxf(e.expose, Enemy.EXPOSE_SECONDS)
	if e.walker.fell_into_pit:
		_popup_text(e.walker.pos, e.walker.height, "奈落へ！", Color("ffd54a"))
		Sfx.play("fall", e.walker.pos)
	elif dmg > 0:
		_popup_text(e.walker.pos, e.walker.height + 2, "%d段 落ちた！" % levels, Color("ffd54a"))
		_popup(e.walker.pos, e.walker.height, dmg, Color("ffd54a"))
		Sfx.play("ball_land", e.walker.pos)
		camera.shake(1.0 + levels * 0.5)
		hitstop.hit(HitStop.for_hit(dmg, levels, not e.walker.alive))
		e.hit_shake(HitStop.for_hit(dmg, levels), 1.0)
	if not e.walker.alive:
		Sfx.play("enemy_die", e.walker.pos)

func _popup_text(pos: Vector2, h: int, text: String, color: Color) -> void:
	_popups.add_child(DamagePopup.make_text(camera, pos, h * StackSprite.LEVEL_PX, text, color))

func _popup(pos: Vector2, h: int, amount: int, color: Color) -> void:
	_popups.add_child(DamagePopup.make(camera, pos, h * StackSprite.LEVEL_PX, amount, color))

func is_switching() -> bool:
	return _switch_phase != 0

func _start_switch(to: Dictionary) -> void:
	Sfx.play("area")
	_switch_phase = 1
	_switch_time = 0.0
	_switch_to = to
	player.controllable = false
	_area_root.process_mode = Node.PROCESS_MODE_DISABLED  # 敵と弾を止める

func _update_switch(delta: float) -> void:
	_switch_time += delta
	if _switch_phase == 1:
		_fade.color.a = clampf(_switch_time / FADE_SECONDS, 0.0, 1.0)
		if _switch_time >= FADE_SECONDS:
			enter_area(_switch_to["area"], _switch_to["cell"])
			_switch_phase = 2
			_switch_time = 0.0
	elif _switch_phase == 2:
		# エリアを作った直後の重いフレームで、明るくする演出を飛ばさない（1フレームで進むのは0.1秒まで）
		_switch_time += minf(delta, 0.1) - delta
		_fade.color.a = clampf(1.0 - _switch_time / FADE_SECONDS, 0.0, 1.0)
		if _switch_time >= FADE_SECONDS:
			_switch_phase = 0
			_fade.color.a = 0.0
			player.controllable = true
			_area_root.process_mode = Node.PROCESS_MODE_INHERIT
			FieldScenes.on_arrive(self)
			if _bad_end_notice:
				_bad_end_notice = false
				notice("胸の灯りが かけらのありかを 映している\n%s：全体マップに 印がともった" % _k("map"), 4.5)

func _process(delta: float) -> void:
	hitstop.update(delta / maxf(Engine.time_scale, 0.01))
	_update_time_scale()
	if bgm != null:
		bgm.play(music_track())
	if in_title:
		camera.angle = wrapf(camera.angle + TITLE_TURN * delta, -PI, PI)
	else:
		run.play_time += delta / maxf(Engine.time_scale, 0.01)
		if not is_switching() and (dialogue == null or not dialogue.is_open()) and not FieldScenes.playing(self):
			roster.tick(delta)
			hook.update(delta)
			sword.update(delta)
			bow.update(delta * float(run.inventory.equipment.trait_of(Equipment.Slot.BOW, "charge", 1.0)), false if player.can_run_bow else player.moving)
			magic.update(delta)
			heal_cooldown = maxf(0.0, heal_cooldown - delta)
			buffs.update(delta)
			if area_state.result == AreaState.Result.PLAYING:
				mana.update(delta * (Charms.RING_REGEN if Charms.has(run.inventory, Charms.RING) else 1.0) * run.stats.mana_regen_mult() * (trial.mana_mult() if trial != null else 1.0))
				_regen(delta)
	player.mover.tick(delta)
	if bow.charging and (hotbar.selected != Hotbar.Item.BOW or modal_open() or area_state.result != AreaState.Result.PLAYING):
		bow.cancel()
	player.charge = bow.rate() if bow.charging else -1.0
	player.set_look(held_look(), run.inventory.equipment.current(Equipment.Slot.ARMOR))
	if _pose_task >= 0 or not _pose_queue.is_empty() and not is_switching():
		_warm_pose()
	if _terrain_task >= 0 or not _warm_queue.is_empty() and not is_switching():
		_warm_terrain()
	elif not is_switching():
		Sfx.warm_step(2.0)  # 効果音を少しずつ作っておく
	Sfx.listener = player.mover.pos
	if not in_title:
		_step_story_queue(delta)
	if not in_title:
		FieldScenes.step(self)
	camera.locked = (dialogue != null and dialogue.is_open()) or (FieldScenes.playing(self) and not cutscene.free_camera)  # 読んでいる・話している間はカメラを回さない
	if is_switching():
		_update_switch(delta)
	elif FieldScenes.playing(self) or (dialogue != null and dialogue.is_open()):
		pass  # 話している間は世界を止める（2026-11-26）
	else:
		if area_state.update(delta):
			respawn()
		_step_bullets(delta)
		_step_lobs(delta)
		if not _fx_frozen:
			_step_strikes(delta)
			FieldHazards.step_arcs(self, delta)
		FieldHazards.step_sinks(self, delta)
		_step_rollers(delta)
		_step_boulders(delta)
		FieldLight.step(self, delta)
		_step_phantom(delta)
		FieldShrine.step(self, delta)
		FieldTrial.step(self, delta)
		FieldStars.step(self, delta)
		FieldElite.step(self, delta)
		_step_gaze(delta)
		_step_people(delta)
		_step_pits(delta)
		FieldHazards.step_ledge_hint(self)
		_step_shots(delta)
		_step_bolts(delta)
		_step_fires(delta)
		if not _fx_frozen:
			_step_effects(delta)
		_step_poison(delta)
		_step_bombs(delta)
		_step_boss_floor(delta)
		if shop_menu.is_open() and not _near_merchant():
			shop_menu.close()
		if travel_menu.is_open() and not near_campfire():
			travel_menu.close()
		if area_state.result == AreaState.Result.PLAYING:
			_step_hook(delta)
		if area_state.result == AreaState.Result.PLAYING and not in_title:
			FieldTrial.rescue(self)
			if player.hp <= 0 or player.mover.fell:
				kill_player(player.mover.fell)
			else:
				_play_step()
				_hold_to_swing()
				FieldRequests.step(self, delta)
				FieldAfter.step(self, delta)
		if area_state.is_falling():
			player.lift_px = maxf(-FALL_SINK_PX, player.lift_px - FALL_SINK_PX / AreaState.FALL_SECONDS * delta)
		elif area_state.result == AreaState.Result.DYING and player.mover.fell:
			player.modulate.a = 0.0
	if not FieldScenes.playing(self):
		_update_aim()
	_update_lights()
	if map_view != null and map_view.visible:
		_sync_map()
	_flash_time = maxf(0.0, _flash_time - delta)
	_flash.color.a = clampf(_flash_time / 0.5, 0.0, 1.0) * settings.flash_strength()
	if not FieldScenes.playing(self):  # イベントシーンの間は、場面がカメラを動かす
		camera.follow(FieldShrine.focus(self), player.mover.height * StackSprite.LEVEL_PX, delta)
	_title_time = maxf(0.0, _title_time - delta)
	_notice_time = maxf(0.0, _notice_time - delta)
	_start_hint_time = maxf(0.0, _start_hint_time - delta)
	_arrow_blink += delta
	var frame := int(_arrow_blink * 8.0) % 3
	if frame != _bonfire_frame:
		_bonfire_frame = frame
		if _bonfire_node != null and is_instance_valid(_bonfire_node):
			_bonfire_node.set_model(Props.bonfire(frame))
		for b in _braziers:
			if is_instance_valid(b[0]):
				b[0].set_model(Props.brazier((frame + b[1].x) % 3))
	var a := 0.55 + 0.45 * sin(_arrow_blink * 4.0)
	for s in _arrows:
		s.modulate.a = a
	_update_ui()

## 防具の特色「いのちの回復」：5秒ごとに いのち＋1。
func _regen(delta: float) -> void:
	var regen := int(run.inventory.equipment.armor_bonus("regen"))
	if regen <= 0 or player.hp <= 0 or player.hp >= player.max_hp:
		_regen_clock = 0.0
		return
	_regen_clock += delta
	if _regen_clock >= 5.0:
		_regen_clock -= 5.0
		player.set_hp(mini(player.max_hp, player.hp + regen))

## 全体マップに、自分のいる所とカメラの向きを渡す。
func _sync_map() -> void:
	if HomeArea.is_home(area.id):
		var tid := HomeArea.town_of(area.id)
		map_view.current_id = tid
		map_view.player_pos = HeightMap.cell_center(HomeArea.step_cell(tid))
	elif Trial.is_trial(area.id):
		map_view.current_id = Trial.GATE_AREA
		map_view.player_pos = HeightMap.cell_center(Trial.step_cell())
	elif Shrine.is_shrine(area.id):
		var dungeon := Shrine.dungeon(area.id)
		map_view.current_id = dungeon["area"]
		map_view.player_pos = HeightMap.cell_center(Shrine.step_cell(dungeon))
	else:
		map_view.current_id = area.id
		map_view.player_pos = player.mover.pos
	map_view.view_angle = camera.angle

## 画面を白くする（ブライトの光）。
func flash_screen(seconds: float) -> void:
	_flash_time = maxf(_flash_time, seconds)
	Sfx.play("flash")

## 遊んでいる間の毎フレームの処理：拾う、たき火で回復、体当たり、鉄球、出口。
func _play_step() -> void:
	var c := player.mover.cell()
	for i in _pickup_nodes.keys():
		var p = area.pickups[i]
		if is_chest(p[1]) or pickup_sealed(i):
			continue  # 宝箱は F で開ける（try_open_chest）
		var reach := RunState.can_reach_pickup(player.mover.pos, player.mover.height, p[0], map.get_height(p[0]))
		if reach and run.collect(area.pickup_id(i), p[1], p[2]):
			_pickup_nodes[i].queue_free()
			_pickup_nodes.erase(i)
			_on_picked(p[1], p[2])
	if _campfire_cell.x >= 0 and absi(c.x - _campfire_cell.x) <= 1 and absi(c.y - _campfire_cell.y) <= 1 \
			and not run.is_near_checkpoint(area.id, c):
		run.set_checkpoint(area.id, _campfire_cell)
		_guts_ready = true
		notice("たき火で休んだ\n死んだら、ここから やり直す", 2.5)
		Sfx.play("rest")
		autosave()
	if run.is_near_checkpoint(area.id, c):
		_guts_ready = true
		if player.hp < player.max_hp:
			player.set_hp(player.max_hp)
	for e in enemies:
		if is_instance_valid(e) and e.touch_hurts() and e.walker.touches(player.mover.pos, player.mover.height):
			hurt_player(e.attack)
			break
	for b in bosses:
		if is_instance_valid(b) and b.touch_hurts() and b.walker.touches(player.mover.pos, player.mover.height):
			hurt_player(b.attack)
			break
	for i in range(_drops.size() - 1, -1, -1):
		var d = _drops[i]
		if RunState.can_reach_pickup(player.mover.pos, player.mover.height, d[0], map.get_height(d[0])):
			run.take_drop(d[1], d[2])
			d[3].queue_free()
			if d[4] != null:
				d[4].queue_free()
			_drops.remove_at(i)
			_on_picked(d[1], d[2])
	if ball.rules_ball.try_pick_up(player.mover):
		Sfx.play("ball_pick")
	_sync_ball_rank()
	apply_stats()
	if HomeArea.is_home(area.id) and c == HomeArea.EXIT_DOOR_CELL and player.mover.edge_push == Vector2i.DOWN:
		var tid := HomeArea.town_of(area.id)
		_start_switch({"area": tid, "cell": HomeArea.step_cell(tid)})
		return
	if Shrine.leaves(area.id, c, player.mover.edge_push):
		FieldShrine.leave(self)
		return
	var ex := world.exit_through(area.id, c, player.mover.edge_push)
	if ex != null and (ex.door_id == "" or run.is_door_open(ex.door_id)):
		_start_switch(world.arrival(area.id, ex, c))

## F11：全画面とウィンドウを切りかえる（メニューを開いていても効く。2026-11-26）
func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F11:
		settings.fullscreen = not settings.fullscreen
		InventoryMenu.apply_window(settings.fullscreen)
		settings.save_file()
		menu.refresh()
		if title_menu != null and title_menu._settings_panel != null:
			title_menu._settings_panel.refresh()
		if pause_menu != null and pause_menu._settings_panel != null:
			pause_menu._settings_panel.refresh()
		get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if in_title:
		return
	if (dialogue != null and dialogue.is_open()) or FieldScenes.playing(self):
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
		if map_view.visible:
			toggle_map()
		elif not is_switching():
			Engine.time_scale = 1.0
			pause_menu.open(run.play_time)
		get_viewport().set_input_as_handled()
		return
	if area_state.result != AreaState.Result.PLAYING or is_switching():
		return
	if KeyBinds.event_is(event, "map") and not (menu != null and menu.is_open()) and not (shop_menu != null and shop_menu.is_open()) \
			and not (travel_menu != null and travel_menu.is_open()):
		toggle_map()
		get_viewport().set_input_as_handled()
		return
	if modal_open() or not player.controllable:
		return
	if event is InputEventMouseButton and event.pressed and (event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN):
		var d := 1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1
		if hotbar.selected == Hotbar.Item.STAFF:
			cycle_spell(d)
			get_viewport().set_input_as_handled()
		elif hotbar.selected == Hotbar.Item.TOOL:
			run.inventory.cycle_tool(d)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if bow.charging:
			release_bow()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_face_cursor()
		use_item()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode >= KEY_1 and event.physical_keycode <= KEY_5:
		select_slot(event.physical_keycode - KEY_0)  # 持ちかえの 1〜5 は変えない
		get_viewport().set_input_as_handled()
	else:
		# キーの割り当て（KeyBinds。設定の「操作とキー」で変える。2026-11-29）
		if KeyBinds.event_is(event, "interact"):
			if not try_open_shop() and not try_use_house() and not FieldShrine.try_use(self) and not FieldTrial.try_use(self) and not try_open_chest() and not try_pull_lever() and not try_talk() and not try_use_campfire() \
					and not try_push_boulder():
				try_open_door()
		elif KeyBinds.event_is(event, "inventory"):
			open_inventory()
		elif KeyBinds.event_is(event, "spin"):
			spin_slash()
		elif KeyBinds.event_is(event, "hook"):
			use_hook()
		elif KeyBinds.event_is(event, "light"):
			FieldLight.use(self)
		else:
			return
		get_viewport().set_input_as_handled()

## 画面の文字に出す、動作のキーの名前（キーの割り当て。2026-11-29）
static func _k(action: String) -> String:
	return KeyBinds.label(action)

## 動作のすべてのキーの名前。
static func _keys_of(action: String) -> Array:
	var out := []
	for i in KeyBinds.SLOTS:
		var k := KeyBinds.current.key_at(action, i) if KeyBinds.current != null else 0
		if k != 0:
			out.append(KeyBinds.key_name(k))
	return out if not out.is_empty() else [_k(action)]

## 持ち物・お店・たき火の移動・全体マップのどれかが開いているか。
func modal_open() -> bool:
	return (menu != null and menu.is_open()) \
		or (shop_menu != null and shop_menu.is_open()) \
		or (travel_menu != null and travel_menu.is_open()) \
		or (map_view != null and map_view.visible)

## 手に持っているアイテムを使う（左クリック）。鉄球ならカーソルの場所（届く所まで）に落とす。
func use_item() -> bool:
	if area_state.result != AreaState.Result.PLAYING or is_switching() or not player.controllable:
		return false
	if modal_open():
		return false  # 開いている間のクリックは画面の操作に使う
	match hotbar.selected:
		Hotbar.Item.IRON_BALL:
			var dropped := ball.rules_ball.drop_at(player.mover, map, _aim_point())
			if dropped:
				Sfx.play("ball_drop")
			return dropped
		Hotbar.Item.SWORD:
			return swing_sword()
		Hotbar.Item.BOW:
			return start_bow()
		Hotbar.Item.STAFF:
			return cast_spell()
		Hotbar.Item.TOOL:
			return use_tool()
	return false

## 剣を振る（カーソルの方を向いている）。飛び降りてすぐなら落下斬り。
func swing_sword() -> bool:
	if run.inventory.equipment.effective(Equipment.Slot.SWORD) == 0 or not sword.try_swing():
		return false
	var id := run.inventory.equipment.current(Equipment.Slot.SWORD)
	sword.cooldown = Sword.INTERVAL / float(ItemCatalog.trait_value(id, "rate", 1.0))
	var reach := float(ItemCatalog.trait_value(id, "reach", 1.0))
	var mv := player.mover
	var st := run.stats
	var strong_fall := st.skills_in(PlayerStats.Stat.SWORD) >= 1
	var fall := mv.recent_drop(Sword.FALL_WINDOW_STRONG if strong_fall else Sword.FALL_WINDOW)
	var parry := st.skills_in(PlayerStats.Stat.SWORD) >= 2  # 技能「弾き返し」
	player.swing(fall > 0, false)
	Sfx.play("sword")
	for g in _closed_gimmicks():
		if g.by_sword(mv.pos, mv.height, mv.facing, map, false, reach):
			try_open_gimmick(g)
	if parry:
		FieldMagic.parry_bullets(self, false, reach)
	var hi_fall := fall >= PRAISE_LEVELS
	var fall_hit := false
	for e in targets():
		if Sword.hits(mv.pos, mv.height, mv.facing, e.walker.pos, e.walker.height, false, reach + body_extra(e) / Sword.REACH):
			var dmg := Damage.sword(current_attack(), st.points_in(PlayerStats.Stat.SWORD), fall, strong_fall)
			if damage_target(e, dmg, mv.pos, id, Color("ffb347") if fall > 0 else Color.WHITE, "sword",
					KNOCK_FALL_SLASH if fall > 0 else -1.0, hi_fall) and hi_fall:
				fall_hit = true
				if e is Enemy and e.walker.alive:
					e.expose = maxf(e.expose, Enemy.EXPOSE_SECONDS * 0.75)
	if fall_hit:
		_popup_text(mv.pos, mv.height + 2, "高所斬り！", Color("ffd54a"))
		camera.shake(1.2)
	for r in boulders:
		var b: Boulder = r[0]
		if b.resting() and Sword.hits(mv.pos, mv.height, mv.facing, b.pos, b.height, false, reach):
			push_boulder(b, mv.facing)
	return true

## 今撃てる矢の数（選んだ種類が使えて残っていればその数、なければ普通の矢の数）。
func _usable_arrows() -> int:
	var inv := run.inventory
	if Arrow.usable(inv.arrow_kind, _bow_skills()) and inv.arrow_count(inv.arrow_kind) > 0:
		return inv.arrow_count(inv.arrow_kind)
	return inv.arrow_count(Arrow.Kind.NORMAL)

func _bow_skills() -> int:
	return run.stats.skills_in(PlayerStats.Stat.BOW)

## 弓を溜め始める（左ボタンを押した）。弓か、使える矢がなければ false。
func start_bow() -> bool:
	if run.inventory.equipment.effective(Equipment.Slot.BOW) == 0 or bow.charging:
		return false
	var inv := run.inventory
	if inv.arrow_count(Arrow.Kind.NORMAL) <= 0 and not (Arrow.usable(inv.arrow_kind, _bow_skills()) and inv.arrow_count(inv.arrow_kind) > 0):
		notice("矢がない", 1.5)
		return false
	bow.start()
	Sfx.play("bow_draw")
	return true

## 離して撃つ。カーソルの所へ（届かなければ手前に）山なりに飛ぶ。技能「連射」なら2本。
func release_bow() -> bool:
	var r := bow.release()
	if r <= 0.0:
		return false
	var shots := maxi(2 if _bow_skills() >= 3 else 1, int(run.inventory.equipment.trait_of(Equipment.Slot.BOW, "multi", 1)))
	var fired := false
	for i in shots:
		var k := run.inventory.take_arrow(_bow_skills())
		if k < 0:
			break
		if Charms.has(run.inventory, Charms.QUIVER) and rng.randf() < Charms.QUIVER_SAVE:
			run.inventory.add(Arrow.ID[k], 1)  # 狩人の矢筒：矢が減らない
		var target := _aim_point()
		if i == 1:  # 2本目は少し横にずらす
			var side := (target - player.mover.pos).normalized().orthogonal() * 6.0
			target += side
		_fire_arrow(k, r, target)
		fired = true
	if fired:
		player.anim.play_loose()
		Sfx.play("bow_shoot")
	return fired

func _fire_arrow(kind: Arrow.Kind, r: float, target: Vector2) -> void:
	FieldMagic.fire_arrow(self, kind, r, target)

func shots_in_flight() -> int:
	return _shots.size()

## 飛んでいる矢を、今の位置・高さ・傾きに合わせる（傾きの段が変わったときだけ模型を替える）。
func _place_shot(a: Arrow, s: StackSprite) -> void:
	FieldMagic.place_shot(a, s)

## 落ちた矢は、少しの間地面に刺さったまま見せる。
func _stick_arrow(a: Arrow) -> void:
	FieldMagic.stick_arrow(self, a)

## 飛んでいる矢を進め、落ちた所の敵（同じ高さ）に当てる。
func _step_shots(delta: float) -> void:
	FieldMagic.step_shots(self, delta)

func _bow_range() -> float:
	var hawk := Charms.HAWK_RANGE if Charms.has(run.inventory, Charms.HAWK) else 1.0
	return float(run.inventory.equipment.trait_of(Equipment.Slot.BOW, "range", 1.0)) * hawk

func _arrow_landed(a: Arrow, dmg: int, from := Vector2.ZERO) -> void:
	FieldMagic.arrow_landed(self, a, dmg, from)

## 毒・やけどのダメージ。
func _step_poison(delta: float) -> void:
	if area_state.result != AreaState.Result.PLAYING:
		return
	for list in [enemies, bosses]:
		for e in list:
			if is_instance_valid(e) and e.walker.alive:
				var d: int = e.walker.update_poison(delta)
				if d > 0:
					_popup(e.walker.pos, e.walker.height, d, Color("ff9a52") if e.walker.is_burning() else Color("9be36b"))
					if not e.walker.alive:
						Sfx.play("boss_die" if e is Boss else "enemy_die", e.walker.pos)

## 回転斬り（剣の3つ目の技能、Space）。周りの敵をまとめて斬る。式は普通の一振りと同じ。
func spin_slash() -> bool:
	if area_state.result != AreaState.Result.PLAYING or is_switching() or not player.controllable or modal_open():
		return false
	var st := run.stats
	if hotbar.selected != Hotbar.Item.SWORD or st.skills_in(PlayerStats.Stat.SWORD) < 3:
		return false
	if run.inventory.equipment.effective(Equipment.Slot.SWORD) == 0 or not sword.try_spin():
		return false
	var mv := player.mover
	player.spin()
	Sfx.play("spin")
	var id := run.inventory.equipment.current(Equipment.Slot.SWORD)
	var reach := float(ItemCatalog.trait_value(id, "reach", 1.0))
	for g in _closed_gimmicks():
		if g.by_spin(mv.pos, mv.height, map, reach):
			try_open_gimmick(g)
	FieldMagic.parry_bullets(self, true, reach)
	for e in targets():
		if Sword.hits_around(mv.pos, mv.height, e.walker.pos, e.walker.height, reach + body_extra(e) / Sword.REACH):
			var dmg := Damage.sword(current_attack(), st.points_in(PlayerStats.Stat.SWORD), 0)
			damage_target(e, dmg, mv.pos, id, Color.WHITE, "sword", KNOCK_SPIN)
	for r in boulders:
		var b: Boulder = r[0]
		if b.resting() and Sword.hits_around(mv.pos, mv.height, b.pos, b.height, reach):
			push_boulder(b, b.pos - mv.pos)
	return true

## 今の装備で持ちかえられる物の姿（立ち姿・歩く姿・鉄球を放した姿）を、先に作っておく
## （立ち姿は1つ作るのに50〜80msかかるので、持ちかえたときに止まらないように）。
func warm_hero_looks() -> void:
	var eq := run.inventory.equipment
	var helds := ["", "heal"]
	for slot in [Equipment.Slot.BALL, Equipment.Slot.SWORD, Equipment.Slot.BOW, Equipment.Slot.STAFF]:
		if eq.current(slot) != "":
			helds.append(eq.current(slot))
	HeroModel.warm(helds, eq.current(Equipment.Slot.ARMOR))

## 主人公が手に持って見せる物（HeroModel）。鉄球・剣・弓・杖は品物の id、回復は "heal"。
## 鉄球は持っている間だけ両手で抱える（落としたあとは何も持たない）。
func held_look() -> String:
	match hotbar.selected:
		Hotbar.Item.IRON_BALL:
			if ball.rules_ball.state == IronBall.State.HELD:
				return run.inventory.equipment.current(Equipment.Slot.BALL)
		Hotbar.Item.SWORD, Hotbar.Item.BOW, Hotbar.Item.STAFF:
			return run.inventory.equipment.current(Hotbar.WEAPON_SLOT[hotbar.selected])
		Hotbar.Item.TOOL:
			return "heal"  # 道具は薬のびんの姿
	return ""

## 剣は左ボタンを押したままでも、振れるようになるたびに振る。
func _hold_to_swing() -> void:
	var held := hotbar.selected == Hotbar.Item.SWORD or hotbar.selected == Hotbar.Item.STAFF
	if held and not modal_open() and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_face_cursor()
		use_item()

## 手に持つ杖で、今使える魔法（ステータスの魔法の数まで）。
func usable_spells() -> Array:
	return ItemCatalog.usable_spells(run.inventory.equipment.current(Equipment.Slot.STAFF), run.stats.spell_slots())

## 選んでいる魔法。使えるものがなければ -1。
func current_spell() -> int:
	return magic.current(usable_spells())

## ホイールで使う魔法を替える。
func cycle_spell(d: int) -> void:
	magic.cycle(d, usable_spells())

## 魔法の狙い。画面の点 screen にカーソルがあるとき、狙う点・高さの段・重なっている敵。
## 敵の体にカーソルを重ねると、その敵に合う。そうでなければ、カーソルの下の地面。
func magic_aim_at(screen: Vector2) -> Dictionary:
	return FieldMagic.magic_aim_at(self, screen)

## 火柱・炎の雨を起こす点（届く所まで）。
func _spell_point(spell: int, aim: Dictionary) -> Vector2:
	return FieldMagic.spell_point(self, spell, aim)

## 魔法を使う（押したままで続けて使う）。マナが足りなければ false。
func cast_spell(screen = null) -> bool:
	return FieldMagic.cast_spell(self, screen)

## 杖の特色で変わる、魔法のマナの倍率。
func spell_cost_mult() -> float:
	return float(run.inventory.equipment.trait_of(Equipment.Slot.STAFF, "cost", 1.0))

## 雷：狙った点に落ちる。自分と同じか低い所の敵に当たる（高い所からでなくてもよい）。
func _thunder(point: Vector2) -> void:
	FieldMagic.thunder(self, point)

## 魔法を敵に当てる。from_h は使ったときの段で、それより高い所の敵には当たらない（false を返す）。
func _hit_enemy(e, spell: int, from_h: int) -> bool:
	return FieldMagic.hit_enemy(self, e, spell, from_h)

## 無の弾・火の玉：狙った高さへまっすぐ飛ばす。
func _launch_bolt(spell: int, aim: Dictionary) -> void:
	FieldMagic.launch_bolt(self, spell, aim)

func bolts_in_flight() -> int:
	return _bolts.size()

func _place_bolt(p: Pellet, s: StackSprite) -> void:
	FieldMagic.place_bolt(p, s)

## 魔法の弾を進める。体に当たった敵にダメージ。火の玉は止まった所で弾けて、まわりも焼く。
func _step_bolts(delta: float) -> void:
	FieldMagic.step_bolts(self, delta)

## 火の玉が弾ける。まわりの、高さの近い敵にダメージとやけど。地面の近くなら、そこが少しの間燃える。
func _explode(pos: Vector2, z: float, from_h: int) -> void:
	FieldMagic.explode(self, pos, z, from_h)

## 燃えている所に入った敵はやけどする。
func _step_fires(delta: float) -> void:
	FieldMagic.step_fires(self, delta)

func fires_burning() -> int:
	return _fires.size()

## 火柱：狙った点に立ち、そこの敵に当たる。自分より高い所の敵には当たらない。
func _fire_pillar(point: Vector2) -> void:
	FieldMagic.fire_pillar(self, point)

## 炎の雨：狙った点のまわりに降る。自分より高い所の敵には当たらない。高い所から使うほど広い。
func _fire_rain(point: Vector2) -> void:
	FieldMagic.fire_rain(self, point)

## 少しの間だけ出す絵を置く。
func _effect_sprite(model: VoxelModel, pos: Vector2, h: int, lift: float, seconds: float) -> StackSprite:
	var s := StackSprite.new()
	s.camera = camera
	s.world_pos = pos
	s.base_height = h
	s.lift_px = lift
	s.sort_by_cell = true
	s.sort_map = map
	s.sort_radius = 3.0
	s.draw_bias = 2
	s.voxel_scale = Props.VOXEL_SCALE
	s.set_model(model)
	s.refresh()
	_area_root.add_child(s)
	if s.is_flat_mark():
		s.add_to_group(OverlapSorter.FLAT_MARKS)
	_effects.append([s, seconds])
	return s

func _step_effects(delta: float) -> void:
	for i in range(_effects.size() - 1, -1, -1):
		_effects[i][1] -= delta
		# ほかの所（転がる大岩・大蛇の影など）が先に消した絵もある。型付きの変数に入れる前に確かめる（消えた絵を入れるとエラーで止まる）
		var s = _effects[i][0]
		if _effects[i][1] <= 0.0 or not is_instance_valid(s):
			if is_instance_valid(s):
				s.queue_free()
			_effects.remove_at(i)
			continue
		var flicker := 1.0 if s.has_meta("steady") else 0.85 + 0.15 * sin(_arrow_blink * 20.0)  # 炎はゆらめく
		if not s.get_meta("custom_alpha", false):
			s.modulate.a = (1.0 if s.has_meta("hold") else clampf(_effects[i][1] * 4.0, 0.0, 1.0)) * flicker
		if _effects[i].size() >= 6:  # 模型を替えて動かす（[絵, 残り秒, 模型の列, 1枚の秒, くり返すか, たった秒]）
			var e: Array = _effects[i]
			var frames: Array = e[2]
			var before := int(e[5] / e[3])
			e[5] += delta
			var k := int(e[5] / e[3])
			if k != before:
				s.set_model(frames[k % frames.size()] if e[4] else frames[mini(k, frames.size() - 1)])

## 敵の落とし物を置く（このエリアにいる間だけ残る）。
func spawn_drop(cell: Vector2i, id: String, amount: int) -> void:
	var s := _marker(cell, Props.pickup(id), 1)
	var beam: StackSprite = null
	if ItemCatalog.exists(id):  # 装備は遠くからでも見つかるように、光の柱を立てる（2026-12-24）
		beam = _marker(cell, Props.light_beam(ItemIcons.rank_color(id)), 2, false)
	_drops.append([cell, id, amount, s, beam])

func drops_left() -> int:
	return _drops.size()

## 技能を覚えたときの知らせ。使い方があるものは、そのキーも出す。
func _on_skill_learned(skill: String) -> void:
	Sfx.play("skill")
	var how := {
		"回復の心得": "回復道具で戻るいのちが25%増える",
		"早飲み": "回復道具の待ち時間が10秒から8秒になる",
		"食いしばり": "倒れるダメージを1度だけ いのち1で耐える",
		"体勢崩し": "ボスの構えを崩しやすく、敵を強く弾く",
		"会心の一撃": "ときどき与えたダメージが1.5倍になる",
		"追い打ち": "崩れた・目を回した敵へのダメージが増える",
		"しゃがみ": "%s：しゃがむ（敵の弾をよける）" % " か ".join(_keys_of("crouch")),
		"回転斬り": "剣を持って %s：回転斬り" % _k("spin"),
		"受け身": "4段まで飛び降りられる",
		"回避ステップ": "移動しながら %s：回避ステップ（止まって押すとしゃがみ）" % " か ".join(_keys_of("crouch")),
		"矢の種類": "%s：弓の枠で毒矢などを選べる" % _k("inventory"),
		"走り撃ち": "弓を構えたまま全力で走り・溜められる",
		"落下斬り強化": "落下斬りの受付が長くなり、高く落ちるほど大きく効く",
		"弾き返し": "剣を振って敵の弾を跳ね返せる",
		"魔法2つ目": "杖に魔法が2つあれば、ホイールで替えて使える",
		"最大マナ＋15・回復": "マナが %d までたまり、自然回復も早くなる" % run.stats.max_mana(),
		"魔法3つ目": "杖に魔法が3つあれば、3つとも使える",
	}
	notice("技能「%s」を覚えた！\n%s" % [skill, how.get(skill, "")], 4.0)

## 拾った（宝箱・落ちているもの・敵の落とし物）ときの知らせ。
func _on_picked(id: String, amount: int) -> void:
	player.anim.play_pickup()  # かがんで拾う
	Sfx.play("coin" if id == ItemCatalog.MONEY else ("item" if ItemCatalog.exists(id) else "pickup"))
	if not run.last_salvage.is_empty():
		var got: Array[String] = []
		for m in run.last_salvage:
			got.append("%s×%d" % [ItemCatalog.name_of(m), run.last_salvage[m]])
		notice(("%sは もう持っているので、代わりに\n%s" if Charms.is_charm(id) else "%sは もう持っているので素材にした\n%s") % [ItemCatalog.name_of(id), "　".join(got)], 3.0)
	elif ItemCatalog.exists(id):
		warm_hero_looks()
		var slot := ItemCatalog.slot(id)
		var how := {Equipment.Slot.SWORD: "2：持ちかえ　クリック：振る", Equipment.Slot.BOW: "3：持ちかえ　押して溜め、離して撃つ",
			Equipment.Slot.STAFF: "4：持ちかえ　ホイール：魔法を替える", Equipment.Slot.BALL: "%s：持ち物で選ぶ" % _k("inventory"),
			Equipment.Slot.ARMOR: "%s：持ち物で着る" % _k("inventory")}
		notice("%sを手に入れた！\n%s" % [ItemCatalog.label(id), how.get(slot, "")], 3.0)
	elif id == ItemCatalog.MONEY:
		notice("お金 ＋%d" % amount, 1.2)
	else:
		var text := "%s ×%d" % [ItemCatalog.name_of(id), amount]
		for r in run.goal_rows():
			if r[0] == id:
				text += "　目標 %d/%d" % [r[1], r[2]]
		if run.goal_ready():
			text += "\n%sの材料がそろった！" % ItemCatalog.name_of(run.goal)
		notice(text, 1.5)
	if id == Story.KEEPSAKE:
		_story_queue.append([0.8, "", Story.CHARM_FOUND, false])

## 手に持つ道具（5番、ホイールで替える）を使う。
func use_tool() -> bool:
	return FieldMagic.use_tool(self)

## 爆弾を投げる（届くのは4マスまで）。1秒で弾けて、まわりの敵とボスにダメージ。下から上へは届かない。
func _throw_bomb(point: Vector2, power: int) -> void:
	FieldMagic.throw_bomb(self, point, power)

func _step_bombs(delta: float) -> void:
	FieldMagic.step_bombs(self, delta)

func open_inventory() -> bool:
	if area_state.result != AreaState.Result.PLAYING or is_switching():
		return false
	menu.open()
	Sfx.play("ui_open")
	return true

func close_inventory() -> void:
	menu.close()

## カーソルが指している地面の点。
func _aim_point() -> Vector2:
	return camera.pick_ground(get_local_mouse_position(), map, MAX_HEIGHT)

func _face_cursor() -> void:
	if area_state.result != AreaState.Result.PLAYING or is_switching() or player == null or player.mover == null:
		return
	var target := IronBall.reach_point(player.mover.pos, _aim_point(), ball.rules_ball.reach)
	if target.distance_to(player.mover.pos) > 4.0:
		player.mover.facing = (target - player.mover.pos).normalized()

## カーソルの方を向かせ、鉄球が落ちる点に印を出す。
func _update_aim() -> void:
	var playing := area_state.result == AreaState.Result.PLAYING and not is_switching()
	var target := IronBall.reach_point(player.mover.pos, _aim_point(), ball.rules_ball.reach)
	if playing and target.distance_to(player.mover.pos) > 4.0:
		player.mover.facing = (target - player.mover.pos).normalized()
	var show := playing and hotbar.selected == Hotbar.Item.IRON_BALL \
		and ball.rules_ball.state == IronBall.State.HELD and IronBall.can_drop_at(target, map, player.mover.height)
	var show_reticle := false
	var spell := current_spell() if playing and hotbar.selected == Hotbar.Item.STAFF else -1
	if spell in Magic.BOLTS:
		# 魔法の弾：狙う高さに輪を浮かべ、その真下の地面に影を出す
		var aim := magic_aim_at(get_local_mouse_position())
		target = aim["point"]
		var c := HeightMap.world_to_cell(target)
		show = map.in_bounds(c)
		show_reticle = show
		aim_reticle.world_pos = target
		aim_reticle.base_height = aim["level"]
		aim_reticle.lift_px = 4.0
	elif spell >= 0:
		# 火柱・炎の雨：届く所までの地面に影を出す
		target = _spell_point(spell, magic_aim_at(get_local_mouse_position()))
		show = map.in_bounds(HeightMap.world_to_cell(target))
	aim_reticle.force_hidden = not show_reticle
	if playing and bow.charging:
		# 弓を溜めている間は、今離したら矢が落ちる点（届かなければ手前）
		target = Bow.landing(player.mover.pos, player.mover.height, _aim_point(), bow.rate(), map, _bow_range())
		show = map.in_bounds(HeightMap.world_to_cell(target))
	aim_marker.force_hidden = not show
	if show:
		aim_marker.world_pos = target
		aim_marker.base_height = map.get_height(HeightMap.world_to_cell(target))
		var hi_ball := hotbar.selected == Hotbar.Item.IRON_BALL and (player.mover.height - aim_marker.base_height) >= 2
		aim_marker.modulate = Color(1.0, 0.86, 0.32, 1.0) if hi_ball else Color.WHITE

## 死亡処理を始める。お金の半分が消える（持ち物と装備は失わない。2026-12-24）。操作を止める。
func kill_player(fell: bool) -> void:
	if FieldTrial.revive(self) or not area_state.on_player_died(fell):
		return
	_cancel_hook()
	_lost_money = 0 if trial != null else run.on_death()  # 試練の階段では、お金は減らない
	player.controllable = false
	if not fell:
		hitstop.hit(HitStop.PLAYER_DOWN)  # やられた瞬間を止めて、画面を光らせる（#003）
		flash_screen(0.25)
	if fell:
		player.anim.play_fall()  # 両手を上げて落ちていく
		Sfx.play("fall")
	else:
		player.anim.play_die()  # ひざをついてから横たわる
		Sfx.play("die")

## 野営地のたき火から再開する。敵は復活しない（倒した敵は時間で戻る）。
func respawn() -> void:
	_cancel_hook()
	buffs.clear()
	heal_cooldown = 0.0
	_guts_ready = true
	var back := FieldTrial.back(self)
	if back.is_empty():
		enter_area(run.checkpoint_area, run.respawn_cell())
	else:
		enter_area(back["area"], back["cell"])
	_sync_ball_rank()
	if Hotbar.WEAPON_SLOT.has(hotbar.selected) and run.inventory.equipment.effective(Hotbar.WEAPON_SLOT[hotbar.selected]) == 0:
		hotbar.selected = Hotbar.Item.IRON_BALL
	apply_stats()
	player.set_hp(player.max_hp)
	player.clear_invulnerable()
	player.anim.revive()
	player._dodge_t = 0.0
	player.dodge_cd = 0.0
	player._drop_lift = 0.0
	player.crouching = false
	player.crouch.reset()
	player.lift_px = 0.0
	player.modulate.a = 1.0
	player.controllable = true
	_title_time = 0.0

## 門で閉じた出口を、このエリアの側から開けられる所（出口の1マス内側）に立っていれば開ける。
func try_open_door() -> bool:
	if area_state.result != AreaState.Result.PLAYING or is_switching():
		return false
	var ex := _gate_here()
	if ex == null:
		return false
	if not run.can_open_door(ex.door_id):
		notice(door_hint(ex.door_id), 2.5)
		return false
	run.open_door(ex.door_id)
	player.anim.play_push()
	Sfx.play("seal" if ex.door_id == RunState.SEAL_DOOR else "door")
	for c in ex.cells(area.size()):
		map.set_blocker(c, HeightMap.Blocker.NONE)
	if ex.door_id == Story.KEEP_DOOR:
		FieldVillage.clear_fog(_gate_nodes.get(ex.door_id, []))
	else:
		for s in _gate_nodes.get(ex.door_id, []):
			s.queue_free()
	_gate_nodes.erase(ex.door_id)
	_add_arrows(ex)
	if ex.door_id == Story.KEEP_DOOR:
		_story_queue.append([0.6, "", Story.CHARM_ANSWERS, false])
	return true

func _gate_here() -> ExitDef:
	var c := player.mover.cell()
	for ex in area.exits:
		if ex.door_id == "" or not ex.opens_here or run.is_door_open(ex.door_id):
			continue
		for g in ex.cells(area.size()):
			if g - ex.outward() == c:
				return ex
	return null

func _close_gate(ex: ExitDef) -> void:
	var nodes := []
	var fog := ex.door_id == Story.KEEP_DOOR  # 村の裏口をふさぐ、黒い霧（2026-12-27）
	var model := Props.seal() if ex.door_id == RunState.SEAL_DOOR else (Props.black_fog() if fog else Props.gate())
	for c in ex.cells(area.size()):
		map.set_blocker(c, HeightMap.Blocker.DOOR)
		var s := _marker(c, model, 1, not fog)
		if fog:
			FieldVillage.drift(s, c.x)
		nodes.append(s)
	_gate_nodes[ex.door_id] = nodes

func _add_arrows(ex: ExitDef) -> void:
	var model := Props.exit_arrow(ex.outward())
	for c in ex.cells(area.size()):
		var s := _marker(c, model, 0, false)
		s.lift_px = 0.5
		_arrows.append(s)

func arrow_count() -> int:
	return _arrows.size()

func _step_bullets(delta: float) -> void:
	FieldMagic.step_bullets(self, delta)

func _on_enemy_shot(b: Bullet) -> void:
	FieldMagic.on_enemy_shot(self, b)

## 弾の絵を弾の高さ（z）に合わせる。
func _place_bullet_sprite(b: Bullet, s: StackSprite) -> void:
	FieldMagic.place_bullet_sprite(b, s)

## これだけ高い所（段）から落とした鉄球で倒すと、大きくほめる
const PRAISE_LEVELS := 2

## 鉄球が着いた。ダメージは17章の式で、攻撃力（強い鉄球なら上乗せ）・落とした高さ・レベルで決まる。
func _on_ball_landed(land_pos: Vector2, _legacy_damage: int) -> void:
	Sfx.play("ball_land", land_pos, 0.0, 0.04)
	if area_state.result != AreaState.Result.PLAYING:
		return  # 死んでいる間に着いた鉄球は何も壊さない
	for g in _closed_gimmicks():
		if g.by_ball(land_pos, ball.rules_ball.fall_levels):
			try_open_gimmick(g)
	var id := ball.rules_ball.item
	var damage := Damage.iron_ball(current_attack() if hotbar.selected == Hotbar.Item.IRON_BALL else _ball_attack(), ball.rules_ball.fall_levels, run.stats.level)
	damage = roundi(damage * Charms.stone_mult(run.inventory, ball.rules_ball.fall_levels))
	var radius := IronBall.hit_radius(float(ItemCatalog.trait_value(id, "radius", 1.0)))
	var hi_ball := ball.rules_ball.fall_levels >= PRAISE_LEVELS
	var direct_hits := {}
	for e in targets():
		if IronBall.hits(land_pos, ball.rules_ball.height, e.walker.pos, e.walker.height, radius + body_extra(e)):
			direct_hits[e] = true
			# 鉄球は上から落ちるので、盾では防げない（浮いている敵には当たらない）。ボスの弱点は、ボスが決める
			if hi_ball and e is Enemy:
				_praise[e] = "高所の一撃！"
			damage_target(e, damage, land_pos, id, Color.WHITE, "ball", -1.0, hi_ball)
			if hi_ball and e is Enemy and e.walker.alive:
				e.expose = maxf(e.expose, Enemy.EXPOSE_SECONDS)
			_praise.erase(e)
	if hi_ball:
		camera.shake(1.8)
		_effect_sprite(Props.rain_ring(radius * 1.5), land_pos, ball.rules_ball.height, 0.0, 0.25)
		for e in targets():
			if direct_hits.has(e) or not (e is Enemy) or not is_instance_valid(e) or not e.walker.alive or e.airborne():
				continue
			if Damage.can_hit(ball.rules_ball.height, e.walker.height) and e.walker.pos.distance_to(land_pos) <= radius * 1.5 + body_extra(e):
				e.expose = maxf(e.expose, Enemy.EXPOSE_SECONDS * 0.8)
				_knock(e, land_pos, 10.0)
				_popup_text(e.walker.pos, e.walker.height + 1, "衝撃！", Color("ffd54a"))
	_hit_boulders(land_pos, ball.rules_ball.height, radius, player.mover.pos)
	FieldHazards.hit_ledges(self, land_pos, ball.rules_ball.height)

func _ball_attack() -> int:
	var extra := int(ItemCatalog.trait_value(ball.rules_ball.item, "atk", 0)) + int(buffs.value("atk"))
	return run.stats.attack(run.inventory.equipment.attack_of(ball.rules_ball.item) + extra)

## マスに小物（Props の模型）を置く。outline なら主人公と同じ暗いふちを付ける。
func _marker(cell: Vector2i, model: VoxelModel, bias: int, outline := true) -> StackSprite:
	var s := StackSprite.new()
	s.camera = camera
	s.world_pos = HeightMap.cell_center(cell)
	s.base_height = map.get_height(cell)
	s.sort_by_cell = true
	s.sort_map = map
	s.draw_bias = bias
	s.voxel_scale = Props.VOXEL_SCALE
	if outline:
		s.outline_color = Player.OUTLINE_COLOR
	s.set_model(model)
	s.refresh()
	_area_root.add_child(s)
	if s.is_flat_mark():
		s.add_to_group(OverlapSorter.FLAT_MARKS)
	return s

# ---------------------------------------------------------------- 仕掛け・商人・ボスの像・全体マップ（2026-11-25）

## 開いた仕掛けの形を地図に書く（的の橋は、橋の絵にする。水門の溶岩は石床にする）。
func _apply_open(g: Gimmick) -> void:
	g.open(map)
	if g.kind == Gimmick.Kind.TARGET:
		for c in g.cells:
			_deco[c] = "bridge"
	elif g.kind == Gimmick.Kind.DRAIN:
		for c in g.cells:
			if _deco.get(c, "") == "lava":
				_deco[c] = "paving"
				_lava_cells.erase(c)
			else:
				_deco.erase(c)

func _closed_gimmicks() -> Array[Gimmick]:
	var out: Array[Gimmick] = []
	if area_state.result != AreaState.Result.PLAYING:
		return out
	for g in area.gimmicks:
		if not run.is_gimmick_open(g.id):
			out.append(g)
	return out

func _place_gimmicks() -> void:
	var has_gaze := false
	for g in area.gimmicks:
		var opened := run.is_gimmick_open(g.id)
		if g.kind in [Gimmick.Kind.TARGET, Gimmick.Kind.PLATE, Gimmick.Kind.LEVER, Gimmick.Kind.CRYSTAL, Gimmick.Kind.SEESAW, Gimmick.Kind.DRAIN, Gimmick.Kind.TWIN]:
			var ts := []
			for c in g.trigger:
				var flat := g.kind in [Gimmick.Kind.PLATE, Gimmick.Kind.TWIN]
				var lit := g.kind == Gimmick.Kind.CRYSTAL and opened
				ts.append(_marker(c, switch_model(g.kind, opened), 0 if flat else 1, not lit))
			_target_nodes[g.id] = ts
		if not opened and g.kind not in [Gimmick.Kind.TARGET, Gimmick.Kind.CRYSTAL, Gimmick.Kind.SEESAW, Gimmick.Kind.DRAIN]:
			var ns := []
			if g.kind == Gimmick.Kind.PILLAR:
				for t in g.trigger:
					ns.append(_marker(t, Props.pillar_support(), 1))
			elif g.kind == Gimmick.Kind.GAZE:
				has_gaze = true
				var face_turn := Gimmick.gaze_face(g).angle() - PI / 2
				for t in g.trigger:
					var st := _marker(t, Props.gaze_statue(is_gaze_frontal(g)), 1)
					st.turn = face_turn
					st.set_meta("gaze_statue", true)
					ns.append(st)
				for c in g.cells:
					if not g.trigger.has(c):
						ns.append(_marker(c, gimmick_model(g.kind, _prize_at(c)), 1))
			else:
				for c in g.cells:
					ns.append(_marker(c, gimmick_model(g.kind, _prize_at(c)), 1))
			_gimmick_nodes[g.id] = ns
	if has_gaze:
		_gaze_overlay = _GazeOverlay.new()
		_gaze_overlay.camera = camera
		_gaze_overlay.z_index = 3950
		_area_root.add_child(_gaze_overlay)

## 仕掛けのふさぐマスの模型。prize（拾いものの id）があれば、宝が中に入った、どの向きから見ても同じ形（2026-12-29）。
static func gimmick_model(kind: Gimmick.Kind, prize := "") -> VoxelModel:
	match kind:
		Gimmick.Kind.CRACK:
			return Props.crack_rock(prize != "")
		Gimmick.Kind.THORNS:
			return Props.thorns() if prize == "" else Props.around(Props.pickup(prize), "thorns", prize)
		Gimmick.Kind.VINES:
			return Props.vines() if prize == "" else Props.around(Props.pickup(prize), "vines", prize)
		Gimmick.Kind.BRITTLE:
			return Props.brittle_wall() if prize == "" else Props.brittle_box()
	return Props.bars() if prize == "" else Props.around(Props.pickup(prize), "cage", prize)

## 仕掛けの、武器を当てる所の模型（的・押し板・レバー・水晶・天秤・水門）。opened なら開けた後の姿。
static func switch_model(kind: Gimmick.Kind, opened: bool) -> VoxelModel:
	match kind:
		Gimmick.Kind.PLATE, Gimmick.Kind.TWIN:
			return Props.plate(opened)
		Gimmick.Kind.LEVER:
			return Props.lever(opened)
		Gimmick.Kind.CRYSTAL:
			return Props.crystal(opened)
		Gimmick.Kind.SEESAW:
			return Props.seesaw(opened)
		Gimmick.Kind.DRAIN:
			return Props.sluice(opened)
	return Props.target(opened)

const GAZE_RANGE := 88.0
const GAZE_INTERVAL := 0.9
const GAZE_DAMAGE := 2

class _GazeOverlay extends Node2D:
	var camera: StackCamera
	var beams: Array = []
	func _draw() -> void:
		if camera == null or beams.is_empty():
			return
		for b in beams:
			var a: Vector2 = camera.world_to_screen(b[0], float(b[1]))
			var t: Vector2 = camera.world_to_screen(b[2], float(b[3]))
			var col := Color(1.0, 0.25, 0.35, 0.9) if b[4] else Color(1.0, 0.35, 0.45, 0.38)
			var n := maxi(4, int(a.distance_to(t) / 3.0))
			for i in n + 1:
				if i % 2 == 0 or b[4]:
					var p := a.lerp(t, float(i) / n)
					draw_rect(Rect2(p.floor(), Vector2(1.5, 1.5)), col)

func is_gaze_frontal(g: Gimmick) -> bool:
	if camera == null:
		return false
	return cos(angle_difference(camera.angle, Gimmick.gaze_view_angle(g))) > 0.5

func try_open_gimmick(g: Gimmick) -> bool:
	if g.kind == Gimmick.Kind.GAZE and is_gaze_frontal(g):
		var tc: Vector2i = g.trigger[0]
		var at := HeightMap.cell_center(tc)
		_popup_text(at, map.get_height(tc) + 2, "視線に阻まれた！", Color("ff6070"))
		notice("視線の石像に見られている！\n%s/%s でカメラを横へ回して壊そう" % [_k("cam_left"), _k("cam_right")], 2.0)
		Sfx.play("block", at)
		return false
	open_gimmick(g)
	return true

func _step_gaze(delta: float) -> void:
	var had_beams := not _gaze_beams.is_empty()
	_gaze_beams.clear()
	if _gaze_overlay == null:
		return
	if area == null or map == null or player == null or player.mover == null or area_state.result != AreaState.Result.PLAYING:
		if had_beams and is_instance_valid(_gaze_overlay):
			_gaze_overlay.beams = _gaze_beams
			_gaze_overlay.queue_redraw()
		return
	var mv := player.mover
	for g in _closed_gimmicks():
		if g.kind != Gimmick.Kind.GAZE or g.trigger.is_empty():
			continue
		var tc: Vector2i = g.trigger[0]
		var sp := HeightMap.cell_center(tc)
		var th: int = map.get_height(tc)
		var frontal := is_gaze_frontal(g)
		for s in _gimmick_nodes.get(g.id, []):
			if is_instance_valid(s) and s.get_meta("gaze_statue", false) and s.get_meta("gaze_frontal", !frontal) != frontal:
				s.set_meta("gaze_frontal", frontal)
				s.set_model(Props.gaze_statue(frontal))
		if not frontal:
			_gaze_cd.erase(g.id)
			continue
		if mv.pos.distance_to(sp) <= GAZE_RANGE and absi(mv.height - th) <= 2:
			var cd := float(_gaze_cd.get(g.id, 0.55)) - delta
			_gaze_beams.append([sp, th * StackSprite.LEVEL_PX + 10.0, mv.pos, mv.height * StackSprite.LEVEL_PX + 8.0, cd < 0.25])
			if cd <= 0.0:
				cd = GAZE_INTERVAL
				if hurt_player(GAZE_DAMAGE):
					_popup_text(mv.pos, mv.height + 2, "視線！", Color("ff6070"))
					Sfx.play("hit", mv.pos)
					var push := (mv.pos - sp).normalized()
					if push != Vector2.ZERO:
						var saved_facing := mv.facing
						for step in 3:
							mv.move(push * 4.0)
						mv.facing = saved_facing
			_gaze_cd[g.id] = cd
		else:
			_gaze_cd.erase(g.id)
	if is_instance_valid(_gaze_overlay) and (had_beams or not _gaze_beams.is_empty()):
		_gaze_overlay.beams = _gaze_beams
		_gaze_overlay.queue_redraw()

## 仕掛けを開ける（岩が砕ける・橋が下りる・茨が燃える・つたが切れる）。死んでも開いたまま。
func open_gimmick(g: Gimmick) -> void:
	if run.is_gimmick_open(g.id):
		return
	run.open_gimmick(g.id)
	_apply_open(g)
	for s in _gimmick_nodes.get(g.id, []):
		if is_instance_valid(s):
			s.queue_free()
	_gimmick_nodes.erase(g.id)
	for i in _pickup_nodes:  # 中の宝が見える。高台がくずれたら、宝もいっしょに下りる
		var node: StackSprite = _pickup_nodes[i]
		if is_instance_valid(node) and g.cells.has(area.pickups[i][0]):
			node.force_hidden = pickup_sealed(i)
			node.base_height = map.get_height(area.pickups[i][0])
			node.refresh()
	match g.kind:
		Gimmick.Kind.CRACK:
			notice("岩が砕けた！", 1.5)
			camera.shake(3.0)
			Sfx.play("break")
			for c in g.cells:
				var dust := ImpactDust.new()
				dust.setup(camera, HeightMap.cell_center(c), map.get_height(c), 4)
				_area_root.add_child(dust)
		Gimmick.Kind.THORNS:
			notice("茨が燃えつきた！", 1.5)
			Sfx.play("burn")
			for c in g.cells:
				_effect_sprite(Props.flame(rng.randi() % 3), HeightMap.cell_center(c), map.get_height(c), 0.0, 0.8)
		Gimmick.Kind.VINES:
			notice("つたを斬った！", 1.5)
			Sfx.play("snip")
		Gimmick.Kind.TARGET:
			notice("的に当たった！\n橋が下りた", 2.0)
			Sfx.play("bridge")
			for s in _target_nodes.get(g.id, []):
				s.set_model(Props.target(true))
			Terrain.update_cells(map, camera, _terrain_root, _deco, g.cells)
			_sync_occluder_map()
		Gimmick.Kind.PLATE, Gimmick.Kind.LEVER:
			notice(("押し板が沈んだ！" if g.kind == Gimmick.Kind.PLATE else "レバーを引いた！") + "\n鉄格子が上がった", 2.0)
			Sfx.play("switch")
			Sfx.play("lift", HeightMap.cell_center(g.cells[0]), -4.0)
			for s in _target_nodes.get(g.id, []):
				s.set_model(switch_model(g.kind, true))
		Gimmick.Kind.TWIN:
			notice("ふたりが そろった！\n鉄格子が上がった", 2.0)
			Sfx.play("switch")
			Sfx.play("lift", HeightMap.cell_center(g.cells[0]), -4.0)
			for s in _target_nodes.get(g.id, []):
				s.set_model(switch_model(g.kind, true))
		Gimmick.Kind.GUARD:
			notice("敵をすべて倒した！\n鉄格子が上がった", 2.0)
			Sfx.play("lift", HeightMap.cell_center(g.cells[0]), -4.0)
		Gimmick.Kind.CRYSTAL:
			notice("水晶が光った！\n足場がせり上がった", 2.0)
			Sfx.play("seal")
			Sfx.play("lift", HeightMap.cell_center(g.cells[0]))
			camera.shake(2.0)
			for s in _target_nodes.get(g.id, []):
				s.outline_color = Color(0, 0, 0, 0)  # 光っているので、ふちなし
				s.set_model(switch_model(g.kind, true))
			Terrain.update_cells(map, camera, _terrain_root, _deco, g.cells)
			_sync_occluder_map()
			# 足場の上に立っていたら、一緒に上がる
			var pc := player.mover.cell()
			if pc in g.cells:
				player.mover.height = map.get_height(pc)
		Gimmick.Kind.BRITTLE:
			notice("もろい壁が崩れた！", 1.5)
			camera.shake(3.0)
			Sfx.play("break")
			for c in g.cells:
				var dust := ImpactDust.new()
				dust.setup(camera, HeightMap.cell_center(c), map.get_height(c), 5)
				_area_root.add_child(dust)
		Gimmick.Kind.PILLAR:
			notice("支柱が崩れ、高台が落ちた！", 2.0)
			camera.shake(3.5)
			Sfx.play("break")
			for c in g.trigger + g.cells:
				var dust := ImpactDust.new()
				dust.setup(camera, HeightMap.cell_center(c), map.get_height(c), 4)
				_area_root.add_child(dust)
			Terrain.update_cells(map, camera, _terrain_root, _deco, g.cells)
			_sync_occluder_map()
			for e in targets():
				if e is Enemy and is_instance_valid(e) and e.walker.alive and not e.airborne() and g.cells.has(e.walker.cell()):
					var nh: int = map.get_height(e.walker.cell())
					var dh := maxi(1, e.walker.height - nh)
					e.walker.height = nh
					e.stun(2.5)
					e.expose = maxf(e.expose, Enemy.EXPOSE_SECONDS)
					var fd := EnemyWalker.fall_damage(e.walker.max_hp, dh + 1)
					if fd > 0:
						e.walker.take_damage(fd)
						_popup(e.walker.pos, nh, fd, Color("ffd54a"))
					_popup_text(e.walker.pos, nh + 2, "崩落！", Color("ffd54a"))
			var pcp := player.mover.cell()
			if pcp in g.cells:
				player.mover.height = map.get_height(pcp)
		Gimmick.Kind.SEESAW:
			notice("天秤が動き、足場が入れ替わった！", 2.0)
			Sfx.play("switch")
			Sfx.play("lift", HeightMap.cell_center(g.cells[0]))
			camera.shake(2.0)
			for s in _target_nodes.get(g.id, []):
				s.set_model(switch_model(g.kind, true))
			Terrain.update_cells(map, camera, _terrain_root, _deco, g.cells)
			_sync_occluder_map()
			var pcs := player.mover.cell()
			if pcs in g.cells:
				player.mover.height = map.get_height(pcs)
			for e in targets():
				if is_instance_valid(e) and e.walker.alive and not e.walker.flying and g.cells.has(e.walker.cell()):
					e.walker.height = map.get_height(e.walker.cell())
		Gimmick.Kind.DRAIN:
			notice("水門が開き、流れが引いた！", 2.0)
			Sfx.play("bridge")
			camera.shake(1.8)
			for s in _target_nodes.get(g.id, []):
				s.set_model(switch_model(g.kind, true))
			Terrain.update_cells(map, camera, _terrain_root, _deco, g.cells)
			_sync_occluder_map()
		Gimmick.Kind.GAZE:
			notice("視線の石像を砕いた！", 1.8)
			Sfx.play("break")
			camera.shake(2.5)
			_gaze_cd.erase(g.id)
			for t in g.trigger:
				var dust := ImpactDust.new()
				dust.setup(camera, HeightMap.cell_center(t), map.get_height(t), 4)
				_area_root.add_child(dust)

## 地形の絵を作り直す（橋が下りたとき）。
func _rebuild_terrain() -> void:
	if _terrain_root != null:
		_area_root.remove_child(_terrain_root)
		_terrain_root.queue_free()
	_terrain_root = Node2D.new()
	_area_root.add_child(_terrain_root)
	_area_root.move_child(_terrain_root, 0)
	Terrain.build(map, camera, _terrain_root, _deco)
	_sync_occluder_map()

## 炎の魔法が point のまわり radius に当たった。茨が燃える。
func _burn_gimmicks(point: Vector2, radius: float) -> void:
	for g in _closed_gimmicks():
		if g.by_fire(point, radius):
			try_open_gimmick(g)

## 明かり（2026-11-26）：たき火・燃えている所・火の玉・溶岩・主人公（暗い地方だけ）。Atmosphere が画面を照らす。
func _update_lights() -> void:
	if atmosphere == null:
		return
	if cutscene != null and cutscene.on_set():
		atmosphere.set_lights(cutscene.lights())
		return
	var list := cutscene.lights() if FieldScenes.playing(self) else []
	var flick := 0.92 + 0.08 * sin(_arrow_blink * 13.0) * sin(_arrow_blink * 7.3)
	if _campfire_cell.x >= 0:
		list.append([HeightMap.cell_center(_campfire_cell), map.get_height(_campfire_cell) * StackSprite.LEVEL_PX + 6.0, 100.0 * flick, 1.0])
	if atmosphere.is_dark():
		var mv := player.mover
		list.append([mv.pos, mv.height * StackSprite.LEVEL_PX + 8.0, 64.0, 0.8, 0.0])
	FieldLight.add_lights(self, list, flick)
	for l in _home_lights:
		var g := float(l[4]) if l.size() > 4 else 0.8
		list.append([l[0], l[1], float(l[2]) * flick, float(l[3]), g])
	for b in _braziers:
		list.append([HeightMap.cell_center(b[1]), b[2], 72.0 * flick, 0.9, 0.7])
	for f in _fires:
		list.append([f[0], f[1] * StackSprite.LEVEL_PX + 4.0, 44.0 * flick, 0.9])
	for b in _bolts:
		var p: Pellet = b[0]
		list.append([p.pos, p.z, 30.0, 0.8])
	# 幻の橋の瞳の印：宝を取るまで、ゆっくり明るくなったり暗くなったりして目を引く
	# （2026-11-29、桜井さんの #233：カメラを回すと見える物を、はじめのうちに1回見せる）
	if is_instance_valid(_phantom_rune) and not phantom_opened():
		var pulse := 0.5 + 0.5 * sin(_arrow_blink * 2.4)
		list.append([_phantom_rune.world_pos, _phantom_rune.base_height * StackSprite.LEVEL_PX + 2.0, 22.0 + 10.0 * pulse, 0.5 + 0.3 * pulse, 0.6 + 0.6 * pulse])
		if is_instance_valid(_phantom_goal_rune):
			list.append([_phantom_goal_rune.world_pos, _phantom_goal_rune.base_height * StackSprite.LEVEL_PX + 2.0, 20.0 + 8.0 * pulse, 0.45 + 0.25 * pulse, 0.5 + 0.5 * pulse])
	if not _lava_cells.is_empty():
		var f := camera.focus
		var near := []
		for c in _lava_cells:
			var d := HeightMap.cell_center(c).distance_squared_to(f)
			if d < 150.0 * 150.0 and (c.x + c.y) % 2 == 0:  # 画面の近くの、1つおきのマス
				near.append([d, c])
		near.sort_custom(func(a, b): return a[0] < b[0])
		for e in near.slice(0, 8):
			var c: Vector2i = e[1]
			list.append([HeightMap.cell_center(c), map.get_height(c) * StackSprite.LEVEL_PX, 40.0 * flick, 0.55])
	atmosphere.set_lights(list)

## 暗い地方の石の壁と柱の上に、ところどころかがり火を置く（マスで決まる。MAX_BRAZIERS まで）。
func _place_braziers() -> void:
	_braziers.clear()
	if not area.theme in BRAZIER_THEMES or Shrine.is_room(area.id) or area.id == VillagePlaces.AREA:  # 灯りの村の跡に、火はない（2026-12-27）
		return
	for y in map.size.y:
		for x in map.size.x:
			var c := Vector2i(x, y)
			var kind: String = _deco.get(c, "")
			if not BRAZIER_ON.has(kind) or (x * 7 + y * 13) % 11 != 0:
				continue
			var s := _marker(c, Props.brazier(x % 3), 6, false)
			s.lift_px = BRAZIER_ON[kind]
			_braziers.append([s, c, map.get_height(c) * StackSprite.LEVEL_PX + BRAZIER_ON[kind] + 6.0])
			if _braziers.size() >= MAX_BRAZIERS:
				return

## 霧の谷・塔・廃城の平らな床に小さな水たまりを置く。
func _puddle_cells(m: HeightMap, deco: Dictionary) -> Dictionary:
	var out := {}
	var paths: Dictionary = deco.get("paths", {})
	for y in range(1, m.size.y - 1):
		for x in range(1, m.size.x - 1):
			var c := Vector2i(x, y)
			if m.is_void(c) or m.is_pit(c) or m.is_water(c) or m.is_wall(c):
				continue
			if m.get_blocker(c) != HeightMap.Blocker.NONE or paths.has(c) or deco.has(c):
				continue
			var surf := Terrain.surface_at(m, deco, c)
			if surf != "stone" and surf != "moss":
				continue
			var h := m.get_height(c)
			if m.get_height(c + Vector2i.LEFT) != h or m.get_height(c + Vector2i.RIGHT) != h:
				continue
			if m.get_height(c + Vector2i.UP) != h or m.get_height(c + Vector2i.DOWN) != h:
				continue
			if ((x * 73 + y * 139 + (x * y) * 17) & 7) == 0:
				out[c] = true
	return out

func _sync_occluder_map() -> void:
	if atmosphere == null or map == null:
		return
	if _terrain_root != null and _terrain_root.has_meta("shade"):
		var sh: ShaderMaterial = _terrain_root.get_meta("shade")
		var htex: Texture2D = sh.get_shader_parameter("height_tex") if sh != null else null
		if htex != null:
			atmosphere.set_occluder_texture(htex, Vector2(map.size), float(ShadowMap.HEIGHT_RANGE))
			return
	atmosphere.set_occluder_map(ShadowMap.height_image(map, _deco), Vector2(map.size), ShadowMap.HEIGHT_RANGE)

## 魔法（弾・炎・雷）が point のまわり radius に当たった。水晶が光る・視線の石像が砕ける。
func _magic_gimmicks(point: Vector2, radius: float) -> void:
	for g in _closed_gimmicks():
		if g.by_magic(point, radius):
			try_open_gimmick(g)

## となりにある、まだ引いていないレバー。なければ null。
func lever_here() -> Gimmick:
	if area_state.result != AreaState.Result.PLAYING:
		return null
	for g in _closed_gimmicks():
		if g.by_hand(player.mover.cell(), map):
			return g
	return null

## そばのレバーを引く（F）。なければ false。
func try_pull_lever() -> bool:
	if is_switching():
		return false
	var g := lever_here()
	if g == null:
		return false
	return try_open_gimmick(g)

func gimmick_markers(id: String) -> int:
	return _gimmick_nodes.get(id, []).size()

## 商人を置く。町は道具屋・武器屋・鍛冶屋、地方の休憩所は旅の商人。
func _place_talkers(_info: Dictionary) -> void:
	for m in area.merchants:
		var shop: String = m[1]
		var v: int = {"tool": 0, "weapon": 1, "smith": 3}.get(shop, 2)
		_marker(m[0], Props.merchant(v), 1)
		_talkers.append([m[0], "%s\n%s：お店を見る" % [Shop.NAMES[shop], _k("interact")], shop])

## 近くにいる商人・像の言葉。なければ空。
func _talk_here() -> String:
	var c := player.mover.cell()
	for t in _talkers:
		var tc: Vector2i = t[0]
		if absi(c.x - tc.x) <= 1 and absi(c.y - tc.y) <= 1:
			return t[1]
	return ""

## 2026-11-26（3回目の直し）：宝箱（装備の入った拾いもの）は、歩いて拾わず、そばで F を押して開ける。
## そばとは、同じ高さで、宝箱のマスの中心から CHEST_REACH 以内。開けた宝箱は開いたまま残る。
const CHEST_REACH := 24.0

static func is_chest(id: String) -> bool:
	return ItemCatalog.exists(id) or Charms.is_charm(id) or id in ["skill_book", "elixir"]

## 閉じた仕掛け（岩・茨・かごなど）のマスの中にある拾いものか。となりに立つと手が届いてしまうので、開けるまで取れない（2026-12-29）。
func pickup_sealed(i: int) -> bool:
	return map.is_wall(area.pickups[i][0])

## 仕掛けのマス c の中にある、まだ取っていない拾いものの id（なければ ""）。
func _prize_at(c: Vector2i) -> String:
	for i in area.pickups.size():
		if area.pickups[i][0] == c and not run.is_picked(area.pickup_id(i)):
			return area.pickups[i][1]
	return ""

## そばにある、まだ開けていない宝箱の番号（なければ -1）。
func chest_here() -> int:
	for i in _pickup_nodes.keys():
		var p = area.pickups[i]
		if is_chest(p[1]) and not pickup_sealed(i) and map.get_height(p[0]) == player.mover.height \
				and player.mover.pos.distance_to(HeightMap.cell_center(p[0])) <= CHEST_REACH:
			return i
	return -1

## そばの宝箱を開ける。なければ false。
func try_open_chest() -> bool:
	if area_state.result != AreaState.Result.PLAYING or is_switching():
		return false
	if open_phantom_chest():
		return true
	var i := chest_here()
	if i < 0:
		return false
	var p = area.pickups[i]
	if not run.collect(area.pickup_id(i), p[1], p[2]):
		return false
	var node: StackSprite = _pickup_nodes[i]
	_pickup_nodes.erase(i)
	node.set_model(Props.chest_open())
	effect_at(Props.rain_ring(10.0), node.world_pos, node.base_height, 0.3)
	Sfx.play("chest")
	_on_picked(p[1], p[2])
	return true

## 近くの商人のお店を開く。そばにいなければ false。
func try_open_shop() -> bool:
	if area_state.result != AreaState.Result.PLAYING or is_switching():
		return false
	var c := player.mover.cell()
	for tk in _talkers:
		var tc: Vector2i = tk[0]
		if tk.size() > 2 and absi(c.x - tc.x) <= 1 and absi(c.y - tc.y) <= 1:
			menu.close()
			shop_menu.open(tk[2])
			return true
	return false

## たき火のそば（たき火のマスのまわり8マス）にいるか。
func near_campfire() -> bool:
	if _campfire_cell.x < 0:
		return false
	var c := player.mover.cell()
	return absi(c.x - _campfire_cell.x) <= 1 and absi(c.y - _campfire_cell.y) <= 1

## たき火のそばで F：一度休んだたき火へ移る画面を開く（2026-11-26 の4回目の直し）。
func try_use_campfire() -> bool:
	if area_state.result != AreaState.Result.PLAYING or is_switching() or not near_campfire():
		return false
	menu.close()
	travel_menu.open(area.id)
	return true

## 主人公の家の出入りとベッド。
func try_use_house() -> bool:
	if area == null or area_state.result != AreaState.Result.PLAYING or is_switching():
		return false
	var c := player.mover.cell()
	if HomeArea.near_entrance(area.id, c):
		menu.close()
		_start_switch({"area": HomeArea.home_id(area.id), "cell": HomeArea.ENTRY_CELL})
		return true
	if HomeArea.is_home(area.id):
		if HomeArea.near_bed(area.id, c):
			_guts_ready = true
			player.set_hp(player.max_hp)
			mana.value = mana.max_value
			Sfx.play("rest")
			notice("自分のベッドで ひと休みした", 2.0)
			autosave()
			return true
		if HomeArea.near_exit(area.id, c):
			var tid := HomeArea.town_of(area.id)
			_start_switch({"area": tid, "cell": HomeArea.step_cell(tid)})
			return true
	return false

## 店で売った：手に持つ物・いのち・つよさを合わせ直す。
func _on_sold(_id: String) -> void:
	Sfx.play("coin")
	_sync_ball_rank()
	if Hotbar.WEAPON_SLOT.has(hotbar.selected) and run.inventory.equipment.effective(Hotbar.WEAPON_SLOT[hotbar.selected]) == 0:
		hotbar.selected = Hotbar.Item.IRON_BALL
	apply_stats()
	if menu != null and menu.is_open():
		menu.refresh()

func _on_travel(id: String) -> void:
	if FieldAfter.chosen(self, id):
		return
	if not run.travel_to(id):
		return
	Sfx.play("teleport")
	_start_switch({"area": id, "cell": run.respawn_cell()})

func _near_merchant() -> bool:
	var c := player.mover.cell()
	for tk in _talkers:
		var tc: Vector2i = tk[0]
		if tk.size() > 2 and absi(c.x - tc.x) <= 2 and absi(c.y - tc.y) <= 2:
			return true
	return false

func _on_bought(id: String) -> void:
	Sfx.play("craft" if shop_menu.shop_id == "smith" else "buy")
	if ItemCatalog.exists(id):
		warm_hero_looks()
	apply_stats()

## M キーで全体マップを開く・閉じる（開いている間も世界は動く）。
func toggle_map() -> void:
	map_view.current_id = area.id
	_sync_map()
	map_view.visible = not map_view.visible
	map_view.queue_redraw()
	Sfx.play("ui_open" if map_view.visible else "ui_close")

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 2  # 画面全体の空気（Atmosphere、レイヤー1）より上
	add_child(layer)
	_ui_layer = layer
	_status = UiText.label()
	_status.position = Vector2(4, 2)
	_status.visible = false  # 文字の表示はテスト用に残し、画面には Hud（バーと箱）を出す
	layer.add_child(_status)
	hud = Hud.new()
	hud.field = self
	layer.add_child(hud)
	_message = UiText.label(true)
	_message.position = Vector2(0, 92)
	_message.size = Vector2(320, 40)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(_message)
	_boss_bar = Control.new()
	_boss_bar.position = Vector2(128, 2)
	_boss_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_boss_bar)
	var bg := ColorRect.new()
	bg.color = Color(0.1, 0.05, 0.05, 0.85)
	bg.size = Vector2(148, 4)
	bg.position = Vector2(0, 12)
	_boss_bar.add_child(bg)
	_boss_fill = ColorRect.new()
	_boss_fill.color = Color("e74c3c")
	_boss_fill.size = Vector2(148, 4)
	_boss_fill.position = Vector2(0, 12)
	_boss_bar.add_child(_boss_fill)
	var half := ColorRect.new()  # 半分の印（ここを切ると2段目）
	half.color = Color(1, 1, 1, 0.7)
	half.size = Vector2(1, 4)
	half.position = Vector2(74, 12)
	_boss_bar.add_child(half)
	var gbg := ColorRect.new()
	gbg.color = Color(0.08, 0.08, 0.1, 0.85)
	gbg.size = Vector2(148, 2)
	gbg.position = Vector2(0, 17)
	_boss_bar.add_child(gbg)
	_guard_fill = ColorRect.new()
	_guard_fill.color = Color("e8d27a")
	_guard_fill.size = Vector2(148, 2)
	_guard_fill.position = Vector2(0, 17)
	_boss_bar.add_child(_guard_fill)
	_boss_label = UiText.label()
	_boss_label.size = Vector2(148, 12)
	_boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_bar.add_child(_boss_label)
	_boss_bar.visible = false
	_popups = Control.new()
	_popups.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_popups)
	_flash = ColorRect.new()
	_flash.color = Color(1, 1, 1, 0)
	_flash.size = Vector2(320, 180)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_flash)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.size = Vector2(320, 180)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_fade)
	_update_ui()

func _update_ui() -> void:
	var b := active_boss()
	_message.text = ui_message()
	_boss_bar.visible = b != null and not FieldScenes.playing(self)
	if b != null:
		_boss_label.text = BossKind.bar_text(b.group, b.phase == 2, b.guard.broken(), Story.flags(run)["garde_known"])
		_guard_fill.size.x = 148.0 * (b.guard.stagger / BossGuard.STAGGER if b.guard.broken() else b.guard.ratio())
		_guard_fill.color = Color("ffd54a") if b.guard.broken() else Color("c8c0a0")
		var twin_hp := 0
		var twin_max := 0
		for o in bosses:
			if is_instance_valid(o) and o.group == b.group:
				twin_hp += o.walker.hp
				twin_max += o.walker.max_hp
		var denom := maxi(twin_max, int(_boss_group_max.get(b.group, 0)))
		_boss_fill.size.x = 148.0 * twin_hp / maxf(1.0, denom)

## 左上の2行。
func status_text() -> String:
	var inv := run.inventory
	var st := run.stats
	var text := "Lv%d いのち%d/%d マナ%d/%d 経験%d/%d お金%d" % [st.level, player.hp, player.max_hp,
		floori(mana.value), mana.max_value, st.exp_in_level(), st.exp_level_span(), inv.money]
	for k in buffs.active():
		text += " %s%d" % [{"atk": "力", "def": "守", "speed": "速"}[k], ceili(buffs.remaining(k))]
	return text + "\n" + hotbar_text()

## 手に持つ物の箱の中身（Hud が描く）：id（アイコン）、name（選んだとき箱の上に出す名前）、count（右下の数）、ok（使えるか）。
## 持っていない武器は id が空。
func hotbar_slot(item: Hotbar.Item) -> Dictionary:
	var eq := run.inventory.equipment
	match item:
		Hotbar.Item.TOOL:
			var tool := run.inventory.current_tool()
			if tool == "":
				return {"name": "道具（なし）"}
			var info := {"id": tool, "name": "%s ×%d　ホイール：替える" % [ItemCatalog.name_of(tool), run.inventory.count(tool)],
				"count": run.inventory.count(tool)}
			if ItemCatalog.TOOLS.get(tool, {}).has("heal") and heal_cooldown > 0.0:
				info["ok"] = false
				info["cd"] = heal_cooldown
				info["cd_max"] = heal_cooldown_max()
			return info
		Hotbar.Item.IRON_BALL:
			var bid := ball.rules_ball.item
			var held := ball.rules_ball.state == IronBall.State.HELD
			return {"id": bid, "name": eq.label(bid) + ("" if held else "（拾いに行く）"), "ok": held}
	var slot: Equipment.Slot = Hotbar.WEAPON_SLOT[item]
	if eq.effective(slot) == 0:
		return {}
	var id := eq.current(slot)
	var out := {"id": id, "name": eq.label(id)}
	if item == Hotbar.Item.BOW:
		out["count"] = _usable_arrows()
		out["ok"] = _usable_arrows() > 0
		out["name"] += "　矢%d" % _usable_arrows()
	elif item == Hotbar.Item.STAFF and current_spell() >= 0:
		var spell := current_spell()
		var cost := Magic.cost_of(spell, spell_cost_mult())
		out["name"] += "：%s（マナ%d）" % [Magic.NAMES[spell], cost]
		if usable_spells().size() > 1:
			out["name"] += "（ホイール）"
	return out

## 手に持つアイテムの並び。持っている武器だけ出し、選んでいるものを [ ] で囲む。
func hotbar_text() -> String:
	var eq := run.inventory.equipment
	var parts: Array[String] = []
	for i in Hotbar.SLOTS.size():
		var item: Hotbar.Item = Hotbar.SLOTS[i]
		var name := ""
		if item == Hotbar.Item.TOOL:
			var tool := run.inventory.current_tool()
			if tool == "":
				continue
			name = "%s×%d" % [ItemCatalog.name_of(tool), run.inventory.count(tool)]
		elif item == Hotbar.Item.IRON_BALL:
			name = InventoryMenu.weapon_label(Equipment.Slot.BALL, ball.rules_ball.item)
		else:
			var slot: Equipment.Slot = Hotbar.WEAPON_SLOT[item]
			if eq.effective(slot) == 0:
				continue
			name = InventoryMenu.weapon_label(slot, eq.current(slot))
			if item == Hotbar.Item.BOW:
				name += "(矢%d)" % _usable_arrows()
			elif item == Hotbar.Item.STAFF and item == hotbar.selected and current_spell() >= 0:
				var spell := current_spell()
				name += ":" + Magic.NAMES[spell]
				if magic.remaining(spell) > 0.0:
					name += "(%d)" % ceili(magic.remaining(spell))
		var t := "%d %s" % [i + 1, name]
		parts.append("[%s]" % t if item == hotbar.selected else " %s " % t)
	return "".join(parts)

## 開かない門の知らせ。封印の門はボスの数、ボスの間の門は地方の印の数。
func door_hint(door_id: String) -> String:
	if RunState.BOSS_DOORS.has(door_id):
		var seal: String = RunState.BOSS_DOORS[door_id]
		return "%sが%d個そろうと開く（あと%d個）\n寄り道のエリアで探そう" % [ItemCatalog.label(seal), RunState.SEALS_PER_DOOR, run.seals_left(door_id)]
	if door_id == Story.MIST_DOOR:
		return "霧が濃くて進めない\n地方のぬしをあと%d体倒すと霧が薄くなる" % run.mist_bosses_left()
	if door_id == Story.KEEP_DOOR:
		return "黒い 霧が、村の 裏口を ふさいでいる\n……近くに、なにか 落ちて いないだろうか"
	if run.seal_broken():  # 封印は解けたが、まだ塔に挑むと決めていない（2026-12-26 夜。StoryMina）
		if not LightMemory.awake(run.flags):
			return "封印は 解けている。\n……なのに、足が 前へ 出ない。\n（町の ミナと 話そう）"
		var unseen := LightMemory.CLUES.size() - LightMemory.seen_count(run.flags)
		if unseen > 0:
			return "封印は 解けている。\nまだ 見ていない うらが、あと%dつ ある。\n（%s：灯りに 聞く）" % [unseen, _k("light")]
		return "封印は 解けている。\nミナが、そばで 待っている。"
	var left := run.seal_bosses_left()
	var dark := run.is_boss_defeated(Story.DARK_KING)
	if left > 0 and not dark:
		return "神秘の塔の封印の門\n地方のぬしをあと%d体と、闇の王を倒すと開く" % left
	if left > 0:
		return "神秘の塔の封印の門\n地方のぬしをあと%d体倒すと開く" % left
	return "神秘の塔の封印の門\n霧の谷の闇の王を倒すと開く"

## 画面の真ん中に出す言葉。なければ空。
func ui_message() -> String:
	if map_view != null and map_view.visible:
		return ""
	if (dialogue != null and dialogue.is_open()) or FieldScenes.playing(self):
		return ""
	if (shop_menu != null and shop_menu.is_open()) or (travel_menu != null and travel_menu.is_open()):
		return ""
	if area_state.result == AreaState.Result.DYING and trial != null:
		return FieldTrial.death_text(self)
	if area_state.result == AreaState.Result.DYING:
		return "やられた…\n" + ("お金を %dG 失った\n" % _lost_money if _lost_money > 0 else "") + "たき火からやり直す"
	var gate := _gate_here()
	if gate != null:
		var door := gate.door_id
		if not run.can_open_door(door):
			return door_hint(door)
		return _k("interact") + "：門を開ける"
	if _notice_time > 0.0:
		return _notice_text
	if chest_here() >= 0 or phantom_chest_here():
		return _k("interact") + "：宝箱を開ける"
	var lev := lever_here()
	if lev != null:
		if lev.kind == Gimmick.Kind.SEESAW:
			return _k("interact") + "：天秤を動かす"
		if lev.kind == Gimmick.Kind.DRAIN:
			return _k("interact") + "：水門を開く"
		return _k("interact") + "：レバーを引く"
	if boulder_here() != null:
		return _k("interact") + "：岩を押す"
	if on_eye_rune() and not phantom.solid or FieldShrine.on_rune(self):
		return Story.PHANTOM_HINT.replace("Q/E", "%s/%s" % [_k("cam_left"), _k("cam_right")])
	var wind := FieldShrine.wind_message(self)
	if wind != "":
		return wind
	if _title_time > 0.0:
		return area.title if area.region == "はじまりの地" or HomeArea.is_home(area.id) else "%s\n%s" % [area.region, area.title]
	var talk := _talk_here()
	if talk != "" and not shop_menu.is_open():
		return talk
	var recall := _k("light") + "：おもかげ灯し（昔の 日を 見る）" if FieldLight.recall_here(self) else ""
	var who := person_here()
	if not who.is_empty() and (dialogue == null or not dialogue.is_open()):
		var pp: Dictionary = who["person"]
		if not FieldLight.thing_here(self).is_empty():
			return _k("light") + "：こころ灯り（ちいさな 灯り）"
		if pp["name"] == "":
			return _k("interact") + "：しらべる"
		return ("%s：読む（%s）" if Story.is_object(pp["look"]) else "%s：話す（%s）") % [_k("interact"), pp["name"]] + ("\n" + recall if recall != "" else "")
	var at_shrine := FieldShrine.message(self) + FieldTrial.message(self)
	if at_shrine != "":
		return at_shrine
	if area != null:
		var hc := player.mover.cell()
		if HomeArea.near_entrance(area.id, hc):
			return _k("interact") + "：家に入る（主人公の家）"
		if HomeArea.is_home(area.id):
			if HomeArea.near_bed(area.id, hc):
				return _k("interact") + "：ベッドで休む"
			if HomeArea.near_exit(area.id, hc):
				return _k("interact") + "：外に出る"
	if travel_menu != null and near_campfire() and not travel_menu.is_open() and travel_menu.rows().size() > 1:
		return _k("interact") + "：たき火から移動する" + ("\n" + recall if recall != "" else "")
	if _start_hint_time > 0.0:
		return "地面の矢印の先へ歩くと、となりのエリアへ行ける"
	return recall

## 確認用：エリアの敵を消し、すべての種類の敵をプレイヤーのまわりに並べて止める（`--zoo`）。
func _show_zoo() -> void:
	for e in enemies:
		e.queue_free()
	enemies.clear()
	var c0 := HeightMap.world_to_cell(player.mover.pos)
	for k in EnemyKind.Kind.size():
		var cell := c0 + Vector2i(-4 + (k % 5) * 2, -3 + (k / 5) * 2 + (1 if k >= 5 else 0))
		var e := Enemy.new()
		e.setup(map, cell, Vector2.DOWN, player, camera, k)
		_area_root.add_child(e)
		enemies.append(e)
		e._process(0.0)
		e.set_process(false)
		e.refresh()

## 確認用（`--zoo --fx`）：手ごたえの演出を、途中の1コマで止めて並べる（カメラが動いても毎フレーム置き直す）。
func _show_fx() -> void:
	if enemies.size() < 6:
		return
	_title_time = 0.0
	var hit: Enemy = enemies[1]
	var spark := HitSpark.new()
	spark.setup(camera, hit.walker.pos + Vector2(0, 4), hit.walker.height * StackSprite.LEVEL_PX + 10.0, 1.2)
	spark.set_process(false)
	_popups.add_child(spark)
	_popup(hit.walker.pos, hit.walker.height, 12, Color.WHITE)
	var wind: Enemy = enemies[3]
	var hurt: Enemy = enemies[0]  # スライム（赤い敵でも白く光る）
	var gone: Enemy = enemies[5]
	var fx := DefeatFx.new()
	fx.setup_from(gone, gone.walker.pos - player.mover.pos, gone.face_turn(), true)
	fx._t = DefeatFx.FLASH * 0.6
	_area_root.add_child(fx)
	fx._process(0.0)
	fx.set_process(false)
	gone.force_hidden = true
	_popup_text(gone.walker.pos, gone.walker.height + 4, "高所の一撃！", Color("ffd54a"))
	var lv := LevelUpFx.new()
	lv.setup(camera, player)
	lv.set_process(false)
	_popups.add_child(lv)
	hud.deny(1)
	get_tree().process_frame.connect(func():
		_title_time = 0.0
		if is_instance_valid(spark):
			spark._t = HitSpark.LIFE * 0.25
			spark.position = camera.world_to_screen(spark.world_pos, spark.height_px).round()
			spark.queue_redraw()
		if is_instance_valid(wind):
			wind._hit_flash = 0.3
			wind._tint()
		if is_instance_valid(hurt):
			hurt._hurt_flash = 0.2
			hurt._tint()
		if is_instance_valid(fx):
			fx.refresh()
		if is_instance_valid(lv):
			lv._t = LevelUpFx.LIFE * 0.35
			lv._place()
			lv.queue_redraw()
		hud._deny_t = Hud.DENY_SECONDS * 0.8)

## `-- --screenshot=path.png` で数フレーム後に画面を保存して終了する（確認用）。
## `--area=hills` でエリア、`--player=x,y` で位置、`--angle=0.8` でカメラ角度。`--fps` で平均FPSを出す。
## `--offset=dx,dy` でプレイヤーをマスの中心からずらす。`--ball=dx,dy` で鉄球をプレイヤーからずらして地面に置く。
## `--gear` で試しの武器と防具を持ち、`--hold=2` で手に持つ物を選ぶ。`--inventory` でインベントリを開いた画面（`--inventory=stats` でステータスのページ、`--inventory=staff` で試しの杖を持って杖の欄）。`--exp=30` で経験値を足す。
func _maybe_screenshot() -> void:
	var path := ""
	var measure_fps := false
	var place = null
	var offset := Vector2.ZERO
	var ball_offset = null
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--screenshot="):
			path = a.trim_prefix("--screenshot=")
		elif a.begins_with("--angle="):
			camera.angle = float(a.trim_prefix("--angle="))
		elif a.begins_with("--area="):
			var target_area := a.trim_prefix("--area=")
			if world.area(target_area) != null or HomeArea.is_home(target_area):
				enter_area(target_area, Continent.START_CELL if world.area(target_area) != null else HomeArea.ENTRY_CELL)
		elif a.begins_with("--player="):
			var p := a.trim_prefix("--player=").split(",")
			place = Vector2i(int(p[0]), int(p[1]))
		elif a.begins_with("--offset="):
			var o := a.trim_prefix("--offset=").split(",")
			offset = Vector2(float(o[0]), float(o[1]))
		elif a.begins_with("--ball="):
			var o := a.trim_prefix("--ball=").split(",")
			ball_offset = Vector2(float(o[0]), float(o[1]))
		elif a == "--fps":
			measure_fps = true
		elif a.begins_with("--inventory"):
			if a == "--inventory=stats":
				menu.page = InventoryMenu.Page.STATS
			elif a == "--inventory=settings":
				menu.page = InventoryMenu.Page.SETTINGS
			elif a.begins_with("--inventory=journal"):
				# 記録のページ（--inventory=journal・journal_beasts・journal_charms）。試しに少し集めた形にする
				menu.page = InventoryMenu.Page.JOURNAL
				for n in [1, 2, 4, 7]:
					run.flags[Story.fragment_flag(n)] = true
				for k in [EnemyKind.Kind.WEAK, EnemyKind.Kind.MELEE, EnemyKind.Kind.SHOOTER, EnemyKind.Kind.SHIELD, EnemyKind.Kind.BEETLE]:
					run.kills[k] = 3 + int(k)
				run.inventory.add(Charms.CAPE, 1)
				run.inventory.add(Charms.HAWK, 1)
				menu.journal.select_fragment(4)
				if a == "--inventory=journal_beasts":
					menu.journal.show_tab(JournalPanel.Tab.BESTIARY)
				elif a == "--inventory=journal_charms":
					menu.journal.show_tab(JournalPanel.Tab.CHARMS)
				elif a == "--inventory=journal_requests":  # 頼みごと（2026-12-24）
					Requests.accept(run, "hana_yarn")
					Requests.accept(run, "granny_herb")
					run.inventory.add("herb", 5)
					run.flags["req:mayor_slime"] = "done"
					menu.journal.show_tab(JournalPanel.Tab.REQUESTS)
				elif a == "--inventory=journal_feats":
					run.add_feat("ledge_kill")
					run.marks["岩転がしの巨人"] = 3100.0
					achievements.check(run)
					menu.journal.show_tab(JournalPanel.Tab.FEATS)
				elif a == "--inventory=journal_regions":  # 踏破と★の挑戦（2026-12-24）
					menu.journal.show_tab(JournalPanel.Tab.REGIONS)
				elif a == "--inventory=journal_stars":
					menu.journal.show_tab(JournalPanel.Tab.STARS)
			elif a == "--inventory=controls" or a == "--inventory=pad":
				menu.page = InventoryMenu.Page.SETTINGS
				get_tree().create_timer(0.1).timeout.connect(menu.show_controls.bind(true))
				if a == "--inventory=pad":  # ゲームパッドのボタンの一覧（2026-11-29）
					get_tree().create_timer(0.15).timeout.connect(menu.settings_panel.show_pad.bind(true))
			elif a == "--inventory=items":
				menu.page = InventoryMenu.Page.ITEMS
				for id in ["hide", "bone", "herb", "potion", "bomb", "iron_ore", "star_shard", "giant_core", "seal_mt", "arrow", "ether", "feather"]:
					run.inventory.add(id, 3)
				run.inventory.money = 120
				for id in ["sword_1", "sword_light", "bow_long", "staff_fire_3", "armor_leather", "sword_flame"]:
					run.inventory.equipment.gain(id)
			elif a == "--inventory=staff":
				run.stats.add_exp(PlayerStats.exp_to_reach(8))
				for id in ["staff_none_1", "staff_fire_3", "staff_storm"]:
					run.inventory.equipment.gain(id)
				menu.selected_slot = Equipment.Slot.STAFF
			get_tree().create_timer(0.05).timeout.connect(open_inventory)
		elif a == "--gear":
			run.stats.add_exp(PlayerStats.exp_to_reach(8))  # ランク3の杖を使えるように
			for i in 3:
				run.stats.allocate(PlayerStats.Stat.MAGIC)
			for id in ["sword_1", "bow_1", "staff_fire_3", "armor_1"]:
				run.inventory.equipment.gain(id)
			run.inventory.add_arrows(Arrow.Kind.NORMAL, 20)
			run.inventory.add("potion", 3)
			apply_stats()
		elif a == "--cleared":  # クリアのあと（たき火の画面に 次の周と再戦が出る。2026-12-24）
			for g in BossKind.DATA:
				run.on_boss_killed(g, 0)
		elif a == "--travel":  # たき火から移動する画面
			get_tree().create_timer(0.05).timeout.connect(travel_menu.open.bind(area.id))
		elif a == "--cycle":  # 次の周の確かめ
			get_tree().create_timer(0.05).timeout.connect(_on_travel.bind(FieldAfter.CYCLE))
		elif a == "--toast":  # 実績の知らせ
			hud.toast("実績　足元に ご用心", "崖から落として 敵を倒す")
			hud._toast_t = 3.0
		elif a == "--offer":  # 頼みごとの選ぶ画面
			get_tree().create_timer(0.05).timeout.connect(FieldRequests.after.bind(self, "req_offer:hana_yarn"))
		elif a.begins_with("--accept="):  # 頼みごとを引き受けて、エリアを作り直す（落とし物を見る）
			Requests.accept(run, a.trim_prefix("--accept="))
			enter_area(area.id, player.mover.cell())
			if not _lost_items.is_empty():
				player.mover.place(_lost_items[0][0] + Vector2i(0, -1))
		elif a.begins_with("--bag="):  # 持ち物を足す（例 hide:3,sword_light。2026-12-24）
			for it in a.trim_prefix("--bag=").split(","):
				run.inventory.add(it.get_slice(":", 0), maxi(1, int(it.get_slice(":", 1))) if ":" in it else 1)
		elif a.begins_with("--goal="):  # 作りたい装備の目標（2026-12-24）
			run.set_goal(a.trim_prefix("--goal="))
		elif a.begins_with("--drop="):  # 主人公の2マス東に落とし物を置く（2026-12-24）
			spawn_drop(player.mover.cell() + Vector2i(2, 0), a.trim_prefix("--drop="), 1)
		elif a.begins_with("--shopscroll="):  # 店の一覧を下へ送る（2026-12-24）
			var px := int(a.trim_prefix("--shopscroll="))
			get_tree().create_timer(0.2).timeout.connect(func(): shop_menu._scroll.scroll_vertical = px)
		elif a == "--sell":  # 店の売る画面（--shop のあとに書く。2026-12-24）
			get_tree().create_timer(0.1).timeout.connect(shop_menu.show_selling.bind(true))
		elif a == "--forge":  # 鍛冶屋の「鍛える」（--shop=smith のあとに書く。2026-12-24）
			run.inventory.add(Trial.STONE, 12)
			get_tree().create_timer(0.1).timeout.connect(shop_menu.show_forging)
		elif a.begins_with("--trial="):  # 試練の階段のその階（2026-12-24）
			get_tree().create_timer(0.1).timeout.connect(FieldTrial.show_floor.bind(self, int(a.trim_prefix("--trial="))))
		elif a.begins_with("--shop="):
			var shop := a.trim_prefix("--shop=")
			run.inventory.money = 500
			for id in ["wood", "scrap", "hide", "herb", "iron_ore"]:
				run.inventory.add(id, 5)
			get_tree().create_timer(0.05).timeout.connect(shop_menu.open.bind(shop))
		elif a.begins_with("--tip="):
			var n := int(a.trim_prefix("--tip="))
			get_tree().create_timer(0.2).timeout.connect(func():
				if menu.is_open() and n < menu._items_box.get_child_count():
					menu._items_box.get_child(n).mouse_entered.emit()
					menu.tip._process(ItemTip.HOVER_DELAY + 0.01))  # 待たずに出す
		elif a == "--boss":
			for b in bosses:
				b.wake()
		elif a == "--zoo":
			get_tree().create_timer(0.02).timeout.connect(_show_zoo)
		elif a.begins_with("--strikes="):  # ボスの攻撃の絵（beam・dark・fire・flame・rock・ring[,秒]）を主人公のまわりに出す（2026-11-27）
			var parts := a.trim_prefix("--strikes=").split(",")
			var models := {"beam": Props.light_beam(), "dark": Props.dark_pillar(), "fire": Props.pillar(), "flame": Props.flame(0),
				"rock": Props.crack_rock(), "ring": Props.rain_ring(10.0), "guard": Props.light_beam(Color(0.55, 0.85, 1.0))}
			var m: VoxelModel = models.get(parts[0], Props.pillar())
			for i in 6:
				boss_strike(player.mover.pos + Vector2.from_angle(i * TAU / 6.0) * 30.0, 0.3 + i * 0.2, 10.0, 0, m)
			for i in int(float(parts[1] if parts.size() > 1 else "0.6") / 0.05):
				_step_strikes(0.05)
				_step_effects(0.05)
			_fx_frozen = true
		elif a == "--fx":
			# 確認用（2026-11-29）：--zoo の敵で、当たりの火花・構えの赤・倒した敵が飛ぶ・ほめ言葉・レベルの光・持っていない武器のゆれを、途中で止めて見せる
			get_tree().create_timer(0.05).timeout.connect(_show_fx)
		elif a.begins_with("--hold="):
			hotbar.select_slot(int(a.trim_prefix("--hold=")), run.inventory.equipment)
		elif a == "--map":
			for id in world.ids():
				run.visit(id)
			toggle_map()
		elif a.begins_with("--exp="):
			run.stats.add_exp(int(a.trim_prefix("--exp=")))
			apply_stats()
		elif a == "--notitle":
			_title_time = 0.0
		elif a == "--prologue":
			show_prologue()
		elif a.begins_with("--scene="):  # イベントシーン（2026-12-22）。--auto で言葉を自動で進め、終わったら閉じる
			_debug_scene(a.trim_prefix("--scene="))
		elif a == "--auto":
			cutscene.auto = true
		elif a.begins_with("--steps="):  # 場面を その秒だけ 進めてから写す
			cutscene.auto = true
			for i in int(float(a.trim_prefix("--steps=")) / 0.05):
				cutscene.step(0.05)
		elif a == "--ending":
			_open_dialogue("", Story.ending(Story.flags(run)), true)
		elif a.begins_with("--ending="):  # bad・prelude・choice・break・sleep（2026-11-27）
			if a == "--ending=choice":
				_open_dialogue("", ["…"], true)
				dialogue.open_choice(Story.CHOICE_PROMPT, Story.CHOICES)
			else:
				var e := a.trim_prefix("--ending=")
				_debug_scene({"bad": "bad_end", "prelude": "true_prelude"}.get(e, "end_" + e))
		elif a.begins_with("--walk="):  # 町の人を その秒だけ 歩かせてから写す（2026-11-27）
			for i in int(float(a.trim_prefix("--walk=")) / 0.05):
				_step_people(0.05)
		elif a.begins_with("--near="):  # 人の id の左上のマスに立つ（--offset と使って描く順を見る。2026-11-30）
			var who := a.trim_prefix("--near=")
			for pp in _people:
				if pp["person"]["id"] == who:
					place = pp["cell"] + Vector2i(-1, -1)
		elif a.begins_with("--talk="):
			var who := a.trim_prefix("--talk=")
			for pp in _people:
				if pp["person"]["id"] == who:
					for d in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]:
						var c: Vector2i = pp["cell"] + d
						if _walkable(c):
							place = c
							break
			if place != null:
				player.mover.place(place)
				try_talk()
		elif a.begins_with("--title"):
			show_title()  # タイトル画面（--title=load・new・settings でその欄。2026-11-26 独自の開発1）
			match a.trim_prefix("--title="):
				"load":
					title_menu.show_mode(TitleMenu.Mode.LOAD)
					title_menu.show_slots(TitleMenu.Mode.LOAD)
				"new":
					title_menu.show_slots(TitleMenu.Mode.NEW)
				"settings":
					title_menu.show_mode(TitleMenu.Mode.SETTINGS)
		elif a.begins_with("--phantom") and phantom != null:
			# 幻の橋：瞳の印の後ろに立ち、印の向きから見る（--phantom=off でほかの向き、=chest で宝箱のそば）
			place = phantom.start - phantom.dir
			camera.angle = phantom.view_angle() + (PI * 0.5 if a == "--phantom=off" else (0.35 if a == "--phantom=near" else 0.0))
			if a == "--phantom=chest":
				place = _phantom_chest_cell
			_step_phantom(0.0)
		elif a.begins_with("--pause"):
			pause_menu.visible = true  # 画面の確認では木を止めない（止めると撮れない）
			pause_menu._info.text = "遊んだ時間 1:23"
			if a == "--pause=settings":
				pause_menu.show_settings(true)
	if place != null:
		player.mover.place(place)
		player.mover.pos += offset
		camera.focus_height = player.mover.height * StackSprite.LEVEL_PX
	if "--light" in OS.get_cmdline_user_args():  # こころ灯り：光の粒が行き先を教え、まわりの人の胸に小さな灯りが見える所（2026-12-26）
		run.flags[LightMemory.FLAG] = true
		for b in RunState.REGION_BOSSES:
			run.on_boss_killed(b, 0)
		FieldLight.use(self)
		for i in 9:
			FieldLight.step(self, 0.1)
	if ball_offset != null:
		var b := ball.rules_ball
		b.pos = player.mover.pos + ball_offset
		b.height = map.get_height(b.cell())
		b.state = IronBall.State.ON_GROUND
	if path == "":
		return
	var start := Time.get_ticks_msec()
	var frames := 120 if measure_fps else 10
	for i in frames:
		await get_tree().process_frame
	if measure_fps:
		print("FPS: %.1f" % (frames * 1000.0 / (Time.get_ticks_msec() - start)))
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	get_tree().quit()

## 今鳴らす曲（2026-11-27）：タイトル・ボスと戦っている間・地方の見た目で決まる。
func music_track() -> String:
	var fighting := ""
	for b in bosses:
		if is_instance_valid(b) and b.active and b.walker.alive:
			fighting = b.group
	if FieldScenes.playing(self) and cutscene.music != "":
		return cutscene.music
	return Bgm.track_for(area.theme if area != null else "town", fighting, in_title)

# ---------------------------------------------------------------- ストーリー（2026-11-26 の4回目の直し）

## はじまりの言葉（黒い画面）。テストと画面の確認では出さない。
func show_prologue() -> void:
	FieldScenes.start_prologue(self)

## 確認用：場面を1つ見せる（--scene=frag:1 など。StoryScenes.all_ids）。
func _debug_scene(id: String) -> void:
	var ctx := {"got": 12, "gift": true, "known": not "--dark" in OS.get_cmdline_user_args()}  # --dark：王の正体を知る前（かけら7〜12は まっくら）
	if id.contains("@"):  # mt_after@2：2番目の舞台から
		ctx["from"] = int(id.get_slice("@", 1))
		id = id.get_slice("@", 0)
	var region := id.get_slice("_", 0)
	if id.ends_with("_truth") or id.ends_with("_memory") or id in ["lv_show", "lv_hide"]:  # 地方の話の続き（2026-12-26）：ぬしを倒したことにする
		run.on_boss_killed(StoryRegions.BOSS[region], 0)
		run.flags[LightMemory.FLAG] = true
		run.flags[LightMemory.memory_flag(region)] = not id.ends_with("_memory")
	if StoryRegions.has(id) and not StoryRegions.people(id).is_empty():
		var who := FieldScenes.person(self, StoryRegions.people(id)[0])
		ctx["pages"] = Story.lines(who["person"], Story.flags(run))
		player.mover.place(FieldScenes.beside(self, who["cell"] + Vector2i(0, 1)))
	if id.ends_with("_after"):
		ctx["pages"] = Story.boss_beat(StoryRegions.BOSS[region])
		ctx["voice"] = StoryRegions.IDS.find(region) + 1
		player.mover.place(bosses[0].walker.cell() + Vector2i(0, 4))
	if id.begins_with("sena_") or id.begins_with("mina_"):  # 待っているセナ・ミナが出る進み具合にして、エリアを作り直す
		if id == "sena_fort":
			run.visit("mv_2")
		elif not id.contains("_ask"):
			for b in RunState.REGION_BOSSES + ([Story.DARK_KING] if id in ["sena_tower", "mina_gate", "mina_vow"] else []):
				run.on_boss_killed(b, 0)
		if id in ["sena_tower", "mina_gate", "mina_vow"]:
			for r in LightMemory.CLUES:
				run.flags[LightMemory.memory_flag(r)] = true
			run.flags[LightMemory.FLAG] = true
			run.flags[LightMemory.RESOLVE] = id == "sena_tower"
		enter_area(area.id, player.mover.cell())
	var who_id: String = StoryMina.people(id)[0] if StoryMina.has(id) else ("sena" if id == "wake" else id)
	for p in _people:
		if p["person"]["id"] == who_id:
			ctx["pages"] = Story.lines(p["person"], Story.flags(run))
			if id != "wake":
				player.mover.place(FieldScenes.beside(self, p["cell"] + Vector2i(0, 1)))
	if id == "boss_beat":
		ctx["pages"] = Story.boss_beat(Story.STORY_BOSSES[0])
	if id == "king_intro":  # 二軒の家の間から、広場を見た所
		player.mover.place(VillagePlaces.field_cell(Vector2i(14, 3)))
	elif id == "bright_intro":  # 入口から入ってきた所
		player.mover.place(FieldScenes.ahead(self, area.exits[0].cells(map.size)[1], bosses[0].walker.cell(), 3))
	if id in ["king_fall", "garde", "boss_beat"] or id.ends_with("_after"):
		_last_boss_cell = player.mover.cell() + Vector2i(0, -4 if id.ends_with("_after") else -3)
		for b in bosses:
			b.queue_free()
		bosses.clear()
	if id == "bad_end":
		ctx.merge({"got": 7, "near": FieldScenes.near_fragment(self), "lava": "hide"}, true)
	elif id == "true_prelude":
		ctx["lava"] = "show"
	if id == "garde_late":  # 村の跡の かぶとの前（2026-12-26）
		run.on_boss_killed(Story.DARK_KING, 0)
		enter_area(area.id, area.bosses[0][0] + Vector2i(0, 4))
	camera.follow(player.mover.pos, player.mover.height * StackSprite.LEVEL_PX, 1.0)
	FieldScenes.play(self, id, ctx, func(): if cutscene.auto and _screenshot_mode(): get_tree().quit())

func _screenshot_mode() -> bool:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--screenshot") or a == "--noprologue":
			return true
	return false

func _open_dialogue(name_: String, pages: Array, full := false) -> void:
	FieldStory.open_dialogue(self, name_, pages, full)

func _on_dialogue_done() -> void:
	FieldStory.on_dialogue_done(self)

## 最後の選択（2026-11-27）：目を壊す・瞳で眠らせる。選んだ終わりの言葉を出す。
func _on_dialogue_chose(i: int) -> void:
	FieldStory.on_dialogue_chose(self, i)

## 悪い終わりのあと：ブライトは倒れていないことにして、最後に休んだたき火から やり直す。
func _after_bad_end() -> void:
	FieldStory.after_bad_end(self)

## 話している間は、敵とボスを止める（地形はカメラに合わせて描きつづける）。
func _freeze_actors(on: bool) -> void:
	FieldStory.freeze_actors(self, on)

func _step_story_queue(delta: float) -> void:
	FieldStory.step_story_queue(self, delta)

## そばにいる人・看板・墓（となり8マス）。なければ空。
func person_here() -> Dictionary:
	return FieldStory.person_here(self)

## そばの人と話す・看板を読む（F）。いなければ false。
func try_talk() -> bool:
	return FieldStory.try_talk(self)

## 人・看板・墓の模型。
static func person_model(look: String) -> VoxelModel:
	return FieldStory.person_model(look)

## エリアの人・看板・墓を置く（Story.PEOPLE と、仕掛けのヒントの看板）。
func _place_story(info: Dictionary) -> void:
	FieldStory.place_story(self, info)

## そばにいると描く順を本当の足元でそろえる動くもの（OverlapSorter が使う。2026-11-30）。
func overlap_sprites() -> Array:
	if cutscene != null and cutscene.on_set():
		return cutscene.sprites()
	var out: Array = [player, ball]
	if FieldScenes.playing(self):
		out.append_array(cutscene.sprites())
	out.append_array(enemies)
	for b in bosses:
		if is_instance_valid(b):
			out.append(b)
			for d in b.decoys:
				if is_instance_valid(d):
					out.append(d)
	for br in boulders:
		if br.size() > 1 and is_instance_valid(br[1]):
			out.append(br[1])
	for pp in _people:
		out.append(pp["node"])
	return out

## 動くものの影を描く地面の地図（OverlapSorter が GroundShadows に渡す）。場面の舞台があれば、その地図も。
func shaded_maps() -> Array:
	var out: Array = [map]
	if cutscene != null and cutscene.on_set():
		out.append(cutscene.stage_map())
	return out

## 仕掛けのヒントの看板を置いたエリアを覚える flags のキー。
static func hint_flag(kind: int) -> String:
	return FieldStory.hint_flag(kind)

## 歩きまわる人か（2026-11-27）。看板・墓と、村長のまぼろし（たき火のそばで待っている）は動かない。
static func walks(look: String) -> bool:
	return FieldStory.walks(look)

## 人が歩いてよいマス：家から WANDER_RADIUS マスの中で、まわり8マスも同じ高さの平らな所（人がいても道は切れない）。
const WANDER_RADIUS := 4

func _wander_cells(home: Vector2i, reach: Dictionary, avoid: Dictionary) -> Dictionary:
	return FieldStory.wander_cells(self, home, reach, avoid)

## 人を歩かせる（話している間は止まっている。2026-11-27）。歩いている間は、出たマスと向かうマスをふさぐ。
func _step_people(delta: float) -> void:
	FieldStory.step_people(self, delta)

## 人が c へ歩きだしてよいか：だれもいない（主人公・敵・鉄球・ほかの人のそば）で、ふさがっていない。
func _person_can_step(c: Vector2i, w: Wanderer) -> bool:
	return FieldStory.person_can_step(self, c, w)

func _story_anchor(p: Dictionary, info: Dictionary) -> Vector2i:
	return FieldStory.story_anchor(self, p, info)

## 人を置かないマス：拾いもの・出口のそば・敵の出る所・ボスのまわり・たき火・仕掛け。
func _story_avoid(info: Dictionary) -> Dictionary:
	return FieldStory.story_avoid(self, info)

## anchor に一番近い、置けるマス（anchor からは2マス以上はなす）。なければ (-1, -1)。
func _story_cell(anchor: Vector2i, reach: Dictionary, used: Dictionary, avoid: Dictionary) -> Vector2i:
	return FieldStory.story_cell(self, anchor, reach, used, avoid)

## 出口とたき火から歩いて行けるマス（登りは1段、飛び降りは3段まで）。
func _reachable_cells(info: Dictionary) -> Dictionary:
	return FieldStory.reachable_cells(self, info)

func _walkable(c: Vector2i) -> bool:
	return map.in_bounds(c) and not map.is_wall(c) and not map.is_water(c) and not map.is_pit(c) and not map.is_void(c)


# ---------------------------------------------------------------- セーブ・タイトル・止める画面（2026-11-26 独自の開発1）

## 本当に遊んでいるか（テストと画面の確認ではない）。設定の読み込みとタイトル画面はこのときだけ。
func _real_run() -> bool:
	return is_inside_tree() and get_tree().current_scene == self and not _screenshot_mode()

## 一覧に出す場所の名前。
func place_name() -> String:
	if area == null:
		return ""
	return area.title if area.region == "はじまりの地" or HomeArea.is_home(area.id) else "%s　%s" % [area.region, area.title]

## セーブの枠を選んで遊んでいれば、今の冒険を書く。
func autosave() -> bool:
	if save_slot <= 0 or in_title or run == null:
		return false
	return SaveGame.write(save_slot, run, place_name())

func _on_settings_changed() -> void:
	camera.shake_enabled = settings.shake
	if _real_run():
		settings.save_file()

## 設定「カメラを回す間ゆっくり」：回している間だけ時間をゆっくりにする。
func _update_time_scale() -> void:
	var slow := settings.slow_turn and camera != null and camera.turning and not in_title \
			and not get_tree().paused and area_state.result == AreaState.Result.PLAYING
	Engine.time_scale = minf(GameSettings.SLOW_TURN_SCALE if slow else 1.0, hitstop.time_scale() if not in_title else 1.0)

## タイトル画面を出す。うしろは はじまりの町で、カメラがゆっくり回る。
func show_title() -> void:
	in_title = true
	save_slot = 0
	get_tree().paused = false
	Engine.time_scale = 1.0
	_story_queue.clear()
	_after_dialogue = ""
	_cancel_hook()
	if dialogue != null and dialogue.is_open():
		dialogue.close()
	for m in [menu, shop_menu, travel_menu]:
		if m != null and m.is_open():
			m.close()
	map_view.visible = false
	if area == null or area.id != Continent.START_AREA:
		enter_area(Continent.START_AREA, Continent.START_CELL)
	player.visible = false
	player.controllable = false
	ball.visible = false
	hud.visible = false
	_message.visible = false
	title_menu.open()

## タイトルから遊びに入る（新しく始める・つづきから）。
func _leave_title() -> void:
	in_title = false
	title_menu.close()
	player.visible = true
	ball.visible = true
	hud.visible = true
	_message.visible = true
	camera.angle = 0.0
	_fade.color.a = 1.0
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 0.0, 0.6)

## 冒険の状態の外（field が持つもの）を、始めた直後の形に戻す。
func _reset_session() -> void:
	_cancel_hook()
	area_state = AreaState.new()
	roster = EnemyRoster.new()
	buffs.clear()
	heal_cooldown = 0.0
	_guts_ready = true
	sword.cooldown = 0.0
	hook.cooldown = 0.0
	bow.cancel()
	hitstop.remaining = 0.0
	magic._spell_cd.clear()
	_after_dialogue = ""
	_offered = ""
	_rematch = ""
	_rush = null
	_dungeon_run = {}
	_cycle_asked = false
	_flash_time = 0.0
	_notice_time = 0.0
	_start_hint_time = 0.0
	_last_stat_hp = -1
	_last_stat_mana = -1
	_praise.clear()
	_regen_clock = 0.0
	hotbar.selected = Hotbar.Item.IRON_BALL
	ball.rules_ball.return_to_hand()
	player.clear_invulnerable()
	player.anim.revive()
	player._dodge_t = 0.0
	player.dodge_cd = 0.0
	player._drop_lift = 0.0
	player.crouching = false
	player.crouch.reset()
	player.lift_px = 0.0
	player.modulate.a = 1.0
	if menu != null and menu.journal != null:
		menu.journal.selected_fragment = 0
	_story_queue.clear()
	_bad_end_notice = false

## はじめから：枠 slot に新しい冒険を書いて、はじまりの言葉を出す。
func start_new_game(slot: int) -> void:
	var camp_info: Dictionary = Continent.load_map(world.area(Continent.START_AREA))[1]
	run.load_dict(RunState.new(Continent.START_AREA, camp_info["checkpoint"]).to_dict())
	_reset_session()
	_start_hint_time = 8.0
	save_slot = slot
	_leave_title()
	enter_area(Continent.START_AREA, Continent.START_CELL)
	_after_load()
	show_prologue()

## 地図の調整でたき火のマスが変わっていても、古いセーブのたき火の座標を現在の有効な位置へ合わせる。
func _sync_saved_bonfires() -> void:
	if world.area(run.checkpoint_area) == null:
		var town_info: Dictionary = Continent.load_map(world.area(Continent.START_AREA))[1]
		run.set_checkpoint(Continent.START_AREA, town_info.get("checkpoint", Continent.START_CELL - Vector2i(0, 1)))
	var ids: Array[String] = run.bonfire_areas()
	if not ids.has(run.checkpoint_area):
		ids.append(run.checkpoint_area)
	for aid in ids:
		var a := world.area(aid)
		if a == null:
			continue
		var info: Dictionary = Continent.load_map(a)[1]
		if info.has("checkpoint"):
			run.sync_bonfire_cell(aid, info["checkpoint"])

## つづきから：枠 slot を読み、最後に休んだたき火から始める。
func load_game(slot: int) -> bool:
	if not SaveGame.read(slot, run):
		return false
	_sync_saved_bonfires()
	_reset_session()
	_start_hint_time = 8.0
	save_slot = slot
	_leave_title()
	enter_area(run.checkpoint_area, run.respawn_cell())
	_after_load()
	return true

func _after_load() -> void:
	_sync_ball_rank()
	apply_stats()
	player.set_hp(player.max_hp)
	mana.value = mana.max_value
	player.controllable = true
	FieldStars.apply_look(self)
	warm_hero_looks()
	menu.refresh()

func _pause_to_title() -> void:
	autosave()
	pause_menu.visible = false
	get_tree().paused = false
	show_title()

func _pause_quit() -> void:
	autosave()
	get_tree().quit()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		autosave()  # ウィンドウを閉じたときも書く
	elif what == NOTIFICATION_EXIT_TREE:
		Engine.time_scale = 1.0  # ヒットストップやカメラの回転で遅くしたままにしない（テストでも）


# ---------------------------------------------------------------- 鉤縄（2026-11-26 独自の開発1）

func has_hook() -> bool:
	return run.inventory.count(Hook.ID) > 0

## R：カーソルの所へ鉤縄を投げる。敵なら引き寄せ、1〜3段上の地面なら体を引き上げる。使えたら true。
func use_hook(screen = null) -> bool:
	return FieldHazards.use_hook(self, screen)

## 体を引き上げている間：縄を描き、少し山なりに動かし、着いたら置き直す。
func _step_hook(delta: float) -> void:
	FieldHazards.step_hook(self, delta)

func hook_pulling() -> bool:
	return not _hook_pull.is_empty()


# ---------------------------------------------------------------- 転がる岩（2026-11-26 独自の開発1）

## [Boulder, StackSprite, 浮かせる量（落ちた直後の絵）]
var boulders: Array = []
## F で押せる距離（px）。押す向きは主人公から岩へ
const BOULDER_REACH := 20.0
## 岩を置くエリアの広さ：このマス数ごとに1つ（3つまで）
const BOULDER_CELLS := 350

## 崖のふちの高い所に岩を置く。町・たき火・ボスの間（広場）と、敵のいないエリアには置かない。
func _place_boulders(info: Dictionary) -> void:
	FieldHazards.place_boulders(self, info)

## 岩を1つ置く（テストでも使う）。
func add_boulder(c: Vector2i) -> Boulder:
	return FieldHazards.add_boulder(self, c)

func boulders_rolling() -> int:
	var n := 0
	for r in boulders:
		if r[0].rolling():
			n += 1
	return n

## そばの、押せる岩（同じ高さ）。なければ null。
func boulder_here() -> Boulder:
	return FieldHazards.boulder_here(self)

## F：そばの岩を押す。動かなければ「動かない」。
func try_push_boulder() -> bool:
	var b := boulder_here()
	if b == null:
		return false
	player.anim.play_push()
	push_boulder(b, b.pos - player.mover.pos)
	return true

## 岩を d の向きへ押す。転がりだしたら true。
func push_boulder(b: Boulder, d: Vector2) -> bool:
	return FieldHazards.push_boulder(self, b, d)

## 剣・鉄球・爆弾が岩に当たった：当てた所から遠ざかる向きへ押す。
func _hit_boulders(point: Vector2, h: int, radius: float, from: Vector2) -> void:
	FieldHazards.hit_boulders(self, point, h, radius, from)

func _step_boulders(delta: float) -> void:
	FieldHazards.step_boulders(self, delta)

## 転がる岩が、同じ高さの敵と主人公に当たる。
func _boulder_hits(b: Boulder) -> void:
	FieldHazards.boulder_hits(self, b)

## 砕けた：土ぼこりと音。ひびの岩・もろい壁にぶつかったなら壊す。
func _boulder_crash(b: Boulder) -> void:
	FieldHazards.boulder_crash(self, b)


# ---------------------------------------------------------------- 幻の橋（2026-11-26 独自の開発1）

## このエリアの幻の橋（なければ null）と、その絵
var phantom: PhantomBridge
var _phantom_slabs: Array = []
var _phantom_rune: StackSprite
var _rune_shimmer: RuneShimmer
var _phantom_goal_rune: StackSprite
var _goal_shimmer: RuneShimmer
var _phantom_chest: StackSprite
var _phantom_chest_cell := Vector2i(-1, -1)
var _gaze_cd := {}
var _gaze_beams: Array = []
var _gaze_overlay: Node2D

## 地図を読んだすぐあと（地形を描く前）に、幻の橋をかける所を決める。
func _plan_phantom(info: Dictionary) -> void:
	FieldStory.plan_phantom(self, info)

## 橋の板・瞳の印・向こうの宝箱を置く（地形を描いたあと）。
func _place_phantom() -> void:
	FieldStory.place_phantom(self)

func phantom_opened() -> bool:
	return run.flags.get("phantom:" + area.id, false)

## カメラの向きで、橋をかける・外す。消えたとき橋の上にいたら、下の地面へ落ちる。
func _step_phantom(delta: float) -> void:
	FieldStory.step_phantom(self, delta)

## そばの、幻の橋の向こうの宝箱（まだ開けていない）。
func phantom_chest_here() -> bool:
	return FieldStory.phantom_chest_here(self)

## 瞳の印の上か、そばにいる。
func on_eye_rune() -> bool:
	return FieldStory.on_eye_rune(self)

## 幻の橋の向こうの宝箱を開ける：記憶のかけら・装飾品・お金。
func open_phantom_chest() -> bool:
	return FieldStory.open_phantom_chest(self)
