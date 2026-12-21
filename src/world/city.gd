class_name ArachneCity
extends Node3D

var definition := CityDefinition.new()
var buildings: Dictionary = {}
var chunks: Dictionary = {}
var loaded: Dictionary = {}
var anchors: PackedVector3Array = []
var shrines: Array[Node3D] = []
var restoration_nodes: Array[Node3D] = []
var update_clock: float = 0.0
var stone: Array[StandardMaterial3D] = []
var roof_mat: StandardMaterial3D
var gold_mat: StandardMaterial3D
var leaf_mat: StandardMaterial3D
var lane_mat: StandardMaterial3D
var loom_brick_mat: StandardMaterial3D
var loom_banner_mat: StandardMaterial3D
var canal_quay_mat: StandardMaterial3D
var canal_water_mat: StandardMaterial3D
var canal_ripple_mat: StandardMaterial3D
var crown_spire_mat: StandardMaterial3D
var crown_marble_mat: StandardMaterial3D
var bird_mat: StandardMaterial3D
var active_birds: Array[Node3D] = []
var active_pennants: Array[Node3D] = []
var skyline_clock: float = 0.0

func _ready() -> void:
	if ResourceLoader.exists("res://content/city.tres"):
		definition = load("res://content/city.tres") as CityDefinition
	stone = [SilkGeometry.material(Color("ad8673")), SilkGeometry.material(Color("897e81")),
		SilkGeometry.material(Color("727c8e"))]
	roof_mat = SilkGeometry.material(Color("99775e"))
	gold_mat = SilkGeometry.material(Color("f2ce91"), 0.8, true)
	leaf_mat = SilkGeometry.material(Color("416e64"))
	lane_mat = SilkGeometry.material(Color("665d64"))
	loom_brick_mat = SilkGeometry.material(Color("8f5b49"))
	loom_banner_mat = SilkGeometry.material(Color("b35042"), 0.2)
	canal_quay_mat = SilkGeometry.material(Color("58646b"))
	canal_water_mat = SilkGeometry.material(Color("164b54"), 0.0)
	canal_water_mat.metallic = 0.25
	canal_water_mat.roughness = 0.08
	canal_ripple_mat = SilkGeometry.material(Color("3ca8a6"), 0.35, true)
	canal_ripple_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	crown_spire_mat = SilkGeometry.material(Color("f4d38c"), 0.6, true)
	crown_marble_mat = SilkGeometry.material(Color("e2dcd2"))
	bird_mat = SilkGeometry.material(Color("edece8"), 0.2, true)
	generate_layout()
	_make_ground()
	_make_shrines()

func generate_layout() -> void:
	buildings.clear()
	chunks.clear()
	anchors.clear()
	active_birds.clear()
	active_pennants.clear()
	for ix in 24:
		for iz in 24:
			var cell := Vector2i(ix, iz)
			# Canal has bridges every fourth block. Its other cells remain open water.
			if ix == 12 and iz % 4 != 0:
				continue
			var district := mini(ix / 8, 2)
			var rng := RandomNumberGenerator.new()
			rng.seed = definition.seed_value + ix * 73856093 + iz * 19349663
			var wave := (sin(float(ix) * 0.73) + cos(float(iz) * 0.55)) * 3.0
			var height := floorf((18.0 + district * 12.0 + wave + rng.randf_range(0, 9)) / 3.0) * 3.0
			if cell in definition.reserved_cells:
				height = 9.0 + district * 3.0
			elif ix == 12:
				height = 2.0
			var at := Vector3(-368 + ix * 32, height * 0.5, -368 + iz * 32)
			var width := rng.randf_range(19.0, 23.0)
			var size := Vector3(34.0 if ix == 12 and cell not in definition.reserved_cells else width, height, width)
			buildings[cell] = {"position": at, "size": size, "district": district}
			var chunk := Vector2i(ix / 4, iz / 4)
			if not chunks.has(chunk):
				chunks[chunk] = []
			chunks[chunk].append(cell)
			# Roof corner posts provide clear, readable high anchors.
			for side: float in [-1.0, 1.0]:
				anchors.append(at + Vector3(side * (size.x * 0.5 - 1.5), height * 0.5 + 5.0, 0))

