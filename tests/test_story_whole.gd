extends GutTest
## はじめから終わりまで通して読んだときの整合性・旧設定一掃・中盤前ネタバレ防止テスト（『俺は勇者じゃない！』）。

const FORBIDDEN_LEGACY := [
	"灯りの瞳", "灯りの村", "ガルド", "母 リナ", "父 ダン", "対のお守り",
	"こころ灯り", "おもかげ灯し", "目を 壊す", "瞳で 眠らせ",
]

const MIDPOINT_SPOILERS := [
	"本物の勇者", "元・闇の騎士", "魂を入れ替", "魂の入れ替", "入れ替えた", "入れ替え",
	"捨て駒", "継ぎ接ぎ", "完璧な存在", "記憶の廃棄場", "勇者の体へ押し込",
	"黒鎧の中身", "中身は勇者", "偽物の勇者",
	"引き裂", "器と中身", "お前のものではない", "塔の外へ放り出",
]

const PRE_CONFESSION_FORBIDDEN := [
	"本物の勇者", "元・闇の騎士", "魂を入れ替", "魂の入れ替", "入れ替え", "偽物", "告白",
]

const REMOVED_PEOPLE_IDS := ["bell_lv", "sena_fort", "grave_lina", "grave_dan", "grave_rest", "helmet"]
const REMOVED_TALK_KEYS := ["ruin", "garde_known", "garde_rest", "lava_show", "lava_hide", "lamp_out", "broke", "slept"]

func _non_comment_lines(path: String) -> Array:
	var out := []
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return out
	var line_no := 0
	while not f.eof_reached():
		line_no += 1
		var line := f.get_line()
		var trimmed := line.strip_edges()
		if trimmed.begins_with("#"):
			continue
		var code := _strip_inline_comment(line)
		out.append([line_no, code])
	return out

func _strip_inline_comment(line: String) -> String:
	var in_quote := ""
	var escaped := false
	for i in line.length():
		var ch := line[i]
		if escaped:
			escaped = false
			continue
		if in_quote != "":
			if ch == "\\":
				escaped = true
			elif ch == in_quote:
				in_quote = ""
		elif ch == "\"" or ch == "'":
			in_quote = ch
		elif ch == "#":
			return line.substr(0, i)
	return line

func _walk_files(dir_path: String, out: Array) -> void:
	var d := DirAccess.open(dir_path)
	if d == null:
		return
	d.list_dir_begin()
	var name := d.get_next()
	while name != "":
		if not name.begins_with("."):
			var full := dir_path.path_join(name)
			if d.current_is_dir():
				_walk_files(full, out)
			elif name.ends_with(".gd"):
				out.append(full)
		name = d.get_next()
	d.list_dir_end()

## 旧設定（灯りの瞳・灯りの村・ガルド等）が非コメント行に残っていないことを全スクリプトで検証する。
func test_zero_legacy_lore_strings_in_game_scripts() -> void:
	var files: Array = []
	for root in ["res://scripts/rules", "res://scripts/game", "res://scripts/areas"]:
		_walk_files(root, files)
	files.append("res://project.godot")
	var hits: Array[String] = []
	for path in files:
		for pair in _non_comment_lines(path):
			var text: String = pair[1]
			for bad in FORBIDDEN_LEGACY:
				if text.contains(bad):
					hits.append("%s:%d [%s] %s" % [path, pair[0], bad, text.strip_edges()])
	assert_eq(hits, [], "旧設定の文言が残っている:\n" + "\n".join(hits))

