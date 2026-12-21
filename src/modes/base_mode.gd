class_name ArachneMode
extends Node3D

signal completed(result: Dictionary)
signal notice(message: String)
signal sound_requested(kind: String)

var player: SilkPlayer
var city: ArachneCity
var profile: ArachneProfile
var catalog: ArachneCatalog
var clock := SessionClock.new()
var done: bool = false
var debug_used: bool = false
var title: String = ""
var objective: String = ""
var hint: String = ""
var target: Vector3 = Vector3.ZERO
var has_target: bool = false
var meter: float = -1.0
var meter_label: String = ""
var status: String = ""
var pins: PackedVector3Array = []

func start(context: Dictionary) -> void:
	player = context.player
	city = context.city
	profile = context.profile
	catalog = context.catalog
	done = false
	debug_used = false
	clock.reset()
	if player != null and is_instance_valid(player) and player.has_method("reset_telemetry"):
		player.reset_telemetry()

func physics_update(delta: float) -> void:
	clock.tick(delta)

func finish(result: Dictionary) -> void:
	if done:
		return
	done = true
	clock.running = false
	result["debug"] = debug_used
	result["time"] = clock.elapsed
	if player != null and is_instance_valid(player) and player.has_method("get_telemetry"):
		result["telemetry"] = player.get_telemetry()
	completed.emit(result)

func stop() -> void:
	clock.running = false
	player.control_multiplier = 1.0
	player.detach(false)

func on_silk_event(_kind: String) -> void:
	pass

func on_landed(_impact: float, _ground: bool) -> void:
	pass

func recover_boundary() -> void:
	player.teleport(city.safe_position(player.last_safe), player.yaw)
	notice.emit("A new thread. Returned to a safe rooftop.")

func make_beacon(at: Vector3, label: String, tint: Color = Color("f5d396")) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	root.position = at
	var mat := SilkGeometry.material(tint, 0.8, true)
	var ring := SilkGeometry.ring(root, 3.0, mat)
	ring.rotation_degrees.x = 90
	SilkGeometry.line(root, Vector3.ZERO, Vector3(0, 18, 0), 0.06, mat)
	var text := Label3D.new()
	text.text = label
	text.position.y = 6
	text.font_size = 48
	text.pixel_size = 0.015
	text.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	text.modulate = tint
	root.add_child(text)
	return root
