extends Node2D

## Mortar Tower: Heavy artillery fortress that fires arcing explosive shells with AoE splash damage.

const MortarProjScene := preload("res://scenes/towers/mortar_projectile.tscn")
const FeatTracker := preload("res://scripts/towers/feat_tracker.gd")
const EvolutionDef := preload("res://scripts/towers/evolution_def.gd")
const FeatDef := preload("res://scripts/towers/feat_def.gd")
const UnitVisuals := preload("res://scripts/visual/unit_visuals.gd")
const ImpactVFX := preload("res://scripts/systems/impact_vfx.gd")

@export var tower_id: StringName = &"mortar"
@export var display_name: String = "Mortar"
@export var damage: float = 26.0
@export var splash_radius: float = 75.0
@export var attack_range: float = 210.0
@export var fire_interval: float = 1.6

var feats: FeatTracker
var evolution_options: Array[EvolutionDef] = []
var applied_evolutions: Array[StringName] = []

var _cooldown: float = 0.0
var _kills: int = 0
var _shots_hit: int = 0
var _multikills: int = 0
var _total_splash: float = 0.0

var _visual_root: Node2D
var _body: Polygon2D
var _grate: Polygon2D
var _barrel: Node2D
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
	tw.tween_property(_visual_root, "scale", Vector2(1.18, 0.85), 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(_visual_root, "position:y", 0.0, 0.22).set_ease(Tween.EASE_OUT)
	tw.chain().tween_property(_visual_root, "scale", Vector2.ONE, 0.18).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_ELASTIC)


func _process(delta: float) -> void:
	_pulse += delta
	if _grate:
		_grate.modulate = Color(1.0, 1.0, 1.0, 0.7 + 0.3 * sin(_pulse * 4.0))
	if _aura:
		_aura.modulate.a = 0.35 + 0.2 * sin(_pulse * 2.5)

	var target := _find_target()
	if target != null and _barrel != null:
		var target_angle := (target.global_position - global_position).angle()
		_barrel.rotation = lerp_angle(_barrel.rotation, target_angle, delta * 8.0)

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
	if global_position.distance_to(world_pos) <= 26.0:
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
	fire_interval = maxf(0.2, fire_interval / evo.fire_rate_mul)
	applied_evolutions.append(evo.id)

	if evo.id == &"inferno":
		splash_radius = 115.0
	elif evo.id == &"cataclysm":
		splash_radius = 90.0

	if _grate:
		_grate.color = evo.body_color

	_rebuild_range_visual()

	ImpactVFX.spawn_evolution(get_parent(), global_position, evo.projectile_color)
	GameState.shake_camera(5.5)
	if _visual_root:
		var tw := create_tween()
		tw.tween_property(_visual_root, "scale", Vector2(1.35, 1.35), 0.15).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(_visual_root, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_ELASTIC)
	return true


func register_kill(enemy: Node) -> void:
	_kills += 1
	feats.add_progress(&"kills_15", 1.0)
	if enemy and enemy.get("is_elite"):
		feats.add_progress(&"boss_crusher", 1.0)


func register_splash_hit(enemy_count: int, total_damage: float) -> void:
	_shots_hit += 1
	_total_splash += total_damage
	feats.add_progress(&"splash_damage_300", total_damage)
	if enemy_count >= 3:
		_multikills += 1
		feats.add_progress(&"multikill_2", 1.0)


func report_wave_kill_share(share: float) -> void:
	if share >= 0.35:
		feats.add_progress(&"wave_dominance", 1.0)


func _on_feat_unlocked(feat_id: StringName) -> void:
	GameState.notify_feat_completed(self, feat_id)


func _fire_at(target: Node2D) -> void:
	# Heavy barrel recoil & muzzle flash
	if _barrel:
		var recoil_dir := Vector2(-cos(_barrel.rotation), -sin(_barrel.rotation)) * 8.0
		var tw := create_tween()
		_barrel.position = recoil_dir
		tw.tween_property(_barrel, "position", Vector2.ZERO, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	ImpactVFX.spawn(get_parent(), global_position + Vector2(0, -10), Color(1.5, 0.7, 0.2), 10)
	GameState.shake_camera(2.5)

	# Predict lead position of walking enemy target for satisfying artillery strikes
	var predicted_pos := target.global_position
	if target is PathFollow2D:
		var enemy_speed: float = target.get("move_speed") if "move_speed" in target else 80.0
		var slow: float = target.get("slow_factor") if "slow_factor" in target else 1.0
		var lead_dist := enemy_speed * slow * 0.45
		predicted_pos += (target.global_transform.x.normalized() * lead_dist)

	var proj: Node2D = MortarProjScene.instantiate()
	proj.setup(global_position + Vector2(0, -10), predicted_pos, damage, splash_radius, self)
	get_tree().current_scene.add_child(proj)


func _find_target() -> Node2D:
	# Find dense cluster or lead enemy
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
	list.append(_feat(&"kills_15", "Blast Pioneer", "Score 15 kills with explosions.", 15))
	list.append(_feat(&"multikill_2", "Cluster Detonation", "Hit 3+ enemies in a single shot (2 times).", 2))
	list.append(_feat(&"splash_damage_300", "Demolitionist", "Deal 300 total splash damage.", 300))
	list.append(_feat(&"wave_dominance", "Siege Dominance", "Get ≥35% of kills in a wave.", 1))
	return list


func _default_evolutions() -> Array[EvolutionDef]:
	var a := EvolutionDef.new()
	a.id = &"inferno"
	a.title = "Inferno Mortar"
	a.description = "+55% splash radius (115px) & lingering burning fire."
	a.damage_mul = 1.3
	a.range_mul = 1.1
	a.fire_rate_mul = 1.0
	a.body_color = Color(1.5, 0.4, 0.1)
	a.projectile_color = Color(1.6, 0.5, 0.15)

	var b := EvolutionDef.new()
	b.id = &"cataclysm"
	b.title = "Cataclysm Siege"
	b.description = "+110% devastating direct & splash damage."
	b.damage_mul = 2.1
	b.range_mul = 1.2
	b.fire_rate_mul = 0.75
	b.body_color = Color(1.1, 0.25, 0.4)
	b.projectile_color = Color(1.8, 0.4, 0.3)

	var c := EvolutionDef.new()
	c.id = &"cluster"
	c.title = "Cluster Battery"
	c.description = "Faster reload & splits into 3 sub-explosions on impact."
	c.damage_mul = 1.05
	c.range_mul = 1.15
	c.fire_rate_mul = 1.45
	c.body_color = Color(1.3, 0.9, 0.25)
	c.projectile_color = Color(1.4, 1.1, 0.35)

	return [a, b, c]


func _feat(id: StringName, title: String, desc: String, target: float) -> FeatDef:
	var f := FeatDef.new()
	f.id = id
	f.title = title
	f.description = desc
	f.target_value = target
	return f


func _build_visuals() -> void:
	var parts := UnitVisuals.build_mortar(self)
	_visual_root = parts["root"]
	_body = parts["body"]
	_grate = parts["grate"]
	_barrel = parts["barrel"]
	_aura = parts["aura"]
	_range_visual = UnitVisuals.make_range_ring(
		self,
		attack_range,
		Color(1.3, 0.5, 0.15, 0.55)
	)
	_rebuild_range_visual()


func _rebuild_range_visual() -> void:
	UnitVisuals.rebuild_range_ring(_range_visual, attack_range)
