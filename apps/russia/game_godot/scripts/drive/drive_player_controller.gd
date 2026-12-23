class_name PlayerController
extends Node3D

signal hp_changed(hp: int, max_hp: int)
signal tier_changed(tier: int, car_name: String, evolved: bool)
signal buff_activated(kind: String, duration: float)
signal debuff_activated(kind: String, duration: float)
signal player_died()
signal jump_started()
signal jump_landed()
signal stunt_started(stunt_id: String, title_ru: String, bonus: int)
signal stunt_landed(was_stunt: bool)
signal turbo_activated(duration: float)
signal turbo_ready()
signal brake_changed(active: bool)
signal drive_level_changed(level: int, title: String, mult: float)
signal skid_started()

const MAX_HP := 3
const BASE_SPEED_START := 24.0
const BASE_SPEED_MAX := 43.0
const NITRO_BONUS_SPEED := 15.0
const JUMP_VY := 13.8
const GRAVITY := 28.0
const STOP_RED := Color("#FF2416")
const TAIL_RED := Color("#7F1D1D")

var max_hp := MAX_HP
var hp := MAX_HP
var car_tier := 0
var peak_tier := 0
var drive_level := 1
var peak_drive_level := 1
var debug_start_tier := -1
var god_mode := false
var vice_city_boost := false
var express_branch_active := false
var lane := 1
var speed := BASE_SPEED_START
var distance_m := 0.0
var is_driving := false
var is_dead := false

# Vertical jump physics
var pos_y := 0.0
var vel_y := 0.0
var is_airborne := false

# Visual & state nodes
var body_pivot: Node3D
var car_model: Node3D
var wheels: Array[Node3D] = []
var _front_axles: Array[Node3D] = []
var _wheel_radius := 0.32
var _ground_fx: Node3D
var _contact: MeshInstance3D
var _light_strength := 0.0
var _body_shader: ShaderMaterial
var shield_dome: MeshInstance3D
var shield_rim: MeshInstance3D
var _shield_base_scale := Vector3.ONE
var magnet_rig: Node3D
var magnet_ring: MeshInstance3D
var _magnet_field_mat: ShaderMaterial
var _magnet_orb_a: MeshInstance3D
var _magnet_orb_b: MeshInstance3D
var nitro_flames: Node3D
var _nitro_left: Node3D
var _nitro_right: Node3D
var _nitro_plume_mat: ShaderMaterial
var _nitro_core_mat: ShaderMaterial
var _nitro_nozzle_mat: StandardMaterial3D
var _nitro_ground_glow: MeshInstance3D
var _nitro_ground_mat: StandardMaterial3D
var _nitro_turbo_mix := 0.0
var _nitro_streak_t := 0.0
var _nitro_streaks: Array[Dictionary] = []
var evolve_ring: MeshInstance3D
var headlight_beams: Node3D
var fever_glow: MeshInstance3D
var _stop_material := Glow.lamp_material(STOP_RED, TAIL_RED, true)
var _stop_glow_material := ShaderMaterial.new()
var _stop_glows: Array[MeshInstance3D] = []
var _lane_guide_node: MeshInstance3D
var _lane_guide_mat: StandardMaterial3D

# Timers for buffs / debuffs
var nitro_time := 0.0
var shield_time := 0.0
var magnet_time := 0.0
var invuln_time := 0.0
var invert_time := 0.0
var flat_tire_time := 0.0
var fog_debuff_time := 0.0
var traffic_surge_time := 0.0
var skid_time := 0.0
var skid_is_ice := false
var skid_dir := 1.0
var brake_time := 0.0
var brake_held := false
var _was_braking := false
var turbo_charge := 0.0
var _turbo_ready_emitted := false
var turbo_time := 0.0
var _near_miss_kick_t := 0.0
var _magnet_spark_t := 0.0
var fever_active := false
var question_focus_active := false

var _flat_vfx_root: Node3D
var _wave_ring: MeshInstance3D
var _wave_t := 0.0
var _wave_mat: StandardMaterial3D
var _upgrade_surge_t := 0.0
var _stunt_active := ""
var _stunt_t := 0.0
var _stunt_dur := 1.05
var _spark_pool: Array[Dictionary] = []
var _smoke_pool: Array[Dictionary] = []
var _splash_pool: Array[Dictionary] = []
var _detached_tires: Array[Dictionary] = []
var _spark_spawn_t := 0.0
var _smoke_spawn_t := 0.0
var _flat_tug_done := false
var _shield_mat: ShaderMaterial
var _rng := RandomNumberGenerator.new()

var _skin_color := Color("#0574F8")
var _skin_leopard := false
var _roll := 0.0
var _pitch := 0.0
var _yaw := 0.0
var _bob_clock := 0.0
var _evolve_anim := 0.0
var _landing_squash := 0.0
var _wheel_angle := 0.0
var _swipe_start := Vector2.ZERO
var _swiping := false
var _active_touch_id := -1


func _ready() -> void:
	_rng.randomize()
	body_pivot = Node3D.new()
	body_pivot.name = "BodyPivot"
	add_child(body_pivot)

	_build_vfx_nodes()
	_build_flat_tire_vfx()
	apply_skin(SaveData.get_active_skin())
	set_tier(SaveData.selected_car_tier, false)


func _build_vfx_nodes() -> void:
	_stop_glow_material.shader = preload("res://shaders/drive/stop_glow.gdshader")

	# Shield Dome (hi-tech fitted hexagonal ellipsoid + crisp base perimeter ring)
	shield_dome = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 28
	sm.rings = 18
	shield_dome.mesh = sm
	_shield_mat = ShaderMaterial.new()
	_shield_mat.shader = load("res://shaders/drive/shield_dome.gdshader")
	_shield_mat.set_shader_parameter("shield_color", Color("#0574F8"))
	shield_dome.material_override = _shield_mat
	shield_dome.position = Vector3(0.0, 0.72, 0.0)
	shield_dome.visible = false
	body_pivot.add_child(shield_dome)

	shield_rim = MeshInstance3D.new()
	var srm := TorusMesh.new()
	srm.inner_radius = 0.96
	srm.outer_radius = 1.00
	shield_rim.mesh = srm
	var sr_mat := StandardMaterial3D.new()
	sr_mat.albedo_color = Color(0.20, 0.72, 1.0, 0.72)
	sr_mat.emission_enabled = true
	sr_mat.emission = Color("#38B6FF")
	sr_mat.emission_energy_multiplier = 2.0
	sr_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sr_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	sr_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shield_rim.material_override = sr_mat
	shield_rim.position = Vector3(0.0, 0.10, 0.0)
	shield_rim.visible = false
	body_pivot.add_child(shield_rim)

	# Magnet Rig (electromagnetic ground field shader + razor-thin counter-rotating orbital rings)
	magnet_rig = Node3D.new()
	magnet_rig.name = "MagnetRig"
	magnet_rig.visible = false
	body_pivot.add_child(magnet_rig)

	var mf_disc := MeshInstance3D.new()
	var mpm := PlaneMesh.new()
	mpm.size = Vector2(6.6, 6.6)
	mf_disc.mesh = mpm
	_magnet_field_mat = ShaderMaterial.new()
	_magnet_field_mat.shader = load("res://shaders/drive/magnet_field.gdshader")
	mf_disc.material_override = _magnet_field_mat
	mf_disc.position = Vector3(0.0, 0.08, 0.0)
	mf_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	magnet_rig.add_child(mf_disc)

	var orb_blue_mat := StandardMaterial3D.new()
	orb_blue_mat.albedo_color = Color(0.02, 0.45, 0.97, 0.85)
	orb_blue_mat.emission_enabled = true
	orb_blue_mat.emission = GameConfig.ACCENT
	orb_blue_mat.emission_energy_multiplier = 2.2
	orb_blue_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	orb_blue_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	orb_blue_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var orb_gold_mat := StandardMaterial3D.new()
	orb_gold_mat.albedo_color = Color(1.0, 0.65, 0.24, 0.85)
	orb_gold_mat.emission_enabled = true
	orb_gold_mat.emission = GameConfig.GOLD
	orb_gold_mat.emission_energy_multiplier = 2.4
	orb_gold_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	orb_gold_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	orb_gold_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var thin_tm := TorusMesh.new()
	thin_tm.inner_radius = 1.62
	thin_tm.outer_radius = 1.67
	thin_tm.rings = 32
	thin_tm.ring_segments = 8

	_magnet_orb_a = MeshInstance3D.new()
	_magnet_orb_a.mesh = thin_tm
	_magnet_orb_a.material_override = orb_blue_mat
	_magnet_orb_a.position = Vector3(0.0, 0.82, 0.0)
	_magnet_orb_a.rotation_degrees = Vector3(18.0, 0.0, 14.0)
	_magnet_orb_a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	magnet_rig.add_child(_magnet_orb_a)

	_magnet_orb_b = MeshInstance3D.new()
	_magnet_orb_b.mesh = thin_tm
	_magnet_orb_b.material_override = orb_gold_mat
	_magnet_orb_b.position = Vector3(0.0, 0.82, 0.0)
	_magnet_orb_b.rotation_degrees = Vector3(-18.0, 0.0, -14.0)
	_magnet_orb_b.scale = Vector3(1.12, 1.0, 1.12)
	_magnet_orb_b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	magnet_rig.add_child(_magnet_orb_b)

	magnet_ring = _magnet_orb_a

	# Fever underglow ring
	fever_glow = MeshInstance3D.new()
	var fm := PlaneMesh.new()
	fm.size = Vector2(3.1, 5.4)
	fever_glow.mesh = fm
	var f_mat := StandardMaterial3D.new()
	f_mat.albedo_color = Color(0.02, 0.45, 0.97, 0.30)
	f_mat.emission_enabled = true
	f_mat.emission = GameConfig.ACCENT
	f_mat.emission_energy_multiplier = 2.2
	f_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	f_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fever_glow.material_override = f_mat
	fever_glow.position = Vector3(0.0, 0.05, 0.0)
	fever_glow.visible = false
	add_child(fever_glow)

	# Evolution pulse ring (sleek thin glowing halo!)
	evolve_ring = MeshInstance3D.new()
	var em := TorusMesh.new()
	em.inner_radius = 1.28
	em.outer_radius = 1.42
	evolve_ring.mesh = em
	var e_mat := StandardMaterial3D.new()
	e_mat.albedo_color = Color(0.02, 0.45, 0.97, 0.78)
	e_mat.emission_enabled = true
	e_mat.emission = GameConfig.ACCENT
	e_mat.emission_energy_multiplier = 2.4
	e_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	e_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	e_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	evolve_ring.material_override = e_mat
	evolve_ring.position = Vector3(0.0, 0.3, 0.0)
	evolve_ring.visible = false
	body_pivot.add_child(evolve_ring)

	# Modern animated Plasma Afterburner dual exhaust system (Nitro cyan-violet / Turbo molten-gold!)
	nitro_flames = Node3D.new()
	nitro_flames.position = Vector3(0.0, 0.34, -2.02)

	var plume_shader := Shader.new()
	plume_shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
