extends PathFollow2D

## Monster enemy walking along level path with type variants, procedural walk animation, slow status, and VFX.

signal died(enemy: Node, killer_tower: Node)
signal leaked(enemy: Node)

enum Type { BASIC, RUNNER, TANK, ELITE }

const ImpactVFX := preload("res://scripts/systems/impact_vfx.gd")
const FloatingTextScene = preload("res://scenes/vfx/floating_text.tscn")
const UnitVisuals := preload("res://scripts/visual/unit_visuals.gd")

@export var enemy_type: Type = Type.BASIC
@export var max_hp: float = 40.0
@export var move_speed: float = 80.0
@export var gold_reward: int = 8
@export var is_elite: bool = false

var hp: float = 40.0
var last_hit_tower: Node = null

# Status effects
var slow_factor: float = 1.0
var slow_timer: float = 0.0
var vulnerability_mul: float = 1.0

var _monster_root: Node2D
var _bar_bg: Polygon2D
var _bar_fg: Polygon2D
var _body: Polygon2D
var _glow_ring: Line2D
var _base_color: Color = Color(0.7, 0.35, 0.4)
var _eyes: Array[Polygon2D] = []
var _extra_parts: Dictionary = {}

var _anim_phase: float = 0.0
var _blink_timer: float = 2.0
var _frost_particles: CPUParticles2D
var _stats_applied: bool = false


func _ready() -> void:
	loop = false
	rotates = false
	add_to_group("enemies")
	if not _stats_applied:
		_apply_type_stats()
		hp = max_hp
	_build_visuals()
	_update_hp_bar()


func setup_type(p_type: Type, hp_mul: float = 1.0, speed_mul: float = 1.0) -> void:
	enemy_type = p_type
	is_elite = (p_type == Type.ELITE)
	_apply_type_stats()
	max_hp *= hp_mul
	move_speed *= speed_mul
	hp = max_hp
	_stats_applied = true
	if is_inside_tree() and _monster_root != null:
		_rebuild_visuals()


func _apply_type_stats() -> void:
	match enemy_type:
		Type.RUNNER:
			max_hp = 22.0
			move_speed = 135.0
			gold_reward = 10
			_base_color = VisualTheme.ENEMY_RUNNER
		Type.TANK:
			max_hp = 110.0
			move_speed = 50.0
			gold_reward = 18
			_base_color = VisualTheme.ENEMY_TANK
		Type.ELITE:
			max_hp = 220.0
			move_speed = 65.0
			gold_reward = 35
			is_elite = true
			_base_color = VisualTheme.ENEMY_ELITE
		_:
			max_hp = 40.0
			move_speed = 80.0
			gold_reward = 8
			_base_color = VisualTheme.ENEMY_BASIC


func _process(delta: float) -> void:
	if GameState.phase != GameState.Phase.WAVE:
		return

	# Handle status timers
	if slow_timer > 0.0:
		slow_timer -= delta
		if slow_timer <= 0.0:
			slow_factor = 1.0
			if _glow_ring:
				_glow_ring.visible = false
			if _frost_particles:
				_frost_particles.emitting = false

	var current_speed := move_speed * slow_factor
	progress += current_speed * delta

	_animate_monster(delta, current_speed)

	if progress_ratio >= 1.0:
		leaked.emit(self)
		var dmg := 1 if not is_elite else 3
		GameState.damage_base(dmg)
		GameState.shake_camera(6.0)
		queue_free()


