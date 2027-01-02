# 『俺は勇者じゃない！』レビュー引き継ぎ資料（Opus 5.6 向け）

2027-01-02 作成。旧タイトル『灯りの瞳』から新タイトル**『俺は勇者じゃない！』**への全面ストーリー改訂を、Opus 5.6 にレビューしてもらうための引き継ぎ文書。

コードや `CLAUDE.md` を読めば分かる基本構成・操作・数値の羅列は省き、**「今回の改訂で何を変え、何を変えていないか」「ユーザーが確定したことと実装側の【提案】の境界」「重点的に見てほしい点」「既知の軽微な残件」**をまとめる。

> **2027-01-02 の追記：** この文書のあと、ユーザーが始まりを遊んで、口調・悪い夢・記憶の残り火・町の襲撃などを決めなおした。食い違う所は `docs/superpowers/specs/2027-01-02-story-revision-design.md` を優先する。

---

## 1. この文書について（対象・正本・検証コマンド）

- **対象リポジトリ / ブランチ:** `main`（ローカル Git リポジトリ）
- **対象コミット範囲:** `1a950fb..d19e527`（17コミット、78ファイル変更 `+4,990 / -4,455`）
  - ベースライン: `1a950fb` (`chore: baseline before story overhaul`)
  - 改訂後 HEAD: `d19e527` (`fix: address final whole-branch review findings`)
- **仕様の正本（読む順）:**
  1. `docs/superpowers/specs/2027-01-01-ore-wa-yuusha-janai-design.md` — **今回のストーリー改訂の確定設計書（最優先）**
  2. `docs/superpowers/plans/2027-01-01-ore-wa-yuusha-janai.md` — 10タスク実装計画・Global Constraints・Review Focus 1〜5
  3. `docs/handoff-antigravity.md` / `docs/design.md` / `CLAUDE.md` — アクション・高低差・カメラ回転・マップ生成などゲーム基盤の設計思想（ストーリー・進行順が食い違う場合は 1. が優先）
- **環境・検証コマンド（Windows PowerShell）:**
  - Godot 4.7.2 コンソール実行ファイル:
    ```powershell
    $GODOT = "C:\Users\miyat\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"
    ```
  - 単体テスト: `& $GODOT --headless -s addons/gut/gut_cmdln.gd -gtest=res://tests/<file>.gd -gexit`
  - 全テスト: `& $GODOT --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit`
  - カットシーン構図監査: `& $GODOT --headless --fixed-fps 20 -s tools/scene_audit.gd -- --cut --buried --hidden`
  - ボス部屋ソーク検証: `& $GODOT --headless -s tools/soak.gd -- --area=tw_3` / `--area=mv_5`
  - マップ再生成（`scripts/areas/*.gd` は直接編集禁止）: `python tools/area_maps/gen.py`
- **現在の検証状態（`main` / `d19e527`）:**
  - 全 GUT テスト: **94スクリプト / 1,185 / 1,185 テスト通過 / 220,729 アサーション / 失敗0**（`exit 0`）
  - `scene_audit.gd -- --cut --buried --hidden`: 見切れ0件・めりこみ0件・話者隠し0件・スクリプトエラー0件（`exit 0`、既知の浮遊 `frame*` 誤検知5件のみ。後述）
  - `soak.gd`: `tw_3` / `mv_5` ともに `exit 0`・ランタイムエラー0件

---

## 2. 今回の改訂の全体像（変更したもの・変えていないもの）

