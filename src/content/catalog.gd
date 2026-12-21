class_name ArachneCatalog
extends RefCounted

var courses: Array[CourseDefinition] = []
var missions: Array[MissionDefinition] = []
var chases: Array[ChaseDefinition] = []
var cosmetics: Array[CosmeticDefinition] = []
var collectibles: Array[Dictionary] = []
var tutorial_spawn: Vector3
var tutorial_beacon: Vector3

func build(city: ArachneCity) -> void:
	courses.clear()
	missions.clear()
	chases.clear()
	cosmetics.clear()
	collectibles.clear()
	tutorial_spawn = city.roof(Vector2i(3, 20))
	tutorial_beacon = city.roof(Vector2i(3, 18), 4.0)
	var course_names := ["The First Thread", "Over the Awning", "Water & Silk", "The Bridgekeeper", "A Golden Ascent", "Crown of the Weaver"]
	for district in 3:
		for variant in 2:
			var course := CourseDefinition.new()
			course.id = "course_%d_%d" % [district, variant]
			course.title = course_names[district * 2 + variant]
			course.district = district
			course.description = "Link the rooftops of %s. Six gates, one unbroken thread." % city.definition.district_names[district]
			var base := district * 8
			var row := 20 if variant == 0 else 10
			var step := -2 if variant == 0 else 2
			var cols: Array[int] = [base + 2, base + 2, base + 3, base + 5, base + 5, base + 6]
			course.spawn = city.roof(Vector2i(cols[0], row))
			course.gates.append(course.spawn + Vector3(0, 1.5, step * 5))
			for gate in range(1, 6):
				course.gates.append(city.roof(Vector2i(cols[gate], row + gate * step), 5.0))
			course.medals = Vector3(34 + district * 6 + variant * 4, 53 + district * 7 + variant * 5, 85 + district * 9)
			courses.append(course)
		for variant in 2:
			for kind: String in ["delivery", "rescue"]:
				var mission := MissionDefinition.new()
				mission.id = "%s_%d_%d" % [kind, district, variant]
				mission.kind = kind
				mission.district = district
				var nouns := ["Dyer's Promise", "Canal Letters", "The Last Lantern"] if kind == "delivery" else ["Above the Workshop", "The Flood Watch", "A Shrinekeeper's Way Home"]
				mission.title = nouns[district] + (" II" if variant == 1 else "")
				mission.fragile = variant == 1
				mission.carry_control = 0.65 if kind == "rescue" else 0.9
				mission.time_limit = 120 - variant * 15 + district * 10
				mission.spawn = city.roof(Vector2i(district * 8 + 2, 19))
				mission.stops.append(city.roof(Vector2i(district * 8 + 2, 18), 1.4))
				mission.stops.append(city.roof(Vector2i(district * 8 + 5, 13), 1.4))
				if kind == "delivery" and variant == 1:
					mission.stops.append(city.roof(Vector2i(district * 8 + 6, 9), 1.4))
				mission.description = ("Bring a stranded citizen to a safe rooftop. Carrying reduces air control by 35%%. Hard ground impacts fail the rescue." if kind == "rescue" else
					"Carry the city's letters and lanterns between rooftops. Stay airborne for a style bonus.")
				if mission.fragile:
					mission.description += " Fragile load: avoid hard ground impacts."
				missions.append(mission)
		for kind: String in ["pursuit", "escape"]:
			var chase := ChaseDefinition.new()
			chase.id = "%s_%d" % [kind, district]
			chase.kind = kind
			chase.title = ("Follow the Bronze Bird" if kind == "pursuit" else "Outrun the Sentinel") + " · " + str(district + 1)
			chase.district = district
			chase.spawn = city.roof(Vector2i(district * 8 + 3, 19))
			chase.description = "Keep the sentinel visible and close to fill the lock meter." if kind == "pursuit" else "Stay ahead of the sentinel. Break contact before its capture meter fills."
			chase.speed = 13.0 + district * 3
			chase.duration = 60 + district * 10
			chase.contact_distance = 48.0 - district * 4
			chase.required_lock = 10.0 + district * 2
			# All flight points lie along open street intersections, above local roof level.
			for cell: Vector2i in [Vector2i(district * 8 + 3, 18), Vector2i(district * 8 + 3, 14),
				Vector2i(district * 8 + 5, 10), Vector2i(district * 8 + 6, 14), Vector2i(district * 8 + 5, 19)]:
				chase.route.append(city.roof(cell, 14.0) + Vector3(0, 0, 16))
			chases.append(chase)
	var cells: Array[Vector2i] = []
	for district in 3:
		for row in [3, 7, 11, 15, 19]:
			for col in [1, 2, 5, 6]:
				cells.append(Vector2i(district * 8 + col, row))
	for index in 60:
		var kind := "common" if index < 40 else ("rare" if index < 55 else "landmark")
		var at := city.roof(cells[index], 3.0 if kind == "common" else 8.0)
		if kind == "landmark":
			var landmark := city.definition.landmark_cells[index % 3]
			at = city.roof(landmark, 8.0) + Vector3((index % 2) * 9.0 - 4.5, 0, 0)
		collectibles.append({"id": "silk_%02d" % index, "kind": kind, "position": at})
	var names := ["Riverglass", "Rose of Dusk", "Moonspun", "Verdant Weaver", "Sunfire", "The Golden Loom"]
	var colors := [Color("8bdcd4"), Color("e7a6b8"), Color("c1c8ff"), Color("7eb89a"), Color("ffb06e"), Color("ffe3a4")]
	var categories := ["thread", "trail", "outfit", "thread", "trail", "outfit"]
	for index in 6:
		var cosmetic := CosmeticDefinition.new()
		cosmetic.id = "cosmetic_%d" % index
		cosmetic.title = names[index]
		cosmetic.category = categories[index]
		cosmetic.threshold = [5, 10, 20, 30, 45, 60][index]
		cosmetic.tint = colors[index]
		cosmetics.append(cosmetic)
	_load_authored_overrides()

func _load_authored_overrides() -> void:
	for index in courses.size():
		var path := "res://content/courses/" + courses[index].id + ".tres"
		if ResourceLoader.exists(path):
			courses[index] = load(path) as CourseDefinition
	for index in missions.size():
		var path := "res://content/missions/" + missions[index].id + ".tres"
		if ResourceLoader.exists(path):
			missions[index] = load(path) as MissionDefinition
	for index in chases.size():
		var path := "res://content/chases/" + chases[index].id + ".tres"
		if ResourceLoader.exists(path):
			chases[index] = load(path) as ChaseDefinition
	for index in cosmetics.size():
		var path := "res://content/cosmetics/" + cosmetics[index].id + ".tres"
		if ResourceLoader.exists(path):
			cosmetics[index] = load(path) as CosmeticDefinition
