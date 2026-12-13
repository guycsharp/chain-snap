extends RefCounted

const Direction = preload("res://scripts/core/direction.gd")
const GridSystem = preload("res://scripts/core/grid_system.gd")
const BoardData = preload("res://scripts/core/board_data.gd")

func run() -> Array[String]:
	var failures: Array[String] = []
	_test_direction_steps(failures)
	_test_opposite_directions(failures)
	_test_bounds(failures)
	_test_valid_board(failures)
	_test_invalid_boards(failures)
	_test_occupancy(failures)
	return failures

func _test_direction_steps(failures: Array[String]) -> void:
	var origin := Vector2i(3, 4)
	_check(Direction.next_cell(origin, Direction.Cardinal.NORTH) == Vector2i(3, 3), "north step", failures)
	_check(Direction.next_cell(origin, Direction.Cardinal.EAST) == Vector2i(4, 4), "east step", failures)
	_check(Direction.next_cell(origin, Direction.Cardinal.SOUTH) == Vector2i(3, 5), "south step", failures)
	_check(Direction.next_cell(origin, Direction.Cardinal.WEST) == Vector2i(2, 4), "west step", failures)

func _test_opposite_directions(failures: Array[String]) -> void:
	_check(
		Direction.opposite(Direction.Cardinal.NORTH) == Direction.Cardinal.SOUTH,
		"north opposite",
		failures
	)
	_check(
		Direction.opposite(Direction.Cardinal.EAST) == Direction.Cardinal.WEST,
		"east opposite",
		failures
	)
	_check(
		Direction.opposite(Direction.Cardinal.SOUTH) == Direction.Cardinal.NORTH,
		"south opposite",
		failures
	)
	_check(
		Direction.opposite(Direction.Cardinal.WEST) == Direction.Cardinal.EAST,
		"west opposite",
		failures
	)

func _test_bounds(failures: Array[String]) -> void:
	_check(GridSystem.in_bounds(Vector2i.ZERO, 8, 10), "top-left board cell is in bounds", failures)
	_check(GridSystem.in_bounds(Vector2i(7, 9), 8, 10), "bottom-right board cell is in bounds", failures)
	_check(not GridSystem.in_bounds(Vector2i(-1, 0), 8, 10), "negative column is out of bounds", failures)
	_check(not GridSystem.in_bounds(Vector2i(0, -1), 8, 10), "negative row is out of bounds", failures)
	_check(not GridSystem.in_bounds(Vector2i(8, 9), 8, 10), "column past board is out of bounds", failures)
	_check(not GridSystem.in_bounds(Vector2i(7, 10), 8, 10), "row past board is out of bounds", failures)

func _test_valid_board(failures: Array[String]) -> void:
	var result: Dictionary = BoardData.from_dictionary(_empty_board())
	_check(result["error"].is_empty(), "empty board is valid", failures)
	if result["board"] == null:
		return
	var board: Dictionary = result["board"]
	_check(
		board["width"] == 8 and board["height"] == 10,
		"board dimensions are retained",
		failures
	)

	result = BoardData.parse_json(JSON.stringify(_empty_board()))
	_check(
		result["error"].is_empty(),
		"valid JSON board is parsed: %s" % result["error"],
		failures
	)
	_check(result["board"] != null, "parsed JSON returns board data", failures)

	var positioned_board := _empty_board()
	positioned_board["dominoes"] = [{"position": [1, 2], "facing": "EAST"}]
	positioned_board["balls"] = [{"position": [3, 4], "direction": "NORTH"}]
	positioned_board["targets"] = [{"position": [1, 2]}]
	positioned_board["walls"] = [{"position": [7, 9]}]
	result = BoardData.from_dictionary(positioned_board)
	_check(result["error"].is_empty(), "target may share a cell with a solid object", failures)
	if result["board"] != null:
		board = result["board"]
		_check(
			board["dominoes"][0]["position"] == Vector2i(1, 2),
			"JSON position becomes a grid coordinate",
			failures
		)
		_check(
			board["dominoes"][0]["facing"] == Direction.Cardinal.EAST,
			"direction name becomes a direction value",
			failures
		)

func _test_invalid_boards(failures: Array[String]) -> void:
	var board := _empty_board()
	board.erase("walls")
	_expect_invalid(board, "missing required field", failures)

	board = _empty_board()
	board["version"] = 2
	_expect_invalid(board, "unsupported version", failures)

	board = _empty_board()
	board["width"] = 0
	_expect_invalid(board, "non-positive width", failures)

	board = _empty_board()
	board["height"] = "10"
	_expect_invalid(board, "non-integer height", failures)

	board = _empty_board()
	board["width"] = 8.5
	_expect_invalid(board, "fractional width", failures)

	board = _empty_board()
	board["dominoes"] = [{"position": [8, 0], "facing": "NORTH"}]
	_expect_invalid(board, "out-of-bounds position", failures)

	board = _empty_board()
	board["targets"] = [{"position": [1.5, 1]}]
	_expect_invalid(board, "fractional coordinate", failures)

	board = _empty_board()
	board["balls"] = [{"position": [1, 1], "direction": "NORTHEAST"}]
	_expect_invalid(board, "invalid direction", failures)

	board = _empty_board()
	board["targets"] = [{"position": [1, 1, 1]}]
	_expect_invalid(board, "malformed position", failures)

	var json_result: Dictionary = BoardData.parse_json("{invalid")
	_check(not json_result["error"].is_empty(), "malformed JSON is rejected", failures)

func _test_occupancy(failures: Array[String]) -> void:
	var board := _empty_board()
	board["dominoes"] = [{"position": [2, 2], "facing": "NORTH"}]
	board["balls"] = [{"position": [2, 2], "direction": "EAST"}]
	_expect_invalid(board, "domino and ball cannot share a cell", failures)

	board = _empty_board()
	board["walls"] = [{"position": [3, 3]}, {"position": [3, 3]}]
	_expect_invalid(board, "two walls cannot share a cell", failures)

	board = _empty_board()
	board["targets"] = [{"position": [4, 4]}, {"position": [4, 4]}]
	_expect_invalid(board, "two targets cannot share a cell", failures)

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

func _expect_invalid(board: Dictionary, label: String, failures: Array[String]) -> void:
	var result: Dictionary = BoardData.from_dictionary(board)
	_check(result["board"] == null and not result["error"].is_empty(), label, failures)

func _check(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append("test_grid: %s" % label)
