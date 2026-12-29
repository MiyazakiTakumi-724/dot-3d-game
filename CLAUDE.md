# CLAUDE.md

sprite stacking（輪切りのドット絵を重ねて3Dに見せる手法）を使った、見下ろしアクションゲーム。Godot 4.7 / GDScript で作り、Steamでのリリースを目指す。開発者は1人で、ゲーム制作は初めて。ユーザーとのやり取りは日本語で行う。

## まず読むもの

1. `docs/design.md`：ゲーム全体の仕様。ここを正とする。【提案】が付いた項目はClaudeの提案で、ユーザーの明確な承認はまだない。
2. `docs/superpowers/specs/2026-12-29-dot-models.md`：主人公・人・敵・ぬし・木・岩を、16の向きから描いたドット絵に作り直した（ユーザーがモックを見て決めた）。いちばん新しい。見た目と動きは、ほかの文書よりこちらが優先。
2. `docs/superpowers/specs/2026-12-29-new-gimmicks.md`：同じ効果の仕掛け（茨・つた・もろい壁・レバー・天秤・水門）を消して、新しい6つ（倒れる大木・跳ね台・重なる門・枯れ草の原・高い池の堤・逃げる小鬼）に入れかえた（消すことと6つはユーザーの決定、数と置き場所は【提案】）。
2. `docs/superpowers/specs/2026-12-29-open-gimmicks.md`：仕掛けの囲い（壁の部屋）40か所をなくし、囲いのない小さな仕掛けに置きかえた（なくすことと仕掛けを残すことはユーザーの決定、形は【提案】）。
2. `docs/superpowers/specs/2026-12-28-wider-areas.md`：戦うエリアを縦横2割弱広げ、敵のまわりを戦える広場にした（広げるのはユーザーの決定、数は【提案】）。町・休憩所・村の跡は前の大きさのまま。
2. `docs/superpowers/specs/2026-12-28-boss-stories.md`：ぬし4体とガルドの、倒したあとの話（いちばん新しい。2026-12-28 にユーザーが承認）。くさりの巨人・母が子を追い出したわけ・鐘の男・毒の麦・お守りで正体を知るガルド。ぬしとガルドの話は、ほかの文書よりこちらが優先。
2. `docs/superpowers/specs/2026-12-27-story-policy.md`：ストーリーの設計方針（2026-12-27 にユーザーが承認）。灯りを受け継ぐと自分のもとの記憶が消えていく・灯りの決まり・灯りの村だけを広げてその跡でガルドと戦う・絵から立体へ変わるときの決まり。ほかのストーリーの文書と食い違う所はこちらが優先。
2. `docs/superpowers/specs/2026-12-26-story-deepening.md`：ストーリーの作りこみ（「見る向きを変えると、本当の姿が見える」を柱に、地方ごとのおもてとうらの話・自分で回す場面・子守歌）。方向と順番はユーザーの決定。2026-12-26 に、はじまりから三つの終わりまで作り直した。ストーリーはこちらが優先。
2. `docs/superpowers/specs/2026-12-26-boss-high-ground.md`：高い所にいるだけで勝てるボスの直し（山なりの技・沈む高台・跳び乗り）と、高い所から低い所への弾は全て当たる決まり。どちらもユーザーの決定。
2. `docs/superpowers/specs/2026-12-24-replay-and-debug.md`：全体のデバッグと、やりこみ要素（試練の階段・二つ名の魔物・鍛え直し・★の挑戦・地方の踏破率・ぬしの連戦）。増やすのはユーザーの決定、中身は【提案】。
2. `docs/superpowers/specs/2026-12-24-dungeons.md`：地方ごとのダンジョン5つ（山の祠・風の祠・古城のからくり蔵・火口の炉・写し身の社）。増やすのはユーザーの決定。
2. `docs/superpowers/specs/2026-12-24-drops-and-selling.md`：敵ごとの素材・作る目標・敵だけの装備・店で売る。死ぬとお金の半分だけが消え、墓石と家の収納はなくした（ユーザーの決定）。下の文書と食い違う所はこちらが優先。
2. `docs/superpowers/specs/2026-12-24-volume-push.md`：足りない点を埋める（町の頼みごと20件・山の祠・山岳だけの敵・周回と再戦と難しい・実績）。英語対応と体験版はリリースの直前まで手を付けない（ユーザーの決定）。下の文書と食い違う所はこちらが優先。
2. `docs/superpowers/specs/2026-12-22-event-scenes.md`：ストーリーを、文字だけでなく人が動くイベントシーンで見せる（34場面。言葉と筋は前のまま）。ストーリーの「見せ方」はこちらが優先。
2. `docs/superpowers/specs/2026-12-23-models-and-motion.md`：模型と動きの作り直し（いまも使っているのは、壁・家・物の輪切りの模型だけ。人・敵・ぬし・木・岩は 2026-12-29 の dot-models）。
2. `docs/superpowers/specs/2026-12-22-height-review.md`：仕様と思想（高低差）に合わせる見直し。敵が段を回りこんで高い所を取り返しに来る、撃つ敵を高い所へ、巨人のもろい足場、らせん塔を登る番人、鉄球のレベルの伸び。下の文書と食い違う所はこちらが優先。
2. `docs/superpowers/specs/2026-11-30-story-and-polish.md`：ストーリーの作り直し（ユーザーが決めた）と、遊んでみての直し（曲・壁・鉄球・ボスの攻撃の絵・数値・宿場の店、
   2026-11-30 のモンスターの感知範囲・村人と主人公の描く順・説明の箱・日本語の見直し）。下の sakurai-review と食い違う所はこちらが優先。
3. `docs/superpowers/specs/2026-11-29-sakurai-review.md`：sakurai スキル（桜井政博さんの原則）でのレビューの直し。ユーザーが「7以外やってみよう」と決めた。
   手ごたえ（ヒットストップ・火花・倒れた敵が飛ぶ・ほめ言葉）、構えは赤・当たりは白、持っていない武器のキー、はじまりを3ページに、丘陵の入口で高さを地形で教える、
   瞳の印から光の粒、キーの割り当てとゲームパッド、レベルの光、敵のふちを赤黒に、ゆれ方を大きさで変える。下の steam-push-1 と食い違う所はこちらが優先。
4. `docs/superpowers/specs/2026-11-26-steam-push-1.md`：独自の開発1（Steamリリースに向けて、ユーザーが「独自に進めて」と任せた）。
   セーブ・タイトル・止める画面・設定の保存、敵を崖から落とす・鉤縄・転がる岩、カメラの向きで現れる幻の橋、ストーリー（闇の王＝ガルド・記憶のかけら・本当の終わり）、
   装飾品・記録のページ、UIのチェック。すべて【提案】。下の tuning-4 と食い違う所はこちらが優先。
5. `docs/superpowers/specs/2026-11-26-tuning-4.md`：遊んでみての直し（4回目）。グラフィックを映像に近づける、たき火から移動、しゃがみの時間と待ち、
   弓だけで勝てないように（ボスの構え・敵の得意不得意・弓を引く間は遅い・離れると詰める）、敵とボスの技を増やす、ストーリー（話す画面・町の人・看板とヒント）、
   新しい地方「霧の谷」（6エリア・狼・黒騎士・ボス「闇の王」）。下の tuning-3 と食い違う所はこちらが優先。
6. `docs/superpowers/specs/2026-11-26-tuning-3.md`：遊んでみての直し（3回目）。効果音75種、高低差を増やしエリアを少し広く四角でない形に、敵とボスを大きく、
   影と光（地面に落ちる長い影・雲の影・暗い地方の明かり・舞うもの）、操作の一覧は設定から、方位はいつも右上、1920×1080、宝箱は F、仕掛けを8種類に。下の tuning-2 と食い違う所はこちらが優先。
7. `docs/superpowers/specs/2026-11-25-tuning-2.md`：遊んでみての直し（2回目）。伸びとダメージの式を下げ、装備のレベル制限をやめて強い敵だけが落とす結晶に、
   たき火のエリアをせまく敵なしに、ほとんどの敵が1段登る、全体マップと画面に方位・出口・門、ボスの技を増やす（巨人と岩窟のぬしは奈落を開ける）。下の balance-pass と食い違う所はこちらが優先。
8. `docs/superpowers/specs/2026-11-25-balance-pass.md`：遊んでみての直し（敵とボスを強く賢く、敵15種・ボス11体、45エリアと地方の印、
   いのちとマナのバー、品物のアイコン、ボスは素材だけ落とし装備にはレベルの制限）。2026-11-25 夜の依頼で、Claudeが決めて実装した。下の設計と食い違う所はこちらが優先。
9. `docs/superpowers/specs/2026-11-25-full-game-design.md`：ゲームを完成まで作る設計（町・せまい30エリア・敵9種・ランク1〜5の品物・素材・作る・ボス9体）。
   ユーザーが「もう指示はしないから完成まで作って、説明しきれなかった部分は自分で補填して」と任せたので、Claudeが決めて実装した（2026-11-25）。
   `docs/superpowers/specs/2026-11-25-world-map-design.md`（大陸の全体の最初の設計）と食い違う所は、こちらが優先。
10. `docs/superpowers/specs/2026-11-24-world-areas-design.md`：試作3「大陸のエリアをつなぐ」の設計（ユーザー承認済み、実装済み）。試作2の設計と食い違う所はこちらが優先。計画は `docs/superpowers/plans/2026-11-24-world-areas.md`。
11. `docs/superpowers/specs/2026-11-23-death-loop-design.md`：試作2「死と取り返しの流れ」の設計（ユーザー承認済み）。墓石は 2026-12-24 になくした。
12. `docs/superpowers/plans/2026-12-01-comprehensive-overhaul.md`：2026-12-01〜04 に Antigravity（別のAI）がユーザーのPCのフォルダで直した計画（実装済み、2026-12-05 に取り込んだ）。すべて【提案】。ただし技能の入れかえ（突き・高所射撃・よじ登り → 弾き返し・走り撃ち・回避ステップ）・攻撃の魔法の待ち時間をなくす・構えと当たりの色を逆にする（構えは白・当たりは赤）、の3つはユーザーが前に決めたことを変えていたので聞いたところ、2026-12-05 にユーザーが「Antigravity の形のままにする」と決めた。上の文書と食い違う所はこちらが優先。
13. 古い計画（完了済み）：`docs/superpowers/plans/` の 2026-11-23・2026-11-24 の試作1・試作2のもの。

