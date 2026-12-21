class_name ArachneSoundscape
extends Node

var voices: Array[AudioStreamPlayer] = []
var voice_index: int = 0
var sounds: Dictionary = {}

var music: AudioStreamPlayer
var music_base: AudioStreamPlayer
var music_districts: Array[AudioStreamPlayer] = []
var music_rush: AudioStreamPlayer

var wind: AudioStreamPlayer
var water_ambience: AudioStreamPlayer
var altitude_ambience: AudioStreamPlayer

var current_district: int = 0

func _ready() -> void:
	for bus: String in ["SFX", "Music"]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	sounds = {
		"attach": _tone([440.0, 660.0], 0.14),
		"release": _tone([820.0, 390.0], 0.10),
		"ring": _tone([523.25, 659.25, 783.99], 0.4),
		"pickup": _tone([659.25, 783.99, 1046.5], 0.45),
		"land": _tone([80.0, 55.0], 0.15),
		"recover": _tone([220.0, 440.0, 880.0], 0.3),
		"blocked": _tone([180.0, 130.0], 0.18),
		"success": _tone([523.25, 659.25, 783.99, 1046.5], 0.8),
		"failure": _tone([330.0, 293.66, 220.0], 0.65),
		"jump": _tone([180.0, 280.0], 0.12),
		"mantle": _tone([330.0, 440.0, 587.33], 0.16),
		"wall_kick": _tone([220.0, 370.0], 0.12),
		"boost": _tone([330.0, 440.0, 660.0, 880.0], 0.28),
		"water_splash": _tone([130.0, 80.0, 48.0], 0.32),
		"shutter": _shutter(),
		"ui_click": _tone([659.25, 880.0], 0.05),
		"ui_hover": _tone([1046.5], 0.02),
		"dive": _tone([140.0, 95.0, 65.0], 0.28),
		"trick": _tone([587.33, 739.99, 880.0, 1174.66], 0.32),
		"loop": _tone([330.0, 440.0, 587.33, 659.25, 880.0], 0.28),
		"graze": _tone([880.0, 1174.66], 0.12),
		"slingshot": _tone([220.0, 440.0, 660.0, 990.0], 0.25),
	}
	for index in 8:
		var voice := AudioStreamPlayer.new()
		voice.bus = "SFX"
		add_child(voice)
		voices.append(voice)

	# Base harmonic pad
	music_base = AudioStreamPlayer.new()
	music_base.bus = "Music"
	music_base.stream = _stem_base()
	music_base.volume_db = -18.0
	add_child(music_base)
	music_base.play()
	music = music_base

	# District stems: 0 = Loom Quarter, 1 = Canal Ward, 2 = Crown Heights
	var district_streams: Array[AudioStreamWAV] = [_stem_loom(), _stem_canal(), _stem_crown()]
	for d in 3:
		var d_player := AudioStreamPlayer.new()
		d_player.bus = "Music"
		d_player.stream = district_streams[d]
		d_player.volume_db = -17.0 if d == 0 else -60.0
		add_child(d_player)
		d_player.play()
		music_districts.append(d_player)

	# Momentum rush stem
	music_rush = AudioStreamPlayer.new()
	music_rush.bus = "Music"
	music_rush.stream = _stem_rush()
	music_rush.volume_db = -60.0
	add_child(music_rush)
	music_rush.play()

	# Environmental audio
	wind = AudioStreamPlayer.new()
	wind.bus = "SFX"
	wind.stream = _wind()
	wind.volume_db = -60.0
	add_child(wind)
	wind.play()

	water_ambience = AudioStreamPlayer.new()
	water_ambience.bus = "SFX"
	water_ambience.stream = _water()
	water_ambience.volume_db = -60.0
	add_child(water_ambience)
	water_ambience.play()

	altitude_ambience = AudioStreamPlayer.new()
	altitude_ambience.bus = "SFX"
	altitude_ambience.stream = _altitude()
	altitude_ambience.volume_db = -60.0
	add_child(altitude_ambience)
	altitude_ambience.play()

func apply_settings(settings: Dictionary) -> void:
	for entry: Array in [["Master", "master_volume"], ["SFX", "sfx_volume"], ["Music", "music_volume"]]:
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(entry[0]), linear_to_db(maxf(0.0001, float(settings[entry[1]]))))

func play(kind: String) -> void:
	if not sounds.has(kind):
		return
	var voice := voices[voice_index % voices.size()]
	voice_index += 1
	voice.stream = sounds[kind]
	voice.volume_db = -12 if kind != "land" else -20
	voice.play()

func update_wind(speed: float, enabled: bool) -> void:
	update_ambience(1.0 / 60.0, speed, 30.0, 0, false, enabled)

