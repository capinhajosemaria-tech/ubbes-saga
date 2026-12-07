extends TestCase
## Forest, berry bushes and herds.


func test_forest_size() -> void:
	var nat := Fixtures.nature()
	var n := nat.tree_pos.size()
	check(n > 3000 and n < 14000, "a real forest, but not too heavy (%d trees)" % n)
	var birch := 0
	for k in nat.tree_kind:
		if k == Nature.TreeKind.BIRCH:
			birch += 1
	check(birch > n * 0.05 and birch < n * 0.4, "some birches among the spruce (%d)" % birch)


func test_trees_on_dry_land_outside_the_clearing() -> void:
	var nat := Fixtures.nature()
	var m := Fixtures.map()
	var bad := 0
	for p in nat.tree_pos:
		var t := m.terrain_at(m.world_to_cell(p.x, p.z))
		if t == WorldMap.Terrain.SEA or t == WorldMap.Terrain.RIVER or Vector2(p.x, p.z).length() < 50.0:
			bad += 1
	check_eq(bad, 0, "no trees in water or in the village clearing")


func test_berries_and_game() -> void:
	var nat := Fixtures.nature()
	check(nat.bush_pos.size() >= 60, "berry bushes (%d)" % nat.bush_pos.size())
	check_eq(nat.herds.size(), 6, "six herds")
	var h: Dictionary = nat.herds[0]
	var start: Vector2 = h["pos"]
	for _i in 48:
		nat.step_hour()
	var moved := false
	for herd in nat.herds:
		if (herd["pos"] as Vector2).distance_to(herd["home"]) > 0.5:
			moved = true
		check((herd["pos"] as Vector2).distance_to(herd["home"]) < 120.0, "herds stay near home")
	check(moved, "herds roam")
	h["pos"] = start


func test_berries_ripen_in_late_summer_and_autumn() -> void:
	var nat := Fixtures.nature()
	var c := GameClock.new(GameData.load_file("time"))
	c.total_hours = 24 * 2
	check(not nat.berries_ripe(c), "not in spring")
	c.total_hours = 24 * 17
	check(nat.berries_ripe(c), "late summer")
	c.total_hours = 24 * 25
	check(nat.berries_ripe(c), "autumn")
	c.total_hours = 24 * 35
	check(not nat.berries_ripe(c), "not in winter")
