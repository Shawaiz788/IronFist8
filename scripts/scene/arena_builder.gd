class_name ArenaBuilder
extends Node3D

var _billboards: Array[StandardMaterial3D] = []
var _ring_mat: StandardMaterial3D
var _vfx_root: Node3D
var _active_vfx: Array[Dictionary] = []
var _impact_light: OmniLight3D
var _impact_light_energy: float = 0.0
var _spot_main: SpotLight3D
var _time: float = 0.0

func _ready() -> void:
	_vfx_root = Node3D.new()
	add_child(_vfx_root)
	_build_environment()
	_build_lights()
	_build_arena_floor()
	_build_wall_barriers()
	_build_rooftop_props()
	_build_atmosphere_particles()

func _process(delta: float) -> void:
	_time += delta
	if _ring_mat:
		_ring_mat.emission_energy_multiplier = 2.0 + sin(_time * 2.8) * 0.45
	for i in range(_billboards.size()):
		var mat := _billboards[i]
		mat.emission_energy_multiplier = 1.8 + sin(_time * 2.1 + float(i) * 1.4) * 0.55

	# Decay dynamic hit-impact flash light
	if _impact_light and _impact_light_energy > 0.0:
		_impact_light_energy = maxf(0.0, _impact_light_energy - delta * 26.0)
		_impact_light.light_energy = _impact_light_energy

	# Update transient hit-spark / shockwave / dust VFX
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
			var sc: float = lerpf(float(fx["start_scale"]), float(fx["end_scale"]), pow(t, 0.65))
			node.scale = Vector3.ONE * sc
			var vel: Vector3 = fx.get("vel", Vector3.ZERO)
			if vel != Vector3.ZERO:
				node.position += vel * delta
				fx["vel"] = vel * (1.0 - delta * 4.5)
			node.rotate_z(delta * float(fx["spin"]))
			var mat: StandardMaterial3D = fx["mat"]
			if mat:
				var c: Color = mat.albedo_color
				c.a = clampf(1.0 - t * t, 0.0, 1.0)
				mat.albedo_color = c

func track_combat_midpoint(mid: Vector3) -> void:
	if _spot_main:
		_spot_main.look_at(Vector3(mid.x, 0.8, mid.z), Vector3.UP)

func _load_tex(res_path: String) -> Texture2D:
	if ResourceLoader.exists(res_path):
		return load(res_path) as Texture2D
	return null

func _build_environment() -> void:
	var is_mobile := OS.get_name() == "iOS" or OS.get_name() == "Android"
	var env := Environment.new()

	# Real photographic 360 Shanghai Neon Night City HDRI (CC0 Poly Haven)
	var hdri := _load_tex("res://assets/hdri/shanghai_bund_1k.hdr")
	if hdri != null:
		var sky_mat := PanoramaSkyMaterial.new()
		sky_mat.panorama = hdri
		sky_mat.energy_multiplier = 1.15
		var sky := Sky.new()
		sky.sky_material = sky_mat
		env.background_mode = Environment.BG_SKY
		env.sky = sky
		env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		env.ambient_light_sky_contribution = 0.85
		env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	else:
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color(0.03, 0.04, 0.08)
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(0.28, 0.34, 0.5)

	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.12
	env.tonemap_white = 4.0

	if not is_mobile:
		env.ssao_enabled = true
		env.ssao_radius = 0.65
		env.ssao_intensity = 1.4
		env.glow_enabled = true
		env.glow_normalized = true
		env.glow_intensity = 0.55
		env.glow_bloom = 0.18
		env.glow_hdr_threshold = 1.05
		env.fog_enabled = true
		env.fog_light_color = Color(0.08, 0.11, 0.22)
		env.fog_density = 0.009

	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

