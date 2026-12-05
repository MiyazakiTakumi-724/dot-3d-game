class_name Tint
extends RefCounted
## 敵とボスの色の合図（2026-11-29、桜井さんの原則 #132 色による区分）。
## 前は「攻撃をためている」と「当たった」が同じ白い光で、見分けられなかった。
## 当たったら白く光る。攻撃をためている間（よけるための合図）は赤く点滅する（ユーザーが決めた）。

const WIND_A := Color(2.0, 0.55, 0.4)
const WIND_B := Color(1.45, 0.8, 0.65)
## 当たった光の色（StackSprite.flash_color）
const HURT_COLOR := Color.WHITE
const BLINK_HZ := 7.0
## 敵とボスのふち（2026-11-29、#030 ぶつかる物を目立たせる）。主人公や小物の暗い紫のふちと分け、にぎやかな地面の上でも敵だとわかる赤黒
const ENEMY_OUTLINE := Color(0.5, 0.07, 0.09)
## 敵の足元の影の濃さ（ふつうは StackSprite.shadow_alpha の 0.3）
const ENEMY_SHADOW := 0.5

## t は進む時間（秒）。
## 当たった光の強さ（StackSprite.white_flash）。left は残りの秒数。はじめは真っ白、終わりへ向けて弱くなる。
static func hurt_flash(left: float) -> float:
	if left <= 0.0:
		return 0.0
	return clampf(0.45 + left * 3.0, 0.0, 0.9)

static func windup(t: float) -> Color:
	return WIND_A if int(t * BLINK_HZ * 2.0) % 2 == 0 else WIND_B
