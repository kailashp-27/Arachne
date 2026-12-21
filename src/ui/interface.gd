class_name ArachneInterface
extends CanvasLayer

signal mode_selected(kind: String, index: int)
signal resume_requested
signal restart_requested
signal menu_requested
signal settings_changed
signal cosmetic_selected(id: String)
signal debug_changed(key: String, value: float)
signal pin_requested(pos: Vector3)
signal pin_cleared()
signal photo_mode_requested()

const GOLD := Color("edcd9a")
const INK := Color("101f2d")
const PALE := Color("f4ecdb")
const MUTED := Color("9fb6ba")
var root: Control
var screen: Control
var hud: Control
var art: LoomOverlayArt
var profile: ArachneProfile
var catalog: ArachneCatalog
var game_theme: Theme
var serif: SystemFont
var sans: SystemFont
var mode_title: Label
var district_label: Label
var speed_label: Label
var time_label: Label
var status_label: Label
var objective_label: Label
var hint_label: Label
var target_label: Label
var grapple_label: Label
var progress_bar: ProgressBar
var meter_label: Label
var toast_label: Label
var toast_time: float = 0.0
var map_view: ArachneMap
var binding_action: String = ""
var binding_button: Button
var last_page: String = "menu"
var binding_buttons: Dictionary = {}
var aim_label: Label
var split_label: Label
var telemetry_label: Label
var first_page_button: Button = null
var photo_hud: Control = null
var photo_info_label: Label = null
var trick_label: Label = null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_theme()
	root = Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.theme = game_theme
	add_child(root)
	art = LoomOverlayArt.new()
	_full(art, root)
	_build_hud()
	screen = Control.new()
	_full(screen, root)
	toast_label = _label("", 19, GOLD)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	toast_label.position = Vector2(-450, -155)
	toast_label.size = Vector2(900, 40)
	root.add_child(toast_label)

func _build_theme() -> void:
	serif = SystemFont.new()
	serif.font_names = PackedStringArray(["Cambria", "Georgia", "DejaVu Serif"])
	sans = SystemFont.new()
	sans.font_names = PackedStringArray(["Bahnschrift", "Segoe UI", "DejaVu Sans"])
	game_theme = Theme.new()
	game_theme.default_font = sans
	game_theme.default_font_size = 18
	game_theme.set_color("font_color", "Label", PALE)
	game_theme.set_color("font_outline_color", "Label", Color(0.025, 0.055, 0.09, 0.7))
	game_theme.set_constant("outline_size", "Label", 0)
	game_theme.set_color("font_color", "Button", PALE)
	game_theme.set_color("font_hover_color", "Button", GOLD)
	game_theme.set_color("font_disabled_color", "Button", Color("687c86"))
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		var style := StyleBoxFlat.new()
		match state:
			"normal":
				style.bg_color = Color("142f38")
				style.border_color = Color("34565c")
				style.set_border_width_all(1)
			"hover":
				style.bg_color = Color("1e4854")
				style.border_color = GOLD
				style.set_border_width_all(1)
				style.shadow_color = Color(0.93, 0.8, 0.58, 0.15)
				style.shadow_size = 4
			"pressed":
				style.bg_color = Color("0d2128")
				style.border_color = GOLD
				style.set_border_width_all(1)
			"focus":
				style.bg_color = Color("1b434e")
				style.border_color = Color("f6d49a")
				style.set_border_width_all(1)
				style.border_width_left = 4
				style.shadow_color = Color(0.96, 0.83, 0.6, 0.22)
				style.shadow_size = 5
			"disabled":
				style.bg_color = Color("0d1e24")
				style.border_color = Color("233840")
				style.set_border_width_all(1)
		style.content_margin_left = 20
		style.content_margin_right = 20
		style.content_margin_top = 13
		style.content_margin_bottom = 13
		style.set_corner_radius_all(8)
		game_theme.set_stylebox(state, "Button", style)
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color(0.035, 0.075, 0.11, 0.95)
	panel.set_border_width_all(1)
	panel.border_color = Color("53646c")
	panel.set_content_margin_all(24)
	panel.set_corner_radius_all(12)
	game_theme.set_stylebox("panel", "PanelContainer", panel)
	var back := StyleBoxFlat.new()
	back.bg_color = Color("293e49")
	game_theme.set_stylebox("background", "ProgressBar", back)
	var fill := StyleBoxFlat.new()
	fill.bg_color = GOLD
	game_theme.set_stylebox("fill", "ProgressBar", fill)

func _full(control: Control, parent: Node) -> void:
	parent.add_child(control)
	control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _label(text: String, font_size: int = 18, color: Color = PALE, display: bool = false) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if display:
		label.add_theme_font_override("font", serif)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func _play_ui_sfx(kind: String) -> void:
	if get_parent() != null and "audio" in get_parent() and get_parent().audio != null:
		get_parent().audio.play(kind)

func _section_header(parent: Node, title: String) -> void:
	var container := VBoxContainer.new()
	container.add_theme_constant_override("separation", 5)
	parent.add_child(container)
	var spacer := Control.new()
	spacer.custom_minimum_size.y = 8
	container.add_child(spacer)
	var lbl := _label(title, 14, GOLD, true)
	container.add_child(lbl)
	var divider := ColorRect.new()
	divider.custom_minimum_size = Vector2(0, 1)
	divider.color = Color(0.93, 0.8, 0.58, 0.3)
	container.add_child(divider)

func _button(parent: Node, text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.pressed.connect(func():
		_play_ui_sfx("ui_click")
		callback.call()
	)
	button.mouse_entered.connect(func():
		if not button.disabled:
			_play_ui_sfx("ui_hover")
	)
	button.focus_entered.connect(func():
		if not button.disabled:
			_play_ui_sfx("ui_hover")
	)
	parent.add_child(button)
	if first_page_button == null:
		first_page_button = button
	return button

func _focus_first() -> void:
	if is_instance_valid(first_page_button) and first_page_button.is_inside_tree() and first_page_button.is_visible_in_tree() and not first_page_button.disabled:
		first_page_button.grab_focus()

func _menu_card(parent: Node, number: String, title: String, detail: String, callback: Callable) -> Button:
	var button := _button(parent, "", callback)
	button.custom_minimum_size = Vector2(430, 70)
	var margin := MarginContainer.new()
	_full(margin, button)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 20)
	margin.add_child(row)
	var numeral := _label(number, 25, GOLD, true)
	numeral.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(numeral)
	var copy := VBoxContainer.new()
	copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(copy)
	copy.add_child(_label(title, 19))
	copy.add_child(_label(detail, 13, MUTED))
	var arrow := _label("↗", 25, GOLD)
	arrow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(arrow)
	return button

func _clear() -> void:
	binding_action = ""
	binding_buttons.clear()
	first_page_button = null
	map_view = null
	for child: Node in screen.get_children():
		screen.remove_child(child)
		child.queue_free()
	screen.visible = true
	hud.visible = false
	art.gameplay = false
	art.queue_redraw()

