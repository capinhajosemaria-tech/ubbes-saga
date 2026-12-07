extends TestCase
## Calendar, speeds and the fixed one-hour step.


func _sim() -> Simulation:
	return Simulation.new(GameData.load_file("time"))


func test_time_data_matches_design() -> void:
	var sim := _sim()
	check_eq(sim.clock.days_per_year, 45, "days per year")
	check_eq(sim.clock.seasons.size(), 4, "seasons")
	check(is_equal_approx(sim.seconds_per_hour * 24.0, 45.0), "a day lasts 45 s at 1x")


func test_starts_spring_day_one_morning() -> void:
	var c := _sim().clock
	check_eq(c.date_label(), "Spring · Day 1 · Year 1", "start date")
	check_eq(c.time_label(), "08:00", "start time")
	check(not c.is_winter(), "not winter at start")


func test_seasons_and_years_roll() -> void:
	var c := _sim().clock
	c.total_hours = 24 * 10
	check_eq(c.season_name(), "Summer", "day 11")
	check_eq(c.day_of_season(), 1, "first day of summer")
	c.total_hours = 24 * 30
	check(c.is_winter(), "day 31 is winter")
	c.total_hours = 24 * 44 + 23
	check_eq(c.date_label(), "Winter · Day 15 · Year 1", "last hour of the year")
	c.total_hours += 1
	check_eq(c.date_label(), "Spring · Day 1 · Year 2", "new year")


func test_speed_scales_steps() -> void:
	var sim := _sim()
	var h := sim.seconds_per_hour
	check_eq(sim.advance(h * 1.01), 1, "1x: one hour")
	sim.apply({"type": "set_speed", "speed": 3})
	check_eq(sim.advance(h * 1.01), 3, "3x: three hours")
	sim.apply({"type": "set_speed", "speed": 0})
	check_eq(sim.advance(100.0), 0, "paused: nothing moves")


func test_pause_resumes_last_speed() -> void:
	var sim := _sim()
	sim.apply({"type": "set_speed", "speed": 2})
	sim.apply({"type": "toggle_pause"})
	check_eq(sim.speed, 0, "paused")
	sim.apply({"type": "toggle_pause"})
	check_eq(sim.speed, 2, "back to 2x")


func test_bad_commands_are_refused() -> void:
	var sim := _sim()
	check(not sim.apply({"type": "set_speed", "speed": 16}), "16x not allowed in normal play")
	check_eq(sim.speed, 1, "speed unchanged")


func test_long_frame_is_capped() -> void:
	var sim := _sim()
	check_eq(sim.advance(100000.0), Simulation.MAX_STEPS_PER_UPDATE, "catch-up is capped")


func test_day_and_season_signals() -> void:
	var sim := _sim()
	var seen := {"days": 0, "seasons": []}
	sim.day_started.connect(func(_d: int) -> void: seen["days"] += 1)
	sim.season_changed.connect(func(n: String) -> void: seen["seasons"].append(n))
	for i in 24 * 11:
		sim.step()
	check_eq(seen["days"], 11, "11 new days")
	check_eq(seen["seasons"], ["Summer"], "one season change")


func test_save_round_trip() -> void:
	var a := _sim()
	for i in 500:
		a.step()
	a.apply({"type": "set_speed", "speed": 3})
	var data: Dictionary = JSON.parse_string(JSON.stringify(a.to_dict()))
	var b := _sim()
	check(b.from_dict(data), "save loads")
	check_eq(b.clock.date_label(), a.clock.date_label(), "same date")
	check_eq(b.speed, 3, "same speed")
	check(not b.from_dict({"version": 99}), "unknown save version refused")
