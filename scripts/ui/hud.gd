extends CanvasLayer

## HUD: build palette, feat panel, evolution modal, level select, and victory/defeat overlays.

const TestRunnerScene := preload("res://scenes/tests/test_runner_scene.tscn")

@onready var root: Control = $Root
@onready var top_bar: PanelContainer = $Root/TopBar
@onready var level_label: Label = $Root/TopBar/Margin/Row/LevelLabel
@onready var gold_label: Label = $Root/TopBar/Margin/Row/GoldLabel
@onready var lives_label: Label = $Root/TopBar/Margin/Row/LivesLabel
@onready var wave_label: Label = $Root/TopBar/Margin/Row/WaveLabel
@onready var hint_label: Label = $Root/TopBar/Margin/Row/HintLabel
@onready var status_label: Label = $Root/StatusLabel

@onready var build_palette: PanelContainer = $Root/BuildPalette
@onready var archer_btn: Button = $Root/BuildPalette/Margin/Row/ArcherBtn
@onready var frost_btn: Button = $Root/BuildPalette/Margin/Row/FrostBtn
@onready var mortar_btn: Button = $Root/BuildPalette/Margin/Row/MortarBtn
@onready var next_wave_btn: Button = $Root/BuildPalette/Margin/Row/NextWaveBtn

@onready var banner: PanelContainer = $Root/Banner
@onready var banner_text: Label = $Root/Banner/BannerText

@onready var tower_panel: PanelContainer = $Root/TowerPanel
@onready var tower_title: Label = $Root/TowerPanel/Margin/VBox/TowerTitle
@onready var feat_list: VBoxContainer = $Root/TowerPanel/Margin/VBox/FeatList
@onready var evo_points_label: Label = $Root/TowerPanel/Margin/VBox/EvoPoints

@onready var evolution_modal: PanelContainer = $Root/EvolutionModal
@onready var evo_title: Label = $Root/EvolutionModal/Margin/VBox/Title
@onready var evo_subtitle: Label = $Root/EvolutionModal/Margin/VBox/Subtitle
@onready var evo_buttons: VBoxContainer = $Root/EvolutionModal/Margin/VBox/Buttons

@onready var title_overlay: ColorRect = $Root/TitleOverlay
@onready var title_card: PanelContainer = $Root/TitleOverlay/Center/Card
@onready var brand_label: Label = $Root/TitleOverlay/Center/Card/Margin/VBox/Brand
@onready var tagline_label: Label = $Root/TitleOverlay/Center/Card/Margin/VBox/Tagline
@onready var blurb_label: Label = $Root/TitleOverlay/Center/Card/Margin/VBox/Blurb
@onready var level_selector_row: HBoxContainer = $Root/TitleOverlay/Center/Card/Margin/VBox/LevelSelectorRow
@onready var level1_btn: Button = $Root/TitleOverlay/Center/Card/Margin/VBox/LevelSelectorRow/Level1Btn
@onready var level2_btn: Button = $Root/TitleOverlay/Center/Card/Margin/VBox/LevelSelectorRow/Level2Btn
@onready var play_btn: Button = $Root/TitleOverlay/Center/Card/Margin/VBox/PlayBtn
@onready var controls_hint: Label = $Root/TitleOverlay/Center/Card/Margin/VBox/ControlsHint

var _level: Node = null
var _evo_tower: Node = null
var _started: bool = false
var _map_click_armed: bool = true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	tower_panel.visible = false
	evolution_modal.visible = false
	banner.visible = false

	_apply_theme_styles()

	# Full-screen map click catcher
	_set_passthrough($Root)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	if not root.gui_input.is_connected(_on_root_gui_input):
		root.gui_input.connect(_on_root_gui_input)

	tower_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	evolution_modal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	title_card.mouse_filter = Control.MOUSE_FILTER_STOP

	_wire_button(archer_btn, _on_archer_pressed)
	_wire_button(frost_btn, _on_frost_pressed)
	_wire_button(mortar_btn, _on_mortar_pressed)
	_wire_button(next_wave_btn, _on_next_wave_pressed)
	_wire_button(play_btn, _on_play_pressed)
	_wire_button(level1_btn, _on_level1_selected)
	_wire_button(level2_btn, _on_level2_selected)

	GameState.gold_changed.connect(_on_gold)
	GameState.lives_changed.connect(_on_lives)
	GameState.wave_changed.connect(_on_wave)
	GameState.tower_selected.connect(_on_tower_selected)
	GameState.feat_completed.connect(_on_feat_completed)
	GameState.placement_type_changed.connect(_on_placement_type_changed)

	GameState.run_won.connect(_on_run_won)
	GameState.run_lost.connect(_on_run_lost)

	_on_gold(GameState.gold)
	_on_lives(GameState.lives)
	_on_wave(GameState.wave_index)
	_on_placement_type_changed(GameState.selected_placement_type)

	_update_level_ui()
	hint_label.text = "1/2/3 tower · B place · Space wave"
	_play_title_intro()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F12:
			_toggle_tests()
			get_viewport().set_input_as_handled()


