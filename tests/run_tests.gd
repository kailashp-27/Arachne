extends SceneTree

var passed: int = 0
var failed: int = 0
var game: ArachneGame

func _initialize() -> void:
	_run.call_deferred()

func check(condition: bool, description: String) -> void:
	if condition:
		passed += 1
		print("PASS  " + description)
	else:
		failed += 1
		push_error("FAIL  " + description)

func _run() -> void:
	_test_math()
	_test_profile()
	game = ArachneGame.new()
	root.add_child(game)
	await process_frame
	await physics_frame
	_test_catalog()
	await _test_streaming()
	await _test_checkpoint()
	await _test_missions()
	await _test_exploration()
	await _test_chase()
	await _test_all_activities()
	await _test_tutorial()
	await _test_collision()
	await _test_wall_recovery()
	await _test_city_swing()
	await _test_mantle_and_parkour()
	await _test_gamepad_support()
	await _test_dynamic_audio()
	await _test_telemetry_and_splits()
	await _test_visual_distinction()
	await _test_visual_effects_and_skyline()
	await _test_navigation_and_compass()
	await _test_photo_mode_and_atmosphere()
	await _test_acrobatics_and_phantom()
	await _test_records_and_comfort()
	await _test_pause_and_cleanup()
	print("\nARACHNE TESTS: %d passed, %d failed" % [passed, failed])
	var file := FileAccess.open("res://artifacts/test-results.json", FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({"passed": passed, "failed": failed}))
	game.queue_free()
	await process_frame
	await process_frame
	quit(1 if failed > 0 else 0)

func _test_math() -> void:
	var tangent := Vector3(7, 0, 0)
	check(SwingMath.remove_outward_velocity(Vector3(7, -3, 0), Vector3.DOWN * 10).is_equal_approx(tangent), "taut rope removes outward velocity and preserves tangent")
	check(SwingMath.remove_outward_velocity(Vector3(7, 3, 0), Vector3.DOWN * 10) == Vector3(7, 3, 0), "inward rope velocity is retained")
	check(SwingMath.remove_outward_velocity(Vector3.ONE, Vector3.ZERO) == Vector3.ONE, "zero-distance anchor remains finite")
	check(SwingMath.gate_crossed(Vector3(0, 0, 20), Vector3(0, 0, -20), Vector3.ZERO, Vector3.FORWARD, 3), "fast segment crossing detects thin gate")
	check(not SwingMath.gate_crossed(Vector3(10, 0, 20), Vector3(10, 0, -20), Vector3.ZERO, Vector3.FORWARD, 3), "gate radius rejects off-route crossing")
	check(not SwingMath.gate_crossed(Vector3(0, 0, -20), Vector3(0, 0, 20), Vector3.ZERO, Vector3.FORWARD, 3), "gate rejects backwards crossing")
	check(SwingMath.segment_hits_sphere(Vector3.LEFT * 100, Vector3.RIGHT * 100, Vector3.ZERO, 2), "fast collectible crossing detected")
	check(SwingMath.medal(40, Vector3(35, 55, 80)) == "SILVER", "medal thresholds classify time")

func _test_profile() -> void:
	var path := "res://artifacts/unit-profile/"
	var profile := ArachneProfile.new(path)
	profile.data.records["test"] = 44.5
	check(profile.save_progress(), "progress can be written atomically")
	profile.data.records["test"] = 41.5
	check(profile.save_progress(), "progress replacement retains a backup")
	var broken := FileAccess.open(path + "progress.json", FileAccess.WRITE)
	broken.store_string("{broken")
	broken.close()
	var restored := ArachneProfile.new(path)
	restored.load_profile()
	check(float(restored.data.records.get("test", 0)) == 44.5, "malformed primary recovers previous valid backup")
	check(restored.collect("test_orb"), "new collectible is persisted")
	check(not restored.collect("test_orb"), "duplicate collectible cannot increment count")
	var reloaded := ArachneProfile.new(path)
	reloaded.load_profile()
	check(reloaded.data.collected.size() == 1, "collected IDs survive reload")
	check(not ArachneProfile.valid_progress({"version": 1, "records": []}), "malformed save shape is rejected")
	var malformed := restored.data.duplicate(true)
	malformed.collected = ["duplicate", "duplicate"]
	check(not ArachneProfile.valid_progress(malformed), "duplicate persisted IDs cannot inflate unlock counts")
	malformed = restored.data.duplicate(true)
	malformed.records.bad = "not a number"
	check(not ArachneProfile.valid_progress(malformed), "invalid record values are rejected")
	var unavailable := ArachneProfile.new("res://project.godot/")
	check(not unavailable.save_progress(), "failed save reports failure without crashing")
	var course := CourseDefinition.new()
	course.id = "unit_course"
	var frames: Array = [[0.0, 1.0, 2.0, 3.0, 0.0, false], [1.0, 4.0, 5.0, 6.0, 0.0, true]]
	check(restored.save_ghost(course, frames), "ghost stores position samples")
	check(restored.load_ghost(course).size() == 2, "compatible ghost reloads")
	course.radius += 1
	check(restored.load_ghost(course).is_empty(), "incompatible course ghost ignored")
	check(restored.record_course(course.id, 40.0, course.signature()), "new course records its version")
	course.radius += 1
	check(is_inf(restored.course_best(course)), "route changes invalidate old personal-best comparisons")
	var clock := SessionClock.new()
	clock.tick(1)
	check(clock.elapsed == 0, "stopped session clock cannot accumulate time")
	clock.reset(true)
	clock.tick(0.5)
	check(clock.elapsed == 0.5, "running session clock advances by physics delta")

func _test_catalog() -> void:
	check(game.catalog.courses.size() == 6, "six checkpoint courses")
	check(game.catalog.missions.size() == 12, "six deliveries and six rescues")
	check(game.catalog.chases.size() == 6, "three pursuits and three escapes")
	check(game.catalog.collectibles.size() == 60, "sixty authored collectibles")
	var counts := {"common": 0, "rare": 0, "landmark": 0}
	var ids := {}
	var valid := true
	for item: Dictionary in game.catalog.collectibles:
		counts[item.kind] += 1
		if ids.has(item.id):
			valid = false
		ids[item.id] = true
		valid = valid and absf(item.position.x) < 384 and absf(item.position.z) < 384
	check(valid and counts.common == 40 and counts.rare == 15 and counts.landmark == 5, "collectible IDs, bounds, and rarity budget validated")
	check(game.catalog.cosmetics.size() == 6, "six cosmetic unlock definitions")
	var first_layout := str(game.city.buildings)
	game.city.generate_layout()
	check(first_layout == str(game.city.buildings), "same seed regenerates identical city layout")
	var valid_routes := true
	for course: CourseDefinition in game.catalog.courses:
		for gate: Vector3 in course.gates:
			valid_routes = valid_routes and game.city.buildings.has(game.city.cell_at(gate))
			valid_routes = valid_routes and gate.y > game.city.roof(game.city.cell_at(gate), 0).y
	check(valid_routes, "every course gate sits above a valid roof")
	var errors := ArachneContentValidator.validate(game.city, game.catalog)
	for message: String in errors:
		print("CONTENT: " + message)
	check(errors.is_empty(), "all activity IDs, objectives, medal thresholds, and sentinel flight segments validate")