## Review Focus #4：tw_3 の闇の騎士を倒す前に、NPC会話・ボス名・回想・かけら1〜12のプレビュー・品物説明・記録画面が正体や魂入れ替えをネタバレしない。
func test_no_spoilers_before_midpoint_reveal() -> void:
	var run := RunState.new("town", Vector2i(10, 10))
	for b in RunState.REGION_BOSSES:
		run.on_boss_killed(b, 0)
	run.flags[Story.fragment_flag(1)] = true
	var f := Story.flags(run)
	assert_false(f["midpoint"])

	var chunks: Array = []
	# 1. 第1部（midpoint 前）に到達可能な全エリア・全条件の NPC 会話と世間話
	var act1_flag_sets := [
		{},
		{"boss1": true, "r1": true, "giant": true},
		{"boss1": true, "r1": true, "r2": true, "snake": true, "lava": true, "castle": true},
		{"boss1": true, "r1": true, "r2": true, "r3": true, "giant": true, "snake": true, "lava": true, "castle": true, "regions": true, "seal": true, "old_day": true, "frag4": true, "frag8": true, "all_frags": true},
	]
	for area_id in Story.PEOPLE:
		if area_id.begins_with("mv_"):
			continue  # 霧の谷は闇の騎士撃破後のみ進入可能
		for p in Story.people(area_id):
			for fl in act1_flag_sets:
				if not Story.present(p, fl):
					continue
				var key := Story.talk_key(p, fl)
				chunks.append(["NPC:%s/%s(%s)" % [area_id, p["id"], key], "".join(Story.lines(p, fl))])
				var chat: Array = p.get("chat_" + key, p.get("chat", []))
				for c in chat:
					chunks.append(["CHAT:%s/%s(%s)" % [area_id, p["id"], key], "".join(c)])

	# 2. ボス名（tw_3 闇の騎士を含む全ボス）
	for g in BossKind.DATA:
		chunks.append(["BOSS:%s" % g, BossKind.title(g, false)])
		chunks.append(["BOSS_BAR:%s" % g, BossKind.bar_text(g, true, true, false)])

	# 3. たき火の断片記憶（recall:1..5）
	for id in StoryRecall.all_ids():
		var steps: Array = StoryScenes.build(id, {})["steps"]
		for st in steps:
			if String(st[0]).begins_with("say"):
				chunks.append([id, String(st[2])])

	# 4. 記憶のかけら 1〜12 の反転前プレビュー
	for n in range(1, Story.FRAGMENTS.size() + 1):
		chunks.append(["frag_preview:%d" % n, Story.fragment_voice(n, false) + "\n" + Story.fragment(n, false)])
		assert_false(Story.fragment(n, false).contains("鎧"), "かけら%d は、黒鎧との戦いを先に見せない" % n)

	# 4b. 闇の騎士の前に聞く、ブライトの声とボスのあとの言葉
	for i in 5:
		chunks.append(["BRIGHT_VOICE:%d" % (i + 1), "".join(Story.BRIGHT_VOICE[i])])
	for g in RunState.REGION_BOSSES + ["双子"]:
		chunks.append(["BOSS_BEAT:%s" % g, "".join(Story.boss_beat(g))])

	# 5. 品物・素材・道具・矢・大事なもの・紋章拾得テキスト
	for table in [ItemCatalog.ITEMS, ItemCatalog.MATERIALS, ItemCatalog.TOOLS, ItemCatalog.ARROWS, ItemCatalog.KEYS]:
		for id in table:
			chunks.append(["ITEM:%s" % id, ItemCatalog.name_of(id) + "\n" + ItemCatalog.describe(id)])
	chunks.append(["CREST_FOUND", "\n".join(Story.CREST_FOUND)])

	# 6. 記録画面（かけら・図鑑・装飾品・頼みごと）
	var r_full := RunState.new("town", Vector2i(10, 10))
	for i in Story.FRAGMENTS.size():
		r_full.flags[Story.fragment_flag(i + 1)] = true
	for k in EnemyKind.DATA:
		r_full.kills[k] = 1
	for c in Charms.ALL:
		r_full.inventory.add(c, 1)
	var journal := JournalPanel.new()
	journal.setup(r_full)
	add_child_autofree(journal)
	for n in range(1, Story.FRAGMENTS.size() + 1):
		journal.select_fragment(n)
		chunks.append(["JOURNAL_FRAG:%d" % n, journal._frag_text.text])
	for row in JournalPanel.bestiary_rows(r_full):
		chunks.append(["JOURNAL_BESTIARY", String(row[0])])
	for row in JournalPanel.charm_rows(r_full):
		chunks.append(["JOURNAL_CHARMS", String(row[0])])
	for row in Requests.journal_rows(r_full):
		chunks.append(["JOURNAL_REQUESTS", String(row[0])])

	var hits: Array[String] = []
	for item in chunks:
		var text: String = item[1]
		for sp in MIDPOINT_SPOILERS:
			if text.contains(sp):
				hits.append("%s にネタバレ語 [%s]: %s" % [item[0], sp, text.replace("\n", " ")])
	assert_eq(hits, [], "中盤反転前のネタバレが見つかった:\n" + "\n".join(hits))

