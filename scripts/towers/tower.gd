extends Node2D

## Archer tower: aims at targets, shoots ember arrows with particles, tracks feats, applies evolutions.

const ProjectileScene := preload("res://scenes/towers/projectile.tscn")
const FeatTracker := preload("res://scripts/towers/feat_tracker.gd")
const EvolutionDef := preload("res://scripts/towers/evolution_def.gd")
const FeatDef := preload("res://scripts/towers/feat_def.gd")
const UnitVisuals := preload("res://scripts/visual/unit_visuals.gd")
const ImpactVFX := preload("res://scripts/systems/impact_vfx.gd")

@export var tower_id: StringName = &"archer"
@export var display_name: String = "Archer"
@export var damage: float = 12.0
@export var attack_range: float = 160.0
@export var fire_interval: float = 0.7
@export var projectile_speed: float = 420.0

var feats: FeatTracker
var evolution_options: Array[EvolutionDef] = []
var applied_evolutions: Array[StringName] = []

var _cooldown: float = 0.0
var _kills: int = 0
var _shots_hit: int = 0
var _visual_root: Node2D
var _body: Polygon2D
var _accent: Polygon2D
var _bow: Node2D
var _aura: Line2D
var _range_visual: Line2D
var _selected: bool = false
var _pulse: float = 0.0

signal clicked(tower: Node2D)


func _ready() -> void:
	add_to_group("towers")
	_build_visuals()
	feats = FeatTracker.new()
	feats.setup(_default_feats())
	evolution_options = _default_evolutions()
	feats.feat_unlocked.connect(_on_feat_unlocked)
	_play_build_animation()


func _play_build_animation() -> void:
	if _visual_root == null:
		return
	_visual_root.scale = Vector2(0.2, 0.2)
	_visual_root.position.y = 12.0
	ImpactVFX.spawn_build_poof(get_parent(), global_position + Vector2(0, 14))

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(_visual_root, "scale", Vector2(1.15, 0.88), 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(_visual_root, "position:y", 0.0, 0.22).set_ease(Tween.EASE_OUT)
	tw.chain().tween_property(_visual_root, "scale", Vector2.ONE, 0.18).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_ELASTIC)


func _process(delta: float) -> void:
	_pulse += delta
	if _accent:
		_accent.modulate = Color(1.0, 1.0, 1.0, 0.75 + 0.25 * sin(_pulse * 3.5))
	if _aura:
		_aura.modulate.a = 0.35 + 0.18 * sin(_pulse * 2.0)

	var target := _find_target()
	if target != null and _bow != null:
		var target_angle := (target.global_position - global_position).angle()
		_bow.rotation = lerp_angle(_bow.rotation, target_angle, delta * 12.0)

	if GameState.phase != GameState.Phase.WAVE and GameState.phase != GameState.Phase.BUILD:
		return
	_cooldown = maxf(_cooldown - delta, 0.0)
	if _cooldown > 0.0:
		return
	if target == null:
		return
	_fire_at(target)
	_cooldown = fire_interval


func try_select_at(world_pos: Vector2) -> bool:
	if global_position.distance_to(world_pos) <= 24.0:
		set_selected(true)
		clicked.emit(self)
		return true
	return false


func set_selected(value: bool) -> void:
	_selected = value
	if _range_visual:
		_range_visual.visible = value


func has_pending_evolution() -> bool:
	return feats != null and feats.has_pending_evolution()


func get_feat_snapshot() -> Array[Dictionary]:
	return feats.get_snapshot() if feats else []


func apply_evolution(evo: EvolutionDef) -> bool:
	if evo == null or not feats.consume_evolution_point():
		return false
	damage *= evo.damage_mul
	attack_range *= evo.range_mul
	fire_interval = maxf(0.15, fire_interval / evo.fire_rate_mul)
	applied_evolutions.append(evo.id)

	if _accent:
		_accent.color = evo.body_color
	elif _body:
		_body.color = evo.body_color

	_rebuild_range_visual()

	# Grand evolution VFX & scale punch
	ImpactVFX.spawn_evolution(get_parent(), global_position, evo.projectile_color)
	GameState.shake_camera(4.5)
	if _visual_root:
		var tw := create_tween()
		tw.tween_property(_visual_root, "scale", Vector2(1.3, 1.3), 0.15).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(_visual_root, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_ELASTIC)
	return true


