class_name Simulation
extends RefCounted
## The rules of the game. Pure code: no nodes, no drawing, so it runs in headless tests.
## The 3D world and the UI only read it and send commands through apply().
## It steps one game hour at a time; faster speeds only take more steps per second.

signal hour_passed
signal day_started(day_index: int)
signal season_changed(season_name: String)
signal weather_changed(kind: String)

const SAVE_VERSION := 2
## Safety cap so a long frame (or a breakpoint) never makes the game race to catch up.
const MAX_STEPS_PER_UPDATE := 240

var clock: GameClock
var weather: Weather
## The map and what lives on it; null until create_world() (the clock tests do not need them).
var map: WorldMap
var nature: Nature
var speed: int = 1
var speeds: Array[int] = []
var seconds_per_hour: float = 1.875

var _resume_speed: int = 1
var _acc: float = 0.0


func _init(time_data: Dictionary = {}) -> void:
	if time_data.is_empty():
		time_data = GameData.load_file("time")
	clock = GameClock.new(time_data)
	for s: Variant in time_data.get("speeds", [0, 1, 2, 3]):
		speeds.append(int(s))
	seconds_per_hour = float(time_data.get("seconds_per_day_at_1x", 45)) / clock.hours_per_day
	speed = int(time_data.get("start_speed", 1))
	_resume_speed = maxi(speed, 1)
	weather = Weather.new()


## Builds the map, the forest and the herds (a few seconds; deterministic from the data seeds).
func create_world() -> void:
	map = WorldMap.new()
	nature = Nature.new(map)


## Moves the game on by real_seconds of wall time. Returns how many hours were stepped.
func advance(real_seconds: float) -> int:
	if speed <= 0:
		return 0
	_acc += real_seconds * speed
	var steps := 0
	while _acc >= seconds_per_hour and steps < MAX_STEPS_PER_UPDATE:
		_acc -= seconds_per_hour
		step()
		steps += 1
	if steps == MAX_STEPS_PER_UPDATE:
		_acc = 0.0
	return steps


## One game hour.
func step() -> void:
	var old_season := clock.season_index()
	clock.total_hours += 1
	if nature:
		nature.step_hour()
	hour_passed.emit()
	if clock.hour_of_day() == 0:
		day_started.emit(clock.day_index())
		if clock.season_index() != old_season:
			season_changed.emit(clock.season_name())
		var before := weather.kind
		if weather.roll(clock.season_name()) != before:
			weather_changed.emit(weather.kind)


## Game time in hours with the fraction of the current hour, for smooth visuals (sun, seasons).
func time_hours() -> float:
	return clock.total_hours + hour_fraction()


## How far we are into the current hour (0..1), for smooth visuals such as the sun.
func hour_fraction() -> float:
	return clampf(_acc / seconds_per_hour, 0.0, 1.0)


## Every change from the UI, the keyboard or the tests goes through here.
## Returns false if the command is unknown or invalid.
func apply(command: Dictionary) -> bool:
	match String(command.get("type", "")):
		"set_speed":
			var s := int(command.get("speed", -1))
			if not speeds.has(s):
				return false
			speed = s
			if s > 0:
				_resume_speed = s
			return true
		"toggle_pause":
			if speed > 0:
				_resume_speed = speed
				speed = 0
			else:
				speed = _resume_speed
			return true
		# Test keys (F5-F7) to look at seasons, light and weather without waiting.
		"skip_hours":
			var hours := clampi(int(command.get("hours", 0)), 1, 24 * 60)
			for _h in hours:
				step()
			return true
		"skip_to_next_season":
			var target := clock.season_index()
			var guard := 0
			while clock.season_index() == target or clock.hour_of_day() != 0:
				step()
				guard += 1
				if guard > 24 * 60:
					break
			return true
		"set_weather":
			var k := String(command.get("weather", ""))
			if not weather.kinds.has(k):
				return false
			weather.kind = k
			weather_changed.emit(k)
			return true
	push_warning("Simulation: unknown command %s" % str(command))
	return false


func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"total_hours": clock.total_hours,
		"speed": speed,
		"resume_speed": _resume_speed,
		"weather": weather.to_dict(),
		"herds": nature.herds_to_array() if nature else [],
	}


func from_dict(data: Dictionary) -> bool:
	if int(data.get("version", 0)) != SAVE_VERSION:
		return false
	clock.total_hours = int(data["total_hours"])
	speed = int(data.get("speed", 1))
	_resume_speed = int(data.get("resume_speed", 1))
	weather.from_dict(data.get("weather", {}))
	if nature:
		nature.herds_from_array(data.get("herds", []))
	_acc = 0.0
	return true
