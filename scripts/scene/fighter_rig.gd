class_name FighterRig
extends Node3D

const MODEL_PATH := "res://assets/models/AnimationLibrary_Godot_Standard.gltf"

var profile: Dictionary = {}

var _model_root: Node3D
var _body_pivot: Node3D
var _skeleton: Skeleton3D
var _anim_player: AnimationPlayer
var _mesh_inst: MeshInstance3D

# Dynamic Attachments & VFX
var _hand_r_attach: BoneAttachment3D
var _hand_l_attach: BoneAttachment3D
var _foot_r_attach: BoneAttachment3D
var _aura_ring: MeshInstance3D
var _aura_mat: StandardMaterial3D
var _armor_halo: MeshInstance3D
var _fist_glow: MeshInstance3D
var _fist_glow_mat: StandardMaterial3D

# 3D Motion Ribbon Trail (world-space points for blazing Tekken attack arcs!)
var _trail_mesh_inst: MeshInstance3D
var _trail_imm: ImmediateMesh
var _trail_mat: StandardMaterial3D
var _trail_points: Array = [] # Array of Vector3

var _current_anim: String = ""
var _last_state: int = -1
var _last_move_id: String = ""
var _anim_time: float = 0.0
var _hit_shake_timer: float = 0.0

func build_character(char_profile: Dictionary) -> void:
	profile = char_profile
	for ch in get_children():
		ch.queue_free()

	_skeleton = null
	_anim_player = null
	_mesh_inst = null
	_hand_r_attach = null
	_hand_l_attach = null
	_foot_r_attach = null
	_current_anim = ""
	_last_state = -1
	_last_move_id = ""
	_trail_points.clear()

	var h: float = float(profile.get("height", 1.0))
	var b: float = float(profile.get("bulk", 1.0))
	var accent: Color = profile.get("accent", Color(0.8, 0.2, 1.0))

	_body_pivot = Node3D.new()
	add_child(_body_pivot)

	# Grounded Heat / Rage Energy Ring
	_aura_ring = MeshInstance3D.new()
	var atorus := TorusMesh.new()
	atorus.inner_radius = 0.58
	atorus.outer_radius = 0.78
	atorus.rings = 24
	_aura_ring.mesh = atorus
	_aura_ring.position = Vector3(0.0, 0.05, 0.0)
	_aura_mat = StandardMaterial3D.new()
	_aura_mat.albedo_color = accent
	_aura_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_aura_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_aura_mat.emission_enabled = true
	_aura_mat.emission = accent
	_aura_mat.emission_energy_multiplier = 3.0
	_aura_ring.material_override = _aura_mat
	_aura_ring.visible = false
	add_child(_aura_ring)

	# Power Crush Golden Armor Halo
	_armor_halo = MeshInstance3D.new()
	var ah := TorusMesh.new()
	ah.inner_radius = 0.48
	ah.outer_radius = 0.58
	_armor_halo.mesh = ah
	_armor_halo.position = Vector3(0.0, 1.15, 0.0)
	_armor_halo.rotation.z = PI * 0.5
	var amat := StandardMaterial3D.new()
	amat.albedo_color = Color(1.0, 0.88, 0.2, 0.85)
	amat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	amat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	amat.emission_enabled = true
	amat.emission = Color(1.0, 0.85, 0.15)
	amat.emission_energy_multiplier = 3.2
	_armor_halo.material_override = amat
	_armor_halo.visible = false
	_body_pivot.add_child(_armor_halo)

	# World-space 3D Attack Motion Trail Ribbon
	_trail_imm = ImmediateMesh.new()
	_trail_mesh_inst = MeshInstance3D.new()
	_trail_mesh_inst.mesh = _trail_imm
	_trail_mesh_inst.top_level = true
	_trail_mat = StandardMaterial3D.new()
	_trail_mat.albedo_color = Color(accent.r, accent.g, accent.b, 0.72)
	_trail_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_trail_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_trail_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_trail_mat.emission_enabled = true
	_trail_mat.emission = accent
	_trail_mat.emission_energy_multiplier = 3.2
	_trail_mesh_inst.material_override = _trail_mat
	add_child(_trail_mesh_inst)

	# Instantiate REAL 53-bone rigged glTF Humanoid + 46 Mocap Animations!
	var scene_res := load(MODEL_PATH) as PackedScene
	if scene_res != null:
		_model_root = scene_res.instantiate() as Node3D
		# glTF Mannequin faces +Z; rotate +90 deg Y so it faces +X (CombatEngine forward!)
		_model_root.rotation.y = PI * 0.5
		_model_root.scale = Vector3(b, h, b)
		_body_pivot.add_child(_model_root)

		_skeleton = _find_node_by_type(_model_root, "Skeleton3D") as Skeleton3D
		_anim_player = _find_node_by_type(_model_root, "AnimationPlayer") as AnimationPlayer
		_mesh_inst = _find_node_by_type(_model_root, "MeshInstance3D") as MeshInstance3D

		_apply_character_pbr_materials()
		_attach_character_gear()

		if _anim_player and _anim_player.has_animation("Idle_Loop"):
			_anim_player.play("Idle_Loop", 0.05)
			_current_anim = "Idle_Loop"

