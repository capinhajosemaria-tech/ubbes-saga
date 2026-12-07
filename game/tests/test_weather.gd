extends TestCase
## Daily weather and the test commands.


func test_weather_fits_the_season() -> void:
	var w := Weather.new()
	var seen := {}
	for _i in 300:
		var k := w.roll("Summer")
		seen[k] = true
		check(k != "snow" and k != "blizzard", "no snow in summer")
	check(seen.has("clear"), "clear days in summer")
	var winter := {}
	for _i in 400:
		winter[w.roll("Winter")] = true
	check(winter.has("blizzard") and winter.has("snow"), "snow and blizzards in winter")


func test_weather_is_repeatable_and_saved() -> void:
	var a := Weather.new()
	var b := Weather.new()
	var same := true
	for _i in 50:
		if a.roll("Autumn") != b.roll("Autumn"):
			same = false
	check(same, "same seed, same weather")
	var saved := a.to_dict()
	var next := a.roll("Winter")
	var c := Weather.new()
	c.from_dict(saved)
	check_eq(c.roll("Winter"), next, "a save continues the same sequence")


func test_sim_rolls_weather_each_day() -> void:
	var sim := Simulation.new(GameData.load_file("time"))
	var changes := [0]
	sim.weather_changed.connect(func(_k: String) -> void: changes[0] += 1)
	sim.apply({"type": "skip_hours", "hours": 24 * 40})
	check(changes[0] > 3, "weather changes over 40 days (%d)" % changes[0])


func test_test_commands() -> void:
	var sim := Simulation.new(GameData.load_file("time"))
	check(sim.apply({"type": "skip_to_next_season"}), "skip to next season")
	check_eq(sim.clock.season_name(), "Summer", "now summer")
	check_eq(sim.clock.day_of_season(), 1, "first day")
	check(sim.apply({"type": "set_weather", "weather": "blizzard"}), "set weather")
	check_eq(sim.weather.kind, "blizzard", "blizzard now")
	check(not sim.apply({"type": "set_weather", "weather": "rain"}), "unknown weather refused")
	var h := sim.clock.total_hours
	sim.apply({"type": "skip_hours", "hours": 6})
	check_eq(sim.clock.total_hours, h + 6, "six hours later")


func test_save_v2_round_trip() -> void:
	var sim := Simulation.new(GameData.load_file("time"))
	sim.apply({"type": "skip_hours", "hours": 100})
	sim.apply({"type": "set_weather", "weather": "fog"})
	var d := sim.to_dict()
	check_eq(int(d["version"]), 2, "save version 2")
	var other := Simulation.new(GameData.load_file("time"))
	check(other.from_dict(JSON.parse_string(JSON.stringify(d))), "loads")
	check_eq(other.weather.kind, "fog", "weather restored")
	check_eq(other.clock.total_hours, sim.clock.total_hours, "time restored")