func roof(cell: Vector2i, lift: float = 1.4) -> Vector3:
	if not buildings.has(cell):
		return Vector3(-368 + cell.x * 32, lift, -368 + cell.y * 32)
	var item: Dictionary = buildings[cell]
	return item.position + Vector3(0, item.size.y * 0.5 + lift, 0)

func cell_at(at: Vector3) -> Vector2i:
	return Vector2i(clampi(int(floor((at.x + 384) / 32)), 0, 23), clampi(int(floor((at.z + 384) / 32)), 0, 23))

func district_at(at: Vector3) -> int:
	return clampi(int((at.x + 384.0) / 256.0), 0, 2)

func safe_position(at: Vector3) -> Vector3:
	var cell := cell_at(at)
	if not buildings.has(cell):
		cell.x = 11
	return roof(cell)

func is_water(at: Vector3) -> bool:
	return absf(at.x - 16.0) < 13.0 and cell_at(at).y % 4 != 0 and at.y < 1.0

func chunk_at(at: Vector3) -> Vector2i:
	return Vector2i(clampi(int((at.x + 384) / 128), 0, 5), clampi(int((at.z + 384) / 128), 0, 5))

func stream_around(at: Vector3, pinned: PackedVector3Array = [], immediate: bool = false) -> void:
	var center := chunk_at(at)
	var needed: Dictionary = {}
	for x in range(maxi(0, center.x - 2), mini(6, center.x + 3)):
		for z in range(maxi(0, center.y - 2), mini(6, center.y + 3)):
			needed[Vector2i(x, z)] = true
	for point: Vector3 in pinned:
		needed[chunk_at(point)] = true
	var created := 0
	for coord: Vector2i in needed:
		if not loaded.has(coord):
			if not immediate and created >= 2:
				continue
			loaded[coord] = _build_chunk(coord)
			created += 1
	for coord: Vector2i in loaded.keys():
		if not needed.has(coord):
			var node: Node3D = loaded[coord]
			remove_child(node)
			node.queue_free()
			loaded.erase(coord)

