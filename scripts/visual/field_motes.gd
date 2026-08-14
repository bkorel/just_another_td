class_name FieldMotes
extends Node2D

## Ember / ash motes that drift on the wind and scatter away from the cursor.

@export var mote_count: int = 170
@export var biome: int = 1

var _motes: Array[Dictionary] = []
var _wind := Vector2(-18.0, -10.0)


func configure(p_biome: int) -> void:
	biome = p_biome
	_wind = Vector2(-18.0, -10.0) if p_biome == 1 else Vector2(16.0, -14.0)


func _ready() -> void:
	z_as_relative = false
	z_index = 7
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026 + biome * 9
	for i in mote_count:
		_motes.append(_spawn_mote(rng, true))


func _spawn_mote(rng: RandomNumberGenerator, anywhere: bool) -> Dictionary:
	var kind := rng.randi_range(0, 4)
	var col: Color
	var size := rng.randf_range(1.4, 3.2)
	if biome == 2:
		match kind:
			0, 1:
				col = Color(1.4, 0.55, 0.18, rng.randf_range(0.45, 0.85))
			2:
				col = Color(1.1, 0.85, 0.35, rng.randf_range(0.4, 0.75))
			_:
				col = Color(0.55, 0.22, 0.12, rng.randf_range(0.3, 0.55))
	else:
		match kind:
			0, 1:
				col = Color(0.95, 0.72, 0.32, rng.randf_range(0.4, 0.8))
			2:
				col = Color(0.55, 0.95, 1.15, rng.randf_range(0.25, 0.55))
			_:
				col = Color(0.7, 0.55, 0.38, rng.randf_range(0.28, 0.5))
	var pos: Vector2
	if anywhere:
		pos = Vector2(rng.randf_range(0, 1280), rng.randf_range(0, 720))
	else:
		pos = Vector2(rng.randf_range(-20, 1300), rng.randf_range(740, 780))
	return {
		"pos": pos,
		"vel": _wind * rng.randf_range(0.4, 1.2) + Vector2(rng.randf_range(-8, 8), rng.randf_range(-6, 6)),
		"size": size,
		"color": col,
		"pulse": rng.randf_range(0.0, TAU),
		"pulse_spd": rng.randf_range(1.5, 3.5),
	}


func _process(delta: float) -> void:
	var mouse := get_global_mouse_position()
	var time: float = Time.get_ticks_msec() * 0.001
	for m in _motes:
		var pos: Vector2 = m["pos"]
		var vel: Vector2 = m["vel"]
		var to_mouse := pos - mouse
		var dist := to_mouse.length()
		if dist < 130.0 and dist > 0.4:
			var force := ((130.0 - dist) / 130.0)
			vel += to_mouse.normalized() * force * force * 920.0 * delta
		vel = vel.lerp(_wind, 1.4 * delta)
		vel += Vector2(sin(time + m["pulse"]), cos(time * 0.7 + m["pulse"])) * 6.0 * delta
		pos += vel * delta
		if pos.x < -30.0:
			pos.x = 1310.0
		elif pos.x > 1310.0:
			pos.x = -30.0
		if pos.y < -30.0:
			pos.y = 750.0
		elif pos.y > 760.0:
			pos.y = -20.0
		m["pos"] = pos
		m["vel"] = vel
	queue_redraw()


func _draw() -> void:
	var time: float = Time.get_ticks_msec() * 0.001
	for m in _motes:
		var pos: Vector2 = m["pos"]
		var col: Color = m["color"]
		var size: float = m["size"]
		var pulse: float = 0.75 + 0.25 * sin(time * m["pulse_spd"] + m["pulse"])
		var s := size * pulse
		draw_circle(pos, s * 3.2, Color(col.r, col.g, col.b, col.a * 0.18))
		draw_circle(pos, s, col)
