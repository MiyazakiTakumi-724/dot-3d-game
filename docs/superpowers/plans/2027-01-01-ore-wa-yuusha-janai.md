# 「俺は勇者じゃない！」ストーリー大幅改訂 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Overhaul 『灯りの瞳』 into **『俺は勇者じゃない！』** using Approach 3 (Two-Act Hybrid): bed-awakening opening, `tw_3` Dark Knight midpoint reversal, 4 new Act 2 regional investigations, remodeled `mv_5` fort (`忘却の古砦`) with Chrono, and 2 endings (Incomplete + World Map rewind / True Ending with Real Hero forgiveness and confession title drop).

**Architecture:** Keep internal boss keys (`"闇の王"`, `"らせん塔の番人"`, `"ブライト"`) and `SaveGame` compatibility while updating display names (`BossKind`), door gates (`RunState`), map arenas (`tools/area_maps/gen.py` → `scripts/areas/*.gd`), cutscenes (`Story*`), NPC scripts (`Story.PEOPLE`), quests (`Requests`), and UI text. Reuse existing `Cutscene`, `FlatPlay`, `ActorModels`, `BossModels`, `StoryProps`, `TaleProps`, `WorldMapView.fragment_marks()`, and `LightMemory` guidance with zero new art pipelines.

**Tech Stack:** Godot 4.7.2, GDScript, GUT 9.5.0, Python 3.12 (`tools/area_maps/gen.py`).

**Spec:** `docs/superpowers/specs/2027-01-01-ore-wa-yuusha-janai-design.md`

## Global Constraints

- **Git workflow:** Commit at the end of each passing task (`git add -A && git commit -m "..."`). Base commit sits on `main` prior to Task 1.
- **Test CLI (PowerShell):** Define `$GODOT = "C:\Users\miyat\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"`. Single test: `& $GODOT --headless -s addons/gut/gut_cmdln.gd -gtest=res://tests/<file>.gd -gexit`. Full suite: `-gdir=res://tests -gexit`.
- **Map generation:** Edit `tools/area_maps/gen.py` and run `python tools/area_maps/gen.py`; never hand-edit `scripts/areas/*.gd`.
- **Title & user dir:** `project.godot` `config/name="俺は勇者じゃない！"`; keep `config/custom_user_dir_name="LanternEye"`. `TitleMenu.GAME_TITLE := "俺は勇者じゃない！"`, `GAME_SUBTITLE := "― I Am Not the Hero! ―"`.
- **Voices:** Protagonist (`主人公`) speaks slightly roughly (`俺`); Real Hero (`本物の勇者`) speaks gently (`僕・キミ`).
- **Verbatim lines:**
  - Bad End departure: `俺は勇者なんかじゃなかった……それだけだ`
  - True End Real Hero: `僕がいなくなってから人々を守ってきたのはキミだ。キミだって勇者だよ。`
  - True End confession: `……みんな、聞いてくれ。俺は——勇者じゃないんだ。` → Title drop: `俺は勇者じゃない！`
- **Box limits:** `Story.PEOPLE` ≤ 3 lines/page & ≤ 28 chars/line; `StoryScenes` `say` ≤ 3 lines; `StoryRegions.LINES` ≤ 3 lines & ≤ 20 chars/line; `BossKind.bar_text` ≤ 164px.
- **Zero legacy lore:** Forbidden in player-facing strings: `灯りの瞳`, `灯りの村`, `ガルド`, `母 リナ`, `父 ダン`, `対のお守り`, `こころ灯り`, `おもかげ灯し`, `目を 壊す`, `瞳で 眠らせ`.
- **Existing art only:** Only use looks from `ActorModels.PEOPLE`, `BossModels`, `StoryProps`, `TaleProps`, and `FlatMap.PEOPLE`/`BIG` (for `flat` stages).

## Review Focus

