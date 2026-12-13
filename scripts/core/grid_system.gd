class_name GridSystem
extends RefCounted

static func in_bounds(position: Vector2i, width: int, height: int) -> bool:
	return (
		width > 0
		and height > 0
		and position.x >= 0
		and position.x < width
		and position.y >= 0
		and position.y < height
	)
