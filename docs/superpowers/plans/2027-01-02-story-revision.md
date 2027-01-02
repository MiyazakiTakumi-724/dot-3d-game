# ストーリーの直し 実装計画

**Goal:** `docs/superpowers/specs/2027-01-02-story-revision-design.md` を全部入れる。
**やり方:** この会話の中で順番に（ユーザーが開発を任せているので、計画の承認は待たない）。どのタスクも、先に落ちるテストを書く。

## 全体の決まり

- say は3行まで・1行28字まで。お知らせは2行まで。コメントとコミットは日本語。
- 使わない言葉：〜ねえ・〜みてえ・〜やがる・ひでえ・ったく・くそっ／口調・構え への言及／灯りの瞳などの古い言葉。
- 闇の騎士を倒すまでに見える所に「ブライト」を出さない。

## タスク

1. 始まり：`story_opening.gd`（3部）、`StoryScenes._wake`、セナ・ミナの最初の話。テスト `test_story_opening.gd`・`test_story_whole.gd`。
2. 悪い夢：`story_recall.gd`（`due(flags, region, away)`）、たき火の休み（`FieldScenes.dream`）。テスト `test_story_recall.gd`。
3. 記憶のかけら：言葉・主人公のひとこと（`Story.fragment_thought(n, known)`）・1体目のぬしで必ず手に入る（`Story.LORD_FRAGMENT`・`RunState` の古いセーブの直し）。テスト `test_story.gd`・`test_run_state.gd`。
4. 記憶の残り火をなくす：`light_memory.gd` → `region_memory.gd`（行き先と思い出したかどうかだけ）、`field_light.gd`・G キー・炎の箱を消す。テスト `test_region_memory.gd`・`test_key_binds.gd`。
5. 目標：`story_goal.gd`（`lines(run, area_id, raid)`・`areas(run)`）、HUD と全体マップの印。テスト `test_story_goal.gd`。
6. 日常の話と柵の直し：`story_mina.gd`（ask 1〜3）。テスト `test_mina.gd`。
7. 襲撃：`scripts/rules/town_raid.gd`（起きる条件・魔物の組・守る人の我慢）、`scripts/game/field_raid.gd`、場面 `raid_dinner`・`raid_after`。テスト `test_town_raid.gd`・`test_field_raid.gd`。
8. 2部と終わり：`story_king.gd`・`story_regions.gd` と4つの地方・`story_valley.gd`・`story_ending.gd`・目の声・町と旅人の話。テスト `test_story_*.gd`。
9. お知らせ：`scripts/game/notices.gd`（帯・札・枠）、`notice()` の呼び出しを種類ごとに分ける。テスト `test_notices.gd`。
10. 文字の音：`sfx.gd` の高さ、`Voice`（人ごとの高さ）、会話の箱と場面。テスト `test_voice.gd`。
11. 全テスト・場面の点検・通しの走り・画面の確認・文書・PC への反映。

## 特に確かめること

- 古いセーブ：ぬしを倒したあと・闇の騎士のあと・丘陵のかけらを拾ったあとの、どれでもかけらが12個そろう。襲撃がおかしな所で起きない。
- 襲撃の途中でやめる・やられる・町を出ようとする。
- お知らせが重なったとき、大事な知らせが消えない。
- キーを入れかえていても、案内のキーが合う。
- 場面をとばしても、目標と進み具合が合う。
