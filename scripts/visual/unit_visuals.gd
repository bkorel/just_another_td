class_name UnitVisuals
extends RefCounted

## Procedural silhouettes for towers & enemies — readable without sprite packs.


static func add_circle_poly(parent: Node2D, radius: float, color: Color, z: int = 0, segments: int = 20) -> Polygon2D:
	var poly := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in segments:
		var a := TAU * float(i) / float(segments)
		pts.append(Vector2(cos(a), sin(a)) * radius)
	poly.polygon = pts
	poly.color = color
	poly.z_index = z
	parent.add_child(poly)
	return poly


static func add_ring(parent: Node2D, radius: float, color: Color, width: float = 2.0, z: int = 0, segments: int = 36) -> Line2D:
	var line := Line2D.new()
	line.width = width
	line.default_color = color
	line.z_index = z
	line.closed = true
	var pts := PackedVector2Array()
	for i in segments:
		var a := TAU * float(i) / float(segments)
		pts.append(Vector2(cos(a), sin(a)) * radius)
	line.points = pts
	parent.add_child(line)
	return line


static func add_poly(parent: Node2D, points: PackedVector2Array, color: Color, z: int = 0) -> Polygon2D:
	var poly := Polygon2D.new()
	poly.polygon = points
	poly.color = color
	poly.z_index = z
	parent.add_child(poly)
	return poly


static func build_archer(parent: Node2D) -> Dictionary:
	# Soft ground shadow for readability
	add_circle_poly(parent, 18.0, Color(0, 0, 0, 0.35), 97, 18).position = Vector2(0, 14)

	# Pedestal
	add_poly(parent, PackedVector2Array([
		Vector2(-18, 16), Vector2(18, 16), Vector2(13, 24), Vector2(-13, 24)
	]), VisualTheme.ARCHER_STONE.darkened(0.15), 98)
	add_poly(parent, PackedVector2Array([
		Vector2(-16, 6), Vector2(16, 6), Vector2(18, 16), Vector2(-18, 16)
	]), VisualTheme.ARCHER_STONE, 99)

	# Body / cloak
	var body := add_poly(parent, PackedVector2Array([
		Vector2(0, -24), Vector2(14, 4), Vector2(7, 12), Vector2(-7, 12), Vector2(-14, 4)
	]), VisualTheme.ARCHER_BODY, 101)

	# Hood
	add_poly(parent, PackedVector2Array([
		Vector2(0, -28), Vector2(11, -14), Vector2(0, -9), Vector2(-11, -14)
	]), VisualTheme.ARCHER_BODY.lightened(0.15), 102)

	# Bow arc
	var bow := Line2D.new()
	bow.width = 3.0
	bow.default_color = VisualTheme.COPPER.lightened(0.15)
	bow.z_index = 103
	var bow_pts := PackedVector2Array()
	for i in 12:
		var t := float(i) / 11.0
		var ang := -PI * 0.55 + PI * 1.1 * t
		bow_pts.append(Vector2(cos(ang), sin(ang)) * 18.0 + Vector2(9, -2))
	bow.points = bow_pts
	parent.add_child(bow)

	# Ember gem (bright readable core)
	var gem := add_poly(parent, PackedVector2Array([
		Vector2(0, -8), Vector2(5, 0), Vector2(0, 6), Vector2(-5, 0)
	]), VisualTheme.ARCHER_ACCENT, 104)
	add_circle_poly(parent, 3.0, Color(1.2, 0.95, 0.55), 105)

	var aura := add_ring(parent, 26.0, Color(VisualTheme.EMBER.r, VisualTheme.EMBER.g, VisualTheme.EMBER.b, 0.35), 2.0, 97)

	return {"body": body, "accent": gem, "aura": aura}