func _shade(alpha: float = 0.64) -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.025, 0.055, 0.085, alpha)
	_full(shade, screen)

func _page(eyebrow: String, heading: String, subtitle: String) -> VBoxContainer:
	_clear()
	_shade()
	var margin := MarginContainer.new()
	_full(margin, screen)
	margin.add_theme_constant_override("margin_left", 62)
	margin.add_theme_constant_override("margin_right", 62)
	margin.add_theme_constant_override("margin_top", 58)
	margin.add_theme_constant_override("margin_bottom", 58)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	margin.add_child(column)
	column.add_child(_label(eyebrow, 14, GOLD))
	column.add_child(_label(heading, 48, PALE, true))
	var description := _label(subtitle, 18, MUTED)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.custom_minimum_size.y = 40
	column.add_child(description)
	return column

func show_menu() -> void:
	last_page = "menu"
	var column := _page("T H E   A R T   O F   L E T T I N G   G O", "A R A C H N E", "A forgotten city. A golden thread. A sky that belongs to you.")
	column.get_child(1).add_theme_font_size_override("font_size", 64)
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 36)
	column.add_child(row)
	var choice_scroll := ScrollContainer.new()
	choice_scroll.custom_minimum_size.x = 460
	choice_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	choice_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	row.add_child(choice_scroll)
	var choices := VBoxContainer.new()
	choices.custom_minimum_size.x = 450
	choices.add_theme_constant_override("separation", 8)
	choice_scroll.add_child(choices)
	if not profile.data.tutorial:
		_menu_card(choices, "✦", "BEGIN YOUR THREAD", "Choose guided lessons or free practice", show_practice_intro)
	else:
		_menu_card(choices, "✦", "RETURN TO THE CITY", "Your next story is above the rooftops", func(): mode_selected.emit("freeroam", 0))
	var labels := ["CHECKPOINT RUN", "DELIVERY & RESCUE", "FREE ROAM", "CHASE"]
	var details := ["Master the arc · Six skyline courses", "Carry a promise · Twelve journeys", "Follow your curiosity · Sixty lost threads", "Outwit the bronze · Six encounters"]
	var kinds := ["checkpoint", "missions", "freeroam", "chase"]
	for index in 4:
		var kind: String = kinds[index]
		var callback: Callable = func():
			if kind == "freeroam":
				mode_selected.emit(kind, 0)
			else:
				show_activities(kind)
		var button := _menu_card(choices, "%02d" % (index + 1), labels[index], details[index], callback)
		button.disabled = false
		if button.disabled:
			button.modulate.a = 0.48
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 10)
	choices.add_child(footer)
	_button(choices, "CHRONICLES & RECORDS  (HALL OF TRAVERSAL)", func(): show_records())
	_button(choices, "SWING GARDEN · PRACTICE & LESSONS", show_practice_intro)
	_button(footer, "SETTINGS", show_settings)
	_button(footer, "WARDROBE", show_wardrobe)
	_button(footer, "QUIT", func(): get_tree().quit())
	var summary := VBoxContainer.new()
	summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	summary.size_flags_vertical = Control.SIZE_SHRINK_END
	row.add_child(summary)
	var emblem := LoomOverlayArt.new()
	emblem.emblem_only = true
	emblem.custom_minimum_size = Vector2(300, 240)
	if get_viewport().get_visible_rect().size.y < 760:
		emblem.custom_minimum_size.y = 100
	summary.add_child(emblem)
	summary.add_child(_label("01 — LOOM QUARTER   /   02 — CANAL WARD", 13, GOLD))
	summary.add_child(_label("The skyline is\nyour canvas.", 36, PALE, true))
	summary.add_child(_label("03 — CROWN HEIGHTS", 13, GOLD))
	summary.add_child(_label("%02d / 60 THREADS FOUND     ·     %02d PATTERNS WOVEN" % [profile.data.collected.size(), profile.data.restored.size()], 14, MUTED))
	column.add_child(_label("WASD / ARROWS / LEFT STICK  MOVE     ·     MOUSE / RIGHT STICK  LOOK     ·     HOLD LMB / RT  SWING     ·     SPACE / A  JUMP", 13, GOLD))
	_focus_first.call_deferred()

func show_practice_intro() -> void:
	var column := _page("THE SWING GARDEN", "Find your rhythm", "Would you like a guided tutorial? Three safe terraces give you room to learn, fall, and try again.")
	_menu_card(column, "01", "GUIDE ME THROUGH EVERY STEP", "Nine hands-on lessons · Complete each action to continue", func(): mode_selected.emit("tutorial", 0))
	_menu_card(column, "02", "LET ME PRACTICE FREELY", "Same garden · No timer or required lessons · Safe resets", func(): mode_selected.emit("practice", 0))
	_menu_card(column, "03", "TAKE ME INTO THE CITY", "Skip lessons and explore · Return to practice whenever you like", func(): mode_selected.emit("freeroam", 0))
	column.add_child(_label("SPACE / A jumps. Hold LEFT MOUSE or RT to attach; release it to let go. SHIFT or LT reels in.\nWith Toggle grapple enabled, click once to attach and again to release.", 20, GOLD))
	_button(column, "← BACK", show_menu)
	_focus_first.call_deferred()

func show_activities(kind: String) -> void:
	last_page = "activities"
	var heading := "Thread the skyline" if kind == "checkpoint" else "Carry a promise" if kind == "missions" else "Beyond the bronze"
	var subtitle := "Six routes. Three medals. Your best thread, waiting as a ghost." if kind == "checkpoint" else "Land by a beacon and press F. Review your cargo's rules before departure." if kind == "missions" else "Pursuit rewards contact. Escape rewards distance. Both demand a good arc."
	var column := _page("CHOOSE YOUR PATH", heading, subtitle)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 9)
	scroll.add_child(list)
	var items: Array = catalog.courses if kind == "checkpoint" else catalog.missions if kind == "missions" else catalog.chases
	for index in items.size():
		var item: Resource = items[index]
		var text: String = item.title
		if item.id in profile.data.restored:
			text += "  ·  WOVEN"
		if kind == "checkpoint":
			var course := item as CourseDefinition
			text += "     /     %s\nGOLD %ds · SILVER %ds · BRONZE %ds" % [catalog_district(course.district), course.medals.x, course.medals.y, course.medals.z]
			if is_finite(profile.course_best(course)):
				text += "     BEST %.2fs" % profile.course_best(course)
		elif kind == "missions":
			var mission := item as MissionDefinition
			text += "     /     %s · %ds\n%s" % [mission.kind.to_upper(), mission.time_limit, mission.description]
		else:
			var challenge := item as ChaseDefinition
			text += "     /     %s\n%s" % [challenge.kind.to_upper(), challenge.description]
		var selected := index
		var button := _button(list, text, func(): mode_selected.emit(kind, selected))
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_button(column, "←  BACK TO THE LOOM", show_menu)
	_focus_first.call_deferred()

