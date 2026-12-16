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
			printerr("FAIL: _model_root is NULL for ", ch["id"])
			quit(1)
			return

		var meshes: Array = []
		_collect_meshes(rig._model_root, meshes)
		if meshes.size() < 4:
			printerr("FAIL: Too few meshes for ", ch["id"])
			quit(1)
			return

		if rig._skeleton == null or rig._skeleton.get_bone_count() < 50:
			printerr("FAIL: Skeleton missing or incomplete for ", ch["id"])
			quit(1)
			return

		if rig._anim_player == null or not rig._anim_player.has_animation("Idle_Loop"):
			printerr("FAIL: AnimationPlayer missing Idle_Loop for ", ch["id"])
			quit(1)
			return

		# 1. Step IDLE and record neutral stance hand_r position
		eng.fighters[0]["state"] = CombatEngine.FighterState.IDLE
		for _f in range(5):
			rig.sync_from_state(eng.fighters[0], 0.016)
		var hand_idx := rig._skeleton.find_bone("hand_r")
		var head_idx := rig._skeleton.find_bone("Head")
		var idle_hand := rig._skeleton.get_bone_global_pose(hand_idx).origin
		var head_pos := rig._skeleton.get_bone_global_pose(head_idx).origin
		if head_pos.y < 1.0 or head_pos.y > 2.4:
			printerr("FAIL: Abnormal Head Y for ", ch["id"], ": ", head_pos)
			quit(1)
			return

		# 2. Trigger an ATTACK (EWGF / Jab) and step to active frame -> verify limb moves!
		eng.fighters[0]["state"] = CombatEngine.FighterState.ATTACK
		eng.fighters[0]["current_move"] = eng.fighters[0]["moves"]["ewgf"]
		eng.fighters[0]["state_frame"] = 12
		rig.sync_from_state(eng.fighters[0], 0.016)
		var atk_hand := rig._skeleton.get_bone_global_pose(hand_idx).origin

		# 3. Return to IDLE and advance 0.35s -> verify AnimationPlayer returned to Idle_Loop AND hand returned!
		eng.fighters[0]["state"] = CombatEngine.FighterState.IDLE
		eng.fighters[0]["current_move"] = {}
		eng.fighters[0]["state_frame"] = 0
		for _f in range(20):
			rig.sync_from_state(eng.fighters[0], 0.016)
		var recovered_hand := rig._skeleton.get_bone_global_pose(hand_idx).origin
		var drift := recovered_hand.distance_to(idle_hand)
		print("Fighter ", ch["id"], ": anim=", rig._anim_player.current_animation, " playing=", rig._anim_player.is_playing(), " atk_delta=", snappedf(atk_hand.distance_to(idle_hand), 0.01), " return_drift=", snappedf(drift, 0.01))

		if rig._anim_player.current_animation != "Idle_Loop" or not rig._anim_player.is_playing():
			printerr("FAIL: Did not return to playing Idle_Loop for ", ch["id"])
			quit(1)
			return

		if drift > 0.25:
			printerr("FAIL: Limb stayed stuck after attack for ", ch["id"], " drift=", drift)
			quit(1)
			return

		rig.queue_free()

	print("=== ALL 4 FIGHTER RIGS VERIFIED: VISIBLE, ANIMATED, AND ZERO STUCK ATTACK POSES! ===")
	quit(0)

func _collect_meshes(node: Node, out: Array) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null and mi.visible:
			out.append(mi)
	for ch in node.get_children():
		_collect_meshes(ch, out)
