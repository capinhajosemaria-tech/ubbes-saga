class_name Simulation
extends RefCounted
## The rules of the game. Pure code: no nodes, no drawing, so it runs in headless tests.
## The 3D world and the UI only read it and send commands through apply().
## It steps one game hour at a time; faster speeds only take more steps per second.

signal hour_passed
signal day_started(day_index: int)
signal season_changed(season_name: String)

const SAVE_VERSION := 1
## Safety cap so a long frame (or a breakpoint) never makes the game race to catch up.
const MAX_STEPS_PER_UPDATE := 240

var clock: GameClock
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
	hour_passed.emit()
	if clock.hour_of_day() == 0:
		day_started.emit(clock.day_index())
		if clock.season_index() != old_season:
			season_changed.emit(clock.season_name())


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
	push_warning("Simulation: unknown command %s" % str(command))
	return false


func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"total_hours": clock.total_hours,
		"speed": speed,
		"resume_speed": _resume_speed,
	}


func from_dict(data: Dictionary) -> bool:
	if int(data.get("version", 0)) != SAVE_VERSION:
		return false
	clock.total_hours = int(data["total_hours"])
	speed = int(data.get("speed", 1))
	_resume_speed = int(data.get("resume_speed", 1))
	_acc = 0.0
	return true
