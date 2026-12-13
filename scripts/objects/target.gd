class_name Target
extends RefCounted

var object_type: String = "TARGET"
var id: String
var position: Vector2i
var active: bool = false
var activation_pending: bool = false

func _init(object_id: String, cell: Vector2i) -> void:
	id = object_id
	position = cell
