class_name SilkPlayer
extends CharacterBody3D

signal silk_event(kind: String)
signal landed(impact: float, on_ground: bool)

var config := MovementConfig.new()
var settings: Dictionary = {}
var city: ArachneCity
var active: bool = false
var attached: bool = false
var anchor: Vector3 = Vector3.ZERO
var rope_length: float = 0.0
var target: Vector3 = Vector3.ZERO
var target_valid: bool = false
var recovery_ready: bool = true
var control_multiplier: float = 1.0
var yaw: float = 0.0
var pitch: float = -0.12
var camera: Camera3D
var model: Node3D
var scarf: MeshInstance3D
var scarf_mesh := ImmediateMesh.new()
var scarf_points: Array[Vector3] = []
var scarf_initialized: bool = false
var rope_visual: MeshInstance3D
var rope_mesh := ImmediateMesh.new()
var anchor_pulse: float = 0.0
var trail_visual: MeshInstance3D
var trail_mesh := ImmediateMesh.new()
var trail_points: Array[Vector3] = []
var trail_clock: float = 0.0
var aim_clock: float = 0.0
var input_buffer: float = 0.0
var boost_cooldown: float = 0.0
var attached_time: float = 0.0
var toggle_requested: bool = false
var grapple_blocked_until_release: bool = false
var previous_position: Vector3 = Vector3.ZERO
var last_safe: Vector3 = Vector3.ZERO
var thread_mat: StandardMaterial3D
var trail_mat: StandardMaterial3D
var outfit_mat: StandardMaterial3D
var distance_airborne: float = 0.0
var arms: Array[MeshInstance3D] = []
var legs: Array[MeshInstance3D] = []
var animation_clock: float = 0.0
var anchor_visual: MeshInstance3D
var mantling: bool = false
var mantle_timer: float = 0.0
var mantle_start: Vector3 = Vector3.ZERO
var mantle_target: Vector3 = Vector3.ZERO
var mantle_dir: Vector3 = Vector3.FORWARD
var mantle_cooldown: float = 0.0
var wall_kick_cooldown: float = 0.0
var impact_dip: float = 0.0
var peak_speed: float = 0.0
var total_distance: float = 0.0
var silk_attachments: int = 0
var mantles_count: int = 0
var wall_kicks_count: int = 0
var acceleration_g: float = 1.0
var previous_velocity: Vector3 = Vector3.ZERO
var diving: bool = false
var dive_time: float = 0.0
var flip_timer: float = 0.0
var flip_duration: float = 0.45
var flip_used_this_airtime: bool = false
var loop_completed: bool = false
var graze_cooldown: float = 0.0
var combo_multiplier: int = 1
var combo_timer: float = 0.0
var total_style_points: int = 0
var total_tricks: int = 0
var highest_combo: int = 1
var last_trick_name: String = ""
var trick_display_timer: float = 0.0

func _ready() -> void:
	collision_layer = 4
	collision_mask = 3
	max_slides = 6
	floor_snap_length = 0.3
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.48
	capsule.height = 1.9
	collision.shape = capsule
	add_child(collision)
	model = Node3D.new()
	add_child(model)
	outfit_mat = SilkGeometry.material(Color("224b56"))
	thread_mat = SilkGeometry.material(Color("f6d49a"), 1.0, true)
	trail_mat = SilkGeometry.material(Color("d4bb8e"), 0.7, true)
	SilkGeometry.box(model, Vector3(0.78, 0.9, 0.45), Vector3(0, 0.05, 0), outfit_mat)
	SilkGeometry.sphere(model, 0.3, Vector3(0, 0.8, 0), SilkGeometry.material(Color("ddb79a")))
	SilkGeometry.sphere(model, 0.32, Vector3(0, 0.97, 0.05), SilkGeometry.material(Color("242b3a")))
	for side: float in [-1.0, 1.0]:
		legs.append(SilkGeometry.box(model, Vector3(0.22, 0.7, 0.25), Vector3(side * 0.23, -0.65, 0), outfit_mat))
		arms.append(SilkGeometry.box(model, Vector3(0.2, 0.8, 0.2), Vector3(side * 0.52, 0.1, 0), outfit_mat))
	scarf = MeshInstance3D.new()
	scarf.mesh = scarf_mesh
	scarf.material_override = thread_mat
	scarf.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if get_parent() != null:
		get_parent().add_child(scarf)
	else:
		add_child(scarf)
	rope_visual = MeshInstance3D.new()
	rope_visual.mesh = rope_mesh
	rope_visual.material_override = thread_mat
	rope_visual.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if get_parent() != null:
		get_parent().add_child(rope_visual)
	else:
		add_child(rope_visual)
	rope_visual.visible = false
	var anchor_sphere := SphereMesh.new()
	anchor_sphere.radius = 0.16
	anchor_sphere.height = 0.32
	anchor_sphere.radial_segments = 8
	anchor_sphere.rings = 4
	anchor_visual = MeshInstance3D.new()
	anchor_visual.mesh = anchor_sphere
	anchor_visual.material_override = thread_mat
	anchor_visual.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if get_parent() != null:
		get_parent().add_child(anchor_visual)
	else:
		add_child(anchor_visual)
	anchor_visual.visible = false
	trail_visual = MeshInstance3D.new()
	trail_visual.mesh = trail_mesh
	trail_visual.material_override = trail_mat
	trail_visual.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if get_parent() != null:
		get_parent().add_child(trail_visual)
	else:
		add_child(trail_visual)
	camera = Camera3D.new()
	camera.fov = config.base_fov
	camera.far = 1000
	camera.near = 0.15
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if get_parent() != null:
		get_parent().add_child(camera)
	else:
		add_child(camera)

