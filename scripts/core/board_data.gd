class_name BoardData
extends RefCounted

const Direction = preload("res://scripts/core/direction.gd")
const GridSystem = preload("res://scripts/core/grid_system.gd")

static func load_from_file(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return _failure("Could not open board file '%s' (error %d)." % [path, FileAccess.get_open_error()])
	return parse_json(file.get_as_text())

static func parse_json(json_text: String) -> Dictionary:
	var parser := JSON.new()
	var parse_error := parser.parse(json_text)
	if parse_error != OK:
		return _failure(
			"Invalid JSON at line %d: %s" % [parser.get_error_line(), parser.get_error_message()]
		)
	return from_dictionary(parser.data)

static func from_dictionary(data: Variant) -> Dictionary:
	if typeof(data) != TYPE_DICTIONARY:
		return _failure("Board data must be a JSON object.")

	var required_fields := ["version", "width", "height", "dominoes", "balls", "targets", "walls"]
	for field in required_fields:
		if not data.has(field):
			return _failure("Board data is missing required field '%s'." % field)

	if not _is_integer_number(data["version"]) or int(data["version"]) != 1:
		return _failure("Board version must be the integer 1.")
	if not _is_integer_number(data["width"]) or data["width"] <= 0:
		return _failure("Board width must be a positive integer.")
	if not _is_integer_number(data["height"]) or data["height"] <= 0:
		return _failure("Board height must be a positive integer.")

	var board := {
		"width": int(data["width"]),
		"height": int(data["height"]),
		"dominoes": [],
		"balls": [],
		"targets": [],
		"walls": [],
	}

	var collection_specs := [
		["dominoes", "facing"],
		["balls", "direction"],
		["targets", ""],
		["walls", ""],
	]
	for spec in collection_specs:
		var collection_name: String = spec[0]
		var direction_field: String = spec[1]
		var parsed_collection := _parse_collection(
			data[collection_name],
			collection_name,
			direction_field,
			board["width"],
			board["height"]
		)
		if not parsed_collection["error"].is_empty():
			return _failure(parsed_collection["error"])
		match collection_name:
			"dominoes":
				board["dominoes"] = parsed_collection["items"]
			"balls":
				board["balls"] = parsed_collection["items"]
			"targets":
				board["targets"] = parsed_collection["items"]
			"walls":
				board["walls"] = parsed_collection["items"]

	var occupancy_error := _validate_occupancy(board)
	if not occupancy_error.is_empty():
		return _failure(occupancy_error)

	return {"board": board, "error": ""}

static func _parse_collection(
	value: Variant,
	collection_name: String,
	direction_field: String,
	width: int,
	height: int
) -> Dictionary:
	if typeof(value) != TYPE_ARRAY:
		return {"items": [], "error": "'%s' must be an array." % collection_name}

	var parsed_items: Array[Dictionary] = []
	for index in range(value.size()):
		var item: Variant = value[index]
		var item_label := "%s entry %d" % [collection_name, index + 1]
		if typeof(item) != TYPE_DICTIONARY:
			return {"items": [], "error": "%s must be an object." % item_label}
		if not item.has("position"):
			return {"items": [], "error": "%s is missing 'position'." % item_label}

		var parsed_position := _parse_position(item["position"], item_label, width, height)
		if not parsed_position["error"].is_empty():
			return {"items": [], "error": parsed_position["error"]}

		var parsed_item: Dictionary = {"position": parsed_position["position"]}
		if not direction_field.is_empty():
			if not item.has(direction_field):
				return {
					"items": [],
					"error": "%s is missing '%s'." % [item_label, direction_field],
				}
			if typeof(item[direction_field]) != TYPE_STRING:
				return {
					"items": [],
					"error": "%s '%s' must be a direction name." % [item_label, direction_field],
				}
			var direction: int = Direction.from_name(item[direction_field])
			if not Direction.is_valid(direction):
				return {
					"items": [],
					"error": "%s has invalid direction '%s'." % [item_label, item[direction_field]],
				}
			parsed_item[direction_field] = direction

		parsed_items.append(parsed_item)

	return {"items": parsed_items, "error": ""}

static func _parse_position(
	value: Variant,
	item_label: String,
	width: int,
	height: int
) -> Dictionary:
	if typeof(value) != TYPE_ARRAY or value.size() != 2:
		return {
			"position": Vector2i.ZERO,
			"error": "%s position must be [column, row]." % item_label,
		}
	if not _is_integer_number(value[0]) or not _is_integer_number(value[1]):
		return {
			"position": Vector2i.ZERO,
			"error": "%s position coordinates must be integers." % item_label,
		}

	var position := Vector2i(int(value[0]), int(value[1]))
	if not GridSystem.in_bounds(position, width, height):
		return {
			"position": Vector2i.ZERO,
			"error": "%s position %s is outside the %dx%d board." % [
				item_label,
				position,
				width,
				height,
			],
		}
	return {"position": position, "error": ""}

static func _is_integer_number(value: Variant) -> bool:
	if typeof(value) == TYPE_INT:
		return true
	if typeof(value) == TYPE_FLOAT:
		return is_finite(value) and floor(value) == value
	return false

static func _validate_occupancy(board: Dictionary) -> String:
	var solid_positions: Dictionary = {}
	var solid_collections := [
		["dominoes", board["dominoes"]],
		["balls", board["balls"]],
		["walls", board["walls"]],
	]
	for collection in solid_collections:
		var collection_name: String = collection[0]
		var items: Array[Dictionary] = collection[1]
		for item in items:
			var position: Vector2i = item["position"]
			if solid_positions.has(position):
				return "Solid object at %s overlaps another solid object." % position
			solid_positions[position] = collection_name

	var target_positions: Dictionary = {}
	for target in board["targets"]:
		var position: Vector2i = target["position"]
		if target_positions.has(position):
			return "Multiple targets occupy cell %s." % position
		target_positions[position] = true

	return ""

static func _failure(message: String) -> Dictionary:
	return {"board": null, "error": message}