func _build_chunk(coord: Vector2i) -> Node3D:
	var root := Node3D.new()
	root.name = "Chunk_%s_%s" % [coord.x, coord.y]
	add_child(root)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	root.add_child(body)
	var facades: Array[Transform3D] = []
	var roofs: Array[Transform3D] = []
	var trims: Array[Transform3D] = []
	var windows: Array[Transform3D] = []
	var plants: Array[Transform3D] = []
	var bands: Array[Transform3D] = []
	var awnings: Array[Transform3D] = []
	var pale_stone: Array[Transform3D] = []
	var dark_stone: Array[Transform3D] = []
	var recesses: Array[Transform3D] = []
	var frames: Array[Transform3D] = []
	var loom_stacks: Array[Transform3D] = []
	var loom_banners: Array[Transform3D] = []
	var canal_quays: Array[Transform3D] = []
	var crown_spires: Array[Transform3D] = []
	var crown_marbles: Array[Transform3D] = []
	for cell: Vector2i in chunks.get(coord, []):
		var item: Dictionary = buildings[cell]
		var at: Vector3 = item.position
		var size: Vector3 = item.size
		var variation := posmod(cell.x * 7 + cell.y * 13, 5)
		var facade := SilkGeometry.box_transform(size, at)
		if variation == 0:
			pale_stone.append(facade)
		elif variation == 1:
			dark_stone.append(facade)
		else:
			facades.append(facade)
		# Plinths and layered cornices give each block a readable base and crown.
		bands.append(SilkGeometry.box_transform(Vector3(size.x + 0.25, 1.0, size.z + 0.25), Vector3(at.x, 0.5, at.z)))
		frames.append(SilkGeometry.box_transform(Vector3(size.x + 0.4, 0.25, size.z + 0.4), Vector3(at.x, size.y - 1.0, at.z)))
		# Inlaid roof borders stay flush with the existing safe landing surface.
		for edge: float in [-1.0, 1.0]:
			frames.append(SilkGeometry.box_transform(Vector3(size.x - 1.6, 0.04, 0.22), Vector3(at.x, size.y + 0.32, at.z + edge * (size.z * 0.5 - 0.8))))
			frames.append(SilkGeometry.box_transform(Vector3(0.22, 0.04, size.z - 1.6), Vector3(at.x + edge * (size.x * 0.5 - 0.8), size.y + 0.32, at.z)))
		for level in range(1, int(size.y / 10.0)):
			bands.append(SilkGeometry.box_transform(Vector3(size.x + 0.2, 0.3, size.z + 0.2), Vector3(at.x, level * 10, at.z)))
		roofs.append(SilkGeometry.box_transform(Vector3(size.x + 0.7, 0.6, size.z + 0.7), at + Vector3(0, size.y * 0.5, 0)))
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		shape.shape = box
		shape.position = at
		body.add_child(shape)
		for side: float in [-1.0, 1.0]:
			var post := at + Vector3(side * (size.x * 0.5 - 1.5), size.y * 0.5 + 2.5, 0)
			trims.append(SilkGeometry.box_transform(Vector3(0.32, 5.0, 0.32), post))
			var post_shape := CollisionShape3D.new()
			var post_box := BoxShape3D.new()
			post_box.size = Vector3(0.7, 5.0, 0.7)
			post_shape.shape = post_box
			post_shape.position = post
			body.add_child(post_shape)
			trims.append(SilkGeometry.box_transform(Vector3(1.2, 0.4, 1.2), post + Vector3.UP * 2.5))
			if side > 0.0 and (cell.x + cell.y) % 3 == 0:
				var pennant := Node3D.new()
				pennant.name = "Pennant"
				root.add_child(pennant)
				pennant.position = post + Vector3.UP * 2.6
				var p_mat := loom_banner_mat if item.district == 0 else canal_ripple_mat if item.district == 1 else crown_spire_mat
				SilkGeometry.box(pennant, Vector3(0.04, 0.32, 1.4), Vector3(0, -0.16, 0.7), p_mat)
				active_pennants.append(pennant)
		# Four-sided window bays: dark reveals, stone lintels, and warm glass.
		for floor_index in range(1, int(size.y / 5.0)):
			for side: float in [-1.0, 1.0]:
				for bay in [-1, 0, 1]:
					var height := floor_index * 5.0
					var front := Vector3(at.x + bay * 5.0, height, at.z + side * (size.z * 0.5 + 0.08))
					var flank := Vector3(at.x + side * (size.x * 0.5 + 0.08), height, at.z + bay * 5.0)
					recesses.append(SilkGeometry.box_transform(Vector3(2.0, 2.8, 0.12), front))
					recesses.append(SilkGeometry.box_transform(Vector3(0.12, 2.8, 2.0), flank))
					frames.append(SilkGeometry.box_transform(Vector3(2.5, 0.25, 0.3), front + Vector3.UP * 1.5))
					frames.append(SilkGeometry.box_transform(Vector3(0.3, 0.25, 2.5), flank + Vector3.UP * 1.5))
					if posmod(cell.x + cell.y + floor_index + bay, 3) != 0:
						windows.append(SilkGeometry.box_transform(Vector3(1.25, 1.9, 0.14), front + Vector3(0, 0, side * 0.025)))
						windows.append(SilkGeometry.box_transform(Vector3(0.14, 1.9, 1.25), flank + Vector3(side * 0.025, 0, 0)))
		for side: float in [-1.0, 1.0]:
			var entrance := Vector3(at.x, 1.7, at.z + side * (size.z * 0.5 + 0.09))
			recesses.append(SilkGeometry.box_transform(Vector3(2.8, 3.4, 0.16), entrance))
			frames.append(SilkGeometry.box_transform(Vector3(3.4, 0.4, 0.4), entrance + Vector3.UP * 1.9))
			trims.append(SilkGeometry.box_transform(Vector3(0.08, 2.6, 0.2), entrance + Vector3(0, 0, side * 0.08)))
		if (cell.x + cell.y) % 3 == 0:
			plants.append(SilkGeometry.box_transform(Vector3(4.0, 2.2, 3.0), at + Vector3(5, size.y * 0.5 + 1.4, 5)))
			awnings.append(SilkGeometry.box_transform(Vector3(7, 0.16, 3.8), Vector3(at.x - 4, size.y - 3.5, at.z + size.z * 0.5 + 1.7)))
		if posmod(cell.x * 11 + cell.y * 7, 6) == 0:
			var bird_pos := at + Vector3(size.x * 0.42, size.y * 0.5 + 0.12, size.z * 0.42)
			var bird := _make_bird(root, bird_pos, posmod(cell.x + cell.y, 4) * PI * 0.5)
			active_birds.append(bird)
		if item.district == 0:
			# Loom Quarter: Industrial masonry chimney stacks and rooftop textile drying lines
			if (cell.x * 3 + cell.y) % 2 == 0:
				var ch_pos := at + Vector3(size.x * 0.28, size.y * 0.5 + 2.2, size.z * 0.28)
				loom_stacks.append(SilkGeometry.box_transform(Vector3(1.4, 4.4, 1.4), ch_pos))
				loom_stacks.append(SilkGeometry.box_transform(Vector3(1.7, 0.4, 1.7), ch_pos + Vector3.UP * 2.2))
			if (cell.x + cell.y * 5) % 3 == 0:
				var ban_pos := at + Vector3(0, size.y * 0.5 + 1.2, size.z * 0.5 - 1.2)
				loom_banners.append(SilkGeometry.box_transform(Vector3(size.x * 0.65, 0.9, 0.08), ban_pos))
		elif item.district == 1:
			# Canal Ward: Waterfront stone quays, mooring bollards, and bridge parapets
			if cell.x == 11 or cell.x == 13:
				var bank_dir: float = 1.0 if cell.x == 11 else -1.0
				var quay_pos := Vector3(at.x + bank_dir * (size.x * 0.5 + 2.0), 0.4, at.z)
				canal_quays.append(SilkGeometry.box_transform(Vector3(3.6, 0.8, size.z + 1.0), quay_pos))
				for z_off in [-size.z * 0.35, 0.0, size.z * 0.35]:
					canal_quays.append(SilkGeometry.box_transform(Vector3(0.5, 1.6, 0.5), quay_pos + Vector3(bank_dir * 1.5, 0.6, z_off)))
			if cell.x == 12:
				for side: float in [-1.0, 1.0]:
					canal_quays.append(SilkGeometry.box_transform(Vector3(size.x, 1.1, 0.3), at + Vector3(0, size.y * 0.5 + 0.6, side * (size.z * 0.5 - 0.4))))
		elif item.district == 2:
			# Crown Heights has limestone pilasters, soaring needle spires, and temple-like facades.
			for side: float in [-1.0, 1.0]:
				bands.append(SilkGeometry.box_transform(Vector3(0.7, size.y, 0.7), at + Vector3(side * (size.x * 0.5 - 1), 0, size.z * 0.5 + 0.2)))
			if (cell.x + cell.y) % 2 == 0:
				var spire_base := at + Vector3(0, size.y * 0.5 + 0.8, 0)
				crown_marbles.append(SilkGeometry.box_transform(Vector3(2.6, 1.6, 2.6), spire_base))
				crown_spires.append(SilkGeometry.box_transform(Vector3(0.65, 8.0, 0.65), spire_base + Vector3.UP * 4.8))
				crown_spires.append(SilkGeometry.box_transform(Vector3(1.1, 1.1, 1.1), spire_base + Vector3.UP * 9.0))
			else:
				for side: float in [-1.0, 1.0]:
					crown_marbles.append(SilkGeometry.box_transform(Vector3(size.x - 2.0, 0.9, 0.25), at + Vector3(0, size.y * 0.5 + 0.5, side * (size.z * 0.5 - 0.5))))
	SilkGeometry.batch_boxes(root, facades, stone[mini(coord.x / 2, 2)])
	SilkGeometry.batch_boxes(root, pale_stone, SilkGeometry.material(Color("c5ad8d") if coord.x < 4 else Color("bbc0bd")))
	SilkGeometry.batch_boxes(root, dark_stone, SilkGeometry.material(Color("9c7967") if coord.x < 2 else Color("748b92")))
	SilkGeometry.batch_boxes(root, recesses, SilkGeometry.material(Color("253e49")))
	SilkGeometry.batch_boxes(root, frames, SilkGeometry.material(Color("d0b995")))
	SilkGeometry.batch_boxes(root, roofs, roof_mat)
	SilkGeometry.batch_boxes(root, trims, gold_mat)
	SilkGeometry.batch_boxes(root, windows, SilkGeometry.material(Color("efb875"), 0.35, true))
	SilkGeometry.batch_boxes(root, plants, leaf_mat)
	SilkGeometry.batch_boxes(root, bands, roof_mat)
	SilkGeometry.batch_boxes(root, awnings, SilkGeometry.material(Color("577e87") if coord.x < 2 else Color("a16b75")))
	SilkGeometry.batch_boxes(root, loom_stacks, loom_brick_mat)
	SilkGeometry.batch_boxes(root, loom_banners, loom_banner_mat)
	SilkGeometry.batch_boxes(root, canal_quays, canal_quay_mat)
	SilkGeometry.batch_boxes(root, crown_marbles, crown_marble_mat)
	SilkGeometry.batch_boxes(root, crown_spires, crown_spire_mat)
	return root

