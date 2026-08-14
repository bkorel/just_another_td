extends Node2D

## Level controller: placement, selection, waves, HUD wiring, and multi-biome visuals.

const ArcherTowerScene := preload("res://scenes/towers/tower.tscn")
const FrostTowerScene := preload("res://scenes/towers/frost_tower.tscn")
const MortarTowerScene := preload("res://scenes/towers/mortar_tower.tscn")
const MapDecor := preload("res://scripts/visual/map_decor.gd")
const PATH_CLEARANCE := 36.0
const TOWER_SPACING := 36.0

@export var level_number: int = 1
@export var biome_index: int = 1

@onready var path: Path2D = $EnemyPath
@onready var wave_manager: Node = $WaveManager
@onready var hud: CanvasLayer = $HUD
@onready var placement_ghost: Polygon2D = $PlacementGhost
@onready var towers_root: Node2D = $Towers
@onready var camera: Camera2D = $MainCamera

var _placing: bool = true
var _hide_ghost_until_ms: int = 0
var _last_place_frame: int = -1
var _suppress_hover_until_ms: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameState.current_level_index = level_number
	if camera:
		camera.make_current()
	placement_ghost.z_index = 1
	wave_manager.enemy_path = path
	hud.bind_level(self)
	GameState.reset_run()
	GameState.evolution_available.connect(_on_evolution_available)
	GameState.placement_type_changed.connect(_on_placement_type_changed)
	_update_ghost()
	_dress_map()
	_spawn_ambient_particles()
	call_deferred("_spawn_boot_tower")
	hud.show_status("Place towers, then start the wave.")


func _spawn_boot_tower() -> void:
	var boot_pos := Vector2(400, 90) if level_number == 1 else Vector2(360, 290)
	if can_place_at(boot_pos) and GameState.gold >= GameState.ARCHER_COST:
		GameState.set_placement_type(&"archer")
		try_place_tower(boot_pos)
		_deselect()
		hud.show_status("A starting Archer ward is ready. Begin Siege, then hold the road.")


func _process(_delta: float) -> void:
	var can_build := _can_build_now() and GameState.gameplay_started
	var now_ms := Time.get_ticks_msec()
	var show_ghost := _placing and can_build and now_ms >= _hide_ghost_until_ms
	if show_ghost:
		placement_ghost.visible = true
		placement_ghost.global_position = get_global_mouse_position()
		var valid := can_place_at(placement_ghost.global_position)
		if GameState.selected_placement_type == &"frost":
			placement_ghost.color = Color(VisualTheme.FROST.r, VisualTheme.FROST.g, VisualTheme.FROST.b, 0.4) if valid else Color(VisualTheme.DANGER.r, VisualTheme.DANGER.g, VisualTheme.DANGER.b, 0.4)
		elif GameState.selected_placement_type == &"mortar":
			placement_ghost.color = Color(1.4, 0.6, 0.2, 0.4) if valid else Color(VisualTheme.DANGER.r, VisualTheme.DANGER.g, VisualTheme.DANGER.b, 0.4)
		else:
			placement_ghost.color = Color(VisualTheme.EMBER.r, VisualTheme.EMBER.g, VisualTheme.EMBER.b, 0.4) if valid else Color(VisualTheme.DANGER.r, VisualTheme.DANGER.g, VisualTheme.DANGER.b, 0.4)
	else:
		placement_ghost.visible = false

	_update_tower_hover()


func _unhandled_input(event: InputEvent) -> void:
	if GameState.phase == GameState.Phase.WON or GameState.phase == GameState.Phase.LOST:
		return
	if not GameState.gameplay_started:
		return

	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE:
				hud.request_start_wave()
				get_viewport().set_input_as_handled()
				return
			KEY_ESCAPE:
				if GameState.phase != GameState.Phase.EVOLUTION_PICK:
					_deselect()
				get_viewport().set_input_as_handled()
				return
			KEY_1:
				GameState.set_placement_type(&"archer")
				hud.show_status("Selected Archer ($50). Click map or press B.")
				get_viewport().set_input_as_handled()
				return
			KEY_2:
				GameState.set_placement_type(&"frost")
				hud.show_status("Selected Frost ($60). Click map or press B.")
				get_viewport().set_input_as_handled()
				return
			KEY_3:
				GameState.set_placement_type(&"mortar")
				hud.show_status("Selected Mortar ($75). Click map or press B.")
				get_viewport().set_input_as_handled()
				return
			KEY_B:
				if GameState.phase != GameState.Phase.EVOLUTION_PICK:
					try_place_tower(get_global_mouse_position())
				get_viewport().set_input_as_handled()
				return


