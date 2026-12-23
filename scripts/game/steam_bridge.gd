class_name SteamBridge
extends RefCounted
## Steam へのつなぎ（2026-12-24）。GodotSteam（GDExtension）を入れると Steam という名前のシングルトンができるので、
## あればそこへ実績を送る。なければ何もしない（今はまだ入れていない。アプリの番号が決まってから）。

static func api() -> Object:
	return Engine.get_singleton("Steam") if Engine.has_singleton("Steam") else null

static func unlock(id: String, steam: Object = null) -> bool:
	var s := steam if steam != null else api()
	if s == null or not s.has_method("setAchievement"):
		return false
	s.call("setAchievement", id)
	if s.has_method("storeStats"):
		s.call("storeStats")
	return true
