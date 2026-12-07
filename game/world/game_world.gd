class_name GameWorld
extends Node3D
## The 3D world for M0: flat ground with the build grid, a cold sky, a low sun and a few
## stones around a hearth so the scale reads (a villager is 1.8 m). The real map comes in M1.

const GROUND_SIZE := 480.0


func _ready() -> void:
	_add_environment()
	_add_sun()
	_add_ground()
	_add_scale_markers()


func _add_environment() -> void:
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.30, 0.40, 0.58)
	sky_material.sky_horizon_color = Color(0.72, 0.76, 0.82)
	sky_material.ground_horizon_color = Color(0.62, 0.66, 0.70)
	sky_material.ground_bottom_color = Color(0.25, 0.28, 0.30)
	var sky := Sky.new()
	sky.sky_material = sky_material

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.8
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.fog_enabled = true
	env.fog_light_color = Color(0.66, 0.72, 0.80)
	env.fog_density = 0.0025
	env.fog_sky_affect = 0.3
	env.glow_enabled = true
	env.glow_intensity = 0.4

	var world_env := WorldEnvironment.new()
	world_env.name = "Environment"
	world_env.environment = env
	add_child(world_env)


func _add_sun() -> void:
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-28.0, 40.0, 0.0)
	sun.light_color = Color(1.0, 0.90, 0.78)
	sun.light_energy = 1.2
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 300.0
	add_child(sun)


func _add_ground() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(GROUND_SIZE, GROUND_SIZE)
	var material := ShaderMaterial.new()
	material.shader = load("res://world/ground_grid.gdshader")
	plane.material = material
	var ground := MeshInstance3D.new()
	ground.name = "Ground"
	ground.mesh = plane
	add_child(ground)


func _add_scale_markers() -> void:
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.30, 0.30, 0.32)
	stone.roughness = 0.9
	var rng := RandomNumberGenerator.new()
	rng.seed = 865
	# Hearth ring, 2 m across.
	for i in 12:
		var a := TAU * i / 12.0
		var box := BoxMesh.new()
		box.size = Vector3(0.45, 0.3, 0.35)
		box.material = stone
		var m := MeshInstance3D.new()
		m.mesh = box
		m.position = Vector3(cos(a) * 1.0, 0.15, sin(a) * 1.0)
		m.rotation.y = -a + rng.randf_range(-0.2, 0.2)
		add_child(m)
	# A villager-sized post for scale.
	var body := CapsuleMesh.new()
	body.radius = 0.25
	body.height = 1.8
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = Color(0.45, 0.20, 0.16)
	body.material = cloth
	var person := MeshInstance3D.new()
	person.name = "ScalePerson"
	person.mesh = body
	person.position = Vector3(2.5, 0.9, 1.5)
	add_child(person)
	# Scattered boulders.
	for i in 40:
		var rock := SphereMesh.new()
		var r := rng.randf_range(0.4, 1.6)
		rock.radius = r
		rock.height = r * rng.randf_range(0.9, 1.4)
		rock.material = stone
		var m := MeshInstance3D.new()
		m.mesh = rock
		var dist := rng.randf_range(12.0, 150.0)
		var a := rng.randf() * TAU
		m.position = Vector3(cos(a) * dist, r * 0.25, sin(a) * dist)
		m.scale = Vector3(1.0, 0.6, rng.randf_range(0.8, 1.3))
		add_child(m)
