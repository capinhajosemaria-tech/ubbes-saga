class_name Atmosphere
extends Node3D
## Sky, sun and moon, fog and falling snow. Every frame it reads the game time and the weather
## and sets the light (SeasonLook does the maths) and the global shader values the ground,
## water and trees use (snow_amount, ice_amount, leaf_amount, grass_tint, leaf_tint, mist_color).
## "Frostpunk, but relaxed": cold blue light, warm low sun, nights dark blue but readable.

const DAY_TOP := Color(0.30, 0.45, 0.70)
const DAY_HORIZON := Color(0.70, 0.77, 0.85)
const WINTER_TOP := Color(0.40, 0.50, 0.64)
const WINTER_HORIZON := Color(0.78, 0.82, 0.87)
const DUSK_TOP := Color(0.20, 0.24, 0.42)
const DUSK_HORIZON := Color(0.88, 0.58, 0.40)
const NIGHT_TOP := Color(0.05, 0.07, 0.14)
const NIGHT_HORIZON := Color(0.15, 0.19, 0.28)

## Fog density per weather (exponential fog; the camera can be 170 m away, so keep it moderate).
const FOG := {"clear": 0.0016, "fog": 0.0075, "snow": 0.0045, "blizzard": 0.0095}
## How much the sun is dimmed by the weather.
const SUN_DIM := {"clear": 1.0, "fog": 0.55, "snow": 0.6, "blizzard": 0.35}

var env: Environment
var sun: DirectionalLight3D
var look: SeasonLook

var _sky: ProceduralSkyMaterial
var _snow: CPUParticles3D
var _blizzard: CPUParticles3D
var _fog_now := 0.0016
var _dim_now := 1.0
var _wind_now := 0.3


func setup(time_data: Dictionary, clock: GameClock) -> void:
	look = SeasonLook.new(time_data, clock)
	_sky = ProceduralSkyMaterial.new()
	_sky.sun_angle_max = 8.0
	_sky.sun_curve = 0.2
	var sky := Sky.new()
	sky.sky_material = _sky
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.1
	env.fog_enabled = true
	env.fog_sky_affect = 0.6
	env.fog_aerial_perspective = 0.35
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_hdr_threshold = 1.1
	env.ssao_enabled = true
	env.ssao_radius = 1.5
	env.ssao_intensity = 1.2
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 0.95
	var we := WorldEnvironment.new()
	we.name = "Environment"
	we.environment = env
	add_child(we)

	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.shadow_enabled = true
	sun.shadow_blur = 1.5
	sun.shadow_normal_bias = 1.5
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 220.0
	add_child(sun)

	_snow = _make_snow(2600, 0.14, Vector3(0.6, -3.2, 0.3))
	_blizzard = _make_snow(6000, 0.2, Vector3(9.0, -5.0, 3.0))
	add_child(_snow)
	add_child(_blizzard)


func _make_snow(amount: int, size: float, gravity: Vector3) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = 14.0
	p.preprocess = 14.0
	p.emitting = false
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(40, 1, 40)
	p.direction = Vector3(0, -1, 0)
	p.spread = 12.0
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 1.5
	p.gravity = gravity
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_color = Color(0.92, 0.95, 1.0, 0.85)
	var g := GradientTexture2D.new()
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 1))
	grad.set_color(1, Color(1, 1, 1, 0))
	g.gradient = grad
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	g.width = 32
	g.height = 32
	m.albedo_texture = g
	q.material = m
	p.mesh = q
	return p