## 現状

試作1「鉄球の1ステージ」（`scenes/stage_01.tscn`）は完成している。高さ0〜3の台地と壁があるエリアに敵が3体いて、高い所から鉄球を落として全滅させるとクリアになる。

試作2「死と取り返しの流れ」で、死ぬとたき火から再開し、墓石に鉄球を落として持ち物を取り返す流れを作った。箱庭の島（area_02）は試作3で消した。

試作3「大陸のエリアをつなぐ」（`scenes/field.tscn`、今のメインシーン）を実装した。1つの大陸が4つのエリア（野営地・岩場・丘陵・奥の森）に分かれていて、今いるエリアだけを描く。地面の矢印の先へ歩くと、画面を暗くしてとなりのエリアに切り替わる（シーンは読み込み直さず、`field.gd` の `enter_area` が作り直す。となりのエリアの輪切り画像は、遊んでいる間に1フレーム10msまで少しずつ作っておく）。クリアはなく、遠いエリアほど敵と拾いものが強い。鉄球は手の届く範囲（1.5マス）の、自分より高くない地面の好きな場所に落とす。敵1は段差を登らず、敵2は1段登って近接攻撃する。倒した敵は5分後、別のエリアへ行ってから戻る（死んでも戻らない）。奥の森の門を開けると、野営地への近道になる。ユーザーが遊んで、世界のイメージに合うかを確かめる段階。

地図は手で書かずに、`tools/area_maps/gen.py` で作る（大陸の上の置き方と出口・高さ・崖・木の列・敵・拾いもの・隠しもの。使い方はそこの README）。`scripts/areas/*.gd` は生成物なので、直すときは gen.py を直して作り直す。出口の両側は高さを高い方にそろえ、生け垣の列は経路づくりで削らない。`tests/test_areas_layout.gd` が、出口のつながり・門からの帰り30秒以内・くぼみ・平地の広さ・エリアの大きさ・敵の種類・宝箱だけの装備がないことなどを確かめる。

2026-11-25 に大陸の全体を作った：はじまりの地と、山岳・草原・廃城・溶岩の各5エリア＋隠しボス2エリアと、神秘の塔の4エリア（同じ日の夕方に、町を真ん中にした30エリアへ作り直した）。
地方ごとに地面の見た目が違う（`AreaDef.theme`：grass・mountain（高い所は雪）・lava（黒い土と溶岩）・castle（崩れた石の壁と石畳）・tower（石）・town（家・井戸・石畳））。
武器で開く仕掛け（`Gimmick`。種類は 2026-12-29 の説明が新しい）は寄り道だけにあり、開けたものは `RunState` が覚える。
たき火に近づくと、死んだときに戻る所になる（`RunState.set_checkpoint`・`respawn_cell`）。神秘の塔の封印の門（`RunState.SEAL_DOOR`、町の南西）は4つの地方のボスを倒すと開く。
M キーで全体マップ（`scripts/game/world_map_view.gd`、行ったエリアだけ）。

2026-11-25（夕方）にゲームを完成まで作った（設計は `2026-11-25-full-game-design.md`）：
- 野営地を「はじまりの町」に作り替え（道具屋・武器屋・鍛冶屋・井戸・たき火・家）、エリアをせまくして全部で30エリアに。町のほかのすべてのエリアに敵がいる。
- 品物は `ItemCatalog`：装備（5つの枠 × ランク1〜5、ランク1は1種類で特色なし、ランク5は作るだけ）・素材22種・道具9種・矢4種。持ち物は `Inventory.counts`（id → 数）。
- 最初に持っているのは鉄球だけ。お店（`Shop`、商人のそばで F → `scripts/game/shop_menu.gd`）で買い、鍛冶屋（`Recipes`）で素材とお金で作る。
- 敵は9種（`EnemyKind`：スライム・ゴブリン・射手・盾持ち・影・コウモリ・イノシシ・火の玉・亡霊）。倒すとお金・地方の素材などを落とす（`Loot`）。
- ボスは9体（`BossKind` と `scripts/game/boss.gd`）。ボスの間に入ると戦う。倒すとランク4の品物とボスの素材。4つの地方のボスで封印が開き、ブライトを倒すとゲームの終わり（`RunState.cleared`、そのあとも遊べる）。
- 品物の特色（つよさ・範囲・届く距離・毒・やけど・遅くする・吸いとる・守り・足・いのちの回復・マナ）と、道具の薬（`Buffs`）は field.gd が戦いに入れる。

2026-11-25（夜）に遊んでみての直しを入れた（設計は `2026-11-25-balance-pass.md`）：
- 画面：いのちとマナのバー、手に持つ物の5つの箱（アイコン・数）、杖の魔法の待ち時間（`Hud`）。品物のアイコン（`ItemIcons`）とカーソルで出る説明（`ItemTip`）。
- 敵は15種（槍兵・投石兵・魔術師・甲虫・蜂・擬態箱を足した）。数値の基準を上げ、種類ごとに動きを賢くした。攻撃の入り方は `EnemyKind.hit_rule`
  （浮いている敵に剣と鉄球は届かない・すけた亡霊はすり抜ける・盾の正面・甲虫の殻は1・目を回すと2倍）。`field.damage_target` がすべての武器で使う。
- ボスは11体。体力が半分を切ると2段目で攻撃が増える。隠しボスは各地方に1体（岩窟のぬし・溶岩洞のぬし・女王蜂・宝箱の王）。ボスは素材だけを落とす。
- エリアは45。各地方の寄り道のエリアに「地方の印」が1つずつあり、ボスの間の門は印を3つ持つと開く（`RunState.BOSS_DOORS`）。
- 装備にはランクごとに使えるレベル（2回目の直しでやめた）。

2026-11-25（夜おそく）に2回目の直しを入れた（設計は `2026-11-25-tuning-2.md`）：
- 伸びを下げた（レベル1つでポイント1つ、次のレベルまで 4×n×n）。ダメージの式はつよさの基本10・武器の倍率を半分・武器のポイント5%（`Damage` の *_RATE）。
- 装備のレベル制限（RANK_LEVEL）はやめた。ランク4は力の結晶（Lv6以上の敵）、ランク5はいにしえの結晶（Lv10以上の敵）を作るのに使う（`Loot.LEVEL_MATERIALS`）。
- たき火のエリアは小さな台地と出口への道だけ（`gen.py` の `carve_rest`）。イノシシのほかの敵は1段登る。
- 全体マップに方位・自分の位置と画面の上の向き・出口（黄）・門（赤／緑）・行っていないとなり（？）。画面の右上にも方位（`Compass`）。
- ボスの技を増やした（`boss.gd` の `_clock1`・`_clock3`）。一時的な奈落は `field.boss_pits`（ひびが出てから開き、少しして閉じる。落ちると死ぬ）。

2026-11-26（夜明け前）に3回目の直しを入れた（設計は `2026-11-26-tuning-3.md`）：
- 効果音（`scripts/audio/`）：音はコードで作る（`SfxSynth` のレシピ75種）。`Sfx.play(名前, 場所)` で鳴らし、遠いほど小さい。足音は `HeroAnim.stepped`。大きさは設定のページ。
- 地図：`gen.py` で高低差を1.5倍（`HEIGHT_BOOST`）、作ったあと大陸の列と行をランダムに写して広げ（`inflate_all`）、ふちを島の外にして四角でない形に（`roughen`）。
  休憩所は `recarve_rest` でせまいまま。ボスのまわりは同じ高さの床。全体マップはエリアの本当の形で描く。
- 敵は1.5倍・ボスは1.8倍の大きさで描き（`DRAW_SCALE`）、当たる所も広い（`field.body_extra`・`EnemyWalker.touch_radius`）。
- 影と光（`scripts/render/`）：地面に落ちる木や崖の影（`ShadowMap` と `shadow.gdshader`。地面の柱の材質）、キャラの長い影、
  画面全体の空気（`Atmosphere`：雲の影・ふちの暗さ・溶岩／廃城／塔の暗さと明かり・舞うもの）。画面の文字はレイヤー2、空気はレイヤー1。
- 操作の一覧は設定のページから（2026-11-29 からはキーを変えられる「操作とキーの割り当て」）。画面の右上にいつも方位。1920×1080（初めは全画面、F11 で切りかえ）。
- 宝箱は F で開ける（`field.try_open_chest`）。お店はスクロール中に説明を出さず、行を2行にして見切れない。
- 仕掛けに、押し板（鉄球を置く）・魔法の水晶（魔法で足場がせり上がる。`Gimmick.heights`）を足した（このときのレバーともろい壁は 2026-12-29 になくした）。

2026-11-26（朝）に4回目の直しを入れた（設計は `2026-11-26-tuning-4.md`）：
- グラフィック：地面の上の面をシェーダーで描く（草の葉・石畳・雪・黒い土・苔）、出口とたき火を結ぶ土の道（`Trails`）、風でゆれる草と葦と花、水の泡とさざ波、
  光の輝き（`glow.gdshader`）、暗い地方のかがり火。
- たき火のそばで F：一度休んだたき火へ移る（`TravelMenu`・`RunState.travel_to`）。しゃがみは1.5秒まで、立ったら2秒待つ（`Crouch`）。
- 武器の使い分け：ボスの構え（`BossGuard`。矢と魔法は弱まり、剣・鉄球・爆弾で崩すと目を回す。ボスごとに弱点の武器）、
  敵の得意・不得意（`EnemyKind.AFFINITY`、×1.5／×0.5）、弓を引く間は遅い（`Bow.DRAW_MOVE`）、離れたままだとボスが詰めてくる（`Boss._punish_far`）。
