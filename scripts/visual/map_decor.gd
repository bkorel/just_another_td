class_name MapDecor
extends RefCounted

## Procedural map dressing for both the Lantern Ashes and Molten Gorge battlefields.

const GrassFieldScene := preload("res://scripts/visual/grass_field.gd")
const CloudShadowsScene := preload("res://scripts/visual/cloud_shadows.gd")


static func dress(level: Node2D, path_points: PackedVector2Array, biome_index: int = 1) -> void:
	var root := Node2D.new()
	root.name = "MapDecor"
	root.z_index = -8
	level.add_child(root)

	_add_vignette(level)
	_add_grass_and_flora(level, root, biome_index)
	_add_cloud_shadows(level)
	_add_waystones(root, path_points, biome_index)
	_add_lanterns(root, path_points, biome_index)
	_add_path_centerline(root, path_points, biome_index)
	_polish_base(level, biome_index)


static func _add_vignette(level: Node2D) -> void:
	var existing = level.get_node_or_null("VignetteLayer")
	if existing:
		return

	var overlay := CanvasLayer.new()
	overlay.layer = 5
	overlay.name = "VignetteLayer"
	level.add_child(overlay)

	var rect := ColorRect.new()
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.color = Color(0.01, 0.03, 0.03, 0.0)
	overlay.add_child(rect)

	# Atmospheric vignette frame
	for i in 4:
		var edge := ColorRect.new()
		edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		edge.color = Color(0.01, 0.03, 0.04, 0.5)
		match i:
			0: # top
				edge.anchor_right = 1.0
				edge.offset_bottom = 90
			1: # bottom
				edge.anchor_top = 1.0
				edge.anchor_right = 1.0
				edge.anchor_bottom = 1.0
				edge.offset_top = -110
			2: # left
				edge.anchor_bottom = 1.0
				edge.offset_right = 80
			3: # right
				edge.anchor_left = 1.0
				edge.anchor_right = 1.0
				edge.anchor_bottom = 1.0
				edge.offset_left = -80
		overlay.add_child(edge)


static func _add_grass_and_flora(level: Node2D, root: Node2D, biome: int) -> void:
	# Parent grass to the level (not MapDecor) so z_index is not buried under the road.
	var grass: Node2D = GrassFieldScene.new()
	grass.name = "DynamicGrass"
	if grass.has_method("configure"):
		grass.call("configure", biome)
	if biome == 2:
		grass.set("wind_strength", 20.0)
	level.add_child(grass)

	# Add ground detail patches / moss & scorched earth
	var rng := RandomNumberGenerator.new()
	rng.seed = 42 + biome * 99
	for i in 36:
		var pos := Vector2(rng.randf_range(40, 1240), rng.randf_range(40, 680))
		var patch := Polygon2D.new()
		var size := rng.randf_range(20, 50)
		var pts := PackedVector2Array()
		var sides := rng.randi_range(6, 8)
		for s in sides:
			var a := TAU * float(s) / float(sides) + rng.randf_range(-0.2, 0.2)
			var r := size * rng.randf_range(0.65, 1.15)
			pts.append(Vector2(cos(a), sin(a)) * r)
		patch.polygon = pts
		patch.position = pos
		if biome == 2:
			patch.color = Color("3a1c18") if i % 2 == 0 else Color("4a2418")
		else:
			patch.color = Color("1c3a28") if i % 2 == 0 else Color("244830")
		patch.z_index = -9
		root.add_child(patch)


static func _add_cloud_shadows(level: Node2D) -> void:
	var existing = level.get_node_or_null("CloudShadows")
	if existing:
		return
	var clouds: Node2D = CloudShadowsScene.new()
	clouds.name = "CloudShadows"
	level.add_child(clouds)


static func _add_waystones(root: Node2D, path_points: PackedVector2Array, biome: int) -> void:
	if path_points.size() < 4:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 777

	# Place decorative monoliths with glowing runes at strategic scenic spots
	var waystone_positions := [
		path_points[1] + Vector2(-60, -70),
		path_points[int(path_points.size() * 0.5)] + Vector2(70, 65),
		path_points[path_points.size() - 2] + Vector2(-70, 75)
	]

	for pos in waystone_positions:
		var stone := Node2D.new()
		stone.position = pos
		stone.z_index = -3
		root.add_child(stone)

		# Stone shadow
		var shadow := Polygon2D.new()
		shadow.polygon = PackedVector2Array([
			Vector2(-14, 12), Vector2(16, 12), Vector2(10, 20), Vector2(-10, 20)
		])
		shadow.color = Color(0, 0, 0, 0.35)
		stone.add_child(shadow)

		# Stone pillar
		var pillar := Polygon2D.new()
		pillar.polygon = PackedVector2Array([
			Vector2(-10, 14), Vector2(10, 14), Vector2(7, -26), Vector2(0, -34), Vector2(-7, -26)
		])
		pillar.color = Color("23201d") if biome == 1 else Color("1a1418")
		stone.add_child(pillar)

		# Glowing Rune
		var rune := Polygon2D.new()
		rune.polygon = PackedVector2Array([
			Vector2(0, -18), Vector2(3, -10), Vector2(0, -2), Vector2(-3, -10)
		])
		var rune_color := VisualTheme.EMBER if biome == 1 else VisualTheme.HP_ROSE
		rune.color = rune_color
		stone.add_child(rune)

		var glow := Polygon2D.new()
		var gpts := PackedVector2Array()
		for i in 12:
			var a := TAU * float(i) / 12.0
			gpts.append(Vector2(cos(a), sin(a)) * 14.0)
		glow.polygon = gpts
		glow.position = Vector2(0, -10)
		glow.color = Color(rune_color.r, rune_color.g, rune_color.b, 0.25)
		stone.add_child(glow)


