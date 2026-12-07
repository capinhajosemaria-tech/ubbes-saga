class_name GameData
extends RefCounted
## Reads the JSON files in res://data/. Every cost, limit and rate of the game lives there,
## never in code.

static var _cache: Dictionary = {}


static func load_file(file_name: String) -> Dictionary:
	if _cache.has(file_name):
		return _cache[file_name]
	var path := "res://data/%s.json" % file_name
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		push_error("GameData: cannot read %s" % path)
		return {}
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("GameData: %s is not a JSON object" % path)
		return {}
	_cache[file_name] = parsed
	return parsed
