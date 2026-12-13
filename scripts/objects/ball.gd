class_name Ball
extends RefCounted

var object_type: String = "BALL"
var id: String
var position: Vector2i
var direction: int
var active: bool = false

func _init(object_id: String, cell: Vector2i, move_direction: int) -> void:
	id = object_id
	position = cell
	direction = move_direction
