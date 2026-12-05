extends RefCounted
## Low / Medium / High profiles, remembered between launches.

const PATH = "user://settings.cfg"
const DEFAULT_LEVEL = 1
const LEVELS = [
	{"name": "Low", "scale": 0.7, "shadows": false, "shadow_distance": 0.0,
			"grass": 28.0, "trees": 60.0, "far": 160.0, "mist": false},
	{"name": "Medium", "scale": 0.85, "shadows": true, "shadow_distance": 35.0,
			"grass": 40.0, "trees": 85.0, "far": 230.0, "mist": true},
	{"name": "High", "scale": 1.0, "shadows": true, "shadow_distance": 60.0,
			"grass": 58.0, "trees": 125.0, "far": 340.0, "mist": true},
]


static func load_level() -> int:
	var config = ConfigFile.new()
	if config.load(PATH) != OK:
		return DEFAULT_LEVEL
	var level: int = config.get_value("graphics", "level", DEFAULT_LEVEL)
	return clampi(level, 0, LEVELS.size() - 1)


static func save_level(level: int) -> void:
	var config = ConfigFile.new()
	config.load(PATH)
	config.set_value("graphics", "level", level)
	var error: int = config.save(PATH)
	if error != OK:
		push_warning("Could not save settings: %d" % error)