- 敵の技（`enemy.gd` の `_think`・`_start_act`・`_lead`、使った技は `moves_used`）とボスの大技（`boss.gd` の `_special_move`・`_sp_*`、`_telegraph`・`_later`）。
- ストーリー（`Story`：はじまり・人と看板の言葉・ボスのあと・終わり。`DialogueBox`：話す画面。人と看板は field.gd の `_place_story` が置き、F で話す）。
- 霧の谷（mv_1〜6、theme mist）：霧の門（ぬし2体で開く）・対のお守りで開く闇の砦の門・狼と黒騎士（敵は17種）・ボス「闇の王」（ボスは12体）・宵闇の剣。エリアは51。

2026-11-26（昼）に独自の開発1を入れた（設計は `2026-11-26-steam-push-1.md`）：
- ゲームの名前は「灯りの瞳」。起動するとタイトル画面（`TitleMenu`）。セーブは3つの枠（`SaveGame`、`RunState.to_dict`）で、たき火・エリア移動・ボス・タイトルへ・おわるときに書く。
  Esc で止める画面（`PauseMenu`）。設定の欄は `SettingsPanel` を3か所で使い、`user://settings.json` に保存（画面のゆれ・カメラを回す間ゆっくり、を足した）。
  テストと画面の確認では、タイトルを出さず、セーブもしない（`field._real_run`）。
- 高低差の戦い：剣・鉄球・爆弾で敵を押し（`EnemyWalker.knock`、`EnemyKind.knock_mult`）、崖から落とすと落ちた段数で痛い。鉤縄（`Hook`、R）。
  転がる岩（`Boulder`。field.gd が崖のふちに置く。F・剣・鉄球・爆弾で押す）。
- カメラ：幻の橋（`PhantomBridge`。field.gd の `_plan_phantom` が地図から決め、なければ低い地面に柱を立てる。瞳の印の向きから見ると橋がある）。
- ストーリー：`Story.FRAGMENTS`（記憶のかけら12）と `PHANTOM_REWARDS`（幻の橋の向こうの宝）、ガルドの場面（`GARDE_BEAT`）と本当の終わり（`TRUE_ENDING`）。
- 装飾品（`Charms`、ItemCatalog.KEYS の charm_*）と、インベントリの「記録」のページ（`JournalPanel`）。
- 2026-11-27 の直し（同じ設計の文書の8章）：話している間はカメラを回せない（`StackCamera.locked`）、仕掛けのヒントの看板は世界に1つずつ（`field.hint_flag`）、
  町の人と旅人が歩きまわる（`Wanderer`、field.gd の `_step_people`）、村人の言葉を自然な話し方に（`Story.PEOPLE` の chat と `Story.next_words`）。

2026-11-29 に桜井さんの原則でのレビューの直しを入れた（設計は `2026-11-29-sakurai-review.md`）：
- 手ごたえ：`HitStop`（当たると少しの間 Engine.time_scale を 0.04 に。演出は本当の秒で進む）、当たった敵のゆれ（`StackSprite.hit_shake`）、
  火花（`HitSpark`）、倒した敵が飛んで消える（`DefeatFx`）、「高所の一撃！」「崖落とし！」、レベルの光（`LevelUpFx`）、持っていない武器のキーで箱がゆれる（`Hud.deny`）。
- 色：構えは赤の点滅（`Tint.windup`）、当たると本当に白く（`StackSprite.white_flash`・`flash.gdshader`）、敵とボスのふちは赤黒（`Tint.ENEMY_OUTLINE`）で影が濃い。
- ゆれ：`StackCamera.shake(大きさ, ShakeKind)`。小さいと縦だけ、大きいと縦横。
- はじまりの言葉は3ページ。丘陵の入口のスライムは尾根の下の溝（`gen.py` の `LESSONS`）。瞳の印から光の粒（`RuneShimmer`）。
- キーの割り当て（`KeyBinds`、InputMap に入れる。設定の「操作とキーの割り当て」で変え、settings.json に保存）とゲームパッド（`PadCursor`・`PadAim`）。

2026-11-27〜30 にストーリーを作り直し、遊んでみての直しを入れた（設計は `2026-11-30-story-and-polish.md`）：
- ストーリー（ユーザーが決めた）：闇の王を倒すと塔の封印が解ける、記憶のかけらは拾った順、ボスを倒すたびにブライトの心の声、かけらが足りないと悪い終わり・そろえば目を壊すか眠らせるか選ぶ、
  セナが砦の前と塔のふもとで待つ、新しい町「霧見の宿場」（gr_t、宿場のよろず屋 `Shop.STOCK["inn"]`）。
- 曲：`scripts/audio/bgm_synth.gd`（BgmSynth：コードで作る10曲）と `bgm.gd`（Bgm：地方とボス戦で切りかえ）。設定に曲の大きさ。
- 壁にめり込まない（`PlayerMover.BODY_R`、体のまわり8方向）。台地に置いた鉄球は、歩いて行けるなら戻さない（`IronBall.can_walk`）。
- ボスの攻撃の絵：赤い輪が埋まる印（`Props.warn_mark`）、上から落ちる岩、立ち上がる柱（`Props.grown`）、衝撃の輪（`field.shockwave`）、光の柱と闇の柱（`Props.light_beam`・`dark_pillar`）。
- 数値：塔の3体は前の強さ、闇の王はそれより弱く。`tools/balance_report.gd`（`godot --headless -s tools/balance_report.gd`）でエリアごとの敵の表。
- 感知範囲（`Awareness`）：気づくまで寄ってこない・撃たない。気づくと「！」、1.6倍より離れて2.5秒であきらめる、攻撃されると5秒はどこからでも追う。
- 描く順：そばにいる動くもの（主人公・鉄球・敵・村人）は本当の足元の奥行きで並べ直す（`StackSprite.order_overlaps` を `OverlapSorter` が毎フレーム呼ぶ）。
- 品物の説明の箱は文字の幅に合わせ、画面の中に収め、0.5秒合わせてから出す（`ItemTip.HOVER_DELAY`）。
- 日本語の見直し（Gemini は Vercel の AI Gateway が 401 で使えず、Claude が見直した）。

2026-12-01〜04 に Antigravity が直した（計画は `docs/superpowers/plans/2026-12-01-comprehensive-overhaul.md`、2026-12-05 に取り込んだ）：
- 主人公の家（`HomeArea`）：町と霧見の宿場の家の戸で F、中のベッドで休む（収納箱は 2026-12-24 になくした）。
- field.gd を分けた：`FieldMagic`（魔法・弓・弾き返し）・`FieldHazards`・`FieldStory`。敵とボスの技は `EnemyMoves`・`BossSpecials`。
- 仕掛けを足した（`Gimmick`）：PILLAR（崩れる支柱）・GAZE（カメラの向きで視線を外す像）（このときの SEESAW・DRAIN は 2026-12-29 になくした）。
- 鉤縄はセナからもらう（`Story.HOOK_GIFT_PAGES`）。磨かれた欠片（Lv3以上）・技能の書・エリクサー。品物のカテゴリのタブ。地方の敵のレベルはどこも2（塔は5）。
- 技能（`PlayerStats.SKILLS`）：剣は落下斬り強化・弾き返し・回転斬り、弓は矢の種類・走り撃ち・連射、体の動きはしゃがみ・受け身・回避ステップ。いのちとつよさにも技能。
  突き・高所射撃・よじ登りと装飾品の登山靴はなくなった（よじ登りの仕組み `PlayerMover.slow_climb` と `Sword` の thrust は残っている）。
- 攻撃の魔法の待ち時間はなし（回復だけ8秒）。敵とボスの色は、構えは白く点滅・当たると赤（`Tint.HURT_COLOR`・`StackSprite.flash_color`）。
  この3つ（技能・魔法の待ち時間・色）は前にユーザーが決めた形と違うが、2026-12-05 にユーザーがこのままにすると決めた。

2026-12-22 に仕様と思想に合わせる見直しを入れた（設計は `2026-12-22-height-review.md`）：
- 敵とボスの道さがし（`HeightPath`、`EnemyWalker.chase`・`seek_high_ground`・`hold_high`）。追う敵は段を回りこんで登り、2段まで飛び降りる。撃つ敵は撃てる高さへ登り、高い所を守る。
- 敵の置き方（`gen.py` の `seat_enemies`）：撃つ敵は見おろせる所、寄る敵は上から鉄球を落とせる崖のそば。
- 巨人の岩棚のもろい足場（`BossLedge`、`FieldHazards.place_ledges`・`break_ledge`、`Boss.fall_with_ledge`）、らせん塔の番人の持ち場（`BossPosts`、`Boss.set_posts`）。
- 鉄球はレベルで3%ずつ伸びる（`Damage.BALL_LEVEL_RATE`）。しゃがみは1.5秒。落下斬り強化は平らな所では効かない。

2026-12-22 にイベントシーンを入れた（設計は `2026-12-22-event-scenes.md`。「ストーリーがテキストだけで単調」への直し）：
- 場面を演じるのは `Cutscene`、中身は `StoryScenes`、いつ始めるかは `FieldScenes`。昔の世界は `SceneSets` の小さな箱庭で見せる。
- 場面の間は世界もカメラの操作も止まる（`FieldScenes.playing(self)`）。Esc 2回でとばせる。テストでは `f.cutscene.skip_all()`。
- 順番待ち（`_story_queue`）で `"@場面の id"` と書くと場面になる。ストーリーの言葉を変えるのは `story.gd` だけでよい（場面は `Story` から言葉を取る）。

2026-12-23 に、PC のフォルダで 2026-12-09〜10 に直された版（文書はなく、だれの編集かは未確認）を取り込んで合わせた：
- セーブの頑丈さ（書けないときの予備・壊れたデータの読み飛ばし）、敵の目回し（`Enemy.stun`）、会話中は時計が止まる、曲と効果音・描画の直し。
- 地図の広げ方が変わり（`gen.py` の `pick_dups`）、全エリアの座標が変わった。敵どうしは広く離す（`spawn` の最遠点配置）。`seat_enemies` もこの間隔（`SEAT_GAP`）を守る。

