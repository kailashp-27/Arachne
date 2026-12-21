class_name ArachneGame
extends Node3D

enum State { MENU, LOADING, PLAYING, PAUSED, RESULTS, PHOTO_MODE }
var state: State = State.MENU

const ATMOSPHERES := {
	"dawn": {
		"sky_top": Color("223b56"),
		"sky_horizon": Color("d99587"),
		"ground_horizon": Color("d99587"),
		"ground_bottom": Color("2b3440"),
		"ambient_color": Color("826a78"),
		"ambient_energy": 0.42,
		"sun_color": Color("ffb988"),
		"sun_energy": 0.78,
		"sun_rotation": Vector3(-14, -75, 0),
		"fog_color": Color("6c555e"),
		"fog_density": 0.0016
	},
	"noon": {
		"sky_top": Color("1c4e80"),
		"sky_horizon": Color("90bfe0"),
		"ground_horizon": Color("90bfe0"),
		"ground_bottom": Color("213848"),
		"ambient_color": Color("7698bd"),
		"ambient_energy": 0.48,
		"sun_color": Color("fff6e5"),
		"sun_energy": 1.05,
		"sun_rotation": Vector3(-55, -30, 0),
		"fog_color": Color("476885"),
		"fog_density": 0.0010
	},
	"dusk": {
		"sky_top": Color("261d3d"),
		"sky_horizon": Color("d46b48"),
		"ground_horizon": Color("d46b48"),
		"ground_bottom": Color("1c1524"),
		"ambient_color": Color("75535e"),
		"ambient_energy": 0.38,
		"sun_color": Color("ff8c42"),
		"sun_energy": 0.85,
		"sun_rotation": Vector3(-12, 65, 0),
		"fog_color": Color("5c3842"),
		"fog_density": 0.0014
	},
	"night": {
		"sky_top": Color("080c18"),
		"sky_horizon": Color("18233c"),
		"ground_horizon": Color("18233c"),
		"ground_bottom": Color("060810"),
		"ambient_color": Color("313f5c"),
		"ambient_energy": 0.22,
		"sun_color": Color("88a6d4"),
		"sun_energy": 0.32,
		"sun_rotation": Vector3(-42, 140, 0),
		"fog_color": Color("101626"),
		"fog_density": 0.0018
	}
}

var profile: ArachneProfile
var city: ArachneCity
var catalog := ArachneCatalog.new()
var player: SilkPlayer
var ui: ArachneInterface
var audio: ArachneSoundscape
var mode: ArachneMode
var menu_camera: Camera3D
var menu_time: float = 0.0
var selected_kind: String = "tutorial"
var selected_index: int = 0
var stream_clock: float = 0.0
var menu_focus := Vector3(-200, 30, 80)
var map_open: bool = false
var automated: bool = false
var preview_name: String = ""
var preview_clock: float = 0.0
var ignore_focus_loss: bool = false
var world_env: WorldEnvironment
var sun: DirectionalLight3D
var custom_pin: Vector3 = Vector3.ZERO
var has_custom_pin: bool = false
var pinned_beacon: Node3D
var active_atmosphere: String = "dynamic"
var photo_camera: Camera3D = null
var photo_yaw: float = 0.0
var photo_pitch: float = 0.0
var photo_roll: float = 0.0
var photo_fov: float = 76.0
var photo_speed: float = 16.0
var photo_grid: bool = false
var photo_ui_hidden: bool = false
var previous_state_before_photo: State = State.PLAYING

