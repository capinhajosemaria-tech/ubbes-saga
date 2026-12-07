class_name Hud
extends CanvasLayer
## On-screen interface for M0: date and time with the speed buttons (top right),
## the version (bottom left) and a controls hint that fades out.
## It never changes the game itself: it emits commands for the Simulation.

signal command(cmd: Dictionary)

const SPEED_LABELS := {0: "Pause", 1: "1×", 2: "2×", 3: "3×"}

var version_text := ""

var _date: Label
var _time: Label
var _buttons: Dictionary = {}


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
	hint.text = "WASD / arrows: move   ·   Q / E or middle mouse: turn   ·   Wheel: zoom   ·   Space: pause   ·   1 2 3: speed"
	hint.add_theme_font_size_override("font_size", 18)
	hint.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	hint.add_theme_constant_override("outline_size", 6)
	add_child(hint)
	hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 40)
	hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var tween := create_tween()
	tween.tween_interval(12.0)
	tween.tween_property(hint, "modulate:a", 0.0, 2.0)


func refresh(sim: Simulation) -> void:
	_date.text = sim.clock.date_label()
	_time.text = sim.clock.time_label()
	for s: int in _buttons:
		(_buttons[s] as Button).set_pressed_no_signal(s == sim.speed)