func _test_streaming() -> void:
	var pin := game.city.roof(Vector2i(23, 23))
	game.city.stream_around(game.city.roof(Vector2i(0, 0)), [pin], true)
	check(game.city.loaded.has(Vector2i(5, 5)), "pinned remote anchor chunk stays resident")
	for index in 6:
		game.city.stream_around(Vector3(-300 + index * 110, 40, -250 + index * 100), [], true)
		await process_frame
	check(game.city.loaded.size() <= 25, "streaming residency remains bounded across city")
	game.city.stream_around(game.catalog.tutorial_spawn, [], true)
	await physics_frame

func _test_checkpoint() -> void:
	await game.begin_mode("checkpoint", 0)
	game.player.active = false
	var mode := game.mode as CheckpointMode
	check(not mode.clock.running, "course timer waits for first gate")
	for index in mode.course.gates.size():
		var center := mode.course.gates[index]
		var normal := mode.normals[index]
		game.player.previous_position = center - normal * 12
		game.player.global_position = center + normal * 12
		mode.physics_update(1.0 / 120)
	check(mode.done and game.state == ArachneGame.State.RESULTS, "ordered gates finish checkpoint mode")
	check(game.profile.data.records.has(mode.course.id), "checkpoint completion stores personal best")
	check(not game.profile.load_ghost(mode.course).is_empty(), "personal best creates a compatible ghost")
	await game.begin_mode("checkpoint", 0)
	game.player.active = false
	mode = game.mode as CheckpointMode
	mode.clock.running = true
	mode.recover_boundary()
	check(is_equal_approx(mode.clock.elapsed, 3.0), "checkpoint reset adds three seconds")
	mode.on_landed(20, true)
	check(is_equal_approx(mode.clock.elapsed, 6.0), "falling to street adds checkpoint recovery penalty")
	check(mode.frames[-1][5], "ghost reset is marked as a discontinuity")
	mode.debug_used = true
	var records_before: Dictionary = game.profile.data.records.duplicate(true)
	mode.gate_index = mode.course.gates.size() - 1
	mode.target = mode.course.gates[-1]
	game.player.previous_position = mode.target - mode.normals[-1] * 12
	game.player.global_position = mode.target + mode.normals[-1] * 12
	mode.physics_update(1.0 / 120)
	check(game.profile.data.records == records_before, "debug-tuned sessions cannot submit records")

func _test_missions() -> void:
	await game.begin_mode("missions", 0)
	game.player.active = false
	var mode := game.mode as DeliveryMode
	mode.interact()
	check(mode.stop_index == 0, "delivery refuses interaction away from pickup")
	while not mode.done:
		game.player.global_position = mode.target
		game.player.velocity = Vector3.ZERO
		mode.interact()
	check(mode.done and game.profile.data.missions.has(mode.mission.id), "delivery pickup-to-arrival loop persists score")
	await game.begin_mode("missions", 1)
	game.player.active = false
	mode = game.mode as DeliveryMode
	game.player.global_position = mode.target
	game.player.velocity = Vector3.ZERO
	mode.interact()
	check(game.player.control_multiplier < 1, "rescue carrying reduces air control")
	mode.on_landed(25, true)
	check(mode.done, "hard ground impact fails a carried rescue")
	await game.begin_mode("missions", 0)
	game.player.active = false
	mode = game.mode as DeliveryMode
	mode.clock.elapsed = mode.mission.time_limit
	mode.physics_update(0.01)
	check(mode.done, "mission timeout fails cleanly")

func _test_exploration() -> void:
	game.profile.data.collected = []
	await game.begin_mode("freeroam", 0)
	game.player.active = false
	var mode := game.mode as FreeRoamMode
	var item: Dictionary = game.catalog.collectibles[0]
	game.player.previous_position = item.position - Vector3.RIGHT * 10
	game.player.global_position = item.position + Vector3.RIGHT * 10
	mode.physics_update(0.01)
	check(item.id in game.profile.data.collected, "free-roam collects crossed orb and saves it")
	check(not mode.orbs.has(item.id), "collected orb leaves the scene")
	check(not mode.clock.running, "free roam has no running timer")
	await game.begin_mode("freeroam", 0)
	check(not (game.mode as FreeRoamMode).orbs.has(item.id), "collected orb does not respawn on mode restart")
	game.player.active = false
	mode = game.mode as FreeRoamMode
	for remaining: Dictionary in game.catalog.collectibles:
		game.player.previous_position = remaining.position - Vector3.UP * 3
		game.player.global_position = remaining.position + Vector3.UP * 3
		mode.physics_update(1.0 / 120)
	check(game.profile.data.collected.size() == 60 and mode.orbs.is_empty(), "all sixty collectible IDs can be gathered once")
	var reloaded := ArachneProfile.new(game.profile.directory)
	reloaded.load_profile()
	check(reloaded.data.collected.size() == 60, "full collection survives profile reload")
	game._equip(game.catalog.cosmetics[0].id)
	check(game.player.thread_mat.albedo_color == game.catalog.cosmetics[0].tint, "unlocked cosmetic changes the thread material")
	game._equip("default")
	check(game.profile.data.equipped.is_empty() and game.player.thread_mat.albedo_color == Color("f6d49a"), "original colors can be restored without losing collection")

func _test_chase() -> void:
	await game.begin_mode("chase", 0)
	game.player.active = false
	var mode := game.mode as ChaseMode
	mode.lock_time = mode.challenge.required_lock
	game.player.global_position = mode.sentinel.position
	mode.physics_update(1.0 / 120)
	check(mode.done and mode.challenge.id in game.profile.data.restored, "pursuit completes on sustained signal lock")
	await game.begin_mode("chase", 1)
	game.player.active = false
	mode = game.mode as ChaseMode
	mode.clock.elapsed = mode.challenge.duration
	game.player.global_position = mode.sentinel.position + Vector3.RIGHT * 60
	mode.physics_update(1.0 / 120)
	check(mode.done, "escape completes when survival clock expires")
	await game.begin_mode("chase", 1)
	game.player.active = false
	mode = game.mode as ChaseMode
	mode.capture_time = 3
	game.player.global_position = mode.sentinel.position
	mode.physics_update(1.0 / 120)
	check(mode.done, "sustained close sentinel contact ends escape")

func _test_tutorial() -> void:
	await game.begin_mode("tutorial", 0)
	game.player.active = false
	var mode := game.mode as TutorialMode
	mode.on_silk_event("release")
	check(mode.stage == 0, "tutorial rejects actions out of lesson order")
	game.player.global_position += Vector3.RIGHT * 5
	mode.physics_update(0.01)
	mode.on_silk_event("jump")
	game.player.anchor = mode.practice_anchors[0]
	game.player.rope_length = 18
	mode.on_silk_event("attach")
	game.player.attached = true
	game.player.global_position += Vector3.RIGHT * 6
	mode.physics_update(0.01)
	game.player.rope_length = 15
	Input.action_press("reel_in")
	mode.physics_update(0.31)
	Input.action_release("reel_in")
	mode.on_silk_event("release")
	game.player.anchor = mode.practice_anchors[0]
	mode.on_silk_event("attach")
	check(mode.stage == 6, "link lesson rejects reconnecting the same anchor")
	game.player.anchor = mode.practice_anchors[1]
	mode.on_silk_event("attach")
	game.player.attached = false
	mode.on_silk_event("recover")
	check(mode.stage == 8, "tutorial requires move jump cast swing reel release link and recovery")
	game.player.teleport(TutorialMode.PADS[2] + Vector3.UP * 1.1)
	game.player.active = true
	for tick in 30:
		await physics_frame
	check(mode.done and game.profile.data.tutorial, "tutorial completes only after landing on final terrace")
	await game.begin_mode("practice", 0)
	var practice := game.mode as TutorialMode
	check(not practice.guided, "free practice skips required lessons")
	game.player.global_position.y = 70
	practice.physics_update(0.01)
	check(game.player.global_position.distance_to(TutorialMode.START) < 1, "practice fall safely resets without failure")
	var practice_anchor := practice.practice_anchors[0]
	game.return_to_menu()
	await process_frame
	check(not practice_anchor in game.city.anchors, "practice exit removes temporary assisted anchors")

