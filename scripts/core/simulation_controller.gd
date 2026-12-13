class_name SimulationController
extends RefCounted

const Direction = preload("res://scripts/core/direction.gd")
const GridSystem = preload("res://scripts/core/grid_system.gd")
const DominoScript = preload("res://scripts/objects/domino.gd")
const ModelScript = preload("res://scripts/core/simulation_model.gd")
const EventScript = preload("res://scripts/core/simulation_event.gd")

enum State {
	READY,
	RUNNING,
	SUCCESS,
	FAILURE,
}

enum Phase {
	DOMINO_ACTIVATION,
	DOMINO_FALL,
	BALL_MOVEMENT,
	TARGET_ACTIVATION,
}

var model: Variant
var state: int = State.READY
var step_number: int = 0
var max_steps: int
var max_events: int
var failure_reason: String = ""
var event_queue: Array = []
var event_log: Array = []
var _next_sequence_number: int = 1

func _init(board: Dictionary, step_limit: int = 200, event_limit: int = 500) -> void:
	model = ModelScript.new(board)
	max_steps = step_limit
	max_events = event_limit

func start() -> bool:
	if state != State.READY:
		return false

	state = State.RUNNING
	for ball in model.balls:
		ball.active = true
		if not _record_event("BALL_ACTIVATED", ball.id, ball.position, 0, 0):
			return false
	return state == State.RUNNING

func advance_step() -> bool:
	if state != State.RUNNING:
		return false
	if step_number >= max_steps:
		_fail("Maximum logical step limit (%d) exceeded." % max_steps)
		return false

	step_number += 1

	# Keep this order aligned with the rules: activations, falls, balls, targets, checks.
	_process_event_phase(Phase.DOMINO_ACTIVATION)
	if state != State.RUNNING:
		return true
	_process_event_phase(Phase.DOMINO_FALL)
	if state != State.RUNNING:
		return true
	_process_ball_movements()
	if state != State.RUNNING:
		return true
	_process_event_phase(Phase.TARGET_ACTIVATION)
	if state == State.RUNNING:
		_check_end_conditions()
	return true

func run_to_completion() -> int:
	if state == State.READY:
		start()
	while state == State.RUNNING:
		advance_step()
	return state

func _process_event_phase(phase: int) -> void:
	var due_events: Array = []
	var remaining_events: Array = []
	for event in event_queue:
		if event.step_number == step_number and event.phase == phase:
			due_events.append(event)
		else:
			remaining_events.append(event)
	event_queue = remaining_events

	for event in due_events:
		if state != State.RUNNING:
			return
		_process_event(event)

func _process_event(event: Variant) -> void:
	match event.event_type:
		"DOMINO_ACTIVATED":
			var domino: Variant = model.dominoes_by_id.get(event.object_id)
			if domino == null:
				_fail("Activation event references missing domino %s." % event.object_id)
				return
			domino.activation_pending = false
			if domino.state != DominoScript.State.UPRIGHT:
				return
			domino.fall_pending = true
			_schedule_event(
				"DOMINO_FELL",
				domino.id,
				domino.position,
				step_number,
				Phase.DOMINO_FALL
			)
		"DOMINO_FELL":
			var falling_domino: Variant = model.dominoes_by_id.get(event.object_id)
			if falling_domino == null:
				_fail("Fall event references missing domino %s." % event.object_id)
				return
			falling_domino.fall_pending = false
			if falling_domino.state == DominoScript.State.FALLEN:
				return
			falling_domino.state = DominoScript.State.FALLEN
			_propagate_domino(falling_domino)
			var target: Variant = model.target_at(falling_domino.position)
			if target != null:
				_schedule_target_activation(target, step_number)
		"TARGET_ACTIVATED":
			var target: Variant = model.targets_by_id.get(event.object_id)
			if target == null:
				_fail("Target event references missing target %s." % event.object_id)
				return
			target.activation_pending = false
			target.active = true
		_:
			_fail("Unsupported queued event type '%s'." % event.event_type)

