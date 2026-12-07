class_name Hud
extends CanvasLayer
## On-screen interface: date, time and weather with the speed buttons (top right), the version
## (bottom left), a controls hint that fades out, the build-grid test line, the performance
## overlay (F3) and the benchmark report (F9).
## It never changes the game itself: it emits commands for the Simulation.

signal command(cmd: Dictionary)

const SPEED_LABELS := {0: "Pause", 1: "1×", 2: "2×", 3: "3×"}

var version_text := ""

var _date: Label
var _time: Label
var _weather: Label
var _buttons: Dictionary = {}
var _build_line: Label
var _perf: Label
var _report: Label


func _ready() -> void:
	var panel := PanelContainer.new()
	panel.name = "Clock"
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.09, 0.12, 0.85)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)

	_date = Label.new()
	_date.add_theme_font_size_override("font_size", 22)
	box.add_child(_date)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	box.add_child(row)
	_time = Label.new()
	_time.add_theme_font_size_override("font_size", 20)
	_time.custom_minimum_size.x = 64
	row.add_child(_time)

	_weather = Label.new()
	_weather.add_theme_font_size_override("font_size", 18)
	_weather.custom_minimum_size.x = 86
	_weather.modulate = Color(0.85, 0.9, 1.0)
	row.add_child(_weather)

	var group := ButtonGroup.new()
	for s: int in SPEED_LABELS:
		var b := Button.new()
		b.text = SPEED_LABELS[s]
		b.toggle_mode = true
		b.button_group = group
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(54, 34)
		b.tooltip_text = "Space" if s == 0 else "Key %d" % s
		b.pressed.connect(func() -> void: command.emit({"type": "set_speed", "speed": s}))
		row.add_child(b)
		_buttons[s] = b

	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 16)
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN

	var version := Label.new()
	version.name = "Version"
	version.text = "Ubbe's Saga · %s" % version_text
	version.modulate = Color(1, 1, 1, 0.6)
	add_child(version)
	version.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 12)
	version.grow_vertical = Control.GROW_DIRECTION_BEGIN

	var hint := Label.new()
	hint.name = "Hint"
	hint.text = "WASD / arrows: move   ·   Q / E or middle mouse: turn   ·   Wheel: zoom   ·   Space: pause   ·   1 2 3: speed\nB: build grid test   ·   F3: performance   ·   F9: benchmark   ·   Test keys: F5 next season · F6 weather · F7 +6 hours"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 18)
	hint.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	hint.add_theme_constant_override("outline_size", 6)
	add_child(hint)
	hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 40)
	hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var tween := create_tween()
	tween.tween_interval(16.0)
	tween.tween_property(hint, "modulate:a", 0.0, 2.0)

	_build_line = _outlined_label(20)
	_build_line.name = "BuildLine"
	add_child(_build_line)
	_build_line.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 20)
	_build_line.grow_horizontal = Control.GROW_DIRECTION_BOTH

	_perf = _outlined_label(16)
	_perf.name = "Perf"
	_perf.visible = false
	add_child(_perf)
	_perf.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE, 12)

	_report = _outlined_label(18)
	_report.name = "BenchReport"
	add_child(_report)
	_report.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT, Control.PRESET_MODE_MINSIZE, 24)


func _outlined_label(size: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 6)
	return l


func set_build_line(text: String) -> void:
	_build_line.text = text


func toggle_perf() -> void:
	_perf.visible = not _perf.visible


func show_report(text: String) -> void:
	_report.text = text
	_report.modulate.a = 1.0
	var tween := create_tween()
	tween.tween_interval(30.0)
	tween.tween_property(_report, "modulate:a", 0.0, 2.0)


func refresh(sim: Simulation) -> void:
	_date.text = sim.clock.date_label()
	_time.text = sim.clock.time_label()
	_weather.text = sim.weather.label()
	if _perf.visible:
		_perf.text = "%d fps · %.1f ms · %d draw calls · %.2f M triangles · %d objects" % [
			Engine.get_frames_per_second(), 1000.0 / maxf(Engine.get_frames_per_second(), 1.0),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1.0e6,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)]
	for s: int in _buttons:
		(_buttons[s] as Button).set_pressed_no_signal(s == sim.speed)
