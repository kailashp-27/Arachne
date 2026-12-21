class_name ArachneContentValidator
extends RefCounted

static func validate(city: ArachneCity, catalog: ArachneCatalog) -> PackedStringArray:
	var errors: PackedStringArray = []
	if city.definition.size != 768.0 or city.definition.chunk_size != 128.0:
		errors.append("This release uses a fixed 768m city and 128m chunks; resizing requires a generator update.")
	var ids := {}
	for course: CourseDefinition in catalog.courses:
		_identifier(course.id, ids, errors)
		if course.gates.size() < 2 or course.radius <= 0:
			errors.append(course.id + ": requires at least two gates and a positive radius")
		if not (0 < course.medals.x and course.medals.x < course.medals.y and course.medals.y < course.medals.z):
			errors.append(course.id + ": medal times must increase from gold to bronze")
		_rooftop(city, course.spawn, course.id + " spawn", errors)
		for gate: Vector3 in course.gates:
			_rooftop(city, gate, course.id + " gate", errors)
	for mission: MissionDefinition in catalog.missions:
		_identifier(mission.id, ids, errors)
		_rooftop(city, mission.spawn, mission.id + " spawn", errors)
		if mission.stops.size() < 2 or mission.time_limit <= 0 or mission.carry_control <= 0:
			errors.append(mission.id + ": invalid stops or carrying rules")
		for stop: Vector3 in mission.stops:
			_rooftop(city, stop, mission.id + " stop", errors)
	for chase: ChaseDefinition in catalog.chases:
		_identifier(chase.id, ids, errors)
		_rooftop(city, chase.spawn, chase.id + " spawn", errors)
		if chase.route.size() < 2 or chase.speed <= 0 or chase.duration <= 0:
			errors.append(chase.id + ": invalid flight route")
		for index in chase.route.size():
			var from := chase.route[index]
			var to := chase.route[(index + 1) % chase.route.size()]
			for cell: Vector2i in city.buildings:
				var building: Dictionary = city.buildings[cell]
				var bounds := AABB(building.position - building.size * 0.5, building.size).grow(0.8)
				if bounds.intersects_segment(from, to) != null:
					errors.append(chase.id + ": flight segment %d intersects a building" % index)
					break
	for item: Dictionary in catalog.collectibles:
		_identifier(item.id, ids, errors)
		_rooftop(city, item.position, item.id, errors)
	for cosmetic: CosmeticDefinition in catalog.cosmetics:
		_identifier(cosmetic.id, ids, errors)
		if cosmetic.threshold < 1 or cosmetic.threshold > catalog.collectibles.size():
			errors.append(cosmetic.id + ": unreachable collection threshold")
	return errors

static func _identifier(id: String, ids: Dictionary, errors: PackedStringArray) -> void:
	if id.is_empty() or ids.has(id):
		errors.append("Empty or duplicate content ID: " + id)
	ids[id] = true

static func _rooftop(city: ArachneCity, at: Vector3, label: String, errors: PackedStringArray) -> void:
	if not at.is_finite() or absf(at.x) > 380 or absf(at.z) > 380:
		errors.append(label + ": invalid or out-of-bounds position")
		return
	var cell := city.cell_at(at)
	if not city.buildings.has(cell) or at.y < city.roof(cell, 0).y + 0.5:
		errors.append(label + ": objective must sit above a valid rooftop")