func _ready() -> void:
	var arguments := OS.get_cmdline_user_args()
	automated = "--test" in arguments
	var test_directory := "res://artifacts/test-profile/" if OS.has_feature("editor") else "user://test-profile/"
	profile = ArachneProfile.new(test_directory if automated else "user://")
	profile.load_profile()
	ArachneInput.configure(profile.settings.bindings)
	_make_sky()
	city = ArachneCity.new()
	add_child(city)
	catalog.build(city)
	if automated:
		var content_errors := ArachneContentValidator.validate(city, catalog)
		if not content_errors.is_empty():
			push_error("Export content validation failed: " + str(content_errors))
			get_tree().quit(1)
			return
		print("CONTENT VALID: 6 courses, 12 missions, 60 collectibles, 6 chases")
	city.stream_around(menu_focus, [], true)
	city.update_restoration(profile.data.restored.size())
	player = SilkPlayer.new()
	player.city = city
	player.settings = profile.settings
	add_child(player)
	player.visible = false
	player.silk_event.connect(_silk_event)
	player.landed.connect(_landed)
	menu_camera = Camera3D.new()
	menu_camera.far = 1300
	menu_camera.fov = 64
	menu_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(menu_camera)
	menu_camera.make_current()
	_update_menu_camera(0)
	audio = ArachneSoundscape.new()
	add_child(audio)
	audio.apply_settings(profile.settings)
	ui = ArachneInterface.new()
	ui.profile = profile
	ui.catalog = catalog
	add_child(ui)
	ui.mode_selected.connect(begin_mode)
	ui.resume_requested.connect(resume_game)
	ui.restart_requested.connect(restart)
	ui.menu_requested.connect(return_to_menu)
	ui.settings_changed.connect(_apply_settings)
	ui.cosmetic_selected.connect(_equip)
	ui.debug_changed.connect(_debug_changed)
	ui.pin_requested.connect(set_custom_pin)
	ui.pin_cleared.connect(clear_custom_pin)
	ui.photo_mode_requested.connect(enter_photo_mode)
	profile.write_failed.connect(func(message: String): ui.toast(message))
	_apply_cosmetics()
	_apply_settings(false)
	ui.show_menu()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for argument: String in arguments:
		if argument.begins_with("--preview="):
			preview_name = argument.get_slice("=", 1)
			if preview_name == "map":
				begin_mode("freeroam", 0)
			elif preview_name == "records":
				ui.show_records()
			elif preview_name not in ["menu", "settings", "wardrobe", "activities", "results"]:
				begin_mode(preview_name, 0)
		if argument.begins_with("--smoke="):
			begin_mode(argument.get_slice("=", 1), 0)
		if automated and argument.begins_with("--ui-scale="):
			profile.settings.ui_scale = clampf(float(argument.get_slice("=", 1)), 0.8, 1.3)
			_apply_settings(false)

func _make_sky() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("182b46")
	sky_mat.sky_horizon_color = Color("b48083")
	sky_mat.ground_horizon_color = Color("b48083")
	sky_mat.ground_bottom_color = Color("263d51")
	sky_mat.sky_curve = 0.22
	sky.sky_material = sky_mat
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("7192b8")
	environment.ambient_light_energy = 0.35
	environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	environment.fog_enabled = true
	environment.fog_light_color = Color("475c74")
	environment.fog_density = 0.0013
	world.environment = environment
	add_child(world)
	world_env = world
	var sun_node := DirectionalLight3D.new()
	sun_node.rotation_degrees = Vector3(-22, -45, 0)
	sun_node.light_color = Color("ffd0a0")
	sun_node.light_energy = 0.85
	sun_node.shadow_enabled = true
	sun_node.directional_shadow_max_distance = 120
	add_child(sun_node)
	sun = sun_node

