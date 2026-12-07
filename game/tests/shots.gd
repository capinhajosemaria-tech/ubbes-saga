extends SceneTree
## Saves a set of views of the M1 world for visual checks (map built once).
## xvfb-run godot --path game --rendering-driver opengl3 -s res://tests/shots.gd -- <out_dir>
## Cloud renders use Compatibility (poorer light than José's Forward+).

const VIEWS := [
	# name, target x, z, distance, yaw, day of the year, share of the light cycle (0 = sunrise), weather
	["01_overview_summer", 0.0, 0.0, 170.0, 35.0, 15, 0.3, "clear"],
	["02_mountains_low", -30.0, -110.0, 120.0, 0.0, 14, 0.25, "clear"],
	["03_river_autumn", -45.0, 30.0, 40.0, 300.0, 24, 0.3, "clear"],
	["04_coast_spring", 20.0, 120.0, 90.0, 160.0, 4, 0.35, "fog"],
	["05_winter_day", 0.0, 0.0, 120.0, 35.0, 38, 0.2, "snow"],
	["06_winter_night", 0.0, 10.0, 60.0, 35.0, 38, 0.75, "clear"],
	["07_dusk_summer", 0.0, 10.0, 80.0, 220.0, 15, 0.77, "clear"],
	["08_forest_close", 130.0, 30.0, 25.0, 35.0, 16, 0.3, "clear"],
	["09_start_view", 0.0, 8.0, 60.0, 35.0, 0, 0.14, "clear"],
	["10_looking_north", 0.0, -20.0, 30.0, 0.0, 12, 0.3, "clear"],
]

var _main: Node
var _frames := 0
var _view := -1
var _wait := 0
var _out := "/tmp/shots"
var _only: Array[String] = []


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	if args.size() > 1:
		for p in args[1].split(","):
			_only.append(p)
	DirAccess.make_dir_recursive_absolute(_out)
	_main = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(_main)


func _process(_delta: float) -> bool:
	_frames += 1
	if not _main.get("ready_to_play"):
		return false
	if _view == -1:
		_next()
		return false
	_wait -= 1
	if _wait == 0:
		var v: Array = VIEWS[_view]
		root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, v[0]])
		print("saved ", v[0])
		if _view + 1 >= VIEWS.size():
			quit()
			return true
		_next()
	return false


func _next() -> void:
	_view += 1
	while not _only.is_empty() and _view < VIEWS.size() - 1 and not _only.has(String(VIEWS[_view][0]).substr(0, 2)):
		_view += 1
	var v: Array = VIEWS[_view]
	var sim: Simulation = _main.get("sim")
	sim.apply({"type": "set_speed", "speed": 0})
	# Light cycle is 72 h with a -2 h offset: find the hour on that day's cycle.
	var base := int(v[5]) * 24
	base -= base % 72
	sim.clock.total_hours = base + 2 + int(float(v[6]) * 72.0)
	sim.weather.kind = String(v[7])
	var cam: RtsCamera = _main.get("camera")
	cam.look_at_point(Vector3(v[1], sim.map.height_at(v[1], v[2]), v[2]), float(v[3]), float(v[4]))
	_wait = 40
