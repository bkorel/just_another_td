class_name UnitVisuals
extends RefCounted

## Procedural silhouettes for towers & monster enemies with rich details & readable silhouettes.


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


# =========================================================================
# TOWERS
# =========================================================================

static func build_archer(parent: Node2D) -> Dictionary:
	var root := Node2D.new()
	root.name = "VisualRoot"
	parent.add_child(root)

	# Ground shadow
	add_circle_poly(root, 20.0, Color(0, 0, 0, 0.38), 95, 20).position = Vector2(0, 16)

	# Ornate Stone Pedestal
	add_poly(root, PackedVector2Array([
		Vector2(-20, 16), Vector2(20, 16), Vector2(15, 26), Vector2(-15, 26)
	]), VisualTheme.ARCHER_STONE.darkened(0.2), 98)
	add_poly(root, PackedVector2Array([
		Vector2(-18, 6), Vector2(18, 6), Vector2(20, 16), Vector2(-20, 16)
	]), VisualTheme.ARCHER_STONE, 99)
	# Bronze corner rivets
	add_circle_poly(root, 2.5, VisualTheme.COPPER, 100).position = Vector2(-15, 14)
	add_circle_poly(root, 2.5, VisualTheme.COPPER, 100).position = Vector2(15, 14)

	# Turret Body / Cloaked Watchtower
	var body := add_poly(root, PackedVector2Array([
		Vector2(0, -26), Vector2(15, 4), Vector2(8, 14), Vector2(-8, 14), Vector2(-15, 4)
	]), VisualTheme.ARCHER_BODY, 101)

	# Hood / Crenellation
	add_poly(root, PackedVector2Array([
		Vector2(0, -30), Vector2(12, -14), Vector2(0, -9), Vector2(-12, -14)
	]), VisualTheme.ARCHER_BODY.lightened(0.18), 102)

	# Recurve Double-Bow (aimable/animatable)
	var bow_container := Node2D.new()
	bow_container.name = "BowContainer"
	bow_container.position = Vector2(0, -6)
	root.add_child(bow_container)

	var bow := Line2D.new()
	bow.width = 3.2
	bow.default_color = VisualTheme.COPPER.lightened(0.2)
	bow.z_index = 103
	var bow_pts := PackedVector2Array()
	for i in 14:
		var t := float(i) / 13.0
		var ang := -PI * 0.6 + PI * 1.2 * t
		bow_pts.append(Vector2(cos(ang), sin(ang)) * 20.0 + Vector2(10, 0))
	bow.points = bow_pts
	bow_container.add_child(bow)

	# Glowing Bowstring
	var string_line := Line2D.new()
	string_line.width = 1.5
	string_line.default_color = Color(VisualTheme.EMBER.r, VisualTheme.EMBER.g, VisualTheme.EMBER.b, 0.75)
	string_line.z_index = 103
	string_line.points = PackedVector2Array([bow_pts[0], Vector2(4, 0), bow_pts[bow_pts.size() - 1]])
	bow_container.add_child(string_line)

	# Ember Rune Core / Gem (pulsing focus)
	var gem := add_poly(root, PackedVector2Array([
		Vector2(0, -10), Vector2(6, 0), Vector2(0, 8), Vector2(-6, 0)
	]), VisualTheme.ARCHER_ACCENT, 104)
	add_circle_poly(root, 3.5, Color(1.3, 1.05, 0.6), 105).position = Vector2(0, -1)

	# Magic Focusing Aura Ring
	var aura := add_ring(root, 28.0, Color(VisualTheme.EMBER.r, VisualTheme.EMBER.g, VisualTheme.EMBER.b, 0.4), 2.0, 96)

	return {"root": root, "body": body, "accent": gem, "bow": bow_container, "aura": aura}


