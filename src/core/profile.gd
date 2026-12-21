class_name ArachneProfile
extends RefCounted

signal write_failed(message: String)

const SAVE_VERSION := 1
var directory: String = "user://"
var data: Dictionary = {}
var settings: Dictionary = {
	"sensitivity": 0.0024, "invert_y": false, "fov": 76.0,
	"ui_scale": 1.0, "master_volume": 0.75, "sfx_volume": 0.8,
	"music_volume": 0.45, "reduced_motion": false, "camera_bank": true,
	"grapple_toggle": false, "bindings": {}, "fullscreen": false,
	"gamepad_vibration": true, "controller_sensitivity": 2.8,
	"telemetry_hud": false, "compass_hud": true,
	"sky_atmosphere": "dynamic",
	"ghost_mode": "personal_best",
	"reticle_style": "dynamic",
	"speed_lines": true,
	"landing_camera_dip": true,
	"dynamic_fov": true,
	"high_contrast_hud": false,
}

func _init(path: String = "user://") -> void:
	directory = path
	reset_data()

func reset_data() -> void:
	data = {"version": SAVE_VERSION, "tutorial": false, "records": {}, "missions": {},
		"collected": [], "discovered": [], "restored": [], "equipped": {}, "record_versions": {},
		"mastery": {"style_points": 0, "highest_combo": 1, "tricks": 0}}

func load_profile() -> void:
	var loaded := _read_json(directory.path_join("progress.json"))
	if not valid_progress(loaded):
		loaded = _read_json(directory.path_join("progress.json.bak"))
	if valid_progress(loaded):
		for key: String in data:
			if loaded.has(key):
				data[key] = loaded[key]
	var config := ConfigFile.new()
	var config_error := config.load(directory.path_join("settings.cfg"))
	if config_error != OK:
		config_error = config.load(directory.path_join("settings.cfg.bak"))
	if config_error == OK:
		for key: String in settings:
			var value: Variant = config.get_value("settings", key, settings[key])
			if value is float and not is_finite(value):
				continue
			if typeof(value) == typeof(settings[key]) or ((value is int or value is float) and settings[key] is float):
				settings[key] = value
	settings.sensitivity = clampf(float(settings.sensitivity), 0.0005, 0.008)
	settings.controller_sensitivity = clampf(float(settings.get("controller_sensitivity", 2.8)), 0.5, 6.0)
	settings.gamepad_vibration = bool(settings.get("gamepad_vibration", true))
	settings.telemetry_hud = bool(settings.get("telemetry_hud", false))
	settings.compass_hud = bool(settings.get("compass_hud", true))
	settings.sky_atmosphere = str(settings.get("sky_atmosphere", "dynamic"))
	if settings.sky_atmosphere not in ["dynamic", "dawn", "noon", "dusk", "night"]:
		settings.sky_atmosphere = "dynamic"
	settings.ghost_mode = str(settings.get("ghost_mode", "personal_best"))
	if settings.ghost_mode not in ["personal_best", "gold_pace", "silver_pace", "bronze_pace", "off"]:
		settings.ghost_mode = "personal_best"
	settings.reticle_style = str(settings.get("reticle_style", "dynamic"))
	if settings.reticle_style not in ["dynamic", "dot", "crosshair", "diamond", "bracket"]:
		settings.reticle_style = "dynamic"
	settings.speed_lines = bool(settings.get("speed_lines", true))
	settings.landing_camera_dip = bool(settings.get("landing_camera_dip", true))
	settings.dynamic_fov = bool(settings.get("dynamic_fov", true))
	settings.high_contrast_hud = bool(settings.get("high_contrast_hud", false))
	settings.fov = clampf(float(settings.fov), 60, 105)
	settings.ui_scale = clampf(float(settings.ui_scale), 0.8, 1.3)
	for key: String in ["master_volume", "sfx_volume", "music_volume"]:
		settings[key] = clampf(float(settings[key]), 0, 1)
	if not settings.bindings is Dictionary:
		settings.bindings = {}

