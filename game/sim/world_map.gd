class_name WorldMap
extends RefCounted
## Kaldstrand, the fixed hand-made map (data/map.json): mountains to the north, the sea to the
## south, the river Kald with the Eastbeck joining it from the east, gentle hills, a flat spot for
## the village at (0, 0). Pure code: heights on a 2 m grid, a terrain type per cell and the
## placement rules (flat ground, no water, rock or trees). The 3D world only draws it.
## North is -z, east is +x.

enum Terrain { SEA, RIVER, SHORE, GRASS, ROCK }

const TERRAIN_NAMES := ["sea", "river", "shore", "grass", "rock"]
## Size of the buckets that index river segments, so a height query only looks at nearby ones.
const BUCKET_M := 32.0

var size_m := 640.0
var cell_m := 2.0
var half := 320.0
## Cells per side; vertices per side = n + 1.
var n := 320
var build_half := 220.0
var max_slope := 0.8
var sea_level := 0.0
var coast_z := 145.0

## Vertex heights, (n + 1)², row by row from the north-west corner.
var heights := PackedFloat32Array()
## One Terrain value per cell.
var terrain := PackedByteArray()
## 1 where something stands on the cell (a tree, a bush; later buildings).
var blocked := PackedByteArray()
## Rivers: {name, width, depth, pts: PackedVector2Array (every ~4 m), surf: PackedFloat32Array}.
var rivers: Array[Dictionary] = []

var _d: Dictionary
var _hills: FastNoiseLite
var _detail: FastNoiseLite
var _ridge: FastNoiseLite
var _coast_noise: FastNoiseLite
## Bucket key -> Array of Vector2i(river index, segment index). Near: banks and beds (short
## reach, used everywhere). Wide: mountain valleys (long reach, only asked in the mountains).
var _near: Dictionary = {}
var _wide: Dictionary = {}
const NEAR_REACH := 28.0


func _init(data: Dictionary = {}) -> void:
	_d = data if not data.is_empty() else GameData.load_file("map")
	size_m = float(_d.get("size_m", 640))
	cell_m = float(_d.get("cell_m", 2))
	half = size_m * 0.5
	n = int(round(size_m / cell_m))
	build_half = float(_d.get("build_half_m", 220))
	max_slope = float(_d.get("max_build_slope_m", 0.8))
	sea_level = float(_d.get("sea_level", 0.0))
	coast_z = float(_d["coast"]["z"])
	var seed_value := int(_d.get("seed", 866))
	_hills = _noise(seed_value, float(_d["hills"]["frequency"]), 4)
	_detail = _noise(seed_value + 1, 0.05, 2)
	_ridge = _noise(seed_value + 2, float(_d["mountains"]["ridge_frequency"]), 4)
	_ridge.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	_coast_noise = _noise(seed_value + 3, 0.012, 2)
	_generate()


static func _noise(seed_value: int, frequency: float, octaves: int) -> FastNoiseLite:
	var f := FastNoiseLite.new()
	f.seed = seed_value
	f.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	f.frequency = frequency
	f.fractal_octaves = octaves
	return f


# ------------------------------------------------------------------ generation

func _generate() -> void:
	_prepare_rivers()
	_river_surfaces()
	var vn := n + 1
	heights.resize(vn * vn)
	for j in vn:
		var z := -half + j * cell_m
		for i in vn:
			var x := -half + i * cell_m
			heights[j * vn + i] = _height(x, z)
	terrain.resize(n * n)
	blocked.resize(n * n)
	blocked.fill(0)
	for j in n:
		for i in n:
			terrain[j * n + i] = _classify(i, j)


