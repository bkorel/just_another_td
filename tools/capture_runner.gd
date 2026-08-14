extends Node

## Boots the game as a deferred child and writes PNGs for the PR.
## Run: godot --path . res://tools/capture_runner.tscn


func _ready() -> void:
	call_deferred("_capture")


func _capture() -> void:
	var main_scene: PackedScene = load("res://scenes/main.tscn")
	var main := main_scene.instantiate()
	get_tree().root.add_child(main)

	# Let level/HUD finish _ready + deferred boot tower.
	await get_tree().create_timer(1.5).timeout
	await _snap("01_title_overlay")

	var hud := get_tree().root.find_child("HUD", true, false)
	if hud == null:
		push_error("HUD not found")
		get_tree().quit(1)
		return

	if hud.has_method("_on_play_pressed"):
		hud.call("_on_play_pressed")

	await get_tree().create_timer(1.0).timeout
	await _snap("02_build_phase")

	GameState.set_placement_type(&"frost")
	await get_tree().create_timer(0.25).timeout

	var towers := get_tree().get_nodes_in_group("towers")
	print("TOWERS=", towers.size())
	if towers.size() > 0:
		var t: Node = towers[0]
		if t.get("feats") != null:
			t.feats.pending_evolution_points = 1
		if hud.has_method("open_evolution_modal"):
			hud.open_evolution_modal(t)
			await get_tree().create_timer(0.7).timeout
			await _snap("03_evolution_modal")

	print("CAPTURE_DONE")
	get_tree().quit(0)


func _snap(name: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	RenderingServer.force_draw()
	await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	if img == null:
		push_error("No image for %s" % name)
		return
	DirAccess.make_dir_recursive_absolute("/opt/cursor/artifacts/screenshots")
	DirAccess.make_dir_recursive_absolute("/workspace/.cursor-captures")
	var abs1 := "/opt/cursor/artifacts/screenshots/%s.png" % name
	var abs2 := "/workspace/.cursor-captures/%s.png" % name
	print("SNAP %s err=%s/%s %sx%s" % [name, img.save_png(abs1), img.save_png(abs2), img.get_width(), img.get_height()])
