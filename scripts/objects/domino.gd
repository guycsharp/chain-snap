class_name Domino
extends RefCounted

enum State {
	UPRIGHT,
	FALLEN,
}

var object_type: String = "DOMINO"
var id: String
var position: Vector2i
var facing: int
var state: int = State.UPRIGHT
var activation_pending: bool = false
var fall_pending: bool = false

func _init(object_id: String, cell: Vector2i, direction: int) -> void:
	id = object_id
	position = cell
	facing = direction
