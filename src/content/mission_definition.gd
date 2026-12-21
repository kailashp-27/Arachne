class_name MissionDefinition
extends Resource

@export var id: String = ""
@export var title: String = ""
@export var description: String = ""
@export var kind: String = "delivery"
@export var district: int = 0
@export var spawn: Vector3 = Vector3.ZERO
@export var stops: PackedVector3Array = []
@export var time_limit: float = 110.0
@export var fragile: bool = false
@export var carry_control: float = 1.0
