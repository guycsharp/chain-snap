class_name SimulationEvent
extends RefCounted

var sequence_number: int
var step_number: int
var event_type: String
var object_id: String
var position: Vector2i
var phase: int

func _init(
	sequence: int,
	step: int,
	type: String,
	source_id: String,
	cell: Vector2i,
	event_phase: int
) -> void:
	sequence_number = sequence
	step_number = step
	event_type = type
	object_id = source_id
	position = cell
	phase = event_phase

func to_dictionary() -> Dictionary:
	return {
		"sequence_number": sequence_number,
		"step_number": step_number,
		"event_type": event_type,
		"object_id": object_id,
		"position": [position.x, position.y],
		"phase": phase,
	}