func _exit_tree() -> void:
	if is_instance_valid(anchor_visual):
		anchor_visual.queue_free()
	if is_instance_valid(rope_visual):
		rope_visual.queue_free()
	if is_instance_valid(scarf):
		scarf.queue_free()
	if is_instance_valid(trail_visual):
		trail_visual.queue_free()
	if is_instance_valid(camera):
		camera.queue_free()

func teleport(at: Vector3, facing: float = 0.0) -> void:
	detach(false)
	scarf_initialized = false
	scarf_points.clear()
	global_position = at
	previous_position = at
	last_safe = at
	velocity = Vector3.ZERO
	yaw = facing
	pitch = -0.12
	recovery_ready = true
	input_buffer = 0
	toggle_requested = false
	grapple_blocked_until_release = false
	mantling = false
	mantle_timer = 0.0
	mantle_cooldown = 0.0
	wall_kick_cooldown = 0.0
	impact_dip = 0.0
	diving = false
	dive_time = 0.0
	flip_timer = 0.0
	flip_used_this_airtime = false
	loop_completed = false
	graze_cooldown = 0.0
	trail_points.clear()
	trail_mesh.clear_surfaces()
	reset_physics_interpolation()
	camera.global_position = at + Vector3(0, 2, config.camera_distance).rotated(Vector3.UP, yaw)
	camera.rotation = Vector3(pitch, yaw, 0)
	camera.reset_physics_interpolation()

func _input(event: InputEvent) -> void:
	if not active or (Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and DisplayServer.get_name() != "headless"):
		return
	if event is InputEventMouseMotion:
		# Raw screen movement is independent of window stretch and UI scale.
		yaw -= event.screen_relative.x * float(settings.get("sensitivity", 0.0024))
		var invert := -1.0 if settings.get("invert_y", false) else 1.0
		pitch = clampf(pitch - event.screen_relative.y * float(settings.get("sensitivity", 0.0024)) * invert, -1.25, 1.1)
	if event.is_action_pressed("grapple"):
		grapple_blocked_until_release = false
		_update_target()
		input_buffer = config.input_buffer
		if settings.get("grapple_toggle", false):
			toggle_requested = not toggle_requested
			if not toggle_requested:
				detach(true)
	if event.is_action_released("grapple") and not settings.get("grapple_toggle", false):
		input_buffer = 0
		grapple_blocked_until_release = false
		detach(true)

