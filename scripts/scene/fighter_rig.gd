class_name FighterRig
extends Node3D

const ANIM_LIB_PATH := "res://assets/models/martial_anims.glb"

static var _cached_anims: Dictionary = {}

var profile: Dictionary = {}
var menu_preview_mode: bool = false

var _model_root: Node3D
var _body_pivot: Node3D
var _skeleton: Skeleton3D
var _anim_player: AnimationPlayer

# Bone attachments & grounded AAA VFX (NO cartoon hula-hoop rings!)
var _hand_r_attach: BoneAttachment3D
var _hand_l_attach: BoneAttachment3D
var _foot_r_attach: BoneAttachment3D
var _contact_shadow: MeshInstance3D
var _aura_light: OmniLight3D
var _aura_particles: CPUParticles3D
var _aura_particle_mat: StandardMaterial3D
var _armor_light: OmniLight3D
var _fist_glow: MeshInstance3D
var _fist_glow_mat: StandardMaterial3D

# 3D Motion Ribbon Trail
var _trail_mesh_inst: MeshInstance3D
var _trail_imm: ImmediateMesh
var _trail_mat: StandardMaterial3D
var _trail_points: Array = []

var _current_anim: String = ""
var _last_state: int = -1
var _last_move_id: String = ""
var _anim_time: float = 0.0
var _hit_shake_timer: float = 0.0

static func _ensure_anims_loaded() -> void:
	if not _cached_anims.is_empty():
		return
	var tmp: Node = null
	if ResourceLoader.exists(ANIM_LIB_PATH):
		var anim_scene := load(ANIM_LIB_PATH) as PackedScene
		if anim_scene != null:
			tmp = anim_scene.instantiate()
	if tmp == null and FileAccess.file_exists(ANIM_LIB_PATH):
		var bytes := FileAccess.get_file_as_bytes(ANIM_LIB_PATH)
		if bytes.size() > 0:
			var doc := GLTFDocument.new()
			var state := GLTFState.new()
			if doc.append_from_buffer(bytes, "", state) == OK:
				tmp = doc.generate_scene(state)
	if tmp == null:
		return
	var ap := _find_by_type_static(tmp, "AnimationPlayer") as AnimationPlayer
	if ap != null:
		for anim_name in ap.get_animation_list():
			var anim := ap.get_animation(anim_name)
			if anim != null:
				# Normalize key without any library prefix (e.g. "Idle_Loop")
				var clean_name := String(anim_name).get_file()
				if clean_name.contains("/"):
					clean_name = clean_name.split("/")[-1]
				_cached_anims[clean_name] = anim.duplicate(true)
	tmp.free()

static func _find_by_type_static(node: Node, type_name: String) -> Node:
	if node.get_class() == type_name:
		return node
	for ch in node.get_children():
		var found := _find_by_type_static(ch, type_name)
		if found != null:
			return found
	return null

