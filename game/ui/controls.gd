class_name Controls
extends RefCounted
## Keyboard actions, registered in code so they are easy to read and change in one place.
## Physical keys: the same positions on any keyboard layout.

const BINDINGS := {
	"cam_forward": [KEY_W, KEY_UP],
	"cam_back": [KEY_S, KEY_DOWN],
	"cam_left": [KEY_A, KEY_LEFT],
	"cam_right": [KEY_D, KEY_RIGHT],
	"cam_rotate_left": [KEY_Q],
	"cam_rotate_right": [KEY_E],
	"speed_pause": [KEY_SPACE],
	"speed_1": [KEY_1],
	"speed_2": [KEY_2],
	"speed_3": [KEY_3],
	"build_test": [KEY_B],
	"build_size": [KEY_TAB],
	"build_rotate": [KEY_R],
	"perf_overlay": [KEY_F3],
	"test_next_season": [KEY_F5],
	"test_next_weather": [KEY_F6],
	"test_plus_hours": [KEY_F7],
	"benchmark": [KEY_F9],
}


static func setup() -> void:
	for action: String in BINDINGS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for key: int in BINDINGS[action]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(action, event)