### 改訂のコアコンセプト
- タイトル**『俺は勇者じゃない！』**は、前半では「記憶喪失で自信がない主人公の弱気な否定」に見えるが、中盤で**「主人公は本当に勇者本人ではなく、塔の目『ブライト』によって本物の勇者と魂を入れ替えられた元・闇の騎士だった」**という文字通りの事実へ反転するミスリード作品。
- **アプローチ3（ハイブリッド型二部構成）**で実装:
  - **プロローグ:** はじまりの町の自室ベッドで目覚め（町人5人に囲まれる）、記憶喪失と命を奪う忘却の病を知り、人々を守るため旅立つ。
  - **第1部:** 4地方（`mt`/`gr`/`cs`/`lv`）攻略 → 4地方ボス撃破で `tower_seal` 開門 → 塔 `tw_1`〜`tw_3`（`tw_2` 双子ルクス＆ノクス、`tw_3` **闇の騎士**）。
  - **中盤クライマックス（`tw_3`）:** カメラ裏視点で「左手で右腕の剣を止める（`hold`）」違和感を挟み、撃破時に自らの手で斬り殺した黒鎧の中身こそ本物の勇者だった真実が発覚。本物の勇者の魂が最上階 `tw_4` の目へ吸い上げられ、`tw_3`→`tw_4` に封印扉 `tower_top` が下りる。同時に `Story.REVEAL_FLAG`、`LightMemory.FLAG`（`記憶の残滓視`）、`mist_gate`（霧の谷）が解放され、記憶のかけら7〜12が解読される。
  - **第2部（並行攻略）:**
    1. **4地方の裏調査（完全新規4話）:** `mt_4`/`gr_4`/`lv_4`/`cs_4` で忘却の病・本物の勇者の足跡・目が選別して奪っていた4つの美徳（**勇気**＝山・**慈愛**＝草原・**献身**＝溶岩・**誇り**＝廃城）と元・闇の騎士の加担を追う。
    2. **霧の谷（`mv_1`〜`mv_6`）:** 元・闇の騎士の拠点かつ目の「記憶の廃棄場」。`mv_4` で `黒騎士の割れた紋章` を拾い、`mv_5`（**忘却の古砦**）の最奥で **忘却の番人 クロノ** を撃破。目の真の目的（奪った美徳と本物の勇者の魂を継ぎ接ぎして「完璧な存在」へ生まれ変わること・闇の騎士は捨て駒）が確定。
  - **最終封印解放〜ラスボス（`tw_4` ブライト）と2結末:**
    - 闇の騎士＋クロノ＋4地方調査＋ミナ覚悟イベント（`mina_gate`→`mina_vow`）で `tower_top` 開門。
    - **かけら不足（`<12`）:** 呪いは解け村人は感謝するが、主人公は「俺は勇者なんかじゃなかった……それだけだ」と言い残し静かに去る → 最終戦前のたき火へ自動巻き戻し＆全体マップ（`WorldMapView.fragment_marks()`）に未回収かけらガイド点灯。
    - **かけら全回収（`12/12`）:** 撃破直後に記憶空間で本物の勇者から許され承認される → はじまりの町へ戻り、真実を告げる第一声「……みんな、聞いてくれ。俺は——勇者じゃないんだ。」→ タイトル回収「俺は勇者じゃない！」→ クリア後は告白前の `town` に復帰（`cleared = true` 維持で2周目・ボス再戦・ボスラッシュ解放）。

### コミット一覧（`1a950fb..d19e527`）

