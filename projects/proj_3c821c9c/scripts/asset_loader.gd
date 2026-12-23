class_name AssetLoader
extends RefCounted

## Safe resource loader with strict existence checks and GLB grounding/scaling helpers.
## Never uses AudioStreamGenerator or raw procedural PCM noise loops.

static func load_glb_or_fallback(glb_path: String, fallback_builder: Callable) -> Node3D:
	if ResourceLoader.exists(glb_path):
		var res = load(glb_path)
		if res is PackedScene:
			var inst = res.instantiate()
			if inst is Node3D:
				return inst
	return fallback_builder.call()

static func load_audio_safe(path: String) -> AudioStream:
	if path.is_empty():
		return null
	if ResourceLoader.exists(path):
		var stream = load(path)
		if stream is AudioStream:
			return stream
	if FileAccess.file_exists(path):
		var lower := path.to_lower()
		var bytes := FileAccess.get_file_as_bytes(path)
		if bytes.size() > 64:
			if lower.ends_with(".mp3"):
				var mp3 := AudioStreamMP3.new()
				mp3.data = bytes
				return mp3
	return null

static func fit_node_to_height(node: Node3D, target_height: float, ground_y: float = 0.0) -> void:
	var bounds := _compute_merged_aabb(node, Transform3D.IDENTITY)
	if bounds.size.y < 0.001:
		return
	var scale_factor := target_height / bounds.size.y
	scale_factor = clampf(scale_factor, 0.02, 20.0)
	node.scale = node.scale * scale_factor
	# Recompute to seat cleanly on ground_y
	bounds = _compute_merged_aabb(node, node.transform)
	var offset_y := ground_y - bounds.position.y
	node.position.y += offset_y

static func center_xz_and_ground(node: Node3D, target_height: float, ground_y: float = 0.0) -> void:
	var bounds := _compute_merged_aabb(node, Transform3D.IDENTITY)
	if bounds.size.y < 0.001:
		return
	var s := clampf(target_height / bounds.size.y, 0.02, 20.0)
	node.scale = Vector3.ONE * s
	var scaled_bounds := _compute_merged_aabb(node, node.transform)
	var cx := scaled_bounds.position.x + scaled_bounds.size.x * 0.5
	var cz := scaled_bounds.position.z + scaled_bounds.size.z * 0.5
	node.position.x -= cx
	node.position.z -= cz
	node.position.y += ground_y - scaled_bounds.position.y

static func _compute_merged_aabb(node: Node, xform: Transform3D) -> AABB:
	var has_any := false
	var merged := AABB()
	for child in node.get_children():
		var child_xform := xform
		if child is Node3D:
			child_xform = xform * child.transform
		if child is MeshInstance3D and child.mesh != null:
			var aabb: AABB = child.mesh.get_aabb()
			var transformed := _transform_aabb(aabb, child_xform)
			if not has_any:
				merged = transformed
				has_any = true
			else:
				merged = merged.merge(transformed)
		var sub := _compute_merged_aabb(child, child_xform)
		if sub.size != Vector3.ZERO:
			if not has_any:
				merged = sub
				has_any = true
			else:
				merged = merged.merge(sub)
	return merged

static func _transform_aabb(aabb: AABB, xform: Transform3D) -> AABB:
	var corners := [
		aabb.position,
		aabb.position + Vector3(aabb.size.x, 0, 0),
		aabb.position + Vector3(0, aabb.size.y, 0),
		aabb.position + Vector3(0, 0, aabb.size.z),
		aabb.position + Vector3(aabb.size.x, aabb.size.y, 0),
		aabb.position + Vector3(aabb.size.x, 0, aabb.size.z),
		aabb.position + Vector3(0, aabb.size.y, aabb.size.z),
		aabb.position + aabb.size,
	]
	var min_v: Vector3 = xform * corners[0]
	var max_v: Vector3 = min_v
	for i in range(1, 8):
		var p: Vector3 = xform * corners[i]
		min_v.x = minf(min_v.x, p.x)
		min_v.y = minf(min_v.y, p.y)
		min_v.z = minf(min_v.z, p.z)
		max_v.x = maxf(max_v.x, p.x)
		max_v.y = maxf(max_v.y, p.y)
		max_v.z = maxf(max_v.z, p.z)
	return AABB(min_v, max_v - min_v)

static func make_mat(color: Color, roughness: float = 0.85, metallic: float = 0.0, emission_color: Color = Color.BLACK, emission_energy: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	if emission_energy > 0.0:
		m.emission_enabled = true
		m.emission = emission_color
		m.emission_energy_multiplier = emission_energy
	return m

static func find_animation_player(root: Node) -> AnimationPlayer:
	if root is AnimationPlayer:
		return root
	for child in root.get_children():
		var found := find_animation_player(child)
		if found != null:
			return found
	return null

static func build_static_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, node_name: String = "SolidBox") -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = pos
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	if mat != null:
		mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	body.add_child(mi)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)

	parent.add_child(body)
	return body

static func build_static_cylinder(parent: Node3D, radius: float, height: float, pos: Vector3, mat: Material, node_name: String = "SolidCylinder") -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = pos
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = height
	cyl.radial_segments = 16
	mi.mesh = cyl
	if mat != null:
		mi.material_override = mat
	body.add_child(mi)

	var col := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	col.shape = shape
	body.add_child(col)

	parent.add_child(body)
	return body

static func load_audio_safe(path: String) -> AudioStream:
	if path.is_empty():
		return null
	if ResourceLoader.exists(path):
		var res := load(path)
		if res is AudioStream:
			return res
	if FileAccess.file_exists(path) and path.to_lower().ends_with(".mp3"):
		var f := FileAccess.open(path, FileAccess.READ)
		if f != null:
			var stream := AudioStreamMP3.new()
			stream.data = f.get_buffer(f.get_length())
			f.close()
			return stream
	return null

static func play_animation_safe(root: Node, target_name: String, blend: float = 0.2, speed: float = 1.0) -> bool:
	var anim_player := find_animation_player(root)
	if anim_player == null:
		return false
	var target_lower := target_name.to_lower()
	for anim_name in anim_player.get_animation_list():
		if anim_name.to_lower() == target_lower or anim_name.to_lower().contains(target_lower):
			anim_player.play(anim_name, blend, speed)
			return true
	return false

static func set_material_override_recursive(root: Node, mat: Material) -> void:
	if root is MeshInstance3D:
		(root as MeshInstance3D).material_override = mat
	for child in root.get_children():
		set_material_override_recursive(child, mat)