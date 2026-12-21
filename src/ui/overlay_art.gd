class_name LoomOverlayArt
extends Control

var gameplay: bool = false
var available: bool = false
var emblem_only: bool = false
var phase: float = 0.0
var speed: float = 0.0
var reduced_motion: bool = false
var windline_phase: float = 0.0
var compass_hud: bool = true
var camera_yaw: float = 0.0
var player_pos: Vector3 = Vector3.ZERO
var target_pos: Vector3 = Vector3.ZERO
var has_target: bool = false
var pinned_pos: Vector3 = Vector3.ZERO
var has_pinned: bool = false
var landmarks: Array[Vector3] = []
var photo_mode: bool = false
var photo_grid: bool = false
var photo_flash: float = 0.0
var reticle_style: String = "dynamic"
var speed_lines: bool = true

func _process(delta: float) -> void:
	if photo_flash > 0.0:
		photo_flash = maxf(0.0, photo_flash - delta * 4.0)
		queue_redraw()
	if emblem_only and is_visible_in_tree():
		phase += delta * 0.15
		queue_redraw()
	elif gameplay and is_visible_in_tree():
		if speed > 22.0 and not reduced_motion and speed_lines:
			windline_phase += delta * minf(speed * 0.35, 18.0)
			queue_redraw()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	var gold := Color(0.92, 0.78, 0.56, 0.45)
	var w := size.x
	var h := size.y
	if photo_flash > 0.0:
		draw_rect(Rect2(0, 0, w, h), Color(1.0, 1.0, 1.0, clampf(photo_flash * 0.75, 0.0, 0.85)))
	if photo_mode:
		var bracket_len := 32.0
		var bracket_inset := 36.0
		var bracket_col := Color(0.93, 0.8, 0.58, 0.45)
		# Top-Left
		draw_line(Vector2(bracket_inset, bracket_inset), Vector2(bracket_inset + bracket_len, bracket_inset), bracket_col, 1.5)
		draw_line(Vector2(bracket_inset, bracket_inset), Vector2(bracket_inset, bracket_inset + bracket_len), bracket_col, 1.5)
		# Top-Right
		draw_line(Vector2(w - bracket_inset, bracket_inset), Vector2(w - bracket_inset - bracket_len, bracket_inset), bracket_col, 1.5)
		draw_line(Vector2(w - bracket_inset, bracket_inset), Vector2(w - bracket_inset, bracket_inset + bracket_len), bracket_col, 1.5)
		# Bottom-Left
		draw_line(Vector2(bracket_inset, h - bracket_inset), Vector2(bracket_inset + bracket_len, h - bracket_inset), bracket_col, 1.5)
		draw_line(Vector2(bracket_inset, h - bracket_inset), Vector2(bracket_inset, bracket_inset - bracket_len), bracket_col, 1.5)
		# Bottom-Right
		draw_line(Vector2(w - bracket_inset, h - bracket_inset), Vector2(w - bracket_inset - bracket_len, h - bracket_inset), bracket_col, 1.5)
		draw_line(Vector2(w - bracket_inset, h - bracket_inset), Vector2(w - bracket_inset, h - bracket_inset - bracket_len), bracket_col, 1.5)
		# Center viewfinder ticks
		var cx := w * 0.5
		var cy := h * 0.5
		draw_line(Vector2(cx - 8, cy), Vector2(cx - 3, cy), bracket_col, 1.0)
		draw_line(Vector2(cx + 3, cy), Vector2(cx + 8, cy), bracket_col, 1.0)
		draw_line(Vector2(cx, cy - 8), Vector2(cx, cy - 3), bracket_col, 1.0)
		draw_line(Vector2(cx, cy + 3), Vector2(cx, cy + 8), bracket_col, 1.0)
		if photo_grid:
			var grid_col := Color(0.93, 0.8, 0.58, 0.35)
			var x1 := w / 3.0
			var x2 := w * 2.0 / 3.0
			var y1 := h / 3.0
			var y2 := h * 2.0 / 3.0
			draw_line(Vector2(x1, 0), Vector2(x1, h), grid_col, 1.0)
			draw_line(Vector2(x2, 0), Vector2(x2, h), grid_col, 1.0)
			draw_line(Vector2(0, y1), Vector2(w, y1), grid_col, 1.0)
			draw_line(Vector2(0, y2), Vector2(w, y2), grid_col, 1.0)
			var cross_size := 6.0
			for ip: Vector2 in [Vector2(x1, y1), Vector2(x1, y2), Vector2(x2, y1), Vector2(x2, y2)]:
				draw_line(ip + Vector2(-cross_size, 0), ip + Vector2(cross_size, 0), Color(0.95, 0.85, 0.65, 0.5), 1.5)
				draw_line(ip + Vector2(0, -cross_size), ip + Vector2(0, cross_size), Color(0.95, 0.85, 0.65, 0.5), 1.5)
		return
	if emblem_only:
		var center := size * 0.5
		var radius := minf(w * 0.4, h * 0.43)
		for layer in 3:
			draw_arc(center, radius + layer * 8, -PI * 0.9 + phase, PI * 0.8 + phase, 100, Color(0.93, 0.79, 0.57, 0.5 - layer * 0.15), 1.2, true)
		for index in 24:
			var angle := TAU * index / 24.0
			var a := center + Vector2.from_angle(angle) * radius
			var b := center + Vector2.from_angle(angle * 3 + phase) * radius
			draw_line(a, b, Color(0.58, 0.85, 0.81, 0.2), 1, true)
		var diamond := PackedVector2Array([center + Vector2(0, -36), center + Vector2(22, 0), center + Vector2(0, 36), center + Vector2(-22, 0), center + Vector2(0, -36)])
		draw_polyline(diamond, Color("edcd9a"), 2, true)
		return
	if gameplay:
		for index in 12:
			var alpha := 0.21 * (1.0 - float(index) / 12)
			draw_rect(Rect2(0, index * 12, w, 12), Color(0.025, 0.06, 0.10, alpha))
			draw_rect(Rect2(0, h - (index + 1) * 15, w, 15), Color(0.025, 0.06, 0.10, alpha * 1.6))
		var at := size * 0.5
		if speed > 22.0 and not reduced_motion and speed_lines:
			var intensity := clampf((speed - 22.0) / 28.0, 0.0, 1.0)
			var max_radius := sqrt(w * w + h * h) * 0.5
			var min_radius := minf(w, h) * 0.26
			var streak_count := 18
			for i in streak_count:
				var angle := TAU * float(i) / float(streak_count) + sin(float(i) * 3.7) * 0.12
				var dir := Vector2.from_angle(angle)
				var cycle := fmod(float(i) * 0.23 + windline_phase * 0.65, 1.0)
				var r_start := lerpf(min_radius + 30.0, max_radius * 0.72, cycle)
				var streak_len := lerpf(35.0, 120.0, intensity) * (0.8 + 0.4 * sin(float(i) * 4.9))
				var r_end := minf(r_start + streak_len, max_radius)
				var start_pos := at + dir * r_start
				var end_pos := at + dir * r_end
				var alpha := intensity * 0.34 * sin(cycle * PI)
				var streak_color := Color(0.92, 0.96, 0.98, alpha)
				draw_line(start_pos, end_pos, streak_color, 1.2 + intensity * 0.8, true)
		# Top-Center Navigation Compass Tape
		if compass_hud:
			var tape_w := 340.0
			var tape_h := 22.0
			var tape_x := (w - tape_w) * 0.5
			var tape_y := 34.0
			var tape_rect := Rect2(tape_x, tape_y, tape_w, tape_h)
			draw_rect(tape_rect, Color(0.025, 0.06, 0.10, 0.55))
			draw_line(Vector2(tape_x, tape_y), Vector2(tape_x + tape_w, tape_y), Color(0.92, 0.78, 0.56, 0.3), 1)
			draw_line(Vector2(tape_x, tape_y + tape_h), Vector2(tape_x + tape_w, tape_y + tape_h), Color(0.92, 0.78, 0.56, 0.3), 1)

			var font := get_theme_default_font()
			var font_size := 11
			var half_tape := tape_w * 0.5
			var center_x := w * 0.5
			var px_per_rad := 260.0 / PI

			var headings: Array[Dictionary] = [
				{"angle": 0.0, "text": "N", "cardinal": true},
				{"angle": PI * 0.25, "text": "NE", "cardinal": false},
				{"angle": PI * 0.5, "text": "E", "cardinal": true},
				{"angle": PI * 0.75, "text": "SE", "cardinal": false},
				{"angle": PI, "text": "S", "cardinal": true},
				{"angle": -PI, "text": "S", "cardinal": true},
				{"angle": -PI * 0.75, "text": "SW", "cardinal": false},
				{"angle": -PI * 0.5, "text": "W", "cardinal": true},
				{"angle": -PI * 0.25, "text": "NW", "cardinal": false},
			]

			for h_entry in headings:
				var diff := wrapf(float(h_entry.angle) - camera_yaw, -PI, PI)
				var screen_offset: float = diff * px_per_rad
				if absf(screen_offset) <= half_tape - 4.0:
					var mark_x := center_x + screen_offset
					var is_card: bool = h_entry.cardinal
					var tick_color := Color("edcd9a") if is_card else Color("8fa4b0")
					var str_text: String = h_entry.text
					var str_w := font.get_string_size(str_text, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size).x
					draw_line(Vector2(mark_x, tape_y), Vector2(mark_x, tape_y + (6 if is_card else 4)), tick_color, 1)
					draw_string(font, Vector2(mark_x - str_w * 0.5, tape_y + 17), str_text, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size, tick_color)

			for deg in range(-180, 180, 15):
				if deg % 45 == 0:
					continue
				var diff_deg := wrapf(deg_to_rad(float(deg)) - camera_yaw, -PI, PI)
				var off_deg: float = diff_deg * px_per_rad
				if absf(off_deg) <= half_tape - 4.0:
					var tick_x := center_x + off_deg
					draw_line(Vector2(tick_x, tape_y), Vector2(tick_x, tape_y + 3), Color(0.55, 0.65, 0.72, 0.4), 1)

			for lm: Vector3 in landmarks:
				var lm_diff_vec := lm - player_pos
				var lm_ang := atan2(lm_diff_vec.x, -lm_diff_vec.z)
				var lm_diff := wrapf(lm_ang - camera_yaw, -PI, PI)
				var lm_off: float = lm_diff * px_per_rad
				if absf(lm_off) <= half_tape - 8.0:
					var lm_x := center_x + lm_off
					draw_arc(Vector2(lm_x, tape_y + 11), 3.0, 0, TAU, 12, Color(0.92, 0.78, 0.56, 0.7), 1.0)

			if has_pinned:
				var pin_diff_vec := pinned_pos - player_pos
				var pin_dist := pin_diff_vec.length()
				var pin_ang := atan2(pin_diff_vec.x, -pin_diff_vec.z)
				var pin_diff := wrapf(pin_ang - camera_yaw, -PI, PI)
				var pin_off: float = pin_diff * px_per_rad
				var pin_clamped_x := clampf(center_x + pin_off, tape_x + 8.0, tape_x + tape_w - 8.0)
				var pin_color := Color("f1c40f")
				draw_circle(Vector2(pin_clamped_x, tape_y + 11), 4.0, pin_color)
				if absf(pin_off) > half_tape - 8.0:
					var arrow := "»" if pin_off > 0 else "«"
					draw_string(font, Vector2(pin_clamped_x - 4, tape_y + 15), arrow, HORIZONTAL_ALIGNMENT_CENTER, -1, 10, pin_color)
				else:
					var dist_txt := "%dm" % int(pin_dist)
					var d_w := font.get_string_size(dist_txt, HORIZONTAL_ALIGNMENT_CENTER, -1, 9).x
					draw_string(font, Vector2(pin_clamped_x - d_w * 0.5, tape_y + tape_h + 11), dist_txt, HORIZONTAL_ALIGNMENT_CENTER, -1, 9, pin_color)

			if has_target:
				var target_diff_vec := target_pos - player_pos
				var target_dist := target_diff_vec.length()
				var target_ang := atan2(target_diff_vec.x, -target_diff_vec.z)
				var target_diff := wrapf(target_ang - camera_yaw, -PI, PI)
				var target_off: float = target_diff * px_per_rad
				var target_clamped_x := clampf(center_x + target_off, tape_x + 8.0, tape_x + tape_w - 8.0)
				var target_color := Color("a5edda")
				var diamond_pts := PackedVector2Array([
					Vector2(target_clamped_x, tape_y + 7),
					Vector2(target_clamped_x + 4, tape_y + 11),
					Vector2(target_clamped_x, tape_y + 15),
					Vector2(target_clamped_x - 4, tape_y + 11),
					Vector2(target_clamped_x, tape_y + 7)
				])
				draw_colored_polygon(diamond_pts, target_color)
				if absf(target_off) > half_tape - 8.0:
					var arrow := "»" if target_off > 0 else "«"
					draw_string(font, Vector2(target_clamped_x - 4, tape_y + 15), arrow, HORIZONTAL_ALIGNMENT_CENTER, -1, 10, target_color)
				else:
					var dist_txt := "%dm" % int(target_dist)
					var d_w := font.get_string_size(dist_txt, HORIZONTAL_ALIGNMENT_CENTER, -1, 9).x
					draw_string(font, Vector2(target_clamped_x - d_w * 0.5, tape_y + tape_h + 11), dist_txt, HORIZONTAL_ALIGNMENT_CENTER, -1, 9, target_color)

			var needle := PackedVector2Array([
				Vector2(center_x - 4, tape_y - 1),
				Vector2(center_x + 4, tape_y - 1),
				Vector2(center_x, tape_y + 4),
				Vector2(center_x - 4, tape_y - 1)
			])
			draw_colored_polygon(needle, Color("edcd9a"))

		var color := Color("a5edda") if available else Color(0.96, 0.9, 0.76, 0.8)
		match reticle_style:
			"dot":
				draw_circle(at, 3.5 if available else 2.5, color)
			"crosshair":
				var arm := 9.0 if available else 6.0
				var gap := 4.0
				draw_line(at + Vector2(-arm - gap, 0), at + Vector2(-gap, 0), color, 1.2)
				draw_line(at + Vector2(gap, 0), at + Vector2(arm + gap, 0), color, 1.2)
				draw_line(at + Vector2(0, -arm - gap), at + Vector2(0, -gap), color, 1.2)
				draw_line(at + Vector2(0, gap), at + Vector2(0, arm + gap), color, 1.2)
				draw_circle(at, 1.5, color)
			"diamond":
				var d_size := 8.0 if available else 5.5
				var d_pts := PackedVector2Array([
					at + Vector2(0, -d_size),
					at + Vector2(d_size, 0),
					at + Vector2(0, d_size),
					at + Vector2(-d_size, 0),
					at + Vector2(0, -d_size)
				])
				draw_polyline(d_pts, color, 1.2, true)
				draw_circle(at, 1.5, color)
			"bracket":
				var b_len := 5.0
				var b_off := 8.0 if available else 6.0
				draw_line(at + Vector2(-b_off, -b_off), at + Vector2(-b_off + b_len, -b_off), color, 1.2)
				draw_line(at + Vector2(-b_off, -b_off), at + Vector2(-b_off, -b_off + b_len), color, 1.2)
				draw_line(at + Vector2(b_off, -b_off), at + Vector2(b_off - b_len, -b_off), color, 1.2)
				draw_line(at + Vector2(b_off, -b_off), at + Vector2(b_off, -b_off + b_len), color, 1.2)
				draw_line(at + Vector2(-b_off, b_off), at + Vector2(-b_off + b_len, b_off), color, 1.2)
				draw_line(at + Vector2(-b_off, b_off), at + Vector2(-b_off, b_off - b_len), color, 1.2)
				draw_line(at + Vector2(b_off, b_off), at + Vector2(b_off - b_len, b_off), color, 1.2)
				draw_line(at + Vector2(b_off, b_off), at + Vector2(b_off, b_off - b_len), color, 1.2)
				draw_circle(at, 1.5, color)
			_:
				draw_arc(at, 8 if available else 4, 0, TAU, 24, color, 1.2)
				for side: float in [-1.0, 1.0]:
					draw_line(at + Vector2(side * 13, 0), at + Vector2(side * 19, 0), color, 1)
		return
	draw_line(Vector2(44, 31), Vector2(w - 44, 31), gold, 1)
	draw_line(Vector2(44, h - 36), Vector2(w - 44, h - 36), gold, 1)
	var center := Vector2(w * 0.79, h * 0.43)
	for index in 9:
		var x := float(index - 4) * 23
		draw_line(center + Vector2(x, -140), center + Vector2(-x, 140), Color(0.9, 0.77, 0.56, 0.12), 1)
		draw_line(center + Vector2(-92, x * 1.4), center + Vector2(92, x * 1.4), Color(0.9, 0.77, 0.56, 0.12), 1)
	draw_arc(center, 165, 0, TAU, 90, Color(0.9, 0.77, 0.56, 0.13), 1)