func begin_mode(kind: String, index: int) -> void:
	if state == State.LOADING:
		return
	state = State.LOADING
	player.active = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	ui.show_loading()
	selected_kind = kind
	selected_index = index
	# Let the loading screen render before building destination chunks.
	await get_tree().process_frame
	await get_tree().process_frame
	_clear_mode()
	player.config = (load("res://content/movement.tres") as MovementConfig).duplicate(true) if ResourceLoader.exists("res://content/movement.tres") else MovementConfig.new()
	player.control_multiplier = 1.0
	player.distance_airborne = 0
	var definition: Resource
	var spawn := catalog.tutorial_spawn
	match kind:
		"tutorial", "practice":
			mode = TutorialMode.new()
		"checkpoint":
			mode = CheckpointMode.new()
			definition = catalog.courses[clampi(index, 0, catalog.courses.size() - 1)]
			spawn = definition.spawn
		"missions":
			mode = DeliveryMode.new()
			definition = catalog.missions[clampi(index, 0, catalog.missions.size() - 1)]
			spawn = definition.spawn
		"freeroam":
			mode = FreeRoamMode.new()
		"chase":
			mode = ChaseMode.new()
			definition = catalog.chases[clampi(index, 0, catalog.chases.size() - 1)]
			spawn = definition.spawn
		_:
			state = State.MENU
			ui.show_menu()
			return
	city.stream_around(spawn, [], true)
	add_child(mode)
	mode.completed.connect(_mode_completed)
	mode.notice.connect(func(message: String): ui.toast(message))
	mode.sound_requested.connect(audio.play)
	mode.start({"player": player, "city": city, "profile": profile, "catalog": catalog, "definition": definition, "guided": kind != "practice"})
	if automated:
		print("MODE READY: ", kind, " | ", mode.status, " | target=", mode.target, " | player=", player.global_position)
	city.stream_around(spawn, mode.pins, true)
	# New collision bodies enter the physics space before movement is enabled.
	await get_tree().physics_frame
	await get_tree().physics_frame
	player.visible = true
	player.camera.make_current()
	player.active = true
	state = State.PLAYING
	map_open = false
	ui.show_gameplay()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_apply_cosmetics()

func _clear_mode() -> void:
	if is_instance_valid(mode):
		mode.stop()
		remove_child(mode)
		mode.queue_free()
		mode = null

func _process(delta: float) -> void:
	if state == State.MENU:
		_update_menu_camera(delta)
	if state == State.PLAYING:
		player.update_camera(delta)
		city.update_skyline(player.global_position, delta)
	elif state == State.PHOTO_MODE:
		_process_photo_mode(delta)
	if is_instance_valid(mode) and state in [State.PLAYING, State.PAUSED]:
		ui.update_hud(player, mode, city.definition.district_names[city.district_at(player.global_position)])
	var district: int = city.district_at(player.global_position) if state == State.PLAYING else 0
	var speed: float = player.velocity.length() if state == State.PLAYING else 0.0
	var height: float = player.global_position.y if state == State.PLAYING else 40.0
	var near_water: bool = state == State.PLAYING and height < 7.0 and city.is_water(player.global_position)
	audio.update_ambience(delta, speed, height, district, near_water, state == State.PLAYING)
	if is_instance_valid(world_env) and is_instance_valid(sun):
		if active_atmosphere in ATMOSPHERES:
			var preset: Dictionary = ATMOSPHERES[active_atmosphere]
			var env: Environment = world_env.environment
			var sky_mat := env.sky.sky_material as ProceduralSkyMaterial
			var blend_spd := delta * 2.5
			if sky_mat != null:
				sky_mat.sky_top_color = sky_mat.sky_top_color.lerp(preset.sky_top, blend_spd)
				sky_mat.sky_horizon_color = sky_mat.sky_horizon_color.lerp(preset.sky_horizon, blend_spd)
				sky_mat.ground_horizon_color = sky_mat.ground_horizon_color.lerp(preset.ground_horizon, blend_spd)
				sky_mat.ground_bottom_color = sky_mat.ground_bottom_color.lerp(preset.ground_bottom, blend_spd)
			env.ambient_light_color = env.ambient_light_color.lerp(preset.ambient_color, blend_spd)
			env.ambient_light_energy = lerpf(env.ambient_light_energy, preset.ambient_energy, blend_spd)
			env.fog_light_color = env.fog_light_color.lerp(preset.fog_color, blend_spd)
			env.fog_density = lerpf(env.fog_density, preset.fog_density, blend_spd)
			sun.light_color = sun.light_color.lerp(preset.sun_color, blend_spd)
			sun.light_energy = lerpf(sun.light_energy, preset.sun_energy, blend_spd)
			sun.rotation_degrees = sun.rotation_degrees.lerp(preset.sun_rotation, blend_spd)
		elif state == State.PLAYING:
			var target_fog_color := Color("475c74")
			var target_ambient_color := Color("7192b8")
			var target_sun_color := Color("ffd0a0")
			var target_sun_energy := 0.85
			match district:
				0:
					target_fog_color = Color("4e4348")
					target_ambient_color = Color("7a6d76")
					target_sun_color = Color("ffd2a8")
					target_sun_energy = 0.82
				1:
					target_fog_color = Color("38505c")
					target_ambient_color = Color("648490")
					target_sun_color = Color("fff0d8")
					target_sun_energy = 0.88
				2:
					target_fog_color = Color("405878")
					target_ambient_color = Color("7290b4")
					target_sun_color = Color("fff5e0")
					target_sun_energy = 0.95
			world_env.environment.fog_light_color = world_env.environment.fog_light_color.lerp(target_fog_color, delta * 1.5)
			world_env.environment.ambient_light_color = world_env.environment.ambient_light_color.lerp(target_ambient_color, delta * 1.5)
			sun.light_color = sun.light_color.lerp(target_sun_color, delta * 1.5)
			sun.light_energy = lerpf(sun.light_energy, target_sun_energy, delta * 1.5)
	if has_custom_pin and state == State.PLAYING:
		if player.global_position.distance_to(custom_pin) < 8.0:
			clear_custom_pin()
			audio.play("ring")
			ui.toast("Arrived at celestial waypoint.")
	if not preview_name.is_empty() and (state == State.PLAYING or state == State.MENU):
		preview_clock += delta
		if preview_clock > 1.5:
			var name_to_save := preview_name
			preview_name = ""
			_capture_preview.call_deferred(name_to_save)

