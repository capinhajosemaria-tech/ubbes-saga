extends TestCase
## Kaldstrand: shape of the map and the build-grid rules.


func test_map_size_and_grid() -> void:
	var m := Fixtures.map()
	check_eq(m.n, 320, "320 cells of 2 m per side")
	check_eq(m.heights.size(), 321 * 321, "vertex heights")
	check_eq(m.terrain.size(), 320 * 320, "a terrain type per cell")


func test_same_map_every_time() -> void:
	var a := Fixtures.map()
	var b := WorldMap.new()
	check(is_equal_approx(a.height_at(37.0, -81.0), b.height_at(37.0, -81.0)), "deterministic heights")


func test_geography() -> void:
	var m := Fixtures.map()
	check(m.height_at(0, 0) > m.sea_level + 1.0, "village centre is dry land")
	check(m.height_at(0, -280) > 40.0, "mountains in the north")
	check(m.height_at(60, 260) < m.sea_level, "sea in the south")
	check_eq(m.terrain_at(m.world_to_cell(60, 260)), WorldMap.Terrain.SEA, "south is sea")
	check(m.height_at(-150, -280) > m.height_at(-150, 0) + 20.0, "land rises to the north")


func test_rivers_flow_to_the_sea() -> void:
	var m := Fixtures.map()
	check_eq(m.rivers.size(), 2, "the Kald and the Eastbeck")
	for r: Dictionary in m.rivers:
		var surf: PackedFloat32Array = r["surf"]
		var uphill := false
		for k in surf.size() - 1:
			if surf[k + 1] > surf[k] + 0.001:
				uphill = true
		check(not uphill, "%s never runs uphill" % r["name"])
	var kald: PackedFloat32Array = m.rivers[0]["surf"]
	check(absf(kald[-1] - (m.sea_level + 0.1)) < 0.01, "the Kald reaches the sea")
	var pts: PackedVector2Array = m.rivers[0]["pts"]
	var mid := pts[pts.size() / 2]
	check_eq(m.terrain_at(m.world_to_cell(mid.x, mid.y)), WorldMap.Terrain.RIVER, "river cells along the Kald")
	check(m.height_at(mid.x, mid.y) < float(kald[kald.size() / 2]), "river bed below the water")


func test_place_on_flat_ground() -> void:
	var m := Fixtures.map()
	var r := m.can_place(m.world_to_cell(0, 14), Vector2i(3, 2), 0)
	check(r["ok"], "3 × 2 near the centre fits (%s)" % r["reason"])
	check_eq((r["cells"] as Array).size(), 6, "six cells")


func test_rotation_swaps_footprint() -> void:
	var m := Fixtures.map()
	var a := m.footprint(Vector2i(100, 100), Vector2i(4, 2), 0)
	var b := m.footprint(Vector2i(100, 100), Vector2i(4, 2), 1)
	var span := func(cells: Array[Vector2i]) -> Vector2i:
		var lo := Vector2i(9999, 9999)
		var hi := Vector2i(-1, -1)
		for c in cells:
			lo = Vector2i(mini(lo.x, c.x), mini(lo.y, c.y))
			hi = Vector2i(maxi(hi.x, c.x), maxi(hi.y, c.y))
		return hi - lo + Vector2i.ONE
	check_eq(span.call(a), Vector2i(4, 2), "rotation 0: 4 wide")
	check_eq(span.call(b), Vector2i(2, 4), "rotation 1: 4 deep")
	check(a.has(Vector2i(100, 100)) and b.has(Vector2i(100, 100)), "anchor is inside the footprint")


func test_place_refusals() -> void:
	var m := Fixtures.map()
	var pts: PackedVector2Array = m.rivers[0]["pts"]
	var on_river := pts[pts.size() / 2]
	check_eq(m.can_place(m.world_to_cell(on_river.x, on_river.y), Vector2i(2, 2), 0)["reason"], "Water", "not on the river")
	check_eq(m.can_place(m.world_to_cell(60, 260), Vector2i(2, 2), 0)["reason"], "Outside the land", "not past the edge")
	check_eq(m.can_place(m.world_to_cell(60, 200), Vector2i(2, 2), 0)["reason"], "Water", "not in the sea")
	# Somewhere steep in the mountains.
	var steep := ""
	for x in range(-200, 200, 10):
		var r := m.can_place(m.world_to_cell(x, -200), Vector2i(3, 3), 0)
		if r["reason"] == "Too steep" or r["reason"] == "Rock":
			steep = r["reason"]
			break
	check(steep != "", "mountain slopes refuse buildings")
	# A cell with a tree on it.
	var nat := Fixtures.nature()
	var t := nat.tree_pos[0]
	var tr := m.can_place(m.world_to_cell(t.x, t.z), Vector2i(1, 1), 0)
	check(not tr["ok"], "not on a tree")


func test_ground_height_is_smooth() -> void:
	var m := Fixtures.map()
	var a := m.height_at(10.0, 10.0)
	var b := m.height_at(10.5, 10.0)
	check(absf(a - b) < 0.5, "no cliffs in the village area")