func handle_map_click(world_pos: Vector2) -> void:
	if GameState.phase == GameState.Phase.EVOLUTION_PICK or GameState.phase == GameState.Phase.WON or GameState.phase == GameState.Phase.LOST:
		hud.show_status("Cannot build: game is not active.")
		return

	if _try_select_tower(world_pos):
		return

	if not _can_build_now():
		hud.show_status("Cannot build right now (phase: %s)." % str(GameState.phase))
		return

	try_place_tower(world_pos)


func try_place_tower(pos: Vector2) -> bool:
	var frame := Engine.get_process_frames()
	if frame == _last_place_frame:
		return false

	var cost := GameState.get_current_placement_cost()
	if GameState.gold < cost:
		hud.show_status("Need $%d (have $%d)." % [cost, GameState.gold])
		return false

	if not can_place_at(pos):
		hud.show_status("Invalid spot (%.0f, %.0f) — move off the road." % [pos.x, pos.y])
		return false

	var scene: PackedScene
	match GameState.selected_placement_type:
		&"frost": scene = FrostTowerScene
		&"mortar": scene = MortarTowerScene
		_: scene = ArcherTowerScene

	var tower: Node2D = scene.instantiate()
	if tower == null:
		hud.show_status("ERROR: failed to instantiate tower scene.")
		return false

	if not GameState.try_spend_gold(cost):
		tower.free()
		return false

	_last_place_frame = frame
	tower.position = pos
	towers_root.add_child(tower)
	tower.z_index = 50
	tower.global_position = pos
	if tower.has_signal("clicked"):
		tower.clicked.connect(_select_tower)

	placement_ghost.visible = false
	_hide_ghost_until_ms = Time.get_ticks_msec() + 400

	var tower_name: String = str(tower.get("display_name")) if "display_name" in tower else "Tower"
	var count := get_tree().get_nodes_in_group("towers").size()
	hud.show_status("Built %s! Towers: %d. Gold: %d" % [tower_name, count, GameState.gold])
	# Don't auto-open the feat panel — only on click or later hover.
	_deselect()
	_suppress_hover_until_ms = Time.get_ticks_msec() + 700
	return true


func can_place_at(pos: Vector2) -> bool:
	if pos.x < 24.0 or pos.x > 1256.0 or pos.y < 24.0 or pos.y > 696.0:
		return false
	if path == null or path.curve == null:
		return false

	var local_pos := path.to_local(pos)
	var closest := path.curve.get_closest_point(local_pos)
	if local_pos.distance_to(closest) < PATH_CLEARANCE:
		return false

	for tower in get_tree().get_nodes_in_group("towers"):
		if not is_instance_valid(tower):
			continue
		if pos.distance_to((tower as Node2D).global_position) < TOWER_SPACING:
			return false
	return true


func _can_build_now() -> bool:
	return GameState.phase == GameState.Phase.BUILD or GameState.phase == GameState.Phase.WAVE


func _try_select_tower(pos: Vector2) -> bool:
	for tower in get_tree().get_nodes_in_group("towers"):
		if is_instance_valid(tower) and tower.has_method("try_select_at") and tower.try_select_at(pos):
			_select_tower(tower)
			return true
	return false


func _deselect() -> void:
	GameState.select_tower(null)
	_clear_tower_selection()


func _select_tower(tower: Node) -> void:
	_clear_tower_selection()
	if tower and tower.has_method("set_selected"):
		tower.set_selected(true)
	GameState.select_tower(tower)
	hud.show_tower(tower)


func _clear_tower_selection() -> void:
	for tower in get_tree().get_nodes_in_group("towers"):
		if is_instance_valid(tower) and tower.has_method("set_selected"):
			tower.set_selected(false)
	hud.show_tower(null)


func _on_evolution_available(tower: Node) -> void:
	_select_tower(tower)
	hud.open_evolution_modal(tower)


func _on_placement_type_changed(_type_id: StringName) -> void:
	_update_ghost()


