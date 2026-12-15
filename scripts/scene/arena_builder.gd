class_name ArenaBuilder
extends Node3D

var _billboards: Array[StandardMaterial3D] = []
var _ring_mat: StandardMaterial3D
var _vfx_root: Node3D
var _active_vfx: Array[Dictionary] = []
var _time: float = 0.0

func _ready() -> void:
	_vfx_root = Node3D.new()
	add_child(_vfx_root)
	_build_environment()
	_build_lights()
	_build_arena_floor()
	_build_wall_barriers()
	_build_city_skyline()
	_build_atmosphere_particles()

func _process(delta: float) -> void:
	_time += delta
	# Subtle neon pulse on ring & billboards
	if _ring_mat:
		_ring_mat.emission_energy_multiplier = 1.65 + sin(_time * 2.6) * 0.35
	for i in range(_billboards.size()):
		var mat := _billboards[i]
		mat.emission_energy_multiplier = 1.4 + sin(_time * 1.9 + float(i) * 1.3) * 0.45

	# Update transient hit-spark / shockwave VFX
	for i in range(_active_vfx.size() - 1, -1, -1):
		var fx: Dictionary = _active_vfx[i]
		fx["age"] = float(fx["age"]) + delta
		var life: float = fx["life"]
		var node: Node3D = fx["node"]
		if fx["age"] >= life:
			node.queue_free()
			_active_vfx.remove_at(i)
		else:
			var t: float = fx["age"] / life
			var sc: float = lerpf(float(fx["start_scale"]), float(fx["end_scale"]), t)
			node.scale = Vector3.ONE * sc
			node.rotate_z(delta * float(fx["spin"]))
			var mat: StandardMaterial3D = fx["mat"]
			if mat:
				var c: Color = mat.albedo_color
				c.a = clampf(1.0 - t, 0.0, 1.0)
				mat.albedo_color = c

func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.035, 0.04, 0.08)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.24, 0.28, 0.42)
	env.ambient_light_energy = 0.72
	env.fog_enabled = true
	env.fog_light_color = Color(0.05, 0.06, 0.12)
	env.fog_density = 0.016
	var is_mobile := OS.get_name() == "iOS" or OS.get_name() == "Android"
	env.glow_enabled = not is_mobile
	env.glow_intensity = 0.65
	env.glow_bloom = 0.25

	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

func _build_lights() -> void:
	# Main overhead stadium key light
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(0.95, 0.96, 1.0)
	sun.light_energy = 1.45
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-52.0, 28.0, 0.0)
	add_child(sun)

	# Left cyan neon rim light
	var rim_l := OmniLight3D.new()
	rim_l.position = Vector3(-8.0, 4.5, -5.0)
	rim_l.light_color = Color(0.18, 0.76, 1.0)
	rim_l.light_energy = 3.2
	rim_l.omni_range = 20.0
	add_child(rim_l)

	# Right crimson neon rim light
	var rim_r := OmniLight3D.new()
	rim_r.position = Vector3(8.0, 4.5, -5.0)
	rim_r.light_color = Color(1.0, 0.22, 0.42)
	rim_r.light_energy = 3.2
	rim_r.omni_range = 20.0
	add_child(rim_r)

	# Warm front fill so characters always read clearly
	var fill := OmniLight3D.new()
	fill.position = Vector3(0.0, 3.8, 7.5)
	fill.light_color = Color(1.0, 0.92, 0.85)
	fill.light_energy = 1.5
	fill.omni_range = 18.0
	add_child(fill)