2026-12-23 に模型と動きを作り直した（設計は `2026-12-23-models-and-motion.md`。下の構成の hero_model・hero_anim の説明より、こちらが新しい）：
- 模型は `VoxelGrid`（形から影を付けて1枚の絵に詰める）で作り、人型は `Figure`（骨組みと姿の名前）を共有する。敵・ボスも主人公と同じ細かさ。
- 歩きは4コマ（`step_l`・`pass_l`・`step_r`・`pass_r`。敵とボスは `walk0`〜`walk3`）、攻撃は構え・当てる・振り抜く姿（`enemy.gd`・`boss.gd` の `_show_pose`）。
  姿は field.gd の `_pose_queue` が別のスレッドで少しずつ作る。当たり判定とダメージは変えていない。
- `VoxelGrid` で作った模型は `voxels()` が空。数は `count()`、1点は `get_voxel()` で見る。模型の一覧の絵は `tools/model_sheet.gd`。
- 家の戸は真ん中の1つだけ（`Terrain._house_shape`）。

2026-12-24 に、Steam の似たゲームと比べて足りない点を埋めた（設計は `2026-12-24-volume-push.md`）：
- 町の人の頼みごと（`Requests`・`FieldRequests`）、山の祠（`Shrine`・`FieldShrine`。5部屋、大陸の地図には出ない。`Continent.build().ids()` にも入らない）、
  山岳だけの敵（石まなこ GAZER・岩ヤギ GOAT。敵は19種）、クリアのあとの周回・再戦と難しい難易度（`FieldAfter`・`GameSettings.difficulty`）、
  実績（`Achievements`・`SteamBridge`。Steam の部品はまだ入れていない）、装飾品「重しの石」（7つに）、長さの見積もり（`tools/length_report.gd`）。

2026-12-24 に、ドロップを活かし、店で売れるようにした（設計は `2026-12-24-drops-and-selling.md`）：
- 敵ごとの素材（`Loot.KIND_MATERIALS`）、作る目標（`RunState.goal`、鍛冶屋で選ぶと左上に材料）、敵だけが落とす装備（`RareDrops`、7つ）、重なった装備は素材に（`Recipes.salvage`）。
- 死ぬとお金の半分だけが消える（`RunState.on_death`）。墓石（Gravestone）と家の収納（Storage）はなくした。前のセーブの中身は `_take_back` が手元に戻す。
- 店の「売る」（`Selling`、元の値段の2割）。画面の確認に `--bag=hide:3,sword_1`・`--goal=<id>`・`--drop=<id>`・`--sell`・`--shopscroll=px` を足した。

2026-12-24 に、ダンジョンを4つ足して地方ごとに1つにした（設計は `2026-12-24-dungeons.md`）：
- 風の輪（`ShrineWind`）・向きで上がる石（`ShrineLift`）・満ち引きする溶岩（`ShrineTide`）・写し身（`ShrineTwin`）。部屋は `scripts/rules/shrines/`、一覧は `Shrine.DUNGEONS`、画面は `FieldShrine`。
- 部屋を足す・変えるときは `./run_tests.sh test_shrine.gd`（`tests/helpers/shrine_solver.gd` が全部の部屋を解き、行きづまりも見つける）。
- 装飾品は11、実績は29。画面の確認は `--area=shrine_gr_1` のように（gr・cs・lv・mv は1〜4、mt は1〜5）。

2026-12-24 に、全体のデバッグと やりこみ要素を入れた（設計は `2026-12-24-replay-and-debug.md`）：
- デバッグの道具 `tools/soak.gd`（でたらめに操作して壊れる所を探す。`--bosses`・`--trial`・`--area=`）。新しい画面や仕掛けを足したら、これも走らせる。
- 試練の階段（`Trial`・`TrialFloor`・`FieldTrial`。町の石の階段から。部屋の id は `trial_<階>` で、`Shrine.is_room()` が祠と試練の両方を見る）・
  二つ名の魔物（`Elite`・`FieldElite`）・鍛え直し（`Forge`、`Equipment.plus`・`attack_of`・`label`）・★の挑戦（`Stars`・`FieldStars`、装いは `RunState.look`）・
  地方の踏破率（`Completion`）・ぬしの連戦（`BossRush`・`FieldAfter`）。記録のページは7つの欄。装飾品は13、実績は40、新しい素材は灯り石（`ember_stone`）。
- 記録は `RunState.feats` に入れる（次の周でも残る。`shrine_` で始まる名前だけは周で消える）。
- 絵の元データは、画面の絵にしたあと圧縮して持つ（`VoxelModel._zip`）。形を比べるときは `shape_hash()` を使う（`_sheet` は空になっている）。

2026-12-26 に、ストーリー全体を作り直した（設計は `2026-12-26-story-deepening.md`。筋はユーザーの決定「10年あけて作る」、言葉と動きは【提案】）：
- 場面の中身：はじまり `StoryOpening`・四つの地方 `StoryRegions`・闇の王 `StoryKing`・塔の上と三つの終わり `StoryEnding`・そのほか `StoryScenes`。言葉は `Story`、場面だけの物の模型は `StoryProps`（scripts/game）。
- はじまりは十年前の村（2D）。母の別れの言葉のあと灯りを受け継ぐと立体になり、カメラを回して家のうらの裏口を見つけて逃げる（2回目のかくれんぼはユーザーの決定でなくした）。父は、主人公が近づくともう息絶えている。ミナもいっしょに逃げ、ナレーションのあと、そのまま十年後の町でセナと話し始める（2026-12-26 17:49 のユーザーの決定）。
- ミナ（`Story` の `mina`・`mina_gate`、場面は `StoryMina`）：はじまりの町にずっといる。途中までは相談と思い出話（`mina_ask:1`〜`3`、セナは `sena_ask`）、4体目のあとの子守歌の続きで目覚め、塔の門の前で決意する。続けて流す順は `StoryMina.NEXT`。
- 灯りの決まり（20:28 のユーザーの決定。前の「灯りをわける」案は全部なくした）：灯りは分けられない。主人公は、はじめから灯りの中の記憶を見られる（「おもかげ灯し」、たき火で G。`StoryRecall` の `recall:1`〜`5`）。
  大切にされたものや人の心には、もともと小さな灯りがある。灯りをもらう前の日まで見えるのは、もとからあった小さな灯りと受け継いだ灯りがまざったから。言葉を足すときは、灯りを分ける話にしない（`test_mina.gd` が確かめる）。
- ぬしを倒したときは、ブライトの見た2Dの絵と考えだけを聞く（`<地方>_after`）。裏は、新しい力「こころ灯り」（小さな灯りが分かる。`LightMemory`・`FieldLight`・`HeartLights`、G）に目覚めたあと、ぬしの間の手前の、だれかが大切にしたもの（`clue_*`）で見る（`<地方>_memory`）。
  続きの話（`<地方>_truth`）は記憶を見てから。四つ見て決意する（`RunState.tower_resolved`）まで、塔の門は開かない。力と筋はユーザーの決定（18:18）、名前と言葉は【提案】。
  たき火のそばに人を立たせると移動の F とぶつかるので、ミナの anchor は `home`（主人公の家の前）。
- 通しで読んでの直し（2026-12-26 夜、設計の文書の「通しで読んでの直し」）：お守りは「対のお守り」1つだけ（id は `keepsake` のまま。にげた夜に裏口で落とし、焼けた村で拾う。もう片方は闇の王のかぶとの うら）。
  塔の目がさめたのは火が消えたからではなく、見てきたことを だれも話しに来なくなったから（`StoryEnding` の `told`・`woke`）。受け継ぐ前の日は、いつも平らな絵。`tests/test_story_whole.gd` が確かめる。
- 闇の王は、かぶとをかくすしぐさ（姿 `cover`）のあとに振りかぶり、うらから見ると左手が、剣をもつ右うでをつかんでいる（`hold`）。かけらがそろっていないと、かぶとが砦に残る（`helmet_left`、あとで場面 `garde_late`）。
- 塔の上の場面に渡すことは `FieldScenes.ending_ctx`（溶岩の旅人に見せたか・悪い終わりを見たか・かけらの数・いちばん近い幻の橋）。
- 映像を見ての直し（22:30 のユーザーの感想。設計の文書の「映像を見ての直し」）：合言葉は「見える ものが、すべてじゃない」（`Story.MOTTO`。前の「うらへ まわれ」は使わない）。闇の王が襲うのは、ガルドが旅立って数日後。
  十年後のはじめに見る記憶は、もらったあとの町の日々（`StoryRecall.town_days`）で、昔の日がまざっていることには、たき火の `recall:2` で気づく（いまは `recall:1`〜`5`）。二人が生きていた理由は `StoryMina._valley`（左手が二人を外とうでかくした）。
- 話していない人の向き：場面の人は、話し手のほうを ひとりでに向く（`SceneListen`）。大きなことが起きる所は `watch`（目で追う）、聞こえない所にいる人は `still`。場面を足したり変えたら `godot --headless --fixed-fps 20 -s tools/scene_audit.gd -- --only=<場面>` で、向いていない人を見る（`--hidden` で、手前の高い地面に体がかくれている人も）。
- 影と長い体：影は絵として置かず、地面が暗くなる（`GroundShadows`）。体は `OverlapSorter` が、形のとどく所まで後に描き、手前の高い所だけを描き直す。大きい模型を足しても、しっぽや影は切れない。
- 場面の間ボスを隠す `hide_bosses`、2つ目の舞台から見る `--scene=<id>@2`。
- 場面の道具：胸の小さな灯り `ember`・自分で回す `look`・自分で歩く `go`・寄り `zoom`・`throw`・`mount`・`place`・町の人をかくす `alone`。平らな絵で歩く人は家をよける（`FlatPlay.square`）。顔の絵はなし（ユーザーの決定。同じ日になくした）。ボスには名前がある（`BossKind.NAMES`・`title()`・`bar_text()`。ムート・シルヴァ・イグナ・ローランなど、id は前のまま）。子守歌は `BgmSynth` の lullaby。
- 人の話は進み具合で変わる（`StoryScenes.meet_scene`、`Story` の `chat_<条件>`）。舞台の高さは16進の1文字（a〜f が10〜15）。
- 平らなドット絵の場面（`FlatPlay`・`FlatCard`・`FlatMap`、絵は `art/flat/`・`tools/flat_art/`）：灯りを受け継ぐまでとブライトの目線は、真上から見た昔のRPGのような2Dにする（ユーザーの決定）。大きい物の絵を足すときは `tools/flat_art/dump.gd`・`gen.py`・`FlatMap.BIG` の3か所に名前を足し、`godot --headless --import`。