func build_character(char_profile: Dictionary) -> void:
	_ensure_anims_loaded()
	profile = char_profile
	for ch in get_children():
		ch.queue_free()

	_skeleton = null
	_anim_player = null
	_hand_r_attach = null
	_hand_l_attach = null
	_foot_r_attach = null
	_fist_glow = null
	_current_anim = ""
	_last_state = -1
	_last_move_id = ""
	_trail_points.clear()

	var h: float = float(profile.get("height", 1.0))
	var b: float = float(profile.get("bulk", 1.0))
	var accent: Color = profile.get("accent", Color(0.8, 0.2, 1.0))

	_body_pivot = Node3D.new()
	add_child(_body_pivot)

	# Soft Grounded Contact Shadow right under the fighter's boots (grounds them on wet asphalt!)
	_contact_shadow = MeshInstance3D.new()
	var cdisc := CylinderMesh.new()
	cdisc.top_radius = 0.52
	cdisc.bottom_radius = 0.56
	cdisc.height = 0.008
	cdisc.radial_segments = 24
	_contact_shadow.mesh = cdisc
	_contact_shadow.position = Vector3(0.0, 0.006, 0.0)
	var cs_mat := StandardMaterial3D.new()
	cs_mat.albedo_color = Color(0.0, 0.0, 0.0, 0.52)
	cs_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cs_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_contact_shadow.material_override = cs_mat
	add_child(_contact_shadow)

	# Real-time Dynamic Heat / Rage Aura Light (casts colored light onto armor & wet asphalt puddles!)
	_aura_light = OmniLight3D.new()
	_aura_light.position = Vector3(0.0, 1.05, 0.0)
	_aura_light.light_color = accent
	_aura_light.light_energy = 0.0
	_aura_light.omni_range = 4.2
	add_child(_aura_light)

	# Subtle Rising Heat / Rage Sparks & Embers around fighter body
	_aura_particles = CPUParticles3D.new()
	_aura_particles.position = Vector3(0.0, 0.85, 0.0)
	_aura_particles.amount = 28
	_aura_particles.lifetime = 0.75
	_aura_particles.emitting = false
	_aura_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_aura_particles.emission_box_extents = Vector3(0.38, 0.65, 0.38)
	_aura_particles.direction = Vector3(0.0, 1.0, 0.0)
	_aura_particles.spread = 22.0
	_aura_particles.gravity = Vector3(0.0, 1.2, 0.0)
	_aura_particles.initial_velocity_min = 0.8
	_aura_particles.initial_velocity_max = 2.0
	var pmesh := BoxMesh.new()
	pmesh.size = Vector3(0.025, 0.14, 0.025)
	_aura_particle_mat = StandardMaterial3D.new()
	_aura_particle_mat.albedo_color = accent
	_aura_particle_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_aura_particle_mat.emission_enabled = true
	_aura_particle_mat.emission = accent
	_aura_particle_mat.emission_energy_multiplier = 4.0
	pmesh.material = _aura_particle_mat
	_aura_particles.mesh = pmesh
	add_child(_aura_particles)

	# Power Crush Golden Armor Flash Light
	_armor_light = OmniLight3D.new()
	_armor_light.position = Vector3(0.0, 1.25, 0.0)
	_armor_light.light_color = Color(1.0, 0.85, 0.22)
	_armor_light.light_energy = 0.0
	_armor_light.omni_range = 3.5
	_body_pivot.add_child(_armor_light)

	# World-space 3D Attack Motion Trail Ribbon
	_trail_imm = ImmediateMesh.new()
	_trail_mesh_inst = MeshInstance3D.new()
	_trail_mesh_inst.mesh = _trail_imm
	_trail_mesh_inst.top_level = true
	_trail_mat = StandardMaterial3D.new()
	_trail_mat.albedo_color = Color(accent.r, accent.g, accent.b, 0.82)
	_trail_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_trail_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_trail_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_trail_mat.emission_enabled = true
	_trail_mat.emission = accent
	_trail_mat.emission_energy_multiplier = 3.8
	_trail_mesh_inst.material_override = _trail_mat
	add_child(_trail_mesh_inst)

	# Load the fighter's distinct REAL multi-mesh 3D human character GLB!
	var mpath: String = profile.get("model_path", "res://assets/models/fighter_kazuo.glb")
	_model_root = _instantiate_glb(mpath)
	if _model_root != null:
		_model_root.rotation.y = PI * 0.5
		_model_root.scale = Vector3(b, h, b)
		_body_pivot.add_child(_model_root)
		_prepare_meshes(_model_root)

		_skeleton = _find_by_type_static(_model_root, "Skeleton3D") as Skeleton3D
		if _skeleton != null:
			_bind_animation_library()
			_attach_fighter_fx()

		if _anim_player and _anim_player.has_animation("Idle_Loop"):
			_anim_player.play("Idle_Loop", 0.0)
			_anim_player.advance(0.0)
			_current_anim = "Idle_Loop"