func _build_lights() -> void:
	# Strong angled stadium directional moonlight with crisp real-time shadows
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(0.92, 0.95, 1.0)
	sun.light_energy = 1.65
	sun.shadow_enabled = true
	sun.shadow_bias = 0.03
	sun.rotation_degrees = Vector3(-48.0, 24.0, 0.0)
	add_child(sun)

	# Overhead Tekken Tournament Spotlight that tracks the fighters!
	_spot_main = SpotLight3D.new()
	_spot_main.position = Vector3(0.0, 9.5, 3.2)
	_spot_main.light_color = Color(1.0, 0.96, 0.90)
	_spot_main.light_energy = 6.5
	_spot_main.spot_range = 22.0
	_spot_main.spot_angle = 38.0
	_spot_main.spot_attenuation = 1.2
	_spot_main.shadow_enabled = false
	add_child(_spot_main)
	_spot_main.look_at(Vector3(0.0, 0.8, 0.0), Vector3.UP)

	# Dramatic cyan / magenta Tekken rim lights to sculpt character silhouettes
	var rim_l := OmniLight3D.new()
	rim_l.position = Vector3(-6.5, 3.6, -4.5)
	rim_l.light_color = Color(0.14, 0.78, 1.0)
	rim_l.light_energy = 5.0
	rim_l.omni_range = 18.0
	add_child(rim_l)

	var rim_r := OmniLight3D.new()
	rim_r.position = Vector3(6.5, 3.6, -4.5)
	rim_r.light_color = Color(1.0, 0.20, 0.42)
	rim_r.light_energy = 5.0
	rim_r.omni_range = 18.0
	add_child(rim_r)

	# Dynamic impact flash light (flares on heavy hits, Electrics, Wall Splats!)
	_impact_light = OmniLight3D.new()
	_impact_light.position = Vector3(0.0, 1.5, 0.0)
	_impact_light.light_energy = 0.0
	_impact_light.omni_range = 9.0
	add_child(_impact_light)