func catalog_district(index: int) -> String:
	return ["Loom Quarter", "Canal Ward", "Crown Heights"][index]

func show_loading() -> void:
	var column := _page("WEAVING YOUR PATH", "Gathering the threads…", "Preparing rooftops, anchors, and a place to begin.")
	column.add_child(_label("LOCAL WORLD  /  SEED 73119", 14, GOLD))

func _build_hud() -> void:
	hud = Control.new()
	_full(hud, root)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var top := VBoxContainer.new()
	top.position = Vector2(42, 38)
	hud.add_child(top)
	district_label = _label("LOOM QUARTER", 14, GOLD)
	top.add_child(district_label)
	mode_title = _label("The first thread", 27, PALE, true)
	top.add_child(mode_title)
	status_label = _label("", 15, MUTED)
	top.add_child(status_label)
	time_label = _label("00:00.00", 38, PALE, true)
	time_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	time_label.position = Vector2(-255, 38)
	time_label.size = Vector2(210, 55)
	time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hud.add_child(time_label)
	split_label = _label("", 20, Color(0.3, 0.95, 0.45), true)
	split_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	split_label.position = Vector2(-255, 92)
	split_label.size = Vector2(210, 32)
	split_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hud.add_child(split_label)
	var telemetry_box := VBoxContainer.new()
	telemetry_box.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	telemetry_box.position = Vector2(42, 130)
	telemetry_box.size = Vector2(380, 150)
	hud.add_child(telemetry_box)
	telemetry_label = _label("", 13, PALE)
	telemetry_label.add_theme_constant_override("line_spacing", 4)
	telemetry_box.add_child(telemetry_label)
	var bottom := VBoxContainer.new()
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	bottom.position = Vector2(42, -155)
	bottom.size = Vector2(230, 110)
	hud.add_child(bottom)
	speed_label = _label("00", 58, PALE, true)
	bottom.add_child(speed_label)
	grapple_label = _label("SILK READY", 13, GOLD)
	bottom.add_child(grapple_label)
	var objective_box := VBoxContainer.new()
	objective_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	objective_box.position = Vector2(-365, -125)
	objective_box.size = Vector2(730, 95)
	hud.add_child(objective_box)
	objective_label = _label("", 20)
	objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	objective_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	objective_box.add_child(objective_label)
	hint_label = _label("", 14, MUTED)
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	objective_box.add_child(hint_label)
	var meter_box := VBoxContainer.new()
	meter_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	meter_box.position = Vector2(-210, 42)
	meter_box.size = Vector2(420, 50)
	hud.add_child(meter_box)
	meter_label = _label("", 14, GOLD)
	meter_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	meter_box.add_child(meter_label)
	progress_bar = ProgressBar.new()
	progress_bar.custom_minimum_size = Vector2(420, 5)
	progress_bar.show_percentage = false
	meter_box.add_child(progress_bar)
	target_label = _label("", 16, GOLD)
	hud.add_child(target_label)
	aim_label = _label("", 13, GOLD)
	aim_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	aim_label.position = Vector2(-220, 32)
	aim_label.size = Vector2(440, 24)
	aim_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aim_label.add_theme_constant_override("outline_size", 4)
	hud.add_child(aim_label)
	trick_label = _label("", 21, GOLD, true)
	trick_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	trick_label.position = Vector2(-300, -75)
	trick_label.size = Vector2(600, 32)
	trick_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	trick_label.add_theme_color_override("font_color", Color("fce8b2"))
	trick_label.add_theme_constant_override("outline_size", 4)
	trick_label.visible = false
	hud.add_child(trick_label)

func show_gameplay() -> void:
	screen.visible = false
	hud.visible = true
	art.gameplay = true
	art.queue_redraw()

