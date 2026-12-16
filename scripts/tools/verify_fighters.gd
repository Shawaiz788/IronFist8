extends SceneTree

func _init() -> void:
	var stage := "all"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--stage="):
			stage = arg.substr(8)

	var roster := CharacterRoster.get_all()
	var eng := CombatEngine.new()
	eng.setup_match("kazuo", "ren", CombatEngine.MatchMode.VS_CPU)

	if stage == "arena":
		var arena := ArenaBuilder.new()
		root.add_child(arena)
		arena.queue_free()
		print("PASS arena")
		quit(0)
		return

	for ch in roster:
		var rig := FighterRig.new()
		root.add_child(rig)
		rig.build_character(ch)

		if stage == "models" or stage == "all":
			if rig._model_root == null or rig._skeleton == null or rig._skeleton.get_bone_count() < 50:
				printerr("FAIL models for ", ch["id"])
				quit(1)
				return
			var meshes: Array = []
			_collect_meshes(rig._model_root, meshes)
			if meshes.size() < 4:
				printerr("FAIL meshes for ", ch["id"])
				quit(1)
				return

		if stage == "anims" or stage == "all":
			var idle_a := rig.resolve_anim("Idle_Loop")
			var walk_a := rig.resolve_anim("Walk_Loop")
			var fold_a := rig.resolve_anim("Idle_FoldArms_Loop")
			var atk_a := rig.resolve_anim("Sword_Regular_A")
			if rig._anim_player == null or idle_a == "" or walk_a == "" or fold_a == "" or atk_a == "":
				printerr("FAIL anims for ", ch["id"], " avail=", rig._anim_player.get_animation_list() if rig._anim_player else [])
				quit(1)
				return

		if stage == "stance" or stage == "all":
			var ref_rig := FighterRig.new()
			root.add_child(ref_rig)
			ref_rig.build_character(ch)
			eng.fighters[0]["state"] = CombatEngine.FighterState.IDLE
			eng.fighters[0]["current_move"] = {}
			for _f in range(20):
				ref_rig.sync_from_state(eng.fighters[0], 0.016)
			var hand_idx := rig._skeleton.find_bone("hand_r")
			var ref_hand := ref_rig._skeleton.get_bone_global_pose(hand_idx).origin

			for _f in range(5):
				rig.sync_from_state(eng.fighters[0], 0.016)
			eng.fighters[0]["state"] = CombatEngine.FighterState.ATTACK
			eng.fighters[0]["current_move"] = eng.fighters[0]["moves"]["ewgf"]
			eng.fighters[0]["state_frame"] = 12
			rig.sync_from_state(eng.fighters[0], 0.016)

			eng.fighters[0]["state"] = CombatEngine.FighterState.IDLE
			eng.fighters[0]["current_move"] = {}
			eng.fighters[0]["state_frame"] = 0
			for _f in range(20):
				rig.sync_from_state(eng.fighters[0], 0.016)

			var rec_hand := rig._skeleton.get_bone_global_pose(hand_idx).origin
			var drift := rec_hand.distance_to(ref_hand)
			var expected_idle := rig.resolve_anim("Idle_Loop")
			print("Stance ", ch["id"], ": anim=", rig._anim_player.current_animation, " expected=", expected_idle, " playing=", rig._anim_player.is_playing(), " drift=", drift)
			if String(rig._anim_player.current_animation) != expected_idle or not rig._anim_player.is_playing() or drift > 0.12:
				printerr("FAIL stance for ", ch["id"], " drift=", drift)
				quit(1)
				return
			ref_rig.queue_free()

		rig.queue_free()

	print("PASS stage=", stage)
	quit(0)

func _collect_meshes(node: Node, out: Array) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null and mi.visible:
			out.append(mi)
	for ch in node.get_children():
		_collect_meshes(ch, out)
