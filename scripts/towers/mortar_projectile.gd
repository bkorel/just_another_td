extends Node2D

## Ballistic arcing mortar shell that explodes on landing, dealing AoE damage.

const ImpactVFX := preload("res://scripts/systems/impact_vfx.gd")

var start_pos: Vector2
var target_pos: Vector2
var damage: float = 26.0
var splash_radius: float = 75.0
var flight_duration: float = 0.65
var source_tower: Node = null
var is_napalm: bool = false
var is_cluster: bool = false

var _time_elapsed: float = 0.0
var _trail: Line2D
var _shadow: Polygon2D
var _particles: CPUParticles2D
var _peak_height: float = 85.0
var _color: Color = Color(1.4, 0.6, 0.15)


func setup(p_start: Vector2, p_target: Vector2, p_damage: float, p_radius: float, p_source: Node) -> void:
	start_pos = p_start
	target_pos = p_target
	damage = p_damage
	splash_radius = p_radius
	source_tower = p_source
	global_position = p_start

	if source_tower and "applied_evolutions" in source_tower:
		if source_tower.applied_evolutions.has(&"inferno"):
			is_napalm = true
			_color = Color(1.5, 0.35, 0.1)
		elif source_tower.applied_evolutions.has(&"cluster"):
			is_cluster = true
			_color = Color(1.2, 0.9, 0.3)
		elif source_tower.applied_evolutions.has(&"cataclysm"):
			_color = Color(1.6, 0.45, 0.2)


func _ready() -> void:
	_build_visuals()


func _process(delta: float) -> void:
	_time_elapsed += delta
	var t := clampf(_time_elapsed / flight_duration, 0.0, 1.0)

	# Ground position along flight line
	var ground_curr := start_pos.lerp(target_pos, t)

	# Parabolic arc height
	var arc_y := -4.0 * _peak_height * t * (1.0 - t)
	global_position = ground_curr + Vector2(0, arc_y)

	if _shadow:
		_shadow.global_position = ground_curr
		_shadow.scale = Vector2.ONE * lerpf(0.5, 1.2, t)

	if _trail:
		_trail.add_point(global_position)
		if _trail.get_point_count() > 10:
			_trail.remove_point(0)

	if t >= 1.0:
		_detonate()


func _detonate() -> void:
	var det_pos := target_pos
	ImpactVFX.spawn_explosion(get_parent(), det_pos, splash_radius)
	GameState.shake_camera(6.5 if not is_napalm else 8.0)

	# Deal AoE damage to all enemies within splash radius
	var enemies_hit := 0
	var total_splash_dealt := 0.0

	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy) or enemy.is_queued_for_deletion():
			continue
		var dist: float = det_pos.distance_to(enemy.global_position)
		if dist <= splash_radius:
			enemies_hit += 1
			# Falloff: 100% damage in inner half, down to 60% at perimeter
			var falloff := lerpf(1.0, 0.6, dist / splash_radius)
			var dmg := damage * falloff
			total_splash_dealt += dmg

			if enemy.has_method("apply_damage"):
				enemy.apply_damage(dmg, source_tower)

			if is_napalm and enemy.has_method("apply_slow"):
				# Napalm leaves fiery slowing burn
				enemy.apply_slow(0.7, 2.0)

	if source_tower and source_tower.has_method("register_splash_hit"):
		source_tower.register_splash_hit(enemies_hit, total_splash_dealt)

	if is_cluster:
		_spawn_cluster_shrapnel(det_pos)

	queue_free()


func _spawn_cluster_shrapnel(center: Vector2) -> void:
	for i in 3:
		var angle := randf_range(0.0, TAU)
		var offset_pos := center + Vector2(cos(angle), sin(angle)) * randf_range(30.0, 55.0)
		ImpactVFX.spawn_explosion(get_parent(), offset_pos, 35.0)
		for enemy in get_tree().get_nodes_in_group("enemies"):
			if is_instance_valid(enemy) and not enemy.is_queued_for_deletion():
				if offset_pos.distance_to(enemy.global_position) <= 40.0:
					if enemy.has_method("apply_damage"):
						enemy.apply_damage(damage * 0.45, source_tower)


func _build_visuals() -> void:
	# Ground shadow
	_shadow = Polygon2D.new()
	var spts := PackedVector2Array()
	for i in 12:
		var a := TAU * float(i) / 12.0
		spts.append(Vector2(cos(a) * 8.0, sin(a) * 4.0))
	_shadow.polygon = spts
	_shadow.color = Color(0, 0, 0, 0.4)
	_shadow.top_level = true
	_shadow.z_index = 8
	add_child(_shadow)

	# Smoke/ember trail
	_trail = Line2D.new()
	_trail.width = 4.0
	_trail.default_color = Color(1.2, 0.5, 0.15, 0.75)
	_trail.top_level = true
	_trail.z_index = 42
	_trail.begin_cap_mode = Line2D.LINE_CAP_ROUND
	_trail.end_cap_mode = Line2D.LINE_CAP_ROUND
	add_child(_trail)

	# Trailing ember sparks
	_particles = CPUParticles2D.new()
	_particles.amount = 14
	_particles.lifetime = 0.4
	_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	_particles.emission_sphere_radius = 4.0
	_particles.gravity = Vector2(0, 15)
	_particles.initial_velocity_min = 10.0
	_particles.initial_velocity_max = 30.0
	_particles.scale_amount_min = 2.0
	_particles.scale_amount_max = 4.0
	_particles.color = _color
	_particles.z_index = 43
	add_child(_particles)

	# Bomb Shell Body (glowing cannonball)
	var shell := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 16:
		var a := TAU * float(i) / 16.0
		pts.append(Vector2(cos(a), sin(a)) * 7.0)
	shell.polygon = pts
	shell.color = Color("221815")
	shell.z_index = 44
	add_child(shell)

	# Fiery molten core
	var core := Polygon2D.new()
	var cpts := PackedVector2Array()
	for i in 10:
		var a := TAU * float(i) / 10.0
		cpts.append(Vector2(cos(a), sin(a)) * 4.0)
	core.polygon = cpts
	core.color = _color
	core.z_index = 45
	add_child(core)