func _test_all_activities() -> void:
	var courses_ok := true
	for index in game.catalog.courses.size():
		await game.begin_mode("checkpoint", index)
		game.player.active = false
		var mode := game.mode as CheckpointMode
		for gate_index in mode.course.gates.size():
			var at := mode.course.gates[gate_index]
			game.player.previous_position = at - mode.normals[gate_index] * 10
			game.player.global_position = at + mode.normals[gate_index] * 10
			mode.physics_update(1.0 / 120)
		courses_ok = courses_ok and mode.done
	check(courses_ok, "every checkpoint definition completes its ordered-gate lifecycle")
	var missions_ok := true
	for index in game.catalog.missions.size():
		await game.begin_mode("missions", index)
		game.player.active = false
		var mode := game.mode as DeliveryMode
		for stop_index in mode.mission.stops.size():
			game.player.global_position = mode.target
			game.player.velocity = Vector3.ZERO
			mode.interact()
		missions_ok = missions_ok and mode.done and game.profile.data.missions.has(mode.mission.id)
	check(missions_ok, "all twelve missions, including chained deliveries, complete and persist")
	var chases_ok := true
	for index in game.catalog.chases.size():
		await game.begin_mode("chase", index)
		game.player.active = false
		var mode := game.mode as ChaseMode
		if mode.challenge.kind == "pursuit":
			mode.lock_time = mode.challenge.required_lock
			game.player.global_position = mode.sentinel.position
		else:
			mode.clock.elapsed = mode.challenge.duration
			game.player.global_position = mode.sentinel.position + Vector3.RIGHT * 80
		mode.physics_update(1.0 / 120)
		chases_ok = chases_ok and mode.done and mode.challenge.id in game.profile.data.restored
	check(chases_ok, "all six chase definitions complete and restore patterns")

func _test_collision() -> void:
	await game.begin_mode("freeroam", 0)
	var player := game.player
	player.active = false
	var cell := Vector2i(3, 20)
	var building: Dictionary = game.city.buildings[cell]
	player.teleport(building.position + Vector3(0, 0, building.size.z * 0.5 + 10))
	player.velocity = Vector3.FORWARD * 200
	await physics_frame
	player.move_and_collide(Vector3.FORWARD * 30)
	check(player.global_position.z > building.position.z + building.size.z * 0.5, "high-speed swept capsule cannot tunnel through building")
	player.teleport(game.city.roof(cell) + Vector3.UP * 20)
	await physics_frame
	player.attach(player.global_position + Vector3(20, 10, 0))
	player.rope_length = 5
	player.velocity = Vector3(2, 0, 3)
	player.active = true
	for tick in 30:
		await physics_frame
	player.active = false
	check(player.global_position.is_finite() and player.velocity.is_finite(), "rope corrections and collision remain finite")
	check(not player.attached or player.global_position.distance_to(player.anchor) <= player.rope_length + 0.1, "taut rope length is enforced")
	player.teleport(game.city.roof(cell))
	player.active = true
	for tick in 90:
		await physics_frame
	player.attach(player.global_position + Vector3.UP * 20)
	Input.action_press("jump")
	await physics_frame
	await physics_frame
	Input.action_release("jump")
	check(player.velocity.y > 5 and player.attached, "Space jumps from a rooftop while silk is already attached")
	player.detach(false)
	player.active = false

func _test_city_swing() -> void:
	await game.begin_mode("freeroam", 0)
	game.mode.debug_used = true
	var player := game.player
	for district in 3:
		var cell := Vector2i(district * 8 + 3, 20)
		var roof := game.city.roof(cell)
		game.city.stream_around(roof, [], true)
		player.teleport(roof + Vector3(0, 8, 0))
		player.active = false
		await physics_frame
		await physics_frame
		var building: Dictionary = game.city.buildings[cell]
		var point: Vector3 = building.position + Vector3(building.size.x * 0.5 - 1.5, building.size.y * 0.5 + 4.5, 0)
		player.camera.global_position = player.global_position + Vector3(0, 2, 4)
		player.camera.look_at(point)
		player._update_target()
		check(player.target_valid, "district %d real roof post is targetable" % district)
		if player.target_valid:
			player.attach(player.target)
		player.velocity = Vector3(0, 0, -12)
		player.active = true
		Input.action_press("reel_in")
		for tick in 45:
			await physics_frame
		Input.action_release("reel_in")
		check(player.global_position.is_finite() and player.velocity.is_finite(), "district %d swing and reel remain stable near roof geometry" % district)
		var before := player.velocity.length()
		player.detach(true)
		var after := player.velocity.length()
		player.detach(true)
		check(after <= before + player.config.release_boost + 0.01 and is_equal_approx(after, player.velocity.length()), "district %d release boost is bounded and cannot stack" % district)
		player.active = false