1. **Midpoint softlock on one-shot kill or skipped cutscene:** Killing Dark Knight in 1 hit or skipping `king_reveal` must still set `Story.REVEAL_FLAG` & `LightMemory.FLAG`, unmask fragments 7–12, and unlock `mist_gate` — pinned in Task 5.
2. **Legacy save migration:** Loading a *Lantern Eye* save dict (missing `truth_revealed`, having legacy `garde_known`/`ending`/`lv_gate`, or out-of-bounds `mv_5` checkpoint) must not crash and must map `garde_known` → revealed state — pinned in Task 3.
3. **Bad End rewind → 12/12 True End transition:** Defeating Bright at `11/12` fragments must trigger `bad_end`, set `BAD_END_FLAG`, undo Bright, show missing fragment mark(s) on `WorldMapView.fragment_marks()`, and allow collecting the 12th and re-beating Bright to reach `true_end` — pinned in Task 8.
4. **Act 1 spoiler leak:** Before defeating Dark Knight in `tw_3`, no NPC talk/chat, boss title, recall, fragment 1–12 preview, item description, or Journal text may spoil the soul-swap or Dark Knight's identity — pinned in Tasks 5 and 9.
5. **Post-clear open ending & NG+ reset:** Completing `true_end` must return to pre-confession `town` with `run.cleared == true` (unlocking NG+, rematches, Boss Rush without spoiling confession), and `start_cycle()` must reset story flags/doors while keeping 12 fragments — pinned in Task 8.

---

### Task 1: Title, Metadata, Boss Display Names, Items, Keybinds, and Achievements

**Files:** `project.godot`, `scripts/game/title_menu.gd`, `scripts/rules/boss_kind.gd`, `scripts/rules/item_catalog.gd`, `scripts/rules/key_binds.gd`, `scripts/game/settings_panel.gd`, `scripts/rules/achievements.gd` | **Tests:** `tests/test_boss_names.gd`, `tests/test_after_clear.gd`, `tests/test_item_catalog.gd`, `tests/test_key_binds.gd`

**Interfaces:**
- Consumes: `RunState.cleared`, `BossKind.DATA` keys (`"闇の王"`, `"らせん塔の番人"`, `"ブライト"`).
- Produces: `TitleMenu.GAME_TITLE`, `BossKind.DISPLAY_KIND := {"闇の王": "闇の騎士", "らせん塔の番人": "忘却の番人"}`, `BossKind.title/given/bar_text` (returning `"闇の騎士"`, `"忘却の番人 クロノ"` with no `"ガルド"`), `ItemCatalog.name_of("keepsake") == "黒騎士の割れた紋章"`, `KeyBinds.title("light") == "記憶の残滓視"`, `Achievements.met("CLEAR", run) == run.cleared`.

- [ ] **Step 1:** Update `tests/test_boss_names.gd` (assert `"闇の騎士"`, `"忘却の番人 クロノ"`, `"俺は勇者じゃない！"`, `"黒騎士の割れた紋章"`, `"記憶の残滓視"`) and `tests/test_after_clear.gd` (remove `ending` flag requirement for `CLEAR`, assert no `"灯り"`/`"闇の王"` in `Achievements.LIST`).
- [ ] **Step 2:** Run `test_boss_names.gd` and `test_after_clear.gd` → verify FAIL.
- [ ] **Step 3:** Update `project.godot`, `title_menu.gd`, `boss_kind.gd` (remove `"闇の王": "ガルド"`, add `DISPLAY_KIND`), `item_catalog.gd` (`keepsake`, `dark_crest` → `"黒騎士の紋章"`, `ember_stone` → `"記憶石"`, `charm_cup` → `"勇者の杯"`), `key_binds.gd` & `settings_panel.gd` (`"記憶の残滓視"`), and `achievements.gd` (`CLEAR` → `run.cleared`, update legacy achievement names/descriptions ≤ 26 chars).
- [ ] **Step 4:** Run `test_boss_names.gd`, `test_after_clear.gd`, `test_item_catalog.gd`, `test_key_binds.gd` → verify PASS, then commit (`feat: rebrand title, boss names, items, and achievements`).

---

### Task 2: Map & Boss Arena Restructure (`tw_3` Terrace + `mv_5` 忘却の古砦 + `tower_top` Door) [1A]