func _make_ground() -> void:
	SilkGeometry.box(self, Vector3(790, 2, 790), Vector3(0, -1.5, 0), SilkGeometry.material(Color("344652")))
	var body := StaticBody3D.new()
	body.collision_layer = 2
	add_child(body)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(790, 2, 790)
	shape.shape = box
	shape.position.y = -1.5
	body.add_child(shape)
	SilkGeometry.box(self, Vector3(27, 0.15, 770), Vector3(16, -0.35, 0), canal_water_mat)
	SilkGeometry.box(self, Vector3(23, 0.02, 768), Vector3(16, -0.27, 0), canal_ripple_mat)
	SilkGeometry.box(self, Vector3(1.6, 1.8, 770), Vector3(2.5, -0.2, 0), canal_quay_mat)
	SilkGeometry.box(self, Vector3(1.6, 1.8, 770), Vector3(29.5, -0.2, 0), canal_quay_mat)
	for axis in 25:
		var coordinate := float(axis * 32 - 384)
		SilkGeometry.box(self, Vector3(1.0, 0.04, 768), Vector3(coordinate, -0.45, 0), lane_mat)
		SilkGeometry.box(self, Vector3(768, 0.04, 1.0), Vector3(0, -0.45, coordinate), lane_mat)
	for index in 28:
		var angle := float(index) * TAU / 28
		var at := Vector3(cos(angle) * 620, 25, sin(angle) * 620)
		SilkGeometry.box(self, Vector3(100, 60 + (index % 4) * 30, 100), at, SilkGeometry.material(Color("536173")))