uniform float turbo_mix : hint_range(0.0, 1.0) = 0.0;
uniform float intensity : hint_range(0.0, 2.0) = 1.0;
void fragment() {
	// CylinderMesh rotated -90° around X puts UV.y=1 at the nozzle (+Z) and UV.y=0 at the far tip (-Z).
	float t = clamp(1.0 - UV.y, 0.0, 1.0);
	float entry = smoothstep(0.0, 0.05, t);
	float tail = pow(clamp(1.0 - t, 0.0, 1.0), 1.15);
	float fres = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.0);
	float ripple = 0.84 + 0.16 * sin(t * 18.0 - TIME * 46.0 + UV.x * 12.566);
	float ripple2 = 0.88 + 0.12 * sin(t * 32.0 - TIME * 62.0 - UV.x * 6.283);
	float diamonds = pow(0.5 + 0.5 * cos(t * 22.0 - TIME * 22.0), 4.5) * pow(1.0 - t, 0.9) * 0.95;
	vec3 nitro_col = mix(vec3(0.92, 1.0, 1.0), vec3(0.0, 0.88, 1.0), smoothstep(0.05, 0.28, t));
	nitro_col = mix(nitro_col, vec3(0.42, 0.20, 1.0), smoothstep(0.42, 0.90, t));
	vec3 turbo_col = mix(vec3(1.0, 0.97, 0.80), vec3(1.0, 0.65, 0.06), smoothstep(0.05, 0.28, t));
	turbo_col = mix(turbo_col, vec3(1.0, 0.28, 0.06), smoothstep(0.48, 0.92, t));
	vec3 col = mix(nitro_col, turbo_col, turbo_mix);
	float alpha = entry * tail * (fres * 0.82 + 0.18) * ripple * ripple2 + diamonds * entry * (fres * 0.75 + 0.25) * 0.65;
	ALBEDO = col * (1.85 + diamonds * 1.25) * intensity;
	ALPHA = clamp(alpha * 1.12 * intensity, 0.0, 1.0);
}
"""
	_nitro_plume_mat = ShaderMaterial.new()
	_nitro_plume_mat.shader = plume_shader
	_nitro_plume_mat.set_shader_parameter("turbo_mix", 0.0)
	_nitro_plume_mat.set_shader_parameter("intensity", 1.20)

	_nitro_core_mat = ShaderMaterial.new()
	_nitro_core_mat.shader = plume_shader
	_nitro_core_mat.set_shader_parameter("turbo_mix", 0.0)
	_nitro_core_mat.set_shader_parameter("intensity", 1.50)

	_nitro_nozzle_mat = StandardMaterial3D.new()
	_nitro_nozzle_mat.albedo_color = Color(0.92, 0.98, 1.0, 0.92)
	_nitro_nozzle_mat.emission_enabled = true
	_nitro_nozzle_mat.emission = Color("#00E5FF")
	_nitro_nozzle_mat.emission_energy_multiplier = 3.2
	_nitro_nozzle_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_nitro_nozzle_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_nitro_nozzle_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_nitro_nozzle_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	var tube_out := CylinderMesh.new()
	tube_out.cap_top = false
	tube_out.cap_bottom = false
	tube_out.top_radius = 0.06
	tube_out.bottom_radius = 0.25
	tube_out.height = 2.40
	tube_out.radial_segments = 16
	tube_out.rings = 8

	var tube_in := CylinderMesh.new()
	tube_in.cap_top = false
	tube_in.cap_bottom = false
	tube_in.top_radius = 0.03
	tube_in.bottom_radius = 0.13
	tube_in.height = 1.45
	tube_in.radial_segments = 12
	tube_in.rings = 6

	var nozzle_m := SphereMesh.new()
	nozzle_m.radius = 0.11
	nozzle_m.height = 0.22
	nozzle_m.radial_segments = 10
	nozzle_m.rings = 6

	for side_idx in 2:
		var sx: float = -0.40 if side_idx == 0 else 0.40
		var mount := Node3D.new()
		mount.position = Vector3(sx, 0.0, 0.0)
		var noz := MeshInstance3D.new()
		noz.mesh = nozzle_m
		noz.material_override = _nitro_nozzle_mat
		noz.scale = Vector3(1.12, 0.85, 0.50)
		noz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mount.add_child(noz)
		var fo := MeshInstance3D.new()
		fo.mesh = tube_out
		fo.material_override = _nitro_plume_mat
		fo.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		fo.position = Vector3(0.0, 0.0, -1.18)
		fo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mount.add_child(fo)
		var fi := MeshInstance3D.new()
		fi.mesh = tube_in
		fi.material_override = _nitro_core_mat
		fi.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		fi.position = Vector3(0.0, 0.0, -0.72)
		fi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mount.add_child(fi)
		nitro_flames.add_child(mount)
		if side_idx == 0:
			_nitro_left = mount
		else:
			_nitro_right = mount

	# These effects belong to the road, not the flipping/squashing chassis.
	_ground_fx = Node3D.new()
	add_child(_ground_fx)
	# Soft radial ground reflection cast onto asphalt behind the exhausts
	_nitro_ground_glow = MeshInstance3D.new()
	var ngm := PlaneMesh.new()
	ngm.size = Vector2(2.6, 5.2)
	_nitro_ground_glow.mesh = ngm
	var ng_grad := Gradient.new()
	ng_grad.colors = PackedColorArray([Color(1.0, 1.0, 1.0, 0.42), Color(1.0, 1.0, 1.0, 0.0)])
	var ng_tex := GradientTexture2D.new()
	ng_tex.gradient = ng_grad
	ng_tex.fill = GradientTexture2D.FILL_RADIAL
	ng_tex.fill_from = Vector2(0.5, 0.5)
	ng_tex.fill_to = Vector2(0.5, 0.0)
	_nitro_ground_mat = StandardMaterial3D.new()
	_nitro_ground_mat.albedo_color = Color("#00D4FF")
	_nitro_ground_mat.albedo_texture = ng_tex
	_nitro_ground_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_nitro_ground_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_nitro_ground_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_nitro_ground_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_nitro_ground_glow.material_override = _nitro_ground_mat
	_nitro_ground_glow.visible = false
	_nitro_ground_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ground_fx.add_child(_nitro_ground_glow)

	nitro_flames.visible = false
	body_pivot.add_child(nitro_flames)

	# Parking's dipped headlights, without extra shadow maps on mobile.
	headlight_beams = Node3D.new()
	headlight_beams.name = "DippedLights"
	for side: float in [-1.0, 1.0]:
		var light := SpotLight3D.new()
		light.position.x = side * 0.64
		light.basis = Basis.looking_at(Vector3(side * 0.035, -0.14, 1.0).normalized())
		light.light_color = ParkingLighting.HEAD_COLOUR
		light.spot_range = 21.0
		light.spot_angle = 19.0
		light.spot_angle_attenuation = 1.6
		light.spot_attenuation = 0.5
		light.shadow_enabled = false
		headlight_beams.add_child(light)
	headlight_beams.visible = false
	body_pivot.add_child(headlight_beams)

	# Expanding ground shockwave ring on jump / stunt landing
	_wave_ring = MeshInstance3D.new()
	_wave_ring.top_level = true
	var wt := TorusMesh.new()
	wt.inner_radius = 1.15
	wt.outer_radius = 1.48
	_wave_ring.mesh = wt
	_wave_mat = StandardMaterial3D.new()
	_wave_mat.albedo_color = Color(GameConfig.GOLD.r, GameConfig.GOLD.g, GameConfig.GOLD.b, 0.85)
	_wave_mat.emission_enabled = true
	_wave_mat.emission = GameConfig.GOLD
	_wave_mat.emission_energy_multiplier = 2.8
	_wave_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_wave_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_wave_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_wave_ring.material_override = _wave_mat
	_wave_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wave_ring.visible = false
	add_child(_wave_ring)

	# Forward 3D lane highlight strip for PDD question gates & forks
	_lane_guide_node = MeshInstance3D.new()
	_lane_guide_node.name = "LaneGuideStrip"
	var lgm := PlaneMesh.new()
	lgm.size = Vector2(2.35, 11.5)
	_lane_guide_node.mesh = lgm
	_lane_guide_mat = StandardMaterial3D.new()
	_lane_guide_mat.albedo_color = Color(0.02, 0.45, 0.97, 0.26)
	_lane_guide_mat.emission_enabled = true
	_lane_guide_mat.emission = GameConfig.ACCENT
	_lane_guide_mat.emission_energy_multiplier = 1.6
	_lane_guide_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_lane_guide_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_lane_guide_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_lane_guide_node.material_override = _lane_guide_mat
	_lane_guide_node.position = Vector3(0.0, 0.06, 8.2)
	_lane_guide_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lane_guide_node.visible = false
	add_child(_lane_guide_node)


func _build_flat_tire_vfx() -> void:
	_flat_vfx_root = Node3D.new()
	_flat_vfx_root.name = "FlatTireVFX"
	_flat_vfx_root.top_level = true
	add_child(_flat_vfx_root)

	# Sleek velocity-aligned additive fiery sparks (replaces blocky yellow sticks!)
	var sp_mesh := QuadMesh.new()
	sp_mesh.size = Vector2(0.46, 0.11)
	var sp_mat := ShaderMaterial.new()
	sp_mat.shader = load("res://shaders/drive/spark_streak.gdshader")
	for i in 36:
		var mi := MeshInstance3D.new()
		mi.mesh = sp_mesh
		mi.material_override = sp_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		_flat_vfx_root.add_child(mi)
		_spark_pool.append({"node": mi, "vel": Vector3.ZERO, "life": 0.0, "max_life": 0.35})

	# Soft volumetric billboard tire smoke (replaces flat opaque spheres!)
	var sm_mesh := QuadMesh.new()
	sm_mesh.size = Vector2(1.15, 1.15)
	var sm_shader := load("res://shaders/drive/smoke_puff.gdshader")
	for i in 26:
		var mi := MeshInstance3D.new()
		mi.mesh = sm_mesh
		var sm_mat := ShaderMaterial.new()
		sm_mat.shader = sm_shader
		sm_mat.set_shader_parameter("puff_color", Color(0.50, 0.52, 0.56, 0.62))
		mi.material_override = sm_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		_flat_vfx_root.add_child(mi)
		_smoke_pool.append({"node": mi, "mat": sm_mat, "vel": Vector3.ZERO, "life": 0.0, "max_life": 0.9})

	# Water splash / winter ice spray droplets shooting from front tires on puddle/ice hit!
	var spm := SphereMesh.new()
	spm.radius = 0.14
	spm.height = 0.28
	spm.radial_segments = 6
	spm.rings = 4
	for i in 24:
		var mi := MeshInstance3D.new()
		mi.mesh = spm
		var wmat := StandardMaterial3D.new()
		wmat.albedo_color = Color(0.75, 0.90, 1.0, 0.85)
		wmat.emission_enabled = true
		wmat.emission = Color("#A8DAFF")
		wmat.emission_energy_multiplier = 0.65
		wmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		wmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mi.material_override = wmat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		_flat_vfx_root.add_child(mi)
		_splash_pool.append({"node": mi, "mat": wmat, "vel": Vector3.ZERO, "life": 0.0, "max_life": 0.6})

	# 18 kinetic plasma streak particles ejected from dual exhausts during Nitro / Turbo
	var nst_m := BoxMesh.new()
	nst_m.size = Vector3(0.045, 0.045, 0.68)
	for i in 18:
		var mi := MeshInstance3D.new()
		mi.mesh = nst_m
		var stmat := StandardMaterial3D.new()
		stmat.albedo_color = Color(0.2, 0.9, 1.0, 0.85)
		stmat.emission_enabled = true
		stmat.emission = Color("#00E5FF")
		stmat.emission_energy_multiplier = 3.2
		stmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		stmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		stmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		stmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		mi.material_override = stmat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		_flat_vfx_root.add_child(mi)
		_nitro_streaks.append({"node": mi, "mat": stmat, "vel": Vector3.ZERO, "life": 0.0, "max_life": 0.28})


func _spawn_detached_tire() -> void:
	if _flat_vfx_root == null or not _flat_vfx_root.is_inside_tree():
		return
	var tire := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.24
	tm.outer_radius = 0.44
	tm.rings = 14
	tm.ring_segments = 8
	tire.mesh = tm
	var tmat := StandardMaterial3D.new()
	tmat.albedo_color = Color("#1A1C20")
	tmat.roughness = 0.9
	tire.material_override = tmat
	var dims := get_half_dims()
	_flat_vfx_root.add_child(tire)
	tire.global_position = global_position + Vector3(-dims.x - 0.1, 0.38, -dims.y * 0.55)
	_detached_tires.append({
		"node": tire,
		"vel": Vector3(-5.2, 7.6, speed * 0.35),
		"spin": Vector3(11.0, 7.0, 14.0),
		"life": 2.4,
	})


func reset_run() -> void:
	lane = 1
	var start_tier := debug_start_tier if debug_start_tier >= 0 else SaveData.selected_car_tier
	var init_stats := GameConfig.get_car_stats(start_tier)
	max_hp = MAX_HP + int(init_stats.get("extra_hp", 0))
	hp = max_hp
	drive_level = 1
	peak_drive_level = 1
	speed = float(init_stats.base_speed) * (1.0 + 0.025 * float(SaveData.get_tuning_level("engine")))
	distance_m = 0.0
	pos_y = 0.0
	vel_y = 0.0
	is_airborne = false
	is_dead = false
	is_driving = true
	vice_city_boost = false
	express_branch_active = false
	_upgrade_surge_t = 0.0
	_stunt_active = ""
	_stunt_t = 0.0
	_wave_t = 0.0
	if _wave_ring != null:
		_wave_ring.visible = false
	if _lane_guide_node != null:
		_lane_guide_node.visible = false
	nitro_time = 0.0
	shield_time = 0.0
	magnet_time = 0.0
	invuln_time = 0.0
	invert_time = 0.0
	flat_tire_time = 0.0
	fog_debuff_time = 0.0
	traffic_surge_time = 0.0
	skid_time = 0.0
	skid_is_ice = false
	fever_active = false
	question_focus_active = false
	brake_time = 0.0
	brake_held = false
	_was_braking = false
	turbo_charge = 0.0
	_turbo_ready_emitted = false
	turbo_time = 0.0
	_near_miss_kick_t = 0.0
	_flat_tug_done = false
	fever_active = false
	for sp: Dictionary in _spark_pool:
		sp.life = 0.0
		(sp.node as MeshInstance3D).visible = false
	for sm: Dictionary in _smoke_pool:
		sm.life = 0.0
		(sm.node as MeshInstance3D).visible = false
	for wl: Dictionary in _splash_pool:
		wl.life = 0.0
		(wl.node as MeshInstance3D).visible = false
	for dt: Dictionary in _detached_tires:
		if is_instance_valid(dt.get("node")):
			(dt.node as Node3D).queue_free()
	_detached_tires.clear()
	_roll = 0.0
	_pitch = 0.0
	_yaw = 0.0
	_evolve_anim = 0.0
	_landing_squash = 0.0
	_ground_fx.transform = Transform3D.IDENTITY
	set_headlights(0.0)
	_nitro_ground_glow.visible = false
	peak_tier = start_tier
	position = Vector3(GameConfig.lane_x(lane), 0.0, 0.0)
	body_pivot.position = Vector3.ZERO
	body_pivot.rotation = Vector3.ZERO
	body_pivot.scale = Vector3.ONE
	body_pivot.visible = true
	apply_skin(SaveData.get_active_skin())
	set_tier(start_tier, false)
	if bool(init_stats.get("start_shield", false)):
		shield_time = 10.0 * get_buff_duration_mult()
	hp_changed.emit(hp, max_hp)


func set_headlights(strength: float) -> void:
	if is_equal_approx(_light_strength, strength):
		return
	_light_strength = strength
	_update_headlights()
	_set_stop_lamps(is_driving and is_braking())


func _update_headlights() -> void:
	headlight_beams.visible = _light_strength > 0.01
	for light: SpotLight3D in headlight_beams.get_children():
		light.light_energy = _light_strength * 6.0
	if _body_shader != null:
		_body_shader.set_shader_parameter("headlamps_on", headlight_beams.visible)


func apply_skin(skin: Dictionary) -> void:
	_skin_color = Color(String(skin.get("color", "#0574F8")))
	_skin_leopard = bool(skin.get("leopard", false))
	if car_model != null:
		ModelFactory.repaint_vehicle(car_model, _skin_color, _skin_leopard)


func _mount_stop_lamps() -> void:
	_stop_glows.clear()
	var lenses := car_model.find_children("brake_*", "MeshInstance3D", true, false)
	for lens: MeshInstance3D in lenses:
		var bounds := lens.get_aabb()
		# Cyber has a single full-width lens. Keep its centre dim and light both ends.
		var split := lenses.size() == 1 and bounds.size.x > 1.0
		if not split:
			lens.set_surface_override_material(0, _stop_material)
		var quad := QuadMesh.new()
		var width := bounds.size.x * 0.2 if split else bounds.size.x
		quad.size = Vector2(width, bounds.size.y) + Vector2.ONE
		quad.material = _stop_glow_material
		for side in [-1, 1] if split else [0]:
			var glow := MeshInstance3D.new()
			glow.mesh = quad
			glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			glow.rotation.y = PI
			glow.position = bounds.get_center()
			glow.position.x += side * (bounds.size.x - width) * 0.5
			glow.position.z = bounds.position.z - 0.012
			lens.add_child(glow)
			_stop_glows.append(glow)
	_set_stop_lamps(is_driving and is_braking())


func _set_stop_lamps(lit: bool) -> void:
	_stop_material.albedo_color = STOP_RED if lit else TAIL_RED.lerp(Color("#DD3023"), _light_strength)
	_stop_material.emission_enabled = lit
	var glow_strength := 1.0 if lit else 0.3 * _light_strength
	_stop_glow_material.set_shader_parameter("strength", glow_strength)
	for glow in _stop_glows:
		glow.visible = glow_strength > 0.01


func set_tier(new_tier: int, animate: bool = true) -> void:
	var clamped := clampi(new_tier, 0, GameConfig.CAR_TIERS.size() - 1)
	var evolved := clamped > car_tier
	car_tier = clamped
	if car_tier > peak_tier:
		peak_tier = car_tier

	if car_model != null:
		car_model.queue_free()
		car_model = null
	wheels.clear()
	_front_axles.clear()
	if _contact != null:
		_contact.queue_free()

	var car_id := GameConfig.get_car_id(car_tier)
	car_model = ModelFactory.build_player_car(car_id, _skin_color, _skin_leopard)
	body_pivot.add_child(car_model)

	_contact = car_model.get_node("ContactShadow")
	_contact.reparent(_ground_fx, false)
	# As in Live City, pivot only the front axles and spin each wheel root
	# exactly once. Cyber also has three separate child meshes per wheel.
	for axle: Node3D in car_model.find_children("axle_*", "Node3D", true, false):
		if axle.name.begins_with("axle_front_"):
			_front_axles.append(axle)
		var wheel := axle.find_child("wheel_*", false, false) as Node3D
		if wheel != null:
			wheels.append(wheel)
			_wheel_radius = maxf(axle.position.y, 0.1)
	var body := car_model.find_child("body", true, false) as MeshInstance3D
	_body_shader = body.get_active_material(0) as ShaderMaterial if body != null else null

	var dims := GameConfig.get_car_dims(car_tier)
	var exhaust_sx := clampf(dims.x * 0.42, 0.34, 0.48)
	nitro_flames.position = Vector3(0.0, 0.34, -dims.y + 0.04)
	if _nitro_left != null:
		_nitro_left.position.x = -exhaust_sx
	if _nitro_right != null:
		_nitro_right.position.x = exhaust_sx
	_nitro_ground_glow.position = Vector3(0, 0.05, -dims.y - 2.06)
	headlight_beams.position = Vector3(0.0, 0.69, dims.y + 0.07)
	_update_headlights()
	_mount_stop_lamps()
	_shield_base_scale = Vector3(dims.x * 1.48, 1.02, dims.y * 1.24)
	if shield_dome != null:
		shield_dome.scale = _shield_base_scale
	if shield_rim != null:
		shield_rim.scale = Vector3(dims.x * 1.46, 1.0, dims.y * 1.20)

	if animate:
		_evolve_anim = 1.0
		if evolved:
			_upgrade_surge_t = 1.2
		evolve_ring.visible = true
		if is_inside_tree():
			spawn_spark_burst(global_position + Vector3(0.0, 0.9, 0.0), 14 if evolved else 8)
		var em := evolve_ring.material_override as StandardMaterial3D
		if em != null:
			var col := GameConfig.ACCENT if evolved else GameConfig.RED
			em.albedo_color = Color(col.r, col.g, col.b, 0.9)
			em.emission = col
		tier_changed.emit(car_tier, GameConfig.get_car_name(car_tier), evolved)


func upgrade_drive_level() -> bool:
	var increased := false
	if drive_level < GameConfig.DRIVE_LEVEL_MAX:
		drive_level += 1
		peak_drive_level = maxi(peak_drive_level, drive_level)
		increased = true
	_evolve_anim = 1.0
	_upgrade_surge_t = 1.1
	evolve_ring.visible = true
	var em := evolve_ring.material_override as StandardMaterial3D
	if em != null:
		em.albedo_color = Color(GameConfig.GOLD.r, GameConfig.GOLD.g, GameConfig.GOLD.b, 0.9)
		em.emission = GameConfig.GOLD
	if is_inside_tree():
		spawn_spark_burst(global_position + Vector3(0.0, 0.9, 0.0), 14)
	drive_level_changed.emit(drive_level, GameConfig.get_drive_level_title(drive_level), GameConfig.get_drive_level_mult(drive_level))
	return increased


func get_star_multiplier() -> float:
	var s := GameConfig.get_car_stats(car_tier)
	return float(s.get("star_mult", 1.0)) * (1.0 + 0.06 * float(SaveData.get_tuning_level("luck")))


func get_pdd_star_multiplier() -> float:
	var s := GameConfig.get_car_stats(car_tier)
	return float(s.get("pdd_star_mult", 1.0)) * (1.0 + 0.06 * float(SaveData.get_tuning_level("luck")))


func get_question_cruise_speed() -> float:
	var s := GameConfig.get_car_stats(car_tier)
	return clampf(float(s.base_speed) * 0.68, 25.0, 30.0)


func get_passive_magnet_radius() -> float:
	var s := GameConfig.get_car_stats(car_tier)
	var base_r := float(s.get("passive_magnet_r", 0.0))
	if vice_city_boost:
		return maxf(base_r, 16.0)
	return base_r


func get_buff_duration_mult() -> float:
	var s := GameConfig.get_car_stats(car_tier)
	return float(s.get("buff_dur_mult", 1.0)) * (1.0 + 0.12 * float(SaveData.get_tuning_level("luck")))


func set_lane_guide(_active: bool, _col: Color = GameConfig.ACCENT) -> void:
	## Intentionally disabled so no colored carpets clutter the asphalt under the car.
	if _lane_guide_node != null:
		_lane_guide_node.visible = false


func evolve_up() -> bool:
	if car_tier < GameConfig.CAR_TIERS.size() - 1:
		set_tier(car_tier + 1, true)
		return true
	_evolve_anim = 1.0
	evolve_ring.visible = true
	return false


func devolve_down() -> bool:
	if car_tier > 0:
		set_tier(car_tier - 1, true)
		return true
	return false


func get_half_dims() -> Vector2:
	return GameConfig.get_car_dims(car_tier)


func change_lane(dir: int, respect_invert: bool = true) -> void:
	if not is_driving or is_dead:
		return
	var step := dir
	if respect_invert and invert_time > 0.0:
		step = -dir
	var next_lane := clampi(lane + step, 0, GameConfig.LANE_COUNT - 1)
	if next_lane != lane:
		var prev_lane := lane
		lane = next_lane
		SoundFX.play_event("swipe", 1.05 if step > 0 else 0.95)
		if speed >= 29.0 and not is_airborne and is_inside_tree():
			var outer_side := -1.0 if next_lane > prev_lane else 1.0
			var d := get_half_dims()
			spawn_spark_burst(global_position + Vector3(outer_side * d.x * 0.9, 0.14, -d.y * 0.65), 6)


func handle_input_event(event: InputEvent) -> void:
	if not is_driving or is_dead:
		return
	if event is InputEventKey:
		if event.pressed and not event.echo:
			match event.physical_keycode:
				KEY_LEFT, KEY_A:
					change_lane(-1)
				KEY_RIGHT, KEY_D:
					change_lane(1)
				KEY_SPACE, KEY_W, KEY_UP:
					try_activate_turbo()
				KEY_S, KEY_DOWN:
					brake_held = true
					trigger_brake(0.45)
		elif not event.pressed:
			if event.physical_keycode in [KEY_S, KEY_DOWN]:
				brake_held = false
	elif event is InputEventScreenTouch:
		if event.pressed and _active_touch_id == -1:
			_active_touch_id = event.index
			_swipe_start = event.position
			_swiping = true
		elif not event.pressed and event.index == _active_touch_id:
			_swiping = false
			_active_touch_id = -1
	elif event is InputEventScreenDrag and _swiping and event.index == _active_touch_id:
		var d: Vector2 = event.position - _swipe_start
		if absf(d.x) >= 32.0 and absf(d.x) >= absf(d.y):
			change_lane(1 if d.x > 0.0 else -1)
			_swipe_start = event.position
		elif d.y <= -40.0 and absf(d.y) > absf(d.x):
			try_activate_turbo()
			_swipe_start = event.position
		elif d.y >= 40.0 and absf(d.y) > absf(d.x):
			trigger_brake(1.15)
			_swipe_start = event.position


func trigger_jump() -> void:
	if is_airborne:
		return
	is_airborne = true
	if nitro_time > 0.0 or turbo_time > 0.0 or vice_city_boost:
		vel_y = JUMP_VY * 1.24
		var pool := [
			["frontflip", "Сальто"],
			["barrel_roll", "Бочка"],
			["spin_360", "Разворот 360°"],
		]
		var pick: Array = pool[_rng.randi() % pool.size()]
		_stunt_active = String(pick[0])
		_stunt_t = 0.0
		_stunt_dur = 1.05
		SoundFX.play_event("stunt")
		stunt_started.emit(_stunt_active, String(pick[1]), 350)
	else:
		vel_y = JUMP_VY
		_stunt_active = ""
		SoundFX.play_event("jump")
	jump_started.emit()


func is_doing_stunt() -> bool:
	return is_airborne and not _stunt_active.is_empty()


func get_stunt_progress() -> float:
	if not is_doing_stunt():
		return 0.0
	return clampf(_stunt_t / maxf(0.1, _stunt_dur), 0.0, 1.0)


func grant_buff(kind: String) -> void:
	var dm := get_buff_duration_mult()
	match kind:
		"nitro_ram":
			nitro_time = maxf(nitro_time, 6.0 * dm)
			_trigger_ignition_pulse(Color("#00D4FF"))
			SoundFX.play_event("nitro")
			buff_activated.emit("nitro_ram", nitro_time)
		"shield":
			shield_time = maxf(shield_time, 12.0 * dm)
			SoundFX.play_event("shield_on")
			buff_activated.emit("shield", shield_time)
		"magnet":
			magnet_time = maxf(magnet_time, 10.0 * dm)
			SoundFX.play_event("correct", 1.25)
			buff_activated.emit("magnet", magnet_time)


func apply_debuff(kind: String) -> void:
	match kind:
		"glitch_invert":
			invert_time = 5.5
			SoundFX.play_event("glitch")
			debuff_activated.emit("glitch_invert", invert_time)
		"flat_tire":
			flat_tire_time = 5.5
			_flat_tug_done = false
			SoundFX.play_event("blowout")
			if is_inside_tree():
				_spawn_detached_tire()
			debuff_activated.emit("flat_tire", flat_tire_time)
		"heavy_fog":
			fog_debuff_time = 5.5
			SoundFX.play_event("thunder")
			debuff_activated.emit("heavy_fog", fog_debuff_time)
		"traffic_surge":
			traffic_surge_time = 5.0
			SoundFX.play_event("siren_chirp")
			debuff_activated.emit("traffic_surge", traffic_surge_time)


func clear_debuffs() -> void:
	invert_time = 0.0
	flat_tire_time = 0.0
	fog_debuff_time = 0.0
	traffic_surge_time = 0.0
	skid_time = 0.0
	skid_is_ice = false
	_flat_tug_done = false
	for sp: Dictionary in _spark_pool:
		sp.life = 0.0
		if is_instance_valid(sp.get("node")):
			(sp.node as MeshInstance3D).visible = false
	for sm: Dictionary in _smoke_pool:
		sm.life = 0.0
		if is_instance_valid(sm.get("node")):
			(sm.node as MeshInstance3D).visible = false
	for dt: Dictionary in _detached_tires:
		if is_instance_valid(dt.get("node")):
			(dt.node as Node3D).queue_free()
	_detached_tires.clear()


func apply_skid(dur: float = 1.15, is_ice: bool = false) -> void:
	var h_lvl := SaveData.get_tuning_level("handling")
	var scaled := maxf(0.45, dur * maxf(0.45, 1.0 - 0.10 * float(h_lvl)))
	skid_time = maxf(skid_time, scaled)
	skid_is_ice = is_ice
	skid_dir = -1.0 if _rng.randf() < 0.5 else 1.0
	if not is_ice:
		speed = maxf(16.0, speed * 0.86) # Real hydroplane drag!
	SoundFX.play_event("splash")
	if is_inside_tree():
		_spawn_water_spray(is_ice)
	skid_started.emit()


func _spawn_water_spray(is_ice: bool) -> void:
	if _flat_vfx_root == null or not is_inside_tree():
		return
	var d := get_half_dims()
	var col := Color(0.88, 0.96, 1.0, 0.90) if is_ice else Color(0.56, 0.82, 1.0, 0.85)
	var em := Color("#E8F6FF") if is_ice else Color("#8ACFFF")
	var idx := 0
	for side: float in [-1.0, 1.0]:
		var origin := global_position + Vector3(side * (d.x + 0.08), 0.25, d.y * 0.45)
		for k in 10:
			if idx >= _splash_pool.size():
				return
			var wl: Dictionary = _splash_pool[idx]
			idx += 1
			var mi: MeshInstance3D = wl.node
			var mat: StandardMaterial3D = wl.mat
			mat.albedo_color = col
			mat.emission = em
			mi.global_position = origin + Vector3(_rng.randf_range(-0.15, 0.15), _rng.randf_range(0.0, 0.2), _rng.randf_range(-0.4, 0.4))
			wl.vel = Vector3(side * _rng.randf_range(4.2, 8.8), _rng.randf_range(3.5, 7.6), speed * 0.28 + _rng.randf_range(-3.0, 2.5))
			wl.max_life = _rng.randf_range(0.45, 0.78)
			wl.life = wl.max_life
			mi.scale = Vector3.ONE * _rng.randf_range(0.75, 1.45)
			mi.visible = true


func trigger_brake(dur: float = 1.15) -> void:
	if not is_driving or is_dead:
		return
	var was := is_braking()
	brake_time = maxf(brake_time, dur)
	if not was:
		SoundFX.play_event("brake")


func is_braking() -> bool:
	return brake_held or brake_time > 0.0


func heal_one() -> bool:
	if hp >= max_hp:
		return false
	hp += 1
	SoundFX.play_event("heart")
	hp_changed.emit(hp, max_hp)
	return true


func is_turbo_ready() -> bool:
	return turbo_charge >= 0.999 and turbo_time <= 0.0 and not is_dead


func add_turbo_charge(amount: float) -> void:
	if turbo_time > 0.0 or is_dead:
		return
	var s := GameConfig.get_car_stats(car_tier)
	var scaled := amount * float(s.get("turbo_rate", 1.0)) * (1.6 if vice_city_boost else 1.0)
	turbo_charge = clampf(turbo_charge + scaled, 0.0, 1.0)
	if turbo_charge >= 1.0 and not _turbo_ready_emitted:
		_turbo_ready_emitted = true
		SoundFX.play_event("turbo_ready")
		turbo_ready.emit()


func try_activate_turbo() -> bool:
	if not is_turbo_ready():
		return false
	turbo_charge = 0.0
	_turbo_ready_emitted = false
	var eng_bonus := 1.0 + 0.10 * float(SaveData.get_tuning_level("engine"))
	var dur := 3.8 * eng_bonus * get_buff_duration_mult()
	turbo_time = dur
	_trigger_ignition_pulse(GameConfig.GOLD)
	SoundFX.play_event("nitro", 1.15)
	turbo_activated.emit(dur)
	return true


func _trigger_ignition_pulse(col: Color) -> void:
	if _wave_ring != null and _wave_mat != null and is_inside_tree():
		_wave_t = 1.0
		_wave_mat.albedo_color = Color(col.r, col.g, col.b, 0.85)
		_wave_mat.emission = col
		_wave_ring.global_position = Vector3(global_position.x, 0.08, global_position.z)
		_wave_ring.visible = true


func trigger_near_miss_kick() -> void:
	_near_miss_kick_t = 0.65
	add_turbo_charge(0.28)


func is_ramming() -> bool:
	return nitro_time > 0.0 or turbo_time > 0.0 or vice_city_boost


func has_shield() -> bool:
	return shield_time > 0.0


func has_magnet() -> bool:
	return magnet_time > 0.0


func take_collision_hit() -> String:
	## Returns: "smash" (nitro/turbo/vice ram), "shield" (absorbed), "ignore" (invuln/airborne), or "damage"
	if is_airborne and pos_y > 1.35:
		return "ignore"
	if nitro_time > 0.0 or turbo_time > 0.0 or vice_city_boost:
		SoundFX.play_event("smash")
		return "smash"
	if invuln_time > 0.0:
		return "ignore"
	if shield_time > 0.0:
		shield_time = 0.0
		invuln_time = 1.6
		SoundFX.play_event("shield_break")
		return "shield"
	if god_mode:
		return "ignore"
	hp = maxi(0, hp - 1)
	invuln_time = 1.8
	SoundFX.play_event("crash")
	hp_changed.emit(hp, max_hp)
	if hp <= 0:
		is_dead = true
		is_driving = false
		player_died.emit()
	return "damage"


func take_penalty_damage() -> void:
	if is_dead or god_mode:
		return
	hp = maxi(0, hp - 1)
	invuln_time = 1.4
	SoundFX.play_event("wrong")
	hp_changed.emit(hp, max_hp)
	if hp <= 0:
		is_dead = true
		is_driving = false
		player_died.emit()


func tick(delta: float) -> void:
	_bob_clock += delta

	if not is_driving:
		# Subtle idle breathing on title screen
		position.x = lerpf(position.x, GameConfig.lane_x(lane), clampf(delta * 6.0, 0.0, 1.0))
		position.y = 0.0
		_ground_fx.transform = Transform3D.IDENTITY
		_nitro_ground_glow.visible = false
		body_pivot.position.y = 0.0
		body_pivot.scale = Vector3.ONE
		body_pivot.visible = true
		body_pivot.rotation = Vector3.ZERO
		shield_dome.visible = false
		if shield_rim != null:
			shield_rim.visible = false
		if magnet_rig != null:
			magnet_rig.visible = false
		nitro_flames.visible = false
		fever_glow.visible = false
		return

	# Timers
	nitro_time = maxf(0.0, nitro_time - delta)
	shield_time = maxf(0.0, shield_time - delta)
	magnet_time = maxf(0.0, magnet_time - delta)
	invuln_time = maxf(0.0, invuln_time - delta)
	invert_time = maxf(0.0, invert_time - delta)
	flat_tire_time = maxf(0.0, flat_tire_time - delta)
	fog_debuff_time = maxf(0.0, fog_debuff_time - delta)
	traffic_surge_time = maxf(0.0, traffic_surge_time - delta)
	skid_time = maxf(0.0, skid_time - delta)
	brake_time = maxf(0.0, brake_time - delta)
	turbo_time = maxf(0.0, turbo_time - delta)
	_near_miss_kick_t = maxf(0.0, _near_miss_kick_t - delta)

	var braking_now := is_braking()
	if braking_now != _was_braking:
		_was_braking = braking_now
		_set_stop_lamps(braking_now)
		brake_changed.emit(braking_now)

	_upgrade_surge_t = maxf(0.0, _upgrade_surge_t - delta)

	# High-drive arcade per-tier speed progression + tuning + drive level + question focus + brake!
	var stats := GameConfig.get_car_stats(car_tier)
	var eng_mult := 1.0 + 0.025 * float(SaveData.get_tuning_level("engine"))
	var hnd_mult := 1.0 + 0.07 * float(SaveData.get_tuning_level("handling"))
	var drive_boost := 1.0 + float(drive_level - 1) * 0.035
	var dist_t := clampf(distance_m / 3000.0, 0.0, 1.0)
	var target_speed := lerpf(float(stats.base_speed), float(stats.max_speed), dist_t) * eng_mult * drive_boost
	if nitro_time > 0.0:
		target_speed += NITRO_BONUS_SPEED
	if turbo_time > 0.0:
		target_speed += 13.0
	if _near_miss_kick_t > 0.0:
		target_speed += 4.5 * (_near_miss_kick_t / 0.65)
	if vice_city_boost:
		target_speed += 5.0
	if express_branch_active:
		target_speed *= 1.18
		add_turbo_charge(delta * 0.08)
	if _upgrade_surge_t > 0.0:
		target_speed += 6.5 * (_upgrade_surge_t / 1.2)
	if flat_tire_time > 0.0:
		target_speed *= 0.72
	if question_focus_active and turbo_time <= 0.0 and nitro_time <= 0.0:
		target_speed = minf(target_speed, get_question_cruise_speed())
	if braking_now:
		target_speed = minf(target_speed * 0.54, float(stats.base_speed) * 0.62)
	var speed_rate := (11.0 * hnd_mult) if braking_now else (5.5 if (question_focus_active and speed > target_speed) else 4.6)
	speed = lerpf(speed, target_speed, clampf(delta * speed_rate, 0.0, 1.0))

	# Forward motion (+Z)
	var dz := speed * delta
	position.z += dz
	distance_m += dz

	# Smooth snappy lane switching + fightable flat tire & wet puddle skid!
	var target_x := GameConfig.lane_x(lane)
	if flat_tire_time > 0.0:
		# Strong pulling bias toward the blown rear-right (-X) corner + rhythmic rim wobble
		target_x += -0.62 + sin(_bob_clock * 11.5) * 0.44
		if not _flat_tug_done and flat_tire_time < 3.1:
			_flat_tug_done = true
			SoundFX.play_event("blowout", 0.85)
			_roll += 0.16
			spawn_spark_burst(global_position + Vector3(-get_half_dims().x, 0.15, -get_half_dims().y * 0.5), 10)
	if skid_time > 0.0:
		var pull_amp := 1.25 if skid_is_ice else 1.05
		var decay := clampf(skid_time / 1.2, 0.0, 1.0)
		target_x += skid_dir * pull_amp * decay + sin(_bob_clock * (10.5 if skid_is_ice else 15.0)) * (0.68 if skid_is_ice else 0.48)
	var dx := target_x - position.x
	var grip := (0.40 if skid_is_ice else 0.50) if skid_time > 0.0 else 1.0
	var lane_rate := float(stats.lane_speed) * hnd_mult * grip
	position.x = lerpf(position.x, target_x, clampf(delta * lane_rate, 0.0, 1.0))

	# Vertical jump arc & Nitro ramp stunts
	if is_airborne:
		pos_y += vel_y * delta
		vel_y -= GRAVITY * delta
		if not _stunt_active.is_empty():
			_stunt_t += delta
			if fmod(_stunt_t, 0.04) < delta:
				spawn_spark_burst(global_position + Vector3(0.0, 0.4, -get_half_dims().y * 0.5), 2)
		if pos_y <= 0.0:
			var was_stunt := not _stunt_active.is_empty()
			pos_y = 0.0
			vel_y = 0.0
			is_airborne = false
			_stunt_active = ""
			_stunt_t = 0.0
			_landing_squash = 1.0
			_wave_t = 1.0
			if _wave_ring != null and is_inside_tree():
				_wave_ring.global_position = Vector3(global_position.x, 0.14, global_position.z)
				_wave_ring.visible = true
				if _wave_mat != null:
					var wc := GameConfig.GOLD if was_stunt else GameConfig.ACCENT
					_wave_mat.albedo_color = Color(wc.r, wc.g, wc.b, 0.9)
					_wave_mat.emission = wc
			spawn_spark_burst(global_position + Vector3(0.0, 0.12, 0.0), 18 if was_stunt else 10)
			SoundFX.play_event("stunt_land" if was_stunt else "jump", 0.85)
			stunt_landed.emit(was_stunt)
			jump_landed.emit()
	position.y = pos_y

	# Expanding ground shockwave animation
	if _wave_t > 0.0 and _wave_ring != null:
		_wave_t = maxf(0.0, _wave_t - delta * 2.2)
		var ws := lerpf(4.4, 0.9, _wave_t)
		_wave_ring.scale = Vector3(ws, 1.0, ws)
		if _wave_mat != null:
			_wave_mat.albedo_color.a = _wave_t * 0.85
		if _wave_t <= 0.0:
			_wave_ring.visible = false

	# Juicy bank/roll/yaw/pitch + dramatic flat-tire chassis collapse!
	var target_roll := clampf(dx * -0.11, -0.26, 0.26)
	var target_yaw := clampf(dx * 0.09, -0.22, 0.22)
	var target_pitch := 0.0
	var body_drop_y := 0.0
	if is_airborne:
		target_pitch = clampf(-vel_y * 0.028, -0.32, 0.28)
	elif braking_now:
		target_pitch = 0.052
	elif nitro_time > 0.0 or turbo_time > 0.0:
		target_pitch = -0.045
	if skid_time > 0.0:
		target_yaw += sin(_bob_clock * 18.0) * 0.16
		target_roll += sin(_bob_clock * 18.0) * 0.10
	if flat_tire_time > 0.0:
		body_drop_y = -0.18 + absf(sin(_bob_clock * 28.0)) * 0.08
		target_roll += 0.23 + sin(_bob_clock * 22.0) * 0.06 # Dramatic ~13 deg tilt onto blown rear-right!
		target_yaw += sin(_bob_clock * 10.5) * 0.11
		target_pitch += -0.06

	_roll = lerpf(_roll, target_roll, clampf(delta * 12.0, 0.0, 1.0))
	_yaw = lerpf(_yaw, target_yaw, clampf(delta * 12.0, 0.0, 1.0))
	_pitch = lerpf(_pitch, target_pitch, clampf(delta * 9.0, 0.0, 1.0))
	body_pivot.position.y = lerpf(body_pivot.position.y, body_drop_y, clampf(delta * 16.0, 0.0, 1.0))
	var stunt_rot := Vector3.ZERO
	if not _stunt_active.is_empty():
		var u := clampf(_stunt_t / maxf(0.1, _stunt_dur), 0.0, 1.0)
		var eased := u * u * (3.0 - 2.0 * u)
		match _stunt_active:
			"frontflip":
				stunt_rot.x = TAU * eased
			"barrel_roll":
				stunt_rot.z = TAU * eased
			"spin_360":
				stunt_rot.y = TAU * eased
	body_pivot.rotation = Vector3(_pitch, _yaw, _roll) + stunt_rot

	_tick_flat_tire_vfx(delta)

	_ground_fx.position.y = -pos_y
	_ground_fx.rotation.y = _yaw
	_wheel_angle = fposmod(_wheel_angle + dz / _wheel_radius, TAU)
	for wheel in wheels:
		wheel.rotation.x = _wheel_angle
	for axle in _front_axles:
		axle.rotation.y = lerpf(axle.rotation.y, clampf(dx * 0.16, -0.38, 0.38), clampf(delta * 16.0, 0.0, 1.0))

	# Squash & stretch on landing / evolution
	_landing_squash = maxf(0.0, _landing_squash - delta * 4.5)
	var squash_y := 1.0 - sin(_landing_squash * PI) * 0.16
	var squash_xz := 1.0 + sin(_landing_squash * PI) * 0.10
	if _evolve_anim > 0.0:
		_evolve_anim = maxf(0.0, _evolve_anim - delta * 2.1)
		var pop := 1.0 + sin(_evolve_anim * PI) * 0.22
		body_pivot.scale = Vector3(pop * squash_xz, pop * squash_y, pop * squash_xz)
		var rs := lerpf(1.75, 0.78, _evolve_anim)
		evolve_ring.scale = Vector3(rs, 1.0, rs)
		evolve_ring.position.y = 0.25 + (1.0 - _evolve_anim) * 1.95
		var em_a := evolve_ring.material_override as StandardMaterial3D
		if em_a != null:
			em_a.albedo_color.a = clampf(_evolve_anim * 0.9, 0.0, 0.85)
		evolve_ring.visible = true
	else:
		body_pivot.scale = Vector3(squash_xz, squash_y, squash_xz)
		evolve_ring.visible = false

	# Invulnerability blink
	if invuln_time > 0.0:
		body_pivot.visible = fmod(invuln_time * 16.0, 1.0) > 0.32
	else:
		body_pivot.visible = true

	# Power-up VFX animations
	shield_dome.visible = shield_time > 0.0
	if shield_rim != null:
		shield_rim.visible = shield_dome.visible
	if shield_dome.visible:
		var pulse := 1.0 + sin(_bob_clock * 5.0) * 0.025
		shield_dome.scale = _shield_base_scale * pulse
		if _shield_mat != null:
			_shield_mat.set_shader_parameter("clock", _bob_clock)
		if shield_rim != null:
			shield_rim.scale = Vector3(_shield_base_scale.x * pulse * 0.98, 1.0, _shield_base_scale.z * pulse * 0.98)

	if magnet_rig != null:
		magnet_rig.visible = magnet_time > 0.0
		if magnet_rig.visible:
			if _magnet_field_mat != null:
				_magnet_field_mat.set_shader_parameter("clock", _bob_clock)
			if _magnet_orb_a != null:
				_magnet_orb_a.rotation.y += delta * 3.8
			if _magnet_orb_b != null:
				_magnet_orb_b.rotation.y -= delta * 3.2
			_magnet_spark_t -= delta
			if _magnet_spark_t <= 0.0 and is_inside_tree():
				_magnet_spark_t = 0.14
				var ang := _rng.randf() * TAU
				var r_s := _rng.randf_range(3.2, 4.4)
				var s_org := global_position + Vector3(cos(ang) * r_s, 0.85, sin(ang) * r_s)
				for sp: Dictionary in _spark_pool:
					if float(sp.life) <= 0.0:
						var mi: MeshInstance3D = sp.node
						mi.global_position = s_org
						sp.vel = (global_position + Vector3(0.0, 0.85, 0.0) - s_org).normalized() * 14.0 + Vector3(0.0, 0.0, speed)
						sp.max_life = 0.24
						sp.life = 0.24
						mi.visible = true
						break

	nitro_flames.visible = nitro_time > 0.0 or turbo_time > 0.0
	_nitro_ground_glow.visible = nitro_flames.visible and not is_airborne and body_pivot.visible
	var target_mix := 1.0 if turbo_time > 0.0 else 0.0
	_nitro_turbo_mix = lerpf(_nitro_turbo_mix, target_mix, clampf(delta * 8.0, 0.0, 1.0))
	if nitro_flames.visible:
		if _nitro_plume_mat != null:
			_nitro_plume_mat.set_shader_parameter("turbo_mix", _nitro_turbo_mix)
		if _nitro_core_mat != null:
			_nitro_core_mat.set_shader_parameter("turbo_mix", _nitro_turbo_mix)
		var gcol := Color("#00D4FF").lerp(Color("#FFA53C"), _nitro_turbo_mix)
		if _nitro_nozzle_mat != null:
			_nitro_nozzle_mat.emission = Color("#00E5FF").lerp(Color("#FFE082"), _nitro_turbo_mix)
		if _nitro_ground_mat != null:
			_nitro_ground_mat.albedo_color = Color(gcol.r, gcol.g, gcol.b, 0.36 + sin(_bob_clock * 28.0) * 0.06)
		var fz := 0.95 + absf(sin(_bob_clock * 34.0)) * 0.22 + _nitro_turbo_mix * 0.16
		var fxy := 0.96 + sin(_bob_clock * 44.0) * 0.07
		nitro_flames.scale = Vector3(fxy, fxy, fz)
		_nitro_streak_t -= delta
		if _nitro_streak_t <= 0.0 and is_inside_tree():
			_nitro_streak_t = 0.028
			var dims_n := get_half_dims()
			var esx := clampf(dims_n.x * 0.42, 0.34, 0.48)
			for side_s: float in [-1.0, 1.0]:
				for st_d: Dictionary in _nitro_streaks:
					if float(st_d.life) <= 0.0:
						var smi: MeshInstance3D = st_d.node
						var smat: StandardMaterial3D = st_d.mat
						var sc := Color("#00E5FF").lerp(Color("#FFD166"), _nitro_turbo_mix)
						smat.albedo_color = Color(sc.r, sc.g, sc.b, 0.88)
						smat.emission = sc
						smi.global_position = global_position + Vector3(side_s * esx + _rng.randf_range(-0.10, 0.10), 0.34 + _rng.randf_range(-0.08, 0.08), -dims_n.y - 0.18)
						st_d.vel = Vector3(_rng.randf_range(-0.7, 0.7), _rng.randf_range(-0.25, 0.45), speed * 0.30 - _rng.randf_range(16.0, 26.0))
						st_d.max_life = _rng.randf_range(0.18, 0.28)
						st_d.life = st_d.max_life
						smi.scale = Vector3(1.0, 1.0, _rng.randf_range(0.85, 1.45))
						smi.visible = true
						break
	for st_d: Dictionary in _nitro_streaks:
		if float(st_d.life) > 0.0:
			st_d.life = float(st_d.life) - delta
			var smi: MeshInstance3D = st_d.node
			if float(st_d.life) <= 0.0:
				smi.visible = false
			else:
				smi.global_position += (st_d.vel as Vector3) * delta
				var a := float(st_d.life) / float(st_d.max_life)
				var smat: StandardMaterial3D = st_d.mat
				smat.albedo_color.a = a * 0.88
				smi.scale.x = a
				smi.scale.y = a

	fever_glow.visible = fever_active
	if fever_glow.visible:
		var fg := 0.94 + sin(_bob_clock * 10.0) * 0.08
		fever_glow.scale = Vector3(fg, 1.0, fg)


func spawn_spark_burst(origin: Vector3, count: int = 10) -> void:
	if _flat_vfx_root == null or not is_inside_tree():
		return
	var spawned := 0
	for sp: Dictionary in _spark_pool:
		if float(sp.life) > 0.0:
			continue
		var mi: MeshInstance3D = sp.node
		mi.global_position = origin + Vector3(_rng.randf_range(-0.5, 0.5), _rng.randf_range(0.0, 0.18), _rng.randf_range(-0.3, 0.3))
		sp.vel = Vector3(_rng.randf_range(-6.0, 6.0), _rng.randf_range(2.6, 6.8), speed * 0.15 - _rng.randf_range(3.0, 8.0))
		sp.max_life = _rng.randf_range(0.24, 0.44)
		sp.life = sp.max_life
		mi.visible = true
		spawned += 1
		if spawned >= count:
			break


func _tick_flat_tire_vfx(delta: float) -> void:
	var dims := get_half_dims()
	var wheel_world := global_position + Vector3(-dims.x - 0.04, 0.14, -dims.y * 0.52)

	if flat_tire_time > 0.0 and not is_airborne:
		_spark_spawn_t -= delta
		if _spark_spawn_t <= 0.0:
			_spark_spawn_t = 0.018
			for sp: Dictionary in _spark_pool:
				if float(sp.life) <= 0.0:
					var mi: MeshInstance3D = sp.node
					mi.global_position = wheel_world + Vector3(_rng.randf_range(-0.12, 0.12), 0.02, _rng.randf_range(-0.18, 0.18))
					sp.vel = Vector3(_rng.randf_range(-3.8, 1.4), _rng.randf_range(2.2, 6.2), speed * 0.16 - _rng.randf_range(4.0, 10.0))
					sp.max_life = _rng.randf_range(0.22, 0.38)
					sp.life = sp.max_life
					mi.visible = true
					break

		_smoke_spawn_t -= delta
		if _smoke_spawn_t <= 0.0:
			_smoke_spawn_t = 0.052
			for sm: Dictionary in _smoke_pool:
				if float(sm.life) <= 0.0:
					var mi: MeshInstance3D = sm.node
					mi.global_position = wheel_world + Vector3(_rng.randf_range(-0.22, 0.22), 0.28, -0.35)
					mi.scale = Vector3(0.55, 0.55, 0.55)
					sm.vel = Vector3(_rng.randf_range(-1.6, 0.9), _rng.randf_range(1.6, 3.0), speed * 0.20 - _rng.randf_range(2.0, 5.0))
					sm.max_life = _rng.randf_range(0.65, 1.08)
					sm.life = sm.max_life
					mi.visible = true
					break

	# Animate active velocity-aligned fiery sparks (with asphalt bounce!)
	for sp: Dictionary in _spark_pool:
		if float(sp.life) > 0.0:
			sp.life = float(sp.life) - delta
			var mi: MeshInstance3D = sp.node
			if float(sp.life) <= 0.0:
				mi.visible = false
				continue
			var vel := Vector3(sp.vel.x, float(sp.vel.y) - 18.0 * delta, sp.vel.z)
			mi.global_position += vel * delta
			if mi.global_position.y < 0.04:
				mi.global_position.y = 0.04
				vel.y = absf(vel.y) * 0.45
			sp.vel = vel
			if vel.length_squared() > 0.1:
				var dir := vel.normalized()
				mi.look_at(mi.global_position + dir, Vector3.UP)
				mi.rotate_object_local(Vector3.UP, PI * 0.5)
			var s := clampf(float(sp.life) / float(sp.max_life), 0.25, 1.0)
			mi.scale = Vector3(lerpf(0.5, 1.35, s), s, 1.0)

	# Animate active soft billowing billboard smoke puffs
	for sm: Dictionary in _smoke_pool:
		if float(sm.life) > 0.0:
			sm.life = float(sm.life) - delta
			var mi: MeshInstance3D = sm.node
			if float(sm.life) <= 0.0:
				mi.visible = false
				continue
			mi.global_position += Vector3(sm.vel) * delta
			var u := 1.0 - float(sm.life) / float(sm.max_life)
			var sc := lerpf(0.65, 2.55, u)
			mi.scale = Vector3(sc, sc, sc)
			var mat: ShaderMaterial = sm.mat
			mat.set_shader_parameter("puff_color", Color(0.46, 0.48, 0.53, lerpf(0.68, 0.0, u)))

	# Animate active water splash / ice spray droplets
	for wl: Dictionary in _splash_pool:
		if float(wl.life) > 0.0:
			wl.life = float(wl.life) - delta
			var mi: MeshInstance3D = wl.node
			if float(wl.life) <= 0.0:
				mi.visible = false
				continue
			var vel := Vector3(wl.vel.x, float(wl.vel.y) - 16.5 * delta, wl.vel.z)
			wl.vel = vel
			mi.global_position += vel * delta
			var u := 1.0 - float(wl.life) / float(wl.max_life)
			var mat: StandardMaterial3D = wl.mat
			mat.albedo_color.a = (1.0 - u) * 0.88
			var sc := lerpf(1.25, 0.35, u)
			mi.scale = Vector3(sc, sc, sc)

	# Animate detached spinning tire chunks
	for ti in range(_detached_tires.size() - 1, -1, -1):
		var dt: Dictionary = _detached_tires[ti]
		dt.life = float(dt.life) - delta
		var n: MeshInstance3D = dt.node
		if float(dt.life) <= 0.0 or not is_instance_valid(n):
			if is_instance_valid(n):
				n.queue_free()
			_detached_tires.remove_at(ti)
			continue
		var vel: Vector3 = dt.vel
		vel.y -= 24.0 * delta
		n.global_position += vel * delta
		if n.global_position.y < 0.36:
			n.global_position.y = 0.36
			vel.y = absf(vel.y) * 0.55
		dt.vel = vel
		n.rotation += Vector3(dt.spin) * delta