| コミット | 内容 | 主な対象ファイル |
|---|---|---|
| `9b968a1` | Task 1: タイトル・ボス表示名・アイテム・キー設定・実績刷新 | `project.godot`, `title_menu.gd`, `boss_kind.gd`, `item_catalog.gd`, `key_binds.gd`, `settings_panel.gd`, `achievements.gd` |
| `4b49dd2`, `7de0cec` | Task 2: `tw_3` テラス広場化＆`mv_5` 忘却の古砦化、`tower_top` 門追加、旧村跡削除、`tw_3` `star_shard` 復元 | `tools/area_maps/gen.py`, `scripts/areas/{tw_3,tw_4,mv_5}.gd`, `field.gd`, `field_story.gd`（削除: `village_places.gd`, `field_village.gd`, `test_village_ruin.gd`） |
| `848483d`, `e2b9f39` | Task 3: アプローチ3進行門・旧セーブ移行・32キー `Story.flags`・`記憶の残滓視` UI | `run_state.gd`, `story.gd`, `light_memory.gd`, `field_light.gd`, `field.gd`, `field_story.gd` |
| `b30d73d`, `4695bbd` | Task 4: `bedroom` 舞台・ベッド目覚め導入・たき火回想5本（`recall:1` 整合修正含む） | `scene_sets.gd`, `story_opening.gd`, `story_recall.gd`, `story_scenes.gd`, `field_scenes.gd` |
| `a04348b`, `2d695a2` | Task 5: `tw_3` 闇の騎士戦・非ネタバレ50%抵抗・撃破時即フラグ解放・北口入場時カメラ修正 | `boss.gd`, `story_king.gd`, `story_scenes.gd`, `field_scenes.gd` |
| `b82d537` | Task 6: 旧4話＆`LV_FLAG` 全廃、第2部・4地方完全新規エピソード4話（勇気/慈愛/献身/誇り） | `story_regions.gd`, `story_mountain.gd`, `story_snake.gd`, `story_bell.gd`, `story_castle.gd` |
| `6cd6218`, `b17eb54` | Task 7: 霧の谷の真相・ミナ＆セナ編（`mina_guilt` 発火ガード含む）・目の囁き1〜7・かけら1〜12 | `story_valley.gd`, `story_mina.gd`, `story_scenes.gd`, `field_scenes.gd`, `actor_sprite.gd` |
| `9d14e3a`, `e38a3bd` | Task 8: 旧選択肢撤廃・2結末実装・`RUIN`/`VILLAGE_OLD` 削除・クリア後町チェックポイント更新 | `story_ending.gd`, `scene_sets.gd`, `story_scenes.gd`, `field_scenes.gd`, `field.gd` |
| `07efd08` | Task 9: 全16エリア `Story.PEOPLE` 刷新・`Requests` 刷新・旧設定一掃＆第1部ネタバレ防止テスト | `story.gd`, `requests.gd`, `journal_panel.gd`, `trial.gd`, `shrine_mv.gd`, `charms.gd`, `test_story_whole.gd` |
| `054dfff` | Task 10: 全テスト回帰修正・`scene_audit.gd` カメラ構図微調整・`tw_3`/`mv_5` ソーク検証 | `tools/scene_audit.gd`, `field.gd`, 各種 `story_*.gd`, `test_phantom_field.gd`, `test_story_turns.gd` |
| `d19e527` | 最終レビュー修正ウェーブ: 旧セーブ `LightMemory.FLAG` 移行・第2部誘導文言（セナ/トマ/4記憶完了通知）・試練ボス表示名・`scene_audit.gd` `--hidden` 併用修正 | `run_state.gd`, `field_scenes.gd`, `story.gd`, `field_trial.gd`, `tools/scene_audit.gd`, 各テスト |

### 非ゴール（意図的に変更していない領域）
- 戦闘システム・武器/魔法/技能・装備・敵AI・ステータスバランス。
- 4体の隠しボス（`mt_x`/`gr_x`/`cs_x`/`lv_x`）と5つの祠（`shrine_*`）の本編必須化や難易度調整（任意探索として維持）。
- 既存セーブ互換の土台: `project.godot` の `config/custom_user_dir_name="LanternEye"`、および `BossKind.DATA` の内部キー `"闇の王"` / `"らせん塔の番人"` / `"ブライト"` はそのまま維持（表示時のみ `BossKind.DISPLAY_KIND` で `"闇の騎士"` / `"忘却の番人"` に変換）。
- 新規スプライト・モデルのゼロからの大量追加は行わず、既存アセット（`ActorModels`, `BossModels`, `StoryProps`, `TaleProps`, `FlatMap`）を流用。

---

## 3. ユーザー確定事項 vs 実装側の【提案】・判断事項

レビュー指摘を出す際は、**どちらの区分に触れるか**を意識してほしい。

