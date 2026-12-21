class_name ArachneMap
extends Control

signal pin_selected(pos: Vector3)
signal pin_cleared()

var city: ArachneCity
var profile: ArachneProfile
var catalog: ArachneCatalog
var player: SilkPlayer
var objective: Vector3 = Vector3.ZERO
var show_objective: bool = false
var custom_pin: Vector3 = Vector3.ZERO
var has_custom_pin: bool = false
var cursor_pos: Vector2 = Vector2.ZERO
var has_cursor: bool = false
var filter_mode: int = 0 # 0: ALL, 1: LOST SILK, 2: SHRINES
var pulse_clock: float = 0.0

func _ready() -> void:
	custom_minimum_size = Vector2(520, 320)
	mouse_filter = Control.MOUSE_FILTER_STOP

func _process(delta: float) -> void:
	pulse_clock += delta
	if is_visible_in_tree():
		queue_redraw()

func project(at: Vector3) -> Vector2:
	var side := minf(size.x - 48, size.y - 70)
	return Vector2((size.x - side) * 0.5, (size.y - 28 - side) * 0.5 + 24) + Vector2((at.x + 384) / 768, (at.z + 384) / 768) * side

func unproject(pos: Vector2) -> Vector3:
	var edge := minf(size.x - 48, size.y - 70)
	var origin := Vector2((size.x - edge) * 0.5, (size.y - 28 - edge) * 0.5 + 24)
	var rel := (pos - origin) / maxf(1.0, edge)
	var wx := clampf(rel.x * 768.0 - 384.0, -384.0, 384.0)
	var wz := clampf(rel.y * 768.0 - 384.0, -384.0, 384.0)
	var wy := 20.0
	if city != null:
		var safe := city.safe_position(Vector3(wx, 20.0, wz))
		wy = safe.y
	return Vector3(wx, wy, wz)

func cycle_filter() -> void:
	filter_mode = (filter_mode + 1) % 3
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		cursor_pos = event.position
		has_cursor = true
		queue_redraw()
	elif event is InputEventMouseButton and event.pressed:
		cursor_pos = event.position
		var edge := minf(size.x - 48, size.y - 70)
		var origin := Vector2((size.x - edge) * 0.5, (size.y - 28 - edge) * 0.5 + 24)
		var map_rect := Rect2(origin, Vector2.ONE * edge)
		if map_rect.has_point(cursor_pos):
			if event.button_index == MOUSE_BUTTON_LEFT:
				custom_pin = unproject(cursor_pos)
				has_custom_pin = true
				pin_selected.emit(custom_pin)
				queue_redraw()
			elif event.button_index == MOUSE_BUTTON_RIGHT:
				has_custom_pin = false
				pin_cleared.emit()
				queue_redraw()
			elif event.button_index == MOUSE_BUTTON_MIDDLE:
				cycle_filter()
	elif event.is_action_pressed("interact"):
		cycle_filter()

