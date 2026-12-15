class_name FighterRig
extends Node3D

var profile: Dictionary = {}

# Articulated skeletal joints
var root_pivot: Node3D
var pelvis: Node3D
var torso: Node3D
var head_joint: Node3D
var l_shoulder: Node3D
var l_elbow: Node3D
var r_shoulder: Node3D
var r_elbow: Node3D
var l_hip: Node3D
var l_knee: Node3D
var r_hip: Node3D
var r_knee: Node3D

# VFX & Aura nodes
var aura_ring: MeshInstance3D
var aura_mat: StandardMaterial3D
var armor_ring: MeshInstance3D
var fist_glow_r: MeshInstance3D
var fist_glow_mat: StandardMaterial3D

var _anim_time: float = 0.0

func build_character(char_profile: Dictionary) -> void:
	profile = char_profile
	for ch in get_children():
		ch.queue_free()

	var h: float = float(profile.get("height", 1.0))
	var b: float = float(profile.get("bulk", 1.0))
	var skin: Color = profile.get("skin", Color(0.84, 0.67, 0.55))
	var torso_col: Color = profile.get("torso_color", skin)
	var pants_col: Color = profile.get("pants_color", Color(0.14, 0.14, 0.18))
	var trim_col: Color = profile.get("trim_color", Color(0.9, 0.2, 0.3))
	var glove_col: Color = profile.get("glove_color", Color(0.85, 0.15, 0.2))
	var belt_col: Color = profile.get("belt_color", Color(0.1, 0.1, 0.1))
	var hair_col: Color = profile.get("hair", Color(0.08, 0.08, 0.1))
	var accent: Color = profile.get("accent", Color(0.8, 0.2, 1.0))

	root_pivot = Node3D.new()
	root_pivot.scale = Vector3(b, h, b)
	add_child(root_pivot)

	# Grounded Heat / Rage Aura Ring
	aura_ring = MeshInstance3D.new()
	var atorus := TorusMesh.new()
	atorus.inner_radius = 0.56
	atorus.outer_radius = 0.72
	aura_ring.mesh = atorus
	aura_ring.position = Vector3(0.0, 0.06, 0.0)
	aura_mat = StandardMaterial3D.new()
	aura_mat.albedo_color = accent
	aura_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	aura_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	aura_mat.emission_enabled = true
	aura_mat.emission = accent
	aura_mat.emission_energy_multiplier = 2.4
	aura_ring.material_override = aura_mat
	aura_ring.visible = false
	add_child(aura_ring)

	# Pelvis / Hips
	pelvis = Node3D.new()
	pelvis.position = Vector3(0.0, 0.96, 0.0)
	root_pivot.add_child(pelvis)

	var hip_mesh := _make_box(Vector3(0.32, 0.18, 0.42), pants_col, 0.45)
	pelvis.add_child(hip_mesh)

	# Belt / Championship sash
	var belt := _make_box(Vector3(0.35, 0.08, 0.45), belt_col, 0.3, true if profile.get("id", "") == "jaguar" else false)
	belt.position = Vector3(0.0, 0.09, 0.0)
	pelvis.add_child(belt)

	# Torso
	torso = Node3D.new()
	torso.position = Vector3(0.0, 0.12, 0.0)
	pelvis.add_child(torso)

	var chest := _make_box(Vector3(0.30, 0.48, 0.48), torso_col, 0.5)
	chest.position = Vector3(0.0, 0.25, 0.0)
	torso.add_child(chest)

	# Character-specific torso details!
	if profile.get("id", "") == "kazuo":
		# Iconic diagonal chest scar
		var scar := _make_box(Vector3(0.315, 0.045, 0.28), Color(0.58, 0.22, 0.24), 0.7)
		scar.position = Vector3(0.0, 0.28, 0.0)
		scar.rotation.x = 0.55
		torso.add_child(scar)
	elif profile.get("id", "") == "ren":
		# Open crimson-trimmed karate jacket lapels
		var trim := _make_box(Vector3(0.32, 0.44, 0.10), trim_col, 0.35, true)
		trim.position = Vector3(0.01, 0.24, 0.0)
		torso.add_child(trim)
	elif profile.get("id", "") == "drake":
		# Iconic claw marks across chest
		for k in range(3):
			var claw := _make_box(Vector3(0.315, 0.025, 0.20), Color(0.62, 0.18, 0.18), 0.65)
			claw.position = Vector3(0.0, 0.23 + float(k) * 0.055, 0.0)
			claw.rotation.x = 0.35
			torso.add_child(claw)

	# Power Crush armor halo
	armor_ring = MeshInstance3D.new()
	var ar := TorusMesh.new()
	ar.inner_radius = 0.42
	ar.outer_radius = 0.50
	armor_ring.mesh = ar
	armor_ring.position = Vector3(0.0, 0.25, 0.0)
	armor_ring.rotation.z = PI * 0.5
	var arm_mat := StandardMaterial3D.new()
	arm_mat.albedo_color = Color(1.0, 0.9, 0.25, 0.75)
	arm_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	arm_mat.emission_enabled = true
	arm_mat.emission = Color(1.0, 0.85, 0.2)
	arm_mat.emission_energy_multiplier = 2.6
	armor_ring.material_override = arm_mat
	armor_ring.visible = false
	torso.add_child(armor_ring)

	# Head & Face / Mask / Hair
	head_joint = Node3D.new()
	head_joint.position = Vector3(0.0, 0.54, 0.0)
	torso.add_child(head_joint)

	var is_jaguar: bool = profile.get("mask_style", "none") == "jaguar"
	var head_mesh := _make_sphere(0.145, Color(0.95, 0.72, 0.16) if is_jaguar else skin, 0.42)
	head_mesh.position = Vector3(0.0, 0.14, 0.0)
	head_joint.add_child(head_mesh)

	if is_jaguar:
		# Sculpted Jaguar luchador snout, ears, and spots!
		var snout := _make_box(Vector3(0.14, 0.09, 0.12), Color(0.98, 0.86, 0.52), 0.4)
		snout.position = Vector3(0.12, 0.11, 0.0)
		head_joint.add_child(snout)
		for sz in [-0.095, 0.095]:
			var ear := _make_box(Vector3(0.06, 0.09, 0.05), Color(0.95, 0.72, 0.16), 0.4)
			ear.position = Vector3(0.0, 0.27, sz)
			ear.rotation.x = sz * 2.0
			head_joint.add_child(ear)
		for sp in [Vector3(0.06, 0.20, 0.09), Vector3(0.06, 0.20, -0.09), Vector3(-0.04, 0.18, 0.11), Vector3(-0.04, 0.18, -0.11)]:
			var spot := _make_sphere(0.032, Color(0.12, 0.10, 0.08), 0.5)
			spot.position = sp
			head_joint.add_child(spot)
	else:
		# Hair styling!
		var hs: String = profile.get("hair_style", "sleek")
		var hair_cap := _make_sphere(0.152, hair_col, 0.35)
		hair_cap.position = Vector3(-0.02, 0.18, 0.0)
		head_joint.add_child(hair_cap)

		if hs == "spiky_back":
			for k in range(5):
				var spike := _make_box(Vector3(0.16, 0.06, 0.055), hair_col, 0.3)
				spike.position = Vector3(-0.09, 0.24 + float(k % 2) * 0.04, (float(k) - 2.0) * 0.055)
				spike.rotation.z = 0.55
				head_joint.add_child(spike)
			# Iconic glowing devil eye on Kazuo!
			var eye := _make_sphere(0.022, Color(1.0, 0.1, 0.18), 0.2, true)
			eye.position = Vector3(0.135, 0.16, 0.045)
			head_joint.add_child(eye)
		elif hs == "spiky_forward":
			for k in range(5):
				var spike := _make_box(Vector3(0.14, 0.055, 0.055), hair_col, 0.3)
				spike.position = Vector3(0.06, 0.25, (float(k) - 2.0) * 0.055)
				spike.rotation.z = -0.35
				head_joint.add_child(spike)
		else:
			# Sleek JKD hair + headband
			var band := _make_box(Vector3(0.28, 0.04, 0.28), trim_col, 0.4)
			band.position = Vector3(0.0, 0.20, 0.0)
			head_joint.add_child(band)

	# Arms (Left = -Z, Right = +Z because character faces +X!)
	var arm_col := torso_col if not profile.get("shirtless", true) else skin
	l_shoulder = Node3D.new()
	l_shoulder.position = Vector3(0.0, 0.44, -0.31)
	torso.add_child(l_shoulder)
	_build_arm(l_shoulder, arm_col, skin, glove_col, false)

	r_shoulder = Node3D.new()
	r_shoulder.position = Vector3(0.0, 0.44, 0.31)
	torso.add_child(r_shoulder)
	_build_arm(r_shoulder, arm_col, skin, glove_col, true)

	# Legs
	l_hip = Node3D.new()
	l_hip.position = Vector3(0.0, -0.06, -0.15)
	pelvis.add_child(l_hip)
	_build_leg(l_hip, pants_col, trim_col, false)

	r_hip = Node3D.new()
	r_hip.position = Vector3(0.0, -0.06, 0.15)
	pelvis.add_child(r_hip)
	_build_leg(r_hip, pants_col, trim_col, true)

