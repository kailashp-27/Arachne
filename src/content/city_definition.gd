class_name CityDefinition
extends Resource

@export var seed_value: int = 73119
@export var generator_version: int = 1
@export var size: float = 768.0
@export var chunk_size: float = 128.0
@export var district_names: PackedStringArray = ["Loom Quarter", "Canal Ward", "Crown Heights"]
@export var landmark_cells: Array[Vector2i] = [Vector2i(3, 12), Vector2i(12, 12), Vector2i(20, 12)]
@export var reserved_cells: Array[Vector2i] = [Vector2i(3, 12), Vector2i(12, 12), Vector2i(20, 12)]
