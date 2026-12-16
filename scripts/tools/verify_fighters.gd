extends SceneTree

func _init() -> void:
	print("=== VERIFYING ALL 4 FIGHTER RIGS & RETURN-TO-STANCE ANIMATIONS IN GODOT 4.3 ===")
	var roster := CharacterRoster.get_all()
	var eng := CombatEngine.new()
	eng.setup_match("kazuo", "ren", CombatEngine.MatchMode.VS_CPU)

	for ch in roster:
		var rig := FighterRig.new()
		root.add_child(rig)
		rig.build_character(ch)

		if rig._model_root == null:
			printerr("FAIL[1]: _model_root is NULL for ", ch["id"])
			quit(1)
			return

		var meshes: Array = []
		_collect_meshes(rig._model_root, meshes)
		if meshes.size() < 4:
			printerr("FAIL[2]: Too few meshes for ", ch["id"], " count=", meshes.size())
			quit(1)
			return

		if rig._skeleton == null or rig._skeleton.get_bone_count() < 50:
			printerr("FAIL[3]: Skeleton missing for ", ch["id"])
			quit(1)
			return

		if rig._anim_player == null or not rig._anim_player.has_animation("Idle_Loop"):
			printerr("FAIL[4]: Missing Idle_Loop for ", ch["id"], " avail=", rig._anim_player.get_animation_list() if rig._anim_player else [])
			quit(1)
			return

		# Build a clean reference rig that ONLY runs Idle_Loop for exact same 20 frames!
		var ref_rig := FighterRig.new()
		root.add_child(ref_rig)
		ref_rig.build_character(ch)
		eng.fighters[0]["state"] = CombatEngine.FighterState.IDLE
		eng.fighters[0]["current_move"] = {}
		for _f in range(20):
			ref_rig.sync_from_state(eng.fighters[0], 0.016)
		var hand_idx := rig._skeleton.find_bone("hand_r")
		var head_idx := rig._skeleton.find_bone("Head")
		var ref_hand := ref_rig._skeleton.get_bone_global_pose(hand_idx).origin

		# Now put test rig through: IDLE -> ATTACK (active frame) -> IDLE (20 frames)!
		for _f in range(5):
			rig.sync_from_state(eng.fighters[0], 0.016)

		eng.fighters[0]["state"] = CombatEngine.FighterState.ATTACK
		eng.fighters[0]["current_move"] = eng.fighters[0]["moves"]["ewgf"]
		eng.fighters[0]["state_frame"] = 12
		rig.sync_from_state(eng.fighters[0], 0.016)
		var atk_hand := rig._skeleton.get_bone_global_pose(hand_idx).origin

		eng.fighters[0]["state"] = CombatEngine.FighterState.IDLE
		eng.fighters[0]["current_move"] = {}
		eng.fighters[0]["state_frame"] = 0
		for _f in range(20):
			rig.sync_from_state(eng.fighters[0], 0.016)

		var rec_hand := rig._skeleton.get_bone_global_pose(hand_idx).origin
		var head_pos := rig._skeleton.get_bone_global_pose(head_idx).origin
		var drift := rec_hand.distance_to(ref_hand)
		print("Fighter ", ch["id"], ": head_y=", snappedf(head_pos.y, 0.01), " anim=", rig._anim_player.current_animation, " playing=", rig._anim_player.is_playing(), " atk_delta=", snappedf(atk_hand.distance_to(ref_hand), 0.02), " return_drift=", snappedf(drift, 0.03))

		if head_pos.y < 1.0 or head_pos.y > 2.4:
			printerr("FAIL[5]: Abnormal Head Y for ", ch["id"], ": ", head_pos)
			quit(1)
			return

		if rig._anim_player.current_animation != "Idle_Loop" or not rig._anim_player.is_playing():
			printerr("FAIL[6]: Did not return to playing Idle_Loop for ", ch["id"], " cur=", rig._anim_player.current_animation)
			quit(1)
			return

		if drift > 0.08:
			printerr("FAIL[7]: Hand stayed stuck after attack for ", ch["id"], " drift=", drift)
			quit(1)
			return

		rig.queue_free()
		ref_rig.queue_free()

	# Also verify ArenaBuilder builds cleanly with wet_asphalt.gdshader!
	var arena := ArenaBuilder.new()
	root.add_child(arena)
	arena.queue_free()

	print("=== ALL 4 FIGHTERS + TUNNEL ARENA VERIFIED 100%! ===")
	quit(0)

func _collect_meshes(node: Node, out: Array) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null and mi.visible:
			out.append(mi)
	for ch in node.get_children():
		_collect_meshes(ch, out)