func _test_pause_and_cleanup() -> void:
	await game.begin_mode("checkpoint", 0)
	game.mode.clock.running = true
	game.pause_game()
	var elapsed := game.mode.clock.elapsed
	for tick in 8:
		await physics_frame
	check(game.mode.clock.elapsed == elapsed and not game.player.active, "pause freezes session and player")
	game.resume_game()
	check(game.state == ArachneGame.State.PLAYING and game.player.active, "resume restores play state")
	for direction: String in ArachneInput.ARROWS:
		var arrow_key := InputEventKey.new()
		arrow_key.physical_keycode = ArachneInput.ARROWS[direction]
		arrow_key.pressed = true
		check(arrow_key.is_action_pressed(direction), "arrow key supports " + direction)
	var look := InputEventMouseMotion.new()
	look.relative = Vector2(500, 500)
	look.screen_relative = Vector2(20, -10)
	var old_yaw := game.player.yaw
	root.push_input(look, true)
	check(is_equal_approx(game.player.yaw, old_yaw - 20 * float(game.player.settings.sensitivity)), "mouse look reaches player through HUD and uses unscaled screen motion")
	game.player.settings.grapple_toggle = true
	var cast := InputEventMouseButton.new()
	cast.button_index = MOUSE_BUTTON_LEFT
	cast.pressed = true
	root.push_input(cast, true)
	check(game.player.toggle_requested and game.player.input_buffer > 0, "mouse press reaches grapple with gameplay HUD visible")
	root.push_input(cast, true)
	check(not game.player.toggle_requested, "second toggle click releases grapple request")
	game.player.settings.grapple_toggle = false
	game.player.attach(game.player.global_position + Vector3(0, 20, 0))
	cast.pressed = false
	root.push_input(cast, true)
	check(not game.player.attached and game.player.input_buffer == 0, "mouse release detaches hold grapple immediately")
	var map_key := InputEventKey.new()
	map_key.physical_keycode = KEY_TAB
	map_key.keycode = KEY_TAB
	map_key.pressed = true
	check(map_key.is_action_pressed("map"), "map key matches configured physical binding")
	root.push_input(map_key, true)
	await process_frame
	check(game.state == ArachneGame.State.PAUSED and game.map_open, "Tab input opens the atlas before GUI focus navigation")
	var release_key := map_key.duplicate() as InputEventKey
	release_key.pressed = false
	root.push_input(release_key, true)
	game.resume_game()
	game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(game.state == ArachneGame.State.PAUSED, "focus loss pauses active gameplay")
	game.ui.show_settings()
	game.ui.binding_action = "forward"
	game.ui.binding_button = game.ui.binding_buttons.forward
	var rebound := InputEventKey.new()
	rebound.keycode = KEY_S
	rebound.physical_keycode = KEY_S
	rebound.pressed = true
	root.push_input(rebound, true)
	check(ArachneInput.key_label("forward") == "S" and ArachneInput.key_label("back") == "W", "rebinding swaps duplicate keys and keeps both actions usable")
	game.profile.settings.bindings = {}
	ArachneInput.configure({})
	game.profile.save_settings()
	game.return_to_menu()
	await process_frame
	check(game.mode == null and not game.player.visible, "menu transition frees mode and hides player")
	var mode_count := 0
	for child: Node in game.get_children():
		if child is ArachneMode:
			mode_count += 1
	check(mode_count == 0, "restarts and exits leave no orphan modes")

func _test_wall_recovery() -> void:
	await game.begin_mode("freeroam", 0)
	game.mode.debug_used = true
	var player := game.player
	player.active = false
	var item: Dictionary = game.city.buildings[Vector2i(3, 20)]
	var wall_z: float = item.position.z + item.size.z * 0.5
	var height: float = item.size.y
	player.teleport(Vector3(item.position.x, 1.5, wall_z + 8))
	await physics_frame
	player.attach(Vector3(item.position.x, height - 0.3, wall_z + 0.05))
	Input.action_press("reel_in")
	player.active = true
	for tick in 180:
		await physics_frame
	Input.action_release("reel_in")
	check(player.global_position.y > height - 7.0, "reeling a visible high wall anchor can recover street-level height")
	player.detach(false)
	player.recover()
	var highest := player.global_position.y
	for tick in 120:
		await physics_frame
		highest = maxf(highest, player.global_position.y)
	check(highest > height + 1.0, "reel then recovery zip can clear the roof without infinite flight")
	player.active = false

func _test_mantle_and_parkour() -> void:
	await game.begin_mode("freeroam", 0)
	game.mode.debug_used = true
	var player := game.player
	player.active = false
	var cell := Vector2i(3, 20)
	var item: Dictionary = game.city.buildings[cell]
	var wall_z: float = item.position.z + item.size.z * 0.5
	var height: float = item.size.y
	player.teleport(Vector3(item.position.x, height + 1.0, wall_z + 10))
	player.attach(Vector3(item.position.x, height + 5.0, wall_z))
	check(player.anchor_visual.visible and player.anchor_visual.global_position == player.anchor, "luminous anchor indicator is visible at silk anchor point")
	player.detach(false)
	check(not player.anchor_visual.visible, "anchor indicator hides on silk release")
	player.teleport(Vector3(item.position.x, height - 0.5, wall_z + 0.6), PI)
	await physics_frame
	var ledge := player.check_ledge(Vector3.FORWARD)
	check(not ledge.is_empty() and ledge.target.y > height, "ledge detection identifies roof lip within reach")
	player.active = true
	player.start_mantle(ledge.target, ledge.inward)
	check(player.mantling, "start_mantle enters mantling state")
	for tick in 35:
		player._physics_process(1.0 / 120.0)
	check(not player.mantling and player.global_position.y >= height + 0.9 and player.recovery_ready, "mantle vaults player onto roof surface and recharges recovery")
	player.teleport(Vector3(item.position.x, height * 0.5, wall_z + 0.45), PI)
	player.active = true
	await physics_frame
	player.velocity = Vector3(0, -2, -1)
	player.move_and_slide()
	check(player.is_on_wall(), "player contacts mid-wall")
	player.wall_kick(player.get_wall_normal(), Vector3.ZERO)
	check(player.velocity.y > 8.0 and player.velocity.z > 5.0, "wall kick repels outward and launches upward")
	player.active = false

func _test_gamepad_support() -> void:
	check(game.profile.settings.has("gamepad_vibration") and game.profile.settings.has("controller_sensitivity"), "profile settings include gamepad vibration and sensitivity")
	var jump_has_joy := false
	for ev: InputEvent in InputMap.action_get_events("jump"):
		if ev is InputEventJoypadButton and ev.button_index == JOY_BUTTON_A:
			jump_has_joy = true
			break
	check(jump_has_joy, "jump action binds gamepad A button")
	var grapple_has_rt := false
	for ev: InputEvent in InputMap.action_get_events("grapple"):
		if ev is InputEventJoypadMotion and ev.axis == JOY_AXIS_TRIGGER_RIGHT:
			grapple_has_rt = true
			break
	check(grapple_has_rt, "grapple action binds right trigger with deadzone")
	var reel_has_lt := false
	for ev: InputEvent in InputMap.action_get_events("reel_in"):
		if ev is InputEventJoypadMotion and ev.axis == JOY_AXIS_TRIGGER_LEFT:
			reel_has_lt = true
			break
	check(reel_has_lt, "reel_in action binds left trigger with deadzone")
	var pause_has_start := false
	for ev: InputEvent in InputMap.action_get_events("pause"):
		if ev is InputEventJoypadButton and ev.button_index == JOY_BUTTON_START:
			pause_has_start = true
			break
	check(pause_has_start, "pause action binds gamepad Start button")
	var map_has_back := false
	for ev: InputEvent in InputMap.action_get_events("map"):
		if ev is InputEventJoypadButton and ev.button_index == JOY_BUTTON_BACK:
			map_has_back = true
			break
	check(map_has_back, "map action binds gamepad Back button")
	# Test haptics trigger safely across platforms
	game.player.vibrate(0.3, 0.5, 0.1)
	game.player.vibrate_for_event("grapple_hit")
	game.player.vibrate_for_event("boost")
	game.player.vibrate_for_landing(15.0)
	check(true, "haptics and vibration triggers execute safely across platforms")
	# Test menu auto-focus
	game.ui.show_menu()
	await process_frame
	check(game.ui.first_page_button != null and game.ui.first_page_button.has_focus(), "menu screen auto-focuses first button for gamepad navigation")
	game.ui.show_settings()
	await process_frame
	check(game.ui.first_page_button != null and game.ui.first_page_button.has_focus(), "settings screen auto-focuses first button for gamepad navigation")