### ユーザー確定事項（変更提案時は必ず理由と代替案を添えてユーザー確認が必要）
1. **タイトル:** `俺は勇者じゃない！`（主人公目線のミスリード）。
2. **トーンと災厄:** 人の命に関わるシリアスな忘却の病（記憶を奪われ、大切な人→自分の名前→食べ方・呼吸の仕方まで忘れて衰弱死）＋ミステリー調の考察要素。
3. **口調差（伏線）:** 主人公（元・闇の騎士）は少し粗暴でぶっきらぼうな「俺」、本物の勇者は優しく丁寧な「僕・キミ」。
4. **魂入れ替えの首謀者:** 本物の勇者の清廉な魂と記憶を欲した『目（ブライト）』自身が入れ替えを実行。
5. **中盤反転〜第2部:** `tw_3`（塔の最上階前）で本物の勇者入り黒鎧をプレイヤー自らの手で斬り殺して真相が発覚。第2部では罪悪感と葛藤を抱えたまま目の真の目的を追う（前半のボリュームも削らない）。
6. **選択済み構成オプション:**
   - **アプローチ3:** 第1部＝4地方＋塔 `tw_1`〜`tw_3` ／ 第2部＝4地方裏調査＋霧の谷 `mv_1`〜`mv_6` → 塔最上階 `tw_4`。
   - **`1A`:** `tw_3` 上部を平らなテラス広場化、`mv_5` を旧村跡から段差のある「忘却の古砦」へ刷新しクロノを配置。
   - **`2B`:** 4地方の裏調査は旧4話・旧小物・`LV_FLAG`（`show`/`hide`）・旧頼みごと（`marta_ring`/`gord_knight`）を全廃し、完全新規4話へ刷新。
   - **`3-a`:** 旧最終選択肢（「目を壊す／瞳で眠らせる」）を完全撤廃し、かけら不足エンドと真エンドの2結末に一本化。
   - **`3-b ①`:** 真エンド後のクリア後フリーロームは**告白前の `town`** に戻し、告白後の村人の反応は余韻に委ねる（`cleared = true` は保持）。
7. **必須の決定セリフ（そのまま厳守）:**
   - かけら不足エンド: `俺は勇者なんかじゃなかった……それだけだ`（＋巻き戻し＆全体マップ未回収かけらガイド）
   - 真エンド・本物の勇者: `僕がいなくなってから人々を守ってきたのはキミだ。キミだって勇者だよ。`（35文字のためダイアログ幅28文字制限に合わせて句点で改行）
   - 真エンド・町での告白: `……みんな、聞いてくれ。俺は——勇者じゃないんだ。` → タイトル回収 `俺は勇者じゃない！`
8. **旧設定NGワードの完全排除（プレイヤー向け文字列）:** `灯りの瞳`, `灯りの村`, `ガルド`, `母 リナ`, `父 ダン`, `対のお守り`, `こころ灯り`, `おもかげ灯し`, `目を 壊す`, `瞳で 眠らせ`（`tests/test_story_whole.gd` で全スクリプト自動監視済み）。

### 実装側の【提案】・判断事項（改善案を歓迎）
- サブタイトル `― I Am Not the Hero! ―`、表示名 `闇の騎士` / `忘却の番人 クロノ` / `記憶の残滓視` / `記憶の断片` / `黒騎士の割れた紋章` / `黒騎士の紋章` / `記憶石` / `勇者の杯`。
- 目の真の目的の具体設定（「4つの美徳〔勇気・慈愛・献身・誇り〕と本物の勇者の魂を継ぎ接ぎして『完璧な存在』へ生まれ変わる」「闇の騎士は用済みの捨て駒」）。
- 50% HP 演出を非ネタバレ抵抗演出（`FieldScenes.king_struggle`）へ置換し、砕けた黒鎧からの記憶演出をカットシーン専用にして12個の `PHANTOM_REWARDS` 宝箱と分離した設計。
- `tw_3` 北側へのたき火設置と `star_shard`×1 配置、`mv_5` 忘却の古砦の段差・柱・3拾得物の配置。
- たき火回想5本、かけら12個、目の囁き7本、4地方新規4話、全16エリアのNPC会話、頼みごと（`marta_locket` / `gord_patrol`）の具体テキスト。