func _make_shrines() -> void:
	for district in 3:
		var at := roof(definition.landmark_cells[district], 0.5)
		var shrine := Node3D.new()
		add_child(shrine)
		shrine.position = at
		shrines.append(shrine)
		for side: float in [-1.0, 1.0]:
			SilkGeometry.box(shrine, Vector3(1, 12, 1), Vector3(side * 7, 6, 0), roof_mat)
		SilkGeometry.box(shrine, Vector3(16, 1.0, 2), Vector3(0, 12, 0), roof_mat)
		var pattern := Node3D.new()
		shrine.add_child(pattern)
		for line_index in 7:
			var x := float(line_index - 3) * 1.7
			SilkGeometry.line(pattern, Vector3(x, 1, 0), Vector3(-x, 11, 0), 0.06, gold_mat)
			SilkGeometry.line(pattern, Vector3(-7, 2 + line_index * 1.4, 0), Vector3(7, 2 + line_index * 1.4, 0), 0.04, gold_mat)
		pattern.visible = false
		restoration_nodes.append(pattern)

func update_restoration(count: int) -> void:
	for index in restoration_nodes.size():
		var pattern := restoration_nodes[index]
		pattern.visible = count > 0
		var visible_threads := ceili(clampf(float(count) / 24.0, 0, 1) * pattern.get_child_count())
		for thread_index in pattern.get_child_count():
			(pattern.get_child(thread_index) as Node3D).visible = thread_index < visible_threads

