extends TestCase
## How the world looks over the year and the light cycle.


func _look() -> SeasonLook:
	var data := GameData.load_file("time")
	return SeasonLook.new(data, GameClock.new(data))


func test_snow_and_ice_follow_winter() -> void:
	var l := _look()
	check_eq(l.snow_cover(15.0), 0.0, "no snow in summer")
	check(l.snow_cover(36.0) > 0.99, "full snow mid-winter")
	check(l.snow_cover(31.0) > 0.25 and l.snow_cover(31.0) < 1.0, "snow builds up at the start of winter")
	check(l.snow_cover(1.5) > 0.2 and l.snow_cover(1.5) < 0.8, "melts in early spring")
	check_eq(l.river_ice(31.0), 0.0, "rivers still open on winter day 2")
	check(l.river_ice(40.0) > 0.99, "rivers frozen later in winter")
	check_eq(l.river_ice(10.0), 0.0, "open in summer")


func test_leaves() -> void:
	var l := _look()
	check_eq(l.leaves(15.0), 1.0, "full leaves in summer")
	check(l.leaves(27.0) < 1.0 and l.leaves(27.0) > 0.0, "falling in late autumn")
	check_eq(l.leaves(35.0), 0.0, "bare in winter")


func test_light_cycle_is_three_days() -> void:
	var l := _look()
	var a := l.light_phase(10.0)
	var b := l.light_phase(10.0 + 72.0)
	check(is_equal_approx(a, b), "repeats every 72 game hours")
	# Start of the game (08:00, day 1) is in daylight.
	var s := l.sun(8.0)
	check(float(s["elevation_deg"]) > 0.0, "the game starts in daylight")
	var night := l.sun(8.0 + 72.0 * 0.85)
	check(float(night["elevation_deg"]) < 0.0, "there is a night")


func test_winter_sun_is_lower() -> void:
	var l := _look()
	var best_summer := -90.0
	var best_winter := -90.0
	for h in range(0, 72, 2):
		best_summer = maxf(best_summer, float(l.sun(15.0 * 24.0 + h)["elevation_deg"]))
		best_winter = maxf(best_winter, float(l.sun(37.0 * 24.0 + h)["elevation_deg"]))
	check(best_winter < best_summer - 15.0, "low winter sun (%.0f° vs %.0f°)" % [best_winter, best_summer])


func test_game_starts_without_snow() -> void:
	var l := _look()
	var g := l.ground_state(8.0)
	check_eq(float(g["snow"]), 0.0, "no leftover snow on the first morning")
	check_eq(float(g["leaves"]), 1.0, "birches in leaf at the start")
	var later := l.ground_state(45.0 * 24.0 + 20.0)
	check(float(later["snow"]) > 0.3, "the second spring starts with melting snow")