**Files:** `tools/area_maps/gen.py`, regenerated `scripts/areas/*.gd`, `scripts/game/field.gd`, `scripts/game/field_story.gd`; Delete `scripts/rules/village_places.gd`, `scripts/game/field_village.gd`, `tests/test_village_ruin.gd` | **Tests:** Create `tests/test_fort_and_tower_arenas.gd`; Modify `tests/helpers/boss_room.gd`, `tests/test_bosses.gd`, `tests/test_boss_high.gd`, `tests/test_areas_layout.gd`, `tests/test_field.gd`

**Interfaces:**
- Consumes: `BossPosts.along(map, entry, home)`, `FieldScenes.around(f, boss_cell)`, `ExitDef`.
- Produces:
  - `tw_3` (`TITLE = "塔の最上階前"`): northern climb onto flat `H=8` terrace (≥ 11×9), boss `"闇の王"` at terrace center (cardinal offsets ±1, ±2 all walkable at `H=8`), bonfire ≥ 8 tiles from boss with walkable south cell, south exit to `tw_4` gated by `door_id = "tower_top"` (`opens_here = true`).
  - `mv_5` (`TITLE = "忘却の古砦"`, `theme = "mist"`): multi-tiered fort rising north (`H=1`) → south (`H=6` roomy 5×5 sanctum + `H=7` reachable overlook), non-rectangular void edges, boss `"らせん塔の番人"` at `H=6` sanctum (`BossPosts.along()` returns ≥ 2 strictly increasing roomy posts), 3 reachable pickups.
  - `FieldStory.drift_fog(s: StackSprite, i: int)` and `FieldStory.clear_fog(nodes: Array)`.

- [ ] **Step 1:** Create `tests/test_fort_and_tower_arenas.gd` asserting `tw_3` flat terrace/bonfire/Dark Knight/`tower_top`, `mv_5` multi-tiered Chrono posts & high ground, `mv_4` `keepsake` pickup, and deletion of `village_places.gd`/`field_village.gd`. Update `boss_room.gd`, `test_bosses.gd`, `test_boss_high.gd`, `test_areas_layout.gd` (allow 2 bonfires in `神秘の塔`, skip boss rooms in rest-area size check, expect `"tower_top"` door, remove `mv_5` from `KEEP_SIZE`), and `test_field.gd:1326`.
- [ ] **Step 2:** Run `test_fort_and_tower_arenas.gd` → verify FAIL.
- [ ] **Step 3:** Edit `tools/area_maps/gen.py` (`AREAS`, `LINKS`, `make_tw_3`, `make_mv_5`, remove `village_ruin`/`VILLAGE_*`/`mv_5` in `KEEP_SIZE`), run `python tools/area_maps/gen.py`. Delete `village_places.gd`, `field_village.gd`, `test_village_ruin.gd` (+ `.uid`). Move `drift_fog`/`clear_fog` to `FieldStory` and remove `FieldVillage`/`village_fire` in `field.gd`; temporarily remove `VillagePlaces` compile references in story scripts pending Tasks 5/8/9.
- [ ] **Step 4:** Run `& $GODOT --headless --import`, then `test_fort_and_tower_arenas.gd`, `test_areas_layout.gd`, `test_bosses.gd`, `test_boss_high.gd` → verify PASS, then commit (`feat: restructure tw_3 terrace and mv_5 fort arenas`).

---

### Task 3: Progression Gates, RunState, Story Flag Schema, and Perception UI (`記憶の残滓視`)

**Files:** `scripts/rules/run_state.gd`, `scripts/rules/story.gd`, `scripts/rules/light_memory.gd`, `scripts/game/field_light.gd`, `scripts/game/field.gd`, `scripts/game/field_story.gd` | **Tests:** `tests/test_run_state.gd`, `tests/test_light_memory.gd`, `tests/test_field.gd`

