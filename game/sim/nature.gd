class_name Nature
extends RefCounted
## What grows and lives on the map (data/nature.json): spruce and birch forest, berry bushes in
## clumps at the forest edges, herds of deer that roam. Generated from a seed, so the same map
## always gets the same forest. Trees and bushes block their cells on the WorldMap.
## M1 only places them; gathering, regrowth and hunting come with the GH 1 simulation (M2).

enum TreeKind { SPRUCE, BIRCH }

## Trees: position (x, ground y, z), kind, size (1 = 9 m spruce), wood left.
var tree_pos := PackedVector3Array()
var tree_kind := PackedByteArray()
var tree_size := PackedFloat32Array()
var tree_wood := PackedInt32Array()
## Berry bushes: position, berries left.
var bush_pos := PackedVector3Array()
var bush_berries := PackedInt32Array()
## Herds: {home: Vector2, pos: Vector2, target: Vector2, size: int}
var herds: Array[Dictionary] = []

var _d: Dictionary
var _map: WorldMap
var _density_noise: FastNoiseLite
var _rng := RandomNumberGenerator.new()


func _init(map: WorldMap, data: Dictionary = {}) -> void:
	_map = map
	_d = data if not data.is_empty() else GameData.load_file("nature")
	_rng.seed = int(_d.get("seed", 1066))
	_density_noise = FastNoiseLite.new()
	_density_noise.seed = int(_d.get("seed", 1066))
	_density_noise.frequency = float(_d["forest"]["noise_frequency"])
	_density_noise.fractal_octaves = 3
	_place_trees()
	_place_bushes()
	_place_herds()


## 0..1 chance of a tree at a point.
func forest_density(x: float, z: float) -> float:
	var f: Dictionary = _d["forest"]
	var dens := 0.0
	for b: Array in f["blobs"]:
		var dx := x - float(b[0])
		var dz := z - float(b[1])
		var r := float(b[2])
		dens = maxf(dens, float(b[3]) * exp(-(dx * dx + dz * dz) / (r * r)))
	# Foothills and lower mountain slopes are wooded up to the tree line.
	var ms := _map.mountain_share(z)
	var h := _map.height_at(x, z)
	if ms > 0.05:
		var line := float(f["tree_line_m"])
		dens = maxf(dens, float(f["foothill_density"]) * clampf(ms * 3.0, 0.0, 1.0) * clampf((line - h) / 12.0, 0.0, 1.0))
	dens *= clampf(0.8 + _density_noise.get_noise_2d(x, z) * 1.2, 0.0, 1.0)
	# The village clearing.
	var clear := float(f["clearing_radius_m"])
	var r0 := Vector2(x, z).length()
	dens *= clampf((r0 - clear) / 25.0, 0.0, 1.0)
	return dens


func _tree_ground_ok(x: float, z: float, keep_from_water: float) -> bool:
	var c := _map.world_to_cell(x, z)
	if not _map.in_map(c):
		return false
	var t := _map.terrain_at(c)
	if t == WorldMap.Terrain.SEA or t == WorldMap.Terrain.RIVER or t == WorldMap.Terrain.SHORE:
		return false
	if not is_nan(_map.river_level_at(x, z)):
		return false
	# Keep a strip along the rivers free.
	for d: Vector2 in [Vector2(keep_from_water, 0), Vector2(-keep_from_water, 0), Vector2(0, keep_from_water), Vector2(0, -keep_from_water)]:
		var t2 := _map.terrain_at(_map.world_to_cell(x + d.x, z + d.y))
		if t2 == WorldMap.Terrain.RIVER or t2 == WorldMap.Terrain.SEA:
			return false
	return true


func _place_trees() -> void:
	var f: Dictionary = _d["forest"]
	var step := float(f["spacing_m"])
	var keep := float(f["river_clear_m"])
	var birch := float(f["birch_share"])
	var wood := int(f["wood_per_tree"])
	var count := int(_map.size_m / step)
	for j in count:
		for i in count:
			var x := -_map.half + (i + _rng.randf_range(0.15, 0.85)) * step
			var z := -_map.half + (j + _rng.randf_range(0.15, 0.85)) * step
			var roll := _rng.randf()
			if roll >= forest_density(x, z):
				continue
			if not _tree_ground_ok(x, z, keep):
				continue
			var c := _map.world_to_cell(x, z)
			if _map.terrain_at(c) == WorldMap.Terrain.ROCK and _rng.randf() < 0.7:
				continue
			# Birches like the lower, sunnier ground; spruce the hills.
			var kind := TreeKind.SPRUCE
			if _map.mountain_share(z) < 0.3 and _rng.randf() < birch:
				kind = TreeKind.BIRCH
			tree_pos.append(Vector3(x, _map.height_at(x, z), z))
			tree_kind.append(kind)
			tree_size.append(_rng.randf_range(0.7, 1.3))
			tree_wood.append(wood)
			_map.block(c, 1)


