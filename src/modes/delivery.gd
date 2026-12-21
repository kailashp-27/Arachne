class_name DeliveryMode
extends ArachneMode

var mission: MissionDefinition
var stop_index: int = 0
var carrying: bool = false
var beacon: Node3D
var airborne_distance: float = 0.0
var cargo_condition: float = 100.0
var cargo_visual: Node3D

func start(context: Dictionary) -> void:
	super.start(context)
	mission = context.definition
	title = mission.title.to_upper()
	player.teleport(mission.spawn)
	player.distance_airborne = 0
	pins = mission.stops
	clock.reset(true)
	_make_cargo()
	_refresh()

func _make_cargo() -> void:
	cargo_visual = Node3D.new()
	add_child(cargo_visual)
	cargo_visual.position = mission.stops[0]
	if mission.kind == "rescue":
		SilkGeometry.box(cargo_visual, Vector3(0.65, 0.9, 0.4), Vector3.ZERO, SilkGeometry.material(Color("a96c72")))
		SilkGeometry.sphere(cargo_visual, 0.28, Vector3.UP * 0.75, SilkGeometry.material(Color("d9b697")))
		for side: float in [-1.0, 1.0]:
			SilkGeometry.box(cargo_visual, Vector3(0.2, 0.6, 0.25), Vector3(side * 0.2, -0.6, 0), SilkGeometry.material(Color("4d586c")))
	else:
		SilkGeometry.box(cargo_visual, Vector3.ONE * 0.9, Vector3.ZERO, SilkGeometry.material(Color("ad805e")))
		SilkGeometry.box(cargo_visual, Vector3(0.95, 0.1, 0.95), Vector3.ZERO, SilkGeometry.material(Color("f0ce93"), 0.3, true))

func _refresh() -> void:
	if is_instance_valid(beacon):
		remove_child(beacon)
		beacon.queue_free()
	target = mission.stops[stop_index]
	has_target = true
	var label := "CITIZEN" if mission.kind == "rescue" else "PARCEL"
	beacon = make_beacon(target, ("PICK UP " if stop_index == 0 else "SAFE ARRIVAL" if mission.kind == "rescue" else "DELIVER ") + label)
	objective = "Reach the pickup rooftop." if stop_index == 0 else "Carry your promise to the marked rooftop."
	status = ("RESCUE" if mission.kind == "rescue" else "DELIVERY") + " · %d / %d" % [stop_index + 1, mission.stops.size()]
	hint = "Land near the beacon and press F. " + ("Reduced air control while carrying." if mission.kind == "rescue" else "Keep your momentum between stops.")

func physics_update(delta: float) -> void:
	if done:
		return
	super.physics_update(delta)
	if carrying:
		cargo_visual.position = player.global_position + Vector3(0, 0.25, 0.75).rotated(Vector3.UP, player.model.rotation.y)
		cargo_visual.rotation.y = player.model.rotation.y
	var remaining := mission.time_limit - clock.elapsed
	meter = remaining / mission.time_limit
	meter_label = "%05.1fs REMAINING · CARGO %d%%" % [maxf(0, remaining), int(cargo_condition)]
	if remaining <= 0:
		_fail("The city waited, but the promised time has passed.")
		return
	var nearby := player.global_position.distance_to(target) < 5.0
	var ready := nearby and player.velocity.length() < 7.0
	if nearby:
		hint = "F · " + ("PICK UP" if stop_index == 0 else "SAFE DROP-OFF") if ready else "Slow down to receive or deliver your load."
	if ready and Input.is_action_just_pressed("interact"):
		interact()

func interact() -> void:
	if done or player.global_position.distance_to(target) >= 5.0 or player.velocity.length() >= 7:
		return
	sound_requested.emit("pickup")
	stop_index += 1
	carrying = true
	player.control_multiplier = mission.carry_control
	if stop_index >= mission.stops.size():
		var score := int(maxf(0, mission.time_limit - clock.elapsed) * 20 + player.distance_airborne * 0.4 + cargo_condition * 10)
		if not debug_used:
			profile.data.missions[mission.id] = maxi(score, int(profile.data.missions.get(mission.id, 0)))
			profile.restore_activity(mission.id)
		finish({"success": true, "title": "A promise delivered", "detail": "Safe arrival. Time, airborne distance, and cargo condition contribute to your score.", "score": "%s POINTS" % score})
	else:
		_refresh()

func on_landed(impact: float, ground: bool) -> void:
	if not carrying or done:
		return
	if impact > 12:
		cargo_condition = maxf(0, cargo_condition - (impact - 12) * 2)
	if ground and impact > 18 and (mission.fragile or mission.kind == "rescue"):
		_fail("A hard ground impact broke the promise. Try a gentler arc.")

func _fail(detail: String) -> void:
	finish({"success": false, "title": "The thread slipped", "detail": detail, "score": "TRY AGAIN"})

func recover_boundary() -> void:
	if carrying and (mission.fragile or mission.kind == "rescue"):
		_fail("Your fragile load could not cross the city's boundary or water safely.")
	else:
		super.recover_boundary()
		cargo_condition = maxf(0, cargo_condition - 10)
