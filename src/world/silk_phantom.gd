class_name SilkPhantom
extends Node3D

var frames: Array = []
var playback_time: float = 0.0
var frame_index: int = 0
var looping: bool = false
var phantom_velocity: Vector3 = Vector3.ZERO
var previous_pos: Vector3 = Vector3.ZERO
var animation_clock: float = 0.0

var model: Node3D
var arms: Array[MeshInstance3D] = []
var legs: Array[MeshInstance3D] = []
var halo: Node3D

var trail_mesh := ImmediateMesh.new()
var trail_instance: MeshInstance3D
var trail_points: Array[Vector3] = []

var rope_mesh := ImmediateMesh.new()
var rope_instance: MeshInstance3D

var phantom_mat: StandardMaterial3D
var glow_mat: StandardMaterial3D
var thread_mat: StandardMaterial3D
var current_theme: String = "cyan"

func set_ghost_theme(theme: String) -> void:
	current_theme = theme
	var body_col := Color("5be3d6") # default cyan
	var glow_col := Color("b3f6ef")
	var line_col := Color("8bf7ee")
	if theme == "gold":
		body_col = Color("f6d49a")
		glow_col = Color("fff2d1")
		line_col = Color("ffd685")
	elif theme == "silver":
		body_col = Color("d4e5ed")
		glow_col = Color("f0f8ff")
		line_col = Color("c8e2ee")
	elif theme == "bronze":
		body_col = Color("e09c6e")
		glow_col = Color("fad6be")
		line_col = Color("f5af80")
	
	if is_instance_valid(phantom_mat):
		phantom_mat.albedo_color = Color(body_col.r, body_col.g, body_col.b, 0.45)
		phantom_mat.emission = body_col
	if is_instance_valid(glow_mat):
		glow_mat.albedo_color = Color(glow_col.r, glow_col.g, glow_col.b, 0.65)
		glow_mat.emission = glow_col
	if is_instance_valid(thread_mat):
		thread_mat.albedo_color = Color(line_col.r, line_col.g, line_col.b, 0.55)
		thread_mat.emission = line_col

func _init() -> void:
	phantom_mat = SilkGeometry.material(Color("5be3d6"), 0.85, true)
	phantom_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	phantom_mat.albedo_color = Color(0.38, 0.94, 0.88, 0.45)
	
	glow_mat = SilkGeometry.material(Color("b3f6ef"), 1.2, true)
	glow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow_mat.albedo_color = Color(0.75, 0.98, 0.96, 0.65)
	
	thread_mat = SilkGeometry.material(Color("8bf7ee"), 1.0, true)
	thread_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	thread_mat.albedo_color = Color(0.55, 0.96, 0.92, 0.55)

func _ready() -> void:
	model = Node3D.new()
	add_child(model)
	
	# Torso
	SilkGeometry.box(model, Vector3(0.72, 0.88, 0.42), Vector3(0, 0.05, 0), phantom_mat)
	
	# Head & luminous halo
	SilkGeometry.sphere(model, 0.28, Vector3(0, 0.8, 0), glow_mat)
	halo = SilkGeometry.ring(model, 0.42, glow_mat)
	halo.position = Vector3(0, 0.95, 0)
	halo.rotation_degrees.x = 75.0
	
	# Limbs
	for side: float in [-1.0, 1.0]:
		legs.append(SilkGeometry.box(model, Vector3(0.2, 0.68, 0.22), Vector3(side * 0.22, -0.62, 0), phantom_mat))
		arms.append(SilkGeometry.box(model, Vector3(0.18, 0.75, 0.18), Vector3(side * 0.48, 0.1, 0), phantom_mat))
	
	# Trailing ethereal ribbon
	trail_instance = MeshInstance3D.new()
	trail_instance.mesh = trail_mesh
	trail_instance.material_override = phantom_mat
	trail_instance.top_level = true
	add_child(trail_instance)
	
	# Phantom silk rope
	rope_instance = MeshInstance3D.new()
	rope_instance.mesh = rope_mesh
	rope_instance.material_override = thread_mat
	rope_instance.top_level = true
	add_child(rope_instance)