func _physics_process(delta: float) -> void:
	if state != State.PLAYING or mode == null:
		return
	mode.physics_update(delta)
	if state != State.PLAYING:
		return
	stream_clock += delta
	if stream_clock >= 0.2:
		stream_clock = 0
		var pins := mode.pins.duplicate()
		if player.attached:
			pins.append(player.anchor)
		city.stream_around(player.global_position, pins)
	var at := player.global_position
	var district := city.district_at(at)
	if district not in profile.data.discovered and not mode.debug_used:
		profile.data.discovered.append(district)
		profile.save_progress()
	if absf(at.x) > 382 or absf(at.z) > 382 or at.y < -10 or city.is_water(at):
		if city.is_water(at):
			audio.play("water_splash")
		mode.recover_boundary()
	elif absf(at.x) > 365 or absf(at.z) > 365:
		ui.toast("The city's thread ends here. Turn back toward the rooftops.")

func _update_menu_camera(delta: float) -> void:
	menu_time += delta
	var offset := Vector3(95 + sin(menu_time * 0.025) * 15, 70, 140)
	menu_camera.position = menu_focus + offset
	menu_camera.look_at(menu_focus, Vector3.UP)

func _input(event: InputEvent) -> void:
	if ui != null and not ui.binding_action.is_empty():
		return
	if state == State.PHOTO_MODE:
		if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			var sens: float = float(profile.settings.get("sensitivity", 0.0024))
			photo_yaw -= event.relative.x * sens
			var invert: float = -1.0 if bool(profile.settings.get("invert_y", false)) else 1.0
			photo_pitch = clampf(photo_pitch - event.relative.y * sens * invert, -1.45, 1.45)
			get_viewport().set_input_as_handled()
			return
		if event is InputEventMouseButton and event.is_pressed():
			if event.button_index == MOUSE_BUTTON_WHEEL_UP:
				photo_fov = maxf(18.0, photo_fov - 3.0)
				get_viewport().set_input_as_handled()
				return
			elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				photo_fov = minf(110.0, photo_fov + 3.0)
				get_viewport().set_input_as_handled()
				return
			elif event.button_index == MOUSE_BUTTON_RIGHT:
				if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
					Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
				else:
					Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
				get_viewport().set_input_as_handled()
				return
		if event is InputEventKey and event.is_pressed() and not event.is_echo():
			match event.physical_keycode:
				KEY_ESCAPE, KEY_F2:
					exit_photo_mode()
					get_viewport().set_input_as_handled()
					return
				KEY_ENTER, KEY_SPACE:
					capture_photo()
					get_viewport().set_input_as_handled()
					return
				KEY_X:
					toggle_photo_grid()
					get_viewport().set_input_as_handled()
					return
				KEY_H:
					toggle_photo_ui()
					get_viewport().set_input_as_handled()
					return
				KEY_1:
					set_sky_atmosphere("dawn")
					get_viewport().set_input_as_handled()
					return
				KEY_2:
					set_sky_atmosphere("noon")
					get_viewport().set_input_as_handled()
					return
				KEY_3:
					set_sky_atmosphere("dusk")
					get_viewport().set_input_as_handled()
					return
				KEY_4:
					set_sky_atmosphere("night")
					get_viewport().set_input_as_handled()
					return
		if event is InputEventJoypadButton and event.is_pressed():
			match event.button_index:
				JOY_BUTTON_B:
					exit_photo_mode()
					get_viewport().set_input_as_handled()
					return
				JOY_BUTTON_A, JOY_BUTTON_X:
					capture_photo()
					get_viewport().set_input_as_handled()
					return
				JOY_BUTTON_Y:
					toggle_photo_ui()
					get_viewport().set_input_as_handled()
					return
		return
	if event.is_action_pressed("pause"):
		if state == State.PLAYING:
			pause_game()
		elif state == State.PAUSED:
			resume_game()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("map"):
		if state == State.PLAYING:
			pause_game(true)
		elif state == State.PAUSED and map_open:
			resume_game()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("restart") and state in [State.PLAYING, State.PAUSED, State.RESULTS]:
		restart()
	elif event.is_action_pressed("debug_panel") and state == State.PLAYING:
		mode.debug_used = true
		pause_game()
		ui.show_debug(player.config)
	elif event.is_action_pressed("toggle_telemetry") and state == State.PLAYING:
		profile.settings.telemetry_hud = not bool(profile.settings.get("telemetry_hud", false))
		profile.save_settings()
		ui.toast("Telemetry HUD " + ("ENABLED" if profile.settings.telemetry_hud else "DISABLED"))
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("photo_mode") and state in [State.PLAYING, State.PAUSED]:
		enter_photo_mode()
		get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and state == State.PLAYING and not ignore_focus_loss:
		pause_game()

