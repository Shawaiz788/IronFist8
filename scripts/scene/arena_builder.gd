class_name ArenaBuilder
extends Node3D

var _vfx_root: Node3D
var _active_vfx: Array[Dictionary] = []
var _fans: Array[Node3D] = []
var _impact_light: OmniLight3D
var _impact_light_energy: float = 0.0
var _spot_main: SpotLight3D
var _time: float = 0.0

func _ready() -> void:
	_vfx_root = Node3D.new()
	add_child(_vfx_root)
	_build_environment()
	_build_lights()
	_build_wet_asphalt_floor()
	_build_vaulted_tunnel_architecture()
	_build_atmosphere_dust()

func _process(delta: float) -> void:
	_time += delta

	# Spin overhead tunnel exhaust turbines
	for fan in _fans:
		fan.rotate_z(delta * 4.2)

	# Decay dynamic hit-impact flash light
	if _impact_light and _impact_light_energy > 0.0:
		_impact_light_energy = maxf(0.0, _impact_light_energy - delta * 28.0)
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
		_spot_main.position = Vector3(lerpf(_spot_main.position.x, mid.x, 0.08), 5.9, 1.2)
		_spot_main.look_at(Vector3(mid.x, 0.9, mid.z), Vector3.UP)

func _load_tex(res_path: String) -> Texture2D:
	if ResourceLoader.exists(res_path):
		return load(res_path) as Texture2D
	return null

func _build_environment() -> void:
	var is_mobile := OS.get_name() == "iOS" or OS.get_name() == "Android"
	var env := Environment.new()

	var hdri := _load_tex("res://assets/hdri/shanghai_bund_1k.hdr")
	if hdri != null:
		var sky_mat := PanoramaSkyMaterial.new()
		sky_mat.panorama = hdri
		sky_mat.energy_multiplier = 0.85
		var sky := Sky.new()
		sky.sky_material = sky_mat
		env.background_mode = Environment.BG_SKY
		env.sky = sky
		env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		env.ambient_light_sky_contribution = 0.55
		env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	else:
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color(0.025, 0.03, 0.045)
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(0.18, 0.22, 0.28)

	# Low ambient so directional spotlights, emerald exit doors, and ceiling strips create deep cinematic contrast!
	env.ambient_light_energy = 0.34
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.05
	env.tonemap_white = 5.0

	if not is_mobile:
		# REAL Screen-Space Reflections on the wet asphalt puddles!
		env.ssr_enabled = true
		env.ssr_max_steps = 48
		env.ssr_fade_in = 0.15
		env.ssr_fade_out = 2.0
		env.ssr_depth_tolerance = 0.25

		# Deep grounded Ambient Occlusion in wall corners, curbs, arches & around feet
		env.ssao_enabled = true
		env.ssao_radius = 0.85
		env.ssao_intensity = 1.95
		env.ssao_detail = 0.6

		# Screen-Space Indirect Lighting bounce from emerald doors & warm ceiling lights!
		env.ssil_enabled = true
		env.ssil_radius = 4.2
		env.ssil_intensity = 0.85

		# Controlled cinematic HDR Bloom (only hot light strips, sparks & emerald signs glow!)
		env.glow_enabled = true
		env.glow_normalized = true
		env.glow_intensity = 0.52
		env.glow_bloom = 0.16
		env.glow_hdr_threshold = 1.25

		# Subtle moody underground tunnel mist!
		env.volumetric_fog_enabled = true
		env.volumetric_fog_density = 0.014
		env.volumetric_fog_albedo = Color(0.52, 0.62, 0.72)
		env.volumetric_fog_emission = Color(0.02, 0.03, 0.04)
		env.volumetric_fog_anisotropy = 0.55
		env.fog_enabled = true
		env.fog_light_color = Color(0.04, 0.055, 0.075)
		env.fog_density = 0.012

	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