func _update_ghost() -> void:
	match GameState.selected_placement_type:
		&"frost":
			placement_ghost.polygon = PackedVector2Array([
				Vector2(0, -18), Vector2(9, -2), Vector2(0, 12), Vector2(-9, -2)
			])
		&"mortar":
			placement_ghost.polygon = PackedVector2Array([
				Vector2(-14, 10), Vector2(14, 10), Vector2(16, -6), Vector2(0, -16), Vector2(-16, -6)
			])
		_:
			placement_ghost.polygon = PackedVector2Array([
				Vector2(0, -20), Vector2(12, 4), Vector2(6, 10), Vector2(-6, 10), Vector2(-12, 4)
			])


func _dress_map() -> void:
	var path_pts: PackedVector2Array
	if path and path.curve:
		path_pts = path.curve.tessellate(5, 4.0)
	else:
		path_pts = PackedVector2Array([
			Vector2(0, 360), Vector2(220, 220), Vector2(480, 180), Vector2(720, 320),
			Vector2(980, 200), Vector2(1180, 360), Vector2(1280, 400)
		])

	MapDecor.dress(self, path_pts, biome_index)

	var ground := get_node_or_null("Ground")
	if ground is Polygon2D:
		(ground as Polygon2D).color = VisualTheme.BG_DEEP if biome_index == 1 else Color("0e0b0e")

	var path_decor := get_node_or_null("PathDecor")
	if path_decor is Line2D:
		var road := path_decor as Line2D
		road.width = 58.0
		road.default_color = VisualTheme.PATH_STONE if biome_index == 1 else Color("1c1417")
		road.begin_cap_mode = Line2D.LINE_CAP_ROUND
		road.end_cap_mode = Line2D.LINE_CAP_ROUND
		road.joint_mode = Line2D.LINE_JOINT_ROUND

	var path_edge := get_node_or_null("PathEdge")
	if path_edge is Line2D:
		var edge := path_edge as Line2D
		edge.width = 3.2
		edge.default_color = VisualTheme.PATH_EDGE if biome_index == 1 else Color(1.2, 0.45, 0.25, 0.8)
		edge.begin_cap_mode = Line2D.LINE_CAP_ROUND
		edge.end_cap_mode = Line2D.LINE_CAP_ROUND

	# Soft glowing halo under the road
	var glow := Line2D.new()
	glow.name = "PathGlow"
	glow.z_index = -6
	glow.width = 74.0
	var col := VisualTheme.PATH_GLOW if biome_index == 1 else Color(1.3, 0.35, 0.15, 0.45)
	glow.default_color = col
	glow.points = path_pts
	glow.begin_cap_mode = Line2D.LINE_CAP_ROUND
	glow.end_cap_mode = Line2D.LINE_CAP_ROUND
	glow.joint_mode = Line2D.LINE_JOINT_ROUND
	add_child(glow)


func _update_tower_hover() -> void:
	if not GameState.gameplay_started:
		return
	if GameState.phase == GameState.Phase.EVOLUTION_PICK:
		return
	if Time.get_ticks_msec() < _suppress_hover_until_ms:
		return
	if GameState.selected_tower != null and is_instance_valid(GameState.selected_tower):
		return

	var mouse := get_global_mouse_position()
	var found: Node = null
	for tower in get_tree().get_nodes_in_group("towers"):
		if not is_instance_valid(tower):
			continue
		if mouse.distance_to((tower as Node2D).global_position) <= 28.0:
			found = tower
			break
	hud.show_tower(found)


func _spawn_ambient_particles() -> void:
	var FieldMotes := preload("res://scripts/visual/field_motes.gd")
	var motes: Node2D = FieldMotes.new()
	motes.name = "FieldMotes"
	if motes.has_method("configure"):
		motes.call("configure", biome_index)
	add_child(motes)

	var ash := CPUParticles2D.new()
	ash.name = "AshMotes"
	ash.amount = 90
	ash.lifetime = 6.5
	ash.preprocess = 5.0
	ash.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	ash.emission_rect_extents = Vector2(640, 360)
	ash.position = Vector2(640, 360)
	ash.gravity = Vector2(-10, -14) if biome_index == 1 else Vector2(12, -20)
	ash.direction = Vector2(-0.3, -1) if biome_index == 1 else Vector2(0.2, -1)
	ash.spread = 50.0
	ash.initial_velocity_min = 8.0
	ash.initial_velocity_max = 28.0
	ash.scale_amount_min = 1.4
	ash.scale_amount_max = 4.0
	ash.color = VisualTheme.ASH_MOTE if biome_index == 1 else Color(1.4, 0.45, 0.18, 0.55)
	ash.z_index = 6
	add_child(ash)
