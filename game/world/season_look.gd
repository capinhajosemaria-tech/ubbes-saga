class_name SeasonLook
extends RefCounted
## How the world looks at a given game time: sun and moon, sky colours, snow cover, frozen
## rivers, leaf colour. Pure maths from the clock and data/time.json, so it is tested headless.
## The light cycle is 3 game days long (one day of 45 s would flicker); seasons blend over a
## couple of days instead of switching at midnight.

const SEASON_COLORS := {
	# grass tint, leaf colour
	"Spring": [Color(0.34, 0.50, 0.19), Color(0.55, 0.72, 0.30)],
	"Summer": [Color(0.27, 0.42, 0.15), Color(0.30, 0.50, 0.18)],
	"Autumn": [Color(0.46, 0.42, 0.20), Color(0.86, 0.54, 0.12)],
	"Winter": [Color(0.36, 0.37, 0.27), Color(0.50, 0.38, 0.20)],
}

var time_data: Dictionary
var clock: GameClock


func _init(data: Dictionary, game_clock: GameClock) -> void:
	time_data = data
	clock = game_clock


## Days into the year as a float (0 = first moment of spring).
func year_day(time_hours: float) -> float:
	return fposmod(time_hours / clock.hours_per_day, float(clock.days_per_year))


## Season start days, e.g. [0, 10, 20, 30].
func _season_starts() -> Array[float]:
	var out: Array[float] = []
	var d := 0.0
	for s in clock.seasons:
		out.append(d)
		d += float(s["days"])
	return out


func season_at(day: float) -> int:
	var starts := _season_starts()
	for i in range(starts.size() - 1, -1, -1):
		if day >= starts[i]:
			return i
	return 0


## The game starts on the first spring morning with the land already thawed: there was no
## winter before, so the first days of year 1 have no leftover snow or ice and full leaves.
func first_thaw_skipped(time_hours: float) -> bool:
	return time_hours < 3.0 * clock.hours_per_day


## Snow, ice and leaves for a moment of the game (handles the first spring).
func ground_state(time_hours: float) -> Dictionary:
	var day := year_day(time_hours)
	if first_thaw_skipped(time_hours):
		return {"snow": 0.0, "ice": 0.0, "leaves": 1.0}
	return {"snow": snow_cover(day), "ice": river_ice(day), "leaves": leaves(day)}


## Snow on the ground, 0..1: falls over the first 2 days of winter, melts over the first 3 of
## spring (and a light dusting in the last days of autumn).
func snow_cover(day: float) -> float:
	var starts := _season_starts()
	var winter := starts[3]
	var autumn_end_dust := clampf((day - (winter - 1.5)) / 1.5, 0.0, 1.0) * 0.25
	if day >= winter:
		return clampf((day - winter) / 2.0, 0.0, 1.0) * 0.75 + 0.25
	if day < 3.0:
		return 1.0 - clampf(day / 3.0, 0.0, 1.0)
	return autumn_end_dust


## Ice on the rivers, 0..1: freezes from the 4th day of winter, breaks up in the first 2 days of spring.
func river_ice(day: float) -> float:
	var winter := _season_starts()[3]
	if day >= winter:
		return clampf((day - winter - 3.0) / 2.0, 0.0, 1.0)
	if day < 2.0:
		return 1.0 - clampf(day / 2.0, 0.0, 1.0)
	return 0.0


## Birch leaves left on the trees, 0..1: bare in winter, fall during the second half of autumn.
func leaves(day: float) -> float:
	var starts := _season_starts()
	if day >= starts[3]:
		return 0.0
	if day >= starts[2] + 5.0:
		return 1.0 - clampf((day - starts[2] - 5.0) / 5.0, 0.0, 1.0)
	if day < 4.0:
		return clampf((day - 1.0) / 3.0, 0.0, 1.0)
	return 1.0


## Grass and leaf colours, blended over two days around each season change.
func colors(day: float) -> Array[Color]:
	var starts := _season_starts()
	var i := season_at(day)
	var names := ["Spring", "Summer", "Autumn", "Winter"]
	var cur: Array = SEASON_COLORS[names[i]]
	var start := starts[i]
	var end := starts[i + 1] if i + 1 < starts.size() else float(clock.days_per_year)
	var from: Array = cur
	var to: Array = cur
	var t := 0.0
	if day > end - 1.0:
		to = SEASON_COLORS[names[(i + 1) % 4]]
		t = (day - (end - 1.0)) / 2.0
	elif day < start + 1.0:
		from = SEASON_COLORS[names[(i + 3) % 4]]
		t = 0.5 + (day - start) / 2.0
	return [(from[0] as Color).lerp(to[0], t), (from[1] as Color).lerp(to[1], t)]


func _season_value(key: String, day: float, fallback: float) -> float:
	var table: Dictionary = time_data.get(key, {})
	var i := season_at(day)
	var names := ["Spring", "Summer", "Autumn", "Winter"]
	var a := float(table.get(names[i], fallback))
	var b := float(table.get(names[(i + 1) % 4], fallback))
	var starts := _season_starts()
	var end := starts[i + 1] if i + 1 < starts.size() else float(clock.days_per_year)
	var length := end - starts[i]
	return lerpf(a, b, clampf((day - starts[i]) / length, 0.0, 1.0) * 0.5)


## Where we are in the light cycle: 0 = sunrise; daylight lasts `daylight` of the cycle.
func light_phase(time_hours: float) -> float:
	var cycle := float(time_data.get("light_cycle_days", 3)) * clock.hours_per_day
	var offset := float(time_data.get("light_cycle_offset_hours", 0))
	return fposmod(time_hours + offset, cycle) / cycle


## Sun state: {dir (towards the sun), elevation_deg, day (0..1 light), night (0..1)}.
func sun(time_hours: float) -> Dictionary:
	var day := year_day(time_hours)
	var share := _season_value("daylight_share", day, 0.65)
	var top := _season_value("sun_height_deg", day, 30.0)
	var p := light_phase(time_hours)
	var elev: float
	var az: float
	if p < share:
		var t := p / share
		elev = sin(PI * t) * top
		az = lerpf(100.0, 260.0, t)  # rises in the east, sets in the west, south at noon
	else:
		var t := (p - share) / (1.0 - share)
		elev = -sin(PI * t) * 20.0
		az = lerpf(260.0, 460.0, t)
	var el := deg_to_rad(elev)
	var a := deg_to_rad(az)
	var dir := Vector3(sin(a) * cos(el), sin(el), -cos(a) * cos(el)).normalized()
	var light := clampf((elev + 3.0) / 9.0, 0.0, 1.0)
	return {"dir": dir, "elevation_deg": elev, "day": light, "night": 1.0 - light, "phase": p}


## Moon direction for the night light: high in the south, drifting west.
func moon_dir(time_hours: float) -> Vector3:
	var p := light_phase(time_hours)
	var a := deg_to_rad(150.0 + p * 90.0)
	var el := deg_to_rad(38.0)
	return Vector3(sin(a) * cos(el), sin(el), -cos(a) * cos(el)).normalized()
