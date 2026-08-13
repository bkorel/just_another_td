class_name ImpactVFX
extends CPUParticles2D

## One-shot impact, explosion, frost, build, and evolution visual effects.


func _ready() -> void:
	emitting = true
	await get_tree().create_timer(lifetime + 0.15).timeout
	queue_free()


static func spawn(parent: Node, pos: Vector2, color: Color = Color(1.0, 0.9, 0.5), count: int = 12) -> void:
	if parent == null:
		return
	var scene := preload("res://scenes/vfx/impact_vfx.tscn")
	var vfx: CPUParticles2D = scene.instantiate()
	vfx.global_position = pos
	vfx.color = color
	vfx.amount = maxi(count, 1)
	parent.add_child(vfx)


static func spawn_frost(parent: Node, pos: Vector2, count: int = 16) -> void:
	if parent == null:
		return
	var vfx := CPUParticles2D.new()
	vfx.global_position = pos
	vfx.amount = count
	vfx.lifetime = 0.55
	vfx.one_shot = true
	vfx.explosiveness = 0.94
	vfx.spread = 180.0
	vfx.gravity = Vector2(0, 15)
	vfx.initial_velocity_min = 40.0
	vfx.initial_velocity_max = 110.0
	vfx.scale_amount_min = 2.0
	vfx.scale_amount_max = 4.5
	vfx.color = Color(VisualTheme.FROST.r, VisualTheme.FROST.g, VisualTheme.FROST.b, 0.95)
	vfx.z_index = 45
	vfx.set_script(preload("res://scripts/systems/impact_vfx.gd"))
	parent.add_child(vfx)


static func spawn_explosion(parent: Node, pos: Vector2, radius: float = 70.0) -> void:
	if parent == null:
		return
	# Shockwave ring
	var shock := Line2D.new()
	shock.global_position = pos
	shock.z_index = 46
	shock.width = 4.0
	shock.default_color = Color(1.4, 0.65, 0.2, 0.9)
	shock.closed = true
	var pts := PackedVector2Array()
	for i in 24:
		var a := TAU * float(i) / 24.0
		pts.append(Vector2(cos(a), sin(a)) * 10.0)
	shock.points = pts
	parent.add_child(shock)

	var tw := shock.create_tween().set_parallel(true)
	tw.tween_property(shock, "scale", Vector2(radius / 10.0, radius / 10.0), 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(shock, "modulate:a", 0.0, 0.3)
	tw.chain().tween_callback(shock.queue_free)

	# Fire & Smoke particles
	var vfx := CPUParticles2D.new()
	vfx.global_position = pos
	vfx.amount = 26
	vfx.lifetime = 0.65
	vfx.one_shot = true
	vfx.explosiveness = 0.92
	vfx.spread = 180.0
	vfx.gravity = Vector2(0, -20)
	vfx.initial_velocity_min = 60.0
	vfx.initial_velocity_max = 160.0
	vfx.scale_amount_min = 3.0
	vfx.scale_amount_max = 7.0
	vfx.color = Color(1.4, 0.5, 0.15)
	vfx.z_index = 47
	vfx.set_script(preload("res://scripts/systems/impact_vfx.gd"))
	parent.add_child(vfx)


static func spawn_build_poof(parent: Node, pos: Vector2) -> void:
	if parent == null:
		return
	var vfx := CPUParticles2D.new()
	vfx.global_position = pos
	vfx.amount = 18
	vfx.lifetime = 0.5
	vfx.one_shot = true
	vfx.explosiveness = 0.9
	vfx.spread = 180.0
	vfx.gravity = Vector2(0, -10)
	vfx.initial_velocity_min = 25.0
	vfx.initial_velocity_max = 85.0
	vfx.scale_amount_min = 2.0
	vfx.scale_amount_max = 5.0
	vfx.color = Color(VisualTheme.EMBER.r, VisualTheme.EMBER.g, VisualTheme.EMBER.b, 0.8)
	vfx.z_index = 60
	vfx.set_script(preload("res://scripts/systems/impact_vfx.gd"))
	parent.add_child(vfx)


static func spawn_evolution(parent: Node, pos: Vector2, color: Color = Color(1.3, 0.9, 0.3)) -> void:
	if parent == null:
		return
	# Expanding holy/magic shockwave ring
	var shock := Line2D.new()
	shock.global_position = pos
	shock.z_index = 65
	shock.width = 5.0
	shock.default_color = color
	shock.closed = true
	var pts := PackedVector2Array()
	for i in 32:
		var a := TAU * float(i) / 32.0
		pts.append(Vector2(cos(a), sin(a)) * 12.0)
	shock.points = pts
	parent.add_child(shock)

	var tw := shock.create_tween().set_parallel(true)
	tw.tween_property(shock, "scale", Vector2(6.5, 6.5), 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(shock, "modulate:a", 0.0, 0.55)
	tw.chain().tween_callback(shock.queue_free)

	# Ascending magic motes fountain
	var vfx := CPUParticles2D.new()
	vfx.global_position = pos
	vfx.amount = 32
	vfx.lifetime = 0.9
	vfx.one_shot = true
	vfx.explosiveness = 0.85
	vfx.direction = Vector2(0, -1)
	vfx.spread = 60.0
	vfx.gravity = Vector2(0, -40)
	vfx.initial_velocity_min = 70.0
	vfx.initial_velocity_max = 180.0
	vfx.scale_amount_min = 2.5
	vfx.scale_amount_max = 5.5
	vfx.color = color
	vfx.z_index = 66
	vfx.set_script(preload("res://scripts/systems/impact_vfx.gd"))
	parent.add_child(vfx)
