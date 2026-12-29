class_name Tint
extends RefCounted
## 敵とボスの色の合図（2026-11-29、桜井さんの原則 #132 色による区分）。
## 当たったら赤く光る。攻撃をためている間（よけるための合図）は白く点滅する。

const WIND_A := Color(1.45, 1.45, 1.45)
const WIND_B := Color(1.08, 1.08, 1.08)
const WIND_FLASH_A := 0.55  ## 白くしすぎると、ふりかぶった姿が見えない（2026-12-29）
const WIND_FLASH_B := 0.12
const HURT_COLOR := Color(1.0, 0.18, 0.18)
const BLINK_HZ := 7.0
## 敵とボスのふち（2026-11-29、#030 ぶつかる物を目立たせる）。主人公や小物の暗い紫のふちと分け、にぎやかな地面の上でも敵だとわかる赤黒
const ENEMY_OUTLINE := Color(0.5, 0.07, 0.09)
## 敵の足元の影の濃さ（ふつうは StackSprite.shadow_alpha の 0.3）
const ENEMY_SHADOW := 0.5

## t は進む時間（秒）。
## 当たった光の強さ（StackSprite.white_flash）。left は残りの秒数。はじめは真っ赤、終わりへ向けて弱くなる。
static func hurt_flash(left: float) -> float:
	if left <= 0.0:
		return 0.0
	return clampf(0.45 + left * 3.0, 0.0, 0.9)

static func windup(t: float) -> Color:
	return WIND_A if int(t * BLINK_HZ * 2.0) % 2 == 0 else WIND_B

## 攻撃をためている間の白い光の強さ（StackSprite.white_flash）。元の色に関わらず白く点滅する。
static func windup_flash(t: float) -> float:
	return WIND_FLASH_A if int(t * BLINK_HZ * 2.0) % 2 == 0 else WIND_FLASH_B