func update_ambience(delta: float, speed: float, height: float, district: int, near_water: bool, enabled: bool) -> void:
	current_district = clampi(district, 0, 2)
	# Update wind volume and pitch based on speed
	var target_wind_db: float = -60.0 if not enabled else lerpf(-50.0, -16.0, clampf(speed / 65.0, 0.0, 1.0))
	wind.volume_db = lerpf(wind.volume_db, target_wind_db, delta * 6.0)
	wind.pitch_scale = 0.8 + minf(speed / 70.0, 0.7) + (0.12 if height > 55.0 else 0.0)

	# Update district stems (crossfade active district to -17 dB, inactive to -60 dB)
	for d in music_districts.size():
		var target_db: float = -17.0 if (enabled and d == current_district) else -60.0
		music_districts[d].volume_db = lerpf(music_districts[d].volume_db, target_db, delta * 2.5)

	# Update momentum rush stem (fades in above 20 m/s up to 60 m/s)
	var rush_target_db: float = -60.0
	if enabled and speed > 20.0:
		rush_target_db = lerpf(-38.0, -15.0, clampf((speed - 20.0) / 35.0, 0.0, 1.0))
	music_rush.volume_db = lerpf(music_rush.volume_db, rush_target_db, delta * 3.5)

	# Update canal water ambience
	var water_target_db: float = -60.0
	if enabled and near_water:
		water_target_db = lerpf(-45.0, -22.0, clampf((7.0 - height) / 7.0, 0.0, 1.0))
	water_ambience.volume_db = lerpf(water_ambience.volume_db, water_target_db, delta * 4.0)

	# Update high altitude ambience
	var alt_target_db: float = -60.0
	if enabled and height > 50.0:
		alt_target_db = lerpf(-48.0, -24.0, clampf((height - 50.0) / 45.0, 0.0, 1.0))
	altitude_ambience.volume_db = lerpf(altitude_ambience.volume_db, alt_target_db, delta * 3.0)

func _tone(notes: Array, duration: float) -> AudioStreamWAV:
	var count := int(duration * 22050)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	for index in count:
		var time := float(index) / 22050
		var part := mini(int(time / duration * notes.size()), notes.size() - 1)
		var envelope := minf(time * 90, 1.0) * pow(1.0 - time / duration, 2.0)
		var sample := sin(TAU * float(notes[part]) * time) + sin(TAU * float(notes[part]) * time * 2.0) * 0.18
		bytes.encode_s16(index * 2, int(clampi(int(sample * envelope * 16000), -32767, 32767)))
	return _stream(bytes, false)

func _shutter() -> AudioStreamWAV:
	var duration := 0.09
	var count := int(duration * 22050)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	for index in count:
		var time := float(index) / 22050
		var sample := 0.0
		if time < 0.03:
			var env := minf(time * 350.0, 1.0) * (1.0 - time / 0.03)
			sample = (sin(TAU * 1400.0 * time) + sin(TAU * 2200.0 * time) * 0.4) * env
		elif time > 0.045:
			var t2 := time - 0.045
			var dur2 := 0.045
			var env2 := minf(t2 * 280.0, 1.0) * pow(1.0 - t2 / dur2, 1.5)
			sample = (sin(TAU * 520.0 * t2) + sin(TAU * 880.0 * t2) * 0.3) * env2
		bytes.encode_s16(index * 2, int(clampi(int(sample * 24000), -32767, 32767)))
	return _stream(bytes, false)

func _stream(bytes: PackedByteArray, loop: bool) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 22050
	stream.data = bytes
	if loop:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = bytes.size() / 2
	return stream

func _stem_base() -> AudioStreamWAV:
	var duration := 8.0
	var count := int(duration * 22050)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var chord_roots := [146.83, 116.54, 130.81, 130.81]
	var chord_fifths := [220.00, 174.61, 196.00, 164.81]
	var inv_rate := 1.0 / 22050.0
	for index in count:
		var time := float(index) * inv_rate
		var bar := int(time / 2.0) % 4
		var f1: float = chord_roots[bar]
		var f2: float = chord_fifths[bar]
		var pad := (sin(TAU * f1 * time) + sin(TAU * f1 * 1.002 * time) * 0.7 + sin(TAU * f2 * time) * 0.6) * 0.16
		var fade := minf(time * 2.5, 1.0) * minf((duration - time) * 2.5, 1.0)
		bytes.encode_s16(index * 2, int(clampi(int(pad * fade * 16000), -32767, 32767)))
	return _stream(bytes, true)

func _stem_loom() -> AudioStreamWAV:
	var duration := 8.0
	var count := int(duration * 22050)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var notes := [146.83, 220.0, 174.61, 220.0, 261.63, 220.0, 293.66, 261.63, 146.83, 220.0, 174.61, 261.63, 220.0, 174.61, 146.83, 110.0]
	var n_size := notes.size()
	var inv_rate := 1.0 / 22050.0
	for index in count:
		var time := float(index) * inv_rate
		var beat := int(time / 0.25)
		var local := fmod(time, 0.25)
		var freq: float = notes[beat % n_size]
		var pluck := (sin(TAU * freq * time) + sin(TAU * freq * 2.0 * time) * 0.28) * exp(-local * 12.0) * minf(local * 120.0, 1.0)
		var tick := sin(TAU * 1100.0 * time) * exp(-local * 40.0) * 0.05
		var fade := minf(time * 2.5, 1.0) * minf((duration - time) * 2.5, 1.0)
		bytes.encode_s16(index * 2, int(clampi(int((pluck * 0.42 + tick) * fade * 16000), -32767, 32767)))
	return _stream(bytes, true)