func _draw() -> void:
	if city == null:
		return
	var edge := minf(size.x - 48, size.y - 70)
	var origin := Vector2((size.x - edge) * 0.5, (size.y - 28 - edge) * 0.5 + 24)
	draw_rect(Rect2(origin, Vector2.ONE * edge), Color("162a37"))
	var font := get_theme_default_font()

	# District titles at the top
	for district in 3:
		var name_text: String = city.definition.district_names[district] if district in profile.data.discovered else "UNEXPLORED"
		var width := font.get_string_size(name_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		draw_string(font, origin + Vector2(edge * (float(district) + 0.5) / 3.0 - width * 0.5, -8), name_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("d9c49f"))

	# Grid lines
	for index in range(0, 25):
		var coordinate := edge * float(index) / 24
		draw_line(origin + Vector2(coordinate, 0), origin + Vector2(coordinate, edge), Color("203746"), 1)
		draw_line(origin + Vector2(0, coordinate), origin + Vector2(edge, coordinate), Color("203746"), 1)

	# Central canal waterway
	draw_line(project(Vector3(16, 0, -384)), project(Vector3(16, 0, 384)), Color("418b92"), 11)

	# Buildings
	for cell: Vector2i in city.buildings:
		var at := city.roof(cell)
		var scale_factor := edge / 768.0
		var color := Color("637171") if city.district_at(at) in profile.data.discovered else Color("344955")
		draw_rect(Rect2(project(at) - Vector2.ONE * 9 * scale_factor, Vector2.ONE * 18 * scale_factor), color)

	# Collectibles (Filtered)
	if filter_mode != 2:
		for item: Dictionary in catalog.collectibles:
			if item.id not in profile.data.collected:
				var col_color := Color("d8bc83") if item.kind == "common" else Color("9cd8d1") if item.kind == "rare" else Color("e0b4ef")
				var pt := project(item.position)
				draw_circle(pt, 2.5, col_color)
				if filter_mode == 1:
					draw_arc(pt, 4.5 + sin(pulse_clock * 3.0 + item.position.x) * 1.5, 0, TAU, 10, Color(col_color.r, col_color.g, col_color.b, 0.4), 1.0)

	# Landmark Shrines
	for index in 3:
		var at := project(city.roof(city.definition.landmark_cells[index]))
		draw_arc(at, 9, 0, TAU, 24, Color("ebc895"), 2)
		if filter_mode == 2:
			draw_arc(at, 14.0 + sin(pulse_clock * 4.0) * 3.0, 0, TAU, 24, Color(0.92, 0.78, 0.56, 0.5), 1.5)

	# Active Mode Objective
	if show_objective:
		var point := project(objective)
		draw_arc(point, 12, 0, TAU, 24, Color("f1d39a"), 2)
		draw_line(project(player.global_position), point, Color(0.9, 0.8, 0.6, 0.4), 1)

	# Custom Pinned Waypoint
	if has_custom_pin:
		var pin_pt := project(custom_pin)
		var pin_wave := 6.0 + sin(pulse_clock * 5.0) * 2.5
		draw_arc(pin_pt, pin_wave, 0, TAU, 20, Color("f1c40f"), 1.8)
		draw_circle(pin_pt, 4.0, Color("f39c12"))
		draw_line(project(player.global_position), pin_pt, Color(0.95, 0.77, 0.2, 0.45), 1.2)
		var pin_lbl := "⚑ WAYPOINT (%dm)" % int(player.global_position.distance_to(custom_pin))
		draw_string(font, pin_pt + Vector2(9, 4), pin_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("f1c40f"))

	# Player marker
	var marker := project(player.global_position)
	draw_circle(marker, 5, Color("adf3df"))
	var direction := Vector2(-sin(player.yaw), -cos(player.yaw))
	draw_line(marker, marker + direction * 17, Color("adf3df"), 2)

	# Interactive Reticle & Tooltip
	var map_rect := Rect2(origin, Vector2.ONE * edge)
	if has_cursor and map_rect.has_point(cursor_pos):
		# Crosshair lines
		draw_line(Vector2(origin.x, cursor_pos.y), Vector2(origin.x + edge, cursor_pos.y), Color(0.93, 0.79, 0.57, 0.25), 1)
		draw_line(Vector2(cursor_pos.x, origin.y), Vector2(cursor_pos.x, origin.y + edge), Color(0.93, 0.79, 0.57, 0.25), 1)
		draw_arc(cursor_pos, 5, 0, TAU, 12, Color("edcd9a"), 1.2)

		var world_pt := unproject(cursor_pos)
		var dist_idx := city.district_at(world_pt)
		var d_name: String = city.definition.district_names[dist_idx]
		var info_text := "%s  ·  (%.0f, %.0f)  ·  ALT %.0fm" % [d_name, world_pt.x, world_pt.z, world_pt.y]

		# Check if hovering near a landmark shrine
		for l_idx in 3:
			var s_roof := city.roof(city.definition.landmark_cells[l_idx])
			if world_pt.distance_to(s_roof) < 32.0:
				info_text += "  ·  SHRINE [%s]" % city.definition.district_names[l_idx]
				break

		draw_string(font, origin + Vector2(10, edge - 10), info_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("edcd9a"))

	# Bottom Legend & Filter Bar
	var filter_names := ["ALL", "LOST SILK", "SHRINES ONLY"]
	var legend := "LMB: Set Pin    RMB: Clear Pin    F / MMB: Filter [%s]" % filter_names[filter_mode]
	draw_string(font, Vector2(origin.x, origin.y + edge + 18), legend, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("8fa4b0"))