static func valid_progress(value: Dictionary) -> bool:
	var version: Variant = value.get("version", -1)
	if not (version is int or version is float) or float(version) != SAVE_VERSION:
		return false
	for key: String in ["records", "missions", "equipped"]:
		if not value.get(key) is Dictionary:
			return false
	for key: String in ["collected", "discovered", "restored"]:
		if not value.get(key) is Array:
			return false
	for key: String in ["records", "missions"]:
		for id: Variant in value[key]:
			var score: Variant = value[key][id]
			if not id is String or not (score is int or score is float) or not is_finite(float(score)) or float(score) < 0:
				return false
	for key: String in ["collected", "restored"]:
		var seen := {}
		for id: Variant in value[key]:
			if not id is String or seen.has(id):
				return false
			seen[id] = true
	for district: Variant in value.discovered:
		if not (district is int or district is float) or float(district) != floorf(float(district)) or int(district) < 0 or int(district) > 2:
			return false
	for category: Variant in value.equipped:
		if not category is String or not value.equipped[category] is String:
			return false
	if value.has("record_versions") and not value.record_versions is Dictionary:
		return false
	if value.has("mastery") and not value.mastery is Dictionary:
		return false
	return value.get("tutorial") is bool

func record_style(points: int, tricks: int, combo: int) -> void:
	if not data.has("mastery") or not data.mastery is Dictionary:
		data["mastery"] = {"style_points": 0, "highest_combo": 1, "tricks": 0}
	data.mastery.style_points = int(data.mastery.get("style_points", 0)) + points
	data.mastery.tricks = int(data.mastery.get("tricks", 0)) + tricks
	data.mastery.highest_combo = maxi(int(data.mastery.get("highest_combo", 1)), combo)
	save_progress()

func save_progress() -> bool:
	return _atomic_write(directory.path_join("progress.json"), JSON.stringify(data, "\t"))

func save_settings() -> bool:
	var config := ConfigFile.new()
	for key: String in settings:
		config.set_value("settings", key, settings[key])
	return _atomic_write(directory.path_join("settings.cfg"), config.encode_to_text())

func collect(id: String) -> bool:
	if id in data.collected:
		return false
	data.collected.append(id)
	save_progress()
	return true

func restore_activity(id: String) -> void:
	if id not in data.restored:
		data.restored.append(id)
		save_progress()

func record_course(id: String, time: float, signature: String = "") -> bool:
	var version := MovementConfig.VERSION + signature
	var previous: float = float(data.records.get(id, INF))
	if not signature.is_empty() and data.record_versions.get(id, "") != version:
		previous = INF
	if time >= previous:
		return false
	data.records[id] = time
	data.record_versions[id] = version
	save_progress()
	return true

func course_best(course: CourseDefinition) -> float:
	if data.record_versions.get(course.id, "") != MovementConfig.VERSION + course.signature():
		return INF
	return float(data.records.get(course.id, INF))

func save_ghost(course: CourseDefinition, frames: Array) -> bool:
	return _atomic_write(directory.path_join(course.id + ".ghost.json"), JSON.stringify({
		"course": course.signature(), "movement": MovementConfig.VERSION, "frames": frames}))

func load_ghost(course: CourseDefinition) -> Array:
	var ghost := _read_json(directory.path_join(course.id + ".ghost.json"))
	if ghost.get("course") != course.signature() or ghost.get("movement") != MovementConfig.VERSION:
		return []
	var frames: Variant = ghost.get("frames", [])
	if not frames is Array:
		return []
	var last_time := -1.0
	for frame: Variant in frames:
		if not frame is Array or frame.size() != 6:
			return []
		for index: int in range(5):
			if not (frame[index] is float or frame[index] is int) or not is_finite(float(frame[index])):
				return []
		if not frame[5] is bool or float(frame[0]) < last_time or float(frame[0]) < 0:
			return []
		last_time = float(frame[0])
	return frames

func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parser := JSON.new()
	if parser.parse(file.get_as_text()) != OK or not parser.data is Dictionary:
		return {}
	return parser.data

func _atomic_write(path: String, contents: String) -> bool:
	var absolute := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(absolute.get_base_dir()):
		write_failed.emit("The save directory is a file. Your previous save is preserved.")
		return false
	if DirAccess.make_dir_recursive_absolute(absolute.get_base_dir()) != OK:
		write_failed.emit("Cannot create save directory. Progress remains in memory.")
		return false
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		write_failed.emit("Cannot write save. Check free space and folder access.")
		return false
	file.store_string(contents)
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK:
		write_failed.emit("Save write failed. Your previous save is preserved.")
		return false
	var preserve_existing_backup := path.ends_with("progress.json") and not valid_progress(_read_json(path))
	if FileAccess.file_exists(path) and not preserve_existing_backup:
		if DirAccess.copy_absolute(absolute, absolute + ".bak") != OK:
			write_failed.emit("Cannot back up save. Your previous save is preserved.")
			return false
	if DirAccess.rename_absolute(absolute + ".tmp", absolute) != OK:
		write_failed.emit("Cannot replace save. Your previous save is preserved.")
		return false
	return true
