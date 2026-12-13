class_name Wall
extends RefCounted

var object_type: String = "WALL"
var id: String
var position: Vector2i

func _init(object_id: String, cell: Vector2i) -> void:
	id = object_id
	position = cell