static func build_frost(parent: Node2D) -> Dictionary:
	var root := Node2D.new()
	root.name = "VisualRoot"
	parent.add_child(root)

	# Ground shadow
	add_circle_poly(root, 20.0, Color(0, 0, 0, 0.38), 95, 20).position = Vector2(0, 16)

	# Frozen runic plinth
	add_poly(root, PackedVector2Array([
		Vector2(-19, 16), Vector2(19, 16), Vector2(14, 26), Vector2(-14, 26)
	]), VisualTheme.FROST_STONE.darkened(0.18), 98)
	add_poly(root, PackedVector2Array([
		Vector2(-17, 8), Vector2(17, 8), Vector2(19, 16), Vector2(-19, 16)
	]), VisualTheme.FROST_STONE, 99)

	# Frost Spire Tower
	var body := add_poly(root, PackedVector2Array([
		Vector2(-16, 8), Vector2(16, 8), Vector2(12, -8), Vector2(0, -16), Vector2(-12, -8)
	]), VisualTheme.FROST_BODY, 100)

	# Orbiting Ice Shards Container
	var shards_node := Node2D.new()
	shards_node.name = "ShardsNode"
	shards_node.position = Vector2(0, -4)
	root.add_child(shards_node)

	# 4 sharp ice crystals orbiting
	var shard_angles := [0.0, PI * 0.5, PI, PI * 1.5]
	for a in shard_angles:
		var sp := add_poly(shards_node, PackedVector2Array([
			Vector2(0, -9), Vector2(4, 0), Vector2(0, 7), Vector2(-4, 0)
		]), VisualTheme.FROST_CRYSTAL.lightened(0.15), 102)
		sp.position = Vector2(cos(a) * 18.0, sin(a) * 10.0)

	# Central floating glacial crystal diamond
	var crystal := add_poly(root, PackedVector2Array([
		Vector2(0, -28), Vector2(12, -4), Vector2(0, 16), Vector2(-12, -4)
	]), VisualTheme.FROST_CRYSTAL, 104)
	add_poly(root, PackedVector2Array([
		Vector2(0, -18), Vector2(6, -4), Vector2(0, 8), Vector2(-6, -4)
	]), Color(1.1, 1.25, 1.4, 0.95), 105)

	# Frost Aura Ring
	var aura := add_ring(root, 26.0, Color(VisualTheme.FROST.r, VisualTheme.FROST.g, VisualTheme.FROST.b, 0.5), 2.2, 96)

	return {"root": root, "body": body, "crystal": crystal, "shards": shards_node, "aura": aura}


