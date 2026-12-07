class_name TerrainBuilder
extends RefCounted
## Turns the WorldMap into meshes: the ground (one mesh, 2 m grid), the sea and a water ribbon
## along each river. Also makes the shared noise textures the shaders use.

static var _noise_a: NoiseTexture2D
static var _noise_b: NoiseTexture2D
static var _ripples: NoiseTexture2D


## Large soft noise (fields, meadows, mist).
static func noise_a() -> NoiseTexture2D:
	if _noise_a == null:
		_noise_a = _make_noise(512, 0.012, 5, 11, false)
	return _noise_a


## Fine noise (grass detail, rock, ice cracks).
static func noise_b() -> NoiseTexture2D:
	if _noise_b == null:
		_noise_b = _make_noise(512, 0.03, 4, 23, false)
	return _noise_b


## Normal map for ripples on water.
static func ripples() -> NoiseTexture2D:
	if _ripples == null:
		_ripples = _make_noise(256, 0.045, 3, 37, true)
	return _ripples


static func _make_noise(size: int, frequency: float, octaves: int, seed_value: int, normal: bool) -> NoiseTexture2D:
	var f := FastNoiseLite.new()
	f.seed = seed_value
	f.frequency = frequency
	f.fractal_octaves = octaves
	var t := NoiseTexture2D.new()
	t.width = size
	t.height = size
	t.seamless = true
	t.noise = f
	t.generate_mipmaps = true
	if normal:
		t.as_normal_map = true
		t.bump_strength = 6.0
	return t


static func ground_mesh(map: WorldMap, nature: Nature) -> ArrayMesh:
	var vn := map.n + 1
	var count := vn * vn
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	verts.resize(count)
	normals.resize(count)
	colors.resize(count)
	var floor_mask := _forest_floor(map, nature)
	var wet := _wet_banks(map)
	var beach := float(map._d["coast"]["beach_m"])
	for j in vn:
		var z := -map.half + j * map.cell_m
		for i in vn:
			var x := -map.half + i * map.cell_m
			var k := j * vn + i
			var h := map.heights[k]
			verts[k] = Vector3(x, h, z)
			var hl := map.heights[j * vn + maxi(i - 1, 0)]
			var hr := map.heights[j * vn + mini(i + 1, vn - 1)]
			var hu := map.heights[maxi(j - 1, 0) * vn + i]
			var hd := map.heights[mini(j + 1, vn - 1) * vn + i]
			normals[k] = Vector3(hl - hr, 2.0 * map.cell_m, hu - hd).normalized()
			var cz := map.coast_line(x)
			var sand := clampf((z - (cz - beach)) / 6.0, 0.0, 1.0) * clampf((5.0 - h) / 2.0, 0.0, 1.0)
			colors[k] = Color(sand, floor_mask[k], wet[k])
	var idx := PackedInt32Array()
	idx.resize(map.n * map.n * 6)
	var p := 0
	for j in map.n:
		for i in map.n:
			var a := j * vn + i
			var b := a + 1
			var c := a + vn
			var d := c + 1
			# Clockwise seen from above = front face in Godot.
			idx[p] = a; idx[p + 1] = b; idx[p + 2] = c
			idx[p + 3] = b; idx[p + 4] = d; idx[p + 5] = c
			p += 6
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://world/terrain.gdshader")
	mat.set_shader_parameter("noise_a", noise_a())
	mat.set_shader_parameter("noise_b", noise_b())
	mat.set_shader_parameter("map_half", map.half)
	mat.set_shader_parameter("cell", map.cell_m)
	mat.set_shader_parameter("build_half", map.build_half)
	mat.set_shader_parameter("sea_level", map.sea_level)
	mesh.surface_set_material(0, mat)
	return mesh


## Darker needle floor where the trees stand: splat each tree on the vertex grid, then blur.
static func _forest_floor(map: WorldMap, nature: Nature) -> PackedFloat32Array:
	var vn := map.n + 1
	var g := PackedFloat32Array()
	g.resize(vn * vn)
	for t in nature.tree_pos.size():
		var p := nature.tree_pos[t]
		var i := clampi(int(round((p.x + map.half) / map.cell_m)), 0, vn - 1)
		var j := clampi(int(round((p.z + map.half) / map.cell_m)), 0, vn - 1)
		var w := 0.9 if nature.tree_kind[t] == Nature.TreeKind.SPRUCE else 0.5
		g[j * vn + i] = minf(1.0, g[j * vn + i] + w)
	return _blur(g, vn, 3)


