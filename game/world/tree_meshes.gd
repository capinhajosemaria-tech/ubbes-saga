class_name TreeMeshes
extends RefCounted
## Low-poly meshes made in code for the forest: spruce and birch (a detailed one for close up,
## a cheap one far away), berry bush and its berries, and the materials (foliage.gdshader).
## Vertex COLOR.r = height share (wind and shading), COLOR.g = random (snow edge, leaf fall).
## A spruce is about 9 m tall at size 1; front faces are clockwise.

static var _rng := RandomNumberGenerator.new()
static var _cache: Dictionary = {}


static func material(base: Color, leaf: bool, sway: float, snow_hold: float, rough := 0.9) -> ShaderMaterial:
	var key := "%s|%s|%s|%s" % [base, leaf, sway, snow_hold]
	if _cache.has(key):
		return _cache[key]
	var m := ShaderMaterial.new()
	m.shader = load("res://world/foliage.gdshader")
	m.set_shader_parameter("base_color", base)
	m.set_shader_parameter("is_leaf", 1.0 if leaf else 0.0)
	m.set_shader_parameter("sway", sway)
	m.set_shader_parameter("snow_hold", snow_hold)
	m.set_shader_parameter("roughness", rough)
	_cache[key] = m
	return m


static func needles() -> ShaderMaterial:
	return material(Color(0.11, 0.20, 0.12), false, 1.0, 1.0)


static func bark() -> ShaderMaterial:
	return material(Color(0.24, 0.18, 0.13), false, 0.15, 0.2)


static func birch_bark() -> ShaderMaterial:
	return material(Color(0.78, 0.76, 0.70), false, 0.3, 0.3, 0.8)


static func leaves() -> ShaderMaterial:
	return material(Color(0.4, 0.6, 0.2), true, 1.4, 0.6)


static func bush_leaves() -> ShaderMaterial:
	return material(Color(0.16, 0.26, 0.12), false, 0.5, 1.0)


static func berry_mat() -> ShaderMaterial:
	return material(Color(0.62, 0.06, 0.10), false, 0.4, 0.0, 0.4)


# ------------------------------------------------------------------ building blocks

class Builder:
	var v := PackedVector3Array()
	var nrm := PackedVector3Array()
	var col := PackedColorArray()

	## Triangle whose front faces `out` (flips the winding if needed).
	func tri(a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3, ca: Color, cb: Color, cc: Color, out: Vector3) -> void:
		if (b - a).cross(c - a).dot(out) > 0.0:
			var t := b; b = c; c = t
			var tn := nb; nb = nc; nc = tn
			var tc := cb; cb = cc; cc = tc
		v.append_array([a, b, c])
		nrm.append_array([na, nb, nc])
		col.append_array([ca, cb, cc])

	func commit(mesh: ArrayMesh, mat: Material) -> void:
		if v.is_empty():
			return
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = v
		arrays[Mesh.ARRAY_NORMAL] = nrm
		arrays[Mesh.ARRAY_COLOR] = col
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(mesh.get_surface_count() - 1, mat)


## A cone skirt (one spruce tier): apex at `top`, a jagged drooping ring at `y_bot`.
static func _skirt(b: Builder, top: Vector3, y_bot: float, r: float, segs: int, h_top: float, h_bot: float) -> void:
	var a0 := _rng.randf() * TAU
	var ring: Array[Vector3] = []
	for s in segs:
		var a := a0 + TAU * s / segs
		var rr := r * (1.0 if s % 2 == 0 else 0.72) * _rng.randf_range(0.9, 1.1)
		var droop := -0.28 * r * (1.0 if s % 2 == 0 else 0.4)
		ring.append(Vector3(cos(a) * rr, y_bot + droop, sin(a) * rr))
	var ctop := Color(h_top, _rng.randf(), 0.0)
	for s in segs:
		var p := ring[s]
		var q := ring[(s + 1) % segs]
		var mid := (p + q) * 0.5
		var radial := Vector3(mid.x, 0.0, mid.z).normalized()
		var np := (Vector3(p.x, 0.0, p.z).normalized() * 0.75 + Vector3.UP * 0.65).normalized()
		var nq := (Vector3(q.x, 0.0, q.z).normalized() * 0.75 + Vector3.UP * 0.65).normalized()
		var cp := Color(h_bot, _rng.randf(), 0.0)
		var cq := Color(h_bot, _rng.randf(), 0.0)
		b.tri(top, p, q, Vector3.UP, np, nq, ctop, cp, cq, (radial + Vector3.UP * 0.4).normalized())


static func _trunk(b: Builder, r0: float, r1: float, h: float, segs: int) -> void:
	for s in segs:
		var a := TAU * s / segs
		var a2 := TAU * (s + 1) / segs
		var d1 := Vector3(cos(a), 0.0, sin(a))
		var d2 := Vector3(cos(a2), 0.0, sin(a2))
		var p0 := d1 * r0
		var p1 := d2 * r0
		var p2 := d2 * r1 + Vector3.UP * h
		var p3 := d1 * r1 + Vector3.UP * h
		var c0 := Color(0.0, _rng.randf(), 0.0)
		var c1 := Color(h / 9.0, _rng.randf(), 0.0)
		var out := (d1 + d2).normalized()
		b.tri(p0, p1, p2, d1, d2, d2, c0, c0, c1, out)
		b.tri(p0, p2, p3, d1, d2, d1, c0, c1, c1, out)