func _make_bird(parent: Node3D, pos: Vector3, facing: float) -> Node3D:
	var bird := Node3D.new()
	bird.name = "RoostingBird"
	parent.add_child(bird)
	bird.position = pos
	bird.rotation.y = facing
	SilkGeometry.box(bird, Vector3(0.2, 0.15, 0.4), Vector3(0, 0.08, 0), bird_mat)
	SilkGeometry.box(bird, Vector3(0.12, 0.12, 0.14), Vector3(0, 0.16, -0.2), bird_mat)
	var left_wing := SilkGeometry.box(bird, Vector3(0.36, 0.02, 0.22), Vector3(-0.22, 0.1, 0), bird_mat)
	var right_wing := SilkGeometry.box(bird, Vector3(0.36, 0.02, 0.22), Vector3(0.22, 0.1, 0), bird_mat)
	bird.set_meta("flight_state", 0)
	bird.set_meta("flight_time", 0.0)
	bird.set_meta("left_wing", left_wing)
	bird.set_meta("right_wing", right_wing)
	return bird

func update_skyline(player_pos: Vector3, delta: float) -> void:
	skyline_clock += delta
	var b_idx := 0
	while b_idx < active_birds.size():
		var bird := active_birds[b_idx]
		if not is_instance_valid(bird) or not bird.is_inside_tree():
			active_birds.remove_at(b_idx)
			continue
		var state: int = bird.get_meta("flight_state", 0)
		var left_wing: Node3D = bird.get_meta("left_wing", null)
		var right_wing: Node3D = bird.get_meta("right_wing", null)
		if state == 0:
			if bird.global_position.distance_to(player_pos) < 16.0:
				bird.set_meta("flight_state", 1)
				var dir := (bird.global_position - player_pos).normalized()
				dir.y = maxf(dir.y, 0.55)
				bird.set_meta("flight_dir", dir.normalized())
				bird.set_meta("flight_time", 0.0)
		elif state == 1:
			var flight_time: float = bird.get_meta("flight_time", 0.0) + delta
			bird.set_meta("flight_time", flight_time)
			var dir: Vector3 = bird.get_meta("flight_dir", Vector3.UP)
			var spiral := Vector3(cos(flight_time * 4.5), 0.7, sin(flight_time * 4.5)) * 2.8
			var climb_vel := dir * 13.0 + spiral
			bird.global_position += climb_vel * delta
			bird.rotation.y = atan2(-climb_vel.x, -climb_vel.z)
			if is_instance_valid(left_wing) and is_instance_valid(right_wing):
				var flap := sin(flight_time * 24.0) * 0.7
				left_wing.rotation.z = flap
				right_wing.rotation.z = -flap
			if flight_time > 5.5:
				bird.set_meta("flight_state", 2)
				bird.visible = false
		b_idx += 1

	var p_idx := 0
	var wind_angle := sin(skyline_clock * 0.4) * 0.35 + 0.5
	while p_idx < active_pennants.size():
		var pennant := active_pennants[p_idx]
		if not is_instance_valid(pennant) or not pennant.is_inside_tree():
			active_pennants.remove_at(p_idx)
			continue
		var flutter := sin(skyline_clock * 4.0 + float(p_idx) * 0.7) * 0.16
		pennant.rotation.y = wind_angle + flutter
		pennant.rotation.z = sin(skyline_clock * 2.5 + float(p_idx) * 1.1) * 0.08
		p_idx += 1
