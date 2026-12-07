class_name Benchmark
extends Node
## Performance check (F9, or start the game with -- --benchmark): adds a full test village
## (80 huts, 64 warm lights, 16 of them with shadows) at the centre, then flies the camera
## through 4 fixed views for 8 s each with vsync off — summer day close and high, winter night
## close with snow and high in a blizzard — and reports the average and worst fps of each.
## Results are shown on screen and saved to the user folder (benchmark.txt).

signal finished(report: String)

const SHOT_SECONDS := 8.0
const SHOTS := [
	{"name": "Summer day, close", "season_day": 15, "hour": 14.0, "weather": "clear", "dist": 35.0, "yaw": 35.0},
	{"name": "Summer day, high", "season_day": 15, "hour": 14.0, "weather": "clear", "dist": 170.0, "yaw": 35.0},
	{"name": "Winter night, close, snow", "season_day": 38, "hour": 52.0, "weather": "snow", "dist": 35.0, "yaw": 200.0},
	{"name": "Winter, high, blizzard", "season_day": 38, "hour": 14.0, "weather": "blizzard", "dist": 170.0, "yaw": 120.0},
]

var sim: Simulation
var camera: RtsCamera
var running := false

var _village: Node3D
var _shot := -1
var _t := 0.0
var _frames := 0
var _worst := 0.0
var _results: Array[String] = []
var _saved_hours := 0
var _saved_weather := ""
var _saved_speed := 1
var _saved_vsync := DisplayServer.VSYNC_ENABLED


func start() -> void:
	if running:
		return
	running = true
	_results.clear()
	_saved_hours = sim.clock.total_hours
	_saved_weather = sim.weather.kind
	_saved_speed = sim.speed
	_saved_vsync = DisplayServer.window_get_vsync_mode()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	sim.apply({"type": "set_speed", "speed": 0})
	_build_village()
	_begin_shot(0)


func _begin_shot(i: int) -> void:
	_shot = i
	_t = 0.0
	_frames = 0
	_worst = 0.0
	var s: Dictionary = SHOTS[i]
	# Light cycle is 3 days: pick a day of the year and an hour within the cycle.
	sim.clock.total_hours = int(s["season_day"]) * 24 - (int(s["season_day"]) * 24) % 72 + int(s["hour"])
	sim.weather.kind = String(s["weather"])
	camera.look_at_point(Vector3(0, sim.map.height_at(0, 0), 10), float(s["dist"]), float(s["yaw"]))


func _process(delta: float) -> void:
	if not running:
		return
	# Skip the first second of each view (shaders compiling, weather fading in).
	_t += delta
	if _t > 1.0:
		_frames += 1
		_worst = maxf(_worst, delta)
	if _t >= SHOT_SECONDS + 1.0:
		var avg := _frames / SHOT_SECONDS
		var info := "%s: %.0f fps average, %.0f fps worst, %d draw calls, %.1f M triangles" % [
			SHOTS[_shot]["name"], avg, 1.0 / maxf(_worst, 0.0001),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1.0e6]
		_results.append(info)
		print("BENCH ", info)
		if _shot + 1 < SHOTS.size():
			_begin_shot(_shot + 1)
		else:
			_finish()


func _finish() -> void:
	running = false
	DisplayServer.window_set_vsync_mode(_saved_vsync)
	sim.clock.total_hours = _saved_hours
	sim.weather.kind = _saved_weather
	sim.apply({"type": "set_speed", "speed": _saved_speed})
	_village.queue_free()
	var header := "Ubbe's Saga %s benchmark · %s · %s" % [
		ProjectSettings.get_setting("application/config/version", ""),
		RenderingServer.get_video_adapter_name(), Time.get_datetime_string_from_system()]
	var report := header + "\n" + "\n".join(_results)
	var f := FileAccess.open("user://benchmark.txt", FileAccess.WRITE)
	if f:
		f.store_string(report + "\n")
		f.close()
	report += "\nSaved to " + ProjectSettings.globalize_path("user://benchmark.txt")
	print(report)
	finished.emit(report)


## Stand-in village: huts on flat free cells around the centre, each with a warm light.
func _build_village() -> void:
	_village = Node3D.new()
	_village.name = "BenchVillage"
	add_child(_village)
	var wall := StandardMaterial3D.new()
	wall.albedo_color = Color(0.36, 0.27, 0.2)
	var roof := StandardMaterial3D.new()
	roof.albedo_color = Color(0.45, 0.38, 0.26)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(1.0, 0.7, 0.4)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.6, 0.3)
	glow.emission_energy_multiplier = 4.0
	var map := sim.map
	var placed := 0
	var lights := 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var tries := 0
	while placed < 80 and tries < 4000:
		tries += 1
		var a := rng.randf() * TAU
		var r := 12.0 + sqrt(rng.randf()) * 60.0
		var anchor := map.world_to_cell(cos(a) * r, sin(a) * r)
		var rot := rng.randi() % 4
		var check := map.can_place(anchor, Vector2i(4, 3), rot)
		if not check["ok"]:
			continue
		for c: Vector2i in check["cells"]:
			map.block(c, 2)
		var centre := Vector3.ZERO
		for c: Vector2i in check["cells"]:
			centre += map.cell_center(c)
		centre /= (check["cells"] as Array).size()
		centre.y = float(check["level"])
		var hut := Node3D.new()
		hut.position = centre
		hut.rotation.y = rot * PI / 2.0
		_village.add_child(hut)
		var body := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(7.0, 3.0, 5.0)
		box.material = wall
		body.mesh = box
		body.position.y = 1.5
		hut.add_child(body)
		var top := MeshInstance3D.new()
		var prism := PrismMesh.new()
		prism.size = Vector3(5.8, 2.6, 7.6)
		prism.material = roof
		top.mesh = prism
		top.position.y = 4.3
		top.rotation.y = PI / 2.0
		hut.add_child(top)
		var win := MeshInstance3D.new()
		var wbox := BoxMesh.new()
		wbox.size = Vector3(0.8, 0.7, 0.05)
		wbox.material = glow
		win.mesh = wbox
		win.position = Vector3(1.5, 1.8, 2.53)
		hut.add_child(win)
		if lights < 64:
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.62, 0.3)
			l.light_energy = 2.0
			l.omni_range = 7.0
			l.shadow_enabled = lights < 16
			l.position = Vector3(1.5, 2.0, 3.2)
			hut.add_child(l)
			lights += 1
		placed += 1
	# Free the cells again when the village goes away.
	_village.tree_exiting.connect(func() -> void:
		for i in map.blocked.size():
			if map.blocked[i] == 2:
				map.blocked[i] = 0)
