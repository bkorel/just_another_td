extends Node2D

## Homing projectile with trailing particles, snowflakes/sparks, impact VFX, and status application.

const ImpactVFX := preload("res://scripts/systems/impact_vfx.gd")

var target: Node2D
var damage: float = 10.0
var speed: float = 400.0
var source_tower: Node = null
var is_frost: bool = false
var slow_factor: float = 0.5
var slow_duration: float = 2.5
var _color: Color = Color(1.15, 0.9, 0.4)

var _trail: Line2D
var _body: Polygon2D
var _particles: CPUParticles2D
var _max_trail_points: int = 12


func setup(p_target: Node2D, p_damage: float, p_speed: float, p_source: Node, p_is_frost: bool = false) -> void:
	target = p_target
	damage = p_damage
	speed = p_speed
	source_tower = p_source
	is_frost = p_is_frost

	if is_frost:
		_color = VisualTheme.FROST_BRIGHT
	elif source_tower and "applied_evolutions" in source_tower and source_tower.applied_evolutions.size() > 0:
		if source_tower.applied_evolutions.has(&"ballista"):
			_color = Color(1.35, 0.55, 0.25)
		elif source_tower.applied_evolutions.has(&"marksman"):
			_color = Color(1.35, 1.05, 0.35)
		elif source_tower.applied_evolutions.has(&"scouts_eye"):
			_color = Color(0.45, 1.25, 0.75)
	else:
		_color = Color(1.15, 0.9, 0.4)


func _ready() -> void:
	_build_visuals()


func _process(delta: float) -> void:
	if not is_instance_valid(target) or target.is_queued_for_deletion():
		_explode_and_free()
		return

	var to_target := target.global_position - global_position
	var dist := to_target.length()
	var step := speed * delta

	_update_trail()

	if dist <= step or dist < 10.0:
		_hit_target()
		return

	global_position += to_target.normalized() * step
	rotation = to_target.angle()


func _hit_target() -> void:
	if is_instance_valid(target):
		if is_frost and target.has_method("apply_slow"):
			target.apply_slow(slow_factor, slow_duration)

		if target.has_method("apply_damage"):
			target.apply_damage(damage, source_tower)

		if is_frost:
			ImpactVFX.spawn_frost(get_parent(), global_position, 16)
		else:
			ImpactVFX.spawn(get_parent(), global_position, _color, 14)

		if damage > 25.0:
			GameState.shake_camera(3.0)

	queue_free()


func _explode_and_free() -> void:
	if is_frost:
		ImpactVFX.spawn_frost(get_parent(), global_position, 8)
	else:
		ImpactVFX.spawn(get_parent(), global_position, _color * 0.7, 6)
	queue_free()


func _update_trail() -> void:
	if _trail == null:
		return
	_trail.add_point(global_position)
	if _trail.get_point_count() > _max_trail_points:
		_trail.remove_point(0)
	_trail.default_color = Color(_color.r, _color.g, _color.b, 0.75)


func _build_visuals() -> void:
	# Ribbon trail
	_trail = Line2D.new()
	_trail.width = 4.5 if is_frost else 3.5
	_trail.default_color = Color(_color.r, _color.g, _color.b, 0.7)
	_trail.top_level = true
	_trail.z_index = 40
	_trail.begin_cap_mode = Line2D.LINE_CAP_ROUND
	_trail.end_cap_mode = Line2D.LINE_CAP_ROUND
	add_child(_trail)

	# Particle emitter for sparks / snowflakes
	_particles = CPUParticles2D.new()
	_particles.amount = 12 if is_frost else 8
	_particles.lifetime = 0.35
	_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	_particles.emission_sphere_radius = 4.0
	_particles.spread = 180.0
	_particles.gravity = Vector2(0, 10 if is_frost else -5)
	_particles.initial_velocity_min = 10.0
	_particles.initial_velocity_max = 30.0
	_particles.scale_amount_min = 1.8
	_particles.scale_amount_max = 3.6
	_particles.color = _color
	_particles.z_index = 41
	add_child(_particles)

	# Projectile core body
	_body = Polygon2D.new()
	if is_frost:
		_body.polygon = PackedVector2Array([
			Vector2(0, -6), Vector2(12, 0), Vector2(0, 6), Vector2(-6, 0)
		])
	else:
		_body.polygon = PackedVector2Array([
			Vector2(14, 0), Vector2(-4, -4), Vector2(-1, 0), Vector2(-4, 4)
		])
	_body.color = _color
	_body.z_index = 42
	add_child(_body)

	var glow := Polygon2D.new()
	glow.polygon = _body.polygon
	glow.color = Color(_color.r, _color.g, _color.b, 0.3)
	glow.scale = Vector2(1.8, 1.8)
	glow.z_index = 41
	add_child(glow)