## Dense river points and the buckets that find them quickly.
func _prepare_rivers() -> void:
	var valley := float(_d["mountains"]["valley_width_m"])
	var meander := _noise(int(_d.get("seed", 866)) + 7, 0.018, 2)
	for r: Dictionary in _d.get("rivers", []):
		var raw: Array = r["points"]
		var ctrl: Array[Vector2] = []
		for q: Array in raw:
			ctrl.append(Vector2(q[0], q[1]))
		# Catmull-Rom curve through the hand-placed points, sampled every ~5 m.
		var pts := PackedVector2Array()
		for k in ctrl.size() - 1:
			var p0 := ctrl[maxi(k - 1, 0)]
			var p1 := ctrl[k]
			var p2 := ctrl[k + 1]
			var p3 := ctrl[mini(k + 2, ctrl.size() - 1)]
			var steps := maxi(2, int(ceil(p1.distance_to(p2) / 5.0)))
			for st in steps:
				var t := float(st) / steps
				pts.append(_catmull(p0, p1, p2, p3, t))
		pts.append(ctrl[-1])
		# Natural meanders: a gentle sideways wander, none at the two ends.
		var total := 0.0
		var lengths := PackedFloat32Array([0.0])
		for k in range(1, pts.size()):
			total += pts[k].distance_to(pts[k - 1])
			lengths.append(total)
		var amp := float(r.get("meander_m", 6.0))
		var wandered := PackedVector2Array()
		for k in pts.size():
			var a := pts[maxi(k - 1, 0)]
			var b := pts[mini(k + 1, pts.size() - 1)]
			var side := Vector2(-(b - a).y, (b - a).x).normalized()
			var fade := clampf(lengths[k] / 40.0, 0.0, 1.0) * clampf((total - lengths[k]) / 40.0, 0.0, 1.0)
			wandered.append(pts[k] + side * meander.get_noise_1d(lengths[k] + rivers.size() * 500.0) * amp * fade)
		rivers.append({"name": String(r["name"]), "width": float(r["width_m"]), "depth": float(r["depth_m"]), "pts": wandered, "surf": PackedFloat32Array()})
	_fill_buckets(_near, NEAR_REACH)
	_fill_buckets(_wide, valley * 2.0)


func _fill_buckets(buckets: Dictionary, reach: float) -> void:
	for ri in rivers.size():
		var pts: PackedVector2Array = rivers[ri]["pts"]
		for si in pts.size() - 1:
			var a := pts[si]
			var b := pts[si + 1]
			var lo := Vector2(minf(a.x, b.x), minf(a.y, b.y)) - Vector2.ONE * reach
			var hi := Vector2(maxf(a.x, b.x), maxf(a.y, b.y)) + Vector2.ONE * reach
			for bz in range(int(floor(lo.y / BUCKET_M)), int(floor(hi.y / BUCKET_M)) + 1):
				for bx in range(int(floor(lo.x / BUCKET_M)), int(floor(hi.x / BUCKET_M)) + 1):
					var key := Vector2i(bx, bz)
					if not buckets.has(key):
						buckets[key] = []
					buckets[key].append(Vector2i(ri, si))


static func _catmull(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, t: float) -> Vector2:
	var t2 := t * t
	var t3 := t2 * t
	return 0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3)


## Water surface along each river: follows the valley floor, never runs uphill, reaches the sea;
## a tributary ends at the level of the river it joins.
func _river_surfaces() -> void:
	for ri in rivers.size():
		var r := rivers[ri]
		var pts: PackedVector2Array = r["pts"]
		var surf := PackedFloat32Array()
		surf.resize(pts.size())
		var lowest := 1e9
		for k in pts.size():
			lowest = minf(lowest, _base_height(pts[k].x, pts[k].y) - 0.9)
			surf[k] = lowest
		var end_level := sea_level + 0.1
		if ri > 0:
			var info := _nearest_river(pts[-1].x, pts[-1].y, ri, true)
			if not info.is_empty():
				end_level = float(info["surf"])
		for k in pts.size():
			surf[k] = maxf(surf[k], end_level)
		# Smooth the steps so the water does not look terraced (still never runs uphill).
		for _pass in 4:
			var prev := surf.duplicate()
			for k in range(1, pts.size() - 1):
				surf[k] = (prev[k - 1] + prev[k] + prev[k + 1]) / 3.0
		surf[-1] = end_level
		r["surf"] = surf


## Nearest point on any river (only rivers before `limit` if limit >= 0): distance, water level,
## width, depth. Empty if nothing within the bucket reach.
func _nearest_river(x: float, z: float, limit: int = -1, wide: bool = false) -> Dictionary:
	var buckets := _wide if wide else _near
	var key := Vector2i(int(floor(x / BUCKET_M)), int(floor(z / BUCKET_M)))
	if not buckets.has(key):
		return {}
	var p := Vector2(x, z)
	var best := {}
	var best_d := 1e9
	for rs: Vector2i in buckets[key]:
		if limit >= 0 and rs.x >= limit:
			continue
		var r := rivers[rs.x]
		var pts: PackedVector2Array = r["pts"]
		var a := pts[rs.y]
		var b := pts[rs.y + 1]
		var ab := b - a
		var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
		var d := p.distance_to(a + ab * t)
		if d < best_d:
			best_d = d
			var surf: PackedFloat32Array = r["surf"]
			var s := 0.0
			if surf.size() == pts.size():
				s = lerpf(surf[rs.y], surf[rs.y + 1], t)
			best = {"d": d, "surf": s, "width": r["width"], "depth": r["depth"], "river": rs.x}
	return best


