class_name Weather
extends RefCounted
## Today's weather (data/weather.json): clear, fog, snow or blizzard, rolled at the start of each
## day from the season's chances. Seeded, so a save reloads the same sequence.
## M1 only shows it; later blizzards will stop outdoor work and the autumn forecast reads it.

var kind := "clear"
var kinds: Array[String] = []
var _chances: Dictionary = {}
var _rng := RandomNumberGenerator.new()


func _init(data: Dictionary = {}) -> void:
	if data.is_empty():
		data = GameData.load_file("weather")
	for k: Variant in data.get("kinds", ["clear"]):
		kinds.append(String(k))
	_chances = data.get("chances", {})
	kind = String(data.get("start", "clear"))
	_rng.seed = int(data.get("seed", 793))


## Rolls the weather for a new day in this season. Returns the new kind.
func roll(season: String) -> String:
	var table: Dictionary = _chances.get(season, {"clear": 1.0})
	var r := _rng.randf()
	var acc := 0.0
	for k in kinds:
		acc += float(table.get(k, 0.0))
		if r < acc:
			kind = k
			return kind
	kind = "clear"
	return kind


func possible_in(season: String, k: String) -> bool:
	return float((_chances.get(season, {}) as Dictionary).get(k, 0.0)) > 0.0


func label() -> String:
	return {"clear": "Clear", "fog": "Fog", "snow": "Snow", "blizzard": "Blizzard"}.get(kind, kind.capitalize())


func to_dict() -> Dictionary:
	return {"kind": kind, "rng_state": str(_rng.state)}


func from_dict(d: Dictionary) -> void:
	kind = String(d.get("kind", "clear"))
	if d.has("rng_state"):
		_rng.state = int(String(d["rng_state"]))