func update_hud(player: SilkPlayer, mode: ArachneMode, district: String) -> void:
	art.reticle_style = str(profile.settings.get("reticle_style", "dynamic"))
	art.speed_lines = bool(profile.settings.get("speed_lines", true))
	var high_contrast := bool(profile.settings.get("high_contrast_hud", false))
	var outline_size_val := 5 if high_contrast else 0
	for lbl: Label in [speed_label, time_label, objective_label, status_label, district_label]:
		if is_instance_valid(lbl):
			lbl.add_theme_constant_override("outline_size", outline_size_val)
			if high_contrast:
				lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))

	mode_title.text = mode.title
	district_label.text = district.to_upper()
	status_label.text = mode.status
	speed_label.text = "%02d  m/s" % int(player.velocity.length())
	var seconds := mode.clock.elapsed
	time_label.text = "%02d:%05.2f" % [int(seconds / 60), fmod(seconds, 60.0)]
	time_label.visible = not mode is FreeRoamMode and not mode is TutorialMode
	if mode is CheckpointMode and mode.has_split_delta:
		split_label.visible = true
		if mode.split_delta < 0:
			split_label.text = "-%05.2fs" % absf(mode.split_delta)
			split_label.add_theme_color_override("font_color", Color(0.3, 0.95, 0.45))
		else:
			split_label.text = "+%05.2fs" % mode.split_delta
			split_label.add_theme_color_override("font_color", Color(0.95, 0.45, 0.35))
	else:
		split_label.visible = false

	if player.has_method("get_telemetry"):
		var tel_info: Dictionary = player.get_telemetry()
		if is_instance_valid(trick_label):
			if float(tel_info.get("trick_timer", 0.0)) > 0.0:
				trick_label.visible = true
				trick_label.text = "✦  %s  ✦" % tel_info.get("last_trick", "")
				trick_label.modulate.a = clampf(float(tel_info.get("trick_timer", 0.0)) / 0.5, 0.0, 1.0)
			else:
				trick_label.visible = false

	if bool(profile.settings.get("telemetry_hud", false)) and player.has_method("get_telemetry"):
		telemetry_label.visible = true
		var tel: Dictionary = player.get_telemetry()
		var g_str := "%.1f G" % float(tel.g_force)
		var boost_str := "  ·  [BOOST READY]" if bool(tel.boost_ready) else ""
		var swing_str := "SWING: %.1fm / %d%%%s" % [float(tel.rope_length), int(float(tel.tension) * 100), boost_str] if bool(tel.attached) else "SWING: DETACHED"
		var style_line := ""
		if int(tel.get("style_points", 0)) > 0:
			style_line = "\nSTYLE: %d pts  ·  %d tricks (PEAK %dx)" % [int(tel.get("style_points", 0)), int(tel.get("tricks", 0)), int(tel.get("highest_combo", 1))]
		telemetry_label.text = (
			"SPD: %04.1f m/s  (H: %.1f  V: %+.1f)\n" % [float(tel.speed), float(tel.horizontal_speed), float(tel.vertical_speed)] +
			"PEAK: %04.1f m/s  ·  ALT: %.1f m\n" % [float(tel.peak_speed), float(tel.altitude)] +
			"ACCEL: %s  ·  DIST: %.0f m\n" % [g_str, float(tel.distance)] +
			"%s\n" % swing_str +
			"PARKOUR: %d vaults  ·  %d kicks%s" % [int(tel.mantles), int(tel.wall_kicks), style_line]
		)
	else:
		telemetry_label.visible = false
	objective_label.text = _bound_text(mode.objective)
	hint_label.text = _bound_text(mode.hint)
	if player.attached:
		grapple_label.text = "SILK ATTACHED  ·  %.0fm" % player.rope_length
		grapple_label.add_theme_color_override("font_color", Color("a5edda"))
	elif player.target_valid:
		grapple_label.text = "ANCHOR IN SIGHT"
		grapple_label.add_theme_color_override("font_color", GOLD)
	else:
		grapple_label.text = "LOOK FOR A GOLDEN ANCHOR"
		grapple_label.add_theme_color_override("font_color", MUTED)
	grapple_label.text += "\nRECOVERY " + ("READY" if player.recovery_ready else "RECHARGES ON LANDING")
	if player.grapple_blocked_until_release:
		aim_label.text = "THREAD BLOCKED · RELEASE AND AIM AGAIN"
	elif player.attached:
		aim_label.text = "CLICK TO RELEASE · SHIFT TO REEL" if player.settings.get("grapple_toggle", false) else "RELEASE LMB TO FLY · SHIFT TO REEL"
	elif player.target_valid:
		aim_label.text = "CLICK TO CAST SILK" if player.settings.get("grapple_toggle", false) else "HOLD LMB TO CAST SILK"
	else:
		aim_label.text = "AIM AT A WALL OR GOLD POST · WITHIN 95 m"
	meter_label.text = mode.meter_label
	progress_bar.visible = mode.meter >= 0
	progress_bar.value = mode.meter * 100
	art.speed = player.velocity.length()
	art.reduced_motion = player.settings.get("reduced_motion", false)
	art.compass_hud = bool(player.settings.get("compass_hud", true))
	art.camera_yaw = player.yaw
	art.player_pos = player.global_position
	art.target_pos = mode.target
	art.has_target = mode.has_target
	if get_parent() != null and "custom_pin" in get_parent():
		art.pinned_pos = get_parent().custom_pin
		art.has_pinned = get_parent().has_custom_pin
		if "city" in get_parent() and get_parent().city != null:
			var landmark_cells: Array[Vector2i] = get_parent().city.definition.landmark_cells
			art.landmarks = [
				get_parent().city.roof(landmark_cells[0]),
				get_parent().city.roof(landmark_cells[1]),
				get_parent().city.roof(landmark_cells[2])
			]
	art.available = player.target_valid or player.attached
	art.queue_redraw()
	target_label.visible = mode.has_target
	if mode.has_target:
		var viewport_size := root.size
		var point := player.camera.unproject_position(mode.target)
		var behind := player.camera.is_position_behind(mode.target)
		if behind:
			point = viewport_size * 0.5 - (point - viewport_size * 0.5)
		var clamped := Vector2(clampf(point.x, 80, viewport_size.x - 180), clampf(point.y, 140, viewport_size.y - 200))
		var offscreen := behind or point.distance_to(clamped) > 1
		target_label.position = clamped
		var direction := point - viewport_size * 0.5
		var arrow := "→" if direction.x > 0 else "←"
		if absf(direction.y) > absf(direction.x):
			arrow = "↓" if direction.y > 0 else "↑"
		target_label.text = ("◇  " if not offscreen else arrow + "  ") + "%dm" % int(player.global_position.distance_to(mode.target))
	if map_view != null:
		map_view.objective = mode.target
		map_view.show_objective = mode.has_target
		if get_parent() != null and "custom_pin" in get_parent():
			map_view.custom_pin = get_parent().custom_pin
			map_view.has_custom_pin = get_parent().has_custom_pin
		map_view.queue_redraw()

func _bound_text(text: String) -> String:
	return text.replace("SHIFT", ArachneInput.key_label("reel_in")).replace("SPACE", ArachneInput.key_label("jump")).replace("ESC", ArachneInput.key_label("pause")).replace("TAB", ArachneInput.key_label("map")).replace("E recovery", ArachneInput.key_label("recover") + " recovery").replace("Press E", "Press " + ArachneInput.key_label("recover")).replace("R restart", ArachneInput.key_label("restart") + " restart").replace("press F", "press " + ArachneInput.key_label("interact")).replace("F ·", ArachneInput.key_label("interact") + " ·")

func show_pause() -> void:
	last_page = "pause"
	var column := _page("A MOMENT BETWEEN THREADS", "The city can wait", "Your run is paused. Take a breath, then find the next arc.")
	_button(column, "RESUME     →", func(): resume_requested.emit())
	_button(column, "PHOTO MODE  /  FREE-CAM (F2)", func(): photo_mode_requested.emit())
	if get_parent() != null and "mode" in get_parent() and get_parent().mode is FreeRoamMode:
		var fr_mode: FreeRoamMode = get_parent().mode as FreeRoamMode
		var echo_status := "AWAKEN" if not fr_mode.phantom_enabled else "DISMISS"
		_button(column, "SILK PHANTOM ECHO (%s)" % echo_status, func():
			fr_mode.toggle_phantom()
			show_pause()
		)
	_button(column, "RESTART THIS PATH", func(): restart_requested.emit())
	_button(column, "CHRONICLES & RECORDS", func(): show_records())
	_button(column, "SETTINGS", show_settings)
	_button(column, "WARDROBE", show_wardrobe)
	_button(column, "RETURN TO MAIN MENU", func(): menu_requested.emit())
	_focus_first.call_deferred()