static func build_mortar(parent: Node2D) -> Dictionary:
	var root := Node2D.new()
	root.name = "VisualRoot"
	parent.add_child(root)

	# Ground shadow
	add_circle_poly(root, 24.0, Color(0, 0, 0, 0.42), 95, 20).position = Vector2(0, 16)

	# Heavy Iron Fortified Platform
	add_poly(root, PackedVector2Array([
		Vector2(-22, 16), Vector2(22, 16), Vector2(16, 26), Vector2(-16, 26)
	]), Color("1f1816"), 98)
	add_poly(root, PackedVector2Array([
		Vector2(-20, 6), Vector2(20, 6), Vector2(22, 16), Vector2(-22, 16)
	]), Color("332420"), 99)
	# Heavy corner bolts
	add_circle_poly(root, 3.0, Color(VisualTheme.EMBER.r, VisualTheme.EMBER.g, VisualTheme.EMBER.b, 0.9), 100).position = Vector2(-16, 14)
	add_circle_poly(root, 3.0, Color(VisualTheme.EMBER.r, VisualTheme.EMBER.g, VisualTheme.EMBER.b, 0.9), 100).position = Vector2(16, 14)

	# Magma Furnace Body
	var body := add_poly(root, PackedVector2Array([
		Vector2(-18, 6), Vector2(18, 6), Vector2(14, -12), Vector2(-14, -12)
	]), Color("422a24"), 101)

	# Molten Grate / Core
	var grate := add_poly(root, PackedVector2Array([
		Vector2(-8, 2), Vector2(8, 2), Vector2(6, -6), Vector2(-6, -6)
	]), Color(1.4, 0.55, 0.15), 102)

	# Aimable Heavy Cannon / Mortar Barrel
	var barrel_container := Node2D.new()
	barrel_container.name = "BarrelContainer"
	barrel_container.position = Vector2(0, -6)
	root.add_child(barrel_container)

	# Heavy Barrel Tube
	var barrel := add_poly(barrel_container, PackedVector2Array([
		Vector2(-7, 4), Vector2(18, 4), Vector2(20, -10), Vector2(15, -12), Vector2(-7, -8)
	]), Color("2c2422"), 103)
	# Muzzle Rim
	add_poly(barrel_container, PackedVector2Array([
		Vector2(16, 6), Vector2(22, 6), Vector2(22, -14), Vector2(16, -14)
	]), VisualTheme.COPPER.lightened(0.1), 104)

	# Molten Ember Glow inside muzzle
	var muzzle_glow := add_circle_poly(barrel_container, 4.0, Color(1.4, 0.8, 0.2), 105)
	muzzle_glow.position = Vector2(20, -4)

	# Fiery Blast Aura Ring
	var aura := add_ring(root, 30.0, Color(1.3, 0.5, 0.15, 0.45), 2.2, 96)

	return {"root": root, "body": body, "grate": grate, "barrel": barrel_container, "aura": aura}


# =========================================================================
# MONSTERS
# =========================================================================

