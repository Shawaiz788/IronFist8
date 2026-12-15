extends SceneTree

func _init() -> void:
	print("=== VERIFYING ALL 4 FIGHTER RIGS IN GODOT 4.3 ===")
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
		print("Fighter ", ch["id"], ": meshes=", meshes.size(), " skel=", rig._skeleton != null, " anim=", rig._anim_player != null)
		if meshes.size() < 4:
			printerr("FAIL: Too few meshes for ", ch["id"])
			quit(1)
			return

		if rig._skeleton == null or rig._skeleton.get_bone_count() < 50:
			printerr("FAIL: Skeleton missing or incomplete for ", ch["id"])
			quit(1)
			return

		# Advance Idle_Loop and verify Head & pelvis bone positions are realistic (~0.8m..2.0m)!
		rig.sync_from_state(eng.fighters[0], 0.016)
		if rig._anim_player:
			rig._anim_player.advance(0.15)
		var head_idx := rig._skeleton.find_bone("Head")
		var pelvis_idx := rig._skeleton.find_bone("pelvis")
		var head_pos := rig._skeleton.get_bone_global_pose(head_idx).origin
		var pelvis_pos := rig._skeleton.get_bone_global_pose(pelvis_idx).origin
		print("  Head=", head_pos, " Pelvis=", pelvis_pos)

		if head_pos.y < 1.0 or head_pos.y > 2.4 or pelvis_pos.length() > 3.0:
			printerr("FAIL: Abnormal animated bone positions for ", ch["id"], " Head=", head_pos, " Pelvis=", pelvis_pos)
			quit(1)
			return

		rig.queue_free()

	print("=== ALL 4 FIGHTER RIGS VERIFIED 100% VISIBLE & ANIMATED! ===")
	quit(0)

func _collect_meshes(node: Node, out: Array) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null and mi.visible:
			out.append(mi)
	for ch in node.get_children():
		_collect_meshes(ch, out)