func _build_arm(shoulder: Node3D, upper_col: Color, skin: Color, glove_col: Color, is_right: bool) -> void:
	var upper := _make_capsule(0.068, 0.26, upper_col)
	upper.position = Vector3(0.0, -0.14, 0.0)
	shoulder.add_child(upper)

	var elbow := Node3D.new()
	elbow.position = Vector3(0.0, -0.28, 0.0)
	shoulder.add_child(elbow)
	if is_right:
		r_elbow = elbow
	else:
		l_elbow = elbow

	var fore := _make_capsule(0.058, 0.24, skin)
	fore.position = Vector3(0.0, -0.13, 0.0)
	elbow.add_child(fore)

	var fist := _make_box(Vector3(0.11, 0.11, 0.11), glove_col, 0.3)
	fist.position = Vector3(0.0, -0.28, 0.0)
	elbow.add_child(fist)

	if is_right:
		fist_glow_r = MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.13
		sm.height = 0.26
		fist_glow_r.mesh = sm
		fist_glow_r.position = Vector3(0.0, -0.28, 0.0)
		fist_glow_mat = StandardMaterial3D.new()
		fist_glow_mat.albedo_color = Color(0.75, 0.35, 1.0, 0.65)
		fist_glow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fist_glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fist_glow_mat.emission_enabled = true
		fist_glow_mat.emission = Color(0.75, 0.35, 1.0)
		fist_glow_mat.emission_energy_multiplier = 3.2
		fist_glow_r.material_override = fist_glow_mat
		fist_glow_r.visible = false
		elbow.add_child(fist_glow_r)

