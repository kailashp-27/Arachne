extends SceneTree

var game: ArachneGame
var ticks: int = 0
var resets: int = 0
var maximum_chunks: int = 0
var maximum_nodes: int = 0
var start_memory: float = 0
var peak_memory: float = 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	game = ArachneGame.new()
	game.ignore_focus_loss = true
	root.add_child(game)
	await game.begin_mode("freeroam", 0)
	game.mode.debug_used = true
	Input.action_press("forward")
	Input.action_press("grapple")
	start_memory = Performance.get_monitor(Performance.MEMORY_STATIC)
	physics_frame.connect(_tick)

func _tick() -> void:
	ticks += 1
	if not game.player.global_position.is_finite() or not game.player.velocity.is_finite():
		push_error("Non-finite movement during soak")
		quit(1)
		return
	if ticks % 240 == 0:
		# Exercise reattachment and every district/chunk, rather than waiting for a bot to solve routes.
		var cell := Vector2i((ticks / 240 * 3) % 23, (ticks / 240 * 5) % 23)
		if not game.city.buildings.has(cell):
			cell.x = 11
		var at := game.city.roof(cell)
		game.city.stream_around(at, [], true)
		game.player.teleport(at)
		resets += 1
	maximum_chunks = maxi(maximum_chunks, game.city.loaded.size())
	maximum_nodes = maxi(maximum_nodes, int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))
	peak_memory = maxf(peak_memory, Performance.get_monitor(Performance.MEMORY_STATIC))
	if ticks >= 72000:
		var output := {"simulated_seconds": 600, "physics_ticks": ticks, "relocations": resets,
			"maximum_chunks": maximum_chunks, "maximum_nodes": maximum_nodes,
			"start_static_mb": start_memory / 1048576, "peak_static_mb": peak_memory / 1048576,
			"end_static_mb": Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576,
			"finite": true}
		var file := FileAccess.open("res://artifacts/soak.json", FileAccess.WRITE)
		file.store_string(JSON.stringify(output, "\t"))
		print("SOAK " + JSON.stringify(output))
		physics_frame.disconnect(_tick)
		quit.call_deferred(0 if maximum_chunks <= 25 else 1)