static func build_enemy(parent: Node2D, enemy_type: int, base_color: Color) -> Dictionary:
	var root := Node2D.new()
	root.name = "MonsterRoot"
	parent.add_child(root)

	var body: Polygon2D
	var eyes: Array[Polygon2D] = []
	var extra: Dictionary = {}
	var dark := base_color.darkened(0.45)
	var light := base_color.lightened(0.28)

	match enemy_type:
		1: # RUNNER — Bone Raptor: long snout, jaws, two sprinting legs, whipping tail
			add_circle_poly(root, 16.0, Color(0, 0, 0, 0.4), 7, 16).position = Vector2(-2, 10)

			extra["leg_l"] = add_poly(root, PackedVector2Array([
				Vector2(-2, 6), Vector2(4, 6), Vector2(8, 16), Vector2(2, 16)
			]), dark, 8)
			extra["leg_r"] = add_poly(root, PackedVector2Array([
				Vector2(4, 6), Vector2(10, 6), Vector2(16, 15), Vector2(9, 15)
			]), dark.lightened(0.1), 8)

			# Outline body
			add_poly(root, PackedVector2Array([
				Vector2(22, -4), Vector2(14, -12), Vector2(0, -14), Vector2(-14, -8),
				Vector2(-20, 0), Vector2(-14, 8), Vector2(4, 10), Vector2(18, 6)
			]), dark, 9)
			body = add_poly(root, PackedVector2Array([
				Vector2(20, -3), Vector2(12, -10), Vector2(0, -12), Vector2(-12, -6),
				Vector2(-18, 0), Vector2(-12, 6), Vector2(4, 8), Vector2(16, 4)
			]), base_color, 10)
			add_poly(root, PackedVector2Array([
				Vector2(8, -8), Vector2(16, -2), Vector2(6, 2)
			]), light, 11)

			# Open jaws
			add_poly(root, PackedVector2Array([
				Vector2(16, -4), Vector2(26, -6), Vector2(24, -1), Vector2(16, 0)
			]), base_color.lightened(0.1), 12)
			add_poly(root, PackedVector2Array([
				Vector2(16, 1), Vector2(24, 2), Vector2(22, 6), Vector2(14, 4)
			]), dark, 12)
			add_poly(root, PackedVector2Array([Vector2(20, -4), Vector2(23, -5), Vector2(21, -1)]), Color(1.25, 1.2, 1.0), 13)
			add_poly(root, PackedVector2Array([Vector2(19, 2), Vector2(22, 3), Vector2(20, 5)]), Color(1.25, 1.2, 1.0), 13)

			# Dorsal blades
			add_poly(root, PackedVector2Array([Vector2(-6, -10), Vector2(-2, -20), Vector2(2, -10)]), light, 12)
			add_poly(root, PackedVector2Array([Vector2(4, -10), Vector2(8, -18), Vector2(12, -8)]), light, 12)

			var tail := add_poly(root, PackedVector2Array([
				Vector2(-16, -2), Vector2(-28, -12), Vector2(-34, -6), Vector2(-18, 4)
			]), dark, 8)
			extra["tail"] = tail

			var eye1 := add_circle_poly(root, 3.2, Color(1.5, 0.18, 0.12), 14)
			eye1.position = Vector2(10, -6)
			add_circle_poly(root, 1.2, Color(1.3, 1.3, 1.2), 15).position = Vector2(11, -6)
			eyes.append(eye1)

		2: # TANK — Runic Golem: slab legs, stone fists, cracked magma core, horned helm
			add_circle_poly(root, 24.0, Color(0, 0, 0, 0.48), 7, 18).position = Vector2(0, 14)

			extra["leg_l"] = add_poly(root, PackedVector2Array([
				Vector2(-14, 8), Vector2(-4, 8), Vector2(-2, 22), Vector2(-16, 22)
			]), dark, 8)
			extra["leg_r"] = add_poly(root, PackedVector2Array([
				Vector2(4, 8), Vector2(14, 8), Vector2(16, 22), Vector2(2, 22)
			]), dark.lightened(0.08), 8)

			extra["arm_l"] = add_poly(root, PackedVector2Array([
				Vector2(-18, -6), Vector2(-10, -2), Vector2(-16, 12), Vector2(-24, 10)
			]), dark, 9)
			extra["arm_r"] = add_poly(root, PackedVector2Array([
				Vector2(18, -6), Vector2(10, -2), Vector2(16, 12), Vector2(24, 10)
			]), dark, 9)

			add_poly(root, PackedVector2Array([
				Vector2(0, -22), Vector2(18, -12), Vector2(20, 10), Vector2(12, 16),
				Vector2(-12, 16), Vector2(-20, 10), Vector2(-18, -12)
			]), dark, 9)
			body = add_poly(root, PackedVector2Array([
				Vector2(0, -20), Vector2(16, -10), Vector2(18, 8), Vector2(10, 14),
				Vector2(-10, 14), Vector2(-18, 8), Vector2(-16, -10)
			]), base_color, 10)

			# Horned helm
			add_poly(root, PackedVector2Array([
				Vector2(-10, -18), Vector2(-16, -30), Vector2(-6, -22)
			]), dark, 12)
			add_poly(root, PackedVector2Array([
				Vector2(10, -18), Vector2(16, -30), Vector2(6, -22)
			]), dark, 12)
			add_poly(root, PackedVector2Array([
				Vector2(-8, -20), Vector2(0, -28), Vector2(8, -20)
			]), base_color.darkened(0.2), 12)

			var core := add_poly(root, PackedVector2Array([
				Vector2(0, -4), Vector2(8, 2), Vector2(0, 10), Vector2(-8, 2)
			]), Color(1.45, 0.75, 0.2), 13)
			extra["core"] = core
			add_circle_poly(root, 3.0, Color(1.6, 1.1, 0.4), 14).position = Vector2(0, 3)

			# Armor cracks
			add_poly(root, PackedVector2Array([
				Vector2(-6, -8), Vector2(-4, 6), Vector2(-2, -8)
			]), Color(1.3, 0.55, 0.15, 0.85), 12)

			var eye1 := add_poly(root, PackedVector2Array([
				Vector2(-8, -14), Vector2(-3, -14), Vector2(-5, -10)
			]), Color(1.5, 0.95, 0.2), 14)
			var eye2 := add_poly(root, PackedVector2Array([
				Vector2(3, -14), Vector2(8, -14), Vector2(5, -10)
			]), Color(1.5, 0.95, 0.2), 14)
			eyes.append(eye1)
			eyes.append(eye2)
			add_ring(root, 24.0, Color(base_color.r, base_color.g, base_color.b, 0.45), 2.0, 8)

		3: # ELITE — Archfiend: layered wings, tentacles, floating crown, burning gaze
			add_circle_poly(root, 28.0, Color(0.15, 0.02, 0.05, 0.5), 6, 20).position = Vector2(0, 14)

			var tent_l := add_poly(root, PackedVector2Array([
				Vector2(-8, 10), Vector2(-18, 22), Vector2(-10, 26), Vector2(-2, 12)
			]), dark, 7)
			var tent_r := add_poly(root, PackedVector2Array([
				Vector2(8, 10), Vector2(18, 22), Vector2(10, 26), Vector2(2, 12)
			]), dark, 7)
			extra["tent_l"] = tent_l
			extra["tent_r"] = tent_r

			var wings := add_poly(root, PackedVector2Array([
				Vector2(-16, -8), Vector2(-36, -28), Vector2(-32, -4), Vector2(-22, 14), Vector2(-10, 8)
			]), dark, 8)
			add_poly(root, PackedVector2Array([
				Vector2(16, -8), Vector2(36, -28), Vector2(32, -4), Vector2(22, 14), Vector2(10, 8)
			]), dark, 8)
			# Inner wing membrane
			add_poly(root, PackedVector2Array([
				Vector2(-16, -6), Vector2(-30, -20), Vector2(-26, 0), Vector2(-12, 6)
			]), Color(base_color.r, base_color.g * 0.4, base_color.b * 0.5, 0.7), 9)
			add_poly(root, PackedVector2Array([
				Vector2(16, -6), Vector2(30, -20), Vector2(26, 0), Vector2(12, 6)
			]), Color(base_color.r, base_color.g * 0.4, base_color.b * 0.5, 0.7), 9)
			extra["wings"] = wings

			add_poly(root, PackedVector2Array([
				Vector2(0, -24), Vector2(20, -8), Vector2(16, 20), Vector2(0, 24),
				Vector2(-16, 20), Vector2(-20, -8)
			]), dark, 9)
			body = add_poly(root, PackedVector2Array([
				Vector2(0, -22), Vector2(18, -6), Vector2(14, 18), Vector2(0, 22),
				Vector2(-14, 18), Vector2(-18, -6)
			]), base_color, 10)
			add_poly(root, PackedVector2Array([
				Vector2(0, -12), Vector2(8, 0), Vector2(0, 10), Vector2(-8, 0)
			]), light, 11)

			# Sweeping horns
			add_poly(root, PackedVector2Array([
				Vector2(-8, -18), Vector2(-22, -36), Vector2(-14, -18)
			]), Color("120e10"), 12)
			add_poly(root, PackedVector2Array([
				Vector2(8, -18), Vector2(22, -36), Vector2(14, -18)
			]), Color("120e10"), 12)

			var crown := add_poly(root, PackedVector2Array([
				Vector2(-14, -24), Vector2(-8, -38), Vector2(0, -28), Vector2(8, -38), Vector2(14, -24)
			]), VisualTheme.GOLD, 15)
			extra["crown"] = crown

			var eye1 := add_circle_poly(root, 3.4, Color(1.6, 0.15, 0.45), 14)
			eye1.position = Vector2(-6, -10)
			var eye2 := add_circle_poly(root, 3.4, Color(1.6, 0.15, 0.45), 14)
			eye2.position = Vector2(6, -10)
			add_circle_poly(root, 1.3, Color(1.4, 1.3, 1.1), 15).position = Vector2(-5, -11)
			add_circle_poly(root, 1.3, Color(1.4, 1.3, 1.1), 15).position = Vector2(7, -11)
			eyes.append(eye1)
			eyes.append(eye2)

			var aura := add_ring(root, 30.0, Color(base_color.r, base_color.g, base_color.b, 0.65), 2.6, 8)
			extra["aura"] = aura

		_: # BASIC — Horned Imp: ears, claws, two legs, pot belly, lantern eyes
			add_circle_poly(root, 16.0, Color(0, 0, 0, 0.4), 7, 16).position = Vector2(0, 12)

			extra["leg_l"] = add_poly(root, PackedVector2Array([
				Vector2(-8, 8), Vector2(-2, 8), Vector2(-1, 18), Vector2(-10, 18)
			]), dark, 8)
			extra["leg_r"] = add_poly(root, PackedVector2Array([
				Vector2(2, 8), Vector2(8, 8), Vector2(10, 18), Vector2(1, 18)
			]), dark.lightened(0.1), 8)

			extra["arm_l"] = add_poly(root, PackedVector2Array([
				Vector2(-12, -2), Vector2(-6, 2), Vector2(-14, 10), Vector2(-18, 6)
			]), dark, 9)
			extra["arm_r"] = add_poly(root, PackedVector2Array([
				Vector2(12, -2), Vector2(6, 2), Vector2(14, 10), Vector2(18, 6)
			]), dark, 9)

			add_poly(root, PackedVector2Array([
				Vector2(0, -18), Vector2(14, -2), Vector2(10, 14), Vector2(-10, 14), Vector2(-14, -2)
			]), dark, 9)
			body = add_poly(root, PackedVector2Array([
				Vector2(0, -16), Vector2(12, -2), Vector2(9, 12), Vector2(-9, 12), Vector2(-12, -2)
			]), base_color, 10)
			# Belly
			add_poly(root, PackedVector2Array([
				Vector2(0, -2), Vector2(6, 6), Vector2(0, 11), Vector2(-6, 6)
			]), light, 11)

			# Horns + bat ears
			add_poly(root, PackedVector2Array([
				Vector2(-8, -14), Vector2(-14, -28), Vector2(-3, -16)
			]), dark, 12)
			add_poly(root, PackedVector2Array([
				Vector2(8, -14), Vector2(14, -28), Vector2(3, -16)
			]), dark, 12)
			add_poly(root, PackedVector2Array([
				Vector2(-12, -10), Vector2(-20, -6), Vector2(-10, -4)
			]), base_color.darkened(0.15), 11)
			add_poly(root, PackedVector2Array([
				Vector2(12, -10), Vector2(20, -6), Vector2(10, -4)
			]), base_color.darkened(0.15), 11)

			var eye1 := add_circle_poly(root, 3.0, Color(1.5, 1.15, 0.2), 13)
			eye1.position = Vector2(-4, -6)
			var eye2 := add_circle_poly(root, 3.0, Color(1.5, 1.15, 0.2), 13)
			eye2.position = Vector2(4, -6)
			add_circle_poly(root, 1.1, Color(0.1, 0.05, 0.02), 14).position = Vector2(-4, -6)
			add_circle_poly(root, 1.1, Color(0.1, 0.05, 0.02), 14).position = Vector2(4, -6)
			eyes.append(eye1)
			eyes.append(eye2)

			# Fanged maw
			add_poly(root, PackedVector2Array([
				Vector2(-4, 2), Vector2(0, 8), Vector2(4, 2)
			]), Color(0.35, 0.08, 0.1), 12)
			add_poly(root, PackedVector2Array([
				Vector2(-2, 2), Vector2(0, 6), Vector2(2, 2)
			]), Color(1.25, 1.2, 1.0), 13)

	return {"root": root, "body": body, "eyes": eyes, "extra": extra}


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
