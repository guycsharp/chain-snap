class_name Direction
extends RefCounted

enum Cardinal {
	NORTH,
	EAST,
	SOUTH,
	WEST,
}

static func is_valid(direction: int) -> bool:
	return direction >= Cardinal.NORTH and direction <= Cardinal.WEST

static func next_cell(position: Vector2i, direction: int) -> Vector2i:
	match direction:
		Cardinal.NORTH:
			return position + Vector2i.UP
		Cardinal.EAST:
			return position + Vector2i.RIGHT
		Cardinal.SOUTH:
			return position + Vector2i.DOWN
		Cardinal.WEST:
			return position + Vector2i.LEFT
		_:
			push_error("Invalid direction value: %d" % direction)
			return position

static func opposite(direction: int) -> int:
	match direction:
		Cardinal.NORTH:
			return Cardinal.SOUTH
		Cardinal.EAST:
			return Cardinal.WEST
		Cardinal.SOUTH:
			return Cardinal.NORTH
		Cardinal.WEST:
			return Cardinal.EAST
		_:
			push_error("Invalid direction value: %d" % direction)
			return -1

static func from_name(direction_name: String) -> int:
	match direction_name:
		"NORTH":
			return Cardinal.NORTH
		"EAST":
			return Cardinal.EAST
		"SOUTH":
			return Cardinal.SOUTH
		"WEST":
			return Cardinal.WEST
		_:
			return -1

static func to_name(direction: int) -> String:
	match direction:
		Cardinal.NORTH:
			return "NORTH"
		Cardinal.EAST:
			return "EAST"
		Cardinal.SOUTH:
			return "SOUTH"
		Cardinal.WEST:
			return "WEST"
		_:
			push_error("Invalid direction value: %d" % direction)
			return ""