func _update_level_ui() -> void:
	var lvl := GameState.current_level_index
	level_label.text = "Level %d: %s" % [lvl, ("Lantern Road" if lvl == 1 else "Molten Gorge")]
	VisualTheme.style_label(level_label, 16, VisualTheme.EMBER, true)


func _apply_theme_styles() -> void:
	VisualTheme.apply_to_control(root)

	top_bar.add_theme_stylebox_override("panel", VisualTheme.make_panel_style(VisualTheme.PANEL_BORDER_SOFT, Color(0.05, 0.08, 0.08, 0.88)))
	build_palette.add_theme_stylebox_override("panel", VisualTheme.make_panel_style(VisualTheme.PANEL_BORDER, Color(0.05, 0.08, 0.08, 0.92)))
	tower_panel.add_theme_stylebox_override("panel", VisualTheme.make_panel_style())
	banner.add_theme_stylebox_override("panel", VisualTheme.make_panel_style(VisualTheme.EMBER, Color(0.08, 0.1, 0.08, 0.95)))
	evolution_modal.add_theme_stylebox_override("panel", VisualTheme.make_modal_style())
	title_card.add_theme_stylebox_override("panel", VisualTheme.make_modal_style())

	VisualTheme.style_label(level_label, 16, VisualTheme.EMBER, true)
	VisualTheme.style_label(gold_label, 18, VisualTheme.GOLD)
	VisualTheme.style_label(lives_label, 18, VisualTheme.HP_ROSE)
	VisualTheme.style_label(wave_label, 18, VisualTheme.TEXT_PRIMARY)
	VisualTheme.style_label(hint_label, 13, VisualTheme.TEXT_MUTED)
	VisualTheme.style_label(status_label, 14, VisualTheme.TEXT_MUTED)
	VisualTheme.style_label(tower_title, 22, VisualTheme.EMBER, true)
	VisualTheme.style_label(evo_points_label, 14, VisualTheme.TEXT_MUTED)
	VisualTheme.style_label(banner_text, 18, VisualTheme.GOLD, true)
	VisualTheme.style_label(evo_title, 26, VisualTheme.EMBER, true)
	VisualTheme.style_label(evo_subtitle, 14, VisualTheme.TEXT_MUTED)
	VisualTheme.style_label(brand_label, 36, VisualTheme.EMBER, true)
	VisualTheme.style_label(tagline_label, 18, VisualTheme.TEXT_PRIMARY)
	VisualTheme.style_label(blurb_label, 14, VisualTheme.TEXT_MUTED)
	VisualTheme.style_label(controls_hint, 12, VisualTheme.TEXT_DIM)

	VisualTheme.style_button(archer_btn, VisualTheme.COPPER)
	VisualTheme.style_button(frost_btn, VisualTheme.FROST)
	VisualTheme.style_button(mortar_btn, Color(1.3, 0.55, 0.2))
	VisualTheme.style_button(next_wave_btn, VisualTheme.EMBER)
	VisualTheme.style_button(play_btn, VisualTheme.EMBER)
	VisualTheme.style_button(level1_btn, VisualTheme.EMBER)
	VisualTheme.style_button(level2_btn, Color(1.3, 0.5, 0.2))

	play_btn.add_theme_font_size_override("font_size", 18)
	if VisualTheme.display_font:
		play_btn.add_theme_font_override("font", VisualTheme.display_font)