---

## 4. Opus 5.6 に重点的にレビューしてほしいポイント（優先度順）

### 1. 物語の説得力・伏線の効き方・日本語の質（最重要）
- **ミスリードと伏線のバランス:** `StoryOpening`, `StoryRecall`（`recall:1..5`）, `StoryMina`（`mina_ask`/`sena_ask`）, `StoryRegions`（`*_after`）, `StoryScenes`（`voice:1..5`, `frag:1..6`）, `Story.PEOPLE`（第1部）を通し読みして、前半でネタバレしすぎていないか／逆に中盤反転後に振り返って「ちゃんと伏線だった」と腑に落ちるか。
- **キャラクター口調と感情曲線:**
  - 主人公の「俺」口調が粗暴すぎず、かつ本物の勇者の「僕・キミ」との対比が際立っているか。
  - 中盤（`tw_3` で本物の勇者を斬る）→ 第2部（`mina_guilt` や町の会話での罪悪感と葛藤）→ 霧の谷（`valley_truth`）→ `mina_gate`/`mina_vow` → 真エンド（本物の勇者からの許し → 告白タイトル回収）の感情の流れに唐突さやテンポの悪さがないか。
- **4地方の新規4話（`story_mountain/snake/bell/castle.gd`）の出来栄え:** 旧4話を廃してゼロから書いた部分。各話の独立したドラマ性と「美徳選別＋闇の騎士の加担」の収束が機能しているか、テキストのくどさ・重複・不自然な日本語がないか。
- **ダイアログ枠と読みやすさ:** 640×360（ゲーム内座標 320×180）・10px/12px ドット絵フォント前提で、改行位置や分かち書き・漢字比率に違和感がないか（上限: `Story.PEOPLE` ≤3行・≤28文字/行、`StoryRegions.LINES` ≤3行・≤20文字/行、`StoryScenes` `say` ≤3行）。

### 2. 進行状態遷移・セーブ互換・エッジケース（Review Focus 1〜5）
以下はすでにテストで押さえているが、見落とし経路や競合状態がないか別の目で確認してほしい:
1. **中盤ソフトロック耐性:** `tw_3` 闇の騎士を一撃撃破／`king_reveal` を即スキップ／直後に終了した場合でも `REVEAL_FLAG`・`LightMemory.FLAG`・`mist_gate`・かけら7〜12解読・オートセーブが確実に成立するか（`field.gd:702-705`, `field_scenes.gd:302-310`）。
2. **旧『灯りの瞳』セーブ移行互換:** `RunState.load_dict()`（`run_state.gd:435-455`）および `field.gd:_sync_saved_bonfires()` で、旧セーブ（`garde_known`, `ending`, `lv_gate`, `cleared && bad_end`, 旧 `mv_5` 範囲外チェックポイント等）を読み込んだ際に詰みやクラッシュが起きないか。
3. **かけら不足エンド → 巻き戻し → 真エンド往復:** 11/12 撃破 → `bad_end` → `FieldStory.after_bad_end()` → `WorldMapView.fragment_marks()` → 12個目回収 → 再撃破 → `true_end` の導線。
4. **第1部ネタバレ漏れ:** 中盤前の NPC 会話・世間話・ボス名・たき火回想・かけらプレビュー・アイテム説明・記録画面・試練の階段などで正体や旧設定が漏れないか（内部キー `"闇の王"` / `"らせん塔の番人"` の生表示漏れがないかも要確認）。
5. **クリア後プレイと2周目:** `true_end` 後の告白前 `town` 復帰（たき火チェックポイント先行更新によるクリア通知保護含む）および `RunState.start_cycle()` でのストーリーフラグ・門リセットとかけら12個保持。

