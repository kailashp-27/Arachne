class_name FreeRoamMode
extends ArachneMode

var orbs: Dictionary = {}
var animation_time: float = 0.0
var phantom: SilkPhantom
var phantom_enabled: bool = true
var phantom_clock: float = 0.0
var phantom_ping_timer: float = 0.0

func start(context: Dictionary) -> void:
	super.start(context)
	title = "THE CITY IS YOUR LOOM"
	player.teleport(catalog.tutorial_spawn)
	objective = "Find lost silk, discover rooftops, and restore the city's patterns."
	hint = "TAB city map · ESC wardrobe & settings · No timer. Take the long way."
	for item: Dictionary in catalog.collectibles:
		if item.id in profile.data.collected:
			continue
		var tint := Color("eed49e") if item.kind == "common" else Color("a3dcd1") if item.kind == "rare" else Color("d6b9ef")
		var orb := SilkGeometry.sphere(self, 0.85 if item.kind == "common" else 1.1, item.position, SilkGeometry.material(tint, 0.8, true))
		var ring := SilkGeometry.ring(orb, 1.6, SilkGeometry.material(tint, 0.5, true))
		ring.rotation_degrees.z = 30
		orbs[item.id] = {"node": orb, "origin": item.position, "kind": item.kind}
	
	# Instantiate interactive Silk Phantom companion
	var phantom_frames: Array = []
	for course: CourseDefinition in catalog.courses:
		var loaded: Array = profile.load_ghost(course)
		if not loaded.is_empty():
			phantom_frames = loaded
			break
	if phantom_frames.is_empty():
		phantom_frames = SilkPhantom.generate_scenic_route(city)
	
	phantom = SilkPhantom.new()
	add_child(phantom)
	phantom.setup(phantom_frames, true)
	_refresh()

func _refresh() -> void:
	var base_status := "%02d / 60 LOST THREADS" % profile.data.collected.size()
	if phantom != null and phantom.visible and phantom_enabled:
		var p_dist := int(player.global_position.distance_to(phantom.global_position))
		status = "%s  ·  ECHO %dm" % [base_status, p_dist]
	else:
		status = base_status
	var closest := INF
	has_target = false
	for id: String in orbs:
		var distance := player.global_position.distance_to(orbs[id].origin)
		if distance < closest:
			closest = distance
			target = orbs[id].origin
			has_target = true

func toggle_phantom() -> void:
	phantom_enabled = not phantom_enabled
	if phantom != null:
		phantom.visible = phantom_enabled
	notice.emit("Silk Echo " + ("awakened" if phantom_enabled else "dormant"))
	_refresh()

func physics_update(delta: float) -> void:
	animation_time += delta
	if phantom != null and phantom_enabled:
		phantom_clock += delta
		phantom.update_playback(phantom_clock)
		var p_dist := player.global_position.distance_to(phantom.global_position)
		if p_dist < 28.0:
			phantom_ping_timer -= delta
			if phantom_ping_timer <= 0.0:
				phantom_ping_timer = 6.0
				sound_requested.emit("trick")
				notice.emit("Silk Echo nearby · Leading the skyline")
	for id: String in orbs.keys():
		var item: Dictionary = orbs[id]
		var visual := item.node as Node3D
		visual.position.y = item.origin.y + sin(animation_time * 1.8 + item.origin.x) * 0.35
		visual.rotation.y += delta * 0.7
		if SwingMath.segment_hits_sphere(player.previous_position, player.global_position, item.origin, 2.6):
			if not debug_used:
				profile.collect(id)
			visual.queue_free()
			orbs.erase(id)
			sound_requested.emit("pickup")
			var count: int = profile.data.collected.size()
			var unlocked := ""
			for cosmetic: CosmeticDefinition in catalog.cosmetics:
				if cosmetic.threshold == count:
					unlocked = " · UNLOCKED " + cosmetic.title
			notice.emit("Lost thread found" + unlocked)
			_refresh()
	_refresh()
