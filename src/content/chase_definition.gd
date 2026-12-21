class_name ChaseDefinition
extends Resource

@export var id: String = ""
@export var title: String = ""
@export var description: String = ""
@export var kind: String = "pursuit"
@export var district: int = 0
@export var spawn: Vector3 = Vector3.ZERO
@export var route: PackedVector3Array = []
@export var speed: float = 15.0
@export var duration: float = 65.0
@export var contact_distance: float = 40.0
@export var required_lock: float = 12.0