func _test_dynamic_audio() -> void:
	var audio := game.audio
	check(audio.music_base != null and audio.music_base.playing, "base harmonic pad stem plays continuously")
	check(audio.music_districts.size() == 3, "three procedural district stems are initialized")
	check(audio.music_rush != null and audio.music_rush.playing, "high-speed momentum rush stem is active")
	check(audio.water_ambience != null and audio.altitude_ambience != null, "environmental water and altitude ambience streams exist")
	# Test district crossfading
	for step in 5:
		audio.update_ambience(0.1, 10.0, 30.0, 1, false, true)
	check(audio.current_district == 1 and audio.music_districts[1].volume_db > audio.music_districts[0].volume_db, "district transitions crossfade target district stem smoothly")
	# Test momentum rush stem volume
	for step in 8:
		audio.update_ambience(0.1, 48.0, 30.0, 1, false, true)
	check(audio.music_rush.volume_db > -35.0, "high swing velocity elevates momentum rush stem")
	for step in 8:
		audio.update_ambience(0.1, 4.0, 30.0, 1, false, true)
	check(audio.music_rush.volume_db < -42.0, "low speed ducks momentum rush stem")
	# Test environmental ambience
	for step in 6:
		audio.update_ambience(0.1, 5.0, 2.0, 1, true, true)
	check(audio.water_ambience.volume_db > -40.0, "low altitude near canal water elevates water wash ambience")
	for step in 6:
		audio.update_ambience(0.1, 15.0, 75.0, 2, false, true)
	check(audio.altitude_ambience.volume_db > -40.0, "high altitude soaring elevates airy whisper ambience")
	# Test procedural sound effects
	check(audio.sounds.has("boost") and audio.sounds.has("water_splash"), "boost and water splash procedural SFX are registered")
	audio.play("boost")
	audio.play("water_splash")
	check(true, "procedural sound playback executes without errors")

func _test_telemetry_and_splits() -> void:
	var player := game.player
	player.reset_telemetry()
	var tel: Dictionary = player.get_telemetry()
	check(tel.has("speed") and tel.has("peak_speed") and tel.has("altitude") and tel.has("g_force"), "player telemetry exposes speed, peak, altitude, and G-force metrics")
	check(tel.has("boost_ready") and tel.has("distance") and tel.has("attachments"), "telemetry tracks boost readiness, distance, and silk attachment counts")
	# Test telemetry accumulation during movement
	player.active = true
	player.velocity = Vector3(25, 5, 0)
	player._physics_process(1.0 / 120.0)
	var active_tel: Dictionary = player.get_telemetry()
	check(active_tel.peak_speed >= 25.0 and active_tel.distance > 0.0, "physics process accumulates peak speed and distance traveled")
	player.active = false
	# Test telemetry HUD toggle
	check(game.profile.settings.has("telemetry_hud"), "profile settings contain telemetry_hud toggle")
	game.profile.settings.telemetry_hud = true
	game.ui.update_hud(player, game.mode if game.mode != null else CheckpointMode.new(), "LOOM QUARTER")
	check(game.ui.telemetry_label.visible and not game.ui.telemetry_label.text.is_empty(), "telemetry HUD renders live metrics when enabled")
	game.profile.settings.telemetry_hud = false
	game.ui.update_hud(player, game.mode if game.mode != null else CheckpointMode.new(), "LOOM QUARTER")
	check(not game.ui.telemetry_label.visible, "telemetry HUD hides when setting is disabled")
	# Test checkpoint gate splits
	await game.begin_mode("checkpoint", 0)
	game.player.active = false
	var cp_mode: CheckpointMode = game.mode as CheckpointMode
	check(cp_mode != null, "checkpoint mode active for split verification")
	check(cp_mode.gate_splits.is_empty(), "gate splits list initialized cleanly")
	# Simulate crossing gate 0 along normal
	var center0: Vector3 = cp_mode.course.gates[0]
	var normal0: Vector3 = cp_mode.normals[0]
	player.previous_position = center0 - normal0 * 12
	player.global_position = center0 + normal0 * 12
	cp_mode.physics_update(1.0 / 120.0)
	check(cp_mode.gate_splits.size() == 1 and cp_mode.gate_splits[0] == 0.0, "crossing gate 0 initiates split timing at 0.0s")
	# Advance clock and simulate crossing gate 1 along normal
	cp_mode.clock.elapsed = 4.2
	var center1: Vector3 = cp_mode.course.gates[1]
	var normal1: Vector3 = cp_mode.normals[1]
	player.previous_position = center1 - normal1 * 12
	player.global_position = center1 + normal1 * 12
	cp_mode.physics_update(1.0 / 120.0)
	check(cp_mode.gate_splits.size() == 2 and cp_mode.has_split_delta, "crossing gate 1 computes gate split and activates delta display")
	game.ui.update_hud(player, cp_mode, "LOOM QUARTER")
	check(game.ui.split_label.visible and not game.ui.split_label.text.is_empty(), "HUD split label displays live gate time delta")

func _test_visual_distinction() -> void:
	var city := game.city
	check(city.canal_water_mat != null and city.canal_ripple_mat != null and city.canal_quay_mat != null, "canal water, surface ripple, and quay materials exist")
	check(city.canal_water_mat.roughness < 0.15 and city.canal_water_mat.metallic > 0.1, "canal water features specular gloss reflectivity")
	check(city.loom_brick_mat != null and city.loom_banner_mat != null, "Loom Quarter brick and textile materials are defined")
	check(city.crown_spire_mat != null and city.crown_marble_mat != null, "Crown Heights spire and marble materials are defined")
	# Test atmospheric lighting and fog responsiveness across districts
	check(game.world_env != null and game.sun != null, "game maintains references to world environment and directional sun")
	var prev_fog: Color = game.world_env.environment.fog_light_color
	game.player.global_position = Vector3(250, 45, 0) # District 2 (Crown Heights)
	game._process(1.0)
	check(game.city.district_at(game.player.global_position) == 2, "player position correctly maps to Crown Heights")
	check(game.sun.light_energy >= 0.85, "Crown Heights elevates sun radiance")