func _build_arena_floor() -> void:
	var asph_diff := _load_tex("res://assets/textures/asphalt_diff.jpg")
	var asph_nor := _load_tex("res://assets/textures/asphalt_nor.jpg")
	var asph_rough := _load_tex("res://assets/textures/asphalt_rough.jpg")

	var metal_diff := _load_tex("res://assets/textures/metal_diff.jpg")
	var metal_nor := _load_tex("res://assets/textures/metal_nor.jpg")
	var metal_rough := _load_tex("res://assets/textures/metal_rough.jpg")

	# Outer Heavy Steel Rooftop Helipad Base
	var outer := MeshInstance3D.new()
	var outer_mesh := CylinderMesh.new()
	outer_mesh.top_radius = 12.2
	outer_mesh.bottom_radius = 12.8
	outer_mesh.height = 0.7
	outer_mesh.radial_segments = 24
	outer.mesh = outer_mesh
	outer.position = Vector3(0.0, -0.38, 0.0)
	var outer_mat := StandardMaterial3D.new()
	outer_mat.albedo_color = Color(0.28, 0.30, 0.36)
	if metal_diff:
		outer_mat.albedo_texture = metal_diff
		outer_mat.uv1_scale = Vector3(6.0, 6.0, 6.0)
	if metal_nor:
		outer_mat.normal_enabled = true
		outer_mat.normal_texture = metal_nor
		outer_mat.normal_scale = 1.2
	if metal_rough:
		outer_mat.roughness_texture = metal_rough
	outer_mat.metallic = 0.72
	outer_mat.roughness = 0.42
	outer.material_override = outer_mat
	add_child(outer)

	# Rain-Slicked Wet Asphalt Combat Deck (real 1K PBR Diffuse + Normal + Roughness!)
	var floor_inst := MeshInstance3D.new()
	var floor_mesh := CylinderMesh.new()
	floor_mesh.top_radius = CombatEngine.ARENA_RADIUS + 0.42
	floor_mesh.bottom_radius = CombatEngine.ARENA_RADIUS + 0.50
	floor_mesh.height = 0.14
	floor_mesh.radial_segments = 32
	floor_inst.mesh = floor_mesh
	floor_inst.position = Vector3(0.0, -0.07, 0.0)
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.55, 0.58, 0.68)
	if asph_diff:
		floor_mat.albedo_texture = asph_diff
		floor_mat.uv1_scale = Vector3(5.0, 5.0, 5.0)
	if asph_nor:
		floor_mat.normal_enabled = true
		floor_mat.normal_texture = asph_nor
		floor_mat.normal_scale = 1.15
	if asph_rough:
		floor_mat.roughness_texture = asph_rough
	# Rain-wet sheen reflects the Shanghai HDRI & neon lights!
	floor_mat.metallic = 0.28
	floor_mat.roughness = 0.30
	floor_mat.clearcoat_enabled = true
	floor_mat.clearcoat = 0.65
	floor_mat.clearcoat_roughness = 0.18
	floor_inst.material_override = floor_mat
	add_child(floor_inst)

	# Glowing crimson tournament ring marking Wall Splat boundary
	_ring_mat = StandardMaterial3D.new()
	_ring_mat.albedo_color = Color(1.0, 0.20, 0.35)
	_ring_mat.emission_enabled = true
	_ring_mat.emission = Color(1.0, 0.16, 0.32)
	_ring_mat.emission_energy_multiplier = 2.2

	var ring_inst := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = CombatEngine.ARENA_RADIUS + 0.18
	torus.outer_radius = CombatEngine.ARENA_RADIUS + 0.34
	torus.rings = 32
	torus.ring_segments = 12
	ring_inst.mesh = torus
	ring_inst.position = Vector3(0.0, 0.015, 0.0)
	ring_inst.material_override = _ring_mat
	add_child(ring_inst)

	# Center tournament octagon markings (helps judge spacing & footsies!)
	var inner_mat := StandardMaterial3D.new()
	inner_mat.albedo_color = Color(0.18, 0.82, 1.0)
	inner_mat.emission_enabled = true
	inner_mat.emission = Color(0.14, 0.78, 1.0)
	inner_mat.emission_energy_multiplier = 1.6

	var inner_ring := MeshInstance3D.new()
	var inner_torus := TorusMesh.new()
	inner_torus.inner_radius = 2.55
	inner_torus.outer_radius = 2.63
	inner_torus.rings = 32
	inner_ring.mesh = inner_torus
	inner_ring.position = Vector3(0.0, 0.012, 0.0)
	inner_ring.material_override = inner_mat
	add_child(inner_ring)

	for ang in [0.0, PI * 0.25, PI * 0.5, PI * 0.75]:
		var bar := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(CombatEngine.ARENA_RADIUS * 1.9, 0.01, 0.045)
		bar.mesh = box
		bar.position = Vector3(0.0, 0.008, 0.0)
		bar.rotation.y = ang
		var bmat := StandardMaterial3D.new()
		bmat.albedo_color = Color(0.22, 0.32, 0.48)
		bmat.emission_enabled = true
		bmat.emission = Color(0.12, 0.45, 0.75)
		bmat.emission_energy_multiplier = 0.75
		bar.material_override = bmat
		add_child(bar)