func _place_bushes() -> void:
	var b: Dictionary = _d["berries"]
	var want := int(b["clumps"])
	var lo := int(b["bushes_per_clump"][0])
	var hi := int(b["bushes_per_clump"][1])
	var radius := float(b["clump_radius_m"])
	var berries := int(b["berries_per_bush"])
	var tries := 0
	var placed := 0
	while placed < want and tries < want * 400:
		tries += 1
		var x := _rng.randf_range(-_map.build_half, _map.build_half)
		var z := _rng.randf_range(-_map.build_half, _map.build_half)
		var dens := forest_density(x, z)
		if dens < 0.12 or dens > 0.5 or not _tree_ground_ok(x, z, 3.0):
			continue
		if Vector2(x, z).length() < 50.0:
			continue
		var n := _rng.randi_range(lo, hi)
		var got := 0
		for k in n * 3:
			if got >= n:
				break
			var a := _rng.randf() * TAU
			var r := sqrt(_rng.randf()) * radius
			var px := x + cos(a) * r
			var pz := z + sin(a) * r
			var c := _map.world_to_cell(px, pz)
			if _map.is_blocked(c) or not _tree_ground_ok(px, pz, 2.0) or _map.terrain_at(c) == WorldMap.Terrain.ROCK:
				continue
			bush_pos.append(Vector3(px, _map.height_at(px, pz), pz))
			bush_berries.append(berries)
			_map.block(c, 1)
			got += 1
		if got > 0:
			placed += 1


func _place_herds() -> void:
	var g: Dictionary = _d["game"]
	var want := int(g["herds"])
	var tries := 0
	while herds.size() < want and tries < 4000:
		tries += 1
		var x := _rng.randf_range(-_map.build_half + 20.0, _map.build_half - 20.0)
		var z := _rng.randf_range(-_map.build_half + 20.0, _map.build_half - 40.0)
		if Vector2(x, z).length() < 90.0:
			continue
		var dens := forest_density(x, z)
		if dens < 0.05 or dens > 0.45 or not walkable(Vector2(x, z)):
			continue
		var far_enough := true
		for h in herds:
			if (h["home"] as Vector2).distance_to(Vector2(x, z)) < 70.0:
				far_enough = false
		if not far_enough:
			continue
		var home := Vector2(x, z)
		herds.append({"home": home, "pos": home, "target": home, "size": _rng.randi_range(int(g["herd_size"][0]), int(g["herd_size"][1]))})


## Can an animal stand here? (land, not water, not bare rock)
func walkable(p: Vector2) -> bool:
	var t := _map.terrain_at(_map.world_to_cell(p.x, p.y))
	return t == WorldMap.Terrain.GRASS or t == WorldMap.Terrain.SHORE


## One game hour: herds drift towards a target near their home, then pick a new one.
func step_hour() -> void:
	var g: Dictionary = _d["game"]
	var speed := float(g["speed_m_per_hour"])
	var roam := float(g["roam_radius_m"])
	for h in herds:
		var pos: Vector2 = h["pos"]
		var target: Vector2 = h["target"]
		if pos.distance_to(target) < speed:
			h["pos"] = target
			for _try in 8:
				var a := _rng.randf() * TAU
				var t := (h["home"] as Vector2) + Vector2(cos(a), sin(a)) * sqrt(_rng.randf()) * roam
				if walkable(t):
					h["target"] = t
					break
		else:
			var next := pos + (target - pos).normalized() * speed
			if walkable(next):
				h["pos"] = next
			else:
				h["target"] = h["home"]


func herds_to_array() -> Array:
	var out := []
	for h in herds:
		out.append({"pos": [h["pos"].x, h["pos"].y], "target": [h["target"].x, h["target"].y]})
	return out


func herds_from_array(a: Array) -> void:
	for k in mini(a.size(), herds.size()):
		herds[k]["pos"] = Vector2(a[k]["pos"][0], a[k]["pos"][1])
		herds[k]["target"] = Vector2(a[k]["target"][0], a[k]["target"][1])


## Are the bushes in fruit on this day? (data: ripe from mid-summer to the end of autumn)
func berries_ripe(clock: GameClock) -> bool:
	var b: Dictionary = _d["berries"]
	var s := clock.season_name()
	if s == String(b["ripe_from_season"]):
		return clock.day_of_season() >= int(b["ripe_from_day"])
	return s == String(b["ripe_until_season"])
