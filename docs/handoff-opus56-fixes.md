# 『俺は勇者じゃない！』レビュー指摘まとめ・修正引き継ぎ資料（Opus 5.6 向け）

2027-01-02 作成。`docs/handoff-opus56.md` に基づくレビューで見つかった課題（Opus 5.6 指摘3件＋追加レビュー指摘10件）を、Opus 5.6 側で一括検討・修正できるように整理した引き継ぎ文書。

- **ベースコミット:** `main` / `6dc8b4d`（前段の全面改訂は `1a950fb..d19e527`）
- **参照すべき正本:**
  - `docs/handoff-opus56.md`（改訂全体像・ユーザー確定事項・検証コマンド・プロジェクト規約）
  - `docs/superpowers/specs/2027-01-01-ore-wa-yuusha-janai-design.md`（確定設計書）

> **注意（ユーザー確定事項の厳守）:**
> 以下の修正案はいずれも `docs/handoff-opus56.md` 3章のユーザー確定事項（タイトル、忘却の病、俺 vs 僕・キミの口調差、目の魂入れ替え、アプローチ3、`1A`/`2B`/`3-a`/`3-b ①`、必須決定セリフ3点、旧設定NGワード排除）を壊さない範囲で設計している。もし修正の過程で確定事項に触れる変更が必要になった場合は、実装前にユーザーへ確認すること。

> **状態（2027-01-02）：** A-1〜A-3 と B-1〜B-10 は、すべて直した。直し方とテストは `docs/superpowers/specs/2027-01-02-story-review-fixes.md` の1〜3章・9章。下の行番号は、直す前のもの。

---

## A. Opus 5.6 が既に指摘した3件（参照用）

1. **A-1. たき火の回想で、正体が第1部のうちに分かってしまう**
   - 主対象: `scripts/rules/story_recall.gd`, `scripts/game/field_scenes.gd`（`StoryRecall.NOTICE` / `play_recall`）
   - 方針: 第1部で再生されうるたき火回想は「口調・視線・戦いの慣れへの違和感」止まりにし、黒鎧・魂入れ替え・自分が闇の騎士だった直接描写は中盤反転（`midpoint`）後のみ解放、または表現を差し替える。
2. **A-2. ボスを倒した直後にやめると、真相や真エンドの場面が二度と流れない（実機確認済み）**
   - 主対象: `scripts/game/field.gd`（`_on_boss_part_died`, `autosave`, `load_game`）, `scripts/game/field_scenes.gd`（`queue_boss`, `start_queued`）, `scripts/rules/run_state.gd`
   - 原因の核心: 撃破直後に `run.on_boss_killed()`＋`autosave()` が走り、カットシーンは `_story_queue` の 2.0〜3.0 秒後に開始されるため、その間に終了すると「ボス撃破済み・場面未再生」のまま保存される。
   - 方針: `king_reveal` / `valley_truth` / `true_end` / `bad_end` 等の重要シーンは「撃破済みだが `scene:*`（または `TRUE_END_FLAG`）未完了」の状態をロード時・エリア復帰時に検知して確実に再生するか、重要シーン完了まで進行確定・保存タイミングを制御する（下記の **B-1** と一体で設計すること）。
3. **A-3. 目の本当の目的が、第2部の始まりで明かされている**
   - 主対象: `scripts/rules/story.gd`（`BRIGHT_VOICE[5]` 等）, `scripts/rules/story_king.gd`（`reveal`）, `scripts/rules/story_valley.gd`（`truth`）, `scripts/rules/story_mountain.gd` / `story_snake.gd` / `story_bell.gd` / `story_castle.gd`
   - 方針: `tw_3` の中盤反転時は「自分が闇の騎士で、目が魂を入れ替えた」事実までにとどめ、目の真の目的（「4つの美徳と勇者の魂を継ぎ接ぎして完璧な存在へ生まれ変わる」）は第2部の4地方調査〜霧の谷（`mv_5` 忘却の古砦・クロノ撃破）で段階的に明かされる構成へ調整する。

---

## B. 追加レビューで見つかった10件（新規引き継ぎ対象）

### 🔴 致命的（実績・踏破・セーブが壊れる）