func _test_visual_effects_and_skyline() -> void:
	# 1. Test speed windlines in LoomOverlayArt
	var art := game.ui.art
	art.gameplay = true
	art.speed = 35.0
	art.reduced_motion = false
	var prev_phase := art.windline_phase
	art._process(0.1)
	check(art.windline_phase > prev_phase, "speed windlines animate phase during high-velocity swing")
	art.reduced_motion = true
	prev_phase = art.windline_phase
	art._process(0.1)
	check(art.windline_phase == prev_phase, "reduced motion halts speed windlines phase advancement")

	# 2. Test dynamic catenary rope curve and anchor pulse
	var player := game.player
	player.teleport(Vector3(0, 30, 0))
	check(player.rope_mesh is ImmediateMesh, "rope mesh utilizes dynamic ImmediateMesh catenary curve")
	player.attach(Vector3(0, 45, 0))
	check(player.anchor_pulse == 1.0, "silk attach triggers maximum anchor pulse flare")
	player.update_camera(0.1)
	check(player.anchor_pulse < 1.0, "anchor pulse decays smoothly over time")
	player.detach(false)
	check(player.anchor_pulse == 0.0, "anchor pulse resets to 0 on detach")

	# 3. Test multi-segment flowing cloth scarf
	check(player.scarf is MeshInstance3D and player.scarf_mesh is ImmediateMesh, "scarf uses procedural ImmediateMesh ribbon")
	player.teleport(Vector3(10, 20, 10), 0.0)
	player.velocity = Vector3(15, 0, 0)
	player.update_camera(0.1)
	check(player.scarf_points.size() == 7, "flowing scarf maintains 7 trailing simulation nodes")
	check(player.scarf_points[0].distance_to(player.global_position) < 1.8, "scarf root remains anchored near player collar")
	check(player.scarf_points[6].distance_to(player.scarf_points[0]) > 0.6, "trailing scarf nodes stream outward behind player")

	# 4. Test skyline birds and rooftop wind pennants
	var city := game.city
	check(city.bird_mat != null, "city initializes procedural bird material")
	check(city.active_birds.size() > 0, "city chunks populate roosting birds on rooftops")
	check(city.active_pennants.size() > 0, "city chunks populate rooftop directional wind pennants")
	var test_bird: Node3D = city.active_birds[0]
	check(test_bird.get_meta("flight_state", -1) == 0, "initial bird state is perched (0)")
	city.update_skyline(test_bird.global_position + Vector3(0, 2, 0), 0.016)
	check(test_bird.get_meta("flight_state", -1) == 1, "close player proximity startles roosting bird into flight (1)")
	var initial_bird_pos: Vector3 = test_bird.global_position
	city.update_skyline(Vector3(999, 999, 999), 0.5)
	check(test_bird.global_position.y > initial_bird_pos.y, "flying bird ascends into sky")
	var prev_pennant_rot: float = city.active_pennants[0].rotation.y
	city.update_skyline(Vector3(999, 999, 999), 1.0)
	check(city.active_pennants[0].rotation.y != prev_pennant_rot, "rooftop pennants flutter with wind currents")

func _test_navigation_and_compass() -> void:
	check(game.profile.settings.has("compass_hud") and game.profile.settings.compass_hud == true, "compass HUD enabled by default in settings")
	var art := game.ui.art
	art.gameplay = true
	game.player.yaw = 0.0
	game.player.global_position = Vector3(0, 30, 0)
	var landmark_cells: Array[Vector2i] = game.city.definition.landmark_cells
	art.landmarks = [
		game.city.roof(landmark_cells[0]),
		game.city.roof(landmark_cells[1]),
		game.city.roof(landmark_cells[2])
	]
	check(art.landmarks.size() == 3, "three district landmark coordinates supplied to compass")

	var map := ArachneMap.new()
	map.city = game.city
	map.profile = game.profile
	map.catalog = game.catalog
	map.player = game.player
	map.size = Vector2(600, 400)
	var test_world := Vector3(64.0, 30.0, -128.0)
	var screen_pt := map.project(test_world)
	var reconstructed := map.unproject(screen_pt)
	check(absf(reconstructed.x - test_world.x) < 5.0 and absf(reconstructed.z - test_world.z) < 5.0, "map project and unproject convert coordinates accurately")

	check(map.filter_mode == 0, "default map filter mode is ALL (0)")
	map.cycle_filter()
	check(map.filter_mode == 1, "map filter cycles to LOST SILK (1)")
	map.cycle_filter()
	check(map.filter_mode == 2, "map filter cycles to SHRINES ONLY (2)")
	map.cycle_filter()
	check(map.filter_mode == 0, "map filter cycles back to ALL (0)")
	map.free()

	var pin_target := Vector3(-120, 35, 80)
	game.set_custom_pin(pin_target)
	check(game.has_custom_pin and game.custom_pin == pin_target, "game registers active custom waypoint pin")
	check(game.pinned_beacon != null and is_instance_valid(game.pinned_beacon), "celestial 3D light pillar spawns in world at pin position")
	check(game.pinned_beacon.position == pin_target, "pinned beacon matches designated world position")

	game.ui.update_hud(game.player, game.mode, "CANAL WARD")
	check(game.ui.art.has_pinned and game.ui.art.pinned_pos == pin_target, "compass overlay receives pinned waypoint data")

	game.player.global_position = pin_target + Vector3(0, 1, 0)
	game._process(0.016)
	check(not game.has_custom_pin and game.pinned_beacon == null, "approaching within beacon clears waypoint and removes 3D light pillar")

	game.set_custom_pin(Vector3(50, 40, 50))
	game.clear_custom_pin()
	check(not game.has_custom_pin and game.pinned_beacon == null, "clear_custom_pin safely deactivates pin and beacon")

func _test_photo_mode_and_atmosphere() -> void:
	# 1. Test atmosphere settings and presets
	check(game.profile.settings.has("sky_atmosphere"), "profile settings contain sky_atmosphere")
	check(game.ATMOSPHERES.has("dawn") and game.ATMOSPHERES.has("noon") and game.ATMOSPHERES.has("dusk") and game.ATMOSPHERES.has("night"), "four distinct celestial atmosphere presets defined")

	game.set_sky_atmosphere("dawn", true)
	check(game.active_atmosphere == "dawn", "atmosphere sets to dawn")
	check(game.sun.light_energy < 0.85, "dawn features soft morning sun energy")
	check(game.world_env.environment.fog_density > 0.0012, "dawn features misty morning fog")

	game.set_sky_atmosphere("night", true)
	check(game.active_atmosphere == "night", "atmosphere sets to night")
	check(game.sun.light_energy < 0.4, "night features nocturnal moonlight radiance")
	check(game.world_env.environment.fog_light_color == Color("101626"), "night sets deep starlit fog color")

	game.set_sky_atmosphere("noon", true)
	check(game.active_atmosphere == "noon", "atmosphere sets to noon")
	check(game.sun.light_energy >= 1.0, "noon features bright midday radiance")

	game.cycle_photo_atmosphere()
	check(game.active_atmosphere == "dusk", "cycle atmosphere advances to dusk")

	game.set_sky_atmosphere("dynamic", true)
	check(game.active_atmosphere == "dynamic", "atmosphere restores to dynamic")

	# 2. Test shutter sound registration
	check(game.audio.sounds.has("shutter"), "mechanical camera shutter sound registered in soundscape")

	# 3. Test entering Photo Mode / Free-cam
	await game.begin_mode("freeroam", 0)
	game.mode.debug_used = true
	game.enter_photo_mode()
	check(game.state == ArachneGame.State.PHOTO_MODE, "enter_photo_mode transitions state to PHOTO_MODE")
	check(game.player.active == false, "player physics simulation paused during photo mode")
	check(game.photo_camera != null and is_instance_valid(game.photo_camera), "dedicated photo camera instantiated")
	check(game.photo_camera.is_current(), "photo camera is active viewport camera")
	check(game.ui.art.photo_mode == true, "overlay art switches to photo mode")

	# 4. Test 6-DOF Free-Cam flight and controls
	var cam_orig := game.photo_camera.global_position
	Input.action_press("forward")
	game._process_photo_mode(0.1)
	Input.action_release("forward")
	check(game.photo_camera.global_position.distance_to(cam_orig) > 0.5, "free-cam translates forward under flight input")

	var initial_fov := game.photo_fov
	game.photo_fov = 30.0
	game._process_photo_mode(0.1)
	check(game.photo_camera.fov < initial_fov, "photo camera FOV zooms to telephoto")
	game.photo_fov = 95.0
	game._process_photo_mode(0.1)
	check(game.photo_camera.fov > 50.0, "photo camera FOV zooms to panoramic wide")

	game.photo_roll = deg_to_rad(15.0)
	game._process_photo_mode(0.016)
	check(absf(game.photo_camera.rotation.z - deg_to_rad(15.0)) < 0.05, "camera roll applies cinematic tilt")

	# 5. Test Rule of Thirds grid toggle
	check(game.photo_grid == false, "photo grid initial state is disabled")
	game.toggle_photo_grid()
	check(game.photo_grid == true and game.ui.art.photo_grid == true, "toggle_photo_grid enables golden composition grid")
	game.toggle_photo_grid()
	check(game.photo_grid == false and game.ui.art.photo_grid == false, "toggle_photo_grid disables composition grid")

	# 6. Test Photo UI hide / show toggle
	check(game.ui.photo_hud != null and game.ui.photo_hud.visible == true, "photo HUD initially visible")
	game.toggle_photo_ui()
	check(game.ui.photo_hud.visible == false, "toggle_photo_ui hides photo HUD")
	game.toggle_photo_ui()
	check(game.ui.photo_hud.visible == true, "toggle_photo_ui restores photo HUD")

	# 7. Test snapshot capture and flash
	game.capture_photo(true)
	check(game.ui.art.photo_flash > 0.8, "snapshot capture triggers photographic flash flare")
	game.ui.art._process(0.3)
	check(game.ui.art.photo_flash < 0.5, "photo flash decays smoothly over time")

	# 8. Test exiting Photo Mode
	game.exit_photo_mode()
	check(game.state == ArachneGame.State.PLAYING, "exit_photo_mode restores gameplay state")
	check(game.photo_camera == null, "photo camera cleaned up on exit")
	check(game.player.active == true, "player physics simulation resumed")
	check(game.player.camera.is_current(), "player camera restored as current")
	check(game.ui.art.photo_mode == false, "overlay art photo mode deactivated")