func show_results(result: Dictionary) -> void:
	last_page = "results"
	var column := _page("A PATTERN REMEMBERED" if result.success else "EVERY THREAD CAN BEGIN AGAIN", result.title, result.detail)
	var score_str := str(result.score)
	var badge_color := GOLD
	var medal_title := score_str
	if score_str == "GOLD":
		badge_color = Color("f6d49a")
		medal_title = "✦  GOLD MEDAL  ✦"
	elif score_str == "SILVER":
		badge_color = Color("d4e5ed")
		medal_title = "✦  SILVER MEDAL  ✦"
	elif score_str == "BRONZE":
		badge_color = Color("e09c6e")
		medal_title = "✦  BRONZE MEDAL  ✦"
	elif score_str == "COMPLETED":
		badge_color = Color("a5edda")
		medal_title = "✦  COMPLETED  ✦"
	column.add_child(_label(medal_title, 48, badge_color, true))
	if float(result.time) > 0:
		column.add_child(_label("%.2f SECONDS" % float(result.time), 22, MUTED))
	if result.has("telemetry") and result.telemetry is Dictionary:
		var tel: Dictionary = result.telemetry
		var tel_panel := PanelContainer.new()
		column.add_child(tel_panel)
		var tel_row := HBoxContainer.new()
		tel_row.add_theme_constant_override("separation", 24)
		tel_panel.add_child(tel_row)
		tel_row.add_child(_label("PEAK: %.1f m/s" % float(tel.get("peak_speed", 0.0)), 14, PALE))
		tel_row.add_child(_label("DISTANCE: %.0f m" % float(tel.get("distance", 0.0)), 14, PALE))
		tel_row.add_child(_label("VAULTS: %d" % int(tel.get("mantles", 0)), 14, PALE))
		tel_row.add_child(_label("KICKS: %d" % int(tel.get("wall_kicks", 0)), 14, PALE))
		if int(tel.get("style_points", 0)) > 0:
			tel_row.add_child(_label("STYLE: %d pts" % int(tel.get("style_points", 0)), 14, GOLD))
			tel_row.add_child(_label("TRICKS: %d" % int(tel.get("tricks", 0)), 14, GOLD))
			profile.record_style(int(tel.get("style_points", 0)), int(tel.get("tricks", 0)), int(tel.get("highest_combo", 1)))
	if result.has("splits") and result.splits is Array and result.splits.size() > 1:
		var splits_arr: Array = result.splits
		var splits_panel := PanelContainer.new()
		column.add_child(splits_panel)
		var splits_box := HBoxContainer.new()
		splits_box.add_theme_constant_override("separation", 14)
		splits_panel.add_child(splits_box)
		splits_box.add_child(_label("SPLITS:", 13, GOLD, true))
		for s_idx in mini(splits_arr.size(), 8):
			splits_box.add_child(_label("G%d: %.1fs" % [s_idx + 1, float(splits_arr[s_idx])], 13, PALE))
	if result.get("debug", false):
		column.add_child(_label("PRACTICE SESSION · Debug tuning used. Records were not saved.", 15, GOLD))
	_button(column, "WEAVE IT AGAIN     →", func(): restart_requested.emit())
	_button(column, "RETURN TO THE LOOM", func(): menu_requested.emit())
	_focus_first.call_deferred()

func show_records(active_tab: String = "courses") -> void:
	var back_page := last_page
	last_page = "records"
	var column := _page("THE WEAVER'S CHRONICLES", "Hall of Records", "Personal bests, medal tiers, and style mastery across the city.")
	
	# Tab switcher bar
	var tabs_row := HBoxContainer.new()
	tabs_row.add_theme_constant_override("separation", 12)
	column.add_child(tabs_row)
	
	var tab_names := ["courses", "missions", "chase", "mastery"]
	var tab_labels := {
		"courses": "COURSES (6)",
		"missions": "MISSIONS (12)",
		"chase": "SENTINEL CHASE (6)",
		"mastery": "STYLE & MASTERY"
	}
	for t_id: String in tab_names:
		var is_selected := t_id == active_tab
		var btn_label := ("✦ %s ✦" if is_selected else "%s") % tab_labels[t_id]
		var t_btn := _button(tabs_row, btn_label, func(): show_records(t_id))
		if is_selected:
			t_btn.modulate = Color("f6d49a")
		else:
			t_btn.modulate = Color("9fb6ba")
	
	# Content scroll area
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)

	if active_tab == "courses":
		for c_idx in catalog.courses.size():
			var course: CourseDefinition = catalog.courses[c_idx]
			var pb: float = profile.course_best(course)
			var card := PanelContainer.new()
			list.add_child(card)
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 20)
			card.add_child(row)
			
			var info := VBoxContainer.new()
			info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(info)
			info.add_child(_label("%s   ·   %s" % [course.title.to_upper(), catalog_district(course.district)], 16, PALE, true))
			info.add_child(_label("TARGETS: GOLD %.1fs · SILVER %.1fs · BRONZE %.1fs" % [course.medals.x, course.medals.y, course.medals.z], 13, MUTED))
			
			var badge_box := VBoxContainer.new()
			badge_box.custom_minimum_size.x = 180
			row.add_child(badge_box)
			if is_finite(pb):
				var medal_name := "✦ COMPLETED"
				var medal_col := Color("a5edda")
				if pb <= course.medals.x:
					medal_name = "★ GOLD MEDAL"
					medal_col = Color("f6d49a")
				elif pb <= course.medals.y:
					medal_name = "★ SILVER MEDAL"
					medal_col = Color("d4e5ed")
				elif pb <= course.medals.z:
					medal_name = "★ BRONZE MEDAL"
					medal_col = Color("e09c6e")
				badge_box.add_child(_label("PB: %.2fs" % pb, 15, PALE, true))
				badge_box.add_child(_label(medal_name, 13, medal_col, true))
			else:
				badge_box.add_child(_label("PB: UNRANKED", 15, MUTED))
				badge_box.add_child(_label("NO RECORD", 13, MUTED))
			
			var sel_idx := c_idx
			_button(row, "WEAVE COURSE  →", func(): mode_selected.emit("checkpoint", sel_idx))

	elif active_tab == "missions":
		for m_idx in catalog.missions.size():
			var mission: MissionDefinition = catalog.missions[m_idx]
			var card := PanelContainer.new()
			list.add_child(card)
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 20)
			card.add_child(row)
			
			var info := VBoxContainer.new()
			info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(info)
			info.add_child(_label("%s   ·   %s (%s)" % [mission.title.to_upper(), catalog_district(mission.district), mission.kind.to_upper()], 16, PALE, true))
			info.add_child(_label(mission.description, 13, MUTED))
			
			var status_box := VBoxContainer.new()
			status_box.custom_minimum_size.x = 160
			row.add_child(status_box)
			if mission.id in profile.data.restored:
				status_box.add_child(_label("✦ WOVEN", 15, Color("a5edda"), true))
			else:
				status_box.add_child(_label("PENDING", 15, MUTED))
			
			var sel_idx := m_idx
			_button(row, "RUN MISSION  →", func(): mode_selected.emit("missions", sel_idx))

	elif active_tab == "chase":
		for ch_idx in catalog.chases.size():
			var chase: ChaseDefinition = catalog.chases[ch_idx]
			var card := PanelContainer.new()
			list.add_child(card)
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 20)
			card.add_child(row)
			
			var info := VBoxContainer.new()
			info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(info)
			info.add_child(_label("%s   ·   %s" % [chase.title.to_upper(), catalog_district(chase.district)], 16, PALE, true))
			info.add_child(_label(chase.description, 13, MUTED))
			
			var status_box := VBoxContainer.new()
			status_box.custom_minimum_size.x = 160
			row.add_child(status_box)
			if chase.id in profile.data.restored:
				status_box.add_child(_label("✦ RESTORED", 15, Color("a5edda"), true))
			else:
				status_box.add_child(_label("PENDING", 15, MUTED))
			
			var sel_idx := ch_idx
			_button(row, "ENGAGE CHASE  →", func(): mode_selected.emit("chase", sel_idx))

	elif active_tab == "mastery":
		# 1. City Restoration Overview
		_section_header(list, "✦ CITY RESTORATION & UNLOCKS")
		var rest_panel := PanelContainer.new()
		list.add_child(rest_panel)
		var rest_box := VBoxContainer.new()
		rest_box.add_theme_constant_override("separation", 8)
		rest_panel.add_child(rest_box)
		rest_box.add_child(_label("LOST THREADS GATHERED: %02d / 60" % profile.data.collected.size(), 16, GOLD, true))
		rest_box.add_child(_label("PATTERNS & MEMORIES RESTORED: %02d / 24" % profile.data.restored.size(), 14, PALE))
		rest_box.add_child(_label("DISTRICTS DISCOVERED: %d / 3" % profile.data.discovered.size(), 14, MUTED))
		
		# 2. Aerial Acrobatics Mastery
		_section_header(list, "✦ ACROBATIC AERIAL STYLE MASTERY")
		var mastery_dict: Dictionary = profile.data.get("mastery", {}) if profile.data.get("mastery") is Dictionary else {}
		var pts: int = int(mastery_dict.get("style_points", 0))
		var trk: int = int(mastery_dict.get("tricks", 0))
		var cmb: int = int(mastery_dict.get("highest_combo", 1))
		
		var style_panel := PanelContainer.new()
		list.add_child(style_panel)
		var style_box := VBoxContainer.new()
		style_box.add_theme_constant_override("separation", 8)
		style_panel.add_child(style_box)
		style_box.add_child(_label("TOTAL STYLE POINTS BANKED: %d pts" % pts, 16, GOLD, true))
		style_box.add_child(_label("ACROBATIC TRICKS COMPLETED: %d" % trk, 14, PALE))
		style_box.add_child(_label("PEAK COMBO MULTIPLIER: %dx" % cmb, 14, PALE))
		
		# 3. Ghost Runner Pacing Settings
		_section_header(list, "✦ GHOST RUNNER PACING OPPONENT")
		var ghost_modes := ["personal_best", "gold_pace", "silver_pace", "bronze_pace", "off"]
		var ghost_labels := {
			"personal_best": "PERSONAL BEST (SILK PHANTOM)",
			"gold_pace": "GOLD MEDAL PACE GHOST",
			"silver_pace": "SILVER MEDAL PACE GHOST",
			"bronze_pace": "BRONZE MEDAL PACE GHOST",
			"off": "OFF (SOLO FLIGHT)"
		}
		var cur_ghost: String = str(profile.settings.get("ghost_mode", "personal_best"))
		var ghost_btn: Button
		ghost_btn = _button(list, "ACTIVE GHOST: " + ghost_labels.get(cur_ghost, "PERSONAL BEST"), func():
			var cur := str(profile.settings.get("ghost_mode", "personal_best"))
			var idx := ghost_modes.find(cur)
			if idx == -1:
				idx = 0
			idx = (idx + 1) % ghost_modes.size()
			profile.settings.ghost_mode = ghost_modes[idx]
			ghost_btn.text = "ACTIVE GHOST: " + ghost_labels.get(ghost_modes[idx], "PERSONAL BEST")
			settings_changed.emit())
		list.add_child(_label("Race your recorded personal best or an author-calibrated target pace runner on checkpoint courses.", 13, MUTED))

	_button(column, "← BACK", func():
		if back_page == "pause":
			show_pause()
		else:
			show_menu())
	_focus_first.call_deferred()

