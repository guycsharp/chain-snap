extends RefCounted

const BoardData = preload("res://scripts/core/board_data.gd")
const ControllerScript = preload("res://scripts/core/simulation_controller.gd")
const DominoScript = preload("res://scripts/objects/domino.gd")

func run() -> Array[String]:
	var failures: Array[String] = []
	_test_domino_propagation(failures)
	_test_wall_blocks_propagation(failures)
	_test_domino_does_not_activate_neighbor_target(failures)
	_test_domino_falls_once(failures)
	_test_ball_moves_one_cell(failures)
	_test_ball_stops_at_wall(failures)
	_test_ball_conflict_resolution(failures)
	_test_ball_activates_domino(failures)
	_test_ball_activates_target(failures)
	_test_domino_activates_target(failures)
	_test_success_and_failure(failures)
	_test_go_only_starts_once(failures)
	_test_safety_limits(failures)
	_test_determinism(failures)
	return failures

func _test_domino_propagation(failures: Array[String]) -> void:
	var controller = _new_controller({
		"dominoes": [
			{"position": [1, 1], "facing": "EAST"},
			{"position": [2, 1], "facing": "EAST"},
		],
		"balls": [{"position": [0, 1], "direction": "EAST"}],
	}, failures)
	if controller == null:
		return

	controller.start()
	controller.advance_step()
	_check(
		controller.model.dominoes[0].state == DominoScript.State.UPRIGHT,
		"ball activation does not fall a domino in the same step",
		failures
	)
	controller.advance_step()
	_check(
		controller.model.dominoes[0].state == DominoScript.State.FALLEN,
		"activated domino falls",
		failures
	)
	_check(
		controller.model.dominoes[1].state == DominoScript.State.UPRIGHT,
		"propagated domino waits for the next step",
		failures
	)
	controller.advance_step()
	_check(
		controller.model.dominoes[1].state == DominoScript.State.FALLEN,
		"fallen domino activates its neighbor in its facing direction",
		failures
	)

func _test_wall_blocks_propagation(failures: Array[String]) -> void:
	var controller = _new_controller({
		"dominoes": [
			{"position": [1, 1], "facing": "EAST"},
			{"position": [3, 1], "facing": "EAST"},
		],
		"balls": [{"position": [0, 1], "direction": "EAST"}],
		"walls": [{"position": [2, 1]}],
	}, failures)
	if controller == null:
		return

	controller.start()
	controller.advance_step()
	controller.advance_step()
	_check(
		controller.model.dominoes[0].state == DominoScript.State.FALLEN,
		"first domino falls beside a wall",
		failures
	)
	_check(
		controller.model.dominoes[1].state == DominoScript.State.UPRIGHT,
		"wall blocks domino propagation",
		failures
	)
	_check(
		_has_event(controller, "DOMINO_BLOCKED_BY_WALL"),
		"domino wall collision is logged",
		failures
	)

func _test_domino_does_not_activate_neighbor_target(failures: Array[String]) -> void:
	var controller = _new_controller({
		"dominoes": [{"position": [1, 1], "facing": "EAST"}],
		"balls": [{"position": [0, 1], "direction": "EAST"}],
		"targets": [{"position": [2, 1]}],
	}, failures)
	if controller == null:
		return

	controller.start()
	controller.advance_step()
	controller.advance_step()
	_check(
		not controller.model.targets[0].active,
		"domino does not activate a target in the neighboring cell",
		failures
	)
	_check(
		not _has_event(controller, "TARGET_ACTIVATED"),
		"neighbor target has no activation event",
		failures
	)
	_check(
		_has_event(controller, "DOMINO_PROPAGATION_STOPPED_BY_EMPTY_CELL"),
		"empty propagation cell is logged as a stop",
		failures
	)

func _test_domino_falls_once(failures: Array[String]) -> void:
	var controller = _new_controller({
		"dominoes": [{"position": [2, 2], "facing": "EAST"}],
		"balls": [
			{"position": [1, 2], "direction": "EAST"},
			{"position": [2, 3], "direction": "NORTH"},
		],
	}, failures)
	if controller == null:
		return

	controller.run_to_completion()
	_check(
		controller.model.dominoes[0].state == DominoScript.State.FALLEN,
		"domino remains fallen after completion",
		failures
	)
	_check(
		_count_events(controller, "DOMINO_FELL") == 1,
		"domino produces exactly one fall event",
		failures
	)