func _build_arena_floor() -> void:
	# Outer dark rooftop deck
	var outer := MeshInstance3D.new()
	var outer_mesh := CylinderMesh.new()
	outer_mesh.top_radius = 12.5
	outer_mesh.bottom_radius = 13.0
	outer_mesh.height = 0.6
	outer_mesh.radial_segments = 16
	outer.mesh = outer_mesh
	outer.position = Vector3(0.0, -0.32, 0.0)
	var outer_mat := StandardMaterial3D.new()
	outer_mat.albedo_color = Color(0.07, 0.08, 0.12)
	outer_mat.metallic = 0.65
	outer_mat.roughness = 0.35
	outer.material_override = outer_mat
	add_child(outer)

	# Main Tekken Octagonal Combat Deck (exact ARENA_RADIUS + small margin)
	var floor_inst := MeshInstance3D.new()
	var floor_mesh := CylinderMesh.new()
	floor_mesh.top_radius = CombatEngine.ARENA_RADIUS + 0.45
	floor_mesh.bottom_radius = CombatEngine.ARENA_RADIUS + 0.55
	floor_mesh.height = 0.12
	floor_mesh.radial_segments = 16
	floor_inst.mesh = floor_mesh
	floor_inst.position = Vector3(0.0, -0.06, 0.0)
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.11, 0.12, 0.17)
	floor_mat.metallic = 0.55
	floor_mat.roughness = 0.22
	floor_inst.material_override = floor_mat
	add_child(floor_inst)

	# Glowing boundary ring marking Wall Splat zone
	_ring_mat = StandardMaterial3D.new()
	_ring_mat.albedo_color = Color(1.0, 0.22, 0.36)
	_ring_mat.emission_enabled = true
	_ring_mat.emission = Color(1.0, 0.18, 0.34)
	_ring_mat.emission_energy_multiplier = 1.8

	var ring_inst := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = CombatEngine.ARENA_RADIUS + 0.15
	torus.outer_radius = CombatEngine.ARENA_RADIUS + 0.32
	torus.rings = 24
	torus.ring_segments = 12
	ring_inst.mesh = torus
	ring_inst.position = Vector3(0.0, 0.02, 0.0)
	ring_inst.material_override = _ring_mat
	add_child(ring_inst)

	# Inner cyan arena circle + cross grid lines for spatial depth perception during sidesteps!
	var inner_mat := StandardMaterial3D.new()
	inner_mat.albedo_color = Color(0.18, 0.78, 1.0)
	inner_mat.emission_enabled = true
	inner_mat.emission = Color(0.15, 0.72, 1.0)
	inner_mat.emission_energy_multiplier = 1.25

	var inner_ring := MeshInstance3D.new()
	var inner_torus := TorusMesh.new()
	inner_torus.inner_radius = 2.65
	inner_torus.outer_radius = 2.74
	inner_torus.rings = 32
	inner_ring.mesh = inner_torus
	inner_ring.position = Vector3(0.0, 0.015, 0.0)
	inner_ring.material_override = inner_mat
	add_child(inner_ring)

	# Floor cross bars
	for ang in [0.0, PI * 0.25, PI * 0.5, PI * 0.75]:
		var bar := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(CombatEngine.ARENA_RADIUS * 1.92, 0.012, 0.06)
		bar.mesh = box
		bar.position = Vector3(0.0, 0.008, 0.0)
		bar.rotation.y = ang
		var bmat := StandardMaterial3D.new()
		bmat.albedo_color = Color(0.22, 0.26, 0.38)
		bmat.emission_enabled = true
		bmat.emission = Color(0.14, 0.32, 0.52)
		bmat.emission_energy_multiplier = 0.55
		bar.material_override = bmat
		add_child(bar)

func _build_wall_barriers() -> void:
	# 12 neon-lit cyber stanchions & energy rail bars marking the physical Wall Splat edge
	var pillar_mat := StandardMaterial3D.new()
	pillar_mat.albedo_color = Color(0.16, 0.18, 0.24)
	pillar_mat.metallic = 0.85
	pillar_mat.roughness = 0.25

	var rail_mat := StandardMaterial3D.new()
	rail_mat.albedo_color = Color(0.2, 0.85, 1.0, 0.35)
	rail_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rail_mat.emission_enabled = true
	rail_mat.emission = Color(0.18, 0.75, 1.0)
	rail_mat.emission_energy_multiplier = 1.2

	var segs := 12
	var r := CombatEngine.ARENA_RADIUS + 0.4
	for i in range(segs):
		var a1 := (TAU / float(segs)) * float(i)
		var a2 := (TAU / float(segs)) * float(i + 1)
		var p1 := Vector3(cos(a1) * r, 0.0, sin(a1) * r)
		var p2 := Vector3(cos(a2) * r, 0.0, sin(a2) * r)

		# Keep front camera lane low/open so it never blocks view!
		var is_front := p1.z > 3.2 and p2.z > 3.2
		var h := 0.45 if is_front else 1.55

		var pillar := MeshInstance3D.new()
		var pmesh := BoxMesh.new()
		pmesh.size = Vector3(0.22, h, 0.22)
		pillar.mesh = pmesh
		pillar.position = Vector3(p1.x, h * 0.5, p1.z)
		pillar.rotation.y = -a1
		pillar.material_override = pillar_mat
		add_child(pillar)

		if not is_front:
			var mid := (p1 + p2) * 0.5
			var seg_len := p1.distance_to(p2)
			var rail := MeshInstance3D.new()
			var rmesh := BoxMesh.new()
			rmesh.size = Vector3(seg_len, 0.12, 0.05)
			rail.mesh = rmesh
			rail.position = Vector3(mid.x, 1.25, mid.z)
			rail.look_at_from_position(rail.position, Vector3(0.0, 1.25, 0.0), Vector3.UP)
			rail.rotate_object_local(Vector3.UP, PI * 0.5)
			rail.material_override = rail_mat
			add_child(rail)

