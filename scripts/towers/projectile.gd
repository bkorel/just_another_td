extends Node2D

## Homing-ish projectile with trailing visual effects, impact particles, and status application.

const ImpactVFXScene = preload("res://scenes/vfx/impact_vfx.tscn")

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
var _max_trail_points: int = 10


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

	if dist <= step or dist < 8.0:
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

		ImpactVFXScene.spawn(get_parent(), global_position, _color, 12)

		if damage > 25.0:
			GameState.shake_camera(3.0)

	queue_free()


func _explode_and_free() -> void:
	ImpactVFXScene.spawn(get_parent(), global_position, _color * 0.7, 6)
	queue_free()


func _update_trail() -> void:
	if _trail == null:
		return
	_trail.add_point(global_position)
	if _trail.get_point_count() > _max_trail_points:
		_trail.remove_point(0)
	_trail.default_color = Color(_color.r, _color.g, _color.b, 0.65)


func _build_visuals() -> void:
	_trail = Line2D.new()
	_trail.width = 4.0 if is_frost else 3.2
	_trail.default_color = Color(_color.r, _color.g, _color.b, 0.7)
	_trail.top_level = true
	_trail.z_index = 40
	_trail.begin_cap_mode = Line2D.LINE_CAP_ROUND
	_trail.end_cap_mode = Line2D.LINE_CAP_ROUND
	add_child(_trail)

	_body = Polygon2D.new()
	if is_frost:
		_body.polygon = PackedVector2Array([
			Vector2(0, -5), Vector2(11, 0), Vector2(0, 5), Vector2(-5, 0)
		])
	else:
		_body.polygon = PackedVector2Array([
			Vector2(12, 0), Vector2(-4, -3.5), Vector2(-1, 0), Vector2(-4, 3.5)
		])
	_body.color = _color
	_body.z_index = 41
	add_child(_body)

	var glow := Polygon2D.new()
	glow.polygon = _body.polygon
	glow.color = Color(_color.r, _color.g, _color.b, 0.25)
	glow.scale = Vector2(1.7, 1.7)
	glow.z_index = 40
	add_child(glow)