static func _wet_banks(map: WorldMap) -> PackedFloat32Array:
	var vn := map.n + 1
	var g := PackedFloat32Array()
	g.resize(vn * vn)
	for j in map.n:
		for i in map.n:
			if map.terrain[j * map.n + i] == WorldMap.Terrain.RIVER:
				for v: int in [j * vn + i, j * vn + i + 1, (j + 1) * vn + i, (j + 1) * vn + i + 1]:
					g[v] = 1.0
	return _blur(g, vn, 2)


## Box blur, done as two 1-D passes (fast enough in GDScript for 100k vertices).
static func _blur(g: PackedFloat32Array, vn: int, passes: int) -> PackedFloat32Array:
	var a := g
	var b := PackedFloat32Array()
	b.resize(vn * vn)
	for _p in passes:
		for j in vn:
			var row := j * vn
			b[row] = (a[row] * 2.0 + a[row + 1]) / 3.0
			for i in range(1, vn - 1):
				b[row + i] = (a[row + i - 1] + a[row + i] + a[row + i + 1]) / 3.0
			b[row + vn - 1] = (a[row + vn - 2] + a[row + vn - 1] * 2.0) / 3.0
		for i in vn:
			a[i] = (b[i] * 2.0 + b[vn + i]) / 3.0
			for j in range(1, vn - 1):
				a[j * vn + i] = (b[(j - 1) * vn + i] + b[j * vn + i] + b[(j + 1) * vn + i]) / 3.0
			a[(vn - 1) * vn + i] = (b[(vn - 2) * vn + i] + b[(vn - 1) * vn + i] * 2.0) / 3.0
	return a


static func water_material(river: bool, map: WorldMap) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://world/water.gdshader")
	mat.set_shader_parameter("ripples", ripples())
	mat.set_shader_parameter("noise_b", noise_b())
	mat.set_shader_parameter("is_river", 1.0 if river else 0.0)
	mat.set_shader_parameter("map_half", map.half)
	mat.set_shader_parameter("build_half", map.build_half)
	return mat


static func sea_mesh(map: WorldMap) -> PlaneMesh:
	var plane := PlaneMesh.new()
	plane.size = Vector2(map.size_m * 3.0, map.size_m * 3.0)
	plane.material = water_material(false, map)
	return plane


## A strip of water along the river, a little wider than its bed (the banks hide the sides).
static func river_mesh(map: WorldMap, river: Dictionary, lift: float) -> ArrayMesh:
	var pts: PackedVector2Array = river["pts"]
	var surf: PackedFloat32Array = river["surf"]
	var hw: float = float(river["width"]) * 0.5 + 1.6
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var normals := PackedVector3Array()
	var along := 0.0
	for k in pts.size():
		var a := pts[maxi(k - 1, 0)]
		var b := pts[mini(k + 1, pts.size() - 1)]
		var dir := (b - a).normalized()
		var side := Vector2(-dir.y, dir.x)
		if k > 0:
			along += pts[k].distance_to(pts[k - 1])
		var y := surf[k] + lift
		var l := pts[k] + side * hw
		var r := pts[k] - side * hw
		verts.append(Vector3(l.x, y, l.y))
		verts.append(Vector3(r.x, y, r.y))
		uvs.append(Vector2(0.0, along))
		uvs.append(Vector2(1.0, along))
		normals.append(Vector3.UP)
		normals.append(Vector3.UP)
	var idx := PackedInt32Array()
	for k in pts.size() - 1:
		var a := k * 2
		var b := a + 1
		var c := a + 2
		var d := a + 3
		# Pick the winding that faces up.
		var n := (verts[b] - verts[a]).cross(verts[c] - verts[a])
		if n.y < 0.0:
			idx.append_array([a, b, c, b, d, c])
		else:
			idx.append_array([a, c, b, b, c, d])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, water_material(true, map))
	return mesh