func _test_ball_moves_one_cell(failures: Array[String]) -> void:
	var controller = _new_controller({
		"balls": [{"position": [0, 0], "direction": "EAST"}],
	}, failures)
	if controller == null:
		return

	controller.start()
	controller.advance_step()
	_check(controller.model.balls[0].position == Vector2i(1, 0), "ball moves one cell per step", failures)
	_check(controller.step_number == 1, "one advance call processes one logical step", failures)

func _test_ball_stops_at_wall(failures: Array[String]) -> void:
	var controller = _new_controller({
		"balls": [{"position": [0, 0], "direction": "EAST"}],
		"walls": [{"position": [1, 0]}],
	}, failures)
	if controller == null:
		return

	controller.run_to_completion()
	_check(controller.model.balls[0].position == Vector2i(0, 0), "wall prevents ball movement", failures)
	_check(_has_event(controller, "BALL_BLOCKED_BY_WALL"), "wall collision is logged", failures)

func _test_ball_conflict_resolution(failures: Array[String]) -> void:
	var controller = _new_controller({
		"balls": [
			{"position": [0, 0], "direction": "EAST"},
			{"position": [2, 0], "direction": "WEST"},
		],
		"targets": [{"position": [1, 0]}],
	}, failures)
	if controller == null:
		return

	controller.start()
	controller.advance_step()
	_check(controller.model.balls[0].id == "B1", "first ball receives the lowest ID", failures)
	_check(controller.model.balls[1].id == "B2", "second ball receives the next ID", failures)
	_check(
		controller.model.balls[0].position == Vector2i(1, 0),
		"lowest ball ID claims the contested cell first",
		failures
	)
	_check(
		controller.model.balls[1].position == Vector2i(2, 0),
		"later ball observes the updated occupancy",
		failures
	)

func _test_ball_activates_domino(failures: Array[String]) -> void:
	var controller = _new_controller({
		"dominoes": [{"position": [1, 0], "facing": "EAST"}],
		"balls": [{"position": [0, 0], "direction": "EAST"}],
	}, failures)
	if controller == null:
		return

	controller.start()
	controller.advance_step()
	_check(
		controller.model.dominoes[0].activation_pending,
		"ball schedules an upright domino for activation",
		failures
	)
	_check(
		controller.model.dominoes[0].state == DominoScript.State.UPRIGHT,
		"ball stays in place and domino falls in a later step",
		failures
	)
	_check(_has_event(controller, "DOMINO_ACTIVATED"), "domino activation is logged", failures)

func _test_ball_activates_target(failures: Array[String]) -> void:
	var controller = _new_controller({
		"balls": [{"position": [0, 0], "direction": "EAST"}],
		"targets": [{"position": [1, 0]}],
		"walls": [{"position": [2, 0]}],
	}, failures)
	if controller == null:
		return

	controller.run_to_completion()
	_check(controller.model.targets[0].active, "ball activates a target it enters", failures)
	_check(_has_event(controller, "TARGET_ACTIVATED"), "target activation is logged", failures)
	_check(controller.state == ControllerScript.State.SUCCESS, "activated target permits success", failures)

func _test_domino_activates_target(failures: Array[String]) -> void:
	var controller = _new_controller({
		"dominoes": [{"position": [1, 0], "facing": "EAST"}],
		"balls": [{"position": [0, 0], "direction": "EAST"}],
		"targets": [{"position": [1, 0]}],
		"walls": [{"position": [2, 0]}],
	}, failures)
	if controller == null:
		return

	controller.run_to_completion()
	_check(controller.model.targets[0].active, "falling domino activates its own target", failures)