func _build_wall_barriers() -> void:
	var metal_diff := _load_tex("res://assets/textures/metal_diff.jpg")
	var metal_nor := _load_tex("res://assets/textures/metal_nor.jpg")

	var pillar_mat := StandardMaterial3D.new()
	pillar_mat.albedo_color = Color(0.35, 0.38, 0.46)
	if metal_diff:
		pillar_mat.albedo_texture = metal_diff
	if metal_nor:
		pillar_mat.normal_enabled = true
		pillar_mat.normal_texture = metal_nor
	pillar_mat.metallic = 0.85
	pillar_mat.roughness = 0.28

	var rail_mat := StandardMaterial3D.new()
	rail_mat.albedo_color = Color(0.18, 0.82, 1.0, 0.32)
	rail_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rail_mat.emission_enabled = true
	rail_mat.emission = Color(0.18, 0.82, 1.0)
	rail_mat.emission_energy_multiplier = 1.65

	var segs := 12
	var r := CombatEngine.ARENA_RADIUS + 0.45
	for i in range(segs):
		var a1 := (TAU / float(segs)) * float(i)
		var a2 := (TAU / float(segs)) * float(i + 1)
		var p1 := Vector3(cos(a1) * r, 0.0, sin(a1) * r)
		var p2 := Vector3(cos(a2) * r, 0.0, sin(a2) * r)

		var is_front := p1.z > 2.6 and p2.z > 2.6
		var h := 0.38 if is_front else 1.75

		var pillar := MeshInstance3D.new()
		var pmesh := BoxMesh.new()
		pmesh.size = Vector3(0.28, h, 0.28)
		pillar.mesh = pmesh
		pillar.position = Vector3(p1.x, h * 0.5, p1.z)
		pillar.rotation.y = -a1
		pillar.material_override = pillar_mat
		add_child(pillar)

		# Glowing red beacon tip on each steel pillar
		var tip := MeshInstance3D.new()
		var tm := BoxMesh.new()
		tm.size = Vector3(0.30, 0.08, 0.30)
		tip.mesh = tm
		tip.position = Vector3(p1.x, h + 0.04, p1.z)
		tip.rotation.y = -a1
		tip.material_override = _ring_mat
		add_child(tip)

		if not is_front:
			var mid := (p1 + p2) * 0.5
			var seg_len := p1.distance_to(p2)
			for ry in [0.65, 1.35]:
				var rail := MeshInstance3D.new()
				var rmesh := BoxMesh.new()
				rmesh.size = Vector3(seg_len, 0.09, 0.04)
				rail.mesh = rmesh
				rail.position = Vector3(mid.x, ry, mid.z)
				rail.look_at_from_position(rail.position, Vector3(0.0, ry, 0.0), Vector3.UP)
				rail.rotate_object_local(Vector3.UP, PI * 0.5)
				rail.material_override = rail_mat
				add_child(rail)

func _build_rooftop_props() -> void:
	# Overhead Neo-Shibuya Tournament Truss Arch & Neon Sponsor Panels behind the stage
	var metal_mat := StandardMaterial3D.new()
	metal_mat.albedo_color = Color(0.14, 0.16, 0.22)
	metal_mat.metallic = 0.85
	metal_mat.roughness = 0.3

	for sx in [-6.8, 6.8]:
		var tower := MeshInstance3D.new()
		var tm := BoxMesh.new()
		tm.size = Vector3(0.55, 7.2, 0.55)
		tower.mesh = tm
		tower.position = Vector3(sx, 3.6, -7.8)
		tower.material_override = metal_mat
		add_child(tower)

	var crossbar := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(14.4, 0.45, 0.55)
	crossbar.mesh = cm
	crossbar.position = Vector3(0.0, 7.1, -7.8)
	crossbar.material_override = metal_mat
	add_child(crossbar)

	# Glowing Tournament Neon Signs on the overhead arch
	var sign_colors := [Color(1.0, 0.18, 0.36), Color(0.14, 0.82, 1.0), Color(0.76, 0.28, 1.0)]
	for i in range(3):
		var panel := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(3.8, 1.05, 0.12)
		panel.mesh = pm
		panel.position = Vector3((float(i) - 1.0) * 4.4, 6.2, -7.45)
		var smat := StandardMaterial3D.new()
		var c: Color = sign_colors[i]
		smat.albedo_color = c
		smat.emission_enabled = true
		smat.emission = c
		smat.emission_energy_multiplier = 2.0
		panel.material_override = smat
		_billboards.append(smat)
		add_child(panel)

func _build_atmosphere_particles() -> void:
	# Fine night rain / glowing neon sparks drifting over the rooftop
	var p := CPUParticles3D.new()
	p.position = Vector3(0.0, 8.0, -1.0)
	p.amount = 90
	p.lifetime = 2.2
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(10.0, 1.5, 8.0)
	p.direction = Vector3(0.18, -1.0, 0.0)
	p.spread = 5.0
	p.gravity = Vector3(0.0, -6.5, 0.0)
	p.initial_velocity_min = 4.5
	p.initial_velocity_max = 7.5

	var drop := BoxMesh.new()
	drop.size = Vector3(0.016, 0.38, 0.016)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.68, 0.88, 1.0, 0.42)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drop.material = mat
	p.mesh = drop
	add_child(p)