2026-12-27 に、ユーザーが承認した設計方針（`2026-12-27-story-policy.md`）でストーリーを作り直した（上の 2026-12-26 の説明と食い違う所はこちらが優先）：
- 灯りの村（はじまり・焼けた跡・昔の冬）だけを広げた。はじまりの町・霧見の宿場・草原の村はそのまま（ユーザーの決定）。家・広場・裏口・墓・王の場所は `VillagePlaces` の1か所で決め、
  場面の地図（`SceneSets` の village・village_back・village_old・ruin）と、歩けるエリア mv_5（`gen.py` の `village_ruin`）が同じ形になる。
- mv_5 は「灯りの村の跡」（ガルドと戦う所。前の闇の砦はなくなった）、mv_2 は「村へ続く谷」（たき火と村長のまぼろし。お守りは裏口の外で拾う）。村の跡だけの決まり（広場に入るまで王は動かない・墓・火がともる）は `FieldVillage`。ボスの強さは前のまま。
- 灯りを受け継ぐと、もとの記憶が少しずつ消える。こころ灯りに目覚めた灯り守は主人公がはじめて（リナも知らない）。リナは、忘れられると思って渡し、灯りの奥での再会は思ってもいなかったこと。言葉を足すときはこの決まりに合わせる。
- 逃げた夜に助かったわけは `StoryValley`（はじまり・記憶のかけら11・塔の門の前・塔の上の五枚目の絵が、同じ場所と立ち位置を使う）。
- 絵（2D）から立体に変わっても、人の立つ所を変えない。`flat` の `unseen`（四角の並び）は塔の目に見えない所で、絵ではまっくらになる。`solid` は、そこか家のうらにいて、立体になってから見える人だけ。`tests/test_story_turns.gd` が全部の場面で確かめる。
- 映像を見ての直し（2026-12-27 05:18 のユーザーの感想。設計の文書の「映像を見ての直し」）：場面のカメラは、話す人と感情の印が画面に入るように ひとりでにずれる（`SceneFrame`・`Cutscene._keep_in_frame`）。
  場面を足したり変えたら `tools/scene_audit.gd -- --cut`（見切れ）と `--buried`（崖や家へのめりこみ）も流す。操作の案内（`Story.turn_hint()`）は、はじまりの裏口さがしの1回だけ。裏口は木の列の切れ目にはめる。
  4つのぬしと ガルドを倒したあとの話は、このあと 2026-12-28 に作り直した（下）。
- 地方の `*_memory` を映像や画面で確かめるときは、そのエリア（mt_4・gr_4・lv_4・cs_4）で始める（町で始めると動かない）。

2026-12-28 に、4つのぬしとガルドの、倒したあとの話を作り直した（設計は `2026-12-28-boss-stories.md`。上の説明と食い違う所はこちらが優先）：
- 話は地方ごとのファイル：山岳 `StoryMountain`・草原 `StorySnake`・溶岩 `StoryBell`・廃城 `StoryCastle`・ガルド `StoryKing`（scripts/rules）。`StoryRegions` は、4つに共通の形と順だけ。この話だけの物の模型は `TaleProps`（scripts/game）。
  どの話も「塔の目が見た絵（`<地方>_after`）→ うらから見た本当のこと（`<地方>_memory`）→ いまの続き（`<地方>_truth`、遊ぶ人が自分の手で1つだけする）」。
- 足した舞台（`SceneSets`）：foothill_broken・bell_town・bell_town_cold・wheat_yard・king_room。歩けるエリアの地図とボスの強さは変えていない（地図は、このあと同じ日に広げた。wider-areas の文書）。
- 闇の王がガルドだと分かるのは、戦いの途中（体力が半分）で対のお守りを見たとき（場面 `charm`、印は `garde_known`）。それより前は、名前・せりふ・記憶のかけら7〜12・ボスの名前のどこにも出さない（`tests/test_garde_known.gd` が確かめる）。
  前のセーブで闇の王を倒していれば、知っていることにする。
- ガルドの顔は、最後まで一度も出さない（ユーザーの決定）。王の姿は `king`（あの夜まで。長い外とう）・`king_torn`（いま。外とうがちぎれている）・`king_rest`（剣をはなした）・`king_empty`（よろいだけ）。
- 王に毒見をさせる話にしない（ユーザーの決定）：だれも毒と知らず、王が最初に食べた。
- 映像を見ての直し（2026-12-28 15:32 のユーザーの感想）：塔の目の絵にも、ムートと人が友だちだったころを少し入れる（`StoryMountain.friends`）。
  鐘の男は、鳴らすわけを**自分も知らない**（父との約束だけ。昼間にわけを聞かれても答えられない）。ローランは麦を焼かず、鉄の格子を下ろして麦といっしょに城へ閉じこもる（**隔離**。焼く話にもどさない）。
- 闇の王の模型は `KingModel`（scripts/game。枝角のかぶと・黒い結晶の右うで・青いそでの左うで）。ローラン（`EnemyModels.knight`）と似せない。姿 `hold`・`strain` は、ふりあげた**右うで**を左手がつかんでいる（剣ではない）。
  言葉も「剣を もつ 右うでを、左手が つかんで」にそろえる（`tests/test_story_king.gd` が確かめる）。姿を変えたら `tools/flat_art/dump.gd` と `gen.py` で平らな絵も作り直す。
- 画面の確認：`--scene=frag:9 --dark` で、正体を知る前の記憶のかけら。

2026-12-29 に、仕掛けの囲いをなくした（設計は `2026-12-29-open-gimmicks.md`）：`gen.py` の `open_pockets` が、広げたあとの地図で囲いをこわし、同じ id・同じ宝の小さな仕掛けに置きかえる。
宝は仕掛けのマスの中（`field.pickup_sealed`・`Props.around`）か高台・池の上にある。仕掛けを足すときも、壁で部屋を作らない（`tests/test_open_gimmicks.gd` が確かめる）。

2026-12-29 に、同じ効果の仕掛けを消して、新しい6つに入れかえた（設計は `2026-12-29-new-gimmicks.md`。ユーザーの決定。**同じ効果の仕掛けを2種類作らない**）：
- 種類は14（`Gimmick.Kind`）：CRACK・TARGET・PLATE・CRYSTAL・PILLAR・GAZE、祠だけの GUARD・TWIN、新しい TREE（倒れる大木・剣）・LAUNCH（跳ね台・鉄球）・ARCH（重なる門・カメラ）・GRASS（枯れ草の原・炎）・DAM（高い池の堤・爆弾）・THIEF（逃げる小鬼）。
  新しい6つは、宝を出すだけでなく、戦いの間に敵にも効く（押しつぶす・はね飛ばす・燃やす・押し流す）。
- ルールは `TreeFall`・`LaunchBoard`・`TwinArch`・`GrassFire`・`Flood`・`Thief`（scripts/rules）、動きと絵は `FieldGimmicks`（field.gd の `gims`）と `GimmickProps`（scripts/game）。
  宝のマスは `Gimmick.prize`、向きは `Gimmick.dir`。小鬼が落とした宝はデータと別の所にあるので、拾いものの場所は `gims.pickup_pos(f, i)` で聞く。
- 地図では `gen.py` の `NEW_KIND` が、どの id を何にするか決める。前の6種類の名前は、gen.py の下ごしらえ（`SCAFFOLD`）にだけ残っている。
- 壊れる所を探すときは `tools/soak.gd -- --gimmicks`（6つの仕掛けがあるエリアだけを回る）。

2026-12-29 に、モデルと動きを作り直した（設計は `2026-12-29-dot-models.md`。上と下の hero_model・enemy_models・boss_models・king_model・Figure・木と岩の説明より、こちらが新しい）：
- 主人公・人・敵・ぬし・木・茂み・岩・枯れ木・炎・転がる岩は、輪切りを回さず、16の向きから描いたドット絵（`art/sprites/`、読むのは `DirSheet`・`DirModel`、動かすのは `DirAnim`・`FolkAnim`）。地面・崖・家・宝箱などの物は輪切りのまま。
- 絵は `tools/dot_mock/` の Python が焼く生成物。直すときは形を直して `export.py <名前>` で焼き直し、`godot --headless --import`（使い方はそこの README）。
- ユーザーの決定：主人公は「青い帽子と赤いえり巻き」で勇者らしくしない／町の人の見た目は変えない（「完璧」）／点の模様は闇の王とクロノだけ／ぬしも1点＝本当の画面の1px／剣は続けて振ると3つの動き。
- 人の色や髪を変えたら、平らな絵の人（`tools/flat_art/people.py`）も直す。子どものミナは `mina_kid`、町の子ハナは `child`。
- 見る道具：`tools/strip.gd`（こま送り）・`tools/scene_shots.gd`（場面をせりふごとに）。絵の大きさを変えたら `tools/scene_audit.gd -- --cut` も流す。

テストはGUTで1221件、すべて通る（全部で6分ほど。`-gtest=` で分けて4つ並べると2分半ほど）。