func setup(frames_data: Array, is_looping: bool = false) -> void:
	frames = frames_data
	looping = is_looping
	frame_index = 0
	playback_time = 0.0
	trail_points.clear()
	trail_mesh.clear_surfaces()
	rope_mesh.clear_surfaces()
	if not frames.is_empty():
		var first: Array = frames[0]
		global_position = Vector3(float(first[1]), float(first[2]), float(first[3]))
		previous_pos = global_position
		visible = true
	else:
		visible = false

func update_playback(time: float, current_anchor: Vector3 = Vector3.ZERO) -> void:
	if frames.is_empty():
		visible = false
		return
	
	var max_time := float(frames[-1][0])
	if not looping and time > max_time + 0.5:
		visible = false
		rope_mesh.clear_surfaces()
		return
	
	visible = true
	var eval_time := time
	if looping and max_time > 0.01:
		eval_time = fmod(time, max_time)
		if eval_time < playback_time:
			frame_index = 0
			trail_points.clear()
	
	playback_time = eval_time
	
	while frame_index + 1 < frames.size() and float(frames[frame_index + 1][0]) <= eval_time:
		frame_index += 1
	if frame_index >= frames.size() - 1 and looping:
		frame_index = 0
	
	var a: Array = frames[frame_index]
	var b: Array = frames[mini(frame_index + 1, frames.size() - 1)]
	var pos_a := Vector3(float(a[1]), float(a[2]), float(a[3]))
	var pos_b := Vector3(float(b[1]), float(b[2]), float(b[3]))
	var is_reset := bool(b[5])
	
	var span := maxf(0.0001, float(b[0]) - float(a[0]))
	var blend := clampf((eval_time - float(a[0])) / span, 0.0, 1.0)
	var current_pos := pos_a if is_reset else pos_a.lerp(pos_b, blend)
	
	global_position = current_pos
	
	var delta_pos := current_pos - previous_pos
	if delta_pos.length_squared() > 0.0001 and not is_reset:
		phantom_velocity = delta_pos / maxf(0.001, span * 0.25)
	previous_pos = current_pos
	
	var recorded_yaw: float = float(a[4]) if a.size() > 4 else 0.0
	model.rotation.y = lerp_angle(model.rotation.y, recorded_yaw, 0.35)
	
	# Animate limbs
	var speed := phantom_velocity.length()
	animation_clock += 0.033 * minf(speed, 20.0)
	for index in arms.size():
		var side := -1.0 if index == 0 else 1.0
		if speed > 12.0:
			arms[index].rotation.x = -2.1 + sin(animation_clock * 1.5) * 0.15
			legs[index].rotation.x = 0.4 + side * 0.2
		else:
			arms[index].rotation.x = sin(animation_clock) * side * 0.5
			legs[index].rotation.x = -sin(animation_clock) * side * 0.6
	
	# Update halo pulse
	if is_instance_valid(halo):
		halo.rotation_degrees.y += 2.5
	
	# Trailing ethereal ribbon
	trail_points.push_front(current_pos + Vector3.UP * 0.3)
	if trail_points.size() > 22:
		trail_points.pop_back()
	
	if trail_points.size() > 2:
		trail_mesh.clear_surfaces()
		trail_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in trail_points.size():
			var alpha_factor := 1.0 - (float(i) / float(trail_points.size()))
			var width := 0.24 * alpha_factor
			var offset := Vector3.UP.cross(phantom_velocity).normalized() * width
			if offset.length_squared() < 0.001:
				offset = Vector3.RIGHT * width
			trail_mesh.surface_add_vertex(trail_points[i] + offset)
			trail_mesh.surface_add_vertex(trail_points[i] - offset)
		trail_mesh.surface_end()
	
	# Phantom silk rope
	if current_anchor != Vector3.ZERO and current_anchor.distance_to(current_pos) < 95.0 and current_anchor.distance_to(current_pos) > 2.0:
		rope_mesh.clear_surfaces()
		rope_mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
		var rope_segs := 8
		var hand_pos := current_pos + Vector3(0.3, 0.4, 0)
		for i in (rope_segs + 1):
			var t := float(i) / float(rope_segs)
			var pt := hand_pos.lerp(current_anchor, t) + Vector3.DOWN * (sin(t * PI) * 0.4)
			rope_mesh.surface_add_vertex(pt)
		rope_mesh.surface_end()
	else:
		rope_mesh.clear_surfaces()