### 3. `tw_3` / `mv_5` のマップ構造とカットシーン演出
- `tools/area_maps/gen.py` の `make_tw_3` / `center_tw_3` と `make_mv_5` / `fort_mv_5` に、地形の遊びにくさ・視認性・クロノの段差移動（`BossPosts`/`BossHigh`）の引っかかりがないか。
- `bedroom` 舞台・`tw_3` 北口入場時の `king_intro`・`king_reveal`・`valley_truth`・`bad_end` / `true_end` のカメラワークやテンポ。

### 4. 保守性・コード品質
- 今回の改訂で追加・変更されたコードに、将来の保守を妨げる重複・死んだコード・脆い前提がないか。

---

## 5. 既知の軽微な課題（先送り済み Minor 一覧）

以下は内部の最終全体レビューで既に把握・トリアージ済み（重大な不具合ではないため今回は据え置き）。Opus 5.6 側で「これも直すべき」と判断したものがあれば優先度付きで挙げてほしいが、未把握の新規課題の発見を優先してほしい。

### テキスト・物語の細部（Minor）
- `scripts/rules/story.gd:558`: 霧見の宿場トマの `midpoint` 台詞（「奥の古い砦のあたりに、まだ重い気配が残っているよ」）はクロノ撃破前には正確だが、トマに `chrono` 専用分岐がないためクロノ撃破後〜クリア前まで少し古くなる。
- `scripts/rules/story.gd:59`: `TRUE_ENDING[7]` が「村のみんなに」となっており、`TRUE_ENDING[9]` や本編の「はじまりの町／町のみんな」と微差がある。
- `scripts/rules/story.gd:593`: 宿場ピピの `chat[0]` が霧の谷の奥を「おしろのあと」と呼んでおり、「とりでのあと」の方が `忘却の古砦` と整合する。
- `scripts/rules/story.gd:262,283`: 町のセナの `resolved` / `chat_resolved` 分岐は、`unless: ["tower_wait"]` により塔最上階解放後〜クリア前は町にセナが出ないため通常プレイでは到達しない。
- `scripts/rules/story.gd:343,346`: 町のばあちゃんの `chat[1]` と `chat[4]` で昔の塔の話題が重複気味。
- `scripts/rules/story_opening.gd:65,75`: バルド村長の二人称がプロローグ前半「お前さん」→後半「あなた」に揺れている。
- `scripts/rules/story_king.gd:152` & `103,169-171`: 目の回想台詞が少し即時回収っぽく読める点、`Story.BOSS_BEATS[DARK_KING][3]` を直接参照せずインライン記述している点。
- `scripts/rules/story_mountain.gd:44` & `scripts/rules/story_castle.gd:41`: 両地方で「……そう、信じていた。」の締め文言が重複。
- `scripts/rules/story_bell.gd:44,53` vs `hidden()`: 「全員逃がした」と「縁に倒れた老人（`lv_fallen`）」の整合（`lv_t1` とは一致するが初見でやや紛らわしい）。
- `scripts/rules/story_valley.gd:39,97-105`: `hero_next` が4地方調査済み前提の語感になっている点、stage 2 に `"dark": true` がなく `fade 1.0` が 0.6 秒の無演出ウェイトになっている点。
- `scripts/rules/requests.gd:34`: `sena_ledge` 完了台詞「昔の 相棒の 兵法書だ」に旧ガルド設定の名残の語感がある（NGワードはなし）。