## Called every frame with the game time (hours, with fraction), today's weather and where the
## camera looks (centre on the ground and distance) so the snowfall surrounds the view.
func update(time_hours: float, weather: String, focus: Vector3, cam_distance: float, delta: float) -> void:
	var day := look.year_day(time_hours)
	var s := look.sun(time_hours)
	var ground := look.ground_state(time_hours)
	var snow_cover: float = ground["snow"]
	var winter := clampf(snow_cover * 1.3, 0.0, 1.0)
	var cols := look.colors(day)

	# Weather blends in over a few seconds.
	var k := 1.0 - exp(-delta * 0.8)
	_fog_now = lerpf(_fog_now, float(FOG.get(weather, 0.0016)), k)
	_dim_now = lerpf(_dim_now, float(SUN_DIM.get(weather, 1.0)), k)
	_wind_now = lerpf(_wind_now, {"clear": 0.35, "fog": 0.15, "snow": 0.6, "blizzard": 1.6}.get(weather, 0.3), k)

	var elev: float = s["elevation_deg"]
	var daylight: float = s["day"]
	var dusk := clampf(1.0 - absf(elev) / 14.0, 0.0, 1.0)
	var top := DAY_TOP.lerp(WINTER_TOP, winter)
	var hor := DAY_HORIZON.lerp(WINTER_HORIZON, winter)
	top = top.lerp(DUSK_TOP, dusk * 0.6)
	hor = hor.lerp(DUSK_HORIZON, dusk * 0.55 * (1.0 - winter * 0.4))
	top = NIGHT_TOP.lerp(top, daylight)
	hor = NIGHT_HORIZON.lerp(hor, daylight)
	# Overcast weather greys the sky.
	var grey := 1.0 - _dim_now
	var grey_col := Color(0.55, 0.58, 0.62) * (0.25 + 0.75 * daylight)
	top = top.lerp(grey_col, grey * 0.8)
	hor = hor.lerp(grey_col * 1.1, grey * 0.8)
	_sky.sky_top_color = top
	_sky.sky_horizon_color = hor
	_sky.ground_horizon_color = hor * 0.85
	_sky.ground_bottom_color = hor * 0.35

	# Sun by day, moon by night.
	var light_dir: Vector3
	if elev > -1.0:
		light_dir = s["dir"]
		var warm := clampf(elev / 25.0, 0.0, 1.0)
		sun.light_color = Color(1.0, 0.58, 0.36).lerp(Color(1.0, 0.94, 0.84), warm)
		sun.light_energy = (0.35 + 1.4 * warm) * daylight * _dim_now
	else:
		light_dir = look.moon_dir(time_hours)
		sun.light_color = Color(0.64, 0.72, 0.95)
		sun.light_energy = 0.38 * (1.0 - daylight) * (0.5 + 0.5 * _dim_now)
	sun.global_transform = Transform3D(Basis.looking_at(-light_dir, Vector3.UP if absf(light_dir.y) < 0.99 else Vector3.BACK), Vector3.ZERO)
	sun.directional_shadow_max_distance = clampf(cam_distance * 2.6, 70.0, 260.0)

	env.ambient_light_energy = lerpf(0.75, 0.95, daylight) * lerpf(1.0, 1.15, grey)
	env.fog_light_color = hor.lerp(top, 0.25)
	env.fog_density = _fog_now
	env.tonemap_exposure = lerpf(1.6, 1.05, daylight)

	RenderingServer.global_shader_parameter_set("snow_amount", snow_cover)
	RenderingServer.global_shader_parameter_set("ice_amount", ground["ice"])
	RenderingServer.global_shader_parameter_set("leaf_amount", ground["leaves"])
	RenderingServer.global_shader_parameter_set("grass_tint", cols[0])
	RenderingServer.global_shader_parameter_set("leaf_tint", cols[1])
	RenderingServer.global_shader_parameter_set("mist_color", env.fog_light_color.lerp(Color(0.75, 0.78, 0.82) * (0.3 + 0.7 * daylight), 0.4))
	RenderingServer.global_shader_parameter_set("wind_strength", _wind_now)

	# Snowfall around what the camera looks at.
	var ext := clampf(cam_distance * 0.9, 25.0, 120.0)
	var size_k := clampf(cam_distance / 40.0, 0.8, 3.0)
	for p: CPUParticles3D in [_snow, _blizzard]:
		p.global_position = focus + Vector3(0, clampf(cam_distance * 0.6, 14.0, 60.0), 0)
		p.emission_box_extents = Vector3(ext, 1.0, ext)
		p.scale_amount_min = size_k
		p.scale_amount_max = size_k * 1.5
	_snow.emitting = weather == "snow" or weather == "blizzard"
	_blizzard.emitting = weather == "blizzard"
