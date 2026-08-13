class_name CloudShadows
extends Node2D

## Procedural drifting cloud shadows that slide across the battlefield.

@export var wind_velocity: Vector2 = Vector2(28.0, 9.0)
@export var cloud_count: int = 7
@export var shadow_color: Color = Color(0.01, 0.02, 0.03, 0.32)

var _clouds: Array[Dictionary] = []


func _ready() -> void:
	z_index = 8
	var rng := RandomNumberGenerator.new()
	rng.seed = 1337

	for i in cloud_count:
		var pos := Vector2(rng.randf_range(-200, 1480), rng.randf_range(-150, 870))
		var scale_val := rng.randf_range(1.0, 2.2)
		var speed_mul := rng.randf_range(0.8, 1.25)
		var cloud_node := Node2D.new()
		cloud_node.position = pos
		add_child(cloud_node)

		# Build fluffy overlapping blob cluster
		var blob_count := rng.randi_range(4, 7)
		for b in blob_count:
			var poly := Polygon2D.new()
			var rx := rng.randf_range(50, 110) * scale_val
			var ry := rng.randf_range(35, 75) * scale_val
			var offset_pos := Vector2(rng.randf_range(-70, 70) * scale_val, rng.randf_range(-40, 40) * scale_val)
			var pts := PackedVector2Array()
			var segments := 16
			for s in segments:
				var a := TAU * float(s) / float(segments)
				pts.append(offset_pos + Vector2(cos(a) * rx, sin(a) * ry))
			poly.polygon = pts
			poly.color = shadow_color
			cloud_node.add_child(poly)

		_clouds.append({
			"node": cloud_node,
			"speed": speed_mul,
			"wobble_seed": rng.randf_range(0.0, 100.0)
		})


func _process(delta: float) -> void:
	var time: float = Time.get_ticks_msec() * 0.001
	for c in _clouds:
		var node: Node2D = c["node"]
		var speed: float = c["speed"]
		var seed_val: float = c["wobble_seed"]
		node.position += wind_velocity * (speed * delta)
		node.position.y += sin(time * 0.8 + seed_val) * (2.5 * delta)

		# Wrap around screen bounds
		if node.position.x > 1550.0:
			node.position.x = -350.0
			node.position.y = randf_range(-100.0, 780.0)
		elif node.position.y > 900.0:
			node.position.y = -200.0
