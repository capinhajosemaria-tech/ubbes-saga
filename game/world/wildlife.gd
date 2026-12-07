class_name Wildlife
extends Node3D
## Deer that follow the herds of the simulation: each deer wanders around its herd's spot,
## walks when it is far behind and grazes (head down) when it is close. Visual only.

const WALK_SPEED := 2.2

var _nature: Nature
var _map: WorldMap
var _deer: Array[Dictionary] = []  # {node, head, herd, offset, pos, heading, graze, t}
var _rng := RandomNumberGenerator.new()


func build(nature: Nature, map: WorldMap) -> void:
	_nature = nature
	_map = map
	_rng.seed = 404
	var body_mesh := _body_mesh()
	var head_mesh := _head_mesh(false)
	var stag_mesh := _head_mesh(true)
	for h in nature.herds.size():
		var herd: Dictionary = nature.herds[h]
		for k in int(herd["size"]):
			var node := Node3D.new()
			var body := MeshInstance3D.new()
			body.mesh = body_mesh
			node.add_child(body)
			var head := MeshInstance3D.new()
			head.mesh = stag_mesh if k == 0 else head_mesh
			head.position = Vector3(0.0, 1.05, 0.55)
			node.add_child(head)
			add_child(node)
			var offset := Vector2(_rng.randf_range(-5, 5), _rng.randf_range(-5, 5))
			var pos: Vector2 = (herd["pos"] as Vector2) + offset
			_deer.append({"node": node, "head": head, "herd": h, "offset": offset, "pos": pos,
				"heading": _rng.randf() * TAU, "graze": 0.0, "t": _rng.randf() * 10.0})


func _process(delta: float) -> void:
	if _nature == null:
		return
	for d in _deer:
		d["t"] = float(d["t"]) + delta
		var herd: Dictionary = _nature.herds[d["herd"]]
		var goal: Vector2 = (herd["pos"] as Vector2) + (d["offset"] as Vector2)
		var pos: Vector2 = d["pos"]
		var to_goal := goal - pos
		var walking := to_goal.length() > 1.5
		if walking:
			var step := minf(to_goal.length(), WALK_SPEED * delta * (2.5 if to_goal.length() > 20.0 else 1.0))
			pos += to_goal.normalized() * step
			var want := atan2(to_goal.x, to_goal.y)
			d["heading"] = lerp_angle(float(d["heading"]), want, minf(1.0, delta * 4.0))
			d["graze"] = maxf(0.0, float(d["graze"]) - delta * 2.0)
		else:
			# Now and then pick a new spot near the herd.
			if _rng.randf() < delta * 0.08:
				d["offset"] = Vector2(_rng.randf_range(-6, 6), _rng.randf_range(-6, 6))
			d["graze"] = minf(1.0, float(d["graze"]) + delta * 0.8)
		d["pos"] = pos
		var node: Node3D = d["node"]
		var y := _map.height_at(pos.x, pos.y)
		var bob := absf(sin(float(d["t"]) * 7.0)) * 0.06 if walking else 0.0
		node.position = Vector3(pos.x, y + bob, pos.y)
		node.rotation.y = float(d["heading"])
		var head: MeshInstance3D = d["head"]
		head.rotation.x = lerpf(-0.15, 0.95, float(d["graze"])) + sin(float(d["t"]) * 1.7) * 0.05


static func _box(b: TreeMeshes.Builder, c: Vector3, s: Vector3, shade: float) -> void:
	var col := Color(shade, 0.5, 0.0)
	var faces := [
		[Vector3.UP, Vector3.RIGHT, Vector3.BACK], [Vector3.DOWN, Vector3.RIGHT, Vector3.BACK],
		[Vector3.RIGHT, Vector3.UP, Vector3.BACK], [Vector3.LEFT, Vector3.UP, Vector3.BACK],
		[Vector3.BACK, Vector3.RIGHT, Vector3.UP], [Vector3.FORWARD, Vector3.RIGHT, Vector3.UP]]
	for f: Array in faces:
		var n: Vector3 = f[0]
		var u: Vector3 = f[1]
		var v: Vector3 = f[2]
		var fc := c + Vector3(n.x * s.x, n.y * s.y, n.z * s.z) * 0.5
		var hu := Vector3(u.x * s.x, u.y * s.y, u.z * s.z) * 0.5
		var hv := Vector3(v.x * s.x, v.y * s.y, v.z * s.z) * 0.5
		var p0 := fc - hu - hv
		var p1 := fc + hu - hv
		var p2 := fc + hu + hv
		var p3 := fc - hu + hv
		b.tri(p0, p1, p2, n, n, n, col, col, col, n)
		b.tri(p0, p2, p3, n, n, n, col, col, col, n)


static func _body_mesh() -> ArrayMesh:
	var b := TreeMeshes.Builder.new()
	_box(b, Vector3(0, 0.95, 0), Vector3(0.42, 0.45, 1.15), 0.9)
	_box(b, Vector3(0, 0.98, -0.62), Vector3(0.3, 0.3, 0.2), 1.0)  # rump
	for lx in [-0.14, 0.14]:
		for lz in [-0.42, 0.42]:
			_box(b, Vector3(lx, 0.4, lz), Vector3(0.09, 0.8, 0.09), 0.5)
	var mesh := ArrayMesh.new()
	b.commit(mesh, TreeMeshes.material(Color(0.42, 0.28, 0.17), false, 0.0, 0.0, 0.9))
	return mesh


static func _head_mesh(antlers: bool) -> ArrayMesh:
	var b := TreeMeshes.Builder.new()
	# Neck going up and forward from the pivot, head at the end.
	_box(b, Vector3(0, 0.25, 0.12), Vector3(0.18, 0.55, 0.2), 0.9)
	_box(b, Vector3(0, 0.52, 0.3), Vector3(0.18, 0.2, 0.42), 1.0)
	_box(b, Vector3(-0.1, 0.66, 0.18), Vector3(0.05, 0.12, 0.04), 0.8)
	_box(b, Vector3(0.1, 0.66, 0.18), Vector3(0.05, 0.12, 0.04), 0.8)
	var mesh := ArrayMesh.new()
	b.commit(mesh, TreeMeshes.material(Color(0.42, 0.28, 0.17), false, 0.0, 0.0, 0.9))
	if antlers:
		var a := TreeMeshes.Builder.new()
		for s in [-1.0, 1.0]:
			_box(a, Vector3(0.12 * s, 0.85, 0.15), Vector3(0.04, 0.4, 0.04), 1.0)
			_box(a, Vector3(0.22 * s, 1.0, 0.12), Vector3(0.22, 0.04, 0.04), 1.0)
			_box(a, Vector3(0.3 * s, 1.12, 0.1), Vector3(0.04, 0.25, 0.04), 1.0)
		a.commit(mesh, TreeMeshes.material(Color(0.75, 0.69, 0.58), false, 0.0, 0.0, 0.7))
	return mesh
