# Comprehensive Overhaul Implementation Plan

> **For agentic workers:** Implementation proceeds phase-by-phase with GUT verification on Godot 4.7.2 (`Godot_v4.7.2-stable_win64_console.exe`).

**Goal:** Implement Serpent rendering & visibility fixes, Hook delivery via Sena, removal of regional simple-gimmick ★3 gear in favor of rare items, boss-tier material crafting progression (★2 until Boss 1, ★5 after Boss 4) + stat rebalance, categorized Inventory & UI, all UI review fixes, and all 8 height/camera-rotation combat & gimmick enhancements without adding any new bosses.

**Architecture:** Pure game logic stays in `scripts/rules/` (`RefCounted`) with failing-first/updated GUT unit tests in `tests/`. Map changes live solely in `tools/area_maps/gen.py` regenerated into `scripts/areas/*.gd`. Visuals and UI remain thin layers in `scripts/game/` and `scripts/render/`.

## Global Constraints
- 1 cell = 16px, 1 height level = 8px, internal resolution = 320x180 (2x PixelScale -> 640x360).
- Never add a new boss (`BossKind.DATA` stays 12 bosses).
- Crafting gates must work via material availability / drop progression rather than hard-locking recipes.
- No chest-only equipment (`test_item_catalog.gd`); every gimmick kind used >= 2 times and hinted in `Story.GIMMICK_HINTS` (`<= 3` lines, `<= 28` chars/line).

---

## Phases
1. **Baseline & Parse Fix**: Fix Godot 4.7 Variant inference in `world_map.gd` / `field.gd` and verify full baseline GUT pass.
2. **Serpent Fixes**: Set proper `sort_radius` (`22.0`) & multi-ring `sort_depth` sampling in `StackSprite`, move walkable `tallgrass` off `DECO_BIAS` so tall entities never clip under ground/grass, widen `Boss.SNAKE_VIEW` from `0.7` to `1.1`.
3. **Sena Hook & Regional Rewards**: Move `hook` from `Shop.STOCK["tool"]` to Sena dialogue grant (`FieldStory` + `Story`), add `skill_book` & `elixir` valuable tools, replace `gr_4`/`cs_1`/`lv_3` ★3 pocket gear in `gen.py`.
4. **Tier Progression & Balance**: Add `refined_shard` (Lv3+) for ★3 crafting, unify `霧の谷` base level to `2`, set `ancient_crystal` + rare `star_shard` drops at `Lv6+` (exact 4-boss milestone), gate Shop/Loot ★3 drops before Boss 1, and rebalance `Equipment`/`PlayerStats`/`BossKind`/`BossGuard`.
5. **Categorized Inventory**: Add explicit category APIs & save-compatible buckets in `ItemCatalog` / `Inventory`, add category filter tabs + interactive selection in `InventoryMenu` ITEMS page.
6. **Height/Rotation Gimmicks & Combat (8 Items + Quality)**:
   - ① Destructible cliff-support (`PILLAR` / collapse) dropping & stunning elevated enemies
   - ② High-ground attack bonus (2+ level Falling Slash / Iron Ball breaks shields & 2x BossGuard break + knock wave)
   - ③ Counterweight `SEESAW` plate lift + `DRAIN` sluice lever lowering water/lava levels
   - ④ Non-lethal 2-tier combat arenas with climb-back routes & Hook ledges
   - ⑤ Camera-180° north blind-spot alcoves behind tall cliffs
   - ⑥ Twin-rune aligned `PhantomBridge` illusion crossings
   - ⑦ Camera-gaze statues (`GAZE`) requiring camera rotation to break sightline / flank
   - ⑧ Region-by-region rotation-to-height combo spots + weak-weapon `"弱点！"` feedback + Hook combo expose + occlusion silhouettes for enemies/objects + post-death storage reminder
7. **UI Review Fixes**: `DialogueBox` choice hit-testing & full-screen double-Esc confirm & wider right-aligned hint; `InventoryMenu` `_backdrop`, Esc hierarchy from controls, HBox tabs, all-arrow count, screen-safe window size; `ShopMenu` non-overlapping tooltip, `WORD_SMART`, `%dG`, dynamic key hint; `StorageMenu` & `TravelMenu` dynamic keys & wording; `SettingsPanel` vertical breathing room; `WorldMapView` `"白：墓石"` legend & compact layout; `HUD` bottom count margin & currency unity; `TitleMenu` `1〜3` hint.
8. **Full Verification**: Regenerate areas (`gen.py`), run `balance_report.gd`, run entire GUT suite (`tests/`).