func _build_lights() -> void:
	# Primary overhead hero spotlight tracking the fighters with crisp real-time shadows!
	_spot_main = SpotLight3D.new()
	_spot_main.position = Vector3(0.0, 5.9, 1.2)
	_spot_main.light_color = Color(1.0, 0.94, 0.84) # Warm sodium/LED tunnel light
	_spot_main.light_energy = 7.5
	_spot_main.spot_range = 16.0
	_spot_main.spot_angle = 44.0
	_spot_main.spot_attenuation = 1.15
	_spot_main.shadow_enabled = true
	_spot_main.shadow_bias = 0.04
	add_child(_spot_main)
	_spot_main.look_at(Vector3(0.0, 0.9, 0.0), Vector3.UP)

	# Secondary angled tunnel key lights along the length of the underpass for depth & puddles!
	for lx in [-9.0, 9.0]:
		var sl := SpotLight3D.new()
		sl.position = Vector3(lx, 5.8, -0.5)
		sl.light_color = Color(1.0, 0.92, 0.78)
		sl.light_energy = 5.5
		sl.spot_range = 14.0
		sl.spot_angle = 52.0
		sl.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		add_child(sl)

	# Subtle cool front rim fill so character faces & armor always read crisply against dark walls
	var front_fill := DirectionalLight3D.new()
	front_fill.light_color = Color(0.76, 0.86, 1.0)
	front_fill.light_energy = 0.55
	front_fill.shadow_enabled = false
	front_fill.rotation_degrees = Vector3(-22.0, 12.0, 0.0)
	add_child(front_fill)

	# Emerald-green spill lights at the recessed emergency exit doors (just like the reference tunnel!)
	for ex in [-6.8, 6.8]:
		var em_light := OmniLight3D.new()
		em_light.position = Vector3(ex, 2.0, -4.6)
		em_light.light_color = Color(0.10, 0.96, 0.58)
		em_light.light_energy = 2.6
		em_light.omni_range = 7.5
		add_child(em_light)

	# Dynamic impact flash light (flares & reflects in wet puddles on heavy hits, Electrics, Wall Splats!)
	_impact_light = OmniLight3D.new()
	_impact_light.position = Vector3(0.0, 1.4, 0.0)
	_impact_light.light_energy = 0.0
	_impact_light.omni_range = 9.5
	add_child(_impact_light)

func _build_wet_asphalt_floor() -> void:
	var asph_diff := _load_tex("res://assets/textures/asphalt_diff.jpg")
	var asph_nor := _load_tex("res://assets/textures/asphalt_nor.jpg")
	var asph_rough := _load_tex("res://assets/textures/asphalt_rough.jpg")

	var road := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(56.0, 14.5)
	pm.subdivide_width = 8
	pm.subdivide_depth = 4
	road.mesh = pm
	road.position = Vector3(0.0, 0.0, 0.5)

	var shader := load("res://assets/shaders/wet_asphalt.gdshader") as Shader
	if shader != null:
		var smat := ShaderMaterial.new()
		smat.shader = shader
		if asph_diff:
			smat.set_shader_parameter("albedo_tex", asph_diff)
		if asph_nor:
			smat.set_shader_parameter("normal_tex", asph_nor)
		if asph_rough:
			smat.set_shader_parameter("rough_tex", asph_rough)
		smat.set_shader_parameter("uv_scale", 0.26)
		smat.set_shader_parameter("arena_radius", CombatEngine.ARENA_RADIUS)
		road.material_override = smat
	else:
		var fallback := StandardMaterial3D.new()
		fallback.albedo_color = Color(0.10, 0.11, 0.14)
		fallback.roughness = 0.22
		road.material_override = fallback

	add_child(road)