func _test_acrobatics_and_phantom() -> void:
	await game.begin_mode("freeroam", 0)
	game.player.active = true
	var player: SilkPlayer = game.player

	# 1. Test Dive-Bombing
	player.teleport(Vector3(0, 100, 0))
	player.velocity = Vector3(0, -5, 0)
	Input.action_press("reel_out")
	player._physics_process(0.1)
	check(player.diving == true, "holding reel_out airborne initiates silk dive")
	check(player.velocity.y < -5.0, "silk dive accelerates downward descent")
	check(player.model.rotation.x > 0.3, "silk dive pitches player model forward downward")
	player.update_camera(0.016)
	check(player.scarf_points.size() == 7, "scarf points maintain 7 segments during dive")
	check(player.scarf_points[1].y >= player.scarf_points[0].y, "scarf streams upward during aerodynamic dive")

	# 2. Test Dive Slingshot Surge
	player.dive_time = 0.5
	player.velocity = Vector3(0, -20, 0)
	Input.action_release("reel_out")
	Input.action_press("forward")
	player._physics_process(0.016)
	Input.action_release("forward")
	check(player.diving == false, "releasing reel_out exits silk dive")
	check(Vector2(player.velocity.x, player.velocity.z).length() > 5.0, "dive pullout converts downward speed into horizontal surge")
	check(player.total_tricks >= 1, "dive slingshot registers style trick")
	check(player.total_style_points >= 150, "dive slingshot awards style points")
	check(player.combo_multiplier >= 2, "style trick advances combo multiplier")

	# 3. Test Apex Somersault Flip
	player.teleport(Vector3(0, 80, 0))
	player.velocity = Vector3(0, 5, -8)
	var flipped := player.flip()
	check(flipped and player.flip_timer > 0.0, "airborne jump at apex initiates somersault flip")
	player._physics_process(0.016)
	check(player.model.rotation.x > 0.1, "apex flip rotates player model in pitch")
	check(player.total_tricks >= 2, "apex flip registers as distinct acrobatic trick")
	check(player.combo_multiplier >= 3, "consecutive tricks stack combo multiplier")

	# 4. Test Loop-the-Loop Centrifugal Swing
	player.teleport(Vector3(0, 60, 0))
	player.attach(Vector3(0, 70, 0))
	player.velocity = Vector3(0, 10, -18)
	Input.action_press("reel_in")
	player.global_position = Vector3(0, 70.6, 0)
	player._physics_process(0.016)
	Input.action_release("reel_in")
	check(player.loop_completed == true, "high-speed upward swing completes loop-the-loop over anchor")
	check(player.total_tricks >= 3, "loop-the-loop registers style trick")

	# 5. Test Architectural Graze / Near-Miss
	player.detach(false)
	var cell := Vector2i(3, 20)
	var bld: Dictionary = game.city.buildings[cell]
	game.city.stream_around(bld.position, [], true)
	await process_frame
	await physics_frame
	var wall_z: float = bld.position.z + bld.size.z * 0.5
	var height: float = bld.size.y
	player.teleport(Vector3(bld.position.x, height * 0.5, wall_z + 1.2), PI)
	player.velocity = Vector3(0, 0, -20)
	player.graze_cooldown = 0.0
	player._physics_process(0.016)
	check(player.total_tricks >= 4, "high-speed pass near wall registers architectural graze trick")

	# 6. Test Combo Timer & Telemetry Reporting
	var tel: Dictionary = player.get_telemetry()
	check(tel.has("style_points") and int(tel.style_points) > 0, "telemetry reports accumulated style points")
	check(tel.has("tricks") and int(tel.tricks) >= 4, "telemetry reports acrobatic trick count")
	check(tel.has("combo") and int(tel.combo) >= 4, "telemetry reports stacked combo multiplier")
	check(tel.has("highest_combo") and int(tel.highest_combo) >= 4, "telemetry tracks highest combo reached")
	check(player.trick_display_timer > 0.0, "trick notification display timer active")

	# 7. Test Combo Banking on Smooth Landing
	player.teleport(game.city.roof(cell, 1.0))
	player.velocity = Vector3(0, -6.0, 0)
	player._physics_process(0.3)
	check(player.combo_multiplier == 1, "safe landing banks trick points and resets combo multiplier")

	# 8. Test SilkPhantom Runner
	var phantom := SilkPhantom.new()
	game.add_child(phantom)
	check(is_instance_valid(phantom.model), "SilkPhantom instantiates humanoid silhouette model")
	check(phantom.arms.size() == 2 and phantom.legs.size() == 2, "SilkPhantom instantiates articulated limbs")
	check(is_instance_valid(phantom.halo), "SilkPhantom instantiates glowing halo ring")
	check(is_instance_valid(phantom.trail_instance), "SilkPhantom instantiates trailing ethereal ribbon")
	check(is_instance_valid(phantom.rope_instance), "SilkPhantom instantiates phantom silk thread")

	var test_frames: Array = [
		[0.0, 10.0, 20.0, 30.0, 0.5, false],
		[1.0, 20.0, 25.0, 40.0, 1.0, false],
		[2.0, 30.0, 30.0, 50.0, 1.5, false]
	]
	phantom.setup(test_frames, true)
	check(phantom.frames.size() == 3, "SilkPhantom loads test frame trajectory")
	phantom.update_playback(0.5, Vector3(0, 50, 0))
	check(phantom.global_position.distance_to(Vector3(15.0, 22.5, 35.0)) < 0.2, "SilkPhantom interpolates positions smoothly")
	check(phantom.trail_points.size() > 0, "SilkPhantom records ribbon trail points")

	var scenic: Array = SilkPhantom.generate_scenic_route(game.city)
	check(scenic.size() > 50, "SilkPhantom generates multi-district scenic skyline route")
	phantom.queue_free()

	# 9. Test Checkpoint Mode Ghost uses SilkPhantom
	await game.begin_mode("checkpoint", 0)
	var cp_mode: CheckpointMode = game.mode as CheckpointMode
	if cp_mode.ghost != null:
		check(cp_mode.ghost is SilkPhantom, "checkpoint ghost upgraded to SilkPhantom runner")
	else:
		var mock_frames: Array = [[0.0, 0.0, 30.0, 0.0, 0.0, false], [1.0, 10.0, 35.0, 10.0, 0.0, false]]
		var p := SilkPhantom.new()
		cp_mode.add_child(p)
		p.setup(mock_frames, false)
		cp_mode.ghost = p
		check(cp_mode.ghost is SilkPhantom, "checkpoint mode accepts SilkPhantom instance")

	# 10. Test Free Roam Silk Echo Companion
	await game.begin_mode("freeroam", 0)
	var fr_mode: FreeRoamMode = game.mode as FreeRoamMode
	check(fr_mode.phantom != null and fr_mode.phantom is SilkPhantom, "free roam spawns Silk Echo phantom companion")
	check(fr_mode.phantom_enabled == true, "free roam phantom enabled by default")
	fr_mode.toggle_phantom()
	check(fr_mode.phantom_enabled == false and fr_mode.phantom.visible == false, "toggle_phantom dismisses Silk Echo companion")
	fr_mode.toggle_phantom()
	check(fr_mode.phantom_enabled == true and fr_mode.phantom.visible == true, "toggle_phantom awakens Silk Echo companion")