func _build_leg(hip: Node3D, pants_col: Color, trim_col: Color, is_right: bool) -> void:
	var thigh := _make_capsule(0.088, 0.36, pants_col)
	thigh.position = Vector3(0.0, -0.21, 0.0)
	hip.add_child(thigh)

	var knee := Node3D.new()
	knee.position = Vector3(0.0, -0.43, 0.0)
	hip.add_child(knee)
	if is_right:
		r_knee = knee
	else:
		l_knee = knee

	var shin := _make_capsule(0.072, 0.36, pants_col)
	shin.position = Vector3(0.0, -0.20, 0.0)
	knee.add_child(shin)

	# Glowing martial arts stripe on shin!
	var stripe := _make_box(Vector3(0.15, 0.24, 0.03), trim_col, 0.35, true)
	stripe.position = Vector3(0.0, -0.20, 0.06 if is_right else -0.06)
	knee.add_child(stripe)

	var foot := _make_box(Vector3(0.24, 0.09, 0.12), Color(0.09, 0.09, 0.11), 0.4)
	foot.position = Vector3(0.06, -0.42, 0.0)
	knee.add_child(foot)

func _make_box(sz: Vector3, col: Color, rough: float, emissive: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = _make_mat(col, rough, emissive)
	return mi

func _make_sphere(rad: float, col: Color, rough: float, emissive: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = rad
	sm.height = rad * 2.0
	mi.mesh = sm
	mi.material_override = _make_mat(col, rough, emissive)
	return mi

func _make_capsule(rad: float, height: float, col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = rad
	cm.height = height + rad * 2.0
	mi.mesh = cm
	mi.material_override = _make_mat(col, 0.48, false)
	return mi

func _make_mat(col: Color, rough: float, emissive: bool) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = rough
	mat.metallic = 0.15
	if emissive:
		mat.emission_enabled = true
		mat.emission = col
		mat.emission_energy_multiplier = 1.6
	return mat

# ==============================================================================
# PROCEDURAL 3D MARTIAL ARTS POSE & ANIMATION UPDATE
# ==============================================================================
func sync_from_state(f: Dictionary, dt: float) -> void:
	_anim_time += dt
	position = f["pos"]
	rotation.y = float(f["facing_angle"])

	# Aura & Power Crush visuals
	var heat_on: bool = f["heat_active"]
	var rage_on: bool = f["rage_active"]
	aura_ring.visible = heat_on or rage_on
	if aura_ring.visible:
		var ac := Color(1.0, 0.18, 0.24, 0.85) if (rage_on and not heat_on) else Color(0.22, 0.78, 1.0, 0.85)
		if heat_on and rage_on:
			ac = Color(1.0, 0.25, 0.65, 0.9)
		aura_mat.albedo_color = ac
		aura_mat.emission = ac
		aura_ring.rotate_y(dt * 3.8)
		var pulse := 1.0 + sin(_anim_time * 10.0) * 0.08
		aura_ring.scale = Vector3(pulse, 1.0, pulse)

	var mv: Dictionary = f["current_move"] if f["state"] in [CombatEngine.FighterState.ATTACK, CombatEngine.FighterState.THROW_START] else {}
	armor_ring.visible = f["state"] == CombatEngine.FighterState.ATTACK and mv.get("power_crush", false)
	fist_glow_r.visible = f["state"] == CombatEngine.FighterState.ATTACK and (mv.get("electric", false) or mv.get("heat_smash", false) or mv.get("rage_art", false) or mv.get("homing", false))
	if fist_glow_r.visible:
		var fc: Color = mv.get("fx_color", Color.CYAN)
		fist_glow_mat.albedo_color = Color(fc.r, fc.g, fc.b, 0.72)
		fist_glow_mat.emission = fc

	# Reset target pose angles (in radians)
	var p_pos := Vector3(0.0, 0.96, 0.0)
	var p_rot := Vector3.ZERO
	var t_rot := Vector3(0.0, -0.25, -0.06) # classic sideways martial arts guard!
	var ls_rot := Vector3(0.1, 0.0, 1.05)
	var le_rot := Vector3(0.0, 0.0, 1.15)
	var rs_rot := Vector3(-0.1, 0.0, 0.85)
	var re_rot := Vector3(0.0, 0.0, 1.35)
	var lh_rot := Vector3(0.0, 0.0, 0.28)
	var lk_rot := Vector3(0.0, 0.0, -0.35)
	var rh_rot := Vector3(0.0, 0.0, -0.22)
	var rk_rot := Vector3(0.0, 0.0, -0.28)

	var st: int = f["state"]
	var sf: int = f["state_frame"]

	match st:
		CombatEngine.FighterState.IDLE:
			var bob := sin(_anim_time * 6.5) * 0.04
			p_pos.y = 0.95 + bob
			t_rot.y = -0.32 + sin(_anim_time * 3.2) * 0.06
			ls_rot.z = 1.15 + bob * 1.4
			rs_rot.z = 0.92 - bob * 1.4

		CombatEngine.FighterState.WALK_FWD, CombatEngine.FighterState.WALK_BACK:
			var dir_s := 1.0 if st == CombatEngine.FighterState.WALK_FWD else -1.0
			var cyc := sin(_anim_time * 12.5 * dir_s)
			p_pos.y = 0.94 + absf(cyc) * 0.04
			lh_rot.z = cyc * 0.55
			rh_rot.z = -cyc * 0.55
			lk_rot.z = -maxf(0.0, -cyc) * 0.65
			rk_rot.z = -maxf(0.0, cyc) * 0.65
			t_rot.z = -0.12 if dir_s > 0.0 else 0.06

		CombatEngine.FighterState.CROUCH:
			p_pos.y = 0.62
			t_rot.z = -0.35
			lh_rot.z = 0.95
			lk_rot.z = -1.65
			rh_rot.z = 0.75
			rk_rot.z = -1.45

		CombatEngine.FighterState.SIDESTEP:
			p_pos.y = 0.88
			var sd: float = float(f["sidestep_dir"])
			p_rot.x = sd * 0.34
			t_rot.y = sd * 0.45

		CombatEngine.FighterState.BLOCK_STAND:
			p_pos.y = 0.90
			t_rot.z = 0.14
			ls_rot = Vector3(0.35, 0.0, 1.55)
			le_rot = Vector3(0.0, 0.0, 1.35)
			rs_rot = Vector3(-0.35, 0.0, 1.55)
			re_rot = Vector3(0.0, 0.0, 1.35)

		CombatEngine.FighterState.BLOCK_CROUCH:
			p_pos.y = 0.60
			t_rot.z = -0.2
			ls_rot = Vector3(0.35, 0.0, 1.45)
			rs_rot = Vector3(-0.35, 0.0, 1.45)
			lh_rot.z = 0.95
			lk_rot.z = -1.7
			rh_rot.z = 0.85
			rk_rot.z = -1.6

		CombatEngine.FighterState.HITSTUN:
			p_pos.y = 0.92
			t_rot.z = 0.42
			t_rot.y = 0.3
			ls_rot.z = 0.3
			rs_rot.z = -0.2

		CombatEngine.FighterState.LAUNCHED:
			p_pos.y = 0.95
			p_rot.z = 1.15
			t_rot.z = 0.3
			ls_rot.z = 2.2
			rs_rot.z = 2.1
			lh_rot.z = 0.5
			rh_rot.z = -0.4

		CombatEngine.FighterState.TORNADO:
			# Iconic Tekken 8 Tornado airborne corkscrew spin!
			p_pos.y = 0.95
			p_rot.z = 1.45
			p_rot.y = float(sf) * 0.55
			ls_rot.z = 2.4
			rs_rot.z = 2.4

		CombatEngine.FighterState.WALL_SPLAT:
			p_pos.y = 1.05
			t_rot.z = 0.55
			ls_rot = Vector3(-0.9, 0.0, 1.6)
			rs_rot = Vector3(0.9, 0.0, 1.6)

		CombatEngine.FighterState.KNOCKDOWN, CombatEngine.FighterState.KO:
			p_pos.y = 0.22
			p_rot.z = 1.52
			ls_rot.z = 0.4
			rs_rot.z = -0.3
			lk_rot.z = -0.2
			rk_rot.z = -0.2

		CombatEngine.FighterState.WAKEUP:
			var wt := clampf(float(sf) / 14.0, 0.0, 1.0)
			p_pos.y = lerpf(0.28, 0.96, wt)
			p_rot.z = lerpf(1.3, 0.0, wt)

		CombatEngine.FighterState.THROW_START:
			t_rot.y = float(sf) * 0.42 if mv.get("anim", 0) == MoveLibrary.AnimType.GIANT_SWING else 0.0
			ls_rot.z = 1.65
			rs_rot.z = 1.65
			le_rot.z = 0.4
			re_rot.z = 0.4

		CombatEngine.FighterState.THROWN:
			p_pos.y = 1.15
			p_rot.z = 0.9
			p_rot.y = float(sf) * 0.45

		CombatEngine.FighterState.VICTORY:
			p_pos.y = 0.98
			rs_rot = Vector3(-0.2, 0.0, 2.65)
			re_rot = Vector3(0.0, 0.0, 0.25)
			ls_rot = Vector3(0.2, 0.0, 0.4)

		CombatEngine.FighterState.ATTACK:
			var startup: float = maxf(1.0, float(mv.get("startup", 10)))
			var active: float = maxf(1.0, float(mv.get("active", 3)))
			var recovery: float = maxf(1.0, float(mv.get("recovery", 14)))
			var total := startup + active + recovery
			var ext := 0.0
			if float(sf) < startup:
				ext = float(sf) / startup
			elif float(sf) <= startup + active:
				ext = 1.0
			else:
				ext = maxf(0.0, 1.0 - (float(sf) - startup - active) / recovery)

			var anim_t: int = int(mv.get("anim", MoveLibrary.AnimType.JAB_LEFT))
			match anim_t:
				MoveLibrary.AnimType.JAB_LEFT:
					t_rot.y = lerpf(-0.3, 0.45, ext)
					ls_rot.z = lerpf(1.0, 1.68, ext)
					le_rot.z = lerpf(1.2, 0.05, ext)
				MoveLibrary.AnimType.JAB_RIGHT:
					t_rot.y = lerpf(0.2, -0.55, ext)
					rs_rot.z = lerpf(0.9, 1.72, ext)
					re_rot.z = lerpf(1.3, 0.05, ext)
				MoveLibrary.AnimType.HOOK_RIGHT:
					t_rot.y = lerpf(-0.5, 0.75, ext)
					rs_rot = Vector3(lerpf(-0.8, 0.35, ext), 0.0, 1.55)
					re_rot.z = 0.75
				MoveLibrary.AnimType.UPPERCUT_ELECTRIC:
					# Iconic Mishima Crouch-Dash Electric Wind God Fist!
					p_pos.y = lerpf(0.68, 1.08, ext)
					t_rot.y = lerpf(-0.65, 0.55, ext)
					t_rot.z = lerpf(-0.35, 0.15, ext)
					rs_rot.z = lerpf(0.2, 2.55, ext)
					re_rot.z = lerpf(1.4, 0.18, ext)
				MoveLibrary.AnimType.PALM_THRUST:
					t_rot.z = lerpf(0.15, -0.35, ext)
					ls_rot.z = lerpf(0.8, 1.65, ext)
					rs_rot.z = lerpf(0.8, 1.65, ext)
					le_rot.z = lerpf(1.2, 0.08, ext)
					re_rot.z = lerpf(1.2, 0.08, ext)
				MoveLibrary.AnimType.OVERHEAD_SLAM:
					t_rot.z = lerpf(0.35, -0.45, ext)
					ls_rot.z = lerpf(2.6, 1.25, ext)
					rs_rot.z = lerpf(2.6, 1.25, ext)
					le_rot.z = 0.25
					re_rot.z = 0.25
				MoveLibrary.AnimType.LOW_SWEEP:
					# Iconic Hellsweep / Dragon's Tail spinning low trip!
					p_pos.y = 0.45
					p_rot.y = (float(sf) / total) * TAU
					t_rot.z = -0.5
					rh_rot.z = lerpf(0.2, 1.45, ext)
					rk_rot.z = -0.1
				MoveLibrary.AnimType.LOW_POKE:
					p_pos.y = 0.75
					lh_rot.z = lerpf(0.2, 0.95, ext)
					lk_rot.z = lerpf(-0.5, -0.08, ext)
				MoveLibrary.AnimType.MID_KICK:
					t_rot.z = lerpf(0.0, 0.28, ext)
					rh_rot.z = lerpf(-0.2, 1.52, ext)
					rk_rot.z = lerpf(-0.8, -0.05, ext)
				MoveLibrary.AnimType.HIGH_KICK:
					t_rot.z = lerpf(0.0, 0.45, ext)
					t_rot.y = lerpf(-0.2, 0.5, ext)
					rh_rot.z = lerpf(-0.2, 2.05, ext)
					rk_rot.z = lerpf(-0.7, -0.05, ext)
				MoveLibrary.AnimType.AXE_KICK:
					p_pos.y = 0.96 + sin(ext * PI) * 0.22
					t_rot.z = lerpf(0.35, -0.25, ext)
					lh_rot.z = lerpf(2.2, 1.15, ext)
					lk_rot.z = -0.05
				MoveLibrary.AnimType.HOP_KNEE:
					p_pos.y = 0.96 + sin(clampf(float(sf) / total, 0.0, 1.0) * PI) * 0.72
					rh_rot.z = 1.65
					rk_rot.z = -1.45
					lh_rot.z = -0.3
				MoveLibrary.AnimType.FLIP_KICK:
					# Iconic Law / Drake Somersault Backflip!
					var prog := clampf(float(sf) / total, 0.0, 1.0)
					p_pos.y = 0.96 + sin(prog * PI) * 0.95
					p_rot.z = prog * TAU
					rh_rot.z = 1.6
					rk_rot.z = -0.1
				MoveLibrary.AnimType.FLYING_KICK:
					var prog := clampf(float(sf) / total, 0.0, 1.0)
					p_pos.y = 0.96 + sin(prog * PI) * 0.65
					p_rot.z = 0.75 * ext
					rh_rot.z = 1.65 * ext
					rk_rot.z = -0.05
				MoveLibrary.AnimType.SPIN_KICK:
					p_rot.y = clampf(float(sf) / total, 0.0, 1.0) * TAU
					rh_rot.z = 1.75 * ext
					rk_rot.z = -0.05
				MoveLibrary.AnimType.LARIAT:
					p_rot.y = clampf(float(sf) / total, 0.0, 1.0) * TAU
					rs_rot = Vector3(0.0, 0.0, 1.6)
					re_rot.z = 0.05
				MoveLibrary.AnimType.HEAT_BURST:
					p_pos.y = 0.96 + ext * 0.14
					t_rot.z = lerpf(-0.2, 0.25, ext)
					ls_rot = Vector3(-0.8 * ext, 0.0, 1.6)
					rs_rot = Vector3(0.8 * ext, 0.0, 1.6)
				MoveLibrary.AnimType.HEAT_SMASH, MoveLibrary.AnimType.RAGE_ART:
					var prog := clampf(float(sf) / total, 0.0, 1.0)
					p_pos.y = 0.96 + sin(prog * PI) * 0.55
					t_rot.y = sin(prog * PI * 3.0) * 0.85
					rs_rot.z = lerpf(0.6, 2.35, ext)
					ls_rot.z = lerpf(1.4, 1.75, ext)
					rh_rot.z = lerpf(0.0, 1.65, ext)

	# Smooth pose blending (snappy 60fps martial arts responsiveness)
	var blend := clampf(dt * 24.0, 0.0, 1.0)
	pelvis.position = pelvis.position.lerp(p_pos, blend)
	pelvis.rotation = pelvis.rotation.lerp(p_rot, blend)
	torso.rotation = torso.rotation.lerp(t_rot, blend)
	l_shoulder.rotation = l_shoulder.rotation.lerp(ls_rot, blend)
	l_elbow.rotation = l_elbow.rotation.lerp(le_rot, blend)
	r_shoulder.rotation = r_shoulder.rotation.lerp(rs_rot, blend)
	r_elbow.rotation = r_elbow.rotation.lerp(re_rot, blend)
	l_hip.rotation = l_hip.rotation.lerp(lh_rot, blend)
	l_knee.rotation = l_knee.rotation.lerp(lk_rot, blend)
	r_hip.rotation = r_hip.rotation.lerp(rh_rot, blend)
	r_knee.rotation = r_knee.rotation.lerp(rk_rot, blend)