func _stem_canal() -> AudioStreamWAV:
	var duration := 8.0
	var count := int(duration * 22050)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var notes := [174.61, 220.0, 261.63, 329.63, 392.0, 329.63, 261.63, 220.0, 196.0, 261.63, 293.66, 349.23, 440.0, 349.23, 293.66, 261.63]
	var n_size := notes.size()
	var inv_rate := 1.0 / 22050.0
	for index in count:
		var time := float(index) * inv_rate
		var beat := int(time / 0.125)
		var local := fmod(time, 0.125)
		var freq: float = notes[beat % n_size]
		var chime := (sin(TAU * freq * time) + sin(TAU * freq * 2.01 * time) * 0.25) * exp(-local * 6.5) * minf(local * 100.0, 1.0)
		var fade := minf(time * 2.5, 1.0) * minf((duration - time) * 2.5, 1.0)
		bytes.encode_s16(index * 2, int(clampi(int(chime * 0.36 * fade * 16000), -32767, 32767)))
	return _stream(bytes, true)

func _stem_crown() -> AudioStreamWAV:
	var duration := 8.0
	var count := int(duration * 22050)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var notes := [440.0, 523.25, 587.33, 659.25, 783.99, 659.25, 587.33, 523.25]
	var n_size := notes.size()
	var inv_rate := 1.0 / 22050.0
	for index in count:
		var time := float(index) * inv_rate
		var beat := int(time / 1.0)
		var freq: float = notes[beat % n_size]
		var vib := sin(time * 6.0) * 2.0
		var local := fmod(time, 1.0)
		var tone := (sin(TAU * (freq + vib) * time) + sin(TAU * (freq * 2.0 + vib) * time) * 0.2) * exp(-local * 2.2) * minf(local * 30.0, 1.0)
		var fade := minf(time * 2.5, 1.0) * minf((duration - time) * 2.5, 1.0)
		bytes.encode_s16(index * 2, int(clampi(int(tone * 0.30 * fade * 16000), -32767, 32767)))
	return _stream(bytes, true)

func _stem_rush() -> AudioStreamWAV:
	var duration := 8.0
	var count := int(duration * 22050)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var roots := [73.41, 58.27, 87.31, 65.41]
	var inv_rate := 1.0 / 22050.0
	for index in count:
		var time := float(index) * inv_rate
		var bar := int(time / 2.0) % 4
		var root: float = roots[bar]
		var local := fmod(time, 0.125)
		var bass := sin(TAU * root * time) * exp(-local * 8.0) * minf(local * 150.0, 1.0)
		var sizzle := sin(TAU * 1600.0 * time) * exp(-local * 30.0) * 0.05
		var fade := minf(time * 2.5, 1.0) * minf((duration - time) * 2.5, 1.0)
		bytes.encode_s16(index * 2, int(clampi(int((bass * 0.52 + sizzle) * fade * 18000), -32767, 32767)))
	return _stream(bytes, true)

func _wind() -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(22050 * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5123
	var smoothed := 0.0
	for index in 22050:
		smoothed = lerpf(smoothed, rng.randf_range(-1, 1), 0.15)
		var envelope := sin(PI * float(index) / 22050)
		bytes.encode_s16(index * 2, int(clampi(int(smoothed * envelope * 22000), -32767, 32767)))
	return _stream(bytes, true)

func _water() -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(22050 * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7391
	var smoothed := 0.0
	for index in 22050:
		var time := float(index) / 22050.0
		smoothed = lerpf(smoothed, rng.randf_range(-1, 1), 0.05)
		var lfo := 0.7 + 0.3 * sin(TAU * 1.5 * time)
		var envelope := sin(PI * float(index) / 22050)
		bytes.encode_s16(index * 2, int(clampi(int(smoothed * lfo * envelope * 22000), -32767, 32767)))
	return _stream(bytes, true)

func _altitude() -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(22050 * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9182
	for index in 22050:
		var time := float(index) / 22050.0
		var air := (sin(TAU * 1320.0 * time) * 0.25 + sin(TAU * 1760.0 * time) * 0.18 + rng.randf_range(-0.06, 0.06))
		var envelope := sin(PI * float(index) / 22050)
		bytes.encode_s16(index * 2, int(clampi(int(air * envelope * 18000), -32767, 32767)))
	return _stream(bytes, true)

func _exit_tree() -> void:
	for voice: AudioStreamPlayer in voices:
		if is_instance_valid(voice):
			voice.stop()
			voice.stream = null
	for p: AudioStreamPlayer in [music_base, music_rush, wind, water_ambience, altitude_ambience]:
		if is_instance_valid(p):
			p.stop()
			p.stream = null
	for d_player: AudioStreamPlayer in music_districts:
		if is_instance_valid(d_player):
			d_player.stop()
			d_player.stream = null
	sounds.clear()
