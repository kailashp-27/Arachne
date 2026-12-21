extends SceneTree

func _initialize() -> void:
	_start.call_deferred()

func _start() -> void:
	ArachneInput.configure({})
	var world := Node3D.new()
	root.add_child(world)
	var player := load("res://tests/probe_player.gd").new() as SilkPlayer
	world.add_child(player)
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--probe-tag="):
			player.set("tag", argument.get_slice("=", 1))
	player.teleport(Vector3(0, 20, 35))
	player.velocity = Vector3(22, 0, -3)
	player.attach(Vector3(0, 60, 0))
	player.active = true
