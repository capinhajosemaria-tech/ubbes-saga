class_name Fixtures
extends RefCounted
## Shared, expensive test objects (the map takes a few seconds to build), made once per run.

static var _map: WorldMap
static var _nature: Nature


static func map() -> WorldMap:
	if _map == null:
		_map = WorldMap.new()
		_nature = Nature.new(_map)
	return _map


static func nature() -> Nature:
	map()
	return _nature
