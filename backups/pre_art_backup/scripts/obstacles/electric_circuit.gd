extends Node2D

@export var terminal_size: Vector2 = Vector2(110.0, 28.0)
@export var gate_offset: Vector2 = Vector2(230.0, -80.0)
@export var gate_size: Vector2 = Vector2(26.0, 160.0)

@onready var terminal_area: Area2D = $TerminalArea
@onready var terminal_shape: CollisionShape2D = $TerminalArea/CollisionShape2D
@onready var gate_body: StaticBody2D = $GateBody
@onready var gate_shape: CollisionShape2D = $GateBody/CollisionShape2D
@onready var gate_hazard_area: Area2D = $GateHazardArea
@onready var gate_hazard_shape: CollisionShape2D = $GateHazardArea/CollisionShape2D

var is_broken: bool = false
var _elapsed: float = 0.0
var _short_flash_timer: float = 0.0


func _ready() -> void:
	var t_rect := RectangleShape2D.new()
	t_rect.size = terminal_size
	terminal_shape.shape = t_rect

	gate_body.position = gate_offset
	var g_rect := RectangleShape2D.new()
	g_rect.size = gate_size
	gate_shape.shape = g_rect

	gate_hazard_area.position = gate_offset
	var h_rect := RectangleShape2D.new()
	h_rect.size = gate_size + Vector2(10.0, 4.0)
	gate_hazard_shape.shape = h_rect

	terminal_area.body_entered.connect(_on_terminal_entered)
	gate_hazard_area.body_entered.connect(_on_gate_entered)
	queue_redraw()


func _process(delta: float) -> void:
	_elapsed += delta
	if _short_flash_timer > 0.0:
		_short_flash_timer = maxf(0.0, _short_flash_timer - delta)
	queue_redraw()


func break_circuit() -> void:
	if is_broken:
		return
	is_broken = true
	_short_flash_timer = 0.75
	gate_shape.set_deferred("disabled", true)
	gate_hazard_shape.set_deferred("disabled", true)
	queue_redraw()


func _on_terminal_entered(body: Node2D) -> void:
	if is_broken:
		return
	if body.has_method("on_touch_electric_terminal"):
		body.on_touch_electric_terminal(self)


func _on_gate_entered(body: Node2D) -> void:
	if is_broken:
		return
	if body.has_method("on_touch_electric_gate"):
		body.on_touch_electric_gate(self)


func _draw() -> void:
	var t_half := terminal_size * 0.5
	var g_half := gate_size * 0.5

	# 1. Wire cable connecting terminal pool to electric gate
	var mid_wire := Vector2(gate_offset.x * 0.5, 16.0)
	var wire_pts := PackedVector2Array([
		Vector2(t_half.x - 6.0, 4.0),
		mid_wire,
		Vector2(gate_offset.x, gate_offset.y + g_half.y - 8.0),
	])
	if is_broken:
		# Broken dark severed cable
		draw_polyline(PackedVector2Array([wire_pts[0], mid_wire * 0.75]), Color("#495057"), 4.0, true)
		draw_polyline(PackedVector2Array([mid_wire * 1.15, wire_pts[2]]), Color("#495057"), 4.0, true)
	else:
		draw_polyline(wire_pts, Color("#2B2D42"), 5.0, true)
		var pulse := 0.5 + 0.5 * sin(_elapsed * 10.0)
		draw_polyline(wire_pts, Color(0.18, 0.85, 1.0, 0.5 + 0.45 * pulse), 2.5, true)

	# 2. Exposed Electric Pool / Live Wire Pad at (0, 0)
	if is_broken:
		draw_rect(Rect2(-t_half, terminal_size), Color(0.25, 0.27, 0.30, 0.45), true)
		draw_rect(Rect2(-t_half, terminal_size), Color("#343A40"), false, 2.0)
	else:
		draw_rect(Rect2(-t_half, terminal_size), Color(0.12, 0.78, 0.96, 0.35), true)
		draw_rect(Rect2(-t_half, terminal_size), Color("#00B4D8"), false, 2.0)
		# Crackling jagged bolt lines inside pool
		var bolt := PackedVector2Array()
		for i in range(6):
			var bx := lerpf(-t_half.x + 8.0, t_half.x - 8.0, float(i) / 5.0)
			var by := sin(_elapsed * 26.0 + float(i) * 2.1) * (t_half.y * 0.65)
			bolt.append(Vector2(bx, by))
		draw_polyline(bolt, Color("#FFD60A"), 2.2, true)

	# 3. Electric Barrier Gate at gate_offset
	var cap_top := Rect2(gate_offset + Vector2(-g_half.x - 4.0, -g_half.y - 10.0), Vector2(gate_size.x + 8.0, 12.0))
	var cap_bot := Rect2(gate_offset + Vector2(-g_half.x - 4.0, g_half.y - 2.0), Vector2(gate_size.x + 8.0, 12.0))
	draw_rect(cap_top, Color("#343A40"), true)
	draw_rect(cap_bot, Color("#343A40"), true)

	if not is_broken:
		draw_rect(Rect2(gate_offset - g_half, gate_size), Color(0.12, 0.82, 1.0, 0.32), true)
		for b in range(2):
			var beam := PackedVector2Array()
			for s in range(7):
				var sy := lerpf(gate_offset.y - g_half.y, gate_offset.y + g_half.y, float(s) / 6.0)
				var sx := gate_offset.x + sin(_elapsed * 30.0 + float(s) * 1.9 + float(b) * 3.1) * (g_half.x * 0.65)
				beam.append(Vector2(sx, sy))
			var col := Color("#48CAE4") if b == 0 else Color("#FFD60A")
			draw_polyline(beam, col, 2.5, true)

	# 4. Short-circuit spark burst animation
	if _short_flash_timer > 0.0:
		var ft := 1.0 - (_short_flash_timer / 0.75)
		var r := lerpf(18.0, 88.0, ft)
		var alpha := 1.0 - ft
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 28, Color(1.0, 0.84, 0.1, alpha), 4.0 * alpha, true)
		for k in range(8):
			var ka := float(k) * (TAU / 8.0) + ft * 1.5
			var p0 := Vector2(cos(ka), sin(ka)) * (r * 0.35)
			var p1 := Vector2(cos(ka), sin(ka)) * r
			draw_line(p0, p1, Color(0.25, 0.9, 1.0, alpha), 2.5)