func _physics_process(delta: float) -> void:
	previous_position = global_position
	if not active:
		return
	boost_cooldown = maxf(0, boost_cooldown - delta)
	input_buffer = maxf(0, input_buffer - delta)
	mantle_cooldown = maxf(0, mantle_cooldown - delta)
	wall_kick_cooldown = maxf(0, wall_kick_cooldown - delta)
	flip_timer = maxf(0, flip_timer - delta)

	if mantling:
		mantle_timer += delta
		var duration: float = maxf(0.05, config.mantle_duration)
		var t := clampf(mantle_timer / duration, 0.0, 1.0)
		var height_t := sin(t * PI * 0.5)
		var fwd_t := smoothstep(0.2, 1.0, t)
		global_position.y = lerpf(mantle_start.y, mantle_target.y, height_t)
		global_position.x = lerpf(mantle_start.x, mantle_target.x, fwd_t)
		global_position.z = lerpf(mantle_start.z, mantle_target.z, fwd_t)
		velocity = mantle_dir * maxf(config.ground_speed * 0.8, 8.0)
		for index in arms.size():
			arms[index].rotation.x = -2.2 + t * 1.5
		if t >= 1.0:
			mantling = false
			mantle_cooldown = 0.25
			global_position = mantle_target
			recovery_ready = true
			if global_position.y > 2.0:
				last_safe = global_position + Vector3.UP * 0.1
			landed.emit(0.0, false)
			silk_event.emit("land")
		return

	var look_x := Input.get_joy_axis(0, JOY_AXIS_RIGHT_X)
	var look_y := Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)
	if absf(look_x) > 0.14:
		yaw -= (look_x - signf(look_x) * 0.14) / 0.86 * float(settings.get("controller_sensitivity", 2.8)) * delta
	if absf(look_y) > 0.14:
		var invert := -1.0 if settings.get("invert_y", false) else 1.0
		var stick_y := (look_y - signf(look_y) * 0.14) / 0.86
		pitch = clampf(pitch - stick_y * float(settings.get("controller_sensitivity", 2.8)) * invert * delta, -1.25, 1.1)

	aim_clock -= delta
	if aim_clock <= 0:
		_update_target()
		aim_clock = 1.0 / 30.0
	var requesting := toggle_requested if settings.get("grapple_toggle", false) else Input.is_action_pressed("grapple")
	if not attached and not grapple_blocked_until_release and target_valid and (requesting or input_buffer > 0):
		attach(target)
	var move := Input.get_vector("left", "right", "forward", "back")
	var desired := Vector3(move.x, 0, move.y).rotated(Vector3.UP, yaw)
	var was_floor := is_on_floor()
	var impact := maxf(0, -velocity.y)
	if was_floor and not attached:
		velocity.x = move_toward(velocity.x, desired.x * config.ground_speed, config.ground_acceleration * delta)
		velocity.z = move_toward(velocity.z, desired.z * config.ground_speed, config.ground_acceleration * delta)
		recovery_ready = true
	else:
		velocity += desired * config.air_control * control_multiplier * delta
		velocity *= exp(-config.drag * delta)
		distance_airborne += Vector2(velocity.x, velocity.z).length() * delta
	# Casting before takeoff must not disable the rooftop jump.
	if was_floor and Input.is_action_just_pressed("jump"):
		velocity.y = config.jump_speed
		silk_event.emit("jump")
	elif not was_floor and not attached and Input.is_action_just_pressed("jump"):
		if is_on_wall() and wall_kick_cooldown <= 0:
			var ledge := check_ledge(desired)
			if not ledge.is_empty():
				start_mantle(ledge.target, ledge.inward)
			else:
				wall_kick(get_wall_normal(), desired)
		else:
			flip()

	# Aerodynamic silk dive-bombing mechanics
	if not was_floor and not attached and not mantling:
		if Input.is_action_pressed("reel_out"):
			if not diving:
				diving = true
				dive_time = 0.0
				silk_event.emit("dive")
			dive_time += delta
			velocity.y = maxf(-42.0, velocity.y - config.gravity * 0.65 * delta)
		elif diving:
			if dive_time > 0.35 and velocity.y < -10.0:
				var fwd_dir := -camera.global_basis.z
				fwd_dir.y = 0
				if fwd_dir.length_squared() > 0.01:
					fwd_dir = fwd_dir.normalized()
				var converted := minf(16.0, absf(velocity.y) * 0.72)
				velocity.y *= 0.35
				velocity += fwd_dir * converted
				register_trick("DIVE SLINGSHOT", 150)
				silk_event.emit("slingshot")
			diving = false
			dive_time = 0.0
	else:
		if diving:
			if attached:
				var fwd_dir := -camera.global_basis.z
				fwd_dir.y = 0
				if fwd_dir.length_squared() > 0.01:
					fwd_dir = fwd_dir.normalized()
				velocity += fwd_dir * minf(12.0, absf(velocity.y) * 0.5)
				register_trick("DIVE SLINGSHOT", 150)
				silk_event.emit("slingshot")
			diving = false
			dive_time = 0.0

	velocity.y -= config.gravity * delta
	if Input.is_action_just_pressed("recover"):
		recover()
	if attached:
		attached_time += delta
		if Input.is_action_pressed("reel_in"):
			rope_length = maxf(config.min_rope_length, rope_length - config.reel_speed * delta)
			var tangential := velocity - (global_position - anchor).normalized() * velocity.dot((global_position - anchor).normalized())
			if tangential.length() > 1:
				velocity += tangential.normalized() * config.reel_acceleration * delta
			silk_event.emit("reel")
			# Centrifugal loop-the-loop over the anchor
			if velocity.length() > 14.0 and global_position.y > anchor.y - 0.5 and velocity.y > 1.5:
				velocity += velocity.normalized() * (12.0 * delta)
				if global_position.y > anchor.y + 0.3 and not loop_completed:
					loop_completed = true
					register_trick("LOOP-THE-LOOP", 250)
					silk_event.emit("loop")
		if Input.is_action_pressed("reel_out"):
			rope_length = minf(config.max_rope_length, rope_length + config.reel_speed * delta)
		var obstruction := ray(global_position + Vector3.UP * 0.3, anchor, 1)
		if not obstruction.is_empty() and obstruction.position.distance_to(anchor) > 1.2:
			detach(false)
			toggle_requested = false
			grapple_blocked_until_release = true
			input_buffer = 0
			silk_event.emit("blocked")
	if velocity.length() > config.speed_limit:
		velocity = velocity.move_toward(velocity.normalized() * config.speed_limit, (velocity.length() - config.speed_limit) * delta * 6)
	move_and_slide()
	if attached:
		for iteration in 3:
			var offset := global_position - anchor
			if offset.length() <= rope_length + 0.015:
				break
			var correction := anchor + offset.normalized() * rope_length - global_position
			var collision := move_and_collide(correction)
			velocity = SwingMath.remove_outward_velocity(velocity, global_position - anchor)
			if collision != null:
				velocity = velocity.slide(collision.get_normal())
				# Let reeling move up a wall instead of discarding the safe tangential
				# part of the correction at first contact. Every slide is swept too.
				var remainder := collision.get_remainder().slide(collision.get_normal())
				if remainder.length_squared() > 0.000001:
					move_and_collide(remainder)
				if global_position.distance_to(anchor) > rope_length + 1.0:
					detach(false)
					toggle_requested = false
					grapple_blocked_until_release = true
					input_buffer = 0
					silk_event.emit("blocked")
				break
	if is_on_floor():
		recovery_ready = true
		flip_used_this_airtime = false
		flip_timer = 0.0
		if not was_floor:
			if impact > 16.0:
				combo_multiplier = 1
				combo_timer = 0.0
			elif combo_timer > 0.0:
				combo_timer = 0.0
				combo_multiplier = 1
			if impact > 12.0 and not settings.get("reduced_motion", false):
				impact_dip = minf(0.08, impact * 0.003)
			landed.emit(impact, global_position.y < 3.0)
			silk_event.emit("land")
		if global_position.y > 2.0:
			last_safe = global_position + Vector3.UP * 0.1
	else:
		if mantle_cooldown <= 0 and (move.y < -0.2 or (velocity.y > -3.0 and velocity.y < 4.0)):
			if is_on_wall():
				var ledge := check_ledge(desired)
				if not ledge.is_empty():
					start_mantle(ledge.target, ledge.inward)
	if is_on_wall_only() and velocity.y < -12:
		velocity.y = -12
	if Vector2(velocity.x, velocity.z).length() > 1:
		model.rotation.y = lerp_angle(model.rotation.y, atan2(-velocity.x, -velocity.z), delta * 10)
	model.rotation.z = clampf(-velocity.x * 0.002, -0.18, 0.18) if not was_floor else 0.0
	if flip_timer > 0.0:
		var flip_prog := 1.0 - (flip_timer / flip_duration)
		model.rotation.x = flip_prog * TAU
	elif diving:
		model.rotation.x = lerp_angle(model.rotation.x, 1.25, delta * 12.0)
	else:
		model.rotation.x = 0.0
	animation_clock += delta * minf(velocity.length(), 18.0)
	for index in arms.size():
		var side := -1.0 if index == 0 else 1.0
		if flip_timer > 0.0:
			arms[index].rotation.x = -1.6
			legs[index].rotation.x = 1.2
		elif diving:
			arms[index].rotation.x = 0.8
			legs[index].rotation.x = 0.1
		else:
			arms[index].rotation.x = sin(animation_clock) * side * 0.5 if was_floor else -2.2 if attached else -0.5
			legs[index].rotation.x = -sin(animation_clock) * side * 0.6 if was_floor else 0.3 + side * 0.2

	# Architectural graze detection
	graze_cooldown = maxf(0.0, graze_cooldown - delta)
	if not was_floor and not attached and velocity.length() > 16.0 and graze_cooldown <= 0.0:
		var ray_l := ray(global_position, global_position - camera.global_basis.x * 2.4, 1)
		var ray_r := ray(global_position, global_position + camera.global_basis.x * 2.4, 1)
		var ray_f := ray(global_position, global_position - camera.global_basis.z * 2.4, 1)
		var ray_v := ray(global_position, global_position + velocity.normalized() * 2.4, 1)
		if not ray_l.is_empty() or not ray_r.is_empty() or not ray_f.is_empty() or not ray_v.is_empty():
			graze_cooldown = 1.8
			register_trick("ARCHITECTURAL GRAZE", 100)
			silk_event.emit("graze")

	if combo_timer > 0.0:
		combo_timer = maxf(0.0, combo_timer - delta)
		if combo_timer <= 0.0:
			combo_multiplier = 1
	if trick_display_timer > 0.0:
		trick_display_timer = maxf(0.0, trick_display_timer - delta)
	var cur_speed := velocity.length()
	peak_speed = maxf(peak_speed, cur_speed)
	total_distance += cur_speed * delta
	if delta > 0.0001:
		var accel := (velocity - previous_velocity) / delta
		acceleration_g = accel.length() / 9.8
	previous_velocity = velocity

