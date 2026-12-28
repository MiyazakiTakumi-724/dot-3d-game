# 大陸のエリアの地図を作るスクリプト

`scripts/areas/` のエリアのデータ（continent.gd 以外の52ファイル）は、ここの `gen.py` が作ったもの。
地図・出口・敵・拾いものを直すときは、`gen.py` を直して作り直す（.gd を手で直すと、次に作り直したときに消える）。

```sh
cd tools/area_maps
python3 gen.py              # 52エリアを作って scripts/areas/*.gd に書き出す
python3 gen.py --preview    # preview_<エリア>.png も作る（Pillow が要る）
cd ../.. && ./run_tests.sh test_areas_layout.gd
```

- 大陸の上の置き方と出口のつながりは、`gen.py` の先頭の AREAS と LINKS（つながる2つのエリアと、大陸の上のマスの範囲）。EXITS は LINKS から作る。
- エリアの作り方は MAKERS の関数（make_mt_1 など）。地方ごとの飾りは THEME_DECO。仕掛けは pocket（宝を守る仕掛け。囲いは下ごしらえで、広げたあとの open_pockets が囲いのない小さな形 `_shapes` に置きかえる。2026-12-29）と barrier（帯を川で切り離す）、
  たき火の広場は plaza、ボスの居場所は boss、商人は merchant（お店の id）。ふつうのエリアは area()、休憩所は rest()。
  pocket の種類は CRACK・TARGET・PLATE（押し板 U と鉄格子 E）・CRYSTAL（水晶 Z と、せり上がる足場 raise_to）・PILLAR・GAZE と、下ごしらえの間だけの `SCAFFOLD`（THORNS・VINES・LEVER・BRITTLE・SEESAW・DRAIN）。
  2026-12-29：SCAFFOLD の23か所は、広げたあとの open_pockets・open_barriers が `NEW_KIND` の新しい仕掛け（TREE・LAUNCH・ARCH・GRASS・DAM・THIEF）に置きかえる（ゲームのデータに SCAFFOLD は出ない）。
  形と置く条件は `_shapes` と、その上の説明。前の2つを入れかえても、ほかの地形・敵・拾いものは変わらない。
  敵は spawn（地方ごとの種類 REGION_ENEMIES、段差を登らない敵には平地を作る）、拾いものは loot（地方ごとの LOOT、品物の id）。仕掛けの先は locked に入れ、つながりの確かめから外す（check_unlocked が、開けたら行けるかを確かめる）。
- 出口の両側の高さはそろえ、まわりへなだらかにつなぐ（ease_seam）。高さ -1 は島の外（塔の空）。
- 乱数の種は固定なので、同じスクリプトからは毎回同じ地図になる。
- 地形の作り方：ノイズで細かい段差 → 崖のある高台・台地 → 木や川の列で道を折り返す → 出口の前を平らにする → 敵1の平地 → つながりを確かめ、戻れないくぼみを茂みでふさぐ。
- 経路の目安：門を開けた後の帰りは30秒以内。エリアはせまく（ふつう16×16〜24×20、長いものでも32×14）。
- 2026-11-26（3回目の直し）：
  - 高低差を増やした（`HEIGHT_BOOST`・`MESA_RISE`）。ボスのまわり（半径4マス）は同じ高さの床にする（boss）。
  - すべてのエリアを作ったあと、大陸の列と行をランダムに選んで写し（`inflate_all`、種は `GROW_SEED`）、エリアを少し広くする。
    出口・敵・物・仕掛けの位置も一緒にずらすので、となりのエリアとのつながりはそのまま。
  - 町と休憩所のほかのエリアは、ふちをノイズで島の外にして、四角でない形にする（`roughen`。出口の道・物・仕掛けのまわりは残し、
    つながりが切れるときは外側から1マスずつ、切れないものだけ削る）。休憩所は広げたあともう一度せまくする（`recarve_rest`）。
- 2026-11-26（4回目の直し）：霧の谷（mv_1〜mv_6、地方の見た目 `mist`）を足した。物の記号 k は枯れ木（通れない）。
  村へ続く谷（mv_2。2026-12-27 までは村跡）は `keep_pad` で、広げたあとも広場をまるごと残す。
  灯りの村の跡（mv_5）は、広げたあとの地図に `village_ruin` が村を1マスずつ写す（場面の地図と同じ形。家や墓の場所は `VillagePlaces`）。
  エリアを足すときは、AREAS・LINKS・MAKERS と、`scripts/areas/continent.gd` の preload の並びに足す。
- 2026-12-28：戦うエリアをもう一度広げる `widen_all`（変えない所は `KEEP_SIZE`）、敵のまわりを平らにする `open_arenas`、平らすぎる所に段を作る `break_flats`。
  `LESSONS`・`KEEPSAKE_AT` のマスは、広げる前（inflate_all のあと）の数で書く。
- preview_*.png は git に入れない。
