extends SilkPlayer

var tick_count: int = 0
var tag: String = "default"
var failure: bool = false
var maximum_rope_error: float = 0.0

func _physics_process(delta: float) -> void:
	if tick_count >= 1200:
		return
	if tick_count == 120:
		Input.action_press("forward")
	if tick_count == 240:
		Input.action_press("reel_in")
	if tick_count == 360:
		Input.action_release("reel_in")
		Input.action_release("forward")
	if tick_count == 540:
		detach(true)
	if tick_count == 620:
		attach(Vector3(0, 60, -35))
	super._physics_process(delta)
	if attached:
		maximum_rope_error = maxf(maximum_rope_error, global_position.distance_to(anchor) - rope_length)
	if not global_position.is_finite() or not velocity.is_finite():
		failure = true
	tick_count += 1
	if tick_count == 1200:
		var output := {"position": [global_position.x, global_position.y, global_position.z],
			"velocity": [velocity.x, velocity.y, velocity.z], "ticks": tick_count,
			"max_rope_error": maximum_rope_error, "finite": not failure}
		var file := FileAccess.open("res://artifacts/trajectory-" + tag + ".json", FileAccess.WRITE)
		file.store_string(JSON.stringify(output))
		print("TRAJECTORY " + JSON.stringify(output))
		get_tree().quit.call_deferred(1 if failure or maximum_rope_error > 0.1 else 0)