func attach(point: Vector3) -> void:
	if point.distance_to(global_position) < config.min_rope_length:
		return
	anchor = point
	rope_length = minf(config.max_rope_length, global_position.distance_to(anchor))
	attached = true
	attached_time = 0
	input_buffer = 0
	silk_attachments += 1
	anchor_pulse = 1.0
	if is_instance_valid(rope_visual):
		rope_visual.visible = true
	if is_instance_valid(anchor_visual):
		anchor_visual.visible = true
		anchor_visual.global_position = anchor
		anchor_visual.scale = Vector3.ONE * 1.8
	silk_event.emit("attach")

func wall_kick(wall_norm: Vector3 = Vector3.ZERO, desired: Vector3 = Vector3.ZERO) -> void:
	if wall_norm == Vector3.ZERO and is_on_wall():
		wall_norm = get_wall_normal()
	wall_norm.y = 0
	if wall_norm.length_squared() > 0.01:
		wall_norm = wall_norm.normalized()
	else:
		wall_norm = -camera.global_basis.z
		wall_norm.y = 0
		wall_norm = -wall_norm.normalized()
	var kick_dir := (wall_norm * 1.3 + desired * 0.4 + Vector3.UP * 1.0).normalized()
	velocity = kick_dir * config.wall_kick_speed
	wall_kick_cooldown = 0.25
	wall_kicks_count += 1
	recovery_ready = true
	silk_event.emit("wall_kick")