func _animate_monster(delta: float, current_speed: float) -> void:
	if _monster_root == null:
		return

	_anim_phase += delta * (current_speed * 0.08)
	var face := _path_facing()

	match enemy_type:
		Type.RUNNER:
			var bob := sin(_anim_phase * 2.4) * 2.4
			var tilt := cos(_anim_phase * 2.4) * 0.12
			_monster_root.position.y = bob
			_monster_root.rotation = face + tilt
			_swing_limb("leg_l", sin(_anim_phase * 3.2) * 0.55)
			_swing_limb("leg_r", -sin(_anim_phase * 3.2) * 0.55)
			_swing_limb("tail", sin(_anim_phase * 3.4) * 0.35)
		Type.TANK:
			var step := sin(_anim_phase * 1.15)
			_monster_root.scale = Vector2(1.0 + absf(step) * 0.08, 1.0 - absf(step) * 0.07)
			_monster_root.position.y = -absf(step) * 3.0
			_monster_root.rotation = face
			_swing_limb("leg_l", sin(_anim_phase * 1.15) * 0.28)
			_swing_limb("leg_r", -sin(_anim_phase * 1.15) * 0.28)
			_swing_limb("arm_l", sin(_anim_phase * 1.15 + 0.4) * 0.2)
			_swing_limb("arm_r", -sin(_anim_phase * 1.15 + 0.4) * 0.2)
			if _extra_parts.has("core"):
				var core: Polygon2D = _extra_parts["core"]
				core.modulate.a = 0.65 + 0.35 * sin(_anim_phase * 3.2)
		Type.ELITE:
			var float_y := sin(_anim_phase * 1.4) * 5.0
			_monster_root.position.y = float_y
			_monster_root.rotation = face
			if _extra_parts.has("wings"):
				var wings: Polygon2D = _extra_parts["wings"]
				wings.scale = Vector2(1.0, 0.78 + 0.32 * sin(_anim_phase * 2.2))
			_swing_limb("tent_l", sin(_anim_phase * 2.0) * 0.25)
			_swing_limb("tent_r", -sin(_anim_phase * 2.0) * 0.25)
			if _extra_parts.has("crown"):
				var crown: Polygon2D = _extra_parts["crown"]
				crown.position.y = sin(_anim_phase * 2.4) * 2.0
			if _extra_parts.has("aura"):
				var aura: Line2D = _extra_parts["aura"]
				aura.modulate.a = 0.55 + 0.45 * sin(_anim_phase * 2.6)
		_:
			var waddle := sin(_anim_phase * 1.9) * 0.14
			var hop: float = -absf(sin(_anim_phase * 1.9)) * 3.4
			_monster_root.rotation = face + waddle
			_monster_root.position.y = hop
			_swing_limb("leg_l", sin(_anim_phase * 1.9) * 0.45)
			_swing_limb("leg_r", -sin(_anim_phase * 1.9) * 0.45)
			_swing_limb("arm_l", -sin(_anim_phase * 1.9) * 0.35)
			_swing_limb("arm_r", sin(_anim_phase * 1.9) * 0.35)

	_blink_timer -= delta
	if _blink_timer <= 0.0:
		_blink_timer = randf_range(2.5, 4.5)
		for eye in _eyes:
			if is_instance_valid(eye):
				eye.scale.y = 0.1
				var tw := create_tween()
				tw.tween_property(eye, "scale:y", 1.0, 0.12)


func _swing_limb(key: String, angle: float) -> void:
	if _extra_parts.has(key) and is_instance_valid(_extra_parts[key]):
		(_extra_parts[key] as Node2D).rotation = angle


func _path_facing() -> float:
	var p := get_parent()
	if p is Path2D:
		var curve: Curve2D = (p as Path2D).curve
		if curve:
			var xf := curve.sample_baked_with_rotation(progress)
			return xf.get_rotation()
	return 0.0


func apply_slow(factor: float, duration: float) -> void:
	slow_factor = minf(slow_factor, factor)
	slow_timer = maxf(slow_timer, duration)
	if _glow_ring:
		_glow_ring.visible = true
		_glow_ring.default_color = Color(VisualTheme.FROST.r, VisualTheme.FROST.g, VisualTheme.FROST.b, 0.75)
	if _frost_particles:
		_frost_particles.emitting = true


func apply_damage(amount: float, source_tower: Node = null) -> void:
	if hp <= 0.0:
		return
	last_hit_tower = source_tower

	var final_damage := amount * vulnerability_mul
	hp -= final_damage

	# Floating damage number
	var is_crit := final_damage > 25.0
	var text_color := VisualTheme.FROST if slow_timer > 0.0 else (VisualTheme.GOLD if is_crit else VisualTheme.TEXT_PRIMARY)
	_spawn_floating_text(final_damage, text_color, is_crit)

	# Hit Flash & squash recoil
	_trigger_hit_flash()

	_update_hp_bar()
	if source_tower and source_tower.has_method("register_hit"):
		source_tower.register_hit()

	if hp <= 0.0:
		_die()


func _spawn_floating_text(amount: float, color: Color, is_crit: bool) -> void:
	if FloatingTextScene == null or get_parent() == null:
		return
	var ft: Node2D = FloatingTextScene.instantiate()
	ft.global_position = global_position + Vector2(randf_range(-8, 8), randf_range(-8, 0))
	get_parent().add_child(ft)
	if ft.has_method("setup_damage"):
		ft.setup_damage(amount, color, is_crit)


func _die() -> void:
	GameState.add_gold(gold_reward)

	# Impact particles on death
	ImpactVFX.spawn(get_parent(), global_position, _base_color, 18)

	if is_elite:
		GameState.shake_camera(8.0)

	if last_hit_tower and last_hit_tower.has_method("register_kill"):
		last_hit_tower.register_kill(self)
	died.emit(self, last_hit_tower)
	queue_free()