func show_settings() -> void:
	var back_page := last_page
	var column := _page("MAKE THE THREAD YOUR OWN", "Settings", "Input, camera, and sound. Changes are saved locally.")
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)

	# 1. DISPLAY & CELESTIAL ATMOSPHERE
	_section_header(list, "✦ DISPLAY & CELESTIAL ATMOSPHERE")
	var atmospheres := ["dynamic", "dawn", "noon", "dusk", "night"]
	var atmos_labels := {
		"dynamic": "DYNAMIC (DISTRICT MOOD & RESTORATION)",
		"dawn": "DAWN (PEACH HORIZON & LOW SUN)",
		"noon": "NOON (AZURE SKY & RADIANT SUN)",
		"dusk": "DUSK (GOLDEN HOUR & VIOLET SKY)",
		"night": "NIGHT (STARLIT INDIGO & MOONLIGHT)"
	}
	var current_atmos: String = str(profile.settings.get("sky_atmosphere", "dynamic"))
	var atmos_btn: Button
	atmos_btn = _button(list, "ATMOSPHERE: " + atmos_labels.get(current_atmos, "DYNAMIC"), func():
		var cur := str(profile.settings.get("sky_atmosphere", "dynamic"))
		var idx := atmospheres.find(cur)
		if idx == -1:
			idx = 0
		idx = (idx + 1) % atmospheres.size()
		profile.settings.sky_atmosphere = atmospheres[idx]
		atmos_btn.text = "ATMOSPHERE: " + atmos_labels.get(atmospheres[idx], "DYNAMIC")
		settings_changed.emit())
	_slider(list, "Field of view", "fov", 60, 105, 1)
	_slider(list, "Interface scale", "ui_scale", 0.8, 1.3, 0.05)
	_toggle(list, "Fullscreen", "fullscreen")
	var reticle_styles := ["dynamic", "dot", "crosshair", "diamond", "bracket"]
	var reticle_labels := {
		"dynamic": "DYNAMIC (EXPANDING ARC)",
		"dot": "DOT (MINIMAL FOCAL POINT)",
		"crosshair": "CROSSHAIR (PRECISION TICKS)",
		"diamond": "DIAMOND (WEAVER ICON)",
		"bracket": "BRACKETS (VIEWFINDER CORNERS)"
	}
	var cur_ret := str(profile.settings.get("reticle_style", "dynamic"))
	var ret_btn: Button
	ret_btn = _button(list, "RETICLE: " + reticle_labels.get(cur_ret, "DYNAMIC"), func():
		var cur := str(profile.settings.get("reticle_style", "dynamic"))
		var idx := reticle_styles.find(cur)
		if idx == -1:
			idx = 0
		idx = (idx + 1) % reticle_styles.size()
		profile.settings.reticle_style = reticle_styles[idx]
		ret_btn.text = "RETICLE: " + reticle_labels.get(reticle_styles[idx], "DYNAMIC")
		settings_changed.emit())
	_toggle(list, "High contrast HUD text outlines", "high_contrast_hud")

	# 2. CONTROLS & CAMERA DYNAMICS
	_section_header(list, "✦ CONTROLS & CAMERA DYNAMICS")
	_slider(list, "Mouse sensitivity", "sensitivity", 0.0005, 0.008, 0.0001)
	_slider(list, "Controller sensitivity", "controller_sensitivity", 0.5, 6.0, 0.1)
	_toggle(list, "Invert vertical look", "invert_y")
	_toggle(list, "Toggle grapple instead of hold", "grapple_toggle")
	_toggle(list, "Controller vibration", "gamepad_vibration")
	_toggle(list, "Reduced camera motion", "reduced_motion")
	_toggle(list, "Camera banking", "camera_bank")
	_toggle(list, "Landing impact camera dip", "landing_camera_dip")
	_toggle(list, "Dynamic FOV pulse on speed", "dynamic_fov")
	_toggle(list, "High-speed wind lines", "speed_lines")

	# 3. NAVIGATION & HUD TELEMETRY
	_section_header(list, "✦ NAVIGATION & HUD TELEMETRY")
	_toggle(list, "Navigation compass tape", "compass_hud")
	_toggle(list, "Telemetry HUD (F4)", "telemetry_hud")

	# 4. GHOST RUNNER & PACING
	_section_header(list, "✦ GHOST RUNNER & PACING")
	var ghost_modes := ["personal_best", "gold_pace", "silver_pace", "bronze_pace", "off"]
	var ghost_labels := {
		"personal_best": "PERSONAL BEST (SILK PHANTOM)",
		"gold_pace": "GOLD MEDAL PACE GHOST",
		"silver_pace": "SILVER MEDAL PACE GHOST",
		"bronze_pace": "BRONZE MEDAL PACE GHOST",
		"off": "OFF (SOLO FLIGHT)"
	}
	var cur_ghost: String = str(profile.settings.get("ghost_mode", "personal_best"))
	var ghost_btn: Button
	ghost_btn = _button(list, "GHOST RUNNER: " + ghost_labels.get(cur_ghost, "PERSONAL BEST"), func():
		var cur := str(profile.settings.get("ghost_mode", "personal_best"))
		var idx := ghost_modes.find(cur)
		if idx == -1:
			idx = 0
		idx = (idx + 1) % ghost_modes.size()
		profile.settings.ghost_mode = ghost_modes[idx]
		ghost_btn.text = "GHOST RUNNER: " + ghost_labels.get(ghost_modes[idx], "PERSONAL BEST")
		settings_changed.emit())

	# 5. AUDIO SOUNDSCAPE
	_section_header(list, "✦ AUDIO SOUNDSCAPE")
	_slider(list, "Master volume", "master_volume", 0, 1, 0.05)
	_slider(list, "Effects & wind", "sfx_volume", 0, 1, 0.05)
	_slider(list, "Music stems", "music_volume", 0, 1, 0.05)

	# 6. GAMEPAD CONTROLLER GUIDE
	_section_header(list, "✦ GAMEPAD CONTROLS GUIDE")
	var pad_panel := PanelContainer.new()
	list.add_child(pad_panel)
	var pad_label := _label("Left Stick: Move · Right Stick: Look · RT / RB: Cast Silk\nLT / LB: Reel in · B: Reel out · A: Jump / Mantle / Kick · Y: Recovery\nX: Cargo · Start: Pause · Back: Atlas · R3: Quick Restart", 14, PALE)
	pad_label.add_theme_constant_override("line_spacing", 4)
	pad_panel.add_child(pad_label)

	# 7. KEYBOARD BINDINGS
	_section_header(list, "✦ KEYBOARD ACTION BINDINGS")
	list.add_child(_label("Click any action binding to reassign. Press Escape to cancel.", 14, MUTED))
	for action: String in ArachneInput.KEYS:
		if action == "pause" or action == "debug_panel":
			continue
		var button := _button(list, action.replace("_", " ").to_upper() + "   /   " + ArachneInput.key_label(action), func(): pass)
		binding_buttons[action] = button
		button.pressed.connect(func():
			binding_action = action
			binding_button = button
			button.text = "PRESS A KEY…")
	_button(list, "RESTORE DEFAULT KEYS", func():
		profile.settings.bindings = {}
		ArachneInput.configure({})
		settings_changed.emit()
		show_settings())
	_button(column, "←  BACK", func():
		if back_page == "pause":
			show_pause()
		else:
			show_menu())
	_focus_first.call_deferred()