func pause_game(show_atlas: bool = false) -> void:
	if state != State.PLAYING:
		return
	state = State.PAUSED
	player.active = false
	map_open = show_atlas
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if show_atlas:
		ui.show_map(city, player)
	else:
		ui.show_pause()

func resume_game() -> void:
	if state != State.PAUSED:
		return
	state = State.PLAYING
	player.active = true
	map_open = false
	ui.show_gameplay()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if not bool(profile.settings.grapple_toggle) and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not Input.is_action_pressed("grapple"):
		player.detach(false)

func restart() -> void:
	begin_mode(selected_kind, selected_index)

func return_to_menu() -> void:
	if state == State.LOADING:
		return
	if is_instance_valid(photo_camera):
		photo_camera.queue_free()
		photo_camera = null
	ui.show_photo_mode(false)
	player.active = false
	player.visible = false
	clear_custom_pin()
	_clear_mode()
	state = State.MENU
	menu_camera.make_current()
	city.stream_around(menu_focus, [], true)
	city.update_restoration(profile.data.restored.size())
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	ui.show_menu()

func _mode_completed(result: Dictionary) -> void:
	state = State.RESULTS
	player.active = false
	player.detach(false)
	player.control_multiplier = 1.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	audio.play("success" if result.success else "failure")
	city.update_restoration(profile.data.restored.size())
	ui.show_results.call_deferred(result)

func _silk_event(kind: String) -> void:
	if state != State.PLAYING:
		return
	audio.play(kind)
	player.vibrate_for_event(kind)
	if mode != null:
		mode.on_silk_event(kind)
	if kind == "blocked":
		ui.toast("The silk was blocked. Look for a clear anchor.")

func _landed(impact: float, ground: bool) -> void:
	if mode != null and state == State.PLAYING:
		player.vibrate_for_landing(impact)
		mode.on_landed(impact, ground)

func _apply_settings(persist: bool = true) -> void:
	player.settings = profile.settings
	audio.apply_settings(profile.settings)
	set_sky_atmosphere(str(profile.settings.get("sky_atmosphere", "dynamic")), true)
	root_content_scale()
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if profile.settings.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
	if persist:
		profile.save_settings()

