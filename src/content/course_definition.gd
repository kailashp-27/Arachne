class_name CourseDefinition
extends Resource

@export var id: String = ""
@export var title: String = ""
@export var description: String = ""
@export var district: int = 0
@export var spawn: Vector3 = Vector3.ZERO
@export var gates: PackedVector3Array = []
@export var radius: float = 8.0
@export var medals: Vector3 = Vector3(35, 55, 80)

func signature() -> String:
	return (id + str(gates) + str(medals) + str(radius)).sha256_text().left(16)