func _toggle(parent: Node, text: String, key: String) -> CheckButton:
	var toggle := CheckButton.new()
	toggle.text = text
	toggle.button_pressed = bool(profile.settings[key])
	toggle.toggled.connect(func(value: bool):
		_play_ui_sfx("ui_click")
		profile.settings[key] = value
		settings_changed.emit())
	parent.add_child(toggle)
	return toggle

func _slider(parent: Node, text: String, key: String, minimum: float, maximum: float, step: float) -> void:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var label := _label(text, 17, MUTED)
	label.custom_minimum_size.x = 260
	row.add_child(label)
	var slider := HSlider.new()
	slider.min_value = minimum
	slider.max_value = maximum
	slider.step = step
	slider.value = float(profile.settings[key])
	slider.custom_minimum_size.x = 320
	row.add_child(slider)
	var value_label := _label("%.3f" % slider.value, 16, GOLD)
	row.add_child(value_label)
	slider.value_changed.connect(func(value: float):
		profile.settings[key] = value
		value_label.text = "%.3f" % value
		settings_changed.emit())

func show_wardrobe() -> void:
	var back_page := last_page
	var column := _page("COLORS OF A REMEMBERED CITY", "The weaver's wardrobe", "%d / 60 threads found. Appearance changes; your abilities remain yours." % profile.data.collected.size())
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 9)
	scroll.add_child(list)
	for cosmetic: CosmeticDefinition in catalog.cosmetics:
		var unlocked: bool = profile.data.collected.size() >= cosmetic.threshold
		var equipped: bool = profile.data.equipped.get(cosmetic.category, "") == cosmetic.id
		var button := _button(list, cosmetic.title + "  /  " + cosmetic.category.to_upper() + ("  ·  EQUIPPED" if equipped else "  ·  EQUIP" if unlocked else "  ·  FIND %d THREADS" % cosmetic.threshold), func():
			cosmetic_selected.emit(cosmetic.id)
			show_wardrobe())
		button.disabled = not unlocked
		button.add_theme_color_override("font_color", cosmetic.tint)
	_button(list, "RESTORE ORIGINAL COLORS", func():
		cosmetic_selected.emit("default")
		show_wardrobe())
	_button(column, "←  BACK", func():
		if back_page == "pause":
			show_pause()
		else:
			show_menu())
	_focus_first.call_deferred()

