class_name PlacementPreview
extends Node3D
## Build-grid test tool (B): shows the 2 m grid and a footprint under the mouse, green where a
## building could stand, red where not, with the reason. Tab changes the size, R turns it.
## Nothing is built yet (buildings come with the GH 1 simulation); this checks the grid rules.

signal changed(text: String)

const SIZES: Array[Vector2i] = [Vector2i(2, 2), Vector2i(3, 2), Vector2i(4, 3), Vector2i(6, 4)]

var active := false
var size_index := 1
var rotation_steps := 0
var result: Dictionary = {}

var _map: WorldMap
var _camera: Camera3D
var _cells: MultiMeshInstance3D
var _ok_mat: StandardMaterial3D
var _bad_mat: StandardMaterial3D
var _arrow: MeshInstance3D
var _last_anchor := Vector2i(-1, -1)
var _last_key := ""


func setup(map: WorldMap, camera: Camera3D) -> void:
	_map = map
	_camera = camera
	_ok_mat = _flat_mat(Color(0.35, 0.9, 0.45, 0.5))
	_bad_mat = _flat_mat(Color(0.95, 0.3, 0.25, 0.55))
	var quad := PlaneMesh.new()
	quad.size = Vector2(map.cell_m * 0.92, map.cell_m * 0.92)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = quad
	mm.instance_count = 0
	_cells = MultiMeshInstance3D.new()
	_cells.multimesh = mm
	_cells.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_cells)
	# A small arrow shows which way the footprint faces (the door side, later).
	var arrow := PrismMesh.new()
	arrow.size = Vector3(1.0, 0.1, 1.2)
	_arrow = MeshInstance3D.new()
	_arrow.mesh = arrow
	_arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_arrow.material_override = _flat_mat(Color(1.0, 0.95, 0.75, 0.9))
	add_child(_arrow)
	visible = false


static func _flat_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = c
	m.no_depth_test = false
	m.render_priority = 1
	return m


func toggle() -> void:
	active = not active
	visible = active
	RenderingServer.global_shader_parameter_set("build_grid", 1.0 if active else 0.0)
	_last_key = ""
	if not active:
		changed.emit("")


func cycle_size() -> void:
	size_index = (size_index + 1) % SIZES.size()
	_last_key = ""


func rotate_footprint() -> void:
	rotation_steps = (rotation_steps + 1) % 4
	_last_key = ""


func _process(_delta: float) -> void:
	if not active or _map == null:
		return
	var hit: Variant = ground_under_mouse()
	if hit == null:
		return
	var anchor := _map.world_to_cell(hit.x, hit.z)
	var key := "%s|%d|%d" % [anchor, size_index, rotation_steps]
	if key == _last_key:
		return
	_last_key = key
	_last_anchor = anchor
	result = _map.can_place(anchor, SIZES[size_index], rotation_steps)
	var cells: Array = result["cells"]
	var mm := _cells.multimesh
	mm.instance_count = cells.size()
	for i in cells.size():
		var p := _map.cell_center(cells[i])
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, p + Vector3(0, 0.08, 0)))
	_cells.material_override = _ok_mat if result["ok"] else _bad_mat
	# Arrow at the front edge of the footprint, pointing out (rotation 0 = south).
	var centre := Vector3.ZERO
	for c: Vector2i in cells:
		centre += _map.cell_center(c)
	centre /= cells.size()
	var s := SIZES[size_index] if rotation_steps % 2 == 0 else Vector2i(SIZES[size_index].y, SIZES[size_index].x)
	var dirs := [Vector3.BACK, Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT]
	var dir: Vector3 = dirs[rotation_steps]
	var reach := (s.y if rotation_steps % 2 == 0 else s.x) * _map.cell_m * 0.5 + 0.9
	_arrow.position = centre + dir * reach + Vector3(0, 0.3, 0)
	_arrow.rotation = Vector3(0, atan2(dir.x, dir.z), 0)
	_arrow.rotate_object_local(Vector3.RIGHT, PI / 2.0)
	var size := SIZES[size_index]
	var text := "Build grid test · %d × %d · " % [size.x, size.y]
	text += "OK" if result["ok"] else String(result["reason"])
	text += "   (Tab: size · R: turn · B: close)"
	changed.emit(text)


## Where the mouse ray meets the ground (marching along the ray against the height map).
func ground_under_mouse() -> Variant:
	var vp := get_viewport()
	var mouse := vp.get_mouse_position()
	var from := _camera.project_ray_origin(mouse)
	var dir := _camera.project_ray_normal(mouse)
	var t := 0.0
	var prev_above := true
	var step := 2.0
	while t < 900.0:
		var p := from + dir * t
		var above := p.y > _map.height_at(p.x, p.z)
		if not above and prev_above and t > 0.0:
			# Refine between the last two samples.
			var lo := t - step
			var hi := t
			for _i in 12:
				var mid := (lo + hi) * 0.5
				var q := from + dir * mid
				if q.y > _map.height_at(q.x, q.z):
					lo = mid
				else:
					hi = mid
			return from + dir * hi
		prev_above = above
		t += step
	return null