func root_content_scale() -> void:
	# Scale the canvas by changing its logical resolution; anchors remain responsive.
	get_window().content_scale_size = Vector2i(Vector2(1440, 900) / float(profile.settings.ui_scale))

func _equip(id: String) -> void:
	if id == "default":
		profile.data.equipped = {}
		profile.save_progress()
		_apply_cosmetics()
		return
	for cosmetic: CosmeticDefinition in catalog.cosmetics:
		if cosmetic.id == id and profile.data.collected.size() >= cosmetic.threshold:
			profile.data.equipped[cosmetic.category] = id
			profile.save_progress()
			_apply_cosmetics()

func _apply_cosmetics() -> void:
	player.thread_mat.albedo_color = Color("f6d49a")
	player.thread_mat.emission = Color("f6d49a")
	player.trail_mat.albedo_color = Color("d4bb8e")
	player.trail_mat.emission = Color("d4bb8e")
	player.outfit_mat.albedo_color = Color("224b56")
	for cosmetic: CosmeticDefinition in catalog.cosmetics:
		if profile.data.equipped.get(cosmetic.category, "") != cosmetic.id:
			continue
		var mat: StandardMaterial3D = player.thread_mat if cosmetic.category == "thread" else player.trail_mat if cosmetic.category == "trail" else player.outfit_mat
		mat.albedo_color = cosmetic.tint
		if mat.emission_enabled:
			mat.emission = cosmetic.tint

func _debug_changed(key: String, value: float) -> void:
	if mode != null:
		mode.debug_used = true
		player.config.set(key, value)

func set_custom_pin(pos: Vector3) -> void:
	custom_pin = pos
	has_custom_pin = true
	_update_pinned_beacon()
	audio.play("ring")
	ui.toast("Celestial waypoint pinned in the sky.")

func clear_custom_pin() -> void:
	has_custom_pin = false
	_update_pinned_beacon()

func _update_pinned_beacon() -> void:
	if is_instance_valid(pinned_beacon):
		pinned_beacon.queue_free()
		pinned_beacon = null
	if not has_custom_pin:
		return
	pinned_beacon = Node3D.new()
	pinned_beacon.name = "PinnedBeacon"
	add_child(pinned_beacon)
	pinned_beacon.position = custom_pin
	var mat := SilkGeometry.material(Color("f1c40f"), 0.9, true)
	SilkGeometry.line(pinned_beacon, Vector3.ZERO, Vector3(0, 140, 0), 0.18, mat)
	var ring1 := SilkGeometry.ring(pinned_beacon, 2.5, mat)
	ring1.rotation_degrees.x = 90
	var ring2 := SilkGeometry.ring(pinned_beacon, 4.0, mat)
	ring2.rotation_degrees.x = 90

func set_sky_atmosphere(name: String, instant: bool = false) -> void:
	active_atmosphere = name
	if not is_instance_valid(world_env) or not is_instance_valid(sun):
		return
	if name == "dynamic":
		return
	if not ATMOSPHERES.has(name):
		return
	var preset: Dictionary = ATMOSPHERES[name]
	var env: Environment = world_env.environment
	var sky_mat := env.sky.sky_material as ProceduralSkyMaterial
	if instant:
		if sky_mat != null:
			sky_mat.sky_top_color = preset.sky_top
			sky_mat.sky_horizon_color = preset.sky_horizon
			sky_mat.ground_horizon_color = preset.ground_horizon
			sky_mat.ground_bottom_color = preset.ground_bottom
		env.ambient_light_color = preset.ambient_color
		env.ambient_light_energy = preset.ambient_energy
		env.fog_light_color = preset.fog_color
		env.fog_density = preset.fog_density
		sun.light_color = preset.sun_color
		sun.light_energy = preset.sun_energy
		sun.rotation_degrees = preset.sun_rotation
	else:
		if sky_mat != null:
			sky_mat.sky_top_color = sky_mat.sky_top_color.lerp(preset.sky_top, 0.5)
			sky_mat.sky_horizon_color = sky_mat.sky_horizon_color.lerp(preset.sky_horizon, 0.5)
			sky_mat.ground_horizon_color = sky_mat.ground_horizon_color.lerp(preset.ground_horizon, 0.5)
			sky_mat.ground_bottom_color = sky_mat.ground_bottom_color.lerp(preset.ground_bottom, 0.5)
		env.ambient_light_color = env.ambient_light_color.lerp(preset.ambient_color, 0.5)
		env.ambient_light_energy = lerpf(env.ambient_light_energy, preset.ambient_energy, 0.5)
		env.fog_light_color = env.fog_light_color.lerp(preset.fog_color, 0.5)
		env.fog_density = lerpf(env.fog_density, preset.fog_density, 0.5)
		sun.light_color = sun.light_color.lerp(preset.sun_color, 0.5)
		sun.light_energy = lerpf(sun.light_energy, preset.sun_energy, 0.5)
		sun.rotation_degrees = sun.rotation_degrees.lerp(preset.sun_rotation, 0.5)

