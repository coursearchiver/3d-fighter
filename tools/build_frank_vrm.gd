extends SceneTree
## Bake Frank's rotations from his mesh bind pose onto each imported VRM humanoid.
## Run with Godot --headless --script res://tools/build_frank_vrm.gd after importing.

const PACK := "res://assets/animations/Unity/Frank_Fighting_Set4/Assets/"
const AVATARS := {
	"godette": "res://assets/characters/godette/Godette_vrm_v4.vrm",
}
const CLIPS := {
	"guard": "Basic_Move/Guard_Stand_Idle", "walk_guard": "Locomotion/Walk_F",
	"walk_back": "Locomotion/Walk_B", "dash": "Basic_Move/Dash",
	"backdash": "Basic_Move/BackDash", "sidestep": "Basic_Move/Step_L",
	"crouch_guard": "Basic_Move/Guard_Crouch_Idle", "block_crouch": "Basic_Move/Guard_Crouch_Block",
	"block_stand": "Basic_Move/Guard_Stand_Block", "jump": "Basic_Move/Jump_Short",
	"land": "Soft_Landing/SoftLanding_F", "hit_high": "Hit/Hit_High_F",
	"hit_mid": "Hit/Hit_Mid_F", "knockback": "Hit/Hit_KnockBack01",
	"getup": "Getup/Getup01", "throw": "Grapple/Grapple_F1",
	"thrown": "Grapple/Hit_Grapple_F1", "wall_splat": "Hit/Hit_Wall_B",
	"heavy": "Kick/Kick01",
	"advance": "Kick/Kick03", "low": "Punch/Punch07_Crouch", "sweep": "Kick/Kick13_Crouch",
	"air_light": "Punch/Air_Punch01", "air_heavy": "Kick/Air_Kick_In-Place",
	"power_strike": "Punch/Punch03", "shoulder_rush": "Punch/BodyCheck",
	"rising_kick": "Kick/Kick02", "special": "Fury/Fury01", "victory": "Basic_Move/Provoke",
}
# Unity's Attack1 clips are slices of a single 60 FPS take starting at frame 2300.
const FS4_ATTACK_TAKE := "FS4 Animations/FBX/02_Frank_FS4_Attack1.FBX"
const FS4_ATTACK_START := 2300
const FS4_ATTACKS := {"jab": Vector2i(2300, 2338), "cross": Vector2i(3200, 3239)}
const LOOPING := ["guard", "walk_guard", "walk_back", "crouch_guard"]
const CORE := {
	"Hips": "pelvis", "Spine": "spine_01", "Chest": "spine_02", "UpperChest": "spine_03",
	"Neck": "neck_01", "Head": "head",
}
const LIMBS := {
	"Shoulder": "clavicle", "UpperArm": "upperarm", "LowerArm": "lowerarm", "Hand": "hand",
	"UpperLeg": "thigh", "LowerLeg": "calf", "Foot": "foot", "Toes": "ball",
}
const FINGERS := {"Index": "index", "Middle": "middle", "Ring": "ring", "Little": "pinky", "Thumb": "thumb"}


func _initialize() -> void:
	var bind_scene := load(PACK + "Meshes/Frank_FS3_SkeletalMeshes.FBX").instantiate() as Node3D
	var bind := bind_scene.find_child("Skeleton3D", true, false) as Skeleton3D
	var fs4_bind_scene := load(PACK + "Meshes/Frank_FS4_SkeletalMeshes.FBX").instantiate() as Node3D
	var fs4_bind := fs4_bind_scene.find_child("Skeleton3D", true, false) as Skeleton3D
	var fs4_scene := load(PACK + FS4_ATTACK_TAKE).instantiate() as Node3D
	var fs4_player := fs4_scene.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var fs4_rig := Skeleton3D.new()
	var fs4_paths := {}
	_collect_node_rig(fs4_scene, fs4_scene.get_node("Frank_root"), fs4_rig, fs4_paths)
	var failed := false
	for id: String in AVATARS:
		if not ResourceLoader.exists(AVATARS[id]):
			continue
		var avatar := load(AVATARS[id]).instantiate() as Node3D
		var target := avatar.find_child("GeneralSkeleton", true, false) as Skeleton3D
		var library := AnimationLibrary.new()
		for clip: String in CLIPS:
			var full: String = CLIPS[clip]
			var path := PACK + "FS3 Animations/%s/Frank_FS3@%s.FBX" % [full.get_base_dir(), full.get_file()]
			var source_scene := load(path).instantiate() as Node3D
			var source := source_scene.find_child("Skeleton3D", true, false) as Skeleton3D
			var player := source_scene.find_child("AnimationPlayer", true, false) as AnimationPlayer
			var take := player.get_animation(&"Take 001")
			var baked := _bake(take, source, bind, target, avatar.get_path_to(target), Vector2(0, take.length))
			baked.loop_mode = Animation.LOOP_LINEAR if clip in LOOPING else Animation.LOOP_NONE
			library.add_animation(clip, baked)
			source_scene.free()
		var fs4_take := fs4_player.get_animation(&"Take 001")
		for clip: String in FS4_ATTACKS:
			var frames: Vector2i = FS4_ATTACKS[clip] - Vector2i.ONE * FS4_ATTACK_START
			var times := Vector2(frames) / 60.0
			var baked := _bake(fs4_take, fs4_rig, fs4_bind, target, avatar.get_path_to(target), times, fs4_paths, &"Frank_pelvis")
			library.add_animation(clip, baked)
		var path := String(AVATARS[id]).get_base_dir() + "/frank_animations.res"
		var result := ResourceSaver.save(library, path, ResourceSaver.FLAG_COMPRESS)
		print(path, " â€” ", library.get_animation_list().size(), " clips, save status ", result)
		failed = failed or result != OK
		avatar.free()
	bind_scene.free()
	fs4_rig.free()
	fs4_scene.free()
	fs4_bind_scene.free()
	quit(int(failed))


