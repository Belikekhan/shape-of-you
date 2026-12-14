extends Node2D

const GameTypes := preload("res://scripts/enums.gd")

signal stage_completed

@export var stage_title: String = "Stage 1"
@export var starting_shape: GameTypes.Shape = GameTypes.Shape.SQUARE
@export var starting_material: GameTypes.MaterialType = GameTypes.MaterialType.STEEL
@export var stage_left: int = 0
@export var stage_top: int = 0
@export var stage_width: int = 1800
@export var stage_height: int = 720
@export var fall_death_y: float = 820.0

@onready var spawn_point: Marker2D = $SpawnPoint
@onready var goal_flag: Area2D = $GoalFlag


func _ready() -> void:
	if goal_flag and goal_flag.has_signal("goal_reached"):
		goal_flag.goal_reached.connect(_on_goal_reached)


func get_spawn_position() -> Vector2:
	return spawn_point.global_position if spawn_point else Vector2(100.0, 520.0)


func _on_goal_reached() -> void:
	stage_completed.emit()
