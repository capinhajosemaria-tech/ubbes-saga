class_name GameWorld
extends Node3D
## The 3D world (M1): Kaldstrand's ground, sea and rivers, the forest, bushes and deer, the mist
## at the edge, and the Atmosphere (sky, sun / moon, seasons, weather). It only reads the
## Simulation; nothing here changes the game.

var sim: Simulation
var atmosphere: Atmosphere
var forest: Forest
var wildlife: Wildlife


func build(simulation: Simulation, time_data: Dictionary) -> void:
	sim = simulation
	var map := sim.map
	atmosphere = Atmosphere.new()
	atmosphere.name = "Atmosphere"
	add_child(atmosphere)
	atmosphere.setup(time_data, sim.clock)

	var ground := MeshInstance3D.new()
	ground.name = "Ground"
	ground.mesh = TerrainBuilder.ground_mesh(map, sim.nature)
	add_child(ground)

	var sea := MeshInstance3D.new()
	sea.name = "Sea"
	sea.mesh = TerrainBuilder.sea_mesh(map)
	sea.position = Vector3(0, map.sea_level, 0)
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)

	for i in map.rivers.size():
		var river := MeshInstance3D.new()
		river.name = "River_%s" % map.rivers[i]["name"]
		river.mesh = TerrainBuilder.river_mesh(map, map.rivers[i], -0.01 * i)
		river.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(river)

	forest = Forest.new()
	forest.name = "Forest"
	add_child(forest)
	forest.build(sim.nature)

	wildlife = Wildlife.new()
	wildlife.name = "Wildlife"
	add_child(wildlife)
	wildlife.build(sim.nature, map)

	_add_mist(map)
	_add_hearth(map)


## Layers of drifting mist over the map edge (they read as a fog bank from the high camera).
func _add_mist(map: WorldMap) -> void:
	var heights := [3.0, 9.0, 17.0, 28.0]
	for i in heights.size():
		var plane := PlaneMesh.new()
		plane.size = Vector2(map.size_m * 2.2, map.size_m * 2.2)
		var mat := ShaderMaterial.new()
		mat.shader = load("res://world/mist.gdshader")
		mat.set_shader_parameter("noise_a", TerrainBuilder.noise_a())
		mat.set_shader_parameter("inner", map.build_half + 15.0 + i * 8.0)
		mat.set_shader_parameter("outer", map.half + 10.0 + i * 12.0)
		mat.set_shader_parameter("strength", 0.34 - i * 0.06)
		mat.set_shader_parameter("drift", 1.0 + i * 0.4)
		plane.material = mat
		var m := MeshInstance3D.new()
		m.name = "Mist%d" % i
		m.mesh = plane
		m.position = Vector3(0, heights[i], 0)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)


## The stone hearth ring at the village centre (where the Great Hall will stand), for scale.
func _add_hearth(map: WorldMap) -> void:
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.32, 0.32, 0.34)
	stone.roughness = 0.9
	var y := map.height_at(0, 0)
	for i in 12:
		var a := TAU * i / 12.0
		var box := BoxMesh.new()
		box.size = Vector3(0.45, 0.3, 0.35)
		box.material = stone
		var m := MeshInstance3D.new()
		m.mesh = box
		m.position = Vector3(cos(a), y + 0.12, sin(a))
		m.rotation.y = -a
		add_child(m)


func _process(delta: float) -> void:
	if sim == null:
		return
	var cam := get_viewport().get_camera_3d()
	var rig := cam.get_parent() as RtsCamera if cam else null
	var focus := rig.global_position if rig else Vector3.ZERO
	var dist := rig.distance() if rig else 60.0
	atmosphere.update(sim.time_hours(), sim.weather.kind, focus, dist, delta)
	forest.set_berries_visible(sim.nature.berries_ripe(sim.clock))
