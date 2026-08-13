class_name GrassField
extends Node2D

## Dense swaying grass tufts that part away from the cursor.

@export var tuft_count: int = 95
@export var wind_speed: float = 2.2
@export var wind_strength: float = 16.0
@export var biome: int = 1

var _tufts: Array[Dictionary] = []


func configure(p_biome: int) -> void:
	biome = p_biome


func _ready() -> void:
	z_as_relative = false
	z_index = -3
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242 + biome * 17

	for i in tuft_count:
		var pos := Vector2(rng.randf_range(18, 1262), rng.randf_range(24, 700))
		var blades: Array[Dictionary] = []
		var blade_n := rng.randi_range(4, 8)
		for b in blade_n:
			var h := rng.randf_range(16.0, 36.0)
			var w := rng.randf_range(2.4, 4.6)
			var ox := rng.randf_range(-7.0, 7.0)
			var base_color: Color
			var tip_color: Color
			if biome == 2:
				base_color = Color(0.42, 0.18, 0.12).lightened(rng.randf_range(0.0, 0.18))
				tip_color = Color(0.95, 0.42, 0.16).lightened(rng.randf_range(0.0, 0.2))
			else:
				match rng.randi_range(0, 2):
					0:
						base_color = Color(0.18, 0.42, 0.24)
						tip_color = Color(0.48, 0.82, 0.38)
					1:
						base_color = Color(0.14, 0.36, 0.22)
						tip_color = Color(0.38, 0.72, 0.34)
					_:
						base_color = Color(0.22, 0.50, 0.28)
						tip_color = Color(0.62, 0.92, 0.42)
			blades.append({
				"ox": ox,
				"h": h,
				"w": w,
				"lean": rng.randf_range(-0.35, 0.35),
				"color": base_color,
				"tip": tip_color,
				"phase": rng.randf_range(0.0, TAU),
				"sens": rng.randf_range(0.75, 1.35),
			})
		var flower := rng.randf() < 0.22
		var flower_col := VisualTheme.EMBER if rng.randf() < 0.55 else (VisualTheme.FROST if biome != 2 else Color(1.4, 0.55, 0.2))
		_tufts.append({
			"pos": pos,
			"blades": blades,
			"flower": flower,
			"flower_color": flower_col,
		})


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var time: float = Time.get_ticks_msec() * 0.001
	var mouse := get_global_mouse_position()

	for tuft in _tufts:
		var pos: Vector2 = tuft["pos"]
		var to_mouse := pos - mouse
		var dist := to_mouse.length()
		var push := Vector2.ZERO
		if dist < 100.0 and dist > 0.01:
			push = to_mouse.normalized() * ((100.0 - dist) / 100.0) * 26.0

		var blades: Array = tuft["blades"]
		var tallest := pos
		var tallest_h := 0.0
		for b in blades:
			var h: float = b["h"]
			var w: float = b["w"]
			var phase: float = b["phase"]
			var sens: float = b["sens"]
			var lean: float = b["lean"]
			var ox: float = b["ox"]
			var base := pos + Vector2(ox, 0)
			var wave: float = sin(time * wind_speed + pos.x * 0.01 + pos.y * 0.006 + phase)
			var sway: float = (wave * wind_strength + lean * 12.0) * sens + push.x
			var tip := base + Vector2(sway, -h + push.y * 0.25)
			if h > tallest_h:
				tallest_h = h
				tallest = tip
			var pts := PackedVector2Array([
				base + Vector2(-w * 0.5, 0),
				tip,
				base + Vector2(w * 0.5, 0),
			])
			draw_polygon(pts, PackedColorArray([b["color"], b["tip"], b["color"]]))

		if tuft["flower"]:
			var fcol: Color = tuft["flower_color"]
			draw_circle(tallest + Vector2(0, -2), 5.5, Color(fcol.r, fcol.g, fcol.b, 0.28))
			draw_circle(tallest + Vector2(0, -2), 2.6, fcol)
