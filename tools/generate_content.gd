extends SceneTree

func _initialize() -> void:
	var city := ArachneCity.new()
	city.generate_layout()
	var catalog := ArachneCatalog.new()
	catalog.build(city)
	_write("res://content/movement.tres", MovementConfig.new())
	_write("res://content/city.tres", city.definition)
	for item: CourseDefinition in catalog.courses:
		_write("res://content/courses/" + item.id + ".tres", item)
	for item: MissionDefinition in catalog.missions:
		_write("res://content/missions/" + item.id + ".tres", item)
	for item: ChaseDefinition in catalog.chases:
		_write("res://content/chases/" + item.id + ".tres", item)
	for item: CosmeticDefinition in catalog.cosmetics:
		_write("res://content/cosmetics/" + item.id + ".tres", item)
	city.free()
	print("Authored Resources saved. Edit them in Godot's Inspector; runtime honors overrides.")
	quit()

func _write(path: String, resource: Resource) -> void:
	if ResourceLoader.exists(path):
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var error := ResourceSaver.save(resource, path)
	if error != OK:
		push_error("Could not save " + path)