func _build_vaulted_tunnel_architecture() -> void:
	var wall_diff := _load_tex("res://assets/textures/wall_diff.jpg")
	var wall_nor := _load_tex("res://assets/textures/wall_nor.jpg")
	var wall_rough := _load_tex("res://assets/textures/wall_rough.jpg")
	var metal_diff := _load_tex("res://assets/textures/metal_diff.jpg")
	var metal_nor := _load_tex("res://assets/textures/metal_nor.jpg")

	# 1. Architectural Concrete Tile Wall Material (deep atmospheric dark concrete!)
	var wall_mat := StandardMaterial3D.new()
	wall_mat.albedo_color = Color(0.42, 0.44, 0.46)
	if wall_diff:
		wall_mat.albedo_texture = wall_diff
		wall_mat.uv1_scale = Vector3(14.0, 2.2, 1.0)
	if wall_nor:
		wall_mat.normal_enabled = true
		wall_mat.normal_texture = wall_nor
		wall_mat.normal_scale = 1.2
	if wall_rough:
		wall_mat.roughness_texture = wall_rough
	wall_mat.roughness = 0.72
	wall_mat.metallic = 0.08

	# Dark vaulted ceiling concrete material
	var ceil_mat := StandardMaterial3D.new()
	ceil_mat.albedo_color = Color(0.18, 0.20, 0.23)
	if wall_diff:
		ceil_mat.albedo_texture = wall_diff
		ceil_mat.uv1_scale = Vector3(12.0, 4.0, 1.0)
	if wall_nor:
		ceil_mat.normal_enabled = true
		ceil_mat.normal_texture = wall_nor
		ceil_mat.normal_scale = 1.0
	ceil_mat.roughness = 0.82

	# Brushed industrial steel material (ribs, fans, door frames, curbs)
	var steel_mat := StandardMaterial3D.new()
	steel_mat.albedo_color = Color(0.24, 0.27, 0.31)
	if metal_diff:
		steel_mat.albedo_texture = metal_diff
		steel_mat.uv1_scale = Vector3(2.0, 2.0, 2.0)
	if metal_nor:
		steel_mat.normal_enabled = true
		steel_mat.normal_texture = metal_nor
	steel_mat.metallic = 0.78
	steel_mat.roughness = 0.34

	# Iconic Teal-Emerald Tunnel Wall Safety Stripe (from reference screenshot!)
	var teal_mat := StandardMaterial3D.new()
	teal_mat.albedo_color = Color(0.06, 0.34, 0.32)
	teal_mat.roughness = 0.38
	teal_mat.metallic = 0.15

	# Glowing Warm-White Overhead Ceiling Fluorescent Light Material
	var light_strip_mat := StandardMaterial3D.new()
	light_strip_mat.albedo_color = Color(1.0, 0.96, 0.86)
	light_strip_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light_strip_mat.emission_enabled = true
	light_strip_mat.emission = Color(1.0, 0.94, 0.80)
	light_strip_mat.emission_energy_multiplier = 3.2

	# Glowing Emerald Emergency Exit Bay Material
	var emerald_mat := StandardMaterial3D.new()
	emerald_mat.albedo_color = Color(0.10, 0.98, 0.56)
	emerald_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	emerald_mat.emission_enabled = true
	emerald_mat.emission = Color(0.08, 0.98, 0.56)
	emerald_mat.emission_energy_multiplier = 3.6

	# Warm Amber Floor Sconce Light Material
	var amber_mat := StandardMaterial3D.new()
	amber_mat.albedo_color = Color(1.0, 0.65, 0.18)
	amber_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	amber_mat.emission_enabled = true
	amber_mat.emission = Color(1.0, 0.58, 0.12)
	amber_mat.emission_energy_multiplier = 3.2

	# Red Safety Reflector Material
	var red_mat := StandardMaterial3D.new()
	red_mat.albedo_color = Color(1.0, 0.16, 0.14)
	red_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	red_mat.emission_enabled = true
	red_mat.emission = Color(1.0, 0.14, 0.12)
	red_mat.emission_energy_multiplier = 3.4

	# --- BACK TILED TUNNEL WALL (Z = -5.6m) & SIDEWALK CURB ---
	var back_wall := _add_box(Vector3(54.0, 5.2, 0.5), Vector3(0.0, 2.6, -5.85), wall_mat)
	back_wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	# Lower concrete pedestrian walkway curb (Z = -5.1m)
	_add_box(Vector3(54.0, 0.34, 1.15), Vector3(0.0, 0.17, -5.08), ceil_mat)
	_add_box(Vector3(54.0, 0.08, 0.10), Vector3(0.0, 0.36, -4.52), steel_mat)

	# Double horizontal teal-emerald safety stripes along the back concrete wall!
	_add_box(Vector3(54.0, 0.22, 0.04), Vector3(0.0, 1.68, -5.58), teal_mat)
	_add_box(Vector3(54.0, 0.09, 0.04), Vector3(0.0, 1.44, -5.58), teal_mat)

	# --- VAULTED ARCHED CEILING & STRUCTURAL RIBS ---
	# Curved segmented ceiling shell curving from Z=-5.7 up over Y=6.8 to Z=+7.5
	var arch_segs := 10
	var arch_center := Vector3(0.0, 2.6, 0.9)
	var arch_r := 6.7
	for s in range(arch_segs):
		var a0 := lerpf(PI * 0.92, PI * 0.08, float(s) / float(arch_segs))
		var a1 := lerpf(PI * 0.92, PI * 0.08, float(s + 1) / float(arch_segs))
		var am := (a0 + a1) * 0.5
		var seg_w := arch_r * absf(a1 - a0) + 0.12
		var cy := arch_center.y + sin(am) * arch_r
		var cz := arch_center.z - cos(am) * arch_r
		var panel := _add_box(Vector3(54.0, 0.35, seg_w), Vector3(0.0, cy, cz), ceil_mat)
		panel.rotation.x = am - PI * 0.5

	# Heavy Concrete/Steel Structural Arch Ribs + Overhead Light Strips + Wall Sconces every 4.8m!
	for rx_i in range(-5, 6):
		var rx := float(rx_i) * 4.8
		# Vertical structural pilaster column on back wall
		_add_box(Vector3(0.45, 5.2, 0.42), Vector3(rx, 2.6, -5.48), ceil_mat)

		# Curved steel arch rib across ceiling
		for s in range(arch_segs):
			var a0 := lerpf(PI * 0.90, PI * 0.10, float(s) / float(arch_segs))
			var a1 := lerpf(PI * 0.90, PI * 0.10, float(s + 1) / float(arch_segs))
			var am := (a0 + a1) * 0.5
			var seg_w := (arch_r - 0.25) * absf(a1 - a0) + 0.08
			var cy := arch_center.y + sin(am) * (arch_r - 0.25)
			var cz := arch_center.z - cos(am) * (arch_r - 0.25)
			var rib := _add_box(Vector3(0.36, 0.28, seg_w), Vector3(rx, cy, cz), steel_mat)
			rib.rotation.x = am - PI * 0.5

		# Twin parallel glowing warm-white ceiling light strips (classic tunnel perspective!)
		for lz in [-2.6, 2.4]:
			var lpos := Vector3(rx + 2.4, 6.25, lz)
			_add_box(Vector3(1.8, 0.08, 0.24), lpos, light_strip_mat)
			_add_box(Vector3(1.95, 0.12, 0.34), lpos + Vector3(0.0, 0.06, 0.0), steel_mat)

		# Recessed ankle-height warm amber sconce lights along curb wall
		_add_box(Vector3(0.32, 0.18, 0.08), Vector3(rx + 2.4, 0.88, -5.56), amber_mat)
		# Red curb marker lights
		_add_box(Vector3(0.16, 0.10, 0.08), Vector3(rx + 1.1, 0.42, -4.54), red_mat)

	# --- RECESSED EMERALD EMERGENCY EXIT ALCOVES (Left & Right of Arena!) ---
	for ex in [-6.8, 6.8]:
		# Emerald portal frame
		_add_box(Vector3(2.3, 3.0, 0.35), Vector3(ex, 1.75, -5.52), steel_mat)
		_add_box(Vector3(1.85, 2.55, 0.12), Vector3(ex, 1.55, -5.42), teal_mat)
		# Bright glowing emerald EXIT sign header bar + side light strips
		_add_box(Vector3(1.9, 0.28, 0.14), Vector3(ex, 3.05, -5.34), emerald_mat)
		_add_box(Vector3(0.10, 2.6, 0.14), Vector3(ex - 1.0, 1.65, -5.34), emerald_mat)
		_add_box(Vector3(0.10, 2.6, 0.14), Vector3(ex + 1.0, 1.65, -5.34), emerald_mat)
		# Orange emergency SOS callbox beside door
		var sos_mat := StandardMaterial3D.new()
		sos_mat.albedo_color = Color(0.95, 0.45, 0.08)
		sos_mat.roughness = 0.35
		_add_box(Vector3(0.38, 0.72, 0.18), Vector3(ex + 1.55, 1.55, -5.46), sos_mat)

	# --- OVERHEAD SPINNING INDUSTRIAL TUNNEL EXHAUST TURBINES (just like reference!) ---
	for tx in [-4.8, 4.8]:
		for tz in [-1.0, 1.2]:
			var housing := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.58
			cm.bottom_radius = 0.58
			cm.height = 1.25
			cm.radial_segments = 20
			housing.mesh = cm
			housing.position = Vector3(tx, 5.75, tz)
			housing.rotation.z = PI * 0.5
			housing.material_override = steel_mat
			add_child(housing)

			# Spinning fan hub & blades
			var hub := Node3D.new()
			hub.position = Vector3(tx, 5.75, tz)
			hub.rotation.y = PI * 0.5
			add_child(hub)
			for b in range(4):
				var blade := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = Vector3(0.96, 0.14, 0.04)
				blade.mesh = bm
				blade.rotation.z = float(b) * (PI * 0.25)
				blade.material_override = ceil_mat
				hub.add_child(blade)
			_fans.append(hub)

	# --- PHYSICAL WALL-SPLAT CONCRETE BARRIERS AT LEFT & RIGHT COMBAT BOUNDS (±6.8m) ---
	for bx in [-CombatEngine.ARENA_RADIUS - 0.55, CombatEngine.ARENA_RADIUS + 0.55]:
		_add_box(Vector3(0.45, 1.05, 8.2), Vector3(bx, 0.52, -0.4), ceil_mat)
		_add_box(Vector3(0.50, 0.10, 8.2), Vector3(bx, 0.92, -0.4), amber_mat)

