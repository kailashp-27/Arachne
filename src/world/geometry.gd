class_name SilkGeometry
extends RefCounted

static func material(tint: Color, emission: float = 0.0, unshaded: bool = false) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = tint
	result.roughness = 0.9
	if emission > 0.0:
		result.emission_enabled = true
		result.emission = tint
		result.emission_energy_multiplier = emission
	if unshaded:
		result.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return result

static func box(parent: Node3D, size: Vector3, at: Vector3, mat: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	instance.mesh = mesh
	instance.material_override = mat
	instance.position = at
	parent.add_child(instance)
	return instance

static func sphere(parent: Node3D, radius: float, at: Vector3, mat: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 12
	mesh.rings = 6
	instance.mesh = mesh
	instance.material_override = mat
	instance.position = at
	parent.add_child(instance)
	return instance

static func line(parent: Node3D, from: Vector3, to: Vector3, radius: float, mat: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = maxf(0.01, from.distance_to(to))
	mesh.radial_segments = 6
	instance.mesh = mesh
	instance.material_override = mat
	parent.add_child(instance)
	instance.position = (from + to) * 0.5
	var direction := (to - from).normalized()
	if absf(direction.dot(Vector3.UP)) < 0.999:
		instance.quaternion = Quaternion(Vector3.UP, direction)
	return instance

static func ring(parent: Node3D, radius: float, mat: Material) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius - 0.17
	mesh.outer_radius = radius + 0.17
	mesh.rings = 32
	mesh.ring_segments = 8
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = mat
	visual.rotation_degrees.x = 90.0
	root.add_child(visual)
	return root

static func batch_boxes(parent: Node3D, transforms: Array[Transform3D], mat: Material) -> void:
	if transforms.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = BoxMesh.new()
	mm.instance_count = transforms.size()
	for index in transforms.size():
		mm.set_instance_transform(index, transforms[index])
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = mm
	instance.material_override = mat
	parent.add_child(instance)

static func box_transform(size: Vector3, at: Vector3) -> Transform3D:
	return Transform3D(Basis.IDENTITY.scaled(size), at)