ゲームシステム（design.md 7・11・17章）を試作3の上に入れた（2026-11-24）：レベル・経験値・振り分けポイントと技能、17章のダメージ式（体力は数値、敵にもレベル）、
インベントリ画面（装備・ステータス・設定）、剣・弓と矢・杖と魔法（マナ）、防具、簡単モード。（試すために野営地の宝箱に置いていた武器は、町のお店と鍛冶屋に替えた。）
同じ日のうちに、エアガンを杖と魔法に替え、撃つ敵の弾を狙った相手へまっすぐ飛ぶようにし、各エリアに隠しもの（カメラを回すと見える宝箱）を入れた。画面では体力を「いのち」、攻撃力を「つよさ」と書く。
そのあと（23:07の指示）、下から上へは1段でも攻撃できない決まりにした（プレイヤーも敵も。`Damage.can_hit`）。高さでダメージが増えるのは鉄球と弓の技能「高所射撃」だけ。剣の技能「斬り上げ」は「突き」に替えた。魔法は燃費を悪くし、魔法ごとの待ち時間を付けた。
装備は「品物」（`ItemCatalog` の id。例 `staff_fire_3`）で持つ形に作り替えた。同じ枠の品物はインベントリで1つ選ぶ（杖の枠も1つ）。ランクは夕方に1〜5へ変え、同じランクで特色の違う品を足した。

### 操作（試作3）

キーは設定で変えられる（2026-11-29、`KeyBinds`。下ははじめの割り当て。ゲームパッドのボタンは設定の「パッド」）。WASD・矢印：移動／左クリック：手に持つアイテムを使う（鉄球はカーソルの場所に落とす。届くのは1.5マス。剣はカーソルの方へ振る、押したままで連続。弓は押して溜め、離して撃つ。杖は押したままで魔法を続けて使う、ホイールで使う魔法を替える。弾の魔法は敵にカーソルを重ねるとその高さへ飛ぶ）／1〜5：手に持つアイテム（鉄球・剣・弓・杖・道具。持っていない武器は選べない。最初は鉄球だけ。道具はホイールで替える）／Tab：インベントリ（装備する品物を選ぶ、ポイントを振る。開いている間も世界は動く）／Space：回転斬り（技能）／C・左Ctrl：しゃがむ（技能。1.5秒まで、立ったら2秒待つ）／F：宝箱を開ける・人と話す・看板を読む・たき火のそばで移動の画面・門を開ける・商人のそばでお店を開く（話す画面は F・Space・Enter・クリックで次へ、Esc で閉じる）／F11：全画面とウィンドウ／R：鉤縄（持っていれば）／G：おもかげ灯し（たき火のそばで、昔の日を見る。4つのぬしのあとに「こころ灯り」に目覚めたら、大切なもののそばで記憶を見る。離れて使うと行き先を教え、まわりの人の胸の灯りが見える）／Esc：止める画面（つづける・設定・セーブしてタイトルへ・おわる）／F：岩を押す・幻の橋の宝箱／右ドラッグ・Q/E：カメラ／鉄球は近く（12px）を歩いて拾う。落ちているものはマスの中心から14pxで拾う。試作1は X/Z のまま。

## コマンド

```sh
./run_tests.sh                    # 全テスト（GUT、headless）
./run_tests.sh test_iron_ball.gd  # 1ファイルだけ
```

- `run_tests.sh` は、`godot` コマンドにPATHが通っている前提。Windowsでは Godot の実行ファイルに置き換えるか、エディタのGUTパネルから実行する。
- ゲームの実行は、Godotエディタで `project.godot` を開いてF5を押す。
- 壊れる所を探す：`godot --headless --fixed-fps 60 -s tools/soak.gd -- --seed=1 --frames=20000`（出力の `NG ` と `SCRIPT ERROR` を見る。使い方はファイルの先頭）。
- 画面の確認（画像は640×360）：`godot --path . res://scenes/field.tscn -- --screenshot=out.png --area=hills --player=x,y --angle=0.5`（`--inventory`・`--inventory=stats` で持ち物の画面、`--inventory=staff` で試しの杖を持って杖の欄、`--gear` で試しの武器と防具を持ち `--hold=2` で手に持つ物を選ぶ、`--exp=30` で経験値を足す。`--inventory=items` で持ち物のページ、`--shop=weapon`（tool・smith・山岳…）でお店の画面（商人のそばに `--player` で立つ）、`--boss` でボスを起こす、`--zoo` ですべての種類（17種）の敵をプレイヤーのまわりに並べる（`--fx` を足すと、手ごたえの演出を途中で止めて並べる）、`--tip=N` で持ち物のページのN番目の説明を出す。`--fps` で平均FPSも出す。`--talk=<人の id>` で話す画面、`--near=<人の id>` でその人の左上のマスに立つ（`--offset` と使って描く順を見る）、`--strikes=beam,0.6`（dark・fire・flame・rock・ring・guard）でボスの攻撃の絵を主人公のまわりに止めて出す、`--scene=<場面の id>`（`frag:1`・`voice:3`・`garde`…。`--steps=秒` で進めてから写す、`--auto` で自動で進めて終わったら閉じる。映像の撮り方は event-scenes の文書）、`--light` でこころ灯りの光の粒が行き先を教え、人の胸に小さな灯りが見えるところ、`--prologue`・`--ending` ではじまり・終わりの言葉（画面の確認ではふだん、はじまりの言葉は出さない）。`--map` で全体マップ。`--title`（`=load`・`=new`・`=settings`）でタイトル画面、`--pause`（`=settings`）で止める画面、
`--inventory=journal`（`journal_beasts`・`journal_charms`・`journal_requests`・`journal_regions`・`journal_stars`・`journal_feats`）で記録のページ、`--trial=8` で試練の階段のその階、`--shop=smith --forge` で鍛冶屋の「鍛える」、`--phantom`（`=off`・`=near`・`=chest`・`=on,0.2`）で幻の橋の印の後ろに立つ。`--inventory=controls`（`=pad`）で操作とキーの割り当て（パッドのボタン）のページ。`--walk=秒` で町の人をその秒だけ歩かせてから写す。`--gimmick=mt_4:0` で仕掛けを使う所に立ち、0.6秒後に動かす（`,no` で動かさない）。`--after=秒` でその秒だけ進めてから写す（godot に `--fixed-fps 30` を付ける。`--screenshot` の代わりに `--noprologue` と `--write-movie out.avi` なら映像になる）。`--offset=dx,dy` でプレイヤーをマスの中心からずらし、`--ball=dx,dy` で鉄球をそばの地面に置く）。

## 構成

