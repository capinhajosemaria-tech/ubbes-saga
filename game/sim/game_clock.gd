class_name GameClock
extends RefCounted
## Calendar maths from one number: game hours since Day 1, 00:00 of Year 1.

var hours_per_day: int = 24
var days_per_year: int = 0
var seasons: Array[Dictionary] = []
var total_hours: int = 0


func _init(time_data: Dictionary) -> void:
	hours_per_day = int(time_data.get("hours_per_day", 24))
	for s: Dictionary in time_data.get("seasons", []):
		seasons.append({"name": String(s["name"]), "days": int(s["days"])})
		days_per_year += int(s["days"])
	total_hours = int(time_data.get("start_hour", 0))


## Days since the start, 0-based.
@warning_ignore("integer_division")
func day_index() -> int:
	return total_hours / hours_per_day


func hour_of_day() -> int:
	return total_hours % hours_per_day


@warning_ignore("integer_division")
func year() -> int:
	return day_index() / days_per_year + 1


## Day within the year, 0-based.
func day_of_year() -> int:
	return day_index() % days_per_year


func season_index() -> int:
	var d := day_of_year()
	for i in seasons.size():
		var length: int = seasons[i]["days"]
		if d < length:
			return i
		d -= length
	return seasons.size() - 1


func season_name() -> String:
	return seasons[season_index()]["name"]


## Day within the season, 1-based.
func day_of_season() -> int:
	var d := day_of_year()
	for i in season_index():
		d -= int(seasons[i]["days"])
	return d + 1


func is_winter() -> bool:
	return season_name() == "Winter"


func date_label() -> String:
	return "%s · Day %d · Year %d" % [season_name(), day_of_season(), year()]


func time_label() -> String:
	return "%02d:00" % hour_of_day()