static func _add_lanterns(root: Node2D, path_points: PackedVector2Array, biome: int) -> void:
	if path_points.size() < 2:
		return
	for i in range(1, path_points.size() - 1):
		var p: Vector2 = path_points[i]
		var prev: Vector2 = path_points[i - 1]
		var nxt: Vector2 = path_points[i + 1]
		var tangent := (nxt - prev).normalized()
		var normal := Vector2(-tangent.y, tangent.x)
		var side := 1.0 if i % 2 == 0 else -1.0
		_spawn_lantern(root, p + normal * 52.0 * side, biome)


static func _spawn_lantern(root: Node2D, pos: Vector2, biome: int) -> void:
	var holder := Node2D.new()
	holder.position = pos
	holder.z_index = -3
	root.add_child(holder)

	var lamp_color := VisualTheme.EMBER if biome == 1 else Color(1.3, 0.45, 0.2)

	var pole := Polygon2D.new()
	pole.polygon = PackedVector2Array([
		Vector2(-3, 10), Vector2(3, 10), Vector2(2, -22), Vector2(-2, -22)
	])
	pole.color = Color("221a15")
	holder.add_child(pole)

	var lamp := Polygon2D.new()
	lamp.polygon = PackedVector2Array([
		Vector2(0, -34), Vector2(9, -22), Vector2(6, -13), Vector2(-6, -13), Vector2(-9, -22)
	])
	lamp.color = lamp_color
	holder.add_child(lamp)

	var glow := Polygon2D.new()
	var gpts := PackedVector2Array()
	for i in 16:
		var a := TAU * float(i) / 16.0
		gpts.append(Vector2(cos(a), sin(a)) * 36.0)
	glow.polygon = gpts
	glow.position = Vector2(0, -22)
	glow.color = Color(lamp_color.r, lamp_color.g, lamp_color.b, 0.28)
	holder.add_child(glow)

	var particles := CPUParticles2D.new()
	particles.amount = 8
	particles.lifetime = 2.4
	particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	particles.emission_sphere_radius = 5.0
	particles.position = Vector2(0, -22)
	particles.direction = Vector2(0, -1)
	particles.spread = 45.0
	particles.gravity = Vector2(0, -8)
	particles.initial_velocity_min = 6.0
	particles.initial_velocity_max = 16.0
	particles.scale_amount_min = 1.2
	particles.scale_amount_max = 2.5
	particles.color = Color(lamp_color.r, lamp_color.g, lamp_color.b, 0.65)
	holder.add_child(particles)


static func _add_path_centerline(root: Node2D, path_points: PackedVector2Array, biome: int) -> void:
	var line := Line2D.new()
	line.points = path_points
	line.width = 4.0
	var col := VisualTheme.EMBER if biome == 1 else Color(1.2, 0.45, 0.2)
	line.default_color = Color(col.r, col.g, col.b, 0.24)
	line.z_index = -4
	line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	line.end_cap_mode = Line2D.LINE_CAP_ROUND
	root.add_child(line)


static func _polish_base(level: Node2D, biome: int) -> void:
	var marker := level.get_node_or_null("BaseMarker")
	if marker == null or not (marker is Polygon2D):
		return
	var base := marker as Polygon2D
	base.color = VisualTheme.BASE_CORE if biome == 1 else Color(1.3, 0.6, 0.2)
	base.polygon = PackedVector2Array([
		Vector2(0, -24), Vector2(20, -10), Vector2(16, 18), Vector2(-16, 18), Vector2(-20, -10)
	])

	var ring := Line2D.new()
	ring.width = 2.5
	ring.default_color = Color(VisualTheme.GOLD.r, VisualTheme.GOLD.g, VisualTheme.GOLD.b, 0.75)
	ring.closed = true
	var pts := PackedVector2Array()
	for i in 24:
		var a := TAU * float(i) / 24.0
		pts.append(Vector2(cos(a), sin(a)) * 32.0)
	ring.points = pts
	base.add_child(ring)

	var label := Label.new()
	label.text = "RELIC"
	label.position = Vector2(-28, 22)
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_color", VisualTheme.GOLD)
	if VisualTheme.display_font:
		label.add_theme_font_override("font", VisualTheme.display_font)
	base.add_child(label)
