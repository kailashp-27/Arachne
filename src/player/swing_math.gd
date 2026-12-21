class_name SwingMath
extends RefCounted

static func remove_outward_velocity(velocity: Vector3, offset: Vector3) -> Vector3:
	if offset.length_squared() < 0.000001:
		return velocity
	var radial := offset.normalized()
	return velocity - radial * maxf(0.0, velocity.dot(radial))

static func segment_hits_sphere(from: Vector3, to: Vector3, center: Vector3, radius: float) -> bool:
	var segment := to - from
	var length_sq := segment.length_squared()
	var fraction := 0.0 if length_sq < 0.000001 else clampf((center - from).dot(segment) / length_sq, 0.0, 1.0)
	return (from + segment * fraction).distance_squared_to(center) <= radius * radius

static func gate_crossed(from: Vector3, to: Vector3, center: Vector3, normal: Vector3, radius: float) -> bool:
	var before := (from - center).dot(normal)
	var after := (to - center).dot(normal)
	if before > 0.0 or after < 0.0 or absf(after - before) < 0.000001:
		return false
	var hit := from.lerp(to, -before / (after - before))
	return hit.distance_squared_to(center) <= radius * radius

static func medal(time: float, thresholds: Vector3) -> String:
	if time <= thresholds.x:
		return "GOLD"
	if time <= thresholds.y:
		return "SILVER"
	if time <= thresholds.z:
		return "BRONZE"
	return "FINISHED"