func _propagate_domino(domino: Variant) -> void:
	var destination := Direction.next_cell(domino.position, domino.facing)
	if not GridSystem.in_bounds(destination, model.width, model.height):
		_record_event(
			"DOMINO_PROPAGATION_STOPPED_BY_EDGE",
			domino.id,
			destination,
			step_number,
			Phase.DOMINO_FALL
		)
		return

	var solid: Variant = model.solid_at(destination)
	if solid == null:
		_record_event(
			"DOMINO_PROPAGATION_STOPPED_BY_EMPTY_CELL",
			domino.id,
			destination,
			step_number,
			Phase.DOMINO_FALL
		)
		return
	if solid.object_type == "WALL":
		_record_event(
			"DOMINO_BLOCKED_BY_WALL",
			domino.id,
			destination,
			step_number,
			Phase.DOMINO_FALL
		)
		return
	if solid.object_type == "BALL":
		_record_event(
			"DOMINO_BLOCKED_BY_BALL",
			domino.id,
			destination,
			step_number,
			Phase.DOMINO_FALL
		)
		return
	if solid.object_type != "DOMINO":
		return
	if solid.state == DominoScript.State.UPRIGHT:
		_schedule_domino_activation(solid, step_number + 1)
	else:
		_record_event(
			"DOMINO_BLOCKED_BY_FALLEN_DOMINO",
			domino.id,
			destination,
			step_number,
			Phase.DOMINO_FALL
		)

func _process_ball_movements() -> void:
	for ball in model.balls:
		if state != State.RUNNING:
			return
		if not ball.active:
			continue

		var destination := Direction.next_cell(ball.position, ball.direction)
		if not GridSystem.in_bounds(destination, model.width, model.height):
			_record_event("BALL_BLOCKED_BY_EDGE", ball.id, destination, step_number, Phase.BALL_MOVEMENT)
			continue

		var solid: Variant = model.solid_at(destination)
		if solid != null:
			if solid.object_type == "DOMINO":
				_record_event(
					"BALL_BLOCKED_BY_DOMINO",
					ball.id,
					destination,
					step_number,
					Phase.BALL_MOVEMENT
				)
				if solid.state == DominoScript.State.UPRIGHT:
					_schedule_domino_activation(solid, step_number + 1)
			elif solid.object_type == "WALL":
				_record_event(
					"BALL_BLOCKED_BY_WALL",
					ball.id,
					destination,
					step_number,
					Phase.BALL_MOVEMENT
				)
			else:
				_record_event(
					"BALL_BLOCKED_BY_BALL",
					ball.id,
					destination,
					step_number,
					Phase.BALL_MOVEMENT
				)
			continue

		if not model.move_ball(ball, destination):
			_fail("Ball %s could not move into an apparently empty cell." % ball.id)
			return
		if not _record_event("BALL_MOVED", ball.id, destination, step_number, Phase.BALL_MOVEMENT):
			return

		var target: Variant = model.target_at(destination)
		if target != null:
			_schedule_target_activation(target, step_number)

func _schedule_domino_activation(domino: Variant, activation_step: int) -> void:
	if (
		domino.state != DominoScript.State.UPRIGHT
		or domino.activation_pending
		or domino.fall_pending
	):
		return
	if _schedule_event(
		"DOMINO_ACTIVATED",
		domino.id,
		domino.position,
		activation_step,
		Phase.DOMINO_ACTIVATION
	):
		domino.activation_pending = true

func _schedule_target_activation(target: Variant, activation_step: int) -> void:
	if target.active or target.activation_pending:
		return
	if _schedule_event(
		"TARGET_ACTIVATED",
		target.id,
		target.position,
		activation_step,
		Phase.TARGET_ACTIVATION
	):
		target.activation_pending = true

func _schedule_event(
	event_type: String,
	object_id: String,
	position: Vector2i,
	event_step: int,
	phase: int
) -> bool:
	return _record_event(event_type, object_id, position, event_step, phase, true)

func _record_event(
	event_type: String,
	object_id: String,
	position: Vector2i,
	event_step: int,
	phase: int,
	enqueue: bool = false
) -> bool:
	if event_log.size() >= max_events:
		_fail("Maximum event limit (%d) exceeded." % max_events)
		return false

	var event = EventScript.new(
		_next_sequence_number,
		event_step,
		event_type,
		object_id,
		position,
		phase
	)
	_next_sequence_number += 1
	event_log.append(event)
	if enqueue:
		event_queue.append(event)
	return true

func _check_end_conditions() -> void:
	if not event_queue.is_empty() or _has_future_ball_activity():
		return

	for target in model.targets:
		if not target.active:
			_fail("Stable state reached with inactive targets.")
			return
	state = State.SUCCESS

func _has_future_ball_activity() -> bool:
	for ball in model.balls:
		if not ball.active:
			continue
		var destination := Direction.next_cell(ball.position, ball.direction)
		if not GridSystem.in_bounds(destination, model.width, model.height):
			continue
		var solid: Variant = model.solid_at(destination)
		if solid == null:
			return true
		if (
			solid.object_type == "DOMINO"
			and solid.state == DominoScript.State.UPRIGHT
		):
			return true
	return false

func _fail(reason: String) -> void:
	if state == State.FAILURE:
		return
	state = State.FAILURE
	failure_reason = reason
