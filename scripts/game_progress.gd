class_name GameProgress
extends RefCounted

## Menyimpan progres urutan level SciQuest (Level 1 terbuka awal, Level 2 & 3 terkunci).

const SAVE_PATH := "user://sciquest_progress.cfg"
static var _unlocked_level: int = -1


static func get_unlocked_level() -> int:
	if _unlocked_level < 1:
		var cfg := ConfigFile.new()
		if cfg.load(SAVE_PATH) == OK:
			_unlocked_level = clampi(int(cfg.get_value("progress", "unlocked_level", 1)), 1, 3)
		else:
			_unlocked_level = 1
	return _unlocked_level


static func is_level_unlocked(level_num: int) -> bool:
	return level_num <= get_unlocked_level()


static func unlock_next(completed_level: int) -> void:
	var target := clampi(completed_level + 1, 1, 3)
	if target > get_unlocked_level():
		_unlocked_level = target
		var cfg := ConfigFile.new()
		cfg.set_value("progress", "unlocked_level", _unlocked_level)
		cfg.save(SAVE_PATH)