```
scripts/rules/   ゲームのルール。RefCounted で描画に依存しないので、単体テストできる
  movement_rules.gd  登れる段数（1）・飛び降りられる段数（3）。Resourceなので後でアイテムで変えられる
  height_map.gd      マスごとの高さと壁、奈落、水、島の外、ふさぐもの（閉じた扉・町の人・仕掛け）。マップの外と島の外は壁として扱う
  hotbar.gd          手に持つアイテム（数字キーで選ぶ。1 鉄球 2 剣 3 弓 4 杖 5 道具。持っていない武器は選べない。step はパッドの十字キーで順に）
  key_binds.gd       キーの割り当て（2026-11-29。動作ごとにキー2つ、入れかえ、保存、InputMap へ apply、画面の文字の label、パッドのボタン）
  pad_aim.gd         ゲームパッドの右スティックでカーソルを動かす量と、RT の押した・放した
  hit_stop.gd        ヒットストップの長さ（ダメージ・段数・倒したか）
  tint.gd            敵の色の合図（構えの白い点滅・当たった赤（2026-12 から。前は構えが赤・当たりが白）・敵のふちと影）
  bow.gd             弓。押して溜め（チャージ率0.3→1.0、1秒）、離して撃つ。max_range（チャージと高さの差）、landing（届かなければ手前）
  arrow.gd           飛んでいる矢（山なり、壁を越える、落ちた所でだけ当たる）と矢の種類（普通・毒）。毒矢は技能で使える
  pellet.gd          まっすぐ飛ぶ弾（魔法の無の弾・火の玉）。狙った3Dの点へまっすぐ、同じ傾きで進む。地面より低いか壁で止まる
  magic.gd           魔法。マナ（COST）・威力・広さ、どの魔法の後も0.35秒と魔法ごとの待ち時間（COOLDOWN、remaining。2026-12 から攻撃の魔法は0、回復だけ8秒）、ホイールで選ぶ（cycle）
  mana.gd            マナ（最大50、毎秒1.5戻る、set_max）
  item_catalog.gd    品物の一覧（id → 枠・ランク・名前・特性・杖の魔法）。spell_range はランクごとの杖の魔法の数、usable_spells はステータスの数まで
  sword.gd           剣。前の扇（左右60°・22px）、同じ高さと1段下に当たる。0.4秒ごと。飛び降りて0.35秒以内は落下斬り。thrust は技能「突き」（正面の左右20°・36px）
  area_def.gd        1つのエリアのデータ（大陸の上の位置・地図・出口・敵・拾いもの）。entry_safe_cells は出口から3マス
  exit_def.gd        エリアの出口（辺・範囲・相手・門）
  world_map.gd       大陸。exit_through（出口を外へ歩いたか）、arrival（相手のエリアの着く所）、problems（データの確かめ）
  enemy_kind.gd      敵の種類（17種。2026-11-26 に狼・黒騎士）ごとの体力・攻撃力・経験値（レベルで伸びる）・登れる段・撃つか・体当たり・速さ・寄ってくる距離。blocks は盾、hearing は亡霊。
                     hit_rule は攻撃（sword・arrow・magic・ball・bomb）の入り方（"" / miss / pass / block / armor / weak）
  melee_attack.gd    敵2の近接攻撃（0.5秒ためて叩く。下から上へは届かない）
  awareness.gd       敵が気づいているか（2026-11-30）。notice（気づく距離）・LOSE_MULT・GIVE_UP・hurt（攻撃されると5秒）・chase_range
  enemy_roster.gd    倒した敵の復活の時間（300秒。エリアに入ったときだけ調べる）
  game_settings.gd   設定（簡単モード・画面の光を弱める・効果音の大きさ・全画面・キーの割り当て keys）
  buffs.gd           道具の薬で少しの間だけ強くなる（つよさ・守り・足）
  shop.gd            お店の品ぞろえと買い物（町の道具屋・武器屋、地方の旅の商人）
  recipes.gd         鍛冶屋で作れる物（素材とお金）。ランク5はここだけ
  loot.gd            敵の落とし物（お金・地方の素材・回復薬・まれに装備）と地方の敵のレベル
  boss_guard.gd      ボスの構え（2026-11-26）。矢と魔法を弱め、剣・鉄球・爆弾で崩すと目を回す。WEAK はボスごとの弱点の武器
  crouch.gd          しゃがみの時間（1.5秒まで）と待ち（2秒）
  trails.gd          出口とたき火を結ぶ土の道（描くだけ）
  story.gd           ストーリーの言葉（はじまり・終わり・ボスのあと）と、エリアごとの人・看板（PEOPLE）。進み具合（flags）で言葉が変わる。霧の門・闇の砦の門
  boss_kind.gd       ボスの体力・攻撃力・経験値・落とし物（素材とお金。双子は2体で1つ）。phase は体力の半分で2段目、flies は女王蜂
  player_mover.gd    高さを考えた移動。slow_climb（よじ登り：2段を0.6秒押し続けて登る）。段差は自動で登る。edge_push はマップの外へ歩こうとした向き（出口の判定）。
                     last_drop・recent_drop は飛び降りた段数（落下斬り）
  iron_ball.gd       鉄球の状態（HELD/FALLING/ON_GROUND）、ダメージ、拾い直し。drop_at で好きな点に落とす（24pxまで）、当たりは半径8px。
                     手から放して DROP_TIME（0.15秒）＋1段につき0.1秒で着く。from_pos・fall_progress は描画用、dropped・picked_up は主人公の動き用の合図
  bullet.gd          敵の弾。aim で狙った相手の体へまっすぐ飛ぶ（高さ z も一定の傾きで変わる）。壁と、撃った所より高い地面で止まる。当たるのは、撃った所より低い相手（どの高さでも）と、同じ段で弾の高さが体の中の相手（hits）。guide は低い相手へ高さだけ下りる。通り道のマスを1つずつ調べて、壁の角でもすり抜けない
  height_path.gd     高さを考えた道さがし（2026-12-22。find・find_high_ground・straight）
  boss_ledge.gd      巨人の岩棚のもろい足場の場所（2026-12-22）
  boss_high.gd       高い所に居座る主人公への、寄ってこないボスの技の決まり（2026-12-26。居座った秒・沈むマス・跳んでくるマス）
  boss_posts.gd      らせん塔の番人の持ち場（2026-12-22）
  enemy_walker.gd    敵の往復移動と体力と体当たり（touches）、毒とやけど（poison / burn / update_poison、毎秒 DOT_DAMAGE＝2）。climb で登れる段数、chase で近くのプレイヤーへ寄る、forbidden に入らない
  stage_state.gd     試作1のクリア・ゲームオーバーの判定
  inventory.gd       持ち物（お金と counts：素材・道具・矢の id → 数）と equipment。add(id) は装備なら equipment へ。current_tool・cycle_tool は手に持つ道具。take_arrow は撃つ矢を取り出す
  equipment.gd       持っている品物（ItemCatalog の id）と、枠（鉄球・剣・弓・杖・防具）ごとに装備する品物（gain / equip / current / items）。ランクは1〜5。trait_of・armor_bonus は品物の特色。
                     effective は装備している品物のランク。armor_hp はランク1つで最大いのち＋4
                     死んでも失わない。ランク1つで攻撃力＋2（rank_attack）。強い鉄球＝鉄球のランク2
  player_stats.gd    レベル・経験値・振り分けポイント（いのち・つよさ・剣・弓・魔法・体の動き）。3ポイントごとに技能。spell_slots・max_mana は魔法の技能
  damage.gd          ダメージの式（design.md 17章）。鉄球・剣・弓・魔法・敵の攻撃（簡単モードで半分）・敵のレベルでの伸び。can_hit は下から上へ攻撃できない決まり
  run_state.gd       死んだときのお金（on_death）、作る目標（goal）、take_drop（敵の落とし物は拾い済みにしない）、拾い済み（"エリア:番号"）、開けた門、チェックポイント。
                     stats（PlayerStats、死んでも残る）と bosses_defeated（敵のレベル＝敵ごとのレベル＋この数）
  area_state.gd      PLAYING / DYING と再開のタイミング（CLEAR は試作2の名残で使っていない）
  save_game.gd       セーブの枠（2026-11-26 独自の開発1。3つ、user://save_N.json）。write・read・summary（タイトルの一覧）・time_text
  hook.gd            鉤縄（R。ledge で登れるふち、reaches で敵）
  boulder.gd         転がる岩（push・update の合図 drop/crash/fall/sink・damage_to。spots は置く所、細い道はふさがない）
  phantom_bridge.gd  幻の橋（view_angle の向きから見ると solid。find は地図の行けない高い所へ、plan は柱を立てる所）
  charms.gd          装飾品11の効き目の数
  wanderer.gd        町の人が歩きまわる（家のまわりのマスを1マスずつ。occupied はふさぐマス、hold で立ち止まる）
  selling.gd         持ち物を店で売る（2026-12-24。売り値・束・買い戻し）
  rare_drops.gd      決まった敵だけが落とす装備（2026-12-24）
  home_area.gd       主人公の家（町ごとの戸の位置・室内の7×7の地図）
  scene_timeline.gd・scene_actor.gd・scene_sets.gd・story_scenes.gd  イベントシーンの進行・人の動き・舞台の地図・場面の中身（2026-12-22）
  story_mina.gd・light_memory.gd  ミナとセナへの相談・目覚め・決意の場面と、胸の灯りの力のルール（2026-12-26。絵と時間は scripts/game/field_light.gd、小さな灯りの絵は heart_lights.gd）
  village_places.gd・story_valley.gd  灯りの村の中の場所（場面とエリア mv_5 で共通）と、逃げた夜に谷で助かったわけの場面（2026-12-27。歩ける跡の物は scripts/game/field_village.gd）
  story_recall.gd  主人公が灯りの中に見る自分の昔の日（2026-12-26。recall:1〜5 と、十年後のはじめに見る町の日々）
  requests.gd・shrine.gd・achievements.gd  頼みごと・祠の一覧・実績（2026-12-24）
  trial.gd・trial_floor.gd・elite.gd・forge.gd・stars.gd・completion.gd・boss_rush.gd  やりこみ要素のルール（2026-12-24）
  shrine_wind.gd・shrine_lift.gd・shrine_tide.gd・shrine_twin.gd・shrines/  祠の仕掛けと、部屋のデータ（2026-12-24）
scripts/render/  描画まわり
  scene_tone.gdshader  昔の記憶のセピア色（イベントシーン）
  ground_shadows.gd  キャラの影を、地面の材質に渡す（2026-12-26。影が手前のマスで切れない）
  shadow_map.gd      地面に落ちる影（2026-11-26）。エリアの物のてっぺんの高さの絵（1マス8×8）と、地面の柱の材質（shadow.gdshader が日の方へたどる）。日は SUN
  atmosphere.gd      画面全体の空気（2026-11-26、CanvasLayer 1）。atmosphere.gdshader をかけ算で重ねる：雲の影・ふちの暗さ・地方の暗さと明かり（set_lights、16まで）。
                     Motes は地方ごとの舞うもの（綿毛・雪・火の粉・ほこり・きらめき）
  dir_sheet.gd・dir_model.gd・dir.gdshader  向きごとの絵（2026-12-29。art/sprites の png と json を読む・その1コマ・色の番号を色にして描く）
  voxel_model.gd     ボクセルの形から輪切り画像を作る（今の素材はすべてコードで生成）。テクスチャは textures() で共有する。copy・move_box（歩く姿を作るのに使う）。
                     from_images は輪切りの画像から直接作る（地形の柱。ボクセルを1つずつ置くより何倍も速い）
  voxel_shade.gd     ボクセルの形に影を付ける（主人公・小物・木や岩で共通）。まわり26方向の空き方から面の向きを出し、4段階（影は青紫、光は暖かい白へ寄せる）。band は1点の色
  voxel_draw.gd      ボクセルの形を組む道具（箱・だ円の玉・棒・円柱・hash3）
  stack_camera.gd    カメラの回転、ワールド座標から画面座標への変換、マウス操作。follow() で立っている高さを画面の真ん中にする。pick_ground はカーソルの下の地面の点。shake で画面をゆらす（shake_offset。大きさで縦だけ・縦横が変わる）
  stack_sprite.gd    輪切りを重ねて描くノード（_draw_stack。stretch で縦に縮め、offset で全体をずらす）。voxel_scale は輪切り1枚の大きさ、outline_color でまわりにふち。shadow_radius で足元に影（濃さは shadow_alpha）。white_flash で白く光る（flash.gdshader）。hit_shake で横にゆれる。動くものは sort_by_cell=true にする。画面外のものは描かない（visible を毎フレーム書き換えるので、隠すときは force_hidden を使う）。描き直すのはカメラの角度が変わったときだけ。地面の段のふちの明るい線は rim_sides で上から描く（本当の画面の1px）。向きが変わるもの（プレイヤー・敵）は always_redraw=true。
                     turn は模型の向き。layer_px は輪切りの間の高さ（地形は横を細かく voxel_scale 0.5、輪切りの間はゲームの座標の1px）
scripts/game/    ノード（ルールのクラスを持って描画するだけの薄い層）とステージ
  terrain.gd         文字の地図の読み込みと地形の描画（ステージ共通）。1層の地図（試作1）と2層の地図（高さの層と物の層、箱庭）。
                     記号はファイルの先頭に書いてある。各マスは「隣が低くて見える所までの柱」として描く（column_bottom）。
                     島のふちの柱は0より下へ伸びて断面になり、水の柱の側面は滝になる。奈落と島の外は描かない。
                     高さを読みやすくする：段のふちの明るい線（lower_sides）、側面の段ごとの線、top_color（高いほど明るい）。
                     主人公と同じ細かさ（FINE=2。1マスを32×32の輪切りで描く）で、輪切りの間はゲームの座標の1pxのまま（描く枚数は前と同じ）。
                     地面・水・橋・壁は輪切りの画像を直接作る（側面は外側の2つの輪だけ塗れば見える。外側を下半分・内側を上半分として塗り、正面の崖も1pxで描く）。
                     側面は向きで影（SIDE_SHADE、光は南西の上）。木と茂みは葉のかたまり（玉）ごとに光を当て（_clumps）、岩は VoxelShade
  ui_text.gd         画面の文字（日本語のドット絵フォント PixelMplus 10px・12px）
  inventory_menu.gd  Tab で開くインベントリ画面（開いても世界は止まらない）。装備のページ（回る主人公の姿と枠、装備する品物と撃つ矢を選ぶ。choose(id)）、
                     ステータスのページ（ポイントを振る、次の技能まであと何ポイント。覚えると skill_learned）、設定のページ（難易度）
  damage_popup.gd    当たったときに出るダメージの数字
  hero_model.gd      主人公の絵（2026-12-29 から art/sprites/hero）。clip_of が、手に持つ物の種類と姿の名前（HeroAnim の pose）から動きを選ぶ。
                     防具・剣・弓・鉄球・杖の玉・★の装い（STYLES）は色の入れかえ（skins）。field.gd の held_look が手に持つ物を決める（鉄球は持っている間だけ）
  hero_anim.gd       主人公の動き（RefCounted）。どの姿の、はじめから何秒目かを決める。歩きは歩いた距離で進む（5pxごと）。剣は続けて振ると slash → slash2 → slash3（CHAIN）。
                     TIMES は見せきる秒と余韻の終わりの秒（絵のコマの時間と合うか test_hero_anim が確かめる）。倒れる・落ちるは revive まで
  dir_anim.gd・folk_anim.gd  敵・ぬし・場面の人の絵を時間で進める（構え・当てる・振り抜く）／町の人の立つ・しぐさ・歩く（2026-12-29）
  props.gd           主人公以外の物の模型（主人公と同じ細かさ、VoxelShade の影）：矢（傾きを PI/12 ごと）・たき火（炎を3つ替えてゆらめく）・宝箱・墓・門（丸太の柵）・
                     拾いもの・出口の矢印・魔法の弾・敵の弾・炎・火柱・炎の雨・狙いの印。field.gd の _marker で置く小物は暗いふちを付ける（炎や弾は光っているので影もふちもなし）
  ball.gd            鉄球の見た目。放すと手元から落とした点へ山なりに落ち、着くと土ぼこり（impact_dust.gd）と画面のゆれ
fonts/           PixelMplus（M+ FONT LICENSE。商用利用・再配布が自由）とライセンスの文。*.import はぼかさない設定なので git に入れている
scripts/areas/   51エリアのデータ（tools/area_maps/gen.py の生成物）と continent.gd（大陸をまとめる、START_AREA・START_CELL）
  gimmick.gd（scripts/rules/）  仕掛け（14種。2026-12-29 に入れかえた）。close / open で地図を変え、by_ball・by_arrow・by_sword・by_spin・by_magic・by_bomb で開くか決める。
                     CRYSTAL・PILLAR・TREE は heights の高さになる。guard は鉤縄がかからないマス、dir は向き、prize は宝のマス
  tree_fall.gd・launch_board.gd・twin_arch.gd・grass_fire.gd・flood.gd・thief.gd（scripts/rules/）  新しい6つの仕掛けのルール（2026-12-29）
  field_gimmicks.gd・gimmick_props.gd（scripts/game/）  その6つの、遊ぶときの動きと模型（2026-12-29）
  world_map_view.gd（scripts/game/）  M キーの全体マップ
  shop_menu.gd（scripts/game/）  お店と鍛冶屋の画面
  boss.gd（scripts/game/）  ボスの動き（名前で戦い方が変わる。phase 2 で技が増える。hit_rule・touch_hurts）。boss_models.gd が姿、boss_decoy.gd は宝箱の王のにせもの
  enemy.gd（scripts/game/）  敵の種類ごとの動き（跳びかかり・急降下・突進・弾ける・突き・山なりの石 lobbed・瞬間移動・擬態）。enemy_models.gd が姿（2倍の細かさ）
  dialogue_box.gd・travel_menu.gd（scripts/game/）  話す画面（CanvasLayer 12、開いている間は世界が止まる）と、たき火から移る画面
  hud.gd・item_icons.gd・item_tip.gd（scripts/game/）  いのちとマナのバー・手に持つ物の箱、品物のアイコン、カーソルで出る説明
  compass.gd（scripts/game/）  方位の絵（画面の右上と全体マップで使う）
  title_menu.gd・pause_menu.gd・settings_panel.gd・journal_panel.gd・hook_rope.gd（scripts/game/）  タイトル画面・止める画面（Esc）・設定の欄・記録のページ・鉤縄の縄の絵
  hit_spark.gd・defeat_fx.gd・level_up_fx.gd・rune_shimmer.gd（scripts/game/）  当たりの火花・倒れた敵が飛ぶ・レベルの光・瞳の印の光の粒（2026-11-29。本当の秒で進む）
  overlap_sorter.gd（scripts/game/）  すべての絵の refresh のあとに StackSprite.order_overlaps を呼ぶ（2026-11-30、process_priority 1000）。長い体が手前の地面で切れないように並べ直す（2026-12-26）
  pad_cursor.gd（scripts/game/）  ゲームパッドの右スティックでカーソル、RT で左クリック、十字キー・Start（2026-11-29）
cutscene.gd・actor_sprite.gd・actor_models.gd・scene_overlay.gd・field_scenes.gd（scripts/game/）  イベントシーンを演じる・人の絵・人と目と灯りの模型・黒い帯と頭の上の印と光の粒・いつ始めるか（2026-12-22）
field_magic.gd・field_hazards.gd・field_story.gd・enemy_moves.gd・boss_specials.gd（scripts/game/）  field.gd・enemy.gd・boss.gd から分けたもの（2026-12 Antigravity）
field_trial.gd・field_elite.gd・field_stars.gd（scripts/game/）  試練の階段・二つ名の魔物・★の挑戦と踏破のごほうびと装い（2026-12-24）
field_requests.gd・field_shrine.gd・field_after.gd・steam_bridge.gd（scripts/game/）  頼みごと・祠・クリアのあとと実績・Steam へのつなぎ（2026-12-24）
scripts/audio/   効果音（2026-11-26）。sfx_synth.gd（SfxSynth：レシピから音を作る）と sfx.gd（Sfx：鳴らす、遠いほど小さい、history はテスト用）。曲（2026-11-27）は bgm_synth.gd（BgmSynth）と bgm.gd（Bgm）
scripts/game/field.gd エリアを入れ替えるメインシーンの中身（enter_area・切り替え・死と再開・門・宝箱・UI・明かり）
scenes/field.tscn     メインシーン（試作3）
scenes/stage_01.tscn  試作1
tests/           GUTのテスト（test_*.gd）。tests/helpers/ はテスト用の道具（経路探索など）
addons/gut/      GUT 9.5.0（同梱。Godot 4.5向けだが、gut_loader.gd の1行を直して 4.7 で動かしている）
```