func _find_node_by_type(node: Node, type_name: String) -> Node:
	if node.get_class() == type_name:
		return node
	for ch in node.get_children():
		var found := _find_node_by_type(ch, type_name)
		if found != null:
			return found
	return null

func _apply_character_pbr_materials() -> void:
	if _mesh_inst == null:
		return
	var detail_nor := load("res://assets/textures/metal_nor.jpg") as Texture2D if ResourceLoader.exists("res://assets/textures/metal_nor.jpg") else null

	var cid: String = profile.get("id", "kazuo")
	var accent: Color = profile.get("accent", Color(0.7, 0.25, 1.0))
	var main_col: Color
	var joint_col: Color
	var main_metal := 0.28
	var main_rough := 0.36

	match cid:
		"kazuo":
			# Glossy obsidian-violet Mishima martial arts armor suit + crimson glowing trim
			main_col = Color(0.14, 0.11, 0.20)
			joint_col = Color(0.88, 0.16, 0.24)
			main_metal = 0.42
			main_rough = 0.28
		"ren":
			# Matte carbon-black tactical karate combat suit + blazing crimson seams
			main_col = Color(0.10, 0.11, 0.14)
			joint_col = Color(1.0, 0.22, 0.30)
			main_metal = 0.35
			main_rough = 0.34
		"jaguar":
			# Champion royal-blue & metallic gold wrestling titan
			main_col = Color(0.10, 0.28, 0.72)
			joint_col = Color(1.0, 0.76, 0.14)
			main_metal = 0.62
			main_rough = 0.24
		"drake":
			# Iconic yellow-and-black Jeet Kune Do dragon jumpsuit!
			main_col = Color(0.95, 0.74, 0.10)
			joint_col = Color(0.08, 0.08, 0.10)
			main_metal = 0.18
			main_rough = 0.38
		_:
			main_col = Color(0.2, 0.22, 0.28)
			joint_col = accent

	var mat_main := StandardMaterial3D.new()
	mat_main.albedo_color = main_col
	mat_main.metallic = main_metal
	mat_main.roughness = main_rough
	mat_main.clearcoat_enabled = true
	mat_main.clearcoat = 0.45
	mat_main.clearcoat_roughness = 0.25
	mat_main.rim_enabled = true
	mat_main.rim = 0.55
	mat_main.rim_tint = 0.4
	if detail_nor:
		mat_main.normal_enabled = true
		mat_main.normal_texture = detail_nor
		mat_main.normal_scale = 0.25
		mat_main.uv1_scale = Vector3(3.0, 3.0, 3.0)

	var mat_joint := StandardMaterial3D.new()
	mat_joint.albedo_color = joint_col
	mat_joint.metallic = 0.55
	mat_joint.roughness = 0.26
	mat_joint.emission_enabled = true
	mat_joint.emission = joint_col if cid != "drake" else accent
	mat_joint.emission_energy_multiplier = 0.55

	_mesh_inst.set_surface_override_material(0, mat_main)
	if _mesh_inst.get_surface_override_material_count() > 1:
		_mesh_inst.set_surface_override_material(1, mat_joint)

