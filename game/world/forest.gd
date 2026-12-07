class_name Forest
extends Node3D
## Draws Nature: trees and bushes as MultiMeshes in 80 m chunks, so the camera only draws what
## it sees. Each chunk has a detailed and a cheap version; the cheap one takes over from
## LOD_DISTANCE on. Berries show only when they are ripe.

const CHUNK_M := 80.0
const LOD_DISTANCE := 150.0

var _berry_nodes: Array[MultiMeshInstance3D] = []


func build(nature: Nature) -> void:
	var groups := {}  # key "kind|cx|cz" -> Array[Transform3D]
	var customs := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for t in nature.tree_pos.size():
		var p := nature.tree_pos[t]
		var key := "%d|%d|%d" % [nature.tree_kind[t], floori(p.x / CHUNK_M), floori(p.z / CHUNK_M)]
		if not groups.has(key):
			groups[key] = []
			customs[key] = []
		var s := nature.tree_size[t]
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.9, 1.15), s))
		groups[key].append(Transform3D(basis, p - Vector3(0, 0.15, 0)))
		customs[key].append(Color(rng.randf(), rng.randf(), 0, 0))
	for key: String in groups:
		var parts := key.split("|")
		var kind := int(parts[0])
		var centre := Vector3((int(parts[1]) + 0.5) * CHUNK_M, 0.0, (int(parts[2]) + 0.5) * CHUNK_M)
		var near_mesh := TreeMeshes.spruce(true) if kind == Nature.TreeKind.SPRUCE else TreeMeshes.birch(true)
		var far_mesh := TreeMeshes.spruce(false) if kind == Nature.TreeKind.SPRUCE else TreeMeshes.birch(false)
		var near := _multimesh(near_mesh, groups[key], customs[key], centre)
		near.visibility_range_end = LOD_DISTANCE
		near.visibility_range_end_margin = 10.0
		add_child(near)
		var far := _multimesh(far_mesh, groups[key], customs[key], centre)
		far.visibility_range_begin = LOD_DISTANCE
		far.visibility_range_begin_margin = 10.0
		add_child(far)
	# Bushes and berries (few: one chunk-free MultiMesh each).
	var bushes: Array = []
	var bcustom: Array = []
	for b in nature.bush_pos.size():
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.8, 1.25))
		bushes.append(Transform3D(basis, nature.bush_pos[b] - Vector3(0, 0.1, 0)))
		bcustom.append(Color(rng.randf(), rng.randf(), 0, 0))
	if not bushes.is_empty():
		add_child(_multimesh(TreeMeshes.bush(), bushes, bcustom, Vector3.ZERO))
		var berries := _multimesh(TreeMeshes.berries(), bushes, bcustom, Vector3.ZERO)
		berries.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(berries)
		_berry_nodes.append(berries)


func _multimesh(mesh: Mesh, xforms: Array, custom: Array, centre: Vector3) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		var x: Transform3D = xforms[i]
		x.origin -= centre
		mm.set_instance_transform(i, x)
		mm.set_instance_custom_data(i, custom[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.position = centre
	return node


func set_berries_visible(ripe: bool) -> void:
	for n in _berry_nodes:
		n.visible = ripe