func enter_photo_mode() -> void:
	if state not in [State.PLAYING, State.PAUSED]:
		return
	previous_state_before_photo = state
	state = State.PHOTO_MODE
	player.active = false
	photo_camera = Camera3D.new()
	photo_camera.name = "PhotoCam"
	photo_camera.global_transform = player.camera.global_transform
	photo_yaw = player.yaw
	photo_pitch = player.pitch
	photo_roll = 0.0
	photo_fov = float(profile.settings.get("fov", 76.0))
	photo_camera.fov = photo_fov
	photo_camera.far = 1200
	photo_camera.near = 0.1
	add_child(photo_camera)
	photo_camera.make_current()
	photo_grid = false
	photo_ui_hidden = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	ui.show_photo_mode(true)
	ui.update_photo_hud(photo_fov, photo_roll, active_atmosphere, photo_grid)
	audio.play("ring")
	ui.toast("Photo mode. WASD fly, Q/E vertical, Shift boost, Space/Enter snap, Esc exit.")

func exit_photo_mode() -> void:
	if state != State.PHOTO_MODE:
		return
	if is_instance_valid(photo_camera):
		photo_camera.queue_free()
		photo_camera = null
	if is_instance_valid(player) and is_instance_valid(player.camera):
		player.camera.make_current()
	ui.show_photo_mode(false)
	if previous_state_before_photo == State.PLAYING:
		state = State.PLAYING
		player.active = true
		map_open = false
		ui.show_gameplay()
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		if not bool(profile.settings.grapple_toggle) and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not Input.is_action_pressed("grapple"):
			player.detach(false)
	else:
		state = State.PAUSED
		player.active = false
		map_open = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		ui.show_pause()

func toggle_photo_grid() -> void:
	photo_grid = not photo_grid
	ui.art.photo_grid = photo_grid
	ui.art.queue_redraw()
	ui.update_photo_hud(photo_fov, photo_roll, active_atmosphere, photo_grid)

func toggle_photo_ui() -> void:
	photo_ui_hidden = not photo_ui_hidden
	ui.toggle_photo_hud_visibility()

func cycle_photo_atmosphere() -> void:
	var presets := ["dawn", "noon", "dusk", "night"]
	var idx := presets.find(active_atmosphere)
	if idx == -1:
		idx = 0
	idx = (idx + 1) % presets.size()
	set_sky_atmosphere(presets[idx])
	ui.update_photo_hud(photo_fov, photo_roll, active_atmosphere, photo_grid)

func capture_photo(test_mode: bool = false) -> void:
	audio.play("shutter")
	ui.art.photo_flash = 1.0
	ui.art.queue_redraw()
	var folder := "user://photos"
	if OS.has_feature("editor") or automated or test_mode:
		folder = "res://artifacts/photos"
	if not OS.get_environment("ARACHNE_CAPTURE_DIR").is_empty():
		folder = OS.get_environment("ARACHNE_CAPTURE_DIR")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	if DisplayServer.get_name() != "headless":
		var was_ui_visible := ui.photo_hud != null and ui.photo_hud.visible
		if was_ui_visible:
			ui.photo_hud.visible = false
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		if was_ui_visible and is_instance_valid(ui.photo_hud):
			ui.photo_hud.visible = true
		if img != null:
			var timestamp := Time.get_datetime_string_from_system().replace(":", "-")
			var filename := "arachne_photo_%s.png" % timestamp
			var path := folder.path_join(filename)
			img.save_png(path)
			ui.toast("Photo captured: " + filename)
			return
	ui.toast("Photo captured.")

