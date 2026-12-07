extends Node3D
## Wires the parts together: Simulation (rules) ← commands ← Hud / keys; GameWorld and the
## camera only draw. See docs/SPEC-PHASE2.md for the architecture.

var sim: Simulation
var hud: Hud


func _ready() -> void:
	Controls.setup()
	sim = Simulation.new()

	var world := GameWorld.new()
	world.name = "World"
	add_child(world)

	var cam := RtsCamera.new()
	cam.name = "CameraRig"
	add_child(cam)

	hud = Hud.new()
	hud.name = "Hud"
	hud.version_text = String(ProjectSettings.get_setting("application/config/version", ""))
	hud.command.connect(sim.apply)
	add_child(hud)
	hud.refresh(sim)


func _process(delta: float) -> void:
	sim.advance(delta)
	hud.refresh(sim)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("speed_pause"):
		sim.apply({"type": "toggle_pause"})
	elif event.is_action_pressed("speed_1"):
		sim.apply({"type": "set_speed", "speed": 1})
	elif event.is_action_pressed("speed_2"):
		sim.apply({"type": "set_speed", "speed": 2})
	elif event.is_action_pressed("speed_3"):
		sim.apply({"type": "set_speed", "speed": 3})
