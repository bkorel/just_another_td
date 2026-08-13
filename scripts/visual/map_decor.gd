class_name MapDecor
extends RefCounted

## Procedural map dressing for the Lantern Ashes battlefield.


static func dress(level: Node2D, path_points: PackedVector2Array) -> void:
	var root := Node2D.new()
	root.name = "MapDecor"
	root.z_index = -8
	level.add_child(root)

	_add_vignette(level)
	_add_grass_patches(root)
	_add_lanterns(root, path_points)
	_add_path_centerline(root, path_points)
	_polish_base(level)


static func _add_vignette(level: Node2D) -> void:
	var overlay := CanvasLayer.new()
	overlay.layer = 5
	overlay.name = "VignetteLayer"
	level.add_child(overlay)

	var rect := ColorRect.new()
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.color = Color(0.02, 0.04, 0.04, 0.0)
	overlay.add_child(rect)

	# Gradient-like vignette using four edge ColorRects
	for i in 4:
		var edge := ColorRect.new()
		edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		edge.color = Color(0.02, 0.05, 0.04, 0.45)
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


static func _add_grass_patches(root: Node2D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for i in 48:
		var pos := Vector2(rng.randf_range(40, 1240), rng.randf_range(40, 680))
		# Keep clear of rough path corridor by skipping later if needed — decorative only.
		var patch := Polygon2D.new()
		var size := rng.randf_range(18, 42)
		var pts := PackedVector2Array()
		var sides := rng.randi_range(5, 7)
		for s in sides:
			var a := TAU * float(s) / float(sides) + rng.randf_range(-0.2, 0.2)
			var r := size * rng.randf_range(0.65, 1.1)
			pts.append(Vector2(cos(a), sin(a)) * r)
		patch.polygon = pts
		patch.position = pos
		patch.color = (VisualTheme.GRASS_A if i % 2 == 0 else VisualTheme.GRASS_B).lightened(0.08)
		patch.z_index = -9
		root.add_child(patch)


static func _add_lanterns(root: Node2D, path_points: PackedVector2Array) -> void:
	if path_points.size() < 2:
		return
	# Place lanterns slightly offset from key path vertices.
	for i in range(1, path_points.size() - 1):
		var p: Vector2 = path_points[i]
		var prev: Vector2 = path_points[i - 1]
		var nxt: Vector2 = path_points[i + 1]
		var tangent := (nxt - prev).normalized()
		var normal := Vector2(-tangent.y, tangent.x)
		var side := 1.0 if i % 2 == 0 else -1.0
		_spawn_lantern(root, p + normal * 48.0 * side)


static func _spawn_lantern(root: Node2D, pos: Vector2) -> void:
	var holder := Node2D.new()
	holder.position = pos
	holder.z_index = -3
	root.add_child(holder)

	var pole := Polygon2D.new()
	pole.polygon = PackedVector2Array([
		Vector2(-2, 8), Vector2(2, 8), Vector2(2, -18), Vector2(-2, -18)
	])
	pole.color = Color("2a221c")
	holder.add_child(pole)

	var lamp := Polygon2D.new()
	lamp.polygon = PackedVector2Array([
		Vector2(0, -30), Vector2(8, -18), Vector2(5, -11), Vector2(-5, -11), Vector2(-8, -18)
	])
	lamp.color = VisualTheme.EMBER
	holder.add_child(lamp)

	var glow := Polygon2D.new()
	var gpts := PackedVector2Array()
	for i in 16:
		var a := TAU * float(i) / 16.0
		gpts.append(Vector2(cos(a), sin(a)) * 30.0)
	glow.polygon = gpts
	glow.position = Vector2(0, -18)
	glow.color = Color(VisualTheme.EMBER.r, VisualTheme.EMBER.g, VisualTheme.EMBER.b, 0.22)
	holder.add_child(glow)

	var particles := CPUParticles2D.new()
	particles.amount = 6
	particles.lifetime = 2.2
	particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	particles.emission_sphere_radius = 4.0
	particles.position = Vector2(0, -18)
	particles.direction = Vector2(0, -1)
	particles.spread = 40.0
	particles.gravity = Vector2(0, -6)
	particles.initial_velocity_min = 4.0
	particles.initial_velocity_max = 12.0
	particles.scale_amount_min = 1.0
	particles.scale_amount_max = 2.0
	particles.color = Color(VisualTheme.EMBER.r, VisualTheme.EMBER.g, VisualTheme.EMBER.b, 0.55)
	holder.add_child(particles)


static func _add_path_centerline(root: Node2D, path_points: PackedVector2Array) -> void:
	var line := Line2D.new()
	line.points = path_points
	line.width = 3.0
	line.default_color = Color(VisualTheme.EMBER.r, VisualTheme.EMBER.g, VisualTheme.EMBER.b, 0.18)
	line.z_index = -4
	line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	line.end_cap_mode = Line2D.LINE_CAP_ROUND
	root.add_child(line)


static func _polish_base(level: Node2D) -> void:
	var marker := level.get_node_or_null("BaseMarker")
	if marker == null or not (marker is Polygon2D):
		return
	var base := marker as Polygon2D
	base.color = VisualTheme.BASE_CORE
	base.polygon = PackedVector2Array([
		Vector2(0, -22), Vector2(18, -8), Vector2(14, 16), Vector2(-14, 16), Vector2(-18, -8)
	])

	var ring := Line2D.new()
	ring.width = 2.0
	ring.default_color = Color(VisualTheme.GOLD.r, VisualTheme.GOLD.g, VisualTheme.GOLD.b, 0.65)
	ring.closed = true
	var pts := PackedVector2Array()
	for i in 24:
		var a := TAU * float(i) / 24.0
		pts.append(Vector2(cos(a), sin(a)) * 28.0)
	ring.points = pts
	base.add_child(ring)

	var label := Label.new()
	label.text = "RELIC"
	label.position = Vector2(-28, 20)
	label.add_theme_font_size_override("font_size", 11)
	label.add_theme_color_override("font_color", VisualTheme.GOLD)
	if VisualTheme.display_font:
		label.add_theme_font_override("font", VisualTheme.display_font)
	base.add_child(label)