**Interfaces:**
- Consumes: `tower_top` door (Task 2), `BossKind` display titles (Task 1).
- Produces:
  - `Story.TOP_DOOR := "tower_top"`, `Story.GUARDIAN := "らせん塔の番人"`, `Story.REVEAL_FLAG := "truth_revealed"`, `Story.TRUE_END_FLAG := "true_end"`, `Story.CREST_FOUND`, `Story.CREST_ANSWERS`.
  - `Story.STORY_BOSSES := ["岩転がしの巨人", "草むらの大蛇", "満ち引きする溶岩", "廃城の主", "双子", "闇の王", "らせん塔の番人"]`, `Story.voice_number()` (1–4 regions, 5 Twins, 6 Dark Knight, 7 Chrono).
  - `Story.flags(run)` keys: `boss1`, `r1..r3`, `giant`, `snake`, `lava`, `castle`, `regions`, `seal`, `dark_king`, `midpoint`, `mist`, `chrono`, `awake`, `old_day`, `mem_mt..cs`, `mems`, `resolved`, `tower_top`, `mina_wait`, `tower_wait`, `cleared`, `true_end`, `bad_end`, `frag4`, `frag8`, `all_frags`, `keepsake` (legacy `garde_known` maps to `midpoint`).
  - `RunState.seal_broken() -> bool` (4 region bosses), `RunState.mist_bosses_left() -> int` (`0` iff Dark Knight defeated), `RunState.tower_top_unlocked() -> bool` (Dark Knight + Chrono + 4 `LightMemory` clues + `tower_resolved()`).