#### B-1. バッドエンド（かけら12未満）でブライトを倒した直後〜演出中に、クリア実績・踏破報酬が誤解除され、終了すると「真エンドクリア済み」に化ける
- **該当箇所:**
  - `scripts/rules/run_state.gd:168-175`（`on_boss_killed("ブライト")` が常に `cleared = true` を設定）
  - `scripts/rules/run_state.gd:447-448`（ロード時の旧セーブ移行: `if cleared and not flags.has(Story.TRUE_END_FLAG): flags[Story.TRUE_END_FLAG] = true`）
  - `scripts/game/field.gd:683-706`（`_on_boss_part_died`）
  - `scripts/game/field.gd:1443-1450`（`_process` 中で `FieldAfter.step(self, delta)` を毎フレーム実行）
  - `scripts/game/field.gd:3752-3765`（ポーズからタイトル/終了、`NOTIFICATION_WM_CLOSE_REQUEST` が無条件に `autosave()` を実行）
  - `scripts/game/field_scenes.gd:298-301`（`@bad_end` 開始まで `3.0` 秒待機）
  - `scripts/game/field_after.gd:157-175`（1秒ごとに `FieldStars.claim(f)` と `achievements.check(f.run)` → `save_file()` / `SteamBridge.unlock()` を実行）
  - `scripts/rules/achievements.gd:90-91`（`CLEAR` が `run.cleared` のみ参照）
- **再現と被害:**
  1. かけら12未満でブライトを倒すと、`@bad_end` が始まる前の3秒待ち中に `FieldAfter.step()` が走り、**`CLEAR` 実績『俺は勇者じゃない！』が `user://achievements.json` と Steam に恒久解除**される。
  2. 同じ3秒間に神秘の塔の他要素を終えていれば、`Completion.claim()` も発火し、**「神秘の塔 100%踏破」報酬と実績もバッドエンドで恒久取得**される。
  3. さらに、3秒待ち中または `bad_end` 再生中にウィンドウの×ボタンやポーズメニューで終了すると、`field.gd:3752-3765` の `autosave()` が `after_bad_end()` 実行前に走り、`cleared = true`・ブライト撃破済みで保存される。次回ロード時に `run_state.gd:447-448` が `TRUE_END_FLAG = true` を自動付与するため、**かけら未回収のまま恒久的な「真エンドクリア済み」セーブに化ける**。
- **修正方針（A-2 と統合設計）:**
  - バッドエンド経路（`not Story.true_route(fl)`）では `cleared = true` を立てず、可能なら `_bosses["ブライト"]` の確定自体を真エンド完了後（または保留状態）にする。
  - `Achievements.met("CLEAR", run)` および `RunState.can_start_cycle()` は `run.cleared and bool(run.flags.get(Story.TRUE_END_FLAG, false))` を要求する（旧セーブ移行は `run.flags` に `Story.BAD_END_FLAG` がなく新バージョン印もない旧セーブに限定する等、安全に判定）。
  - 3秒待ち中（`_story_queue` に終了系・重要シーンが入っている間）およびカットシーン再生中は `FieldAfter.step()` の実績・踏破判定を止める。
  - バッドエンド中に終了された場合でも、次回ロード時にブライト未撃破状態（＋必要なら `BAD_END_FLAG` の案内）へ安全に復帰するテストを追加する。

---

### 🟠 重要（ネタバレ漏れ・進行導線・イベントの不整合）

#### B-2. たき火回想以外にも、第1部のうちに正体・魂入れ替えのネタバレが漏れている箇所が3つある
- **該当箇所:**
  1. **かけら #6**（`scripts/rules/story.gd:136`, `scripts/rules/story.gd:148-153`）: 12個中10個のかけらが第1部エリアにあるため、闇の騎士戦前に6個目を拾うことは普通に起きる。しかし #6 は `DARK_FRAGS` の対象外で第1部からそのまま読めてしまい、「最上階の扉の前で、黒い鎧と向かい合った。……眩い光が……僕の体を、引き裂いた。」と**入れ替えの瞬間が丸見え**。
  2. **かけら #9〜#10 のノイズ文**（`scripts/rules/story.gd:164-167`）: 第1部で9〜10個目を拾ったときに出るノイズ文自体が「白い光と、黒鎧の軋む音」「塔の外へ放り出される」と答えをほぼ語っている。
  3. **双子撃破後のブライトの声 `voice:5`**（`scripts/rules/story.gd:83`）: 闇の騎士（`tw_3`）の直前（`tw_2`）で「器と中身が噛み合っていない。お前が握るその剣も、お前のものではないかもしれないぞ。」と入れ替え構造を直接言い当ててしまう。
- **修正方針:**
  - #6 は第1部で読めても問題ない「最上階手前で異様な光に包まれた記憶（黒鎧・体を引き裂く等はぼかす）」へ改稿するか、`DARK_FRAGS` の開始を #6 に繰り上げる（#6 改稿なら1〜6が本物の勇者の第1部記憶という構造を保てる）。
  - #9〜#10 の `DARK_FRAGS` ノイズ文は「強い光と金属の音」「冷たい風の気配」程度に抽象化する。
  - `BRIGHT_VOICE[4]`（`voice:5`）は「鏡に映るお前の構えは、昔の勇者とは違うな」程度の違和感に留める。