func show_photo_mode(active: bool) -> void:
	if active:
		_clear()
		hud.visible = false
		art.gameplay = false
		art.photo_mode = true
		art.queue_redraw()

		photo_hud = Control.new()
		photo_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_full(photo_hud, screen)

		var top_panel := PanelContainer.new()
		top_panel.position = Vector2(42, 32)
		top_panel.custom_minimum_size = Vector2(640, 44)
		photo_hud.add_child(top_panel)
		var top_row := HBoxContainer.new()
		top_row.add_theme_constant_override("separation", 18)
		top_panel.add_child(top_row)
		top_row.add_child(_label("PHOTO MODE", 16, GOLD, true))
		photo_info_label = _label("FOV: 76°  ·  ROLL: 0.0°  ·  ATMOSPHERE: DYNAMIC", 13, PALE)
		top_row.add_child(photo_info_label)

		var bot_panel := PanelContainer.new()
		bot_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		bot_panel.offset_left = 42
		bot_panel.offset_right = -42
		bot_panel.offset_bottom = -32
		bot_panel.offset_top = -86
		photo_hud.add_child(bot_panel)
		var bot_row := HBoxContainer.new()
		bot_row.add_theme_constant_override("separation", 12)
		bot_panel.add_child(bot_row)

		_button(bot_row, "✦ SNAP (ENTER)", func():
			if get_parent() != null and get_parent().has_method("capture_photo"):
				get_parent().capture_photo()
		)
		_button(bot_row, "ATMOSPHERE (1-4)", func():
			if get_parent() != null and get_parent().has_method("cycle_photo_atmosphere"):
				get_parent().cycle_photo_atmosphere()
		)
		_button(bot_row, "GRID (X)", func():
			if get_parent() != null and get_parent().has_method("toggle_photo_grid"):
				get_parent().toggle_photo_grid()
		)
		_button(bot_row, "HIDE UI (H)", func():
			if get_parent() != null and get_parent().has_method("toggle_photo_ui"):
				get_parent().toggle_photo_ui()
		)
		_button(bot_row, "EXIT (ESC / F2)", func():
			if get_parent() != null and get_parent().has_method("exit_photo_mode"):
				get_parent().exit_photo_mode()
		)
		_focus_first.call_deferred()
	else:
		art.photo_mode = false
		art.photo_grid = false
		art.queue_redraw()
		if photo_hud != null and is_instance_valid(photo_hud):
			photo_hud.queue_free()
			photo_hud = null
		photo_info_label = null

func update_photo_hud(fov: float, roll: float, atmosphere: String, grid: bool) -> void:
	if photo_info_label != null and is_instance_valid(photo_info_label):
		var focal_mm := int(round(18.0 / maxf(0.01, tan(deg_to_rad(fov) * 0.5))))
		var roll_deg := rad_to_deg(roll)
		var roll_str := "0.0° [LEVEL]" if absf(roll_deg) < 0.2 else "%+.1f° [TILT]" % roll_deg
		photo_info_label.text = "LENS: %dmm (%.0f°)   ·   ROLL: %s   ·   ATMOSPHERE: %s   ·   GRID: %s" % [
			focal_mm, fov, roll_str, atmosphere.to_upper(), "ON" if grid else "OFF"
		]

func toggle_photo_hud_visibility() -> void:
	if photo_hud != null and is_instance_valid(photo_hud):
		photo_hud.visible = not photo_hud.visible

func show_map(city: ArachneCity, player: SilkPlayer) -> void:
	var column := _page("THE CITY'S WOVEN ATLAS", "Three districts, one thread", "LMB/A · Set Waypoint    /    RMB/B · Clear Waypoint    /    F · Toggle Filter    /    TAB/ESC · return")
	map_view = ArachneMap.new()
	map_view.city = city
	map_view.player = player
	map_view.profile = profile
	map_view.catalog = catalog
	if get_parent() != null and "custom_pin" in get_parent():
		map_view.custom_pin = get_parent().custom_pin
		map_view.has_custom_pin = get_parent().has_custom_pin
	map_view.pin_selected.connect(func(pos: Vector3): pin_requested.emit(pos))
	map_view.pin_cleared.connect(func(): pin_cleared.emit())
	map_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(map_view)
	_button(column, "RETURN TO THE SKY     →", func(): resume_requested.emit())
	_focus_first.call_deferred()

func show_debug(config: MovementConfig) -> void:
	var column := _page("PRACTICE ONLY · RECORDS DISABLED", "The tuning loom", "Changes apply to this session. Restart restores the standard movement rules.")
	var fields := {"gravity": Vector2(10, 60), "max_rope_length": Vector2(25, 130), "reel_speed": Vector2(5, 45), "air_control": Vector2(3, 35), "drag": Vector2(0, 0.5), "release_boost": Vector2(0, 10), "camera_smoothing": Vector2(2, 25), "aim_cone_degrees": Vector2(0, 25)}
	for key: String in fields:
		var row := HBoxContainer.new()
		column.add_child(row)
		var label := _label(key.replace("_", " "), 17, MUTED)
		label.custom_minimum_size.x = 260
		row.add_child(label)
		var slider := HSlider.new()
		slider.min_value = fields[key].x
		slider.max_value = fields[key].y
		slider.step = 0.01
		slider.value = float(config.get(key))
		slider.custom_minimum_size.x = 360
		row.add_child(slider)
		slider.value_changed.connect(func(value: float): debug_changed.emit(key, value))
	_button(column, "RETURN TO PRACTICE     →", func(): resume_requested.emit())
	_focus_first.call_deferred()

func toast(message: String) -> void:
	toast_label.text = message
	toast_time = 4.0

func _process(delta: float) -> void:
	toast_time = maxf(0, toast_time - delta)
	toast_label.visible = toast_time > 0

func _input(event: InputEvent) -> void:
	if binding_action.is_empty() or not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode != KEY_ESCAPE:
		for direction: String in ArachneInput.ARROWS:
			if event.physical_keycode == ArachneInput.ARROWS[direction] and binding_action != direction:
				toast("Arrow keys are reserved for movement. Choose another key.")
				get_viewport().set_input_as_handled()
				return
		# Swap duplicate assignments so every action keeps a unique binding.
		var previous: int = ArachneInput.KEYS[binding_action]
		previous = int(profile.settings.bindings.get(binding_action, previous))
		for other: String in ArachneInput.KEYS:
			if other != binding_action and int(profile.settings.bindings.get(other, ArachneInput.KEYS[other])) == event.physical_keycode:
				if other in ["pause", "debug_panel"]:
					toast("That key is reserved. Choose another key.")
					get_viewport().set_input_as_handled()
					return
				profile.settings.bindings[other] = previous
		profile.settings.bindings[binding_action] = event.physical_keycode
		ArachneInput.configure(profile.settings.bindings)
		settings_changed.emit()
	for action: String in binding_buttons:
		(binding_buttons[action] as Button).text = action.replace("_", " ").to_upper() + "   /   " + ArachneInput.key_label(action)
	binding_action = ""
	get_viewport().set_input_as_handled()