### コード・ツール・マップの細部（Minor）
- `scripts/rules/story_scenes.gd:51-53,64` / `scripts/game/field_scenes.gd:45-47,171-175` / `scripts/rules/story.gd:725`: 未使用の `on_spot()` スタブ、`KING_NEAR`、`helmet` 検索、`MEET_BY_KEY["mina"]` の死んだキー `"awake"` / `"dark_king"`、`Story.is_object()` の `"bell_tilted"`。
- `scripts/game/field_scenes.gd:123`: たき火通知が2行とも「たき火」を繰り返している。
- `scripts/game/field_scenes.gd:322-333`: `king_struggle()` が 0.7 秒ホールド開始と同時に `then.call()`（狼召喚）を呼ぶ。
- `scripts/game/field.gd:3309-3311`: デバッグ引数 `--ending=true_end` が `e == "true"` 判定のため `bad_end` へ流れる。
- `scripts/rules/story_ending.gd:23-28`: `steps()` が `id != "bad_end"` をすべて `_true_end()` にフォールバックする。
- `scripts/rules/story_recall.gd:31-35`: `StoryRecall.NAMES` に未使用スピーカーキーが残存。
- `scripts/rules/story_regions.gd:122`: `echo_stage()` にも `unseen` 暗転矩形が掛かる。
- `scripts/rules/story_snake.gd:138` & `scripts/rules/story_bell.gd:141`: 美徳の光 `flow` の始点がキャラではなく小物（`wrap`/`rope`）になっている（`mt`/`cs` はキャラ始点）。
- `scripts/areas/tw_3.gd:52-77`: `gen.py` の幅拡張処理によりテラス西側の柱が2列（`II`）、東側が1列（`I`）と非対称、たき火横に1列の素床あり（歩行・戦闘には支障なし）。
- `tools/scene_audit.gd:149`: 既存の `covered_px()` が `a.float_px` を差し引かないため、高さ3の輪の上で `float_px = 8〜16` 浮遊する `bad_end` / `true_end` の `frame*` 小物に対して5件の `かくれた:` 誤検知が出る。
- `tools/soak.gd:358-365` / `scripts/game/field_story.gd:221`: 既存の `mv_5` ソークで `load_game` 時の `hint_sign:*` 書き込みにより `NG={ "保存": 1 }` が1件記録される（終了コードは `0`）。
- テスト改善余地: `test_after_clear.gd`（`journal_rows` の新表示名の正方向アサート）、`test_fort_and_tower_arenas.gd`（`clear_fog` のフェード検証・非矩形判定）、`test_story_opening.gd`/`test_story_recall.gd`（`walk` 先座標検証）、`test_story_ending.gd`（`_update_switch()` 経由の `_bad_end_notice` 検証）、`test_phantom_field.gd:85`（旧テスト名整理）、`test_flat_play.gd:122`（`mt_memory` スキップ時の 1516 orphans）。

---

## 6. まだ実機で確かめていない所

- **Godot エディタ上での通しプレイ確認:** すべてヘッドレス GUT・`scene_audit.gd`・`soak.gd` での自動検証まで。1920×1080 実画面でのテキスト視認性・演出の「間」・BGM/SE 切替の気持ちよさ・`tw_3` 闇の騎士戦と `mv_5` 忘却の古砦クロノ戦の手触りは未実機確認。
- **ゲームパッド実機操作:** 未確認（従来から継続）。

---

## 7. レビューと修正提案時のお願い

- やり取りは**日本語**で、専門用語はできるだけ分かりやすく書いてほしい。
- 指摘ごとに**「3章のユーザー確定事項に触れるか」**を明記し、触れるものはユーザーが判断できるよう**おすすめ案1つと理由**を添えてほしい。
- コード修正を行う場合のプロジェクト規約（`CLAUDE.md` 準拠）:
  - 地図（`scripts/areas/*.gd`）は手編集禁止。必ず `tools/area_maps/gen.py` を直して `python tools/area_maps/gen.py` で再生成する。
  - ルール変更は `scripts/rules/` に書き、先に失敗する GUT テストを書いてから実装する（TDD）。
  - コメント・コミットメッセージは日本語、UI テキストは `UiText`（10px / 12px）。
  - 修正後は全テスト（`-gdir=res://tests -gexit`）と `scene_audit.gd -- --cut --buried --hidden` の通過を確認する。