func register_kill(enemy: Node) -> void:
	_kills += 1
	feats.add_progress(&"kills_10", 1.0)
	feats.add_progress(&"kills_25", 1.0)
	if enemy and enemy.get("is_elite"):
		feats.add_progress(&"elite_executions", 1.0)


func register_hit() -> void:
	_shots_hit += 1
	feats.add_progress(&"hits_20", 1.0)


func report_wave_kill_share(share: float) -> void:
	if share >= 0.35:
		feats.add_progress(&"wave_dominance", 1.0)


func _on_feat_unlocked(feat_id: StringName) -> void:
	GameState.notify_feat_completed(self, feat_id)


func _fire_at(target: Node2D) -> void:
	if _bow:
		# Recoil bow kick
		var tw := create_tween()
		_bow.scale = Vector2(0.7, 1.3)
		tw.tween_property(_bow, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_BACK)
	elif _body:
		var tw := create_tween()
		_body.scale = Vector2(1.2, 0.85)
		tw.tween_property(_body, "scale", Vector2.ONE, 0.18)

	var proj: Node2D = ProjectileScene.instantiate()
	proj.global_position = global_position + Vector2(0, -6)
	proj.setup(target, damage, projectile_speed, self, false)
	get_tree().current_scene.add_child(proj)


func _find_target() -> Node2D:
	var best: Node2D = null
	var best_progress := -1.0
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy) or enemy.is_queued_for_deletion():
			continue
		if global_position.distance_to(enemy.global_position) > attack_range:
			continue
		var prog: float = 0.0
		if enemy is PathFollow2D:
			prog = (enemy as PathFollow2D).progress
		if prog > best_progress:
			best_progress = prog
			best = enemy
	return best


func _default_feats() -> Array[FeatDef]:
	var list: Array[FeatDef] = []
	list.append(_feat(&"kills_10", "First Bloodbath", "Score 10 kills.", 10))
	list.append(_feat(&"kills_25", "Veteran", "Score 25 kills.", 25))
	list.append(_feat(&"hits_20", "Steady Hand", "Land 20 hits.", 20))
	list.append(_feat(&"wave_dominance", "Wave Claim", "Get ≥35% of tower kills in a wave.", 1))
	list.append(_feat(&"elite_executions", "Executioner", "Finish 2 elites/bosses.", 2))
	return list


func _default_evolutions() -> Array[EvolutionDef]:
	var a := EvolutionDef.new()
	a.id = &"marksman"
	a.title = "Marksman"
	a.description = "+40% damage, sniper precision."
	a.damage_mul = 1.4
	a.range_mul = 0.95
	a.fire_rate_mul = 1.05
	a.body_color = Color(0.95, 0.55, 0.28)
	a.projectile_color = Color(1.3, 0.9, 0.4)

	var b := EvolutionDef.new()
	b.id = &"ballista"
	b.title = "Ballista"
	b.description = "Heavy piercing bolts with massive damage."
	b.damage_mul = 2.1
	b.range_mul = 1.15
	b.fire_rate_mul = 0.65
	b.body_color = Color(0.65, 0.42, 0.85)
	b.projectile_color = Color(1.1, 0.7, 1.4)

	var c := EvolutionDef.new()
	c.id = &"scouts_eye"
	c.title = "Scout's Eye"
	c.description = "Rapid fire & sweeping range."
	c.damage_mul = 0.95
	c.range_mul = 1.3
	c.fire_rate_mul = 1.45
	c.body_color = Color(0.35, 0.9, 0.65)
	c.projectile_color = Color(0.6, 1.3, 0.85)

	return [a, b, c]


func _feat(id: StringName, title: String, desc: String, target: float) -> FeatDef:
	var f := FeatDef.new()
	f.id = id
	f.title = title
	f.description = desc
	f.target_value = target
	return f


func _build_visuals() -> void:
	var parts := UnitVisuals.build_archer(self)
	_visual_root = parts["root"]
	_body = parts["body"]
	_accent = parts["accent"]
	_bow = parts["bow"]
	_aura = parts["aura"]
	_range_visual = UnitVisuals.make_range_ring(
		self,
		attack_range,
		Color(VisualTheme.EMBER.r, VisualTheme.EMBER.g, VisualTheme.EMBER.b, 0.5)
	)
	_rebuild_range_visual()


func _rebuild_range_visual() -> void:
	UnitVisuals.rebuild_range_ring(_range_visual, attack_range)