func spawn_dust(pos: Vector3, count: int = 5) -> void:
	for _i in range(count):
		var puff := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.18
		sm.height = 0.36
		puff.mesh = sm
		puff.position = pos + Vector3(randf_range(-0.3, 0.3), 0.12, randf_range(-0.3, 0.3))
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.65, 0.70, 0.80, 0.45)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		puff.material_override = mat
		_vfx_root.add_child(puff)
		_active_vfx.append({
			"node": puff,
			"mat": mat,
			"age": 0.0,
			"life": 0.38,
			"start_scale": 0.5,
			"end_scale": 2.4,
			"vel": Vector3(randf_range(-1.6, 1.6), randf_range(0.5, 1.5), randf_range(-1.6, 1.6)),
			"spin": 2.0
		})

func spawn_hit_vfx(pos: Vector3, color: Color, is_electric: bool, is_heavy: bool, is_block: bool, scale_mult: float = 1.0) -> void:
	# Flash dynamic impact light right at the collision point!
	if _impact_light:
		_impact_light.position = pos
		_impact_light.light_color = color
		_impact_light_energy = 11.0 if (is_electric or is_heavy) else 5.5
		_impact_light.light_energy = _impact_light_energy

	# 1. Core bright flash sphere
	var core := MeshInstance3D.new()
	var csm := SphereMesh.new()
	csm.radius = 0.22 if is_heavy else 0.14
	csm.height = csm.radius * 2.0
	core.mesh = csm
	core.position = pos
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color.WHITE
	cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cmat.emission_enabled = true
	cmat.emission = color
	cmat.emission_energy_multiplier = 4.5
	core.material_override = cmat
	_vfx_root.add_child(core)
	_active_vfx.append({
		"node": core, "mat": cmat, "age": 0.0, "life": 0.14,
		"start_scale": 0.7 * scale_mult, "end_scale": 2.4 * scale_mult, "vel": Vector3.ZERO, "spin": 0.0
	})

	# 2. Expanding Tekken Shockwave Ring
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.24
	tm.outer_radius = 0.35 if is_heavy else 0.28
	tm.rings = 20
	ring.mesh = tm
	ring.position = pos
	ring.rotation = Vector3(PI * 0.5, randf() * TAU, 0.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 3.5 if is_electric else 2.6
	ring.material_override = mat
	_vfx_root.add_child(ring)
	_active_vfx.append({
		"node": ring, "mat": mat, "age": 0.0,
		"life": 0.28 if is_heavy else 0.18,
		"start_scale": 0.4 * scale_mult,
		"end_scale": (2.9 if is_heavy else 1.75) * scale_mult,
		"vel": Vector3.ZERO, "spin": 9.0
	})

	# 3. Flying Directional Sparks / Jagged Electric Bolts
	var shard_count := 12 if (is_electric or is_heavy) else (6 if is_block else 7)
	for i in range(shard_count):
		var shard := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.04 if is_electric else 0.06, 0.72 if is_electric else 0.38, 0.04)
		shard.mesh = bm
		var dir := Vector3(randf_range(-1.0, 1.0), randf_range(-0.6, 1.0), randf_range(-1.0, 1.0)).normalized()
		shard.position = pos + dir * 0.12
		shard.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
		var smat := StandardMaterial3D.new()
		smat.albedo_color = Color.WHITE if (i % 2 == 0 and is_electric) else color
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smat.emission_enabled = true
		smat.emission = color
		smat.emission_energy_multiplier = 4.2 if is_electric else 2.8
		shard.material_override = smat
		_vfx_root.add_child(shard)
		_active_vfx.append({
			"node": shard, "mat": smat, "age": 0.0,
			"life": 0.28 if is_electric else 0.22,
			"start_scale": 0.65 * scale_mult,
			"end_scale": 0.15 * scale_mult,
			"vel": dir * (7.5 if is_heavy else 4.8),
			"spin": randf_range(-18.0, 18.0)
		})
