extends SceneTree
## Bake Frank's rotations from his mesh bind pose onto each imported VRM humanoid.
## Run with Godot --headless --script res://tools/build_frank_vrm.gd after importing.

const PACK := "res://assets/animations/Unity/Frank_Fighting_Set4/Assets/"
const GODETTE := "res://assets/characters/godette/Godette_vrm_v4.vrm"
const GODETTE_LIBRARY := "res://assets/characters/godette/frank_animations.res"
const CLIPS := {
	"block_crouch": "Basic_Move/Guard_Crouch_Block",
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
# The frame ranges come from the Unity FBX metadata. Each take starts at its first
# authored frame and is sampled at 60 FPS before Godot import.
const FS4_TAKES := {
	"01_Frank_FS4_Basic": [400, {
		"guard": Vector2i(400, 480), "crouch_guard": Vector2i(560, 620),
		"dash": Vector2i(1140, 1167), "backdash": Vector2i(1190, 1220),
	}],
	"02_Frank_FS4_Attack1": [2300, {
		"jab": Vector2i(2300, 2338), "cross": Vector2i(3200, 3239),
	}],
	"23_Frank_FS4_Locomotion": [300, {
		"sidestep_left": Vector2i(970, 1000), "sidestep_right": Vector2i(1020, 1050),
		"walk_guard": Vector2i(1300, 1340), "walk_back": Vector2i(1360, 1400),
	}],
}
const LOOPING := ["guard", "walk_guard", "walk_back", "crouch_guard"]
const COMPACT_GUARD_CLIPS := ["guard", "crouch_guard", "walk_guard", "walk_back",
	"dash", "backdash", "sidestep_left", "sidestep_right"]
var _compact_guard := false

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
	var args := OS.get_cmdline_user_args()
	if args.size() not in [0, 2, 3] or (args.size() == 3 and args[2] != "--compact-guard"):
		push_error("After --, pass an imported avatar, a destination library and optional --compact-guard.")
		quit(1)
		return
	_compact_guard = args.size() == 3
	var avatar_path := GODETTE if args.is_empty() else args[0]
	var output_path := GODETTE_LIBRARY if args.is_empty() else args[1]
	var scene := load(avatar_path) as PackedScene
	if not scene:
		quit(1)
		return
	var avatar := scene.instantiate() as Node3D
	var target := avatar.find_child("GeneralSkeleton", true, false) as Skeleton3D
	if not target or target.find_bone("Hips") < 0:
		push_error("Expected a VRM humanoid skeleton in " + avatar_path)
		avatar.free()
		quit(1)
		return
	var path := avatar.get_path_to(target)
	var library := AnimationLibrary.new()
	_add_fs3_clips(library, target, path)
	_add_fs4_clips(library, target, path)
	var result := ResourceSaver.save(library, output_path, ResourceSaver.FLAG_COMPRESS)
	print("%s: %d clips, save status %d" % [output_path, library.get_animation_list().size(), result])
	avatar.free()
	quit(int(result != OK))


func _add_fs3_clips(library: AnimationLibrary, target: Skeleton3D, path: NodePath) -> void:
	var bind_scene := load(PACK + "Meshes/Frank_FS3_SkeletalMeshes.FBX").instantiate() as Node3D
	var bind := bind_scene.find_child("Skeleton3D", true, false) as Skeleton3D
	for clip: String in CLIPS:
		var full: String = CLIPS[clip]
		var asset := PACK + "FS3 Animations/%s/Frank_FS3@%s.FBX" % [full.get_base_dir(), full.get_file()]
		var source_scene := load(asset).instantiate() as Node3D
		var source := source_scene.find_child("Skeleton3D", true, false) as Skeleton3D
		var player := source_scene.find_child("AnimationPlayer", true, false) as AnimationPlayer
		var take := player.get_animation(&"Take 001")
		var baked := _bake(take, source, bind, target, path, Vector2(0, take.length))
		baked.loop_mode = Animation.LOOP_LINEAR if clip in LOOPING else Animation.LOOP_NONE
		library.add_animation(clip, baked)
		source_scene.free()
	bind_scene.free()


func _add_fs4_clips(library: AnimationLibrary, target: Skeleton3D, path: NodePath) -> void:
	var bind_scene := load(PACK + "Meshes/Frank_FS4_SkeletalMeshes.FBX").instantiate() as Node3D
	var bind := bind_scene.find_child("Skeleton3D", true, false) as Skeleton3D
	for take_name: String in FS4_TAKES:
		var spec: Array = FS4_TAKES[take_name]
		var source_scene := load(PACK + "FS4 Animations/FBX/" + take_name + ".FBX").instantiate() as Node3D
		var player := source_scene.find_child("AnimationPlayer", true, false) as AnimationPlayer
		var take := player.get_animation(&"Take 001")
		var rig := Skeleton3D.new()
		var paths := {}
		_collect_node_rig(source_scene, source_scene.get_node("Frank_root"), rig, paths)
		for clip: String in spec[1]:
			var frames: Vector2i = spec[1][clip] - Vector2i.ONE * int(spec[0])
			var times := Vector2(frames) / 60.0
			var baked := _bake(take, rig, bind, target, path, times, paths, &"Frank_pelvis")
			if clip in ["walk_guard", "walk_back"]:
				var root_track := take.find_track(paths[&"Frank_root"], Animation.TYPE_POSITION_3D)
				if root_track >= 0:
					var travel := take.position_track_interpolate(root_track, times.y) - take.position_track_interpolate(root_track, times.x)
					var target_hips := target.get_bone_global_rest(target.find_bone("Hips")).origin.y
					var source_hips := bind.get_bone_global_rest(bind.find_bone("Frank_pelvis")).origin.y
					baked.set_meta(&"stride_speed", Vector2(travel.x, travel.z).length() * target_hips / (source_hips * baked.length))
			if _compact_guard and clip in COMPACT_GUARD_CLIPS:
				_tuck_guard(baked, target, path)
			baked.loop_mode = Animation.LOOP_LINEAR if clip in LOOPING else Animation.LOOP_NONE
			library.add_animation(clip, baked)
		rig.free()
		source_scene.free()
	bind_scene.free()


## Fold the elbows in for a long-armed avatar. Leave the original leg motion and
## strikes intact, and retain the forearm-to-hand rotation from the source clip.
func _tuck_guard(clip: Animation, rig: Skeleton3D, path: NodePath) -> void:
	var tracks := {}
	for i in rig.get_bone_count():
		var track := clip.find_track(NodePath("%s:%s" % [path, rig.get_bone_name(i)]), Animation.TYPE_ROTATION_3D)
		if track >= 0:
			tracks[i] = track
	var aim := {}
	for side in ["Left", "Right"]:
		var sign_x := 1.0 if side == "Left" else -1.0
		var arm := rig.find_bone(side + "UpperArm")
		var elbow := rig.find_bone(side + "LowerArm")
		var wrist := rig.find_bone(side + "Hand")
		if arm < 0 or elbow < 0 or wrist < 0:
			continue
		aim[arm] = [rig.get_bone_rest(elbow).origin.normalized(), Vector3(sign_x * 0.34, -0.84, 0.44).normalized(), 0.52]
		aim[elbow] = [rig.get_bone_rest(wrist).origin.normalized(), Vector3(-sign_x * 0.46, 0.68, 0.56).normalized(), 0.66]
	if aim.is_empty():
		return
	var poses: Array[Quaternion] = []
	poses.resize(rig.get_bone_count())
	var samples := clip.track_get_key_count(tracks.values()[0])
	for frame in samples:
		for i in rig.get_bone_count():
			var parent := rig.get_bone_parent(i)
			var parent_rotation := poses[parent] if parent >= 0 else Quaternion.IDENTITY
			var local := rig.get_bone_rest(i).basis.get_rotation_quaternion()
			if tracks.has(i):
				local = clip.track_get_key_value(tracks[i], frame)
			var pose := (parent_rotation * local).normalized()
			if aim.has(i) and tracks.has(i):
				var spec: Array = aim[i]
				var posed_direction: Vector3 = pose * spec[0]
				if posed_direction.length_squared() > 0.99:
					var delta := Quaternion(posed_direction.normalized(), spec[1])
					pose = (Quaternion.IDENTITY.slerp(delta, spec[2]) * pose).normalized()
					clip.track_set_key_value(tracks[i], frame, (parent_rotation.inverse() * pose).normalized())
			poses[i] = pose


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