## 霧の谷の鍵は「黒騎士の割れた紋章」。mv_2 と mv_4 の案内も忘却の古砦と一致する。
func test_keepsake_is_broken_dark_knight_crest() -> void:
	assert_eq(ItemCatalog.name_of(Story.KEEPSAKE), "黒騎士の割れた紋章")
	var spirit_text := _words("mv_2", "spirit")
	var sign_text := _words("mv_4", "sign_fort")
	assert_string_contains(spirit_text, "忘却の古砦")
	assert_string_contains(spirit_text, "黒騎士の割れた紋章")
	assert_string_contains(sign_text, "忘却の古砦")
	assert_string_contains(sign_text, "黒騎士の割れた紋章")

func _words(area_id: String, person_id: String) -> String:
	for p in Story.people(area_id):
		if p["id"] == person_id:
			return str(p["talk"]) + str(p.get("chat", []))
	return ""

func test_picking_up_the_crest_plays_crest_found() -> void:
	var f = load("res://scenes/field.tscn").instantiate()
	add_child_autofree(f)
	await wait_physics_frames(2)
	f._story_queue.clear()
	f._on_picked(Story.KEEPSAKE, 1)
	assert_eq(f._story_queue.size(), 1)
	assert_eq(f._story_queue[0][2], Story.CREST_FOUND)
	for page in Story.CREST_FOUND + Story.CREST_ANSWERS:
		var rows := String(page).split("\n")
		assert_lte(rows.size(), 3, page)
		for row in rows:
			assert_lte(row.length(), 28, row)

## 旧NPC（bell_lv・sena_fort・grave_*・helmet）と旧talkキーは削除されている。
func test_removed_legacy_npcs_and_flags_absent() -> void:
	for area_id in Story.PEOPLE:
		for p in Story.people(area_id):
			assert_false(p["id"] in REMOVED_PEOPLE_IDS, "%s に旧NPC %s が残っている" % [area_id, p["id"]])
			for t in p["talk"]:
				assert_false(String(t[0]) in REMOVED_TALK_KEYS, "%s の %s に旧条件 %s が残っている" % [area_id, p["id"], t[0]])
			for k in p:
				if String(k).begins_with("chat_"):
					var cond := String(k).trim_prefix("chat_")
					assert_false(cond in REMOVED_TALK_KEYS, "%s の %s に旧世間話 %s が残っている" % [area_id, p["id"], k])

## 3-b ①：クリア後の町（cleared / true_end）は告白前のまま（村人は正体を知らない）。
func test_post_clear_town_is_pre_confession() -> void:
	var r := RunState.new("town", Vector2i(10, 10))
	for b in RunState.REGION_BOSSES + [Story.DARK_KING, Story.GUARDIAN, Story.BRIGHT]:
		r.on_boss_killed(b, 0)
	r.cleared = true
	for true_flag in [false, true]:
		r.flags[Story.TRUE_END_FLAG] = true_flag
		var fl := Story.flags(r)
		for p in Story.people("town"):
			if not Story.present(p, fl):
				continue
			var key := Story.talk_key(p, fl)
			var text := "".join(Story.lines(p, fl))
			for c in p.get("chat_" + key, p.get("chat", [])):
				text += "".join(c)
			for ng in PRE_CONFESSION_FORBIDDEN:
				assert_false(text.contains(ng), "クリア後の %s (true_end=%s) に告白後表現 [%s]" % [p["id"], true_flag, ng])

## 証人へ裏の話を伝えたことを、相手が答える前に地の文で知らせる。
func test_the_hero_tells_before_they_answer() -> void:
	for id in ["mt_truth", "gr_truth", "lv_truth", "cs_truth"]:
		var pages := ["p0", "p1", "p2"]
		var says: Array = StoryScenes.build(id, {"pages": pages})["steps"].filter(func(st): return st[0] == "say")
		assert_eq(says[0][1], "", id)
		assert_string_contains(says[0][2], "話した")
		assert_eq(says[1][2], "p0", id)

## 裏の記憶は、過去の出来事から「いま」へ戻る。
func test_the_memories_say_when_it_is_now_again() -> void:
	for r in StoryRegions.IDS:
		var now: Array = StoryRegions.now(r)
		assert_eq(now[0][0], "stage")
		assert_string_contains(str(now[1]), "いま")