func flip() -> bool:
	if not mantling and not attached and not is_on_floor() and not flip_used_this_airtime and (velocity.y > 0.5 or (velocity.y > -4.0 and velocity.length() > 6.0)):
		flip_timer = flip_duration
		flip_used_this_airtime = true
		var fwd := -camera.global_basis.z
		fwd.y = 0
		if fwd.length_squared() > 0.01:
			fwd = fwd.normalized()
		velocity += fwd * 4.0 + Vector3.UP * 2.2
		register_trick("APEX FLIP", 120)
		silk_event.emit("trick")
		return true
	return false

func vibrate(weak: float, strong: float, duration: float) -> void:
	if not bool(settings.get("gamepad_vibration", true)):
		return
	if DisplayServer.get_name() == "headless":
		return
	Input.start_joy_vibration(0, weak, strong, duration)

func vibrate_for_event(kind: String) -> void:
	match kind:
		"attach": vibrate(0.3, 0.5, 0.12)
		"release": vibrate(0.12, 0.0, 0.08)
		"blocked": vibrate(0.55, 0.25, 0.18)
		"wall_kick": vibrate(0.4, 0.45, 0.12)
		"mantle": vibrate(0.25, 0.2, 0.14)
		"recover": vibrate(0.35, 0.55, 0.18)
		"jump": vibrate(0.12, 0.06, 0.06)
		"trick": vibrate(0.25, 0.4, 0.12)
		"dive": vibrate(0.12, 0.2, 0.1)
		"slingshot": vibrate(0.4, 0.6, 0.18)
		"loop": vibrate(0.35, 0.5, 0.15)
		"graze": vibrate(0.2, 0.3, 0.08)

func vibrate_for_landing(impact: float) -> void:
	if impact > 3.0:
		vibrate(minf(0.8, impact * 0.035), minf(0.9, impact * 0.045), 0.14)

func detach(boost: bool) -> void:
	loop_completed = false
	if not attached:
		return
	var offset := global_position - anchor
	var got_boost: bool = false
	if boost and attached_time > 0.3 and boost_cooldown <= 0 and offset.normalized().dot(Vector3.DOWN) > 0.7 and offset.length() >= rope_length - 1.0 and velocity.length() > 5:
		velocity += velocity.normalized() * config.release_boost
		boost_cooldown = 1.2
		got_boost = true
	attached = false
	if is_instance_valid(rope_visual):
		rope_visual.visible = false
	if is_instance_valid(rope_mesh):
		rope_mesh.clear_surfaces()
	if is_instance_valid(anchor_visual):
		anchor_visual.visible = false
		anchor_visual.scale = Vector3.ONE
	anchor_pulse = 0.0
	silk_event.emit("release")
	if got_boost:
		silk_event.emit("boost")