func _build_city_skyline() -> void:
	# Dramatic Neo-Shibuya backdrop skyscrapers & glowing billboards
	var building_mat := StandardMaterial3D.new()
	building_mat.albedo_color = Color(0.06, 0.07, 0.11)
	building_mat.metallic = 0.4
	building_mat.roughness = 0.6

	var neon_colors := [
		Color(1.0, 0.18, 0.42),
		Color(0.14, 0.82, 1.0),
		Color(0.76, 0.26, 1.0),
		Color(1.0, 0.65, 0.12)
	]

	var towers := [
		Vector3(-18.0, 0.0, -22.0),
		Vector3(-11.5, 0.0, -19.0),
		Vector3(-5.0, 0.0, -23.0),
		Vector3(2.5, 0.0, -20.0),
		Vector3(9.5, 0.0, -22.0),
		Vector3(16.5, 0.0, -19.5),
		Vector3(-21.0, 0.0, -10.0),
		Vector3(21.0, 0.0, -10.0),
		Vector3(-16.0, 0.0, -14.0),
		Vector3(15.0, 0.0, -14.0)
	]

	for i in range(towers.size()):
		var base: Vector3 = towers[i]
		var h := 14.0 + float((i * 7) % 15)
		var w := 3.6 + float((i * 3) % 3)

		var b := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(w, h, w)
		b.mesh = bm
		b.position = Vector3(base.x, h * 0.5 - 6.0, base.z)
		b.material_override = building_mat
		add_child(b)

		# Glowing billboard panel facing the arena
		var sign_mesh := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(w * 0.82, 2.2 + float(i % 3) * 1.1, 0.15)
		sign_mesh.mesh = sm
		sign_mesh.position = Vector3(base.x, 3.2 + float((i * 5) % 6), base.z + w * 0.52)

		var nmat := StandardMaterial3D.new()
		var nc: Color = neon_colors[i % neon_colors.size()]
		nmat.albedo_color = nc
		nmat.emission_enabled = true
		nmat.emission = nc
		nmat.emission_energy_multiplier = 1.6
		sign_mesh.material_override = nmat
		_billboards.append(nmat)
		add_child(sign_mesh)

func _build_atmosphere_particles() -> void:
	# Subtle drifting Neo-Shibuya neon embers / rain flecks
	var p := CPUParticles3D.new()
	p.position = Vector3(0.0, 7.0, -2.0)
	p.amount = 65
	p.lifetime = 3.2
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(11.0, 1.5, 9.0)
	p.direction = Vector3(0.15, -1.0, 0.0)
	p.spread = 8.0
	p.gravity = Vector3(0.0, -2.2, 0.0)
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 4.2

	var quad := BoxMesh.new()
	quad.size = Vector3(0.025, 0.24, 0.025)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.55, 0.85, 1.0, 0.55)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(0.4, 0.8, 1.0)
	mat.emission_energy_multiplier = 1.3
	quad.material = mat
	p.mesh = quad
	add_child(p)

func spawn_hit_vfx(pos: Vector3, color: Color, is_electric: bool, is_heavy: bool, is_block: bool, scale_mult: float = 1.0) -> void:
	# 1. Expanding Tekken impact ring!
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.22
	tm.outer_radius = 0.34 if is_heavy else 0.28
	tm.rings = 16
	ring.mesh = tm
	ring.position = pos
	ring.rotation = Vector3(PI * 0.5, randf() * TAU, 0.0)

	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 2.6 if is_electric else 2.0
	ring.material_override = mat
	_vfx_root.add_child(ring)
	_active_vfx.append({
		"node": ring,
		"mat": mat,
		"age": 0.0,
		"life": 0.28 if is_heavy else 0.20,
		"start_scale": 0.35 * scale_mult,
		"end_scale": (2.3 if is_heavy else 1.55) * scale_mult,
		"spin": 8.0
	})

	# 2. Starburst shards / lightning bolts!
	var shard_count := 8 if (is_electric or is_heavy) else (4 if is_block else 5)
	for i in range(shard_count):
		var shard := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.055 if is_electric else 0.08, 0.55 if is_electric else 0.36, 0.055)
		shard.mesh = bm
		shard.position = pos + Vector3(randf_range(-0.12, 0.12), randf_range(-0.12, 0.12), randf_range(-0.12, 0.12))
		shard.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)

		var smat := StandardMaterial3D.new()
		smat.albedo_color = Color.WHITE if (i % 2 == 0 and is_electric) else color
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smat.emission_enabled = true
		smat.emission = color
		smat.emission_energy_multiplier = 3.0 if is_electric else 2.2
		shard.material_override = smat
		_vfx_root.add_child(shard)
		_active_vfx.append({
			"node": shard,
			"mat": smat,
			"age": 0.0,
			"life": 0.24 if is_electric else 0.19,
			"start_scale": 0.5 * scale_mult,
			"end_scale": (2.2 if is_electric else 1.4) * scale_mult,
			"spin": randf_range(-14.0, 14.0)
		})