func _trigger_hit_flash() -> void:
	if _body == null:
		return
	_body.modulate = Color(2.5, 2.5, 2.5)
	if _monster_root:
		_monster_root.scale = Vector2(1.2, 0.8)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_body, "modulate", Color.WHITE, 0.12)
	if _monster_root:
		tw.tween_property(_monster_root, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK)


func _rebuild_visuals() -> void:
	if _monster_root and is_instance_valid(_monster_root):
		_monster_root.queue_free()
	if _glow_ring and is_instance_valid(_glow_ring):
		_glow_ring.queue_free()
	if _frost_particles and is_instance_valid(_frost_particles):
		_frost_particles.queue_free()
	if _bar_bg and is_instance_valid(_bar_bg):
		_bar_bg.queue_free()
	if _bar_fg and is_instance_valid(_bar_fg):
		_bar_fg.queue_free()
	var drip := get_node_or_null("TypeAura")
	if drip:
		drip.queue_free()
	_build_visuals()
	_update_hp_bar()


func _build_visuals() -> void:
	var parts := UnitVisuals.build_enemy(self, int(enemy_type), _base_color)
	_monster_root = parts["root"]
	_body = parts["body"]
	_eyes = parts["eyes"]
	_extra_parts = parts["extra"]

	var bar_y := -30.0
	match enemy_type:
		Type.TANK: bar_y = -38.0
		Type.ELITE: bar_y = -44.0
		Type.RUNNER: bar_y = -26.0
		_: bar_y = -32.0

	_glow_ring = UnitVisuals.add_ring(
		self,
		20.0,
		Color(VisualTheme.FROST.r, VisualTheme.FROST.g, VisualTheme.FROST.b, 0.7),
		2.0,
		8
	)
	_glow_ring.visible = false

	_frost_particles = CPUParticles2D.new()
	_frost_particles.amount = 10
	_frost_particles.lifetime = 0.8
	_frost_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	_frost_particles.emission_sphere_radius = 12.0
	_frost_particles.direction = Vector2(0, -1)
	_frost_particles.spread = 180.0
	_frost_particles.gravity = Vector2(0, 10)
	_frost_particles.initial_velocity_min = 5.0
	_frost_particles.initial_velocity_max = 20.0
	_frost_particles.scale_amount_min = 1.5
	_frost_particles.scale_amount_max = 3.0
	_frost_particles.color = Color(VisualTheme.FROST.r, VisualTheme.FROST.g, VisualTheme.FROST.b, 0.8)
	_frost_particles.emitting = false
	_frost_particles.z_index = 25
	add_child(_frost_particles)

	var aura := CPUParticles2D.new()
	aura.name = "TypeAura"
	aura.amount = 8 if enemy_type != Type.ELITE else 16
	aura.lifetime = 0.9
	aura.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	aura.emission_sphere_radius = 14.0
	aura.direction = Vector2(0, -1)
	aura.spread = 80.0
	aura.gravity = Vector2(0, -8)
	aura.initial_velocity_min = 6.0
	aura.initial_velocity_max = 18.0
	aura.scale_amount_min = 1.2
	aura.scale_amount_max = 2.6
	aura.color = Color(_base_color.r, _base_color.g, _base_color.b, 0.55)
	aura.z_index = 12
	add_child(aura)

	_bar_bg = UnitVisuals.add_poly(self, PackedVector2Array([
		Vector2(-16, bar_y), Vector2(16, bar_y), Vector2(16, bar_y + 5), Vector2(-16, bar_y + 5)
	]), Color(0.08, 0.1, 0.1, 0.85), 20)
	_bar_bg.set_meta("bar_y", bar_y)

	_bar_fg = Polygon2D.new()
	_bar_fg.color = VisualTheme.SUCCESS
	_bar_fg.z_index = 21
	add_child(_bar_fg)


func _update_hp_bar() -> void:
	if _bar_fg == null:
		return
	var ratio := clampf(hp / max_hp, 0.0, 1.0)
	var bar_y := -32.0
	if _bar_bg and _bar_bg.has_meta("bar_y"):
		bar_y = float(_bar_bg.get_meta("bar_y"))
	var w := 32.0 * ratio
	_bar_fg.polygon = PackedVector2Array([
		Vector2(-16, bar_y), Vector2(-16 + w, bar_y), Vector2(-16 + w, bar_y + 5), Vector2(-16, bar_y + 5)
	])
	_bar_fg.color = VisualTheme.SUCCESS.lerp(VisualTheme.HP_ROSE, 1.0 - ratio)