## Lumpy ball of leaves (icosphere-like) for birch crowns and bushes.
static func _blob(b: Builder, c: Vector3, r: Vector3, h_share: float, detail: int) -> void:
	var rings := 3 + detail
	var segs := 6 + detail * 2
	var pts: Array = []
	for i in rings + 1:
		var lat := PI * i / rings - PI / 2.0
		var row: Array[Vector3] = []
		for s in segs:
			var lon := TAU * s / segs + (0.3 if i % 2 == 0 else 0.0)
			var d := Vector3(cos(lat) * cos(lon), sin(lat), cos(lat) * sin(lon))
			var bump := _rng.randf_range(0.85, 1.15) if i > 0 and i < rings else 1.0
			row.append(d * bump)
		pts.append(row)
	for i in rings:
		for s in segs:
			var dirs: Array[Vector3] = [pts[i][s], pts[i][(s + 1) % segs], pts[i + 1][(s + 1) % segs], pts[i + 1][s]]
			var p: Array[Vector3] = []
			var cs: Array[Color] = []
			for d in dirs:
				p.append(c + Vector3(d.x * r.x, d.y * r.y, d.z * r.z))
				cs.append(Color(clampf(h_share + d.y * 0.15, 0.0, 1.0), _rng.randf(), 0.0))
			var out := (dirs[0] + dirs[2]).normalized()
			b.tri(p[0], p[1], p[2], dirs[0], dirs[1], dirs[2], cs[0], cs[1], cs[2], out)
			b.tri(p[0], p[2], p[3], dirs[0], dirs[2], dirs[3], cs[0], cs[2], cs[3], out)


# ------------------------------------------------------------------ meshes

static func spruce(detailed: bool) -> ArrayMesh:
	var key := "spruce_%s" % detailed
	if _cache.has(key):
		return _cache[key]
	_rng.seed = 17 if detailed else 18
	var mesh := ArrayMesh.new()
	var foliage := Builder.new()
	var trunk := Builder.new()
	var h := 9.0
	if detailed:
		var tiers := 7
		for k in tiers:
			var t := float(k) / (tiers - 1)
			var y_bot := 1.4 + t * 5.9
			var y_top := y_bot + lerpf(2.4, 1.6, t)
			var r := 2.5 * pow(1.0 - t, 0.85) + 0.45
			_skirt(foliage, Vector3(0, y_top, 0), y_bot, r, 10, y_top / h, y_bot / h)
		_skirt(foliage, Vector3(0, h, 0), h - 1.4, 0.4, 6, 1.0, (h - 1.4) / h)
		_trunk(trunk, 0.22, 0.08, 4.5, 6)
	else:
		_skirt(foliage, Vector3(0, h, 0), 4.2, 1.5, 6, 1.0, 0.45)
		_skirt(foliage, Vector3(0, 5.6, 0), 1.2, 2.8, 6, 0.6, 0.12)
		_trunk(trunk, 0.22, 0.15, 1.6, 3)
	foliage.commit(mesh, needles())
	trunk.commit(mesh, bark())
	_cache[key] = mesh
	return mesh


static func birch(detailed: bool) -> ArrayMesh:
	var key := "birch_%s" % detailed
	if _cache.has(key):
		return _cache[key]
	_rng.seed = 27 if detailed else 28
	var mesh := ArrayMesh.new()
	var crown := Builder.new()
	var trunk := Builder.new()
	if detailed:
		_trunk(trunk, 0.17, 0.06, 7.5, 6)
		_blob(crown, Vector3(0.0, 6.2, 0.0), Vector3(1.9, 2.0, 1.9), 0.75, 1)
		_blob(crown, Vector3(0.8, 4.9, 0.4), Vector3(1.3, 1.2, 1.3), 0.6, 0)
		_blob(crown, Vector3(-0.7, 5.1, -0.5), Vector3(1.4, 1.3, 1.3), 0.6, 0)
		_blob(crown, Vector3(0.1, 7.6, -0.2), Vector3(1.0, 1.0, 1.0), 0.95, 0)
	else:
		_trunk(trunk, 0.17, 0.08, 6.5, 3)
		_blob(crown, Vector3(0.0, 5.9, 0.0), Vector3(2.0, 2.3, 2.0), 0.75, 0)
	trunk.commit(mesh, birch_bark())
	crown.commit(mesh, leaves())
	_cache[key] = mesh
	return mesh


static func bush() -> ArrayMesh:
	if _cache.has("bush"):
		return _cache["bush"]
	_rng.seed = 37
	var mesh := ArrayMesh.new()
	var b := Builder.new()
	_blob(b, Vector3(0.0, 0.45, 0.0), Vector3(0.75, 0.55, 0.7), 0.6, 0)
	_blob(b, Vector3(0.45, 0.35, 0.3), Vector3(0.5, 0.4, 0.5), 0.5, 0)
	b.commit(mesh, bush_leaves())
	_cache["bush"] = mesh
	return mesh


## A sprinkle of small red berries over a bush (shown only when they are ripe).
static func berries() -> ArrayMesh:
	if _cache.has("berries"):
		return _cache["berries"]
	_rng.seed = 47
	var mesh := ArrayMesh.new()
	var b := Builder.new()
	for k in 22:
		var a := _rng.randf() * TAU
		var up := _rng.randf_range(0.1, 0.9)
		var d := Vector3(cos(a) * sqrt(1.0 - up * up), up, sin(a) * sqrt(1.0 - up * up))
		var c := Vector3(0.0, 0.45, 0.0) + Vector3(d.x * 0.78, d.y * 0.58, d.z * 0.74)
		_blob(b, c, Vector3(0.07, 0.07, 0.07), 0.8, -1)
	b.commit(mesh, berry_mat())
	_cache["berries"] = mesh
	return mesh