#### B-3. 記憶のかけら #11・#12 の話し手表示が「闇の騎士の記憶」と誤表記されている
- **該当箇所:** `scripts/rules/story.gd:142-143`, `scripts/rules/story.gd:170-175`
- **内容:** `FRAGMENTS[10]`（#11）と `FRAGMENTS[11]`（#12）は、黒鎧の中に閉じ込められた**本物の勇者**（「僕・キミ」）の言葉だが、`Story.fragment_voice(n, known)` が `return "本物の勇者の記憶" if n <= 6 else "闇の騎士の記憶"` となっており、カットシーンでも記録画面でも「闇の騎士の記憶」と表示される。
- **修正方針:** `return "本物の勇者の記憶" if (n <= 6 or n >= 11) else "闇の騎士の記憶"` に修正し、単体テストを追加する。

#### B-4. `mina_gate`（塔の門前のミナ）が `mina_vow` 後も消えず、話しかけると直前の台詞を繰り返す
- **該当箇所:** `scripts/game/field_scenes.gd:204-208`, `scripts/game/field_scenes.gd:220-228`, `scripts/rules/story.gd:381-383`
- **内容:** `mina_gate` → `mina_vow` 完了時に `LightMemory.RESOLVE = true` になるが、`after_mina()` が `remove_person(f, "mina_gate")` を呼ばないため、町を出る前にもう一度話しかけると「待って！ ……最上階へ、行くんだね。」が再び再生される。
- **修正方針:** `mina_vow` 完了時に `remove_person(f, "mina_gate")` を呼ぶ（または `mina_gate` に `resolved` 用の短い見送り台詞を追加して再演を防ぐ）。

#### B-5. 第2部の導線・攻略順序による食い違い（5か所）
1. **`tw_1` の `sena_tower` がほぼ確実にスキップされる**（`scripts/rules/story.gd:507-513`）
   - `tw_3` にたき火があるため、多くのプレイヤーは `mina_vow` 後やバッドエンド復帰後にそのまま `tw_3` へワープし、`tw_1` を通らない。結果、`sena_tower` の見送りやバッドエンド後の励ましを見落とす。
   - 修正案: セナの見送り・バッドエンド後の励ましを町（`town` のセナ）か `tw_3` 側に寄せる、あるいは `mina_vow` 直後の導線と整合させる。
2. **記憶の残滓視（Gキー）の誘導先が第2部後半で途切れる**（`scripts/game/field_light.gd:83-89`）
   - 4地方の断片を見終えると、まだ `mv_5`（クロノ）未撃破や `mina_gate`（`town`）未会話であっても、誘導先が即座に未回収の「記憶のかけら」へ飛んでしまい、最上階解放に必要な次の目的地へ案内されない。
   - 修正案: `FieldLight.target(f)` の優先順位を **①未見の4地方断片 → ②クロノ未撃破なら `mv_5`（霧の谷・忘却の古砦） → ③未決意なら `town`（塔の門前のミナ） → ④最上階解放済みで未クリアなら未回収かけら（または `tw_4`）** にする。
3. **`StoryValley`（クロノ撃破後）が「4地方の断片を先に終えた」前提の台詞になっている**（`scripts/rules/story_valley.gd:39`）
   - 霧の谷を先に攻略した場合でも「4つの記憶の断片と、この真実を胸に――塔の門へ戻るか。」と言ってしまう。
   - 修正案: `LightMemory.all_seen(run.flags)` の有無で末尾台詞を出し分ける（未完了なら「残る地方の記憶の断片も確かめなければ」等）、または順序非依存の表現にする。
4. **`trav_cs`（廃城の旅人）がゴードへ伝える前から「灯りが消えた」と喋る**（`scripts/rules/story.gd:472-485`, `scripts/rules/story_castle.gd:235`）
   - `mem_cs` フラグは `cs_4` の断片を見た時点で立つが、ランプを消すのは宿場のゴードとの `cs_truth`。`cs_4` → `cs_2` を通って帰るだけで、まだゴードと話していないのに「城の奥の灯り、ようやく静かに消えたんだな」「ゴードさんが花を植えに行くって言ってた」と時系列が逆転する。
   - 修正案: `trav_cs` の「灯りが消えた」分岐・世間話は `scene:cs_truth` 完了フラグ（例: `told_cs`）を条件にし、`mem_cs` だけの間は「ゴードさんに伝えてやってくれ」等の未報告台詞にする。
5. **`tw_1` の `trav_tw` に `midpoint` 分岐がない**（`scripts/rules/story.gd:516-520`）
   - 闇の騎士撃破後も最上階解放まで「最上階の手前のテラスには、黒い鎧の騎士がいるらしい」と生存中のように話す。
   - 修正案: `["midpoint", [...]]` 分岐を追加する。

