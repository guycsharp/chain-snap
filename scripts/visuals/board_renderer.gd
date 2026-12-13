extends Control

const GRID_COLOR := Color(0.30, 0.39, 0.52)
const BOARD_COLOR := Color(0.08, 0.12, 0.18)
const DOMINO_COLOR := Color(0.93, 0.43, 0.25)
const BALL_COLOR := Color(0.33, 0.72, 0.96)
const TARGET_COLOR := Color(0.98, 0.76, 0.26)
const ACTIVE_TARGET_COLOR := Color(0.36, 0.83, 0.52)
const WALL_COLOR := Color(0.54, 0.61, 0.72)

var board_width: int = 8
var board_height: int = 10
var _model: Variant

func set_model(model: Variant) -> void:
	_model = model
	board_width = model.width
	board_height = model.height
	queue_redraw()

func clear_board() -> void:
	_model = null
	board_width = 8
	board_height = 10
	queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()

func _draw() -> void:
	if board_width <= 0 or board_height <= 0 or size.x <= 0.0 or size.y <= 0.0:
		return

	var cell_size: float = minf(size.x / board_width, size.y / board_height)
	var board_size := Vector2(cell_size * board_width, cell_size * board_height)
	var origin := (size - board_size) * 0.5
	var board_rect := Rect2(origin, board_size)
	draw_rect(board_rect, BOARD_COLOR)

	var line_width: float = maxf(1.0, cell_size * 0.018)
	for column in range(board_width + 1):
		var x := origin.x + column * cell_size
		draw_line(
			Vector2(x, origin.y),
			Vector2(x, origin.y + board_size.y),
			GRID_COLOR,
			line_width
		)
	for row in range(board_height + 1):
		var y := origin.y + row * cell_size
		draw_line(
			Vector2(origin.x, y),
			Vector2(origin.x + board_size.x, y),
			GRID_COLOR,
			line_width
		)

	if _model == null:
		return

	for target in _model.targets:
		var center := _cell_center(target.position, origin, cell_size)
		var target_color: Color = ACTIVE_TARGET_COLOR if target.active else TARGET_COLOR
		draw_circle(center, cell_size * 0.31, target_color)
		draw_circle(center, cell_size * 0.17, BOARD_COLOR)

	for wall in _model.walls:
		var wall_rect := _cell_rect(wall.position, origin, cell_size).grow(-cell_size * 0.12)
		draw_rect(wall_rect, WALL_COLOR)

	for domino in _model.dominoes:
		var center := _cell_center(domino.position, origin, cell_size)
		var domino_size: Vector2
		if domino.state == 0:
			domino_size = Vector2(cell_size * 0.38, cell_size * 0.76)
		elif domino.facing == 0 or domino.facing == 2:
			domino_size = Vector2(cell_size * 0.76, cell_size * 0.25)
		else:
			domino_size = Vector2(cell_size * 0.25, cell_size * 0.76)
		draw_rect(
			Rect2(center - domino_size * 0.5, domino_size),
			DOMINO_COLOR
		)

	for ball in _model.balls:
		draw_circle(
			_cell_center(ball.position, origin, cell_size),
			cell_size * 0.30,
			BALL_COLOR
		)

func _cell_center(position: Vector2i, origin: Vector2, cell_size: float) -> Vector2:
	return origin + Vector2(
		(position.x + 0.5) * cell_size,
		(position.y + 0.5) * cell_size
	)

func _cell_rect(position: Vector2i, origin: Vector2, cell_size: float) -> Rect2:
	return Rect2(
		origin + Vector2(position.x * cell_size, position.y * cell_size),
		Vector2(cell_size, cell_size)
	)
