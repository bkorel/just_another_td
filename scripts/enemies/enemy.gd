extends PathFollow2D

## Enemy unit walking along level path with type variants, slow status, and VFX.

signal died(enemy: Node, killer_tower: Node)
signal leaked(enemy: Node)

enum Type { BASIC, RUNNER, TANK, ELITE }

const ImpactVFXScene = preload("res://scenes/vfx/impact_vfx.tscn")
const FloatingTextScene = preload("res://scenes/vfx/floating_text.tscn")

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

var _bar_bg: Polygon2D
var _bar_fg: Polygon2D
var _body: Polygon2D
var _glow_ring: Line2D
var _base_color: Color = Color(0.7, 0.35, 0.4)


func _ready() -> void:
	hp = max_hp
	loop = false
	rotates = false
	add_to_group("enemies")
	_apply_type_stats()
	_build_visuals()
	_update_hp_bar()


func setup_type(p_type: Type, hp_mul: float = 1.0, speed_mul: float = 1.0) -> void:
	enemy_type = p_type
	is_elite = (p_type == Type.ELITE)
	_apply_type_stats()
	max_hp *= hp_mul
	move_speed *= speed_mul
	hp = max_hp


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

	var current_speed := move_speed * slow_factor
	progress += current_speed * delta

	if progress_ratio >= 1.0:
		leaked.emit(self)
		var dmg := 1 if not is_elite else 3
		GameState.damage_base(dmg)
		GameState.shake_camera(6.0)
		queue_free()


func apply_slow(factor: float, duration: float) -> void:
	slow_factor = minf(slow_factor, factor)
	slow_timer = maxf(slow_timer, duration)
	if _glow_ring:
		_glow_ring.visible = true
		_glow_ring.default_color = Color(VisualTheme.FROST.r, VisualTheme.FROST.g, VisualTheme.FROST.b, 0.75)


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

	# Hit Flash effect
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
	ImpactVFXScene.spawn(get_parent(), global_position, _base_color, 16)

	if is_elite:
		GameState.shake_camera(8.0)

	if last_hit_tower and last_hit_tower.has_method("register_kill"):
		last_hit_tower.register_kill(self)
	died.emit(self, last_hit_tower)
	queue_free()


func _trigger_hit_flash() -> void:
	if _body == null:
		return
	_body.modulate = Color(2.5, 2.5, 2.5) # Flash bright
	var tw := create_tween()
	tw.tween_property(_body, "modulate", Color.WHITE, 0.12)


func _build_visuals() -> void:
	var parts := UnitVisuals.build_enemy(self, int(enemy_type), _base_color)
	_body = parts["body"]

	_glow_ring = UnitVisuals.add_ring(
		self,
		16.0,
		Color(VisualTheme.FROST.r, VisualTheme.FROST.g, VisualTheme.FROST.b, 0.7),
		2.0,
		8
	)
	_glow_ring.visible = false

	_bar_bg = UnitVisuals.add_poly(self, PackedVector2Array([
		Vector2(-14, -24), Vector2(14, -24), Vector2(14, -19), Vector2(-14, -19)
	]), Color(0.08, 0.1, 0.1, 0.85), 20)

	_bar_fg = Polygon2D.new()
	_bar_fg.color = VisualTheme.SUCCESS
	_bar_fg.z_index = 21
	add_child(_bar_fg)


func _update_hp_bar() -> void:
	if _bar_fg == null:
		return
	var ratio := clampf(hp / max_hp, 0.0, 1.0)
	var w := 28.0 * ratio
	_bar_fg.polygon = PackedVector2Array([
		Vector2(-14, -24), Vector2(-14 + w, -24), Vector2(-14 + w, -19), Vector2(-14, -19)
	])
	_bar_fg.color = VisualTheme.SUCCESS.lerp(VisualTheme.HP_ROSE, 1.0 - ratio)