func coast_line(x: float) -> float:
	var c: Dictionary = _d["coast"]
	return coast_z + _coast_noise.get_noise_1d(x) * float(c["wobble_m"]) + sin(x * 0.011) * float(c["wobble_m"]) * 0.4


## 0..1: how far into the mountains a point is (by its z).
func mountain_share(z: float) -> float:
	var m: Dictionary = _d["mountains"]
	var t := clampf((float(m["start_z"]) - z) / (float(m["start_z"]) - float(m["full_z"])), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


## Land shape before the river beds are cut: hills, mountains (lower along river valleys), coast.
func _base_height(x: float, z: float) -> float:
	var h_d: Dictionary = _d["hills"]
	var r := Vector2(x, z).length()
	var flat := float(_d.get("village_flat_radius_m", 70))
	var calm := clampf((r - flat * 0.5) / flat, 0.0, 1.0)
	calm = 0.25 + 0.75 * calm * calm
	var h := float(_d.get("land_height_m", 2.5))
	h += _hills.get_noise_2d(x, z) * float(h_d["amplitude_m"]) * calm
	h += _detail.get_noise_2d(x, z) * float(h_d["detail_m"])
	for b: Array in h_d.get("blobs", []):
		var dx := x - float(b[0])
		var dz := z - float(b[1])
		var rr := float(b[2])
		h += float(b[3]) * exp(-(dx * dx + dz * dz) / (rr * rr))
	# Mountains, cut down along the river valleys.
	var m: Dictionary = _d["mountains"]
	var ms := mountain_share(z)
	if ms > 0.0:
		var ridge := _ridge.get_noise_2d(x, z) * 0.5 + 0.5
		var mh := float(m["height_m"]) * pow(ms, 1.4) * (0.45 + 0.55 * ridge)
		var info := _nearest_river(x, z, -1, true)
		if not info.is_empty():
			var vw := float(m["valley_width_m"])
			var dd: float = info["d"]
			mh *= 1.0 - 0.88 * exp(-(dd * dd) / (vw * vw))
		h += mh
	# Coast: land eases down to a low beach, then the sea floor.
	var c: Dictionary = _d["coast"]
	var cz := coast_line(x)
	var beach := float(c["beach_m"])
	h = lerpf(h, 0.9, _smooth01((z - (cz - beach * 3.0)) / (beach * 3.0)))
	h = lerpf(h, float(c["sea_depth_m"]), _smooth01((z - cz) / 30.0))
	return h


static func _smooth01(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


func _height(x: float, z: float) -> float:
	var h := _base_height(x, z)
	var info := _nearest_river(x, z)
	if info.is_empty():
		return h
	var d: float = info["d"]
	var hw: float = float(info["width"]) * 0.5
	var surf: float = info["surf"]
	var bank := surf + 0.45
	if d < hw:
		var bed := surf - float(info["depth"]) * (1.0 - (d / hw) * (d / hw))
		return minf(h, bed)
	# Banks: the land comes down to the water over a few metres.
	var reach := minf(hw + 7.0 + maxf(0.0, h - bank) * 1.5, NEAR_REACH)
	if d < reach:
		var t := _smooth01((d - hw) / (reach - hw))
		return minf(h, lerpf(bank - 0.25, h, t))
	return h


func _classify(i: int, j: int) -> int:
	var x := -half + (i + 0.5) * cell_m
	var z := -half + (j + 0.5) * cell_m
	var hs := _corners(i, j)
	var lo := minf(minf(hs[0], hs[1]), minf(hs[2], hs[3]))
	var hi := maxf(maxf(hs[0], hs[1]), maxf(hs[2], hs[3]))
	var mid := (hs[0] + hs[1] + hs[2] + hs[3]) * 0.25
	var info := _nearest_river(x, z)
	if not info.is_empty() and float(info["d"]) < float(info["width"]) * 0.5 + 0.5:
		return Terrain.RIVER
	if mid < sea_level + 0.15:
		return Terrain.SEA
	if hi - lo > 1.6 or mid > float(_d["mountains"]["rock_from_m"]) + float(_d.get("land_height_m", 2.5)):
		return Terrain.ROCK
	if z > coast_line(x) - float(_d["coast"]["beach_m"]):
		return Terrain.SHORE
	return Terrain.GRASS


func _corners(i: int, j: int) -> Array[float]:
	var vn := n + 1
	return [heights[j * vn + i], heights[j * vn + i + 1], heights[(j + 1) * vn + i], heights[(j + 1) * vn + i + 1]]


# ------------------------------------------------------------------ queries

func in_map(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < n and c.y < n


func world_to_cell(x: float, z: float) -> Vector2i:
	return Vector2i(int(floor((x + half) / cell_m)), int(floor((z + half) / cell_m)))


func cell_center(c: Vector2i) -> Vector3:
	var x := -half + (c.x + 0.5) * cell_m
	var z := -half + (c.y + 0.5) * cell_m
	return Vector3(x, height_at(x, z), z)


func terrain_at(c: Vector2i) -> int:
	if not in_map(c):
		return Terrain.SEA
	return terrain[c.y * n + c.x]


## Ground height anywhere (bilinear between the grid vertices).
func height_at(x: float, z: float) -> float:
	var fx := clampf((x + half) / cell_m, 0.0, n - 0.0001)
	var fz := clampf((z + half) / cell_m, 0.0, n - 0.0001)
	var i := int(fx)
	var j := int(fz)
	var tx := fx - i
	var tz := fz - j
	var vn := n + 1
	var h00 := heights[j * vn + i]
	var h10 := heights[j * vn + i + 1]
	var h01 := heights[(j + 1) * vn + i]
	var h11 := heights[(j + 1) * vn + i + 1]
	return lerpf(lerpf(h00, h10, tx), lerpf(h01, h11, tx), tz)


## Water level of the river at a point, or NAN if there is no river there.
func river_level_at(x: float, z: float) -> float:
	var info := _nearest_river(x, z)
	if info.is_empty() or float(info["d"]) > float(info["width"]) * 0.5 + 1.0:
		return NAN
	return info["surf"]


func is_buildable_area(c: Vector2i) -> bool:
	var p := cell_center(c)
	return absf(p.x) <= build_half and absf(p.z) <= build_half


## The cells a footprint of w × d cells covers when its anchor cell is `anchor`, turned by
## `rotation` quarter turns (1 and 3 swap width and depth). The anchor is the middle cell
## (rounded towards the north-west for even sizes).
func footprint(anchor: Vector2i, size: Vector2i, rotation: int) -> Array[Vector2i]:
	var s := size if rotation % 2 == 0 else Vector2i(size.y, size.x)
	@warning_ignore("integer_division")
	var origin := anchor - Vector2i((s.x - 1) / 2, (s.y - 1) / 2)
	var cells: Array[Vector2i] = []
	for dz in s.y:
		for dx in s.x:
			cells.append(origin + Vector2i(dx, dz))
	return cells


## Can a building of size (cells) stand here? Returns {ok, reason, cells, level, rise}.
## reason is shown to the player: "", "Outside the land", "Water", "Rock", "Too steep",
## "Trees in the way", "Occupied".
func can_place(anchor: Vector2i, size: Vector2i, rotation: int) -> Dictionary:
	var cells := footprint(anchor, size, rotation)
	var lo := 1e9
	var hi := -1e9
	var reason := ""
	for c in cells:
		if not in_map(c) or not is_buildable_area(c):
			reason = "Outside the land"
			break
		var t := terrain_at(c)
		if t == Terrain.SEA or t == Terrain.RIVER:
			reason = "Water"
			break
		if t == Terrain.ROCK:
			reason = "Rock"
			break
		if blocked[c.y * n + c.x] == 1:
			reason = "Trees in the way"
		elif blocked[c.y * n + c.x] == 2 and reason == "":
			reason = "Occupied"
		for h in _corners(c.x, c.y):
			lo = minf(lo, h)
			hi = maxf(hi, h)
	var rise := hi - lo if reason != "Outside the land" else 0.0
	if reason == "" and rise > max_slope:
		reason = "Too steep"
	return {"ok": reason == "", "reason": reason, "cells": cells, "level": (lo + hi) * 0.5 if lo < 1e8 else 0.0, "rise": rise}


func block(c: Vector2i, value: int) -> void:
	if in_map(c):
		blocked[c.y * n + c.x] = value


func is_blocked(c: Vector2i) -> bool:
	return in_map(c) and blocked[c.y * n + c.x] != 0
