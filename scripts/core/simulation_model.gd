class_name SimulationModel
extends RefCounted

const DominoScript = preload("res://scripts/objects/domino.gd")
const BallScript = preload("res://scripts/objects/ball.gd")
const TargetScript = preload("res://scripts/objects/target.gd")
const WallScript = preload("res://scripts/objects/wall.gd")

var width: int
var height: int
var dominoes: Array = []
var balls: Array = []
var targets: Array = []
var walls: Array = []
var solids_by_position: Dictionary = {}
var dominoes_by_id: Dictionary = {}
var targets_by_id: Dictionary = {}

func _init(board: Dictionary) -> void:
	width = board["width"]
	height = board["height"]

	for index in range(board["dominoes"].size()):
		var definition: Dictionary = board["dominoes"][index]
		var domino = DominoScript.new(
			"D%d" % (index + 1),
			definition["position"],
			definition["facing"]
		)
		dominoes.append(domino)
		dominoes_by_id[domino.id] = domino
		solids_by_position[domino.position] = domino

	for index in range(board["balls"].size()):
		var definition: Dictionary = board["balls"][index]
		var ball = BallScript.new(
			"B%d" % (index + 1),
			definition["position"],
			definition["direction"]
		)
		balls.append(ball)
		solids_by_position[ball.position] = ball

	for index in range(board["targets"].size()):
		var definition: Dictionary = board["targets"][index]
		var target = TargetScript.new("T%d" % (index + 1), definition["position"])
		targets.append(target)
		targets_by_id[target.id] = target

	for index in range(board["walls"].size()):
		var definition: Dictionary = board["walls"][index]
		var wall = WallScript.new("W%d" % (index + 1), definition["position"])
		walls.append(wall)
		solids_by_position[wall.position] = wall

func solid_at(position: Vector2i) -> Variant:
	return solids_by_position.get(position)

func target_at(position: Vector2i) -> Variant:
	for target in targets:
		if target.position == position:
			return target
	return null

func move_ball(ball: Variant, destination: Vector2i) -> bool:
	if solids_by_position.has(destination):
		return false
	solids_by_position.erase(ball.position)
	ball.position = destination
	solids_by_position[destination] = ball
	return true