static func generate_scenic_route(city: ArachneCity) -> Array:
	# Generates a scenic circular skyline circuit traversing all 3 districts
	var frames_out: Array = []
	var waypoints: Array[Vector3] = []
	if city != null and city.definition != null:
		var cells: Array[Vector2i] = city.definition.landmark_cells
		for cell in cells:
			waypoints.append(city.roof(cell) + Vector3.UP * 4.0)
	if waypoints.size() < 3:
		waypoints = [
			Vector3(-272, 45, 272),
			Vector3(-48, 62, 262),
			Vector3(208, 75, -38),
			Vector3(-48, 55, -208),
			Vector3(-272, 45, 272)
		]
	else:
		waypoints.append(waypoints[0])
	
	var elapsed := 0.0
	for i in range(waypoints.size() - 1):
		var p0: Vector3 = waypoints[i]
		var p1: Vector3 = waypoints[i + 1]
		var dist := p0.distance_to(p1)
		var steps := maxi(30, int(dist * 0.8))
		var dir := (p1 - p0).normalized()
		var heading := atan2(-dir.x, -dir.z)
		for s in steps:
			var t := float(s) / float(steps)
			# Add an elegant catenary swing arc between rooftops
			var arc_dip := sin(t * PI) * minf(12.0, dist * 0.12)
			var pos := p0.lerp(p1, t) + Vector3.UP * (sin(t * PI) * 4.0 - arc_dip * 0.3)
			frames_out.append([elapsed, pos.x, pos.y, pos.z, heading, false])
			elapsed += 0.08
	return frames_out

static func generate_course_route(course: CourseDefinition, target_time: float) -> Array:
	var frames_out: Array = []
	if course == null or course.gates.is_empty():
		return frames_out
	var waypoints: Array[Vector3] = [course.spawn]
	waypoints.append_array(course.gates)
	
	var total_dist := 0.0
	var seg_dists: Array[float] = []
	for i in range(waypoints.size() - 1):
		var d := waypoints[i].distance_to(waypoints[i + 1])
		seg_dists.append(d)
		total_dist += d
	
	if total_dist <= 0.001:
		return frames_out
	
	var current_time := 0.0
	for i in range(waypoints.size() - 1):
		var p0: Vector3 = waypoints[i]
		var p1: Vector3 = waypoints[i + 1]
		var d: float = seg_dists[i]
		var seg_time := target_time * (d / total_dist)
		var steps := maxi(14, int(seg_time * 24.0))
		var dir := (p1 - p0).normalized()
		var heading := atan2(-dir.x, -dir.z)
		var dt := seg_time / float(steps)
		for s in steps:
			var u := float(s) / float(steps)
			var arc_dip := sin(u * PI) * minf(5.5, d * 0.12)
			var pos := p0.lerp(p1, u) + Vector3.DOWN * arc_dip
			frames_out.append([current_time, pos.x, pos.y, pos.z, heading, false])
			current_time += dt
	var last_pt: Vector3 = waypoints[-1]
	var last_dir := (last_pt - waypoints[-2]).normalized()
	frames_out.append([target_time, last_pt.x, last_pt.y, last_pt.z, atan2(-last_dir.x, -last_dir.z), false])
	return frames_out
