extends Node3D
## Wires the parts together: Simulation (rules) ← commands ← Hud / keys; GameWorld and the
## camera only draw. See docs/SPEC-PHASE2.md for the architecture.

var sim: Simulation
var hud: Hud
var world: GameWorld
var camera: RtsCamera
var preview: PlacementPreview
var bench: Benchmark
var ready_to_play := false

var _loading: CanvasLayer


func _ready() -> void:
	Controls.setup()
	_show_loading()
	# Let the loading text draw before the map is built (a few seconds).
	await get_tree().process_frame
	await get_tree().process_frame

	var time_data := GameData.load_file("time")
	sim = Simulation.new(time_data)
	sim.create_world()

	world = GameWorld.new()
	world.name = "World"
	add_child(world)
	world.build(sim, time_data)

	camera = RtsCamera.new()
	camera.name = "CameraRig"
	camera.ground_height = sim.map.height_at
	add_child(camera)
	camera.look_at_point(Vector3(0, sim.map.height_at(0, 0), 8), 60.0, 35.0)

	preview = PlacementPreview.new()
	preview.name = "BuildPreview"
	add_child(preview)
	preview.setup(sim.map, camera.camera)

	hud = Hud.new()
	hud.name = "Hud"
	hud.version_text = String(ProjectSettings.get_setting("application/config/version", ""))
	hud.command.connect(sim.apply)
	add_child(hud)
	hud.refresh(sim)
	preview.changed.connect(hud.set_build_line)

	bench = Benchmark.new()
	bench.name = "Benchmark"
	bench.sim = sim
	bench.camera = camera
	add_child(bench)
	bench.finished.connect(hud.show_report)

	_loading.queue_free()
	ready_to_play = true
	if OS.get_cmdline_user_args().has("--benchmark"):
		bench.start()


func _show_loading() -> void:
	_loading = CanvasLayer.new()
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.07, 0.10)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_loading.add_child(bg)
	var label := Label.new()
	label.text = "Shaping Kaldstrand…"
	label.add_theme_font_size_override("font_size", 32)
	label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	label.grow_vertical = Control.GROW_DIRECTION_BOTH
	_loading.add_child(label)
	add_child(_loading)


func _process(delta: float) -> void:
	if not ready_to_play:
		return
	if not bench.running:
		sim.advance(delta)
	hud.refresh(sim)


func _unhandled_input(event: InputEvent) -> void:
	if not ready_to_play or bench.running:
		return
	if event.is_action_pressed("speed_pause"):
		sim.apply({"type": "toggle_pause"})
	elif event.is_action_pressed("speed_1"):
		sim.apply({"type": "set_speed", "speed": 1})
	elif event.is_action_pressed("speed_2"):
		sim.apply({"type": "set_speed", "speed": 2})
	elif event.is_action_pressed("speed_3"):
		sim.apply({"type": "set_speed", "speed": 3})
	elif event.is_action_pressed("build_test"):
		preview.toggle()
	elif event.is_action_pressed("build_size") and preview.active:
		preview.cycle_size()
	elif event.is_action_pressed("build_rotate") and preview.active:
		preview.rotate_footprint()
	elif event.is_action_pressed("ui_cancel") and preview.active:
		preview.toggle()
	elif event.is_action_pressed("perf_overlay"):
		hud.toggle_perf()
	elif event.is_action_pressed("test_next_season"):
		sim.apply({"type": "skip_to_next_season"})
	elif event.is_action_pressed("test_next_weather"):
		var kinds := sim.weather.kinds
		sim.apply({"type": "set_weather", "weather": kinds[(kinds.find(sim.weather.kind) + 1) % kinds.size()]})
	elif event.is_action_pressed("test_plus_hours"):
		sim.apply({"type": "skip_hours", "hours": 6})
	elif event.is_action_pressed("benchmark"):
		bench.start()