- [ ] **Step 1:** Update `test_run_state.gd` (4 region bosses open `SEAL_DOOR`; Dark Knight opens `MIST_DOOR`; Dark Knight + Chrono + 4 clues + `RESOLVE` open `TOP_DOOR`; plus `test_legacy_save_loads_without_crash_or_lockout()` **[Review Focus #2]**), `test_light_memory.gd` (`記憶の残滓視`/`記憶の断片`), and `test_field.gd` (remove `ENDING_FLAG` & old `SEAL_DOOR` Dark Knight assertions).
- [ ] **Step 2:** Run `test_run_state.gd` → verify FAIL.
- [ ] **Step 3:** Implement Approach 3 door rules & safe `load_dict()` in `run_state.gd`; update `story.gd` constants/flags/voices/beats/fragments (remove `CHOICE_PROMPT`/`CHOICES`/`CHOICE_IDS`/`ENDING_FLAG`/`ENDING_BREAK`/`ENDING_SLEEP`/`ending_after`/`CHARM_*`/`GARDE_*`/`HELMET_CALLS`); update `light_memory.gd`, `field_light.gd`, `field.gd` (`door_hint`, `_close_gate` & `try_open_door` for `TOP_DOOR`/`KEEP_DOOR`, `_on_picked` for `KEEPSAKE`, `_on_boss_part_died`, `ui_message`), and `field_story.gd` (remove `_lava_ask` and old choice branches).
- [ ] **Step 4:** Run `test_run_state.gd`, `test_light_memory.gd`, `test_field.gd` → verify PASS, then commit (`feat: update progression gates, story flags, and perception ui`).

---

### Task 4: Opening (Bed Awakening) & Campfire Flashbacks (`StoryOpening`, `StoryRecall`, `SceneSets`)

**Files:** `scripts/rules/scene_sets.gd`, `scripts/rules/story_opening.gd`, `scripts/rules/story_recall.gd`, `scripts/rules/story_scenes.gd`, `scripts/game/field_scenes.gd` | **Tests:** `tests/test_story_opening.gd`, `tests/test_story_recall.gd`

**Interfaces:**
- Consumes: `ActorModels.PEOPLE`, `StoryProps` (`bed`, `lamp`), `SceneSets` (`hamlet`, `tower_foot`, `tower_top`, `plain`, `mist`).
- Produces: `SceneSets.SETS["bedroom"]`, rewritten `StoryOpening.steps()` / `parts()` (bed awakening surrounded by Mina/Sena/Baldo/Hana/Granny → amnesia + `俺` voice → fatal memory plague → town resolve), rewritten `StoryScenes._wake()` (Sena gives Hook), rewritten `StoryRecall` (`recall:1..5` uncanny Dark Knight clues without Act 1 spoiler).

- [ ] **Step 1:** Rewrite `test_story_opening.gd` (asserts `"bedroom"` set, hero `"down"` pose, 5 townspeople, `"勇者様"` + `"俺は勇者なんかじゃない"`, fatal memory-plague explanation, zero `"灯りの村"`/`"ガルド"`/`"リナ"`/`"ダン"`/`"十年"`, ≤ 3 lines & ≤ 28 chars/line) and `test_story_recall.gd` (all 5 recalls build valid stages, `recall:2` triggers hero's doubt, zero Act 1 identity spoilers).
- [ ] **Step 2:** Run `test_story_opening.gd` & `test_story_recall.gd` → verify FAIL.
- [ ] **Step 3:** Add `BEDROOM_H`/`BEDROOM` to `scene_sets.gd`; rewrite `story_opening.gd` (2 parts: `_bedroom()` + `_town_resolve()`), `story_recall.gd` (5 campfire flashbacks), and `_wake` + `NAMES` (`"hero": "主人公"`, `"real_hero": "本物の勇者"`, `"knight": "闇の騎士"`, `"eye": "ブライト"`) in `story_scenes.gd` & `field_scenes.gd`.
- [ ] **Step 4:** Run `test_story_opening.gd` & `test_story_recall.gd` → verify PASS, then commit (`feat: add bed-awakening opening and foreshadowing recalls`).

---

### Task 5: Midpoint Reversal — `tw_3` Dark Knight Boss, Non-Spoiler 50% Beat, & Truth Reveal (`StoryKing`, `Boss`, `FieldScenes`)

**Files:** `scripts/game/boss.gd`, `scripts/rules/story_king.gd`, `scripts/rules/story_scenes.gd`, `scripts/game/field_scenes.gd` | **Tests:** `tests/test_story_king.gd`, `tests/test_garde_known.gd`

**Interfaces:**
- Consumes: `tw_3` flat terrace (Task 2), `Story.REVEAL_FLAG`, `LightMemory.FLAG`, `Story.DARK_FRAGS`, `Story.DARK_OPENS`.
- Produces:
  - `StoryKing.intro(pts)` (`tw_3` camera rotation `look` revealing `hold` pose).
  - `StoryKing.reveal(pts)` (killing blow → dying Real Hero `キミ` voice → cutscene-only Eye soul-swap flashback separate from 12 `PHANTOM_REWARDS` chests → soul absorbed into Eye sealing `tower_top`).
  - `FieldScenes.king_struggle(f, then: Callable)` (non-spoiler 50% HP beat; does NOT set `REVEAL_FLAG`).

- [ ] **Step 1:** Rewrite `test_story_king.gd` (asserts `king_intro` `look` + `hold`, `king_reveal` killing blow / `"キミ"` / Eye soul-swap / soul absorption, `tw_3` arrival trigger) and `test_garde_known.gd` (asserts 50% HP does NOT reveal truth **[Review Focus #4]**, fragments 7–12 stay masked until midpoint & all 12 `PHANTOM_REWARDS` remain intact, and `test_skipping_king_reveal_still_unlocks_act2()` **[Review Focus #1]**: 1-shot kill + `skip_all()` still sets `REVEAL_FLAG`, `LightMemory.FLAG`, unlocks `mist_gate`, and queues `voice:6`).
- [ ] **Step 2:** Run `test_story_king.gd` & `test_garde_known.gd` → verify FAIL.
- [ ] **Step 3:** Replace `FieldScenes.charm` in `boss.gd._check_phase()` with `FieldScenes.king_struggle`; rewrite `story_king.gd` (`intro` + `reveal`, remove `charm`/`garde`/`late`); wire `on_arrive("tw_3")` → `"king_intro"` in `story_scenes.gd` and `queue_boss(DARK_KING)` → set `REVEAL_FLAG` + `LightMemory.FLAG` immediately, queue `@king_reveal`, `@voice:6`, and `DARK_OPENS` (when ≥ 7th fragment already held) in `field_scenes.gd`.
- [ ] **Step 4:** Run `test_story_king.gd` & `test_garde_known.gd` → verify PASS, then commit (`feat: implement tw_3 dark knight midpoint reveal`).

---

### Task 6: Act 2 — Four Brand-New Regional Investigations (`StoryRegions` + 4 Regional Modules) [2B]

**Files:** `scripts/rules/story_regions.gd`, `scripts/rules/story_mountain.gd`, `scripts/rules/story_snake.gd`, `scripts/rules/story_bell.gd`, `scripts/rules/story_castle.gd`, `scripts/game/field_scenes.gd` | **Tests:** `tests/test_story_regions.gd`, `tests/test_story_turns.gd`, `tests/test_story_deepening.gd`

**Interfaces:**
- Consumes: `LightMemory.CLUES` (`mt_4`/`gr_4`/`lv_4`/`cs_4`), `SceneSets`, `FlatMap.PEOPLE`/`BIG`, `TaleProps`/`StoryProps` (`rag`, `wrap`, `rope`, `lamp_off`).
- Produces: `StoryRegions.all_ids() == ["mt_after", "mt_memory", "mt_truth", "gr_after", "gr_memory", "gr_truth", "lv_after", "lv_memory", "lv_truth", "cs_after", "cs_memory", "cs_truth"]` (no `mt_tale`, `lv_show`, `lv_hide`, `LV_FLAG`). Each regional script implements `NAMES`, `LINES`, `UNSEEN`, `people()`, `hidden()`, `stage()`, `front()`, `short_front()`, `back()`, `short_back()`, `now()`, `truth(pages)`.

- [ ] **Step 1:** Rewrite `test_story_regions.gd` (asserts 12 scene IDs, no `LV_FLAG`, Act 1 `*_after` spoiler-free, Act 2 `*_memory` has 1 `f_turn` and reveals the 4 harvested virtues `勇気`/`慈愛`/`献身`/`誇り` + flat/3D actor position consistency, each `*_truth` has 1 `go` step and zero legacy tragedy strings). Update `test_story_turns.gd` (remove `"ruin"`/`"village_back"` gate check) and `tests/test_story_deepening.gd`.
- [ ] **Step 2:** Run `test_story_regions.gd` → verify FAIL.
- [ ] **Step 3:** Remove `LV_*`/`mt_tale` from `story_regions.gd` and `lava_chosen()` from `field_scenes.gd`; write 4 brand-new regional modules (`story_mountain.gd` 勇気, `story_snake.gd` 慈愛, `story_bell.gd` 献身, `story_castle.gd` 誇り) using only valid `FlatMap`/`ActorModels`/`TaleProps` assets and keeping `buried_px < 3.5`.
- [ ] **Step 4:** Run `test_story_regions.gd`, `test_story_turns.gd`, `test_story_deepening.gd` → verify PASS, then commit (`feat: rewrite four regional act 2 investigations`).

---

### Task 7: Act 2 — Mist Valley Truth (`StoryValley`), Mina & Sena Arc (`StoryMina`), and `StoryScenes` Voices/Fragments

**Files:** `scripts/rules/story_valley.gd`, `scripts/rules/story_mina.gd`, `scripts/rules/story_scenes.gd`, `scripts/game/field_scenes.gd` | **Tests:** `tests/test_mina.gd`, `tests/test_cutscene_rules.gd`

**Interfaces:**
- Consumes: `Story.BRIGHT_VOICE` (7), `Story.FRAGMENTS` (12), `Story.DARK_FRAGS` (7..12), `Story.GUARDIAN`, `LightMemory.RESOLVE`.
- Produces: `StoryValley.truth(pts)` (Chrono defeat cutscene revealing Eye's "perfect existence" purpose & pawn betrayal), `StoryMina.all_ids() == ["mina_ask:1..3", "sena_ask:1..3", "mina_guilt", "mina_gate", "mina_vow"]`, updated `StoryScenes` (`_voice(1..7)`, `_fragment(1..12)`, `_dark_fragment(7..12)`, `_bright_intro()`, `all_ids()`).

- [ ] **Step 1:** Rewrite `test_mina.gd` (Act 1 consultations plant speech/stance clues without spoiling; `mina_guilt` plays in Act 2; `valley_truth` exposes `"完璧な存在"` and queues on Chrono defeat in `mv_5`; `mina_gate` → `mina_vow` sets `LightMemory.RESOLVE` and opens `Story.TOP_DOOR` even on `skip_all()`) and update `test_cutscene_rules.gd` (match new scene inventory, verify all `Story` strings appear and every `say` ≤ 3 lines).
- [ ] **Step 2:** Run `test_mina.gd` → verify FAIL.
- [ ] **Step 3:** Rewrite `story_valley.gd` (`truth(pts)`), `story_mina.gd` (`mina_ask`, `sena_ask`, `mina_guilt`, `mina_gate` → `mina_vow`), `story_scenes.gd` (`_voice`, `_fragment`, `_dark_fragment`, `_bright_intro`, `MEET`/`MEET_BY_KEY`, `all_ids`), and `field_scenes.gd` (queue `@valley_truth` + `@voice:7` on `GUARDIAN` defeat; set `RESOLVE` on `mina_gate`).
- [ ] **Step 4:** Run `test_mina.gd` & `test_cutscene_rules.gd` → verify PASS, then commit (`feat: rewrite mist valley truth, mina arc, voices, and fragments`).

---

### Task 8: Climax & Two Endings (`StoryEnding`, `FieldScenes`, `FieldStory`, `WorldMapView`) [3-a, 3-b ①]

**Files:** `scripts/rules/story_ending.gd`, `scripts/rules/scene_sets.gd`, `scripts/rules/story_scenes.gd`, `scripts/game/field_scenes.gd`, `scripts/game/field_story.gd`, `scripts/game/field.gd`, `scripts/game/world_map_view.gd` | **Tests:** `tests/test_story_ending.gd`, `tests/test_cutscene_field.gd`

**Interfaces:**
- Consumes: `Story.BAD_ENDING`, `Story.TRUE_ENDING`, `Story.BAD_END_FLAG`, `Story.TRUE_END_FLAG`, `WorldMapView.fragment_marks()`, `FieldStory.after_bad_end(f)`.
- Produces: `StoryEnding.steps("bad_end", ctx)` & `StoryEnding.steps("true_end", ctx)` (no choice hold), post-clear warp to pre-confession `town` keeping `run.cleared == true`.

- [ ] **Step 1:** Rewrite `test_story_ending.gd`:
  - Assert `end_break`/`end_sleep`/`true_prelude`/`CHOICE_PROMPT` do not exist.
  - Assert `bad_end` contains `「俺は勇者なんかじゃなかった……それだけだ」`, renders `got` lit + `12 - got` dark frames, and guides to map.
  - Assert `true_end` contains `「僕がいなくなってから人々を守ってきたのはキミだ。キミだって勇者だよ。」`, `「……みんな、聞いてくれ。俺は——勇者じゃないんだ。」`, and title drop `「俺は勇者じゃない！」`.
  - Add `test_bad_end_rewind_to_true_end_roundtrip()` **[Review Focus #3]** (`11/12` Bright kill → `bad_end` → rewind + `fragment_marks().size() == 1` → collect 12th → re-beat Bright → `true_end`).
  - Add `test_true_end_post_clear_town_and_ng_plus_reset()` **[Review Focus #5]** (`true_end` → `town`, `cleared == true`, NG+/Rush/Rematches available, pre-confession town NPCs; `start_cycle()` resets story flags/doors while keeping 12 `frag_*`).
  - Update `test_cutscene_field.gd` for the new scene list and `tw_3`/`mv_5`/`tw_4` rooms.
- [ ] **Step 2:** Run `test_story_ending.gd` → verify FAIL.
- [ ] **Step 3:** Rewrite `story_ending.gd` (`bad_end`, `true_end`); remove `RUIN`/`VILLAGE_OLD` from `scene_sets.gd`; wire `"bad_end"` and `"true_end"` in `story_scenes.gd` & `field_scenes.gd` (`true_end` sets `TRUE_END_FLAG`, autosaves, warps to `town`); update `_bad_end_notice` & `_debug_scene` in `field.gd`.
- [ ] **Step 4:** Run `test_story_ending.gd` & `test_cutscene_field.gd` → verify PASS, then commit (`feat: implement incomplete and true endings with rewind`).

---

### Task 9: All NPC Dialogues (`Story.PEOPLE`), Quests (`Requests`), Journal (`JournalPanel`), & Old-Lore Sweep

**Files:** `scripts/rules/story.gd` (`PEOPLE`), `scripts/rules/requests.gd`, `scripts/game/journal_panel.gd`, `scripts/rules/trial.gd`, `scripts/rules/shrines/shrine_mv.gd`, `scripts/rules/charms.gd` | **Tests:** `tests/test_story.gd`, `tests/test_story_whole.gd`, `tests/test_requests.gd`, `tests/test_flat_play.gd`, `tests/test_scene_frame.gd`, `tests/test_shop_and_recipes.gd`, `tests/test_bgm.gd`

**Interfaces:**
- Consumes: `Story.flags(run)` (Task 3), `StoryRegions` `mem_*` truth pages (Task 6), `LOST_AREAS = ('hills', 'gr_3', 'cs_3', 'lv_3')`.
- Produces: Complete rewritten `Story.PEOPLE` (Act 1 / Act 2 guilt / pre-confession post-clear, zero legacy lore, ≤ 3 lines & ≤ 28 chars/line), updated `Requests.LIST` (15–20 quests), updated `JournalPanel` (`midpoint` flag), repo-wide old-lore & Act 1 spoiler regression tests.

- [ ] **Step 1:** Update `test_story_whole.gd` with `test_zero_legacy_lore_strings_in_game_scripts()` (scans `scripts/rules/`, `scripts/game/`, `scripts/areas/`, `project.godot` non-comment lines for all forbidden legacy strings) and `test_no_spoilers_before_midpoint_reveal()` **[Review Focus #4]**; update `test_story.gd` and `test_requests.gd`.
- [ ] **Step 2:** Run `test_story_whole.gd` → verify FAIL on legacy lore hits.
- [ ] **Step 3:** Rewrite all 16 areas in `Story.PEOPLE` (remove `bell_lv`, `sena_fort`, `grave_*`, `helmet`; align `trav_*`/`gord`/`clue_*` with Task 6; align `mv_2` `spirit` & `mv_4` `sign_fort` with `忘却の古砦` & `黒騎士の割れた紋章`; keep post-clear town pre-confession); replace `marta_ring` (`marta_locket` in `lv_3`) & `gord_knight` (`gord_patrol` `DARK_KNIGHT`) and scrub old lore in `requests.gd`; update `journal_panel.gd` (`midpoint`), `trial.gd`, `shrine_mv.gd`, `charms.gd`; update legacy string fixtures in `test_flat_play.gd`, `test_scene_frame.gd`, `test_shop_and_recipes.gd`, `test_bgm.gd`.
- [ ] **Step 4:** Run `test_story.gd`, `test_story_whole.gd`, `test_requests.gd`, `test_flat_play.gd`, `test_scene_frame.gd`, `test_shop_and_recipes.gd`, `test_bgm.gd` → verify PASS, then commit (`feat: rewrite npcs, requests, journal, and remove legacy lore`).

---

### Task 10: Full Regression Suite, Cutscene Framing Audit, & Soak Verification

**Files:** All `tests/test_*.gd`, `tools/scene_audit.gd`, `tools/soak.gd` (fix any discovered issues inline)

- [ ] **Step 1:** Run full import + full GUT suite:
  `& $GODOT --headless --import; & $GODOT --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit`
  Expected: `---- All tests passed! ----` with `0` failures and `0` parse errors.
- [ ] **Step 2:** Run cutscene audit across every scene:
  `& $GODOT --headless --fixed-fps 20 -s tools/scene_audit.gd -- --cut --buried --hidden`
  Expected: Zero off-screen emotes, buried actors, or hidden-speaker errors (fix coordinates and re-run Step 1 & 2 if any appear).
- [ ] **Step 3:** Run soak verification on reworked boss arenas:
  `& $GODOT --headless -s tools/soak.gd -- --area=tw_3; & $GODOT --headless -s tools/soak.gd -- --area=mv_5`
  Expected: Exit code `0` with zero runtime errors.
