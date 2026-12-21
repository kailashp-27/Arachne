class_name ArachneInput
extends RefCounted

const KEYS := {
	"forward": KEY_W, "back": KEY_S, "left": KEY_A, "right": KEY_D,
	"jump": KEY_SPACE, "reel_in": KEY_SHIFT, "reel_out": KEY_CTRL,
	"recover": KEY_E, "interact": KEY_F, "restart": KEY_R,
	"pause": KEY_ESCAPE, "map": KEY_TAB, "debug_panel": KEY_F3,
	"toggle_telemetry": KEY_F4, "photo_mode": KEY_F2,
}

const ARROWS := {"forward": KEY_UP, "back": KEY_DOWN, "left": KEY_LEFT, "right": KEY_RIGHT}

const JOY_BUTTONS := {
	"jump": JOY_BUTTON_A,
	"recover": JOY_BUTTON_Y,
	"interact": JOY_BUTTON_X,
	"reel_out": JOY_BUTTON_B,
	"pause": JOY_BUTTON_START,
	"map": JOY_BUTTON_BACK,
	"restart": JOY_BUTTON_RIGHT_STICK,
	"forward": JOY_BUTTON_DPAD_UP,
	"back": JOY_BUTTON_DPAD_DOWN,
	"left": JOY_BUTTON_DPAD_LEFT,
	"right": JOY_BUTTON_DPAD_RIGHT,
}

static func configure(bindings: Dictionary) -> void:
	for action: String in KEYS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		InputMap.action_erase_events(action)
		var event := InputEventKey.new()
		event.physical_keycode = int(bindings.get(action, KEYS[action])) as Key
		InputMap.action_add_event(action, event)
		if ARROWS.has(action) and event.physical_keycode != ARROWS[action]:
			var alternate := InputEventKey.new()
			alternate.physical_keycode = ARROWS[action]
			InputMap.action_add_event(action, alternate)
		if JOY_BUTTONS.has(action):
			var joy_btn := InputEventJoypadButton.new()
			joy_btn.button_index = JOY_BUTTONS[action]
			InputMap.action_add_event(action, joy_btn)

	var stick_axes := [
		["left", JOY_AXIS_LEFT_X, -1.0],
		["right", JOY_AXIS_LEFT_X, 1.0],
		["forward", JOY_AXIS_LEFT_Y, -1.0],
		["back", JOY_AXIS_LEFT_Y, 1.0],
	]
	for stick_entry in stick_axes:
		var motion := InputEventJoypadMotion.new()
		motion.axis = stick_entry[1]
		motion.axis_value = stick_entry[2]
		InputMap.action_add_event(stick_entry[0], motion)
		InputMap.action_set_deadzone(stick_entry[0], 0.18)

	if not InputMap.has_action("grapple"):
		InputMap.add_action("grapple")
	InputMap.action_erase_events("grapple")
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("grapple", mouse)
	var rt := InputEventJoypadMotion.new()
	rt.axis = JOY_AXIS_TRIGGER_RIGHT
	rt.axis_value = 1.0
	InputMap.action_add_event("grapple", rt)
	var rb := InputEventJoypadButton.new()
	rb.button_index = JOY_BUTTON_RIGHT_SHOULDER
	InputMap.action_add_event("grapple", rb)
	InputMap.action_set_deadzone("grapple", 0.25)

	var lt := InputEventJoypadMotion.new()
	lt.axis = JOY_AXIS_TRIGGER_LEFT
	lt.axis_value = 1.0
	InputMap.action_add_event("reel_in", lt)
	var lb := InputEventJoypadButton.new()
	lb.button_index = JOY_BUTTON_LEFT_SHOULDER
	InputMap.action_add_event("reel_in", lb)
	InputMap.action_set_deadzone("reel_in", 0.25)

static func key_label(action: String) -> String:
	var events := InputMap.action_get_events(action)
	if events.is_empty():
		return "—"
	for ev in events:
		if ev is InputEventKey:
			return OS.get_keycode_string((ev as InputEventKey).physical_keycode)
	return events[0].as_text()
