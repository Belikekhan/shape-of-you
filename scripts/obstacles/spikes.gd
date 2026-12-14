extends Area2D

const MotionHelper := preload("res://scripts/motion_helper.gd")

@export var move_offset: Vector2 = Vector2.ZERO
@export var move_speed: float = 1.0
@export var area_size: Vector2 = Vector2(96.0, 32.0)

@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var _origin: Vector2
var _elapsed: float = 0.0
var _tex: Texture2D


func _ready() -> void:
	_origin = position
	_tex = load("res://assets/art/spikes.png") as Texture2D
	var rect := RectangleShape2D.new()
	rect.size = Vector2(maxf(12.0, area_size.x - 6.0), maxf(12.0, area_size.y - 4.0))
	collision_shape.shape = rect
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	queue_redraw()


func _physics_process(delta: float) -> void:
	_elapsed += delta
	if move_offset != Vector2.ZERO:
		position = MotionHelper.compute_oscillation_position(_origin, move_offset, move_speed, _elapsed)


func _on_body_entered(body: Node2D) -> void:
	if body.has_method("enter_spikes"):
		body.enter_spikes(self)


func _on_body_exited(body: Node2D) -> void:
	if body.has_method("exit_spikes"):
		body.exit_spikes(self)


func _draw() -> void:
	var half := area_size * 0.5
	if _tex != null:
		var count := maxi(1, int(round(area_size.x / 96.0)))
		var tile_w := area_size.x / float(count)
		var tile_h := area_size.y + 8.0
		for i in range(count):
			var tx := -half.x + float(i) * tile_w
			draw_texture_rect(_tex, Rect2(Vector2(tx, half.y - tile_h + 2.0), Vector2(tile_w, tile_h)), false)
	else:
		draw_rect(Rect2(-half, area_size), Color("#64748B"), true)
