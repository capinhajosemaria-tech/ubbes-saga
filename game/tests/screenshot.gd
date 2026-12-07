extends SceneTree
## Saves a screenshot of main.tscn after a few frames, for visual checks.
## godot --path game --rendering-driver opengl3 -s res://tests/screenshot.gd -- <out.png> [frames]
## (In the cloud: wrap with xvfb-run; Compatibility rendering is poorer than José's Forward+.)

var _frames := 0
var _wait := 90
var _out := "user://shot.png"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	if args.size() > 1:
		_wait = int(args[1])
	root.add_child((load("res://main.tscn") as PackedScene).instantiate())


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == _wait:
		root.get_viewport().get_texture().get_image().save_png(_out)
		print("saved ", _out)
		quit()
	return false
