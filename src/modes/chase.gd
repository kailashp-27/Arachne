class_name ChaseMode
extends ArachneMode

var challenge: ChaseDefinition
var sentinel: Node3D
var flight_index: int = 1
var lock_time: float = 0.0
var capture_time: float = 0.0
var stuck_time: float = 0.0
var last_sentinel: Vector3 = Vector3.ZERO
var wing_left: MeshInstance3D
var wing_right: MeshInstance3D
var tick_time: float = 0.0
var progress_time: float = 0.0
var progress_origin: Vector3
var progress_distance: float = INF

func start(context: Dictionary) -> void:
	super.start(context)
	challenge = context.definition
	title = challenge.title.to_upper()
	player.teleport(challenge.spawn)
	pins = challenge.route
	clock.reset(true)
	sentinel = Node3D.new()
	add_child(sentinel)
	sentinel.position = challenge.route[0]
	var bronze := SilkGeometry.material(Color("bd925f"), 0.15)
	SilkGeometry.sphere(sentinel, 1.2, Vector3.ZERO, bronze)
	SilkGeometry.sphere(sentinel, 0.3, Vector3(0, 0.2, -1.1), SilkGeometry.material(Color("9ae2d5"), 1.0, true))
	wing_left = SilkGeometry.box(sentinel, Vector3(3.0, 0.15, 0.9), Vector3(-2.0, 0, 0), bronze)
	wing_right = SilkGeometry.box(sentinel, Vector3(3.0, 0.15, 0.9), Vector3(2.0, 0, 0), bronze)
	last_sentinel = sentinel.position
	progress_origin = sentinel.position
	has_target = true
	hint = "Pursuit: stay close and keep the bird visible." if challenge.kind == "pursuit" else "Escape: keep moving. A full capture meter ends the run."
	objective = "Follow the bronze bird through the city." if challenge.kind == "pursuit" else "Outrun the sentinel until the survival timer ends."

func physics_update(delta: float) -> void:
	if done:
		return
	super.physics_update(delta)
	tick_time += delta
	var destination: Vector3 = challenge.route[flight_index] if challenge.kind == "pursuit" else player.global_position + Vector3.UP * 3
	var direction := (destination - sentinel.position).normalized()
	var probe := player.ray(sentinel.position, sentinel.position + direction * 12.0, 3)
	if not probe.is_empty():
		direction = (direction + probe.normal * 1.7 + Vector3.UP * 1.5).normalized()
	var movement := direction * challenge.speed * delta
	# Sweep the actual motion too; a short probe alone must never permit tunnelling.
	var hit := player.ray(sentinel.position, sentinel.position + movement, 3)
	if hit.is_empty():
		sentinel.position += movement
	else:
		sentinel.position = hit.position + hit.normal * 0.7
	if sentinel.position.distance_to(destination) < 4.0 and challenge.kind == "pursuit":
		flight_index = (flight_index + 1) % challenge.route.size()
		progress_time = 0
		progress_origin = sentinel.position
		progress_distance = INF
	if direction.length() > 0.01:
		sentinel.rotation.y = lerp_angle(sentinel.rotation.y, atan2(-direction.x, -direction.z), delta * 5)
	wing_left.rotation.z = sin(tick_time * 6) * 0.25
	wing_right.rotation.z = -sin(tick_time * 6) * 0.25
	stuck_time = stuck_time + delta if sentinel.position.distance_to(last_sentinel) < challenge.speed * delta * 0.2 else 0.0
	last_sentinel = sentinel.position
	if stuck_time > 2.5:
		_reposition_offscreen()
		stuck_time = 0
	progress_time += delta
	if progress_time > 3.0:
		var remaining_distance := sentinel.position.distance_to(destination)
		if sentinel.position.distance_to(progress_origin) < 3.0 or (challenge.kind == "pursuit" and remaining_distance > progress_distance - 2.0):
			_reposition_offscreen()
		progress_origin = sentinel.position
		progress_distance = remaining_distance
		progress_time = 0
	target = sentinel.position
	var distance := player.global_position.distance_to(target)
	var visible := player.ray(player.global_position + Vector3.UP, target, 3).is_empty()
	if challenge.kind == "pursuit":
		lock_time = clampf(lock_time + delta * (1.0 if distance < challenge.contact_distance and visible else -0.6), 0, challenge.required_lock)
		meter = lock_time / challenge.required_lock
		meter_label = "SIGNAL LOCK · %02d%%" % int(meter * 100)
		status = "%02ds REMAINING" % maxi(0, int(challenge.duration - clock.elapsed))
		if lock_time >= challenge.required_lock:
			_win()
		elif clock.elapsed >= challenge.duration:
			finish({"success": false, "title": "The signal faded", "detail": "Stay within range and keep a clear line of sight to the sentinel.", "score": "TRY AGAIN"})
	else:
		capture_time = clampf(capture_time + delta * (1.0 if distance < 8.0 and visible else -1.6), 0, 3)
		meter = capture_time / 3.0
		meter_label = "CAPTURE WARNING · %02d%%" % int(meter * 100)
		status = "SURVIVE %02ds" % maxi(0, int(challenge.duration - clock.elapsed))
		if capture_time >= 3:
			finish({"success": false, "title": "Caught in bronze", "detail": "Break contact before the capture warning fills. Streets and rooftops can hide your thread.", "score": "TRY AGAIN"})
		elif clock.elapsed >= challenge.duration:
			_win()

func _reposition_offscreen() -> void:
	for index in challenge.route.size():
		var point: Vector3 = challenge.route[(flight_index + index) % challenge.route.size()]
		if not player.camera.is_position_in_frustum(point) and point.distance_to(player.global_position) > 25 and player.ray(point, point + Vector3.UP * 2, 3).is_empty():
			sentinel.position = point
			flight_index = (flight_index + index + 1) % challenge.route.size()
			return

func _win() -> void:
	if not debug_used:
		profile.restore_activity(challenge.id)
	finish({"success": true, "title": "A thread beyond bronze", "detail": "The sentinel yields. Another pattern returns to the city.", "score": "SIGNAL FOUND" if challenge.kind == "pursuit" else "ESCAPED"})
