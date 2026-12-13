extends Control

const BoardData = preload("res://scripts/core/board_data.gd")
const ControllerScript = preload("res://scripts/core/simulation_controller.gd")

@onready var _board_renderer: Variant = $SafeArea/Layout/BoardPanel/BoardRenderer
@onready var _state_label: Label = $SafeArea/Layout/StatusRow/StateLabel
@onready var _step_label: Label = $SafeArea/Layout/StatusRow/StepLabel
@onready var _failure_label: Label = $SafeArea/Layout/FailureLabel
@onready var _go_button: Button = $SafeArea/Layout/Buttons/GoButton
@onready var _reset_button: Button = $SafeArea/Layout/Buttons/ResetButton
@onready var _step_timer: Timer = $StepTimer

var _board_definition: Dictionary = {}
var _board_error: String = ""
var _simulation: Variant

func _ready() -> void:
	_go_button.pressed.connect(_on_go_pressed)
	_reset_button.pressed.connect(_on_reset_pressed)
	_step_timer.timeout.connect(_on_step_timer_timeout)
	_load_board()

func _load_board() -> void:
	_step_timer.stop()
	var result: Dictionary = BoardData.load_from_file("res://data/test_level.json")
	_board_error = result["error"]
	if not _board_error.is_empty():
		_board_definition.clear()
		_simulation = null
		_board_renderer.clear_board()
		_update_status()
		return

	_board_definition = result["board"]
	_reset_simulation()

func _reset_simulation() -> void:
	_step_timer.stop()
	_simulation = ControllerScript.new(_board_definition)
	_board_renderer.set_model(_simulation.model)
	_update_status()

func _on_go_pressed() -> void:
	if _simulation == null or not _simulation.start():
		_update_status()
		return

	_board_renderer.queue_redraw()
	_update_status()
	if _simulation.state == ControllerScript.State.RUNNING:
		_step_timer.start()

func _on_reset_pressed() -> void:
	if not _board_error.is_empty():
		_load_board()
	elif not _board_definition.is_empty():
		_reset_simulation()

func _on_step_timer_timeout() -> void:
	if _simulation == null or _simulation.state != ControllerScript.State.RUNNING:
		_step_timer.stop()
		return

	_simulation.advance_step()
	_board_renderer.queue_redraw()
	_update_status()
	if _simulation.state != ControllerScript.State.RUNNING:
		_step_timer.stop()

func _update_status() -> void:
	_go_button.disabled = _simulation == null
	_reset_button.disabled = false
	if _simulation == null:
		_state_label.text = "STATE: FAILURE"
		_step_label.text = "STEP: 0"
		_failure_label.text = _board_error
		_failure_label.visible = not _board_error.is_empty()
		return

	match _simulation.state:
		ControllerScript.State.READY:
			_state_label.text = "STATE: READY"
		ControllerScript.State.RUNNING:
			_state_label.text = "STATE: RUNNING"
		ControllerScript.State.SUCCESS:
			_state_label.text = "STATE: SUCCESS"
		ControllerScript.State.FAILURE:
			_state_label.text = "STATE: FAILURE"

	_step_label.text = "STEP: %d" % _simulation.step_number
	_failure_label.text = _simulation.failure_reason
	_failure_label.visible = not _simulation.failure_reason.is_empty()
	_go_button.disabled = _simulation.state != ControllerScript.State.READY