func _prepare_meshes(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.visible = true
		mi.extra_cull_margin = 5.0
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for ch in node.get_children():
		_prepare_meshes(ch)

func _instantiate_glb(res_path: String) -> Node3D:
	if ResourceLoader.exists(res_path):
		var scene_res := load(res_path) as PackedScene
		if scene_res != null:
			return scene_res.instantiate() as Node3D
	if FileAccess.file_exists(res_path):
		var bytes := FileAccess.get_file_as_bytes(res_path)
		if bytes.size() > 0:
			var doc := GLTFDocument.new()
			var state := GLTFState.new()
			if doc.append_from_buffer(bytes, "", state) == OK:
				return doc.generate_scene(state) as Node3D
	return null

func _bind_animation_library() -> void:
	# Manual deterministic stepping ensures ZERO stuck bones & perfect return-to-stance!
	_anim_player = AnimationPlayer.new()
	_anim_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_model_root.add_child(_anim_player)
	_anim_player.root_node = NodePath("..")

	var skel_rel_path := String(_model_root.get_path_to(_skeleton))
	var lib := AnimationLibrary.new()

	for anim_name in _cached_anims.keys():
		var src_anim: Animation = _cached_anims[anim_name]
		var dst_anim: Animation = src_anim.duplicate(true)
		for t in range(dst_anim.get_track_count()):
			var tp := dst_anim.track_get_path(t)
			var sub := tp.get_concatenated_subnames()
			if String(sub) != "":
				dst_anim.track_set_path(t, NodePath("%s:%s" % [skel_rel_path, String(sub)]))
		if String(anim_name).ends_with("_Loop") or String(anim_name) == "Swim_Idle":
			dst_anim.loop_mode = Animation.LOOP_LINEAR
		else:
			dst_anim.loop_mode = Animation.LOOP_NONE
		lib.add_animation(anim_name, dst_anim)

	_anim_player.add_animation_library("", lib)

func _attach_fighter_fx() -> void:
	var cid: String = profile.get("id", "kazuo")
	var accent: Color = profile.get("accent", Color(0.8, 0.2, 1.0))

	_hand_l_attach = _make_bone_attach("hand_l")
	_hand_r_attach = _make_bone_attach("hand_r")
	_foot_r_attach = _make_bone_attach("foot_r")

	if _hand_r_attach:
		_fist_glow = MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.14
		sm.height = 0.28
		_fist_glow.mesh = sm
		_fist_glow.position = Vector3(0.0, 0.05, 0.0)
		_fist_glow_mat = StandardMaterial3D.new()
		_fist_glow_mat.albedo_color = Color(accent.r, accent.g, accent.b, 0.80)
		_fist_glow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_fist_glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_fist_glow_mat.emission_enabled = true
		_fist_glow_mat.emission = accent
		_fist_glow_mat.emission_energy_multiplier = 4.5
		_fist_glow.material_override = _fist_glow_mat
		_fist_glow.visible = false
		_hand_r_attach.add_child(_fist_glow)

	var head_att := _make_bone_attach("Head")
	if head_att:
		if cid == "kazuo":
			var eye := MeshInstance3D.new()
			var es := SphereMesh.new()
			es.radius = 0.016
			es.height = 0.032
			eye.mesh = es
			eye.position = Vector3(-0.038, 0.06, 0.105)
			var em := StandardMaterial3D.new()
			em.albedo_color = Color(1.0, 0.1, 0.2)
			em.emission_enabled = true
			em.emission = Color(1.0, 0.1, 0.2)
			em.emission_energy_multiplier = 4.0
			eye.material_override = em
			head_att.add_child(eye)
		elif cid == "jaguar":
			for sx in [-0.075, 0.075]:
				var ear := MeshInstance3D.new()
				var eb := BoxMesh.new()
				eb.size = Vector3(0.045, 0.09, 0.045)
				ear.mesh = eb
				ear.position = Vector3(sx, 0.19, 0.0)
				ear.rotation.z = -sx * 2.8
				var e_mat := StandardMaterial3D.new()
				e_mat.albedo_color = Color(1.0, 0.78, 0.16)
				e_mat.metallic = 0.78
				e_mat.roughness = 0.22
				ear.material_override = e_mat
				head_att.add_child(ear)

func _make_bone_attach(bone_name: String) -> BoneAttachment3D:
	if _skeleton == null or _skeleton.find_bone(bone_name) == -1:
		return null
	var ba := BoneAttachment3D.new()
	ba.bone_name = bone_name
	_skeleton.add_child(ba)
	return ba

func trigger_hit_shake(duration: float = 0.14) -> void:
	_hit_shake_timer = maxf(_hit_shake_timer, duration)

func play_select_taunt() -> void:
	if _anim_player and _anim_player.has_animation("Yes"):
		_anim_player.play("Yes", 0.08, 1.25)
		_current_anim = "Yes"

func get_strike_world_pos(is_kick: bool) -> Vector3:
	if is_kick and _foot_r_attach != null:
		return _foot_r_attach.global_position
	if _hand_r_attach != null:
		return _hand_r_attach.global_position
	return global_position + Vector3(0.0, 1.25, 0.0)

# ==============================================================================
# DETERMINISTIC SKELETAL STEPPING: RESET -> ADVANCE ANIMATION -> CLEAN OVERLAY
# GUARANTEES ZERO STUCK ATTACK POSES & SILKY RETURN TO FIGHTING STANCE!
# ==============================================================================
func sync_from_state(f: Dictionary, dt: float) -> void:
	_anim_time += dt

	# Keep contact shadow glued to floor even during airborne juggles!
	if _contact_shadow:
		var h_y: float = maxf(0.0, float(f["pos"].y))
		_contact_shadow.position = Vector3(0.0, -h_y + 0.008, 0.0)
		var sh_scale := clampf(1.0 - h_y * 0.22, 0.38, 1.0)
		_contact_shadow.scale = Vector3(sh_scale, 1.0, sh_scale)

	# Menu Preview Mode: clean folded-arms stance & selection taunt!
	if menu_preview_mode:
		position = f["pos"]
		rotation.y = float(f["facing_angle"])
		_aura_light.light_energy = 0.0
		_aura_particles.emitting = false
		_armor_light.light_energy = 0.0
		if _fist_glow:
			_fist_glow.visible = false
		_body_pivot.position = Vector3.ZERO
		_body_pivot.rotation = Vector3.ZERO
		if _anim_player:
			if _current_anim == "Yes":
				if not _anim_player.is_playing():
					_anim_player.play("Idle_FoldArms_Loop", 0.18)
					_current_anim = "Idle_FoldArms_Loop"
			elif _current_anim != "Idle_FoldArms_Loop" and _anim_player.has_animation("Idle_FoldArms_Loop"):
				_anim_player.play("Idle_FoldArms_Loop", 0.15)
				_current_anim = "Idle_FoldArms_Loop"
			if _skeleton:
				_skeleton.reset_bone_poses()
			_anim_player.advance(dt)
		return

	# Position + micro impact shake jitter
	var shake := Vector3.ZERO
	if _hit_shake_timer > 0.0:
		_hit_shake_timer = maxf(0.0, _hit_shake_timer - dt)
		var m := 0.08
		shake = Vector3(randf_range(-m, m), randf_range(-m * 0.35, m * 0.35), randf_range(-m, m))
	position = f["pos"] + shake
	rotation.y = float(f["facing_angle"])

	# Grounded AAA Heat & Rage Dynamic Aura Lighting + Sparks (reflects on wet asphalt!)
	var heat_on: bool = f["heat_active"]
	var rage_on: bool = f["rage_active"]
	if heat_on or rage_on:
		var ac := Color(1.0, 0.14, 0.18) if (rage_on and not heat_on) else Color(0.14, 0.78, 1.0)
		if heat_on and rage_on:
			ac = Color(1.0, 0.22, 0.65)
		_aura_light.light_color = ac
		_aura_light.light_energy = 2.6 + sin(_anim_time * 10.0) * 0.55
		_aura_particle_mat.albedo_color = ac
		_aura_particle_mat.emission = ac
		_aura_particles.emitting = true
	else:
		_aura_light.light_energy = 0.0
		_aura_particles.emitting = false

	var st: int = f["state"]
	var sf: int = f["state_frame"]
	var mv: Dictionary = f["current_move"] if st in [CombatEngine.FighterState.ATTACK, CombatEngine.FighterState.THROW_START] else {}
	var mv_id: String = mv.get("id", "")

	_armor_light.light_energy = 4.0 if (st == CombatEngine.FighterState.ATTACK and mv.get("power_crush", false)) else 0.0
	if _fist_glow:
		_fist_glow.visible = st == CombatEngine.FighterState.ATTACK and (mv.get("electric", false) or mv.get("heat_smash", false) or mv.get("rage_art", false) or mv.get("homing", false))
		if _fist_glow.visible:
			var fc: Color = mv.get("fx_color", Color.CYAN)
			_fist_glow_mat.albedo_color = Color(fc.r, fc.g, fc.b, 0.85)
			_fist_glow_mat.emission = fc

	var target_anim := "Idle_Loop"
	var anim_speed := 1.0
	var restart_anim := (st != _last_state) or (mv_id != _last_move_id and st == CombatEngine.FighterState.ATTACK)
	var body_rot := Vector3.ZERO
	var body_offset := Vector3.ZERO
	var use_kick := false
	var kick_ext := 0.0
	var kick_high := false
	var use_punch := false
	var punch_ext := 0.0
	var punch_is_left := false
	var punch_upper := false
	var trail_active := false
	var trail_is_foot := false

	match st:
		CombatEngine.FighterState.IDLE:
			target_anim = "Idle_Loop"
			body_rot.y = -0.24 # classic sideways martial arts guard!
		CombatEngine.FighterState.WALK_FWD:
			target_anim = "Jog_Fwd_Loop" if Vector2(f["vel"].x, f["vel"].z).length() > 5.0 else "Walk_Loop"
			anim_speed = 1.35
		CombatEngine.FighterState.WALK_BACK:
			target_anim = "Walk_Loop"
			anim_speed = -1.2
		CombatEngine.FighterState.CROUCH:
			target_anim = "Slide_Loop"
			body_offset.y = -0.22
		CombatEngine.FighterState.SIDESTEP:
			target_anim = "Roll" if sf < 12 else "Jog_Fwd_Loop"
			anim_speed = 1.75
			body_rot.x = float(f["sidestep_dir"]) * 0.28
			body_rot.y = float(f["sidestep_dir"]) * 0.55
		CombatEngine.FighterState.BLOCK_STAND:
			target_anim = "Idle_FoldArms_Loop"
			body_rot.z = 0.14
		CombatEngine.FighterState.BLOCK_CROUCH:
			target_anim = "Slide_Loop"
			body_offset.y = -0.24
			body_rot.z = 0.14
		CombatEngine.FighterState.HITSTUN:
			target_anim = "Jump_Land"
			anim_speed = 1.5
			body_rot.z = 0.34
			body_rot.y = 0.22
		CombatEngine.FighterState.LAUNCHED:
			target_anim = "Jump_Loop"
			body_rot.z = 1.05
		CombatEngine.FighterState.TORNADO:
			target_anim = "Jump_Loop"
			body_rot.z = 1.45
			body_rot.y = float(sf) * 0.62
		CombatEngine.FighterState.WALL_SPLAT:
			target_anim = "Jump_Loop"
			body_rot.z = 0.42
		CombatEngine.FighterState.KNOCKDOWN, CombatEngine.FighterState.KO:
			target_anim = "Death01"
			anim_speed = 1.4
		CombatEngine.FighterState.WAKEUP:
			target_anim = "Jump_Land"
			anim_speed = 1.6
		CombatEngine.FighterState.THROW_START:
			target_anim = "OverhandThrow"
			anim_speed = 1.5
			if int(mv.get("anim", 0)) == MoveLibrary.AnimType.GIANT_SWING:
				body_rot.y = float(sf) * 0.56
		CombatEngine.FighterState.THROWN:
			target_anim = "Jump_Loop"
			body_rot.z = 1.05
			body_rot.y = float(sf) * 0.52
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
				ext = smoothstep(0.0, 1.0, float(sf) / startup)
			elif float(sf) <= startup + active:
				ext = 1.0
				trail_active = true
			else:
				ext = maxf(0.0, 1.0 - smoothstep(0.0, 1.0, (float(sf) - startup - active) / recovery))

			var anim_t: int = int(mv.get("anim", MoveLibrary.AnimType.JAB_LEFT))
			match anim_t:
				MoveLibrary.AnimType.JAB_LEFT:
					target_anim = "Sword_Regular_A"
					anim_speed = 2.4
					use_punch = true
					punch_ext = ext
					punch_is_left = true
					body_rot.y = lerpf(-0.32, 0.38, ext)
				MoveLibrary.AnimType.JAB_RIGHT, MoveLibrary.AnimType.HOOK_RIGHT:
					target_anim = "Sword_Regular_A"
					anim_speed = 2.2
					use_punch = true
					punch_ext = ext
					body_rot.y = lerpf(0.25, -0.52, ext)
				MoveLibrary.AnimType.UPPERCUT_ELECTRIC:
					target_anim = "Sword_Dash"
					anim_speed = 2.1
					use_punch = true
					punch_ext = ext
					punch_upper = true
					body_offset.y = lerpf(-0.20, 0.14, ext)
					body_rot.y = lerpf(-0.55, 0.45, ext)
					trail_active = ext > 0.45
				MoveLibrary.AnimType.PALM_THRUST, MoveLibrary.AnimType.HEAT_BURST:
					target_anim = "Spell_Simple_Shoot"
					anim_speed = 2.0
				MoveLibrary.AnimType.OVERHEAD_SLAM:
					target_anim = "OverhandThrow"
					anim_speed = 2.1
				MoveLibrary.AnimType.LARIAT:
					target_anim = "Shield_Dash"
					anim_speed = 2.0
					body_rot.y = prog * TAU
				MoveLibrary.AnimType.LOW_SWEEP:
					target_anim = "Slide_Start"
					anim_speed = 1.9
					body_offset.y = -0.30 * ext
					body_rot.y = prog * TAU
					use_kick = true
					kick_ext = ext
					trail_is_foot = true
				MoveLibrary.AnimType.LOW_POKE:
					target_anim = "Slide_Start"
					anim_speed = 1.8
					use_kick = true
					kick_ext = ext * 0.75
					trail_is_foot = true
				MoveLibrary.AnimType.MID_KICK, MoveLibrary.AnimType.HIGH_KICK, MoveLibrary.AnimType.AXE_KICK:
					target_anim = "Idle_Loop"
					anim_speed = 1.2
					use_kick = true
					kick_ext = ext
					kick_high = (anim_t != MoveLibrary.AnimType.MID_KICK)
					body_rot.z = (0.28 if kick_high else 0.14) * ext
					trail_is_foot = true
				MoveLibrary.AnimType.HOP_KNEE:
					target_anim = "Jump_Start"
					anim_speed = 1.8
					body_offset.y = sin(prog * PI) * 0.65
					use_kick = true
					kick_ext = ext * 0.85
					trail_is_foot = true
				MoveLibrary.AnimType.FLIP_KICK:
					target_anim = "Roll"
					anim_speed = 2.1
					body_offset.y = sin(prog * PI) * 0.92
					body_rot.z = prog * TAU
					trail_is_foot = true
				MoveLibrary.AnimType.FLYING_KICK:
					target_anim = "Jump_Loop"
					body_offset.y = sin(prog * PI) * 0.65
					body_rot.z = 0.72 * ext
					use_kick = true
					kick_ext = ext
					trail_is_foot = true
				MoveLibrary.AnimType.SPIN_KICK:
					target_anim = "Jump_Start"
					body_rot.y = prog * TAU
					use_kick = true
					kick_ext = ext
					kick_high = true
					trail_is_foot = true
				MoveLibrary.AnimType.HEAT_SMASH, MoveLibrary.AnimType.RAGE_ART:
					target_anim = "Sword_Dash"
					anim_speed = 2.3
					body_offset.y = sin(prog * PI) * 0.42
					body_rot.y = sin(prog * PI * 3.0) * 0.72
					trail_active = true
				_:
					target_anim = "Sword_Regular_A"
					anim_speed = 2.0

	# STEP 1: Trigger or recover AnimationPlayer cleanly!
	if _anim_player and _anim_player.has_animation(target_anim):
		var needs_play := restart_anim or target_anim != _current_anim or (target_anim.ends_with("_Loop") and not _anim_player.is_playing())
		if needs_play:
			var blend := 0.04 if st == CombatEngine.FighterState.ATTACK else 0.12
			if anim_speed < 0.0:
				_anim_player.play_backwards(target_anim, blend)
				_anim_player.speed_scale = absf(anim_speed)
			else:
				_anim_player.play(target_anim, blend, anim_speed)
				_anim_player.speed_scale = 1.0
			_current_anim = target_anim

	_last_state = st
	_last_move_id = mv_id

	# STEP 2: Smooth body pivot transform back to upright neutral stance!
	var b_lerp := clampf(dt * 20.0, 0.0, 1.0)
	_body_pivot.position = _body_pivot.position.lerp(body_offset, b_lerp)
	_body_pivot.rotation = _body_pivot.rotation.lerp(body_rot, b_lerp)

	# STEP 3: Reset skeleton -> Advance AnimationPlayer -> Apply non-compounding strike overlay!
	# This mathematically guarantees NO bone can EVER remain stuck after an attack ends!
	if _skeleton:
		_skeleton.reset_bone_poses()
	if _anim_player:
		_anim_player.advance(dt)

	if _skeleton:
		# Subtle Tekken fighting-guard fist lift in IDLE so fighters look ready to brawl!
		if st == CombatEngine.FighterState.IDLE:
			_apply_bone_override("upperarm_l", Quaternion.from_euler(Vector3(-0.62, 0.18, 0.25)))
			_apply_bone_override("lowerarm_l", Quaternion.from_euler(Vector3(-0.95, 0.0, 0.0)))
			_apply_bone_override("upperarm_r", Quaternion.from_euler(Vector3(-0.55, -0.18, -0.25)))
			_apply_bone_override("lowerarm_r", Quaternion.from_euler(Vector3(-1.05, 0.0, 0.0)))
		if use_kick and kick_ext > 0.01:
			_apply_bone_override("thigh_r", Quaternion.from_euler(Vector3((-2.05 if kick_high else -1.45) * kick_ext, 0.0, 0.25 * kick_ext)))
			_apply_bone_override("calf_r", Quaternion.from_euler(Vector3(0.25 * (1.0 - kick_ext), 0.0, 0.0)))
		if use_punch and punch_ext > 0.01:
			var arm_b := "upperarm_l" if punch_is_left else "upperarm_r"
			var fore_b := "lowerarm_l" if punch_is_left else "lowerarm_r"
			var pitch := (-2.1 if punch_upper else -1.45) * punch_ext
			_apply_bone_override(arm_b, Quaternion.from_euler(Vector3(pitch, 0.0, 0.22 * punch_ext)))
			_apply_bone_override(fore_b, Quaternion.from_euler(Vector3(-0.3 * punch_ext, 0.0, 0.0)))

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
		_trail_mat.albedo_color = Color(col.r, col.g, col.b, 0.85)
		_trail_mat.emission = col
	elif not _trail_points.is_empty():
		_trail_points.pop_front()

	_trail_imm.clear_surfaces()
	if _trail_points.size() < 2:
		return

	_trail_imm.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var up_w := Vector3(0.0, 0.13, 0.0)
	for i in range(_trail_points.size()):
		var t := float(i) / float(_trail_points.size() - 1)
		var p: Vector3 = _trail_points[i]
		var half := up_w * (0.25 + t * 0.95)
		_trail_imm.surface_add_vertex(p + half)
		_trail_imm.surface_add_vertex(p - half)
	_trail_imm.surface_end()
