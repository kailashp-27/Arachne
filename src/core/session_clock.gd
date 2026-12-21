class_name SessionClock
extends RefCounted

var elapsed: float = 0.0
var running: bool = false

func tick(delta: float) -> void:
	if running:
		elapsed += delta

func reset(start_running: bool = false) -> void:
	elapsed = 0
	running = start_running