func _add_box(sz: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	add_child(mi)
	return mi

func _build_atmosphere_dust() -> void:
	# Subtle drifting underground dust motes catching the warm tunnel light cones
	var p := CPUParticles3D.new()
	p.position = Vector3(0.0, 2.8, -1.0)
	p.amount = 55
	p.lifetime = 4.5
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(11.0, 2.4, 5.0)
	p.direction = Vector3(1.0, -0.15, 0.0)
	p.spread = 25.0
	p.gravity = Vector3(0.0, -0.12, 0.0)
	p.initial_velocity_min = 0.25
	p.initial_velocity_max = 0.7

	var speck := BoxMesh.new()
	speck.size = Vector3(0.024, 0.024, 0.024)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.92, 0.76, 0.35)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	speck.material = mat
	p.mesh = speck
	add_child(p)

func spawn_dust(pos: Vector3, count: int = 5) -> void:
	for _i in range(count):
		var puff := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.16
		sm.height = 0.32
		puff.mesh = sm
		puff.position = pos + Vector3(randf_range(-0.28, 0.28), 0.10, randf_range(-0.28, 0.28))
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.55, 0.58, 0.65, 0.35)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		puff.material_override = mat
		_vfx_root.add_child(puff)
		_active_vfx.append({
			"node": puff, "mat": mat, "age": 0.0, "life": 0.36,
			"start_scale": 0.45, "end_scale": 2.2,
			"vel": Vector3(randf_range(-1.5, 1.5), randf_range(0.4, 1.3), randf_range(-1.5, 1.5)),
			"spin": 2.0
		})

