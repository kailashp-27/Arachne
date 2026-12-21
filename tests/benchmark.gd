extends SceneTree

var game: ArachneGame
var frame_times: Array[float] = []
var last_frame: int = 0
var frame_count: int = 0
var peak_memory: float = 0
var start_time: int = 0
var warmup: int = 120

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	game = ArachneGame.new()
	game.ignore_focus_loss = true
	root.add_child(game)
	await game.begin_mode("freeroam", 0)
	game.mode.debug_used = true
	game.player.active = false
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	start_time = Time.get_ticks_usec()
	last_frame = start_time
	process_frame.connect(_frame)

func _frame() -> void:
	var now := Time.get_ticks_usec()
	var delta := float(now - last_frame) / 1000000
	last_frame = now
	frame_count += 1
	var elapsed := float(now - start_time) / 1000000
	# Reproducible flight through the three districts at roughly 60 m/s.
	game.player.global_position = Vector3(-300 + fmod(elapsed * 60, 600), 115, sin(elapsed * 0.18) * 180)
	game.player.yaw = -PI * 0.5
	game.player.pitch = -0.32
	game.player.velocity = Vector3(60, 0, 0)
	game.player.reset_physics_interpolation()
	if frame_count > warmup:
		frame_times.append(delta * 1000)
		peak_memory = maxf(peak_memory, Performance.get_monitor(Performance.MEMORY_STATIC))
	if frame_times.size() >= 900:
		frame_times.sort()
		var average := 0.0
		for time: float in frame_times:
			average += time / frame_times.size()
		var output := {"engine": Engine.get_version_info().string, "gpu": RenderingServer.get_video_adapter_name(),
			"resolution": str(root.size), "samples": frame_times.size(), "average_fps": 1000 / average,
			"p50_ms": frame_times[450], "p95_ms": frame_times[855], "p99_ms": frame_times[891],
			"peak_static_mb": peak_memory / 1048576, "resident_chunks": game.city.loaded.size(),
			"nodes": Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
			"draw_calls": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)}
		var file := FileAccess.open("res://artifacts/benchmark.json", FileAccess.WRITE)
		file.store_string(JSON.stringify(output, "\t"))
		print("BENCHMARK " + JSON.stringify(output))
		process_frame.disconnect(_frame)
		quit.call_deferred()
