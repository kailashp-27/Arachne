class_name CheckpointMode
extends ArachneMode

var course: CourseDefinition
var gate_index: int = 0
var rings: Array[Node3D] = []
var normals: PackedVector3Array = []
var frames: Array = []
var best_frames: Array = []
var frame_tick: int = 0
var ghost_index: int = 0
var ghost: Node3D
var reset_sample: bool = false
var penalty: float = 0.0
var gate_splits: Array[float] = []
var ghost_splits: Array[float] = []
var split_delta: float = 0.0
var has_split_delta: bool = false
var split_display_timer: float = 0.0

func start(context: Dictionary) -> void:
	super.start(context)
	course = context.definition
	title = course.title.to_upper()
	var facing := atan2(-(course.gates[0] - course.spawn).x, -(course.gates[0] - course.spawn).z)
	player.teleport(course.spawn, facing)
	pins = course.gates
	best_frames = profile.load_ghost(course)
	for index in course.gates.size():
		var previous := course.spawn if index == 0 else course.gates[index - 1]
		var normal := (course.gates[index] - previous).normalized()
		normals.append(normal)
		var ring := SilkGeometry.ring(self, course.radius, SilkGeometry.material(Color("8c9c9f"), 0.4, true))
		ring.position = course.gates[index]
		ring.look_at(ring.position + normal, Vector3.UP)
		rings.append(ring)
	var ghost_mode: String = str(profile.settings.get("ghost_mode", "personal_best"))
	var active_frames: Array = []
	var phantom_theme: String = "cyan"
	if ghost_mode != "off":
		if ghost_mode == "gold_pace":
			active_frames = SilkPhantom.generate_course_route(course, float(course.medals.x))
			phantom_theme = "gold"
		elif ghost_mode == "silver_pace":
			active_frames = SilkPhantom.generate_course_route(course, float(course.medals.y))
			phantom_theme = "silver"
		elif ghost_mode == "bronze_pace":
			active_frames = SilkPhantom.generate_course_route(course, float(course.medals.z))
			phantom_theme = "bronze"
		elif ghost_mode == "personal_best":
			if not best_frames.is_empty():
				active_frames = best_frames
				phantom_theme = "cyan"
			else:
				active_frames = SilkPhantom.generate_course_route(course, float(course.medals.x))
				phantom_theme = "gold"

	if not active_frames.is_empty():
		var phantom := SilkPhantom.new()
		add_child(phantom)
		phantom.setup(active_frames, false)
		phantom.set_ghost_theme(phantom_theme)
		ghost = phantom
		ghost.visible = false
		best_frames = active_frames
		_compute_ghost_splits()
	_refresh_gate()

func _compute_ghost_splits() -> void:
	ghost_splits.resize(course.gates.size())
	ghost_splits.fill(0.0)
	if best_frames.is_empty():
		return
	var f_idx := 0
	for g in course.gates.size():
		var gate_pos: Vector3 = course.gates[g]
		var min_dist: float = 999999.0
		var best_time: float = 0.0
		while f_idx < best_frames.size():
			var frame: Array = best_frames[f_idx]
			var f_pos := Vector3(float(frame[1]), float(frame[2]), float(frame[3]))
			var dist := f_pos.distance_to(gate_pos)
			if dist < min_dist:
				min_dist = dist
				best_time = float(frame[0])
			elif min_dist < course.radius * 3.0 and dist > min_dist + 5.0:
				break
			f_idx += 1
		ghost_splits[g] = best_time

func _refresh_gate() -> void:
	target = course.gates[gate_index]
	has_target = true
	objective = "Cross the first ring to start your time." if gate_index == 0 else "Weave through the rings in order."
	hint = "R restart · SHIFT reel in · E recovery · +3s for a rooftop reset"
	status = "GATE %02d / %02d" % [gate_index + 1, course.gates.size()]
	for index in rings.size():
		rings[index].visible = index >= gate_index
		var visual := rings[index].get_child(0) as MeshInstance3D
		visual.material_override = SilkGeometry.material(Color("f7d49a") if index == gate_index else Color("718c94"), 0.7, true)

func physics_update(delta: float) -> void:
	if done:
		return
	super.physics_update(delta)
	if split_display_timer > 0.0:
		split_display_timer = maxf(0.0, split_display_timer - delta)
		if split_display_timer <= 0.0:
			has_split_delta = false
	if clock.running:
		frame_tick += 1
		if frame_tick % 4 == 0 and frames.size() < 54000:
			_sample()
		_play_ghost()
	if SwingMath.gate_crossed(player.previous_position, player.global_position, target, normals[gate_index], course.radius):
		var crossed_gate := gate_index
		if crossed_gate == 0:
			clock.reset(true)
			_sample()
			gate_splits.clear()
			gate_splits.append(0.0)
		else:
			var split_time := clock.elapsed
			gate_splits.append(split_time)
			if crossed_gate < ghost_splits.size() and ghost_splits[crossed_gate] > 0.0:
				split_delta = split_time - ghost_splits[crossed_gate]
			else:
				var target_time: float = course.medals.x * (float(crossed_gate) / float(maxi(1, course.gates.size() - 1)))
				split_delta = split_time - target_time
			has_split_delta = true
			split_display_timer = 3.5
		sound_requested.emit("ring")
		gate_index += 1
		if gate_index >= course.gates.size():
			_sample()
			var personal_best := false
			if not debug_used:
				personal_best = profile.record_course(course.id, clock.elapsed, course.signature())
				if personal_best:
					profile.save_ghost(course, frames)
				profile.restore_activity(course.id)
			finish({"success": true, "title": course.title, "detail": "A new personal best. Your silk ghost awaits the next run." if personal_best else "The thread is complete. Find a smoother arc and try again.",
				"score": SwingMath.medal(clock.elapsed, course.medals), "personal_best": personal_best, "splits": gate_splits})
		else:
			_refresh_gate()

func _sample() -> void:
	var at := player.global_position
	frames.append([clock.elapsed, at.x, at.y, at.z, player.model.rotation.y, reset_sample])
	reset_sample = false

func _play_ghost() -> void:
	if ghost == null or best_frames.is_empty():
		return
	if ghost is SilkPhantom:
		var current_anchor := target if has_target else Vector3.ZERO
		(ghost as SilkPhantom).update_playback(clock.elapsed, current_anchor)
	else:
		ghost.visible = clock.elapsed <= float(best_frames[-1][0])
		while ghost_index + 1 < best_frames.size() and float(best_frames[ghost_index + 1][0]) <= clock.elapsed:
			ghost_index += 1
		var a: Array = best_frames[ghost_index]
		var b: Array = best_frames[mini(ghost_index + 1, best_frames.size() - 1)]
		var position_a := Vector3(a[1], a[2], a[3])
		var position_b := Vector3(b[1], b[2], b[3])
		var blend := clampf((clock.elapsed - float(a[0])) / maxf(0.001, float(b[0]) - float(a[0])), 0, 1)
		ghost.position = position_a if bool(b[5]) else position_a.lerp(position_b, blend)

func recover_boundary() -> void:
	var at := course.spawn if gate_index == 0 else city.safe_position(course.gates[gate_index - 1])
	player.teleport(at, player.yaw)
	if clock.running:
		clock.elapsed += 3.0
		penalty += 3.0
		reset_sample = true
		_sample()
	notice.emit("Thread recovered · +3.00 seconds")

func on_landed(_impact: float, ground: bool) -> void:
	if ground and not done:
		recover_boundary()