func spawn_hit_vfx(pos: Vector3, color: Color, is_electric: bool, is_heavy: bool, is_block: bool, scale_mult: float = 1.0) -> void:
	if _impact_light:
		_impact_light.position = pos
		_impact_light.light_color = color
		_impact_light_energy = 12.0 if (is_electric or is_heavy) else 6.0
		_impact_light.light_energy = _impact_light_energy

	var core := MeshInstance3D.new()
	var csm := SphereMesh.new()
	csm.radius = 0.20 if is_heavy else 0.13
	csm.height = csm.radius * 2.0
	core.mesh = csm
	core.position = pos
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color.WHITE
	cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cmat.emission_enabled = true
	cmat.emission = color
	cmat.emission_energy_multiplier = 5.0
	core.material_override = cmat
	_vfx_root.add_child(core)
	_active_vfx.append({
		"node": core, "mat": cmat, "age": 0.0, "life": 0.13,
		"start_scale": 0.65 * scale_mult, "end_scale": 2.3 * scale_mult, "vel": Vector3.ZERO, "spin": 0.0
	})

	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.22
	tm.outer_radius = 0.32 if is_heavy else 0.26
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
	mat.emission_energy_multiplier = 4.0 if is_electric else 3.0
	ring.material_override = mat
	_vfx_root.add_child(ring)
	_active_vfx.append({
		"node": ring, "mat": mat, "age": 0.0,
		"life": 0.26 if is_heavy else 0.18,
		"start_scale": 0.35 * scale_mult,
		"end_scale": (2.7 if is_heavy else 1.65) * scale_mult,
		"vel": Vector3.ZERO, "spin": 9.0
	})

	var shard_count := 12 if (is_electric or is_heavy) else (6 if is_block else 7)
	for i in range(shard_count):
		var shard := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.036 if is_electric else 0.055, 0.68 if is_electric else 0.36, 0.036)
		shard.mesh = bm
		var dir := Vector3(randf_range(-1.0, 1.0), randf_range(-0.5, 1.0), randf_range(-1.0, 1.0)).normalized()
		shard.position = pos + dir * 0.12
		shard.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
		var smat := StandardMaterial3D.new()
		smat.albedo_color = Color.WHITE if (i % 2 == 0 and is_electric) else color
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smat.emission_enabled = true
		smat.emission = color
		smat.emission_energy_multiplier = 4.5 if is_electric else 3.0
		shard.material_override = smat
		_vfx_root.add_child(shard)
		_active_vfx.append({
			"node": shard, "mat": smat, "age": 0.0,
			"life": 0.26 if is_electric else 0.20,
			"start_scale": 0.6 * scale_mult,
			"end_scale": 0.14 * scale_mult,
			"vel": dir * (7.2 if is_heavy else 4.6),
			"spin": randf_range(-18.0, 18.0)
		})