func _process_photo_mode(delta: float) -> void:
	if not is_instance_valid(photo_camera):
		return
	var move_input := Vector3.ZERO
	if Input.is_action_pressed("forward"):
		move_input.z -= 1.0
	if Input.is_action_pressed("back"):
		move_input.z += 1.0
	if Input.is_action_pressed("left"):
		move_input.x -= 1.0
	if Input.is_action_pressed("right"):
		move_input.x += 1.0
	if Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_E) or Input.is_joy_button_pressed(0, JOY_BUTTON_RIGHT_SHOULDER):
		move_input.y += 1.0
	if Input.is_key_pressed(KEY_CTRL) or Input.is_key_pressed(KEY_Q) or Input.is_joy_button_pressed(0, JOY_BUTTON_LEFT_SHOULDER):
		move_input.y -= 1.0

	var speed := photo_speed
	if Input.is_key_pressed(KEY_SHIFT) or Input.is_joy_button_pressed(0, JOY_BUTTON_LEFT_STICK):
		speed *= 2.5
	elif Input.is_key_pressed(KEY_ALT):
		speed *= 0.35

	if move_input.length_squared() > 0.01:
		move_input = move_input.normalized()
		var cam_basis := photo_camera.global_transform.basis
		var forward := -cam_basis.z
		var right := cam_basis.x
		var up := Vector3.UP
		var world_move := (right * move_input.x + up * move_input.y + forward * (-move_input.z))
		photo_camera.global_position += world_move * speed * delta

	if Input.is_key_pressed(KEY_R) or Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_LEFT):
		photo_roll -= delta * 0.8
	elif Input.is_key_pressed(KEY_T) or Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_RIGHT):
		photo_roll += delta * 0.8
	elif Input.is_key_pressed(KEY_G):
		photo_roll = 0.0
	photo_roll = clampf(photo_roll, -PI * 0.45, PI * 0.45)

	if Input.is_key_pressed(KEY_Z) or Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_UP):
		photo_fov = maxf(18.0, photo_fov - delta * 24.0)
	elif Input.is_key_pressed(KEY_C) or Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_DOWN):
		photo_fov = minf(110.0, photo_fov + delta * 24.0)
	photo_camera.fov = lerpf(photo_camera.fov, photo_fov, delta * 12.0)

	var stick_x := Input.get_joy_axis(0, JOY_AXIS_RIGHT_X)
	var stick_y := Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)
	if absf(stick_x) > 0.18:
		photo_yaw -= stick_x * delta * 2.2
	if absf(stick_y) > 0.18:
		photo_pitch = clampf(photo_pitch - stick_y * delta * 2.2, -1.45, 1.45)

	photo_camera.rotation = Vector3(photo_pitch, photo_yaw, photo_roll)
	city.stream_around(photo_camera.global_position, [])
	ui.update_photo_hud(photo_fov, photo_roll, active_atmosphere, photo_grid)

func _capture_preview(name_to_save: String) -> void:
	match name_to_save:
		"map": pause_game(true)
		"settings": ui.show_settings()
		"wardrobe": ui.show_wardrobe()
		"activities": ui.show_activities("missions")
		"results": ui.show_results({"success": true, "title": "A promise delivered", "detail": "Safe arrival. Another pattern returns to the city.", "score": "GOLD", "time": 32.54})
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var folder := "res://artifacts" if OS.has_feature("editor") else "user://previews"
	if not OS.get_environment("ARACHNE_CAPTURE_DIR").is_empty():
		folder = OS.get_environment("ARACHNE_CAPTURE_DIR")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	get_viewport().get_texture().get_image().save_png(folder.path_join(name_to_save + ".png"))
	print("PREVIEW SAVED: " + name_to_save)
	get_tree().quit()