func _attach_character_gear() -> void:
	if _skeleton == null:
		return
	var cid: String = profile.get("id", "kazuo")
	var accent: Color = profile.get("accent", Color(0.8, 0.2, 1.0))
	var glove_col: Color = profile.get("glove_color", Color(0.9, 0.15, 0.2))
	var belt_col: Color = profile.get("belt_color", Color(0.9, 0.15, 0.2))

	# 1. Head Gear (Spiky Hair / Devil Eye / Golden Jaguar Mask / Headband)
	var head_attach := _make_bone_attach("DEF-head")
	if head_attach:
		if cid == "jaguar":
			# Golden Jaguar Luchador Mask + Ears + Snout + Glowing Eyes!
			var mask := _make_sphere(0.135, Color(0.98, 0.76, 0.16), 0.28, 0.45)
			mask.position = Vector3(0.0, 0.08, 0.01)
			head_attach.add_child(mask)
			var snout := _make_box(Vector3(0.11, 0.075, 0.13), Color(1.0, 0.88, 0.52), 0.35, 0.2)
			snout.position = Vector3(0.0, 0.05, 0.11)
			head_attach.add_child(snout)
			for sx in [-0.085, 0.085]:
				var ear := _make_box(Vector3(0.05, 0.09, 0.05), Color(0.98, 0.76, 0.16), 0.3, 0.4)
				ear.position = Vector3(sx, 0.21, 0.0)
				ear.rotation.z = -sx * 2.5
				head_attach.add_child(ear)
				var eye := _make_sphere(0.02, Color(0.15, 0.9, 1.0), 0.1, 0.0, true)
				eye.position = Vector3(sx * 0.52, 0.11, 0.115)
				head_attach.add_child(eye)
		elif cid == "kazuo":
			# Swept-back Mishima spiky hair + glowing red devil eye!
			for k in range(6):
				var sp := _make_box(Vector3(0.055, 0.055, 0.17), Color(0.05, 0.05, 0.08), 0.3, 0.25)
				sp.position = Vector3((float(k) - 2.5) * 0.038, 0.18 + float(k % 2) * 0.035, -0.05)
				sp.rotation.x = 0.45
				head_attach.add_child(sp)
			var red_eye := _make_sphere(0.018, Color(1.0, 0.08, 0.18), 0.1, 0.0, true)
			red_eye.position = Vector3(-0.042, 0.10, 0.115)
			head_attach.add_child(red_eye)
		elif cid == "ren":
			# Sharp forward-swept karate hair + crimson visor/brow accents
			for k in range(5):
				var sp := _make_box(Vector3(0.05, 0.05, 0.15), Color(0.06, 0.06, 0.09), 0.3, 0.2)
				sp.position = Vector3((float(k) - 2.0) * 0.042, 0.19, 0.03)
				sp.rotation.x = -0.35
				head_attach.add_child(sp)
		else:
			# Drake sleek martial arts headband + trailing ribbons!
			var band := _make_box(Vector3(0.24, 0.042, 0.24), Color(1.0, 0.48, 0.08), 0.35, 0.15, true)
			band.position = Vector3(0.0, 0.13, 0.0)
			head_attach.add_child(band)
			var tail := _make_box(Vector3(0.04, 0.22, 0.025), Color(1.0, 0.48, 0.08), 0.4, 0.1, true)
			tail.position = Vector3(0.0, 0.05, -0.15)
			tail.rotation.x = 0.55
			head_attach.add_child(tail)

	# 2. Combat Gauntlets on BOTH hands + Right-Fist Electric/Energy Core!
	_hand_l_attach = _make_bone_attach("DEF-hand.L")
	if _hand_l_attach:
		var gl := _make_box(Vector3(0.11, 0.13, 0.12), glove_col, 0.25, 0.55, false)
		gl.position = Vector3(0.0, 0.05, 0.0)
		_hand_l_attach.add_child(gl)

	_hand_r_attach = _make_bone_attach("DEF-hand.R")
	if _hand_r_attach:
		var gr := _make_box(Vector3(0.11, 0.13, 0.12), glove_col, 0.25, 0.55, false)
		gr.position = Vector3(0.0, 0.05, 0.0)
		_hand_r_attach.add_child(gr)

		_fist_glow = MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.15
		sm.height = 0.30
		_fist_glow.mesh = sm
		_fist_glow.position = Vector3(0.0, 0.06, 0.0)
		_fist_glow_mat = StandardMaterial3D.new()
		_fist_glow_mat.albedo_color = Color(accent.r, accent.g, accent.b, 0.72)
		_fist_glow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_fist_glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_fist_glow_mat.emission_enabled = true
		_fist_glow_mat.emission = accent
		_fist_glow_mat.emission_energy_multiplier = 4.0
		_fist_glow.material_override = _fist_glow_mat
		_fist_glow.visible = false
		_hand_r_attach.add_child(_fist_glow)

	_foot_r_attach = _make_bone_attach("DEF-foot.R")

	# 3. Championship Belt / Martial Arts Sash on Hips
	var hip_attach := _make_bone_attach("DEF-hips")
	if hip_attach:
		var belt := _make_box(Vector3(0.36, 0.08, 0.26), belt_col, 0.25, 0.75 if cid == "jaguar" else 0.2, cid == "jaguar")
		belt.position = Vector3(0.0, 0.04, 0.0)
		hip_attach.add_child(belt)