---

### 🟡 演出・テキスト・細部の磨き込み

#### B-6. 同じ「はじまりの町」のカットシーン舞台がプロローグとエンディングで別物
- **該当箇所:** `scripts/rules/story_opening.gd:147`（`"set": "hamlet"`） vs `scripts/rules/story_ending.gd:100,211`（`"set": "village"`）
- **修正方針:** 同じ町の対比が伝わるようにセットを統一する（`scene_audit.gd -- --cut --buried --hidden` で構図が崩れないことも確認）。

#### B-7. 町の通常会話とミナ／セナ専用イベントの文面重複
- **該当箇所:**
  - `scripts/rules/story.gd:362` vs `scripts/rules/story_mina.gd:30`（「前はもっと柔らかく『僕』って言ってたのに……今の『俺』、少し荒っぽいかも。」がほぼ同一）
  - `scripts/rules/story.gd:358` vs `scripts/rules/story_mina.gd:53-54`（`midpoint` と `mina_guilt`）
  - `scripts/rules/story.gd:268` vs `scripts/rules/story_mina.gd:44`（セナ世間話と `sena_ask:2`）
- **修正方針:** 通常会話側は簡潔な日常会話・別の気づきに書き分け、専用イベントでの伏線が新鮮に響くようにする。

#### B-8. ブライトの一人称の揺れ
- **該当箇所:** `scripts/rules/story_scenes.gd:39`（「俺」）、`scripts/rules/story.gd:84`（「俺」） vs `scripts/rules/story_king.gd:152`（「この目」）
- **修正方針:** 主人公の象徴的な「俺」と被らないよう、ブライトの一人称を「私」または「この目」に統一する。

#### B-9. 真エンド・回想の「本物の勇者」がプレイヤーの現在防具をそのまま着てしまう
- **該当箇所:** `scripts/game/cutscene.gd:598`, `scripts/rules/story_ending.gd:180`
- **内容:** `_spawn()` が `look == "hero"` に対して無条件にプレイヤーの装備防具を渡すため、真エンドで向き合う `real_hero` や過去回想の `past_hero` まで主人公と全く同じ最新防具姿になる。
- **修正方針:** `if id == "hero" and look == "hero"` のときだけ現在防具を反映し、`real_hero` / `past_hero` は防具なし（初期装い）にする。

#### B-10. 第2部の4断片未完了の間、たき火の近くで G キーを押してもたき火回想が見られない
- **該当箇所:** `scripts/game/field_light.gd:69`, `scripts/game/field_light.gd:78-79`
- **内容:** `awake and not all_seen` の間はたき火付近でも4地方の断片誘導が優先され、たき火回想を見返せない。
- **修正方針:** たき火のそばでは未見のたき火回想がある場合に優先再生する（またはたき火から少し離れたときに誘導を出す）など、第2部前半でもたき火回想がロックされないようにする（A-1 のたき火回想見直しと合わせて調整）。

---

## C. 修正後の必須検証コマンド（Windows PowerShell）

```powershell
$GODOT = "C:\Users\miyat\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"

# 1. 全 GUT テスト（追加する回帰テスト含む）
& $GODOT --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit

# 2. カットシーン構図・見切れ・めりこみ・話者隠し監査
& $GODOT --headless --fixed-fps 20 -s tools/scene_audit.gd -- --cut --buried --hidden

# 3. 該当ボス部屋ソーク検証（マップやボス挙動を触った場合）
& $GODOT --headless -s tools/soak.gd -- --area=tw_3
& $GODOT --headless -s tools/soak.gd -- --area=mv_5
```

### 追加してほしい主な回帰テスト
- **B-1 / A-2:** かけら12未満でブライト撃破 → 3秒待機中の `FieldAfter.step()` で `CLEAR` 実績・`神秘の塔` 踏破が解除されないこと／待機中・`bad_end` 中にセーブ＆リロードしても `TRUE_END_FLAG` や恒久クリアに化けないこと／闇の騎士・クロノ・ブライト撃破直後に終了＆リロードしても重要カットシーンが失われないこと。
- **B-2 / A-1 / A-3:** 第1部で読めるたき火回想・かけら1〜6・ノイズ文7〜12・`voice:1..5` に正体や入れ替え・目の真の目的のネタバレが含まれないこと。
- **B-3:** `Story.fragment_voice(11, true)`・`(12, true)` が `"本物の勇者の記憶"` を返すこと。
- **B-4 / B-5:** `mina_vow` 後の `mina_gate` 処理、`FieldLight.target()` の `mv_5` / `town` 誘導、クロノ先撃破時の `StoryValley` 台詞、`cs_truth` 未実施時の `trav_cs` 台詞。
