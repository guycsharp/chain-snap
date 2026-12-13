extends SceneTree

const GridTests = preload("res://tests/test_grid.gd")
const SimulationTests = preload("res://tests/test_simulation.gd")
const ControllerScript = preload("res://scripts/core/simulation_controller.gd")
const TestBoardScene = preload("res://scenes/test_board.tscn")

func _initialize() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	var failures: Array[String] = GridTests.new().run()
	failures.append_array(SimulationTests.new().run())
	failures.append_array(_test_test_board_scene())
	if failures.is_empty():
		print("PASS: grid and board data tests")
		print("PASS: simulation tests")
		print("PASS: test scene controls")
		print("All tests passed.")
		quit(0)
		return

	for failure in failures:
		push_error(failure)
	quit(1)

func _test_test_board_scene() -> Array[String]:
	var failures: Array[String] = []
	var scene = TestBoardScene.instantiate()
	root.add_child(scene)

	var simulation: Variant = scene.get("_simulation")
	_check(
		simulation != null and simulation.state == ControllerScript.State.READY,
		"sample board loads in READY state",
		failures
	)
	if simulation == null:
		scene.queue_free()
		return failures

	_check(simulation.model.dominoes.size() == 3, "sample scene creates all dominoes", failures)
	_check(simulation.model.balls.size() == 1, "sample scene creates its ball", failures)
	_check(simulation.model.targets.size() == 1, "sample scene creates its target", failures)
	_check(simulation.model.walls.size() == 1, "sample scene creates its wall", failures)

	var go_button: Button = scene.get_node("SafeArea/Layout/Buttons/GoButton")
	var reset_button: Button = scene.get_node("SafeArea/Layout/Buttons/ResetButton")
	var timer: Timer = scene.get_node("StepTimer")
	go_button.pressed.emit()
	_check(
		simulation.state == ControllerScript.State.RUNNING,
		"GO button starts the simulation",
		failures
	)
	_check(timer.is_stopped() == false, "GO button starts logical-step pacing", failures)

	timer.timeout.emit()
	_check(simulation.step_number == 1, "timer advances one logical step", failures)
	var timeout_count := 0
	while simulation.state == ControllerScript.State.RUNNING and timeout_count < 10:
		timer.timeout.emit()
		timeout_count += 1
	_check(
		simulation.state == ControllerScript.State.SUCCESS,
		"GO runs the sample board to SUCCESS",
		failures
	)
	_check(
		simulation.model.dominoes[2].state == 0,
		"sample wall stops the final domino from activating",
		failures
	)
	var wall_event_found := false
	for event in simulation.event_log:
		if event.event_type == "DOMINO_BLOCKED_BY_WALL":
			wall_event_found = true
	_check(
		wall_event_found,
		"sample wall interaction appears in the event log",
		failures
	)
	_check(timer.is_stopped(), "timer stops when the simulation completes", failures)

	reset_button.pressed.emit()
	simulation = scene.get("_simulation")
	_check(
		simulation.state == ControllerScript.State.READY,
		"RESET returns to READY",
		failures
	)
	_check(simulation.step_number == 0, "RESET clears the logical step", failures)
	_check(timer.is_stopped(), "RESET stops logical-step pacing", failures)
	_check(
		simulation.model.dominoes[0].state == 0,
		"RESET restores upright dominoes",
		failures
	)
	_check(
		simulation.model.balls[0].position == Vector2i(1, 4),
		"RESET restores the sample ball position",
		failures
	)
	scene.queue_free()
	return failures

func _check(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append("test_runner: %s" % label)