func _bone_map() -> Dictionary:
	var mapping := CORE.duplicate()
	for side: String in ["Left", "Right"]:
		var suffix := "_l" if side == "Left" else "_r"
		for limb: String in LIMBS:
			mapping[side + limb] = LIMBS[limb] + suffix
		for finger: String in FINGERS:
			var segments := ["Metacarpal", "Proximal", "Distal"] if finger == "Thumb" else ["Proximal", "Intermediate", "Distal"]
			for i in range(3):
				mapping[side + finger + segments[i]] = "%s_0%d%s" % [FINGERS[finger], i + 1, suffix]
	return mapping


## The FS4 attack take imports as animated Node3Ds. Represent the chain in the same
## form as the FS3 skeleton so both go through the same retargeter.
func _collect_node_rig(root: Node3D, node: Node3D, rig: Skeleton3D, paths: Dictionary, parent := -1) -> void:
	var bone := rig.add_bone(node.name)
	rig.set_bone_parent(bone, parent)
	rig.set_bone_rest(bone, node.transform)
	paths[node.name] = root.get_path_to(node)
	for child in node.get_children():
		if child is Node3D and not child is Skeleton3D:
			_collect_node_rig(root, child, rig, paths, bone)


func _bake(clip: Animation, source: Skeleton3D, bind: Skeleton3D, target: Skeleton3D,
		path: NodePath, times: Vector2, source_paths: Dictionary = {}, pelvis: StringName = &"pelvis") -> Animation:
	var result := Animation.new()
	result.length = times.y - times.x
	var rotation_tracks := {}
	var hip_source := source.find_bone(pelvis)
	var hip_target := target.find_bone("Hips")
	var hip_path: NodePath = source_paths.get(pelvis, NodePath("Skeleton3D:" + pelvis))
	var hip_position := clip.find_track(hip_path, Animation.TYPE_POSITION_3D)
	var mapping := _bone_map()
	mapping["Hips"] = pelvis
	var source_bones := {}
	var bind_inverse := {}
	var output_tracks := {}
	for i in source.get_bone_count():
		var name := source.get_bone_name(i)
		var track_path: NodePath = source_paths.get(name, NodePath("Skeleton3D:" + name))
		rotation_tracks[i] = clip.find_track(track_path, Animation.TYPE_ROTATION_3D)
	for i in target.get_bone_count():
		var name := target.get_bone_name(i)
		if not mapping.has(name):
			continue
		source_bones[i] = source.find_bone(mapping[name])
		bind_inverse[i] = bind.get_bone_global_rest(bind.find_bone(mapping[name])).basis.get_rotation_quaternion().inverse()
		output_tracks[i] = result.add_track(Animation.TYPE_ROTATION_3D)
		result.track_set_path(output_tracks[i], NodePath("%s:%s" % [path, name]))
	var hips_track := result.add_track(Animation.TYPE_POSITION_3D)
	result.track_set_path(hips_track, NodePath("%s:Hips" % path))
	var hip_height := bind.get_bone_global_rest(bind.find_bone(pelvis)).origin.y
	var height_ratio := target.get_bone_global_rest(hip_target).origin.y / hip_height
	var frames := maxi(1, ceili(result.length * 30.0))
	var source_global: Array[Quaternion] = []
	source_global.resize(source.get_bone_count())
	var target_global: Array[Quaternion] = []
	target_global.resize(target.get_bone_count())
	for frame in range(frames + 1):
		var time := result.length * float(frame) / frames
		var source_time := times.x + time
		for i in source.get_bone_count():
			var track: int = rotation_tracks[i]
			var rotation := clip.rotation_track_interpolate(track, source_time) if track >= 0 else source.get_bone_rest(i).basis.get_rotation_quaternion()
			var parent := source.get_bone_parent(i)
			source_global[i] = (source_global[parent] * rotation).normalized() if parent >= 0 else rotation
		for i in target.get_bone_count():
			var parent := target.get_bone_parent(i)
			var parent_rotation := target_global[parent] if parent >= 0 else Quaternion.IDENTITY
			var local_rest := target.get_bone_rest(i).basis.get_rotation_quaternion()
			if output_tracks.has(i):
				var global_rest := target.get_bone_global_rest(i).basis.get_rotation_quaternion()
				var global_rotation: Quaternion = source_global[source_bones[i]] * bind_inverse[i] * global_rest
				target_global[i] = global_rotation.normalized()
				result.rotation_track_insert_key(output_tracks[i], time, (parent_rotation.inverse() * target_global[i]).normalized())
			else:
				target_global[i] = (parent_rotation * local_rest).normalized()
		# The simulation owns horizontal travel. Preserve the motion of the hips vertically.
		var source_hip := clip.position_track_interpolate(hip_position, source_time) if hip_position >= 0 else source.get_bone_rest(hip_source).origin
		var target_hip := target.get_bone_rest(hip_target).origin
		target_hip.y += (source_hip.y - hip_height) * height_ratio
		result.position_track_insert_key(hips_track, time, target_hip)
	return result
