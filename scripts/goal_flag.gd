extends Area2D

signal goal_reached

@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var goal_particles: CPUParticles2D = $GoalParticles

var _elapsed: float = 0.0
var _triggered: bool = false
var _flag_tex: Texture2D


func _ready() -> void:
	_flag_tex = load("res://assets/art/goal_flag.png") as Texture2D
	var rect := RectangleShape2D.new()
	rect.size = Vector2(48.0, 82.0)
	collision_shape.shape = rect
	collision_shape.position = Vector2(0.0, -41.0)
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_elapsed += delta
	queue_redraw()


func _on_body_entered(body: Node2D) -> void:
	if _triggered:
		return
	if body.is_in_group("player"):
		_triggered = true
		if goal_particles:
			goal_particles.restart()
			goal_particles.emitting = true
		goal_reached.emit()


func _draw() -> void:
	# Soft ground shadow
	draw_circle(Vector2(3.0, 0.0), 14.0, Color(0.14, 0.18, 0.25, 0.14))

	if _flag_tex != null:
		var tex_sz := _flag_tex.get_size()
		var fh := 88.0
		var fw := fh * (tex_sz.x / tex_sz.y)
		var sway := sin(_elapsed * 3.5) * 0.035
		draw_set_transform(Vector2(0.0, 0.0), sway)
		draw_texture_rect(_flag_tex, Rect2(Vector2(-fw * 0.25, -fh), Vector2(fw, fh)), false)
		draw_set_transform(Vector2.ZERO, 0.0)
	else:
		draw_rect(Rect2(Vector2(-3, -76), Vector2(6, 76)), Color("#2D3748"), true)