## 決まりごと

- 新しいゲームのルールは `scripts/rules/` に RefCounted クラスとして書き、先にGUTで失敗するテストを書いてから実装する（TDD）。
- 座標系：1マス＝16px、1段＝輪切り8枚＝画面で8px。ゲームの座標（画面の座標）は320×180。本当の画面は640×360で、シーンの根と CanvasLayer を2倍にして描く（`StackCamera.PIXEL_SCALE`・`apply_pixel_scale`）。ウィンドウへの拡大は整数倍のみ。
  主人公・小物・地形・敵・ボスは2倍の細かさで作り、`StackSprite.voxel_scale = 0.5` でボクセル1つを本当の画面の1pxで描く。マウスの位置は `get_local_mouse_position()`（ゲームの座標）で読む。
- カメラ：`world_to_screen` は -angle で回し、`screen_dir_to_world` は +angle で回す。符号をそろえること。
- 描画順：`z_index` は奥行き（カメラ基準で回したときのy）×8＋draw_bias で決める。動くものは足元の円がかかるマスのうち、同じ高さのマスの一番手前の中心で判定する（`StackSprite.sort_depth`。そうしないと、マスの奥側に立ったとき足元が床に隠れたり、手前のふちに立ったとき手前の床がかぶったりする。低いマスを数えると、崖の上の鉄球が下に立つキャラにかぶる）。木や岩は同じ奥行きならキャラより後（`Terrain.DECO_BIAS`）。
  そのままだと、奥のマスのふちに立つ主人公が手前のマスの村人や敵より後に描かれるので、24px 以内の動くものどうしは `StackSprite.order_overlaps` で本当の足元の奥行きの順に直す（2026-11-30）。
  地面の柱でない床（幻の橋の板）は、体ではないので `sort_map` を外して自分のマスの奥行きだけで並べる（`FieldStory.make_slabs`。体の決まりで並べると1マス手前へ出て、上に立つ主人公をかくす。2026-12-29）。
  その上での足元の影は、地面ではなく体の絵が描く（`GroundShadows.can_paint`）。画面の確認は `--phantom=on,0.2`（橋の真ん中に立ち、0.2 だけ回して見る）。
- コメントとコミットメッセージは日本語。
- UIの文字は日本語（`UiText` を使う。大きさは10pxか12pxのまま）。キーの名前は英字のまま。JIS第1・第2水準にない記号を使うときは、PixelMplus にあるか確かめる。

## 既知の小さな問題（未対応）

- 新しいエリアの地形・敵の数・ボスの強さ・値段は【提案】の仮の値で、まだ遊んで直していない。
- ゲームパッドは本物のパッドで確かめていない（クラウドにはパッドがない）。

## 進め方

ユーザーは superpowers のスキルで進めてきた。brainstorming → 設計の承認 → writing-plans → executing-plans（まとめてチェック方式）。実装に入る前に、必ず設計をユーザーに承認してもらうこと。