func _make_bone_attach(bone_name: String) -> BoneAttachment3D:
	if _skeleton == null or _skeleton.find_bone(bone_name) == -1:
		return null
	var ba := BoneAttachment3D.new()
	ba.bone_name = bone_name
	_skeleton.add_child(ba)
	return ba

func _make_box(sz: Vector3, col: Color, rough: float, metal: float, emissive: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = _make_mat(col, rough, metal, emissive)
	return mi

func _make_sphere(rad: float, col: Color, rough: float, metal: float, emissive: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = rad
	sm.height = rad * 2.0
	mi.mesh = sm
	mi.material_override = _make_mat(col, rough, metal, emissive)
	return mi

func _make_mat(col: Color, rough: float, metal: float, emissive: bool) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = rough
	mat.metallic = metal
	if emissive:
		mat.emission_enabled = true
		mat.emission = col
		mat.emission_energy_multiplier = 2.4
	return mat

func trigger_hit_shake(duration: float = 0.14) -> void:
	_hit_shake_timer = maxf(_hit_shake_timer, duration)

# ==============================================================================
# REAL SKELETAL ANIMATION + DYNAMIC MARTIAL ARTS OVERLAYS + MOTION TRAILS
# ==============================================================================
func sync_from_state(f: Dictionary, dt: float) -> void:
	_anim_time += dt

	# Position + impact micro-shake jitter!
	var shake := Vector3.ZERO
	if _hit_shake_timer > 0.0:
		_hit_shake_timer = maxf(0.0, _hit_shake_timer - dt)
		var m := 0.085
		shake = Vector3(randf_range(-m, m), randf_range(-m * 0.4, m * 0.4), randf_range(-m, m))
	position = f["pos"] + shake
	rotation.y = float(f["facing_angle"])

	# Aura & Power Crush visuals
	var heat_on: bool = f["heat_active"]
	var rage_on: bool = f["rage_active"]
	_aura_ring.visible = heat_on or rage_on
	if _aura_ring.visible:
		var ac := Color(1.0, 0.16, 0.22, 0.88) if (rage_on and not heat_on) else Color(0.16, 0.82, 1.0, 0.88)
		if heat_on and rage_on:
			ac = Color(1.0, 0.22, 0.70, 0.92)
		_aura_mat.albedo_color = ac
		_aura_mat.emission = ac
		_aura_ring.rotate_y(dt * 4.5)
		var pulse := 1.0 + sin(_anim_time * 11.0) * 0.09
		_aura_ring.scale = Vector3(pulse, 1.0, pulse)

	var st: int = f["state"]
	var sf: int = f["state_frame"]
	var mv: Dictionary = f["current_move"] if st in [CombatEngine.FighterState.ATTACK, CombatEngine.FighterState.THROW_START] else {}
	var mv_id: String = mv.get("id", "")

	_armor_halo.visible = st == CombatEngine.FighterState.ATTACK and mv.get("power_crush", false)
	if _fist_glow:
		_fist_glow.visible = st == CombatEngine.FighterState.ATTACK and (mv.get("electric", false) or mv.get("heat_smash", false) or mv.get("rage_art", false) or mv.get("homing", false))
		if _fist_glow.visible:
			var fc: Color = mv.get("fx_color", Color.CYAN)
			_fist_glow_mat.albedo_color = Color(fc.r, fc.g, fc.b, 0.78)
			_fist_glow_mat.emission = fc

	# Choose best real motion-captured skeletal animation for current state/move
	var target_anim := "Idle_Loop"
	var anim_speed := 1.0
	var restart_anim := (st != _last_state) or (mv_id != _last_move_id and st == CombatEngine.FighterState.ATTACK)
	var body_rot := Vector3.ZERO
	var body_offset := Vector3.ZERO
	var use_kick_overlay := false
	var kick_ext := 0.0
	var kick_high := false
	var use_uppercut_overlay := false
	var upper_ext := 0.0
	var trail_active := false
	var trail_is_foot := false

	match st:
		CombatEngine.FighterState.IDLE:
			target_anim = "Idle_Loop"
			body_rot.y = -0.22 # subtle martial arts bladed stance!
		CombatEngine.FighterState.WALK_FWD:
			target_anim = "Jog_Fwd_Loop" if Vector2(f["vel"].x, f["vel"].z).length() > 5.2 else "Walk_Loop"
			anim_speed = 1.35
		CombatEngine.FighterState.WALK_BACK:
			target_anim = "Walk_Loop"
			anim_speed = -1.15
		CombatEngine.FighterState.CROUCH:
			target_anim = "Crouch_Idle_Loop"
		CombatEngine.FighterState.SIDESTEP:
			target_anim = "Jog_Fwd_Loop"
			anim_speed = 1.6
			body_rot.x = float(f["sidestep_dir"]) * 0.32
			body_rot.y = float(f["sidestep_dir"]) * 0.55
		CombatEngine.FighterState.BLOCK_STAND:
			target_anim = "Punch_Enter"
			anim_speed = 0.4
			body_rot.z = 0.14
		CombatEngine.FighterState.BLOCK_CROUCH:
			target_anim = "Crouch_Idle_Loop"
			body_rot.z = 0.12
		CombatEngine.FighterState.HITSTUN:
			target_anim = "Hit_Head"
			anim_speed = 1.35
		CombatEngine.FighterState.LAUNCHED:
			target_anim = "Jump_Loop"
			body_rot.z = 1.05
		CombatEngine.FighterState.TORNADO:
			target_anim = "Jump_Loop"
			body_rot.z = 1.45
			body_rot.y = float(sf) * 0.6
		CombatEngine.FighterState.WALL_SPLAT:
			target_anim = "Hit_Chest"
			body_rot.z = 0.45
		CombatEngine.FighterState.KNOCKDOWN, CombatEngine.FighterState.KO:
			target_anim = "Death01"
			anim_speed = 1.4
		CombatEngine.FighterState.WAKEUP:
			target_anim = "Jump_Land"
			anim_speed = 1.5
		CombatEngine.FighterState.THROW_START:
			target_anim = "Push_Loop"
			anim_speed = 1.6
			if int(mv.get("anim", 0)) == MoveLibrary.AnimType.GIANT_SWING:
				body_rot.y = float(sf) * 0.52 # Spinning Giant Swing!
		CombatEngine.FighterState.THROWN:
			target_anim = "Jump_Loop"
			body_rot.z = 1.0
			body_rot.y = float(sf) * 0.5
		CombatEngine.FighterState.VICTORY:
			target_anim = "Dance_Loop"
			anim_speed = 1.0
		CombatEngine.FighterState.ATTACK:
			var startup: float = maxf(1.0, float(mv.get("startup", 10)))
			var active: float = maxf(1.0, float(mv.get("active", 3)))
			var recovery: float = maxf(1.0, float(mv.get("recovery", 14)))
			var total := startup + active + recovery
			var prog := clampf(float(sf) / total, 0.0, 1.0)
			var ext := 0.0
			if float(sf) < startup:
				ext = float(sf) / startup
			elif float(sf) <= startup + active:
				ext = 1.0
				trail_active = true
			else:
				ext = maxf(0.0, 1.0 - (float(sf) - startup - active) / recovery)

			var anim_t: int = int(mv.get("anim", MoveLibrary.AnimType.JAB_LEFT))
			match anim_t:
				MoveLibrary.AnimType.JAB_LEFT:
					target_anim = "Punch_Jab"
					anim_speed = 2.0
				MoveLibrary.AnimType.JAB_RIGHT, MoveLibrary.AnimType.HOOK_RIGHT:
					target_anim = "Punch_Cross"
					anim_speed = 1.95
				MoveLibrary.AnimType.UPPERCUT_ELECTRIC:
					target_anim = "Punch_Cross"
					anim_speed = 1.8
					use_uppercut_overlay = true
					upper_ext = ext
					body_offset.y = lerpf(-0.18, 0.14, ext)
					body_rot.y = lerpf(-0.55, 0.45, ext)
				MoveLibrary.AnimType.PALM_THRUST, MoveLibrary.AnimType.HEAT_BURST:
					target_anim = "Spell_Simple_Shoot"
					anim_speed = 1.9
				MoveLibrary.AnimType.OVERHEAD_SLAM, MoveLibrary.AnimType.LARIAT:
					target_anim = "Sword_Attack"
					anim_speed = 2.1
					if anim_t == MoveLibrary.AnimType.LARIAT:
						body_rot.y = prog * TAU
				MoveLibrary.AnimType.LOW_SWEEP:
					target_anim = "Crouch_Idle_Loop"
					body_offset.y = -0.35
					body_rot.y = prog * TAU
					use_kick_overlay = true
					kick_ext = ext
					trail_is_foot = true
				MoveLibrary.AnimType.LOW_POKE:
					target_anim = "Crouch_Idle_Loop"
					use_kick_overlay = true
					kick_ext = ext * 0.75
					trail_is_foot = true
				MoveLibrary.AnimType.MID_KICK, MoveLibrary.AnimType.HIGH_KICK, MoveLibrary.AnimType.AXE_KICK:
					target_anim = "Punch_Enter"
					use_kick_overlay = true
					kick_ext = ext
					kick_high = (anim_t != MoveLibrary.AnimType.MID_KICK)
					body_rot.z = 0.25 * ext if kick_high else 0.12 * ext
					trail_is_foot = true
				MoveLibrary.AnimType.HOP_KNEE:
					target_anim = "Jump_Start"
					body_offset.y = sin(prog * PI) * 0.68
					use_kick_overlay = true
					kick_ext = ext * 0.9
					trail_is_foot = true
				MoveLibrary.AnimType.FLIP_KICK:
					target_anim = "Jump_Loop"
					body_offset.y = sin(prog * PI) * 0.95
					body_rot.z = prog * TAU
					trail_is_foot = true
				MoveLibrary.AnimType.FLYING_KICK:
					target_anim = "Jump_Loop"
					body_offset.y = sin(prog * PI) * 0.65
					body_rot.z = 0.72 * ext
					use_kick_overlay = true
					kick_ext = ext
					trail_is_foot = true
				MoveLibrary.AnimType.SPIN_KICK:
					target_anim = "Jump_Start"
					body_rot.y = prog * TAU
					use_kick_overlay = true
					kick_ext = ext
					kick_high = true
					trail_is_foot = true
				MoveLibrary.AnimType.HEAT_SMASH, MoveLibrary.AnimType.RAGE_ART:
					target_anim = "Sword_Attack"
					anim_speed = 2.2
					body_offset.y = sin(prog * PI) * 0.45
					body_rot.y = sin(prog * PI * 3.0) * 0.7
					trail_active = true
				_:
					target_anim = "Punch_Cross"
					anim_speed = 1.8

	# Play real AnimationPlayer clip with smooth crossfade!
	if _anim_player and _anim_player.has_animation(target_anim):
		if restart_anim or target_anim != _current_anim:
			var blend := 0.04 if st == CombatEngine.FighterState.ATTACK else 0.10
			if anim_speed < 0.0:
				_anim_player.play_backwards(target_anim, blend)
				_anim_player.speed_scale = absf(anim_speed)
			else:
				_anim_player.play(target_anim, blend, anim_speed)
				_anim_player.speed_scale = 1.0
			_current_anim = target_anim

	_last_state = st
	_last_move_id = mv_id

	# Smoothly apply body orientation & airborne tilt
	var b_lerp := clampf(dt * 20.0, 0.0, 1.0)
	_body_pivot.position = _body_pivot.position.lerp(body_offset, b_lerp)
	_body_pivot.rotation = _body_pivot.rotation.lerp(body_rot, b_lerp)

	# Layer dynamic martial-arts leg kick / electric uppercut bone poses directly on Skeleton3D!
	if _skeleton:
		if use_kick_overlay:
			_apply_bone_override("DEF-thigh.R", Quaternion.from_euler(Vector3(-1.45 * kick_ext if not kick_high else -2.05 * kick_ext, 0.0, 0.25 * kick_ext)))
			_apply_bone_override("DEF-shin.R", Quaternion.from_euler(Vector3(0.25 * (1.0 - kick_ext), 0.0, 0.0)))
		if use_uppercut_overlay:
			_apply_bone_override("DEF-upper_arm.R", Quaternion.from_euler(Vector3(-2.1 * upper_ext, 0.0, 0.35 * upper_ext)))
			_apply_bone_override("DEF-forearm.R", Quaternion.from_euler(Vector3(-0.4 * upper_ext, 0.0, 0.0)))

	# Update 3D Motion Ribbon Trail!
	_update_motion_trail(trail_active, trail_is_foot, mv.get("fx_color", profile.get("accent", Color.CYAN)))

func _apply_bone_override(bone_name: String, rot_delta: Quaternion) -> void:
	var idx := _skeleton.find_bone(bone_name)
	if idx == -1:
		return
	var cur := _skeleton.get_bone_pose_rotation(idx)
	_skeleton.set_bone_pose_rotation(idx, cur * rot_delta)

func _update_motion_trail(active: bool, is_foot: bool, col: Color) -> void:
	var src_node: Node3D = _foot_r_attach if (is_foot and _foot_r_attach != null) else _hand_r_attach
	if active and src_node != null:
		_trail_points.append(src_node.global_position)
		if _trail_points.size() > 10:
			_trail_points.pop_front()
		_trail_mat.albedo_color = Color(col.r, col.g, col.b, 0.78)
		_trail_mat.emission = col
	elif not _trail_points.is_empty():
		_trail_points.pop_front()

	_trail_imm.clear_surfaces()
	if _trail_points.size() < 2:
		return

	_trail_imm.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var up_w := Vector3(0.0, 0.14, 0.0)
	for i in range(_trail_points.size()):
		var t := float(i) / float(_trail_points.size() - 1)
		var p: Vector3 = _trail_points[i]
		var half := up_w * (0.25 + t * 0.95)
		_trail_imm.surface_add_vertex(p + half)
		_trail_imm.surface_add_vertex(p - half)
	_trail_imm.surface_end()