func _play_title_intro() -> void:
	title_overlay.visible = true
	title_overlay.modulate.a = 1.0
	title_card.pivot_offset = title_card.custom_minimum_size * 0.5
	title_card.scale = Vector2(0.92, 0.92)
	title_card.modulate.a = 0.0
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(title_card, "modulate:a", 1.0, 0.45).set_ease(Tween.EASE_OUT)
	tw.tween_property(title_card, "scale", Vector2.ONE, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_play_pressed() -> void:
	if GameState.phase == GameState.Phase.LOST:
		_restart_run()
		return
	if GameState.phase == GameState.Phase.WON:
		if GameState.current_level_index == 1:
			GameState.load_level(2)
		else:
			GameState.load_level(1)
		return

	if _started:
		return
	_started = true
	GameState.gameplay_started = true
	_map_click_armed = false
	var tw := create_tween()
	tw.tween_property(title_overlay, "modulate:a", 0.0, 0.35)
	tw.tween_callback(func():
		title_overlay.visible = false
		title_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	)
	show_status("Siege begins. Place wards, then start the wave.")
	show_banner("HOLD THE ROAD")


func _on_level1_selected() -> void:
	if GameState.current_level_index != 1:
		GameState.load_level(1)
	else:
		_on_play_pressed()


func _on_level2_selected() -> void:
	if GameState.current_level_index != 2:
		GameState.load_level(2)
	else:
		_on_play_pressed()


func _restart_run() -> void:
	get_tree().paused = false
	GameState.reset_run()
	get_tree().reload_current_scene()


func _set_passthrough(node: Node) -> void:
	if node is Control and not (node is BaseButton):
		if node == title_overlay or title_overlay.is_ancestor_of(node):
			pass
		else:
			(node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children():
		_set_passthrough(child)


func _wire_button(btn: BaseButton, callable: Callable) -> void:
	if btn == null:
		return
	btn.mouse_filter = Control.MOUSE_FILTER_STOP
	btn.focus_mode = Control.FOCUS_ALL
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	if not btn.pressed.is_connected(callable):
		btn.pressed.connect(callable)


func _on_root_gui_input(event: InputEvent) -> void:
	if not _started:
		return
	if not (event is InputEventMouseButton):
		return
	var mb := event as InputEventMouseButton
	if mb.button_index != MOUSE_BUTTON_LEFT:
		return

	if not mb.pressed:
		_map_click_armed = true
		return
	if not _map_click_armed or mb.double_click:
		root.accept_event()
		return
	_map_click_armed = false

	if GameState.phase == GameState.Phase.EVOLUTION_PICK:
		root.accept_event()
		return
	if _level == null:
		show_status("ERROR: level not bound.")
		root.accept_event()
		return

	var world_pos: Vector2 = _level.get_global_mouse_position()
	if _level.has_method("handle_map_click"):
		_level.handle_map_click(world_pos)
	root.accept_event()
	get_viewport().set_input_as_handled()


func bind_level(level: Node) -> void:
	_level = level


func show_status(msg: String) -> void:
	if status_label != null:
		status_label.text = msg


func request_start_wave() -> void:
	if not _started:
		return
	_on_next_wave_pressed()


func _on_archer_pressed() -> void:
	GameState.set_placement_type(&"archer")
	show_status("Archer ward ready ($50). Click the map or press B.")


func _on_frost_pressed() -> void:
	GameState.set_placement_type(&"frost")
	show_status("Frost crystal ready ($60). Click the map or press B.")


func _on_mortar_pressed() -> void:
	GameState.set_placement_type(&"mortar")
	show_status("Mortar battery ready ($75). Click the map or press B.")


func show_tower(tower: Node) -> void:
	if tower == null:
		tower_panel.visible = false
		tower_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return
	tower_panel.visible = true
	tower_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	tower_title.text = tower.get("display_name") if "display_name" in tower else "Tower"
	_refresh_feats(tower)


func open_evolution_modal(tower: Node) -> void:
	if tower == null or not tower.has_pending_evolution():
		return
	_evo_tower = tower
	GameState.phase = GameState.Phase.EVOLUTION_PICK
	evolution_modal.visible = true
	evolution_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	evolution_modal.pivot_offset = evolution_modal.size * 0.5
	if evolution_modal.pivot_offset == Vector2.ZERO:
		evolution_modal.pivot_offset = Vector2(320, 210)
	evolution_modal.modulate.a = 0.0
	evolution_modal.scale = Vector2(0.9, 0.9)
	for child in evo_buttons.get_children():
		child.queue_free()

	var tower_name: String = str(tower.get("display_name")) if "display_name" in tower else "Tower"
	evo_title.text = "Evolution Unlocked"
	evo_subtitle.text = "%s forged a feat. Choose its next form." % tower_name

	var options: Array = tower.evolution_options if "evolution_options" in tower else []
	for evo in options:
		var btn := Button.new()
		btn.text = "%s\n%s" % [evo.title, evo.description]
		btn.custom_minimum_size = Vector2(0, 58)
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		VisualTheme.style_button(btn, evo.body_color if "body_color" in evo else VisualTheme.EMBER)
		if VisualTheme.display_font:
			btn.add_theme_font_override("font", VisualTheme.display_font)
		btn.add_theme_font_size_override("font_size", 15)
		_wire_button(btn, _on_pick_evolution.bind(evo))
		evo_buttons.add_child(btn)

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(evolution_modal, "modulate:a", 1.0, 0.28)
	tw.tween_property(evolution_modal, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	show_banner("EVOLUTION READY")


func _toggle_tests() -> void:
	var existing = $Root.get_node_or_null("TestRunnerUI")
	if existing:
		existing.queue_free()
		show_status("Unit tests closed.")
		return
	var test_ui = TestRunnerScene.instantiate()
	$Root.add_child(test_ui)
	show_status("Unit tests opened (F12).")


func _on_next_wave_pressed() -> void:
	if not _started:
		show_status("Press Begin Siege first.")
		return
	show_status("Starting wave...")
	if _level == null:
		show_status("ERROR: level not bound.")
		return
	if not _level.has_node("WaveManager"):
		show_status("ERROR: WaveManager missing.")
		return

	var wm: Node = _level.get_node("WaveManager")
	if wm.has_method("can_start_wave") and not wm.can_start_wave():
		if GameState.phase != GameState.Phase.WAVE and GameState.phase != GameState.Phase.WON and GameState.phase != GameState.Phase.LOST:
			GameState.phase = GameState.Phase.BUILD
		if not wm.can_start_wave():
			show_status("Cannot start wave now.")
			return

	if GameState.phase == GameState.Phase.BUILD and GameState.wave_index > 0:
		GameState.add_gold(15)
	wm.start_next_wave()
	show_status("Wave %d advancing!" % GameState.wave_index)
	show_banner("WAVE %d" % GameState.wave_index)


func _on_pick_evolution(evo: Resource) -> void:
	if _evo_tower and _evo_tower.has_method("apply_evolution"):
		_evo_tower.apply_evolution(evo)
		show_banner("EVOLVED: %s" % evo.title)
	evolution_modal.visible = false
	evolution_modal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_evo_tower = null

	if GameState.phase == GameState.Phase.EVOLUTION_PICK:
		var enemies := get_tree().get_nodes_in_group("enemies")
		GameState.phase = GameState.Phase.WAVE if enemies.size() > 0 else GameState.Phase.BUILD

	show_tower(GameState.selected_tower)


func show_banner(msg: String) -> void:
	banner_text.text = msg
	banner.visible = true
	banner.modulate.a = 1.0
	banner.scale = Vector2(0.96, 0.96)
	var tw := create_tween()
	tw.tween_property(banner, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK)
	tw.tween_property(banner, "modulate:a", 0.0, 2.2).set_delay(1.4)
	tw.tween_callback(func(): banner.visible = false)


func _refresh_feats(tower: Node) -> void:
	for child in feat_list.get_children():
		child.queue_free()
	if tower == null or not tower.has_method("get_feat_snapshot"):
		return

	var snapshot: Array = tower.get_feat_snapshot()
	for item in snapshot:
		var row := VBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 3)

		var cur := int(item["current"])
		var tgt := int(item["target"])
		var ratio := clampf(float(cur) / maxf(float(tgt), 1.0), 0.0, 1.0)
		var done: bool = item["done"]

		var title := Label.new()
		title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title.text = "%s%s" % ["✓ " if done else "", item["title"]]
		VisualTheme.style_label(title, 14, VisualTheme.SUCCESS if done else VisualTheme.TEXT_PRIMARY)
		row.add_child(title)

		var desc := Label.new()
		desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		desc.text = "%s  ·  %s" % [item["description"], ("Complete" if done else "%d / %d" % [cur, tgt])]
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		VisualTheme.style_label(desc, 12, VisualTheme.TEXT_MUTED)
		row.add_child(desc)

		if not done:
			row.add_child(VisualTheme.make_progress_bar(ratio, 280.0, 7.0, VisualTheme.EMBER_SOFT))
		feat_list.add_child(row)

	if "feats" in tower and tower.feats != null:
		evo_points_label.text = "Evolution Points: %d  ·  Branch %d/2" % [
			tower.feats.pending_evolution_points, tower.feats.evolutions_taken
		]
	else:
		evo_points_label.text = ""


func _on_placement_type_changed(type_id: StringName) -> void:
	archer_btn.modulate = Color(1.25, 1.2, 1.0) if type_id == &"archer" else Color(0.7, 0.7, 0.7)
	frost_btn.modulate = Color(1.1, 1.25, 1.35) if type_id == &"frost" else Color(0.7, 0.7, 0.7)
	mortar_btn.modulate = Color(1.35, 1.15, 0.9) if type_id == &"mortar" else Color(0.7, 0.7, 0.7)


func _on_gold(amount: int) -> void:
	gold_label.text = "◈  %d" % amount


func _on_lives(amount: int) -> void:
	lives_label.text = "♥  %d" % amount


func _on_wave(index: int) -> void:
	var max_w := 8
	if _level and _level.has_node("WaveManager"):
		max_w = _level.get_node("WaveManager").get("max_waves")
	wave_label.text = "Wave  %d / %d" % [index, max_w]


func _on_tower_selected(tower: Node) -> void:
	show_tower(tower)


func _on_feat_completed(tower: Node, feat_id: StringName) -> void:
	show_status("Feat claimed: %s" % str(feat_id).replace("_", " "))
	show_banner("FEAT · %s" % str(feat_id).replace("_", " ").to_upper())
	if tower == GameState.selected_tower:
		_refresh_feats(tower)


func _on_run_won() -> void:
	status_label.text = "VICTORY — the relic holds!"
	VisualTheme.style_label(status_label, 16, VisualTheme.SUCCESS)
	show_banner("VICTORY")
	_show_victory_overlay()


func _show_victory_overlay() -> void:
	var lvl := GameState.current_level_index
	brand_label.text = "VICTORY!"
	tagline_label.text = "Level %d Cleared!" % lvl
	if lvl == 1:
		blurb_label.text = "You held the Lantern Road! Advance deeper into the Molten Gorge."
		play_btn.text = "Proceed to Level 2"
	else:
		blurb_label.text = "The Obsidian Gorge is secured! All sieges conquered."
		play_btn.text = "Play Again"

	title_overlay.visible = true
	title_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	title_overlay.modulate.a = 0.0
	title_card.modulate.a = 0.0
	title_card.scale = Vector2(0.92, 0.92)

	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_parallel(true)
	tw.tween_property(title_overlay, "modulate:a", 1.0, 0.35)
	tw.tween_property(title_card, "modulate:a", 1.0, 0.45).set_ease(Tween.EASE_OUT)
	tw.tween_property(title_card, "scale", Vector2.ONE, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_run_lost() -> void:
	status_label.text = "DEFEATED — the road is lost"
	VisualTheme.style_label(status_label, 16, VisualTheme.DANGER)
	show_banner("DEFEATED")
	_show_defeat_overlay()


func _show_defeat_overlay() -> void:
	brand_label.text = "DEFEATED"
	tagline_label.text = "The relic was shattered."
	blurb_label.text = "Raise new wards, adjust your feats, and hold the line."
	play_btn.text = "Start Again"
	controls_hint.text = ""
	title_overlay.visible = true
	title_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	title_overlay.modulate.a = 0.0
	title_card.modulate.a = 0.0
	title_card.scale = Vector2(0.92, 0.92)
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_parallel(true)
	tw.tween_property(title_overlay, "modulate:a", 1.0, 0.35)
	tw.tween_property(title_card, "modulate:a", 1.0, 0.45).set_ease(Tween.EASE_OUT)
	tw.tween_property(title_card, "scale", Vector2.ONE, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