func recover() -> void:
	if not recovery_ready:
		return
	if not ray(global_position, global_position + Vector3.UP * 7.0, 3).is_empty():
		silk_event.emit("blocked")
		return
	velocity.y = maxf(velocity.y, config.recovery_speed)
	recovery_ready = false
	silk_event.emit("recover")

func ray(from: Vector3, to: Vector3, mask: int = 1) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, to, mask, [get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(query)

func _update_target() -> void:
	target_valid = false
	var forward := -camera.global_basis.z
	var origin := camera.global_position
	var direct := ray(origin, origin + forward * (config.max_rope_length + config.camera_distance), 1)
	if not direct.is_empty() and direct.position.distance_to(global_position) <= config.max_rope_length:
		var candidate: Vector3 = direct.position
		if candidate.distance_to(global_position) >= config.min_rope_length and _visible_anchor(candidate):
			target = candidate
			target_valid = true
			return
	if city == null:
		return
	var best_dot := cos(deg_to_rad(config.aim_cone_degrees))
	for candidate: Vector3 in city.anchors:
		var distance := candidate.distance_to(global_position)
		if distance > config.max_rope_length or distance < config.min_rope_length:
			continue
		var alignment := (candidate - origin).normalized().dot(forward)
		if alignment <= best_dot:
			continue
		if _visible_anchor(candidate):
			target = candidate
			target_valid = true
			best_dot = alignment

func _visible_anchor(candidate: Vector3) -> bool:
	var hit := ray(global_position + Vector3.UP * 0.4, candidate)
	return hit.is_empty() or hit.position.distance_to(candidate) < 1.2

func update_camera(delta: float) -> void:
	impact_dip = lerpf(impact_dip, 0.0, 1.0 - exp(-10.0 * delta))
	var dip_val := impact_dip if (settings.get("landing_camera_dip", true) and not settings.get("reduced_motion", false)) else 0.0
	var rotation_vector := Vector3(pitch + dip_val, yaw, 0)
	var distance := config.camera_distance + minf(4.0, velocity.length() * 0.055)
	var focus := get_global_transform_interpolated().origin + Vector3.UP * 1.2
	var desired := focus + Basis.from_euler(rotation_vector) * Vector3(0, 0, distance)
	var hit := ray(focus, desired, 3)
	if not hit.is_empty():
		desired = hit.position + hit.normal * 0.35
	camera.global_position = camera.global_position.lerp(desired, 1.0 - exp(-config.camera_smoothing * delta))
	# Keep the smoothed orbit outside geometry, even at sharp corners.
	var camera_hit := ray(focus, camera.global_position, 3)
	if not camera_hit.is_empty():
		camera.global_position = camera_hit.position + camera_hit.normal * 0.35
	camera.rotation = rotation_vector
	if not settings.get("reduced_motion", false) and settings.get("camera_bank", true):
		camera.rotation.z = clampf(-velocity.dot(camera.global_basis.x) * 0.0015, -0.06, 0.06)
	var base_fov := float(settings.get("fov", config.base_fov))
	var extra_fov := 0.0 if (settings.get("reduced_motion", false) or not settings.get("dynamic_fov", true)) else minf(12.0, velocity.length() * 0.18)
	camera.fov = lerpf(camera.fov, base_fov + extra_fov, 1.0 - exp(-4.0 * delta))
	anchor_pulse = maxf(0.0, anchor_pulse - delta * 3.5)
	if attached:
		var hand := get_global_transform_interpolated().origin + Vector3(0.35, 0.4, 0)
		var dist := hand.distance_to(anchor)
		var slack := maxf(0.0, rope_length - dist)
		var cur_spd := velocity.length()
		var tension := clampf(dist / maxf(0.1, rope_length), 0.0, 1.2)
		var segs := 10
		rope_visual.visible = true
		rope_visual.global_position = Vector3.ZERO
		rope_visual.quaternion = Quaternion.IDENTITY
		rope_mesh.clear_surfaces()
		rope_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in (segs + 1):
			var t := float(i) / float(segs)
			var base_pt := hand.lerp(anchor, t)
			var sag := sin(t * PI) * minf(slack * 0.45, 2.8) * exp(-cur_spd * 0.04)
			var vib := 0.0
			if tension > 0.92 and cur_spd > 8.0:
				vib = sin(trail_clock * 85.0 + t * 24.0) * 0.02 * (tension - 0.9) * 5.0
			var pt := base_pt + Vector3.DOWN * sag + camera.global_basis.y * vib
			var tangent := (anchor - hand).normalized()
			var normal := (pt - camera.global_position).cross(tangent).normalized()
			if normal.length_squared() < 0.01:
				normal = camera.global_basis.x
			var half_w := 0.035 + (1.0 - t) * 0.018
			rope_mesh.surface_add_vertex(pt + normal * half_w)
			rope_mesh.surface_add_vertex(pt - normal * half_w)
		rope_mesh.surface_end()
		if is_instance_valid(anchor_visual):
			anchor_visual.visible = true
			anchor_visual.global_position = anchor
			anchor_visual.scale = Vector3.ONE * (1.0 + anchor_pulse * 0.8)
	else:
		rope_visual.visible = false
		rope_mesh.clear_surfaces()
		if is_instance_valid(anchor_visual):
			anchor_visual.visible = false
			anchor_visual.scale = Vector3.ONE
	trail_clock += delta
	if trail_clock > 0.035:
		trail_clock = 0
		trail_points.push_front(focus - Vector3.UP * 0.7)
		if trail_points.size() > 28:
			trail_points.pop_back()
		trail_mesh.clear_surfaces()
		if velocity.length() > 12 and trail_points.size() > 2:
			trail_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
			for index in trail_points.size():
				var width := 0.12 * (1.0 - float(index) / trail_points.size())
				trail_mesh.surface_add_vertex(trail_points[index] + camera.global_basis.x * width)
				trail_mesh.surface_add_vertex(trail_points[index] - camera.global_basis.x * width)
			trail_mesh.surface_end()
	# Flowing multi-segment cloth scarf simulation
	if is_instance_valid(scarf) and is_instance_valid(scarf_mesh):
		var collar := get_global_transform_interpolated().origin + Vector3(0, 0.45, 0) + (-model.global_basis.z) * 0.15
		if not scarf_initialized or scarf_points.size() < 7:
			scarf_points.clear()
			for i in 7:
				scarf_points.append(collar - model.global_basis.z * (float(i) * 0.22))
			scarf_initialized = true
		scarf_points[0] = collar
		var seg_len := 0.22
		var cur_vel := velocity
		if diving:
			for i in range(1, 7):
				var flutter := model.global_basis.x * (sin(trail_clock * 32.0 + float(i)) * 0.04)
				scarf_points[i] = scarf_points[i - 1] + Vector3.UP * (seg_len * 0.95) + flutter
		elif flip_timer > 0.0:
			var flip_prog := 1.0 - (flip_timer / flip_duration)
			for i in range(1, 7):
				var spiral_angle := flip_prog * TAU + float(i) * 0.7
				var spiral_offset := Vector3(cos(spiral_angle), sin(spiral_angle), -0.4).normalized() * seg_len
				scarf_points[i] = scarf_points[i - 1] + spiral_offset
		else:
			for i in range(1, 7):
				var drag := -cur_vel * 0.035 * minf(1.0, float(i) * 0.28)
				var gravity := Vector3.DOWN * 2.8 * delta
				var wave_phase := trail_clock * 18.0 + float(i) * 0.85
				var flutter := model.global_basis.y * (sin(wave_phase) * 0.035 * minf(cur_vel.length(), 24.0) * 0.05)
				var desired_pos := scarf_points[i] + drag + gravity + flutter
				var offset := desired_pos - scarf_points[i - 1]
				if offset.length_squared() < 0.0001:
					offset = -model.global_basis.z * seg_len
				scarf_points[i] = scarf_points[i - 1] + offset.normalized() * seg_len

		scarf.global_position = Vector3.ZERO
		scarf.quaternion = Quaternion.IDENTITY
		scarf_mesh.clear_surfaces()
		scarf_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in 7:
			var width := lerpf(0.38, 0.12, float(i) / 6.0)
			var side := (camera.global_basis.x).lerp(model.global_basis.x, 0.4).normalized() * (width * 0.5)
			scarf_mesh.surface_add_vertex(scarf_points[i] + side)
			scarf_mesh.surface_add_vertex(scarf_points[i] - side)
		scarf_mesh.surface_end()

func check_ledge(desired: Vector3 = Vector3.ZERO) -> Dictionary:
	if is_on_floor() or mantling or mantle_cooldown > 0:
		return {}

	var wall_found := false
	var wall_point := Vector3.ZERO
	var wall_normal := Vector3.ZERO

	if is_on_wall():
		wall_normal = get_wall_normal()
		wall_normal.y = 0
		if wall_normal.length_squared() > 0.1:
			wall_normal = wall_normal.normalized()
			wall_point = global_position - wall_normal * 0.48
			wall_found = true

	if not wall_found:
		var check_dir := desired.normalized() if desired.length_squared() > 0.05 else -camera.global_basis.z
		check_dir.y = 0
		if check_dir.length_squared() > 0.1:
			check_dir = check_dir.normalized()
			var wall_ray := ray(global_position + Vector3.UP * 0.2, global_position + Vector3.UP * 0.2 + check_dir * 1.3, 1)
			if not wall_ray.is_empty():
				wall_point = wall_ray.position
				wall_normal = wall_ray.normal
				wall_normal.y = 0
				if wall_normal.length_squared() > 0.1:
					wall_normal = wall_normal.normalized()
					wall_found = true

	if not wall_found:
		return {}

	var inward := -wall_normal
	var feet_y := global_position.y - 0.95
	var probe_top := wall_point + inward * 0.5 + Vector3.UP * 2.6
	var probe_bottom := wall_point + inward * 0.5 - Vector3.UP * 0.4
	var down_ray := ray(probe_top, probe_bottom, 1)
	if down_ray.is_empty():
		return {}

	var roof_pos: Vector3 = down_ray.position
	var roof_normal: Vector3 = down_ray.normal
	if roof_normal.y < 0.65:
		return {}

	var ledge_height := roof_pos.y - feet_y
	if ledge_height < 0.35 or ledge_height > 2.5:
		return {}

	var target_center := Vector3(roof_pos.x, roof_pos.y + 0.98, roof_pos.z) + inward * 0.35
	var clearance_ray := ray(target_center, target_center + Vector3.UP * 1.0, 1)
	if not clearance_ray.is_empty():
		return {}

	return {
		"target": target_center,
		"inward": inward,
		"height": ledge_height
	}

func start_mantle(target_pos: Vector3, inward: Vector3) -> void:
	if attached:
		detach(false)
	mantling = true
	mantle_timer = 0.0
	mantle_start = global_position
	mantle_target = target_pos
	mantle_dir = inward
	mantles_count += 1
	recovery_ready = true
	silk_event.emit("mantle")

func reset_telemetry() -> void:
	peak_speed = 0.0
	total_distance = 0.0
	silk_attachments = 0
	mantles_count = 0
	wall_kicks_count = 0
	acceleration_g = 1.0
	previous_velocity = Vector3.ZERO
	total_style_points = 0
	total_tricks = 0
	highest_combo = 1
	combo_multiplier = 1
	last_trick_name = ""
	trick_display_timer = 0.0
	combo_timer = 0.0
	diving = false
	dive_time = 0.0
	flip_timer = 0.0
	flip_used_this_airtime = false
	loop_completed = false

func register_trick(trick_name: String, base_points: int) -> void:
	total_tricks += 1
	var points := base_points * combo_multiplier
	total_style_points += points
	last_trick_name = "%s · %dx (+%d)" % [trick_name, combo_multiplier, points]
	combo_multiplier = mini(8, combo_multiplier + 1)
	highest_combo = maxi(highest_combo, combo_multiplier)
	combo_timer = 4.5
	trick_display_timer = 2.5
	vibrate(0.25, 0.45, 0.12)

func get_telemetry() -> Dictionary:
	var horiz_speed := Vector2(velocity.x, velocity.z).length()
	var vert_speed := velocity.y
	var total_speed := velocity.length()
	var tension := clampf((global_position.distance_to(anchor) / maxf(0.1, rope_length)), 0.0, 1.5) if attached else 0.0
	var boost_sweet_spot := false
	if attached:
		var offset := global_position - anchor
		boost_sweet_spot = attached_time > 0.3 and boost_cooldown <= 0 and offset.normalized().dot(Vector3.DOWN) > 0.7 and offset.length() >= rope_length - 1.0 and total_speed > 5.0
	return {
		"speed": total_speed,
		"horizontal_speed": horiz_speed,
		"vertical_speed": vert_speed,
		"peak_speed": peak_speed,
		"altitude": global_position.y,
		"g_force": acceleration_g,
		"attached": attached,
		"rope_length": rope_length,
		"tension": tension,
		"boost_ready": boost_sweet_spot,
		"attachments": silk_attachments,
		"mantles": mantles_count,
		"wall_kicks": wall_kicks_count,
		"distance": total_distance,
		"style_points": total_style_points,
		"tricks": total_tricks,
		"combo": combo_multiplier,
		"highest_combo": highest_combo,
		"last_trick": last_trick_name,
		"trick_timer": trick_display_timer,
		"diving": diving,
		"flipping": flip_timer > 0.0,
	}