static func build_frost(parent: Node2D) -> Dictionary:
	add_circle_poly(parent, 17.0, Color(0, 0, 0, 0.35), 97, 18).position = Vector2(0, 14)

	add_poly(parent, PackedVector2Array([
		Vector2(-17, 16), Vector2(17, 16), Vector2(12, 24), Vector2(-12, 24)
	]), VisualTheme.FROST_STONE.darkened(0.12), 98)
	var body := add_poly(parent, PackedVector2Array([
		Vector2(-16, 8), Vector2(16, 8), Vector2(11, -8), Vector2(0, -14), Vector2(-11, -8)
	]), VisualTheme.FROST_BODY, 100)

	# Outer shards
	add_poly(parent, PackedVector2Array([
		Vector2(-20, -2), Vector2(-9, -12), Vector2(-6, 3)
	]), VisualTheme.FROST_CRYSTAL.darkened(0.2), 101)
	add_poly(parent, PackedVector2Array([
		Vector2(20, -2), Vector2(9, -12), Vector2(6, 3)
	]), VisualTheme.FROST_CRYSTAL.darkened(0.2), 101)

	var crystal := add_poly(parent, PackedVector2Array([
		Vector2(0, -24), Vector2(11, -2), Vector2(0, 14), Vector2(-11, -2)
	]), VisualTheme.FROST_CRYSTAL, 103)
	add_poly(parent, PackedVector2Array([
		Vector2(0, -16), Vector2(5, -2), Vector2(0, 8), Vector2(-5, -2)
	]), Color(0.95, 1.1, 1.25, 0.9), 104)

	var aura := add_ring(parent, 24.0, Color(VisualTheme.FROST.r, VisualTheme.FROST.g, VisualTheme.FROST.b, 0.45), 2.0, 97)

	return {"body": body, "crystal": crystal, "aura": aura}


static func build_enemy(parent: Node2D, enemy_type: int, base_color: Color) -> Dictionary:
	var body: Polygon2D
	var mark: Polygon2D = null

	match enemy_type:
		1: # RUNNER — sleek chevron
			body = add_poly(parent, PackedVector2Array([
				Vector2(14, 0), Vector2(-6, -9), Vector2(-2, 0), Vector2(-6, 9)
			]), base_color, 10)
			mark = add_poly(parent, PackedVector2Array([
				Vector2(4, 0), Vector2(-4, -3), Vector2(-2, 0), Vector2(-4, 3)
			]), base_color.lightened(0.35), 11)
		2: # TANK — heavy hex + plate
			body = add_poly(parent, PackedVector2Array([
				Vector2(0, -16), Vector2(14, -8), Vector2(14, 8), Vector2(0, 16), Vector2(-14, 8), Vector2(-14, -8)
			]), base_color, 10)
			mark = add_poly(parent, PackedVector2Array([
				Vector2(0, -8), Vector2(7, -4), Vector2(7, 4), Vector2(0, 8), Vector2(-7, 4), Vector2(-7, -4)
			]), base_color.darkened(0.2), 11)
			add_ring(parent, 18.0, base_color.lightened(0.15), 1.5, 9)
		3: # ELITE — crowned pentagon
			body = add_poly(parent, PackedVector2Array([
				Vector2(0, -16), Vector2(15, -4), Vector2(10, 14), Vector2(-10, 14), Vector2(-15, -4)
			]), base_color, 10)
			mark = add_poly(parent, PackedVector2Array([
				Vector2(-10, -14), Vector2(-5, -22), Vector2(0, -14), Vector2(5, -22), Vector2(10, -14)
			]), VisualTheme.GOLD, 12)
			add_ring(parent, 20.0, Color(base_color.r, base_color.g, base_color.b, 0.45), 2.0, 9)
		_: # BASIC — rounded diamond
			body = add_poly(parent, PackedVector2Array([
				Vector2(0, -12), Vector2(11, 0), Vector2(0, 12), Vector2(-11, 0)
			]), base_color, 10)
			mark = add_poly(parent, PackedVector2Array([
				Vector2(0, -5), Vector2(4, 0), Vector2(0, 5), Vector2(-4, 0)
			]), base_color.lightened(0.25), 11)

	return {"body": body, "mark": mark}


static func make_range_ring(parent: Node2D, radius: float, color: Color) -> Line2D:
	var line := Line2D.new()
	line.width = 2.0
	line.default_color = color
	line.visible = false
	line.z_index = 96
	var pts := PackedVector2Array()
	var steps := 56
	for i in steps + 1:
		var a := TAU * float(i) / float(steps)
		pts.append(Vector2(cos(a), sin(a)) * radius)
	line.points = pts
	parent.add_child(line)
	return line


static func rebuild_range_ring(line: Line2D, radius: float) -> void:
	if line == null:
		return
	var pts := PackedVector2Array()
	var steps := 56
	for i in steps + 1:
		var a := TAU * float(i) / float(steps)
		pts.append(Vector2(cos(a), sin(a)) * radius)
	line.points = pts