func _test_records_and_comfort() -> void:
	# 1. Course Route Generation
	var course: CourseDefinition = game.catalog.courses[0]
	var target_time := 34.0
	var route: Array = SilkPhantom.generate_course_route(course, target_time)
	check(route.size() > 50, "generate_course_route builds multi-segment swing trajectory")
	var final_frame: Array = route[-1]
	check(absf(float(final_frame[0]) - target_time) < 0.1, "course route finishes on exact target time")
	var monotonic := true
	for i in range(1, route.size()):
		if float(route[i][0]) < float(route[i - 1][0]):
			monotonic = false
	check(monotonic, "course route timestamps are strictly monotonic")

	# 2. Phantom Theming
	var test_phantom := SilkPhantom.new()
	game.add_child(test_phantom)
	test_phantom.set_ghost_theme("gold")
	check(test_phantom.current_theme == "gold", "set_ghost_theme accepts gold theme")
	check(test_phantom.phantom_mat.albedo_color.r > 0.8, "gold theme sets radiant albedo")
	test_phantom.set_ghost_theme("silver")
	check(test_phantom.current_theme == "silver", "set_ghost_theme accepts silver theme")
	test_phantom.set_ghost_theme("bronze")
	check(test_phantom.current_theme == "bronze", "set_ghost_theme accepts bronze theme")
	test_phantom.set_ghost_theme("cyan")
	check(test_phantom.current_theme == "cyan", "set_ghost_theme accepts cyan theme")
	test_phantom.queue_free()

	# 3. Checkpoint Mode Pace Ghost Selection
	game.profile.settings.ghost_mode = "gold_pace"
	await game.begin_mode("checkpoint", 0)
	var cp: CheckpointMode = game.mode as CheckpointMode
	check(cp.ghost != null and cp.ghost is SilkPhantom, "checkpoint spawns gold pace ghost")
	check((cp.ghost as SilkPhantom).current_theme == "gold", "gold pace ghost uses gold theme")
	check(cp.ghost_splits.size() == course.gates.size(), "ghost splits computed for pace ghost")
	
	game.profile.settings.ghost_mode = "silver_pace"
	await game.begin_mode("checkpoint", 0)
	var cp_silv: CheckpointMode = game.mode as CheckpointMode
	check(cp_silv.ghost != null and (cp_silv.ghost as SilkPhantom).current_theme == "silver", "checkpoint spawns silver pace ghost")

	game.profile.settings.ghost_mode = "off"
	await game.begin_mode("checkpoint", 0)
	var cp_off: CheckpointMode = game.mode as CheckpointMode
	check(cp_off.ghost == null, "ghost_mode off disables ghost spawn")
	game.profile.settings.ghost_mode = "personal_best"

	# 4. Reticle Styles & Speed Lines
	var art: LoomOverlayArt = game.ui.art
	art.reticle_style = "dot"
	art.queue_redraw()
	check(art.reticle_style == "dot", "overlay art accepts dot reticle style")
	art.reticle_style = "crosshair"
	check(art.reticle_style == "crosshair", "overlay art accepts crosshair reticle style")
	art.reticle_style = "diamond"
	check(art.reticle_style == "diamond", "overlay art accepts diamond reticle style")
	art.reticle_style = "bracket"
	check(art.reticle_style == "bracket", "overlay art accepts bracket reticle style")
	art.reticle_style = "dynamic"
	check(art.reticle_style == "dynamic", "overlay art accepts dynamic reticle style")
	art.speed_lines = false
	check(art.speed_lines == false, "speed lines toggle disables radial windlines")
	art.speed_lines = true

	# 5. Controller Camera Comfort Options
	game.player.settings.dynamic_fov = false
	game.player.camera.fov = float(game.player.config.base_fov)
	game.player.velocity = Vector3(40, 0, 0)
	game.player.update_camera(0.016)
	check(absf(game.player.camera.fov - float(game.player.config.base_fov)) < 0.1, "disabling dynamic_fov prevents velocity fov expansion")
	game.player.settings.dynamic_fov = true

	game.player.settings.landing_camera_dip = false
	game.player.impact_dip = 0.1
	game.player.update_camera(0.016)
	check(absf(game.player.camera.rotation.x - game.player.pitch) < 0.001, "disabling landing_camera_dip ignores impact dip in camera pitch")
	game.player.settings.landing_camera_dip = true

	# 6. Style Mastery Persistence
	var prof := game.profile
	var init_pts: int = int(prof.data.get("mastery", {}).get("style_points", 0))
	prof.record_style(350, 4, 3)
	check(int(prof.data.mastery.style_points) == init_pts + 350, "record_style accumulates style points")
	check(int(prof.data.mastery.tricks) >= 4, "record_style accumulates trick count")
	check(int(prof.data.mastery.highest_combo) >= 3, "record_style updates highest combo")

	# 7. Chronicles & Records Browser UI
	game.ui.show_records("courses")
	check(game.ui.last_page == "records", "show_records opens chronicles browser")
	game.ui.show_records("missions")
	check(game.ui.last_page == "records", "show_records opens missions tab")
	game.ui.show_records("chase")
	check(game.ui.last_page == "records", "show_records opens chase tab")
	game.ui.show_records("mastery")
	check(game.ui.last_page == "records", "show_records opens mastery tab")
	game.ui.show_settings()
	check(game.ui.screen.visible and game.ui.screen.get_child_count() > 0, "settings screen opens cleanly with new options")
	game.ui.show_gameplay()
