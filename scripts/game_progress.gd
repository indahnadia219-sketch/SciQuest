class_name GameProgress
extends RefCounted

## Menyimpan progres urutan level dan hasil skor akhir SciQuest.

const SAVE_PATH := "user://sciquest_progress.cfg"
static var _unlocked_level: int = -1

static var last_level: int = 1
static var last_quiz_correct: bool = false
static var last_got_gear: bool = false
static var last_stars: int = 0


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


static func compute_stars(quiz_correct: bool, got_gear: bool) -> int:
	if quiz_correct and got_gear:
		return 3
	if quiz_correct or got_gear:
		return 2
	return 0


static func finish_level(level_num: int, quiz_correct: bool, got_gear: bool) -> int:
	last_level = clampi(level_num, 1, 3)
	last_quiz_correct = quiz_correct
	last_got_gear = got_gear
	last_stars = compute_stars(quiz_correct, got_gear)
	if last_stars > 0:
		unlock_next(last_level)
	return last_stars


static func reset_progress() -> void:
	_unlocked_level = 1
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "unlocked_level", 1)
	cfg.save(SAVE_PATH)