func _test_success_and_failure(failures: Array[String]) -> void:
	var success_controller = _new_controller({
		"balls": [{"position": [0, 0], "direction": "EAST"}],
		"targets": [{"position": [1, 0]}],
		"walls": [{"position": [2, 0]}],
	}, failures)
	if success_controller != null:
		_check(
			success_controller.run_to_completion() == ControllerScript.State.SUCCESS,
			"stable board with all targets active succeeds",
			failures
		)
		_check(success_controller.failure_reason.is_empty(), "success has no failure reason", failures)

	var failure_controller = _new_controller({
		"targets": [{"position": [7, 9]}],
	}, failures)
	if failure_controller != null:
		_check(
			failure_controller.run_to_completion() == ControllerScript.State.FAILURE,
			"stable board with inactive targets fails",
			failures
		)
		_check(
			not failure_controller.failure_reason.is_empty(),
			"stable-state failure has a reason",
			failures
		)

func _test_go_only_starts_once(failures: Array[String]) -> void:
	var controller = _new_controller({
		"balls": [{"position": [0, 0], "direction": "EAST"}],
	}, failures)
	if controller == null:
		return

	_check(controller.start(), "GO starts from READY", failures)
	_check(not controller.start(), "GO is ignored while RUNNING", failures)
	_check(
		_count_events(controller, "BALL_ACTIVATED") == 1,
		"ignored GO does not reactivate balls",
		failures
	)

func _test_safety_limits(failures: Array[String]) -> void:
	var step_limited = _new_controller({
		"balls": [{"position": [0, 0], "direction": "EAST"}],
	}, failures, 1, 500)
	if step_limited != null:
		_check(
			step_limited.run_to_completion() == ControllerScript.State.FAILURE,
			"step limit produces failure",
			failures
		)
		_check(
			step_limited.failure_reason.contains("step limit"),
			"step limit failure explains its reason",
			failures
		)

	var event_limited = _new_controller({
		"balls": [{"position": [0, 0], "direction": "EAST"}],
	}, failures, 200, 1)
	if event_limited != null:
		_check(
			event_limited.run_to_completion() == ControllerScript.State.FAILURE,
			"event limit produces failure",
			failures
		)
		_check(
			event_limited.failure_reason.contains("event limit"),
			"event limit failure explains its reason",
			failures
		)

func _test_determinism(failures: Array[String]) -> void:
	var board := {
		"dominoes": [
			{"position": [1, 2], "facing": "EAST"},
			{"position": [2, 2], "facing": "EAST"},
		],
		"balls": [{"position": [0, 2], "direction": "EAST"}],
		"targets": [{"position": [2, 2]}],
		"walls": [{"position": [3, 2]}],
	}
	var first = _new_controller(board, failures)
	var second = _new_controller(board, failures)
	if first == null or second == null:
		return

	var first_result: int = first.run_to_completion()
	var second_result: int = second.run_to_completion()
	_check(first_result == second_result, "same board produces the same result", failures)
	_check(
		first.event_log.size() == second.event_log.size(),
		"same board produces the same event count",
		failures
	)
	if first.event_log.size() != second.event_log.size():
		return
	for index in range(first.event_log.size()):
		_check(
			first.event_log[index].to_dictionary() == second.event_log[index].to_dictionary(),
			"event %d matches across runs" % index,
			failures
		)
		if index > 0:
			_check(
				first.event_log[index].sequence_number
					> first.event_log[index - 1].sequence_number,
				"event sequence numbers increase globally",
				failures
			)

func _new_controller(
	objects: Dictionary,
	failures: Array[String],
	step_limit: int = 200,
	event_limit: int = 500
) -> Variant:
	var board_definition := _empty_board()
	for key in objects:
		board_definition[key] = objects[key]
	var result: Dictionary = BoardData.from_dictionary(board_definition)
	if not result["error"].is_empty():
		failures.append("test_simulation: invalid fixture: %s" % result["error"])
		return null
	return ControllerScript.new(result["board"], step_limit, event_limit)

func _empty_board() -> Dictionary:
	return {
		"version": 1,
		"width": 8,
		"height": 10,
		"dominoes": [],
		"balls": [],
		"targets": [],
		"walls": [],
	}

func _has_event(controller: Variant, event_type: String) -> bool:
	for event in controller.event_log:
		if event.event_type == event_type:
			return true
	return false

func _count_events(controller: Variant, event_type: String) -> int:
	var count := 0
	for event in controller.event_log:
		if event.event_type == event_type:
			count += 1
	return count

func _check(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append("test_simulation: %s" % label)
