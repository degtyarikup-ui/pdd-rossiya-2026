class_name TrafficAndGates
extends Node3D

signal coin_collected(amount: int)
signal heart_collected()
signal capsule_collected(question: Dictionary, answer_time: float, gate_z: float)
signal near_miss(bonus: int)
signal traffic_smashed(bonus: int)
signal ramp_hit()
signal vice_portal_collected()
signal question_resolved(correct: bool, chosen_idx: int, question: Dictionary)
signal powerup_collected(kind: String)
signal speed_camera_approaching(limit_kmh: int, dist: float, cur_kmh: int)
signal speed_camera_resolved(passed: bool, limit_kmh: int)
signal emergency_approaching(lane_idx: int, dist: float)
signal emergency_yielded()
signal bus_lane_approaching(in_bus_lane: bool)
signal bus_lane_warning(inside: bool)
signal bus_lane_passed(clean: bool)
signal fork_chosen(kind: String, title_ru: String)
signal traffic_light_approaching(phase: String, sec_left: int, dist: float)
signal traffic_light_resolved(green: bool)
signal vice_ring_passed(streak: int)
signal vice_ring_missed()
signal chase_roadblock_cleared(smashed: bool)
signal chase_roadblock_bumped()
signal chase_spotlight_caught()
signal puddle_hit(is_ice: bool)
signal question_cancelled()

const TRAFFIC_COLORS := ["#E8E8E8", "#354454", "#9E2434", "#5B7CA3", "#C9B36B", "#4D756A", "#C47A40", "#D1CEC4", "#317ED4", "#ED4621"]
const TRAFFIC_POOL_KINDS := ["hatch", "sedan", "coupe", "wagon", "suv", "pickup", "van", "bus", "truck", "tanker", "tractor", "motorcycle"]
const PASSENGER_KINDS := ["hatch", "sedan", "coupe", "wagon", "suv", "pickup"]
const HEAVY_KINDS := ["van", "bus", "truck", "tanker"]
const SPECIAL_KINDS := ["motorcycle", "tractor"]

const PLAYER_SAFE_FREEZE_DIST := 48.0

var traffic_density_mode := "normal" # "low" | "normal" | "high"
var vice_city_mode := false
var vice_scenario := "festival" # "festival" | "slalom" | "chase"
var exam_mode := false
var surface_hazard_mode := "" # "" dry | "puddle" rain/wet | "ice" winter frost
var active_branch := "" # "" | "express" | "star_lane" | "detour"
var ideal_driver_mode := false
var suppress_auto_capsules := false
var _rng := RandomNumberGenerator.new()
var _font_bold: Font
var _burst_pool: Array[Dictionary] = []
var _burst_root: Node3D
var _holo_mat: ShaderMaterial
var _traffic_optics := {}
const SPARES_PER_KIND := 2
var _spare_cars := {}
var _gate_visuals := {}
var _stop_glow := ShaderMaterial.new()
var _tail_marker := ShaderMaterial.new()
var _head_pool_mat: ShaderMaterial
var _tail_pool_mat: ShaderMaterial
var _brake_pool_mat: ShaderMaterial
const PickupArt := preload("res://scripts/drive/drive_pickups.gd")
var _pickups := PickupArt.new()
var _reduce_motion := Host.user_args().has("--reduce-motion")
var _puddle_shader: Shader
var _director_reserved_until_z := 0.0
var _last_rb_variant := -1
var _next_branch_prop_z := 999999.0

var vehicles: Array[Dictionary] = []
var obstacles: Array[Dictionary] = []
var ramps: Array[Dictionary] = []
var coins: Array[Dictionary] = []
var hearts: Array[Dictionary] = []
var capsules: Array[Dictionary] = []
var portals: Array[Dictionary] = []
var powerups: Array[Dictionary] = []
var speed_cameras: Array[Dictionary] = []
var emergency_vehicles: Array[Dictionary] = []
var bus_lanes: Array[Dictionary] = []
var fork_gates: Array[Dictionary] = []
var puddles: Array[Dictionary] = []
var traffic_lights: Array[Dictionary] = []
var vice_rings: Array[Dictionary] = []
var police_roadblocks: Array[Dictionary] = []
var police_pursuers: Array[Dictionary] = []
var branch_markers: Array[Dictionary] = []
var zone_resolver: Callable = Callable()

const SEARCH_RADIUS := 2.25
var _heli_light: SpotLight3D
var _heli_root: Node3D
var _heli_spot: MeshInstance3D
var _heli_beam: MeshInstance3D
var _heli_source_pos := Vector3(0.0, 17.0, 32.0)
var _has_heli_source := false
var _heli_clock := 0.0
var _heli_catch_t := 0.0
var _caught_this_pass := false

var _next_traffic_z := 42.0
var _next_obstacle_z := 85.0
var _next_coin_z := 26.0
var _next_capsule_z := 130.0
var _next_ramp_z := 175.0
var _next_heart_z := 260.0
var _next_portal_z := 560.0
var _next_powerup_z := 215.0
var _next_event_z := 175.0
var _next_puddle_z := 145.0
var _next_vice_ring_z := 999999.0
var _next_roadblock_z := 999999.0
var _next_pursuer_z := 999999.0
var _slalom_streak := 0
var _surge_waves_left := 0
var _last_event_kind := ""
var _last_bus_warn := false
var _next_ramp_id := 1

# Active PDD Question Gate state
var active_gate: Dictionary = {} # { z, count, lane_to_answer: Array[int], question, nodes, answer_time, total_dist, resolved, cleanup_z }
var _last_tick_sec := 99
var _shared_assets: Dictionary = {}
var _livery_mats: Dictionary = {}


func _cache_shared_assets() -> void:
	if not _shared_assets.is_empty():
		return
	var mk_std := func(col: Color, rough: float = 0.55, metal: float = 0.0, unshaded: bool = false, emit_e: float = 0.0, alpha: bool = false) -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_color = col; m.roughness = rough; m.metallic = metal
		if unshaded: m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		if emit_e > 0.0:
			m.emission_enabled = true; m.emission = col; m.emission_energy_multiplier = emit_e
		if alpha: m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		return m
	# Roadwork
	var rw_rim_m := PlaneMesh.new(); rw_rim_m.size = Vector2(2.65, 5.1)
	var rw_pat_m := PlaneMesh.new(); rw_pat_m.size = Vector2(2.25, 4.4)
	var rw_mh_m := CylinderMesh.new(); rw_mh_m.top_radius = 0.52; rw_mh_m.bottom_radius = 0.52; rw_mh_m.height = 0.05; rw_mh_m.radial_segments = 14
	var rw_bc_m := SphereMesh.new(); rw_bc_m.radius = 0.16; rw_bc_m.height = 0.32; rw_bc_m.radial_segments = 8; rw_bc_m.rings = 5
	var rw_ps_m := CylinderMesh.new(); rw_ps_m.top_radius = 0.045; rw_ps_m.bottom_radius = 0.045; rw_ps_m.height = 2.05
	_shared_assets["rw_rim_m"] = rw_rim_m; _shared_assets["rw_rim_mat"] = mk_std.call(Color("#4B4A43"), 0.96)
	_shared_assets["rw_pat_m"] = rw_pat_m; _shared_assets["rw_pat_mat"] = mk_std.call(Color("#181B20"), 0.92)
	_shared_assets["rw_mh_m"] = rw_mh_m; _shared_assets["rw_mh_mat"] = mk_std.call(Color("#5A6270"), 0.45, 0.65)
	_shared_assets["rw_bc_m"] = rw_bc_m; _shared_assets["rw_bc_mat"] = mk_std.call(Color("#FFB800"), 0.5, 0.0, true, 4.6)
	_shared_assets["rw_ps_m"] = rw_ps_m; _shared_assets["rw_ps_mat"] = mk_std.call(Color("#94A3B8"), 0.55, 0.25)
	# Ramp wedge + rails + chevrons
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw := 1.24; var hl := 2.75; var h := 1.18
	var fl := Vector3(-hw, 0.0, -hl); var fr := Vector3(hw, 0.0, -hl)
	var bl := Vector3(-hw, 0.0, hl); var br := Vector3(hw, 0.0, hl)
	var tl := Vector3(-hw, h, hl); var tr := Vector3(hw, h, hl)
	st.add_vertex(fl); st.add_vertex(fr); st.add_vertex(tr); st.add_vertex(fl); st.add_vertex(tr); st.add_vertex(tl)
	st.add_vertex(bl); st.add_vertex(tl); st.add_vertex(tr); st.add_vertex(bl); st.add_vertex(tr); st.add_vertex(br)
	st.add_vertex(fl); st.add_vertex(tl); st.add_vertex(bl); st.add_vertex(fr); st.add_vertex(br); st.add_vertex(tr)
	st.generate_normals()
	var slope_len := sqrt((hl * 2.0) * (hl * 2.0) + h * h)
	var r_rail_m := BoxMesh.new(); r_rail_m.size = Vector3(0.14, 0.22, slope_len)
	var r_tip_m := BoxMesh.new(); r_tip_m.size = Vector3(0.17, 0.26, 0.42)
	var r_wing_m := BoxMesh.new(); r_wing_m.size = Vector3(0.95, 0.05, 0.22)
	var rm_vc := mk_std.call(Color("#251B42"), 0.38, 0.25) as StandardMaterial3D; rm_vc.cull_mode = BaseMaterial3D.CULL_DISABLED
	var rm_n := mk_std.call(Color("#3A424E"), 0.52, 0.35) as StandardMaterial3D; rm_n.cull_mode = BaseMaterial3D.CULL_DISABLED
	_shared_assets["ramp_m"] = st.commit(); _shared_assets["ramp_rail_m"] = r_rail_m; _shared_assets["ramp_tip_m"] = r_tip_m; _shared_assets["ramp_wing_m"] = r_wing_m
	_shared_assets["ramp_mat_vc"] = rm_vc; _shared_assets["ramp_mat_n"] = rm_n
	_shared_assets["ramp_rail_vc_a"] = mk_std.call(Color("#00F0E0"), 0.4, 0.0, true, 2.0)
	_shared_assets["ramp_rail_vc_b"] = mk_std.call(Color("#FF4FA3"), 0.4, 0.0, true, 2.0)
	_shared_assets["ramp_rail_n"] = mk_std.call(Color("#242A33"), 0.5, 0.45)
	_shared_assets["ramp_tip_n"] = mk_std.call(Color("#FFD600"), 0.45)
	_shared_assets["ramp_chev_vc"] = mk_std.call(Color("#00F0E0"), 0.4, 0.0, true, 1.6)
	_shared_assets["ramp_chev_n"] = mk_std.call(Color("#FFD600"), 0.4, 0.0, true, 0.65)
	# Speed camera gantry
	var sc_post_m := BoxMesh.new(); sc_post_m.size = Vector3(0.32, 8.6, 0.32)
	var sc_bar_m := BoxMesh.new(); sc_bar_m.size = Vector3(GameConfig.ROAD_HALF * 2.0 + 1.2, 0.38, 0.38)
	var sc_ring_m := CylinderMesh.new(); sc_ring_m.top_radius = 1.18; sc_ring_m.bottom_radius = 1.18; sc_ring_m.height = 0.14
	var sc_face_m := CylinderMesh.new(); sc_face_m.top_radius = 0.94; sc_face_m.bottom_radius = 0.94; sc_face_m.height = 0.16
	var sc_warn_m := PlaneMesh.new(); sc_warn_m.size = Vector2(GameConfig.ROAD_HALF * 1.9, 0.65)
	var sc_zone_m := PlaneMesh.new(); sc_zone_m.size = Vector2(GameConfig.ROAD_HALF * 1.92, 1.4)
	_shared_assets["sc_post_m"] = sc_post_m; _shared_assets["sc_bar_m"] = sc_bar_m; _shared_assets["sc_ring_m"] = sc_ring_m; _shared_assets["sc_face_m"] = sc_face_m
	_shared_assets["sc_warn_m"] = sc_warn_m; _shared_assets["sc_zone_m"] = sc_zone_m
	_shared_assets["sc_post_mat"] = mk_std.call(Color("#4B5563"), 0.58)
	_shared_assets["sc_ring_mat"] = mk_std.call(GameConfig.RED, 0.4, 0.0, true, 0.8)
	_shared_assets["sc_face_mat"] = mk_std.call(Color.WHITE, 0.4, 0.0, true)
	_shared_assets["sc_warn_mat"] = mk_std.call(Color(1.0, 1.0, 1.0, 0.58), 0.5, 0.0, true, 0.0, true)
	# Fork gate static assets
	var fg_post_m := BoxMesh.new(); fg_post_m.size = Vector3(0.36, 7.6, 0.36)
	var fg_beam_m := BoxMesh.new(); fg_beam_m.size = Vector3(GameConfig.ROAD_HALF * 2.0 + 1.3, 0.42, 0.42)
	var fg_frame_m := BoxMesh.new(); fg_frame_m.size = Vector3(5.35, 1.72, 0.20)
	var fg_body_m := BoxMesh.new(); fg_body_m.size = Vector3(5.12, 1.50, 0.24)
	var fg_wing_m := BoxMesh.new(); fg_wing_m.size = Vector3(1.85, 0.025, 0.32)
	var fg_strip_m := BoxMesh.new(); fg_strip_m.size = Vector3(5.6, 0.028, 0.32)
	_shared_assets["fg_post_m"] = fg_post_m; _shared_assets["fg_beam_m"] = fg_beam_m
	_shared_assets["fg_frame_m"] = fg_frame_m; _shared_assets["fg_body_m"] = fg_body_m
	_shared_assets["fg_wing_m"] = fg_wing_m; _shared_assets["fg_strip_m"] = fg_strip_m
	_shared_assets["fg_steel_mat"] = mk_std.call(Color("#242C38"), 0.58, 0.32)
	_shared_assets["fg_plate_mat"] = mk_std.call(Color("#182234"), 0.48, 0.20)
	# Roof lightbar shared assets
	var lb_hm := BoxMesh.new(); lb_hm.size = Vector3(1.16, 0.075, 0.28)
	var lb_bm := BoxMesh.new(); lb_bm.size = Vector3(0.46, 0.105, 0.24)
	_shared_assets["lb_hm"] = lb_hm; _shared_assets["lb_bm"] = lb_bm
	_shared_assets["lb_base_mat"] = mk_std.call(Color("#1B222E"), 0.45, 0.35)
	_shared_assets["lb_red_mat"] = mk_std.call(Color("#FF241A"), 0.4, 0.0, true, 4.6)
	_shared_assets["lb_blue_mat"] = mk_std.call(Color("#0574F8"), 0.4, 0.0, true, 4.6)
	# Answer gate shared disc
	var gate_disc := CylinderMesh.new()
	gate_disc.top_radius = 1.23; gate_disc.bottom_radius = 1.23; gate_disc.height = 0.08; gate_disc.radial_segments = 36
	_shared_assets["gate_disc_m"] = gate_disc


func _ready() -> void:
	_rng.randomize()
	_cache_shared_assets()
	_font_bold = load(GameConfig.FONT_EXTRABOLD)
	_holo_mat = ShaderMaterial.new()
	_holo_mat.shader = load("res://shaders/drive/hologram_beam.gdshader")
	_stop_glow.shader = preload("res://shaders/drive/stop_glow.gdshader")
	_tail_marker.shader = _stop_glow.shader
	_tail_marker.set_shader_parameter("strength", 0.34)
	_head_pool_mat = _pool_material(0.16, true)
	_tail_pool_mat = _pool_material(0.19)
	_brake_pool_mat = _pool_material(0.41)
	_pickups.setup(self, _reduce_motion)
	if ResourceLoader.exists("res://shaders/drive/puddle.gdshader"):
		_puddle_shader = load("res://shaders/drive/puddle.gdshader")
	_build_burst_pool()
	# Bake the models and extract their lamp tags under the loader. No gameplay
	# RNG draws here: prewarming must not change traffic or question order.
	for kind: String in TRAFFIC_POOL_KINDS:
		_spare_cars[kind] = [_build_car_visual(kind)]
	for count in [2, 3, 4]:
		for offset in (2 if count == 3 else 1):
			var lanes := build_gate_layout(count, offset)
			_gate_visuals[lanes] = _build_gate_visual(count, lanes)


## The title camera looks down the same road. Never run the director, score a
## pickup or advance the actual random stream while warming the graphics driver.
func begin_render_warmup() -> void:
	var saved_state := _rng.state
	_spawn_traffic_car(1, 8.0, "sedan")
	_set_traffic_lights(vehicles[0], true, true)
	_spawn_capsule(2, 9.0)
	_spawn_roadwork(1, 15.0)
	_spawn_heart(2, 13.0)
	_spawn_portal(2, 36.0)
	_spawn_emergency_vehicle(2, 19.0)
	_spawn_speed_camera(72.0)
	_burst_pool[0].node.show()
	var star := Vector3(0, 1.2, 5.0)
	_pickups.begin_frame(0.0, 0.0, 1)
	_pickups.star(star, 0.0, false, Vector3.ZERO)
	_pickups.collect(star, "star")
	_pickups.end_frame()
	_spawn_gate_3d(24.0, 3, build_gate_layout(3), {}, 0.0, 24.0)
	active_gate.resolved = true # No cancellation or question callbacks during cleanup.
	_rng.state = saved_state


func end_render_warmup() -> void:
	_burst_pool[0].node.hide()
	_clear_all()


func _build_burst_pool() -> void:
	_burst_root = Node3D.new()
	_burst_root.name = "BurstVFX"
	_burst_root.top_level = true
	add_child(_burst_root)
	var bm := SphereMesh.new()
	bm.radius = 0.14
	bm.height = 0.28
	bm.radial_segments = 8
	bm.rings = 4
	for i in 40:
		var mi := MeshInstance3D.new()
		mi.mesh = bm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color.WHITE
		mat.emission_enabled = true
		mat.emission = Color.WHITE
		mat.emission_energy_multiplier = 3.2
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		_burst_root.add_child(mi)
		_burst_pool.append({"node": mi, "mat": mat, "vel": Vector3.ZERO, "life": 0.0, "max_life": 0.55})


func spawn_burst_vfx(world_pos: Vector3, color: Color, count: int = 10, spread: float = 8.0) -> void:
	if _burst_root == null or not is_inside_tree():
		return
	var spawned := 0
	for p: Dictionary in _burst_pool:
		if float(p.life) > 0.0:
			continue
		var mi: MeshInstance3D = p.node
		var mat: StandardMaterial3D = p.mat
		mi.global_position = world_pos + Vector3(_rng.randf_range(-0.4, 0.4), _rng.randf_range(0.0, 0.4), _rng.randf_range(-0.4, 0.4))
		var sc := _rng.randf_range(0.65, 1.35)
		mi.scale = Vector3(sc, sc, sc)
		mat.albedo_color = Color(color.r, color.g, color.b, 1.0)
		mat.emission = color
		p.vel = Vector3(_rng.randf_range(-spread, spread), _rng.randf_range(3.0, spread * 1.1), _rng.randf_range(-spread * 0.6, spread * 0.8))
		p.max_life = _rng.randf_range(0.32, 0.68)
		p.life = p.max_life
		mi.visible = true
		spawned += 1
		if spawned >= count:
			break


func _tick_burst_vfx(delta: float) -> void:
	for p: Dictionary in _burst_pool:
		if float(p.life) <= 0.0:
			continue
		p.life = float(p.life) - delta
		var mi: MeshInstance3D = p.node
		if float(p.life) <= 0.0:
			mi.visible = false
			continue
		var vel: Vector3 = p.vel
		vel.y -= 14.0 * delta
		p.vel = vel
		mi.global_position += vel * delta
		var u := 1.0 - float(p.life) / float(p.max_life)
		var mat: StandardMaterial3D = p.mat
		mat.albedo_color.a = 1.0 - u
		var s := lerpf(1.2, 0.15, u)
		mi.scale = Vector3(s, s, s)


func _pick_weighted_traffic_kind() -> String:
	var r := _rng.randf()
	if r < 0.74:
		return PASSENGER_KINDS[_rng.randi() % PASSENGER_KINDS.size()]
	elif r < 0.90:
		return HEAVY_KINDS[_rng.randi() % HEAVY_KINDS.size()]
	return SPECIAL_KINDS[_rng.randi() % SPECIAL_KINDS.size()]


func _count_blocked_lanes_near(z: float, half_span: float = 12.0) -> int:
	var blocked := 0
	for l in GameConfig.LANE_COUNT:
		var lx := GameConfig.lane_x(l)
		var busy := false
		for v: Dictionary in vehicles:
			if bool(v.smashed) or not is_instance_valid(v.get("node")):
				continue
			var vn: Node3D = v.node
			if absf(vn.position.x - lx) < 1.9 and absf(vn.position.z - z) < half_span:
				busy = true
				break
		if not busy:
			for o: Dictionary in obstacles:
				if bool(o.hit) or not is_instance_valid(o.get("node")):
					continue
				if int(o.lane) == l and absf(float(o.z) - z) < half_span:
					busy = true
					break
		if busy:
			blocked += 1
	return blocked


func reset_run(force_quick_question: bool = false) -> void:
	_clear_all()
	_next_traffic_z = 44.0
	_next_obstacle_z = 92.0
	_next_coin_z = 24.0
	_next_capsule_z = 38.0 if force_quick_question else (85.0 if exam_mode else 115.0)
	_next_ramp_z = 160.0
	_next_heart_z = 290.0
	_next_portal_z = 1850.0
	_next_powerup_z = 205.0
	_next_event_z = 155.0
	_next_puddle_z = 135.0
	_next_vice_ring_z = 999999.0
	_next_roadblock_z = 999999.0
	_next_pursuer_z = 999999.0
	_director_reserved_until_z = 0.0
	_last_rb_variant = -1
	_next_branch_prop_z = 999999.0
	active_branch = ""
	ideal_driver_mode = false
	surface_hazard_mode = ""
	_slalom_streak = 0
	_heli_clock = 0.0
	_heli_catch_t = 0.0
	_surge_waves_left = 0
	_last_event_kind = ""
	_last_bus_warn = false
	vice_city_mode = false
	vice_scenario = "festival"
	if _heli_root != null:
		_heli_root.visible = false
	active_gate = {}
	_last_tick_sec = 99


func _clear_all() -> void:
	_pickups.clear()
	for vehicle: Dictionary in vehicles:
		_recycle_car(vehicle)
	vehicles.clear()
	for arr in [obstacles, ramps, coins, hearts, capsules, portals, powerups, speed_cameras, emergency_vehicles, bus_lanes, fork_gates, puddles, traffic_lights, vice_rings, police_roadblocks, police_pursuers, branch_markers]:
		for item: Dictionary in arr:
			var n: Node3D = item.get("node")
			if is_instance_valid(n):
				n.queue_free()
		arr.clear()
	_clear_active_gate()
	if _heli_root != null:
		_heli_root.visible = false


func set_surface_hazard_mode(mode: String) -> void:
	surface_hazard_mode = mode
	if mode.is_empty():
		for pd: Dictionary in puddles:
			var n: Node3D = pd.get("node")
			if is_instance_valid(n):
				n.queue_free()
		puddles.clear()


func set_road_branch(branch_id: String, player_z: float) -> void:
	active_branch = branch_id
	for bm: Dictionary in branch_markers:
		if is_instance_valid(bm.get("node")):
			(bm.node as Node3D).queue_free()
	branch_markers.clear()
	if branch_id.is_empty():
		_next_branch_prop_z = 999999.0
		return
	_next_branch_prop_z = player_z + 26.0
	if branch_id == "star_lane":
		# Guarantee immediate dual star wave + 3D powerup ahead!
		for w in 2:
			var l_b := w * 2 + 1
			for k in 6:
				_spawn_coin(GameConfig.lane_x(l_b), 0.9, player_z + 32.0 + float(w) * 18.0 + float(k) * 4.2)
		# Leave a full pickup gap after the last star at +53 m.
		var kinds := ["shield", "magnet", "nitro_ram"]
		_spawn_powerup(1, player_z + 59.0, kinds[_rng.randi() % kinds.size()])
	elif branch_id == "express":
		# Clear leftover roadworks strictly far ahead so Express chevrons stay crisp & unobstructed
		for oi in range(obstacles.size() - 1, -1, -1):
			var od: Dictionary = obstacles[oi]
			if is_instance_valid(od.get("node")) and float(od.get("z", 0.0)) > player_z + 35.0:
				(od.node as Node3D).queue_free()
				obstacles.remove_at(oi)
		_spawn_branch_chevron(player_z + 24.0)
		_spawn_branch_chevron(player_z + 52.0)
		_next_branch_prop_z = player_z + 80.0
	elif branch_id == "detour":
		_spawn_detour_barriers(player_z + 42.0)
		_next_branch_prop_z = player_z + 84.0


func clear_for_vice_city(player_z: float) -> void:
	for arr in [capsules, speed_cameras, traffic_lights, bus_lanes, fork_gates, emergency_vehicles, puddles, obstacles]:
		for item: Dictionary in arr:
			var n: Node3D = item.get("node")
			if is_instance_valid(n):
				n.queue_free()
		arr.clear()
	for ri in range(ramps.size() - 1, -1, -1):
		_remove_ramp_at(ri)
	_cleanup_orphan_air_coins()
	_clear_active_gate()
	for vi in range(vehicles.size() - 1, -1, -1):
		var vd: Dictionary = vehicles[vi]
		if not bool(vd.smashed) and is_instance_valid(vd.get("node")):
			if (vd.node as Node3D).position.z > player_z - 15.0:
				_recycle_car(vd)
				vehicles.remove_at(vi)
	_last_bus_warn = false
	_next_coin_z = player_z + 24.0
	_next_ramp_z = player_z + 44.0
	_next_traffic_z = player_z + 52.0


func set_vice_scenario(scenario: String, player_z: float) -> void:
	var valid := scenario if scenario in GameConfig.VICE_SCENARIOS else "festival"
	vice_scenario = valid
	_heli_clock = 0.0
	_has_heli_source = false
	_caught_this_pass = false
	_slalom_streak = 0
	_heli_catch_t = 0.0
	for arr in [vice_rings, police_roadblocks, police_pursuers]:
		for item: Dictionary in arr:
			var n: Node3D = item.get("node")
			if is_instance_valid(n):
				n.queue_free()
		arr.clear()
	_next_vice_ring_z = player_z + 52.0 if valid == "slalom" else 999999.0
	_next_roadblock_z = player_z + 78.0 if valid == "chase" else 999999.0
	_next_pursuer_z = player_z + 55.0 if valid == "chase" else 999999.0
	if valid == "chase":
		_ensure_heli_spotlight()
		_heli_root.visible = true
	elif _heli_root != null:
		_heli_root.visible = false


func _clear_active_gate() -> void:
	var was_unresolved := not active_gate.is_empty() and not bool(active_gate.get("resolved", false))
	if active_gate.has("root") and is_instance_valid(active_gate.root):
		active_gate.root.hide()
	active_gate = {}
	if was_unresolved:
		question_cancelled.emit()


func trigger_traffic_surge() -> void:
	_surge_waves_left = 5


func spawn_demo_avoidance_setup(player_z: float) -> void:
	## Spawns a roadwork barrier right ahead of a traffic car so players/video clearly see AI dodge/brake.
	_spawn_roadwork(2, player_z + 78.0)
	_spawn_traffic_car(2, player_z + 34.0, "suv")
	_spawn_ramp(1, player_z + 96.0)


func spawn_demo_nitro_ramp(player_z: float, lane_idx: int = 1) -> void:
	## Spawns a clean unobstructed stunt ramp directly ahead for nitro ramp demo/debug.
	for oi in range(obstacles.size() - 1, -1, -1):
		var od: Dictionary = obstacles[oi]
		if is_instance_valid(od.get("node")) and absf(float(od.z) - (player_z + 48.0)) < 32.0:
			(od.node as Node3D).queue_free()
			obstacles.remove_at(oi)
	for vi in range(vehicles.size() - 1, -1, -1):
		var vd: Dictionary = vehicles[vi]
		if is_instance_valid(vd.get("node")) and absf((vd.node as Node3D).position.z - (player_z + 48.0)) < 28.0:
			_recycle_car(vd)
			vehicles.remove_at(vi)
	_spawn_ramp(lane_idx, player_z + 46.0)


func has_active_question() -> bool:
	return not active_gate.is_empty() and not bool(active_gate.get("resolved", false))


func get_active_gate_progress() -> Dictionary:
	if active_gate.is_empty():
		return {}
	return active_gate


func get_safe_lane_ahead(player_z: float, current_lane: int, is_question_correct_lane: int = -1) -> int:
	## Helper for autopilot & testing: picks safest reachable lane
	if is_question_correct_lane >= 0 and not active_gate.is_empty():
		var gate_z := float(active_gate.get("z", 0.0))
		if gate_z - player_z < 95.0 and gate_z - player_z > -4.0:
			if _lane_is_clear(is_question_correct_lane, player_z, 34.0):
				return is_question_correct_lane

	if _lane_is_clear(current_lane, player_z, 40.0):
		return current_lane
	var best_lane := current_lane
	var best_score := -1.0
	for l in GameConfig.LANE_COUNT:
		var dist_clear := _clearance_distance(l, player_z)
		var penalty := absf(float(l - current_lane)) * 3.0
		var score := dist_clear - penalty
		if score > best_score:
			best_score = score
			best_lane = l
	return best_lane


func _clearance_distance(lane_idx: int, player_z: float) -> float:
	var min_d := 220.0
	for v: Dictionary in vehicles:
		if v.smashed:
			continue
		if absf(float(v.node.position.x) - GameConfig.lane_x(lane_idx)) < 1.85:
			var d := float(v.node.position.z) - player_z
			if d > -4.0 and d < min_d:
				min_d = d
	for o: Dictionary in obstacles:
		if o.hit:
			continue
		if int(o.lane) == lane_idx:
			var d := float(o.z) - player_z
			if d > -2.0 and d < min_d:
				min_d = d
	return min_d


func _lane_is_clear(lane_idx: int, player_z: float, look_ahead: float) -> bool:
	return _clearance_distance(lane_idx, player_z) > look_ahead


func tick(delta: float, player: PlayerController, question_bank: QuestionBank, night_strength: float = 0.0) -> void:
	var pz := player.position.z
	var px := player.position.x
	var py := player.position.y
	var p_dims := player.get_half_dims()

	# Spawn ahead
	_spawn_ahead(player, pz)

	# Update traffic vehicles
	var i := 0
	while i < vehicles.size():
		var v: Dictionary = vehicles[i]
		if not is_instance_valid(v.get("node")):
			vehicles.remove_at(i)
			continue
		var n: Node3D = v.node
		if v.smashed:
			v.vel += Vector3(0.0, -32.0, 0.0) * delta
			n.position += v.vel * delta
			n.rotation += v.spin * delta
			if n.position.z < pz - 25.0 or n.position.y < -10.0:
				_recycle_car(v)
				vehicles.remove_at(i)
				continue
			i += 1
			continue

		# Smart Traffic AI: avoid roadwork obstacles, ramps, blocked gate lanes, emergency vehicles, police roadblocks & red lights!
		_update_traffic_ai(v, delta, pz, night_strength > 0.22)

		# Natural Predictive Gate Flow (NO rocket acceleration or position teleport!)
		if has_active_question():
			var gz := float(active_gate.z)
			var vz := n.position.z
			if vz > pz + 6.0 and vz < gz + 16.0:
				var rem_t := maxf(0.2, (gz - pz) / maxf(18.0, player.speed))
				var pred_z := vz + float(v.cruise_speed) * rem_t
				if pred_z > gz - 28.0 and pred_z < gz + 24.0:
					var desired := float(v.cruise_speed) * 0.80 if vz < pz + 105.0 else float(v.cruise_speed) + 5.5
					v.speed = lerpf(float(v.speed), desired, clampf(delta * 1.8, 0.0, 1.0))

		# Collision & near-miss check
		var v_dims: Vector2 = v.dims
		var dx := absf(n.position.x - px)
		var dz := absf(n.position.z - pz)
		if dx < (p_dims.x + v_dims.x) * 0.88 and dz < (p_dims.y + v_dims.y) * 0.88:
			var outcome := player.take_collision_hit()
			if outcome == "smash":
				_smash_vehicle(v, px)
				traffic_smashed.emit(200)
			elif outcome == "shield" or outcome == "damage":
				_smash_vehicle(v, px, 9.0)
		elif not bool(v.near_missed) and n.position.z < pz - 0.5 and n.position.z > pz - 6.0:
			if dx < (p_dims.x + v_dims.x + 1.35) and not player.is_airborne:
				v.near_missed = true
				if player.speed > 26.0:
					SoundFX.pass_vehicle(px - n.position.x, player.speed - float(v.speed), true)
					near_miss.emit(100)
			elif dx < 5.5 and not player.is_airborne and not bool(v.get("pass_played", false)):
				v.pass_played = true
				SoundFX.pass_vehicle(px - n.position.x, player.speed - float(v.speed), false)

		if n.position.z < pz - 18.0:
			_recycle_car(v)
			vehicles.remove_at(i)
			continue
		i += 1

	# Update roadwork obstacles (animate blinking amber hazard beacons!)
	var rw_t := Time.get_ticks_msec() * 0.001
	i = 0
	while i < obstacles.size():
		var o: Dictionary = obstacles[i]
		if not is_instance_valid(o.get("node")):
			obstacles.remove_at(i)
			continue
		var n: Node3D = o.node
		if o.hit:
			o.vel += Vector3(0.0, -28.0, 0.0) * delta
			n.position += o.vel * delta
			n.rotation += o.spin * delta
		else:
			var bcn = o.get("beacon")
			if is_instance_valid(bcn):
				(bcn as MeshInstance3D).visible = fmod(rw_t * 4.0 + float(i) * 0.37, 1.0) > 0.42
			var dx := absf(n.position.x - px)
			var dz := absf(n.position.z - pz)
			if dx < p_dims.x + 1.05 and dz < p_dims.y + 0.65:
				var outcome := player.take_collision_hit()
				if outcome == "smash":
					o.hit = true
					o.vel = Vector3((n.position.x - px) * 5.0 + _rng.randf_range(-4.0, 4.0), 12.0, player.speed * 0.55)
					o.spin = Vector3(6.0, 5.0, 4.0)
					traffic_smashed.emit(150)
				elif outcome == "shield" or outcome == "damage":
					o.hit = true
					o.vel = Vector3(_rng.randf_range(-5.0, 5.0), 7.5, player.speed * 0.3)
					o.spin = Vector3(4.0, 3.0, 3.0)
		if n.position.z < pz - 18.0:
			n.queue_free()
			obstacles.remove_at(i)
			continue
		i += 1

	# Update jump ramps
	i = 0
	while i < ramps.size():
		var r: Dictionary = ramps[i]
		var n: Node3D = r.node
		if not is_instance_valid(n):
			ramps.remove_at(i)
			continue
		if not r.used and absf(n.position.x - px) < 1.55 and absf(n.position.z - pz) < 3.4 and py < 0.8:
			r.used = true
			player.trigger_jump()
			ramp_hit.emit()
		if n.position.z < pz - 14.0:
			n.queue_free()
			ramps.remove_at(i)
			continue
		i += 1

	# Update 3D Stars (with active Magnet OR passive car perk magnet pull!)
	_pickups.begin_frame(delta, pz, coins.size())
	var has_mag := player.has_magnet()
	var mag_radius := 18.0 if has_mag else player.get_passive_magnet_radius()
	i = 0
	while i < coins.size():
		var c: Dictionary = coins[i]
		var n: Node3D = c.node
		if not is_instance_valid(n):
			coins.remove_at(i)
			continue
		var pull := Vector3.ZERO
		if mag_radius > 0.1:
			var to_p := Vector3(px, py + 0.9, pz) - n.position
			if to_p.length() < mag_radius:
				pull = to_p.normalized() * (46.0 if has_mag else 28.0)
				n.position += pull * delta
		if n.position.distance_to(Vector3(px, py + 0.8, pz)) < 2.25:
			_pickups.collect(n.position, "star")
			n.queue_free()
			coins.remove_at(i)
			coin_collected.emit(1)
			continue
		if n.position.z < pz - 14.0:
			n.queue_free()
			coins.remove_at(i)
			continue
		_pickups.star(n.position, c.phase, c.airborne, pull if has_mag else Vector3.ZERO)
		i += 1

	# Update hearts (gentle sway facing camera so Heart silhouette always reads clearly!)
	i = 0
	while i < hearts.size():
		var h: Dictionary = hearts[i]
		var n: Node3D = h.node
		if not is_instance_valid(n):
			hearts.remove_at(i)
			continue
		_pickups.pose(n, h.core, "heart", h.phase, 0.0)
		if n.position.distance_to(Vector3(px, py + 0.9, pz)) < 2.5:
			_pickups.collect(n.position, "heart")
			n.queue_free()
			hearts.remove_at(i)
			heart_collected.emit()
			continue
		if n.position.z < pz - 14.0:
			n.queue_free()
			hearts.remove_at(i)
			continue
		i += 1

	# Update PDD Question Capsules (mascot-focused, lively tilt & bob, smooth fade-out!)
	i = 0
	while i < capsules.size():
		var cap: Dictionary = capsules[i]
		var n: Node3D = cap.node
		if not is_instance_valid(n):
			capsules.remove_at(i)
			continue
		if bool(cap.get("fading", false)):
			var sc := n.scale.x - delta * 4.5
			if sc <= 0.05:
				n.queue_free()
				capsules.remove_at(i)
				continue
			n.scale = Vector3(sc, sc, sc)
			i += 1
			continue
		if has_mag and not has_active_question():
			var to_p := Vector3(px, 0.0, pz) - Vector3(n.position.x, 0.0, n.position.z)
			if to_p.length() < 16.0:
				n.position += to_p.normalized() * 38.0 * delta
		_pickups.pose(n, cap.spinner, "question", cap.phase, 1.30)
		if not vice_city_mode and not has_active_question() and absf(n.position.x - px) < 2.0 and absf(n.position.z - pz) < 2.8:
			_pickups.collect(n.position + Vector3.UP * 1.30, "question")
			n.queue_free()
			capsules.remove_at(i)
			_trigger_question(player, question_bank)
			continue
		if n.position.z < pz - 14.0:
			n.queue_free()
			capsules.remove_at(i)
			continue
		i += 1

	# Update Vice City Bonus Portals (no text, sleek Miami turquoise-pink arch!)
	i = 0
	while i < portals.size():
		var pt: Dictionary = portals[i]
		var n: Node3D = pt.node
		if not is_instance_valid(n):
			portals.remove_at(i)
			continue
		_pickups.portal(n, pt.emblem)
		if not vice_city_mode and absf(n.position.x - px) < 2.35 and absf(n.position.z - pz) < 3.2:
			_pickups.collect(n.position + Vector3.UP * 1.6, "portal")
			n.queue_free()
			portals.remove_at(i)
			vice_portal_collected.emit()
			continue
		if n.position.z < pz - 18.0:
			n.queue_free()
			portals.remove_at(i)
			continue
		i += 1

	_tick_new_events(delta, player)
	_tick_vice_scenarios(delta, player)
	_pickups.end_frame()
	_tick_burst_vfx(delta)

	# Update active 3D PDD Answer Gates
	if not active_gate.is_empty():
		var gz: float = float(active_gate.z)
		if not bool(active_gate.resolved):
			_focus_gate(player.lane, delta)
			var rem_dist := gz - pz
			var est_time := maxf(0.0, rem_dist / maxf(10.0, player.speed))
			if est_time <= 3.0 and est_time > 0.05:
				var sec := ceili(est_time)
				if sec < _last_tick_sec:
					_last_tick_sec = sec
					SoundFX.play_event("tick", 1.0 + float(3 - sec) * 0.14)
			if pz >= gz:
				_resolve_gate(player.lane)
		elif pz > gz + 45.0:
			_clear_active_gate()
		elif pz > gz + 3.0:
			# Hide the gantry as soon as the rear bumper clears it, before the
			# chase camera passes through. Keep the existing spawn reservation.
			active_gate.root.hide()


func _update_traffic_ai(v: Dictionary, delta: float, player_z: float, night := false) -> void:
	var n: Node3D = v.node
	var vx := n.position.x
	var vz := n.position.z
	var cur_lane: int = int(v.lane)
	var dims: Vector2 = v.dims
	var cruise_spd: float = float(v.get("cruise_speed", v.speed))
	var cur_spd: float = float(v.speed)
	var target_spd := cruise_spd
	var braking := false
	var hard_stop_z := INF
	var needs_dodge := false
	var shifts_done := int(v.get("shifts_done", 0))
	var shift_cd := maxf(0.0, float(v.get("shift_cooldown", 0.0)) - delta)
	v.shift_cooldown = shift_cd

	# 1. Check roadwork obstacles & ramps ahead on current lane
	var front_z := vz + dims.y
	for o: Dictionary in obstacles:
		if bool(o.hit) or not is_instance_valid(o.get("node")):
			continue
		if absf(GameConfig.lane_x(int(o.lane)) - vx) < 1.95:
			var dist := float(o.z) - front_z
			if dist > -1.0 and dist < 52.0:
				needs_dodge = true
				hard_stop_z = minf(hard_stop_z, float(o.z) - 1.6 - dims.y)
				if dist < 24.0:
					target_spd = minf(target_spd, maxf(0.0, (dist - 5.0) * 0.65))
					braking = true

	for r: Dictionary in ramps:
		if not is_instance_valid(r.get("node")):
			continue
		var rn: Node3D = r.node
		if absf(rn.position.x - vx) < 1.95:
			var dist := (rn.position.z - 2.6) - front_z
			if dist > -1.0 and dist < 48.0:
				needs_dodge = true
				hard_stop_z = minf(hard_stop_z, (rn.position.z - 2.6) - 1.2 - dims.y)
				if dist < 22.0:
					target_spd = minf(target_spd, maxf(0.0, (dist - 4.5) * 0.7))
					braking = true

	# Also respect blocked red lane of active 3D answer gate!
	if not active_gate.is_empty():
		var gz := float(active_gate.z)
		var l2a: Array[int] = active_gate.lane_to_answer
		if cur_lane >= 0 and cur_lane < l2a.size() and l2a[cur_lane] < 0:
			var dist := gz - front_z
			if dist > -1.0 and dist < 54.0:
				needs_dodge = true
				hard_stop_z = minf(hard_stop_z, gz - 2.0 - dims.y)
				if dist < 24.0:
					target_spd = minf(target_spd, maxf(0.0, (dist - 5.0) * 0.65))
					braking = true

	# Also respect emergency vehicles (ambulance / DPS) ahead on same lane!
	for ev: Dictionary in emergency_vehicles:
		if bool(ev.resolved) or not is_instance_valid(ev.get("node")):
			continue
		var en: Node3D = ev.node
		if absf(en.position.x - vx) < 1.95:
			var dist_ev := (en.position.z - 2.6) - front_z
			if dist_ev > -1.0 and dist_ev < 34.0:
				hard_stop_z = minf(hard_stop_z, en.position.z - 3.2 - dims.y)
				target_spd = minf(target_spd, float(ev.speed) * 0.85)
				braking = true

	# Also respect Vice City Police Roadblocks & Pursuers so traffic NEVER clips through blockades!
	for rb: Dictionary in police_roadblocks:
		var rz := float(rb.z)
		for u: Dictionary in rb.units:
			if bool(u.hit) or not is_instance_valid(u.get("node")):
				continue
			var un: Node3D = u.node
			var ux := un.global_position.x
			if absf(ux - vx) < 2.1:
				var dist_rb := (rz - 2.6) - front_z
				if dist_rb > -1.0 and dist_rb < 60.0:
					needs_dodge = true
					hard_stop_z = minf(hard_stop_z, rz - 3.2 - dims.y)
					if dist_rb < 30.0:
						target_spd = minf(target_spd, maxf(0.0, (dist_rb - 5.5) * 0.6))
						braking = true
	for pp: Dictionary in police_pursuers:
		if bool(pp.hit) or not is_instance_valid(pp.get("node")):
			continue
		var pn: Node3D = pp.node
		if absf(pn.position.x - vx) < 2.0:
			var dist_pp := (pn.position.z - 2.4) - front_z
			if dist_pp > -1.0 and dist_pp < 34.0:
				needs_dodge = true
				hard_stop_z = minf(hard_stop_z, pn.position.z - 3.0 - dims.y)
				target_spd = minf(target_spd, minf(float(pp.speed), maxf(0.0, (dist_pp - 4.0) * 0.7)))
				braking = true

	# Also brake and stop calmly at red/yellow traffic light STOP-lines!
	for tl: Dictionary in traffic_lights:
		if bool(tl.resolved) or String(tl.phase) == "green":
			continue
		var stop_z := float(tl.z) - 5.5
		var dist_tl := stop_z - front_z
		if dist_tl > -1.0 and dist_tl < 42.0:
			hard_stop_z = minf(hard_stop_z, stop_z - 0.8 - dims.y)
			if dist_tl < 30.0:
				target_spd = minf(target_spd, maxf(0.0, (dist_tl - 3.0) * 0.65))
				braking = true

	# 2. Check slower vehicle ahead on same lane (match speed calmly — NO overtaking weave!)
	var lead_spd := cruise_spd
	for other: Dictionary in vehicles:
		if other == v or bool(other.smashed) or not is_instance_valid(other.get("node")):
			continue
		var on: Node3D = other.node
		if absf(on.position.x - vx) < (dims.x + float(other.dims.x)) * 0.96:
			var gap := (on.position.z - float(other.dims.y)) - front_z
			if gap > -0.5 and gap < 28.0:
				lead_spd = minf(lead_spd, float(other.speed))
				if gap < 14.0:
					target_spd = minf(target_spd, maxf(0.0, lead_spd - (14.0 - gap) * 0.65))
					braking = true
				else:
					target_spd = minf(target_spd, lead_spd)
				hard_stop_z = minf(hard_stop_z, on.position.z - float(other.dims.y) - 6.5 - dims.y)

	# 3. Calm lane-shift ONLY for real obstacle/ramp/blocked-gate avoidance:
	#    - NEVER start a lane change when the player is closer than PLAYER_SAFE_FREEZE_DIST (48m)!
	#    - Max 1 lane change per vehicle (no zig-zagging!).
	var player_dist := vz - player_z
	var safe_from_player := player_dist >= PLAYER_SAFE_FREEZE_DIST or player_dist < -12.0
	if needs_dodge and safe_from_player and shifts_done < 1 and shift_cd <= 0.0 and not bool(v.get("wants_shift", false)):
		var best_target := -1
		var dirs := [-1, 1]
		if _rng.randf() < 0.5:
			dirs = [1, -1]
		for d: int in dirs:
			var cand := cur_lane + d
			if cand < 0 or cand >= GameConfig.LANE_COUNT:
				continue
			if _is_adjacent_lane_safe_for_ai(v, cand, vz):
				best_target = cand
				break
		if best_target >= 0:
			v.wants_shift = true
			v.shift_target = best_target
			v.blinker_t = 0.0
			v.shift_dir = best_target - cur_lane
			v.urgent_dodge = true

	# 4. Animate blinkers & perform lane shift
	var signal_side := 0
	if bool(v.get("wants_shift", false)):
		var target_l: int = int(v.shift_target)
		var shift_dir: int = int(sign(target_l - cur_lane))
		if shift_dir == 0:
			shift_dir = int(v.get("shift_dir", 1))
		v.blinker_t = float(v.blinker_t) + delta
		# The first pulse precedes the lane change, including urgent evasive moves.
		if fmod(float(v.blinker_t), 0.64) < 0.34:
			signal_side = shift_dir
		var wait_time := 0.28 if bool(v.get("urgent_dodge", false)) else 0.75
		if float(v.blinker_t) >= wait_time:
			var tx := GameConfig.lane_x(target_l)
			var dx := tx - n.position.x
			var move_rate := 5.2 if bool(v.get("urgent_dodge", false)) else 3.8
			n.position.x = lerpf(n.position.x, tx, clampf(delta * move_rate, 0.0, 1.0))
			n.rotation.y = lerpf(n.rotation.y, clampf(dx * 0.10, -0.22, 0.22), clampf(delta * 8.0, 0.0, 1.0))
			if absf(n.position.x - tx) < 0.09:
				n.position.x = tx
				n.rotation.y = 0.0
				v.lane = target_l
				v.wants_shift = false
				v.urgent_dodge = false
				v.shifts_done = int(v.get("shifts_done", 0)) + 1
				v.shift_cooldown = 4.0
				signal_side = 0
	else:
		n.rotation.y = lerpf(n.rotation.y, 0.0, clampf(delta * 7.0, 0.0, 1.0))

	# 5. Smooth accel/brake + hard no-clip clamp against obstacle/car ahead
	if not braking and not active_gate.is_empty():
		var gz_flow := float(active_gate.z)
		if vz > gz_flow - 48.0 and vz < gz_flow + 18.0:
			target_spd += 9.0
	var rate := 12.0 if braking else 3.5
	cur_spd = lerpf(cur_spd, maxf(0.0, target_spd), clampf(delta * rate, 0.0, 1.0))
	var next_z := vz + cur_spd * delta
	if next_z > hard_stop_z and hard_stop_z < INF:
		next_z = maxf(vz, hard_stop_z)
		cur_spd = minf(cur_spd, maxf(0.0, (hard_stop_z - vz) / maxf(delta, 0.001)))
		braking = true
	n.position.z = next_z
	v.speed = cur_spd

	var mat: ShaderMaterial = v.body_mat
	mat.set_shader_parameter("wheel_distance", next_z)
	if signal_side != v.signal_side:
		v.signal_side = signal_side
		mat.set_shader_parameter("left_on", signal_side < 0)
		mat.set_shader_parameter("right_on", signal_side > 0)
		if v.kind == "tractor":
			v.indicators[0].visible = signal_side < 0
			v.indicators[1].visible = signal_side > 0
	_set_traffic_lights(v, night, braking or cur_spd < 0.8)


func _set_traffic_lights(v: Dictionary, night: bool, stop: bool) -> void:
	if v.head_pool.visible == night and v.braking == stop:
		return
	v.head_pool.visible = night
	v.head_lights.visible = night
	v.tail_glow.visible = night or stop
	v.tail_glow.material_override = _brake_pool_mat if stop else _tail_pool_mat
	v.body_mat.set_shader_parameter("headlamps_on", night)
	v.braking = stop
	v.body_mat.set_shader_parameter("braking", stop)
	# Share one pair of lenses between running lights and the brighter stop lights.
	v.stop_lamps.visible = night or stop
	for lens: MeshInstance3D in v.stop_lamps.get_children():
		lens.material_override = null if stop else _tail_marker


func _is_adjacent_lane_safe_for_ai(self_v: Dictionary, lane_idx: int, vz: float) -> bool:
	var lx := GameConfig.lane_x(lane_idx)
	for other: Dictionary in vehicles:
		if other == self_v or bool(other.smashed) or not is_instance_valid(other.get("node")):
			continue
		var on: Node3D = other.node
		if absf(on.position.x - lx) < 2.2:
			var d := on.position.z - vz
			if d > -14.0 and d < 28.0:
				return false
	for o: Dictionary in obstacles:
		if bool(o.hit) or not is_instance_valid(o.get("node")):
			continue
		if absf(GameConfig.lane_x(int(o.lane)) - lx) < 1.95:
			var d := float(o.z) - vz
			if d > -8.0 and d < 46.0:
				return false
	for r: Dictionary in ramps:
		if not is_instance_valid(r.get("node")):
			continue
		var rn: Node3D = r.node
		if absf(rn.position.x - lx) < 1.95:
			var d := rn.position.z - vz
			if d > -8.0 and d < 44.0:
				return false
	if not active_gate.is_empty():
		var gz := float(active_gate.z)
		var l2a: Array[int] = active_gate.lane_to_answer
		if lane_idx >= 0 and lane_idx < l2a.size() and l2a[lane_idx] < 0:
			var d := gz - vz
			if d > -6.0 and d < 48.0:
				return false
	for rb: Dictionary in police_roadblocks:
		var rz := float(rb.z)
		var d_rb := rz - vz
		if d_rb > -10.0 and d_rb < 46.0:
			var bls: Array = rb.get("blocked_lanes", [])
			if lane_idx in bls:
				return false
	return true


func _is_lane_clear_for_spawn(lane_idx: int, z: float, back_margin: float = 16.0, front_margin: float = 16.0) -> bool:
	var lx := GameConfig.lane_x(lane_idx)
	for v: Dictionary in vehicles:
		if bool(v.smashed) or not is_instance_valid(v.get("node")):
			continue
		var vn: Node3D = v.node
		if absf(vn.position.x - lx) < 2.2:
			var d := vn.position.z - z
			if d > -back_margin and d < front_margin:
				return false
	for o: Dictionary in obstacles:
		if bool(o.hit) or not is_instance_valid(o.get("node")):
			continue
		if int(o.lane) == lane_idx:
			var d := float(o.z) - z
			if d > -back_margin and d < front_margin:
				return false
	for r: Dictionary in ramps:
		if not is_instance_valid(r.get("node")):
			continue
		var rn: Node3D = r.node
		if absf(rn.position.x - lx) < 2.0:
			var d := rn.position.z - z
			if d > -back_margin and d < front_margin:
				return false
	for rb: Dictionary in police_roadblocks:
		for u: Dictionary in rb.get("units", []):
			if bool(u.get("hit", false)):
				continue
			if int(u.get("lane", -1)) == lane_idx:
				var uz := float(rb.z) + float(u.get("z_off", 0.0))
				var d := uz - z
				if d > -back_margin and d < front_margin:
					return false
	return true


func _smash_vehicle(v: Dictionary, player_x: float, launch_y: float = 14.5) -> void:
	v.smashed = true
	v.tail_glow.hide()
	v.head_pool.hide()
	if is_instance_valid(v.get("node")):
		spawn_burst_vfx((v.node as Node3D).global_position + Vector3(0.0, 1.0, 0.0), Color("#FF7A00"), 14, 11.0)
	var dir_x := 1.0 if float(v.node.position.x) >= player_x else -1.0
	v.vel = Vector3(dir_x * _rng.randf_range(7.0, 14.0), launch_y, _rng.randf_range(12.0, 26.0))
	v.spin = Vector3(_rng.randf_range(4.0, 9.0), _rng.randf_range(-8.0, 8.0), _rng.randf_range(-7.0, 7.0))


func _spawn_ahead(player: PlayerController, pz: float) -> void:
	var horizon := pz + 240.0

	# Balanced, comfortable traffic waves (respects Debug traffic_density_mode!)
	while _next_traffic_z < horizon:
		var in_gate_clear := not active_gate.is_empty() and _next_traffic_z > float(active_gate.z) - 80.0 and _next_traffic_z < float(active_gate.z) + 35.0
		var near_rb := false
		for rb: Dictionary in police_roadblocks:
			if absf(_next_traffic_z - float(rb.z)) < 26.0:
				near_rb = true
				break
		var gap_start := 46.0
		var gap_end := 32.0
		var max_blocked := 2
		if has_active_question():
			gap_start = 66.0
			gap_end = 56.0
			max_blocked = 1
		elif vice_city_mode or traffic_density_mode == "low":
			if vice_city_mode and vice_scenario == "slalom":
				gap_start = 74.0
				gap_end = 96.0
			elif vice_city_mode and vice_scenario == "chase":
				gap_start = 66.0
				gap_end = 84.0
			else:
				gap_start = 62.0
				gap_end = 46.0
			max_blocked = 1
		elif active_branch == "express":
			gap_start = 58.0
			gap_end = 46.0
			max_blocked = 1
		elif traffic_density_mode == "high":
			gap_start = 28.0
			gap_end = 20.0
			max_blocked = 3
		if not in_gate_clear and not near_rb:
			var density := 1
			if has_active_question():
				density = 1
			elif _surge_waves_left > 0:
				density = 2
				max_blocked = 3
				_surge_waves_left -= 1
			elif traffic_density_mode == "high":
				density = _rng.randi_range(1, 2)
			elif traffic_density_mode == "normal" and player.distance_m > 180.0:
				density = 2 if _rng.randf() < 0.35 else 1
			var lanes_order := [0, 1, 2, 3]
			lanes_order.shuffle()
			for k in mini(density, 2):
				var tz := _next_traffic_z + _rng.randf_range(-3.0, 3.0)
				if _is_inside_bus_lane(lanes_order[k], tz):
					continue
				if vice_city_mode and vice_scenario == "slalom":
					var in_ring := false
					for vr: Dictionary in vice_rings:
						if int(vr.get("lane", -1)) == lanes_order[k] and absf(float(vr.get("z", -99999.0)) - tz) < 22.0:
							in_ring = true
							break
					if in_ring:
						continue
				if _count_blocked_lanes_near(tz, 20.0) >= max_blocked:
					break
				if _is_lane_clear_for_spawn(lanes_order[k], tz, 26.0, 28.0):
					_spawn_traffic_car(lanes_order[k], tz)
		var gap := lerpf(gap_start, gap_end, clampf(player.distance_m / 2400.0, 0.0, 1.0))
		if _surge_waves_left > 0:
			gap = 22.0
		_next_traffic_z += gap + _rng.randf_range(-3.0, 6.0)

	# Roadwork obstacles (sparser during active questions, disabled in Vice City & tunnel portals!)
	while _next_obstacle_z < horizon:
		var near_gate := not active_gate.is_empty() and _next_obstacle_z > float(active_gate.z) - 90.0 and _next_obstacle_z < float(active_gate.z) + 36.0
		if not near_gate and not _is_near_road_event(_next_obstacle_z, 26.0, 18.0) and not _is_near_tunnel_portal(_next_obstacle_z, 28.0) and not vice_city_mode:
			var obs_lane := _rng.randi_range(0, GameConfig.LANE_COUNT - 1)
			if not _is_inside_bus_lane(obs_lane, _next_obstacle_z) and _is_lane_clear_for_spawn(obs_lane, _next_obstacle_z, 32.0, 20.0):
				_spawn_roadwork(obs_lane, _next_obstacle_z)
		_next_obstacle_z += _rng.randf_range(125.0, 195.0) if has_active_question() else _rng.randf_range(68.0, 118.0)

	# Jump ramps (frequent high-flying stunt arcs in Vice City!)
	while _next_ramp_z < horizon:
		var near_gate := not active_gate.is_empty() and absf(_next_ramp_z - float(active_gate.z)) < 68.0
		if not near_gate and not _is_near_road_event(_next_ramp_z, 26.0, 18.0):
			var r_lane := _rng.randi_range(0, GameConfig.LANE_COUNT - 1)
			if not _is_inside_bus_lane(r_lane, _next_ramp_z) and _is_lane_clear_for_spawn(r_lane, _next_ramp_z, 26.0, 20.0):
				var rid := _spawn_ramp(r_lane, _next_ramp_z)
				var arc_cnt := 7 if vice_city_mode else 5
				for k in arc_cnt:
					var arc_t := float(k) / float(arc_cnt - 1)
					_spawn_coin(GameConfig.lane_x(r_lane), 1.4 + sin(arc_t * PI) * (3.6 if vice_city_mode else 3.1), _next_ramp_z + 6.0 + float(k) * 5.0, rid)
		if vice_city_mode:
			match vice_scenario:
				"slalom":
					_next_ramp_z += _rng.randf_range(90.0, 120.0)
				"chase":
					_next_ramp_z += _rng.randf_range(95.0, 130.0)
				_:
					_next_ramp_z += _rng.randf_range(50.0, 72.0)
		else:
			_next_ramp_z += _rng.randf_range(125.0, 195.0)

	# 3D Star lines (never inside Bus Lane A or active gate columns; lush festival waves in Vice City!)
	while _next_coin_z < horizon:
		var c_lane := _rng.randi_range(0, GameConfig.LANE_COUNT - 1)
		var gate_safe := active_gate.is_empty() or absf(_next_coin_z - float(active_gate.z)) > 16.0
		var c_cnt := 7 if (vice_city_mode and vice_scenario == "festival") else 4
		# Reserve the entire trail so it cannot point into a closed answer lane.
		var row_z := _next_coin_z
		if has_active_question() and active_gate.lane_to_answer[c_lane] < 0 and row_z < float(active_gate.z):
			row_z = minf(row_z, float(active_gate.z) - 16.0 - float(c_cnt - 1) * 4.2)
		if gate_safe and not _is_inside_bus_lane(c_lane, row_z) and _is_lane_clear_for_spawn(c_lane, row_z, 8.0, float(c_cnt) * 4.2 + 8.0):
			for k in c_cnt:
				_spawn_coin(GameConfig.lane_x(c_lane), 0.9, row_z + float(k) * 4.2)
		if vice_city_mode and vice_scenario == "festival":
			_next_coin_z += _rng.randf_range(16.0, 24.0)
		elif vice_city_mode:
			_next_coin_z += _rng.randf_range(36.0, 52.0)
		else:
			_next_coin_z += _rng.randf_range(44.0, 74.0)

	# Vice City scenario-specific spawns (Neon Slalom Rings / Miami Police Chase Roadblocks & Pursuers!)
	if vice_city_mode and vice_scenario == "slalom":
		while _next_vice_ring_z < horizon:
			var r_l := _rng.randi_range(0, GameConfig.LANE_COUNT - 1)
			_spawn_vice_ring(r_l, _next_vice_ring_z)
			for k in 4:
				_spawn_coin(GameConfig.lane_x(r_l), 0.9, _next_vice_ring_z - 16.0 + float(k) * 4.0)
			_next_vice_ring_z += _rng.randf_range(46.0, 60.0)
	elif vice_city_mode and vice_scenario == "chase":
		while _next_roadblock_z < horizon:
			_spawn_police_roadblock(_next_roadblock_z)
			_next_roadblock_z += _rng.randf_range(85.0, 112.0)
		while _next_pursuer_z < horizon:
			var pl := _rng.randi_range(0, GameConfig.LANE_COUNT - 1)
			var rb_conflict := false
			for rb: Dictionary in police_roadblocks:
				if absf(_next_pursuer_z - float(rb.z)) < 26.0:
					rb_conflict = true
					break
			if not rb_conflict and _is_lane_clear_for_spawn(pl, _next_pursuer_z, 22.0, 22.0):
				_spawn_police_pursuer(pl, _next_pursuer_z)
			_next_pursuer_z += _rng.randf_range(68.0, 92.0)

	# Repair hearts when damaged
	while _next_heart_z < horizon:
		if player.hp < player.max_hp:
			_spawn_heart(_rng.randi_range(0, GameConfig.LANE_COUNT - 1), _next_heart_z)
		_next_heart_z += _rng.randf_range(180.0, 260.0)

	# PDD Question Bonus Capsules (respects Road Director reservation — never overlaps events!)
	if not suppress_auto_capsules and not vice_city_mode and active_branch.is_empty() and not has_active_question() and capsules.is_empty() and _next_capsule_z < horizon:
		var cap_z := maxf(maxf(_next_capsule_z, pz + 42.0), _director_reserved_until_z)
		if cap_z < horizon:
			var q_lane := _rng.randi_range(0, GameConfig.LANE_COUNT - 1)
			for try_l in GameConfig.LANE_COUNT:
				var cand := (q_lane + try_l) % GameConfig.LANE_COUNT
				if not _is_inside_bus_lane(cand, cap_z) and _clearance_distance(cand, cap_z - 18.0) > 22.0:
					q_lane = cand
					break
			_spawn_capsule(q_lane, cap_z)
			_director_reserved_until_z = maxf(_director_reserved_until_z, cap_z + 125.0)
			_next_capsule_z = cap_z + (_rng.randf_range(110.0, 145.0) if exam_mode else _rng.randf_range(190.0, 245.0))

	# Direct road power-up pickups (Shield / Magnet / Nitro)
	while _next_powerup_z < horizon:
		var near_gate_pu := not active_gate.is_empty() and absf(_next_powerup_z - float(active_gate.z)) < 58.0
		if not near_gate_pu and not _is_near_road_event(_next_powerup_z, 24.0, 16.0):
			var pu_lane := _rng.randi_range(0, GameConfig.LANE_COUNT - 1)
			if not _is_inside_bus_lane(pu_lane, _next_powerup_z) and _is_lane_clear_for_spawn(pu_lane, _next_powerup_z, 18.0, 18.0):
				var kinds := ["shield", "magnet", "nitro_ram"]
				_spawn_powerup(pu_lane, _next_powerup_z, kinds[_rng.randi() % kinds.size()])
		_next_powerup_z += _rng.randf_range(240.0, 340.0)

	# Temporary Road Branch props ("express" chevrons, "star_lane" waves, "detour" chicane barriers)
	if not active_branch.is_empty():
		while _next_branch_prop_z < horizon:
			if active_branch == "express":
				_spawn_branch_chevron(_next_branch_prop_z)
				_next_branch_prop_z += 28.0
			elif active_branch == "star_lane":
				var sl := _rng.randi_range(0, GameConfig.LANE_COUNT - 1)
				for k in 5:
					_spawn_coin(GameConfig.lane_x(sl), 0.9, _next_branch_prop_z + float(k) * 4.2)
				_next_branch_prop_z += 24.0
			elif active_branch == "detour":
				_spawn_detour_barriers(_next_branch_prop_z)
				_next_branch_prop_z += _rng.randf_range(38.0, 48.0)

	# Weather-Gated Puddles (rain/drizzle/mist/storm) & Winter Ice — never inside tunnel or near portal!
	while _next_puddle_z < horizon:
		var near_gate_pd := not active_gate.is_empty() and absf(_next_puddle_z - float(active_gate.z)) < 68.0
		if not near_gate_pd and not _is_near_road_event(_next_puddle_z, 22.0, 14.0) and not _is_tunnel_or_portal(_next_puddle_z, 24.0) and not vice_city_mode and not surface_hazard_mode.is_empty():
			var pd_lane := _rng.randi_range(0, GameConfig.LANE_COUNT - 1)
			if not _is_inside_bus_lane(pd_lane, _next_puddle_z) and _is_lane_clear_for_spawn(pd_lane, _next_puddle_z, 14.0, 14.0):
				_spawn_puddle(pd_lane, _next_puddle_z, surface_hazard_mode == "ice")
		if has_active_question():
			_next_puddle_z += _rng.randf_range(185.0, 255.0)
		else:
			_next_puddle_z += _rng.randf_range(120.0, 195.0) if not surface_hazard_mode.is_empty() else _rng.randf_range(155.0, 220.0)

	# Rotating PDD road events (strictly coordinated by Road Director — zero overlaps & no tunnel portal clipping!)
	if not has_active_question() and active_branch.is_empty() and _next_event_z < horizon and not vice_city_mode:
		var ev_z := maxf(maxf(_next_event_z, pz + 78.0), _director_reserved_until_z)
		if ev_z < horizon:
			var pool := ["speed_camera", "emergency", "bus_lane", "fork", "traffic_light"]
			if _is_tunnel_or_portal(ev_z, 45.0):
				pool.erase("traffic_light")
				pool.erase("fork")
			if zone_resolver.is_valid() and String(zone_resolver.call(ev_z)) != "city":
				pool.erase("bus_lane")
			pool.erase(_last_event_kind)
			if pool.is_empty():
				pool.append("speed_camera")
			var chosen_ev: String = pool[_rng.randi() % pool.size()]
			_last_event_kind = chosen_ev
			var ev_len := 35.0
			match chosen_ev:
				"speed_camera":
					_spawn_speed_camera(ev_z, _compute_camera_limit(player))
				"emergency":
					_spawn_emergency_vehicle(_rng.randi_range(0, GameConfig.LANE_COUNT - 1), ev_z + 18.0)
				"bus_lane":
					_spawn_bus_lane(ev_z)
					ev_len = 96.0
				"fork":
					_spawn_fork_gate(ev_z)
				"traffic_light":
					_spawn_traffic_light(ev_z)
			_director_reserved_until_z = maxf(_director_reserved_until_z, ev_z + ev_len + 105.0)
			_next_event_z = ev_z + ev_len + _rng.randf_range(165.0, 235.0)

	# Vice City Bonus Portal (rare jackpot: ~35% chance every 1800-2400m; never during active branch or near traffic!)
	if not vice_city_mode and active_branch.is_empty() and not has_active_question() and portals.is_empty() and _next_portal_z < horizon:
		var p_z := maxf(_next_portal_z, pz + 52.0)
		var p_lane := _rng.randi_range(0, GameConfig.LANE_COUNT - 1)
		if _rng.randf() < 0.35 and _is_lane_clear_for_spawn(p_lane, p_z, 28.0, 28.0):
			_spawn_portal(p_lane, p_z)
		_next_portal_z = p_z + _rng.randf_range(1800.0, 2400.0)


func _is_tunnel_or_portal(z: float, margin: float = 35.0) -> bool:
	if not zone_resolver.is_valid():
		return false
	return String(zone_resolver.call(z)) == "tunnel" \
		or String(zone_resolver.call(z - margin)) == "tunnel" \
		or String(zone_resolver.call(z + margin)) == "tunnel"


func _is_near_tunnel_portal(z: float, margin: float = 28.0) -> bool:
	if not zone_resolver.is_valid():
		return false
	var cur := String(zone_resolver.call(z))
	return String(zone_resolver.call(z - margin)) != cur or String(zone_resolver.call(z + margin)) != cur


func _is_near_road_event(z: float, before: float = 26.0, after: float = 18.0) -> bool:
	if not active_gate.is_empty():
		var gz := float(active_gate.z)
		if z >= gz - before - 24.0 and z <= gz + after + 16.0:
			return true
	for arr in [traffic_lights, speed_cameras, fork_gates]:
		for item: Dictionary in arr:
			var ez := float(item.get("z", -999999.0))
			if z >= ez - before and z <= ez + after:
				return true
	for rb: Dictionary in police_roadblocks:
		var rbz := float(rb.get("z", -999999.0))
		if z >= rbz - (before + 8.0) and z <= rbz + (after + 4.0):
			return true
	for vr: Dictionary in vice_rings:
		var vrz := float(vr.get("z", -999999.0))
		if z >= vrz - before and z <= vrz + after:
			return true
	return false


func _resolve_gantry_z(z: float, min_sep: float = 48.0) -> float:
	var out_z := z
	for pass_i in 3:
		var shifted := false
		for arr in [traffic_lights, speed_cameras, fork_gates]:
			for item: Dictionary in arr:
				var ez := float(item.get("z", -999999.0))
				if absf(out_z - ez) < min_sep:
					out_z = maxf(out_z, ez + min_sep + 8.0)
					shifted = true
		if not shifted:
			break
	return out_z


func _remove_ramp_at(idx: int) -> void:
	if idx < 0 or idx >= ramps.size():
		return
	var rd: Dictionary = ramps[idx]
	var rid: int = int(rd.get("id", -1))
	var rn: Node3D = rd.get("node")
	if is_instance_valid(rn):
		rn.queue_free()
	ramps.remove_at(idx)
	if rid > 0:
		for ci in range(coins.size() - 1, -1, -1):
			if int(coins[ci].get("ramp_id", -1)) == rid:
				var cn: Node3D = coins[ci].get("node")
				if is_instance_valid(cn):
					cn.queue_free()
				coins.remove_at(ci)


func _cleanup_orphan_air_coins() -> void:
	for ci in range(coins.size() - 1, -1, -1):
		var cd: Dictionary = coins[ci]
		var cn: Node3D = cd.get("node")
		if not is_instance_valid(cn):
			coins.remove_at(ci)
			continue
		if cn.position.y <= 1.25 and not bool(cd.get("airborne", false)):
			continue
		var rid: int = int(cd.get("ramp_id", -1))
		var has_support := false
		for rd: Dictionary in ramps:
			var rn: Node3D = rd.get("node")
			if not is_instance_valid(rn):
				continue
			if rid > 0 and int(rd.get("id", -1)) != rid:
				continue
			if absf(rn.position.x - cn.position.x) < 1.85 and cn.position.z >= rn.position.z + 1.0 and cn.position.z <= rn.position.z + 46.0:
				has_support = true
				break
		if not has_support:
			cn.queue_free()
			coins.remove_at(ci)


func _is_coin_spot_blocked(x: float, y: float, z: float) -> bool:
	if y > 1.35:
		return false
	for o: Dictionary in obstacles:
		if bool(o.get("hit", false)):
			continue
		if absf(GameConfig.lane_x(int(o.get("lane", -1))) - x) < 1.85 and absf(float(o.get("z", 0.0)) - z) < 5.8:
			return true
	for rb: Dictionary in police_roadblocks:
		for u: Dictionary in rb.get("units", []):
			if bool(u.get("hit", false)):
				continue
			var uz := float(rb.z) + float(u.get("z_off", 0.0))
			if absf(GameConfig.lane_x(int(u.get("lane", -1))) - x) < 1.85 and absf(uz - z) < 5.8:
				return true
	for r: Dictionary in ramps:
		var rn: Node3D = r.get("node")
		if is_instance_valid(rn) and absf(rn.position.x - x) < 1.85 and absf(rn.position.z - z) < 4.5:
			return true
	return false


func _clear_coins_at_barrier(lane_idx: int, z: float, half_z: float = 5.8) -> void:
	var lx := GameConfig.lane_x(lane_idx)
	for ci in range(coins.size() - 1, -1, -1):
		var cn: Node3D = coins[ci].get("node")
		if not is_instance_valid(cn):
			coins.remove_at(ci)
			continue
		if cn.position.y <= 1.35 and absf(cn.position.x - lx) < 1.85 and absf(cn.position.z - z) <= half_z:
			cn.queue_free()
			coins.remove_at(ci)


func _clear_props_around_event(z: float, before: float = 22.0, after: float = 14.0) -> void:
	for i in range(obstacles.size() - 1, -1, -1):
		var d: Dictionary = obstacles[i]
		var n: Node3D = d.get("node")
		if is_instance_valid(n):
			var dz := n.position.z - z
			if dz >= -before and dz <= after:
				n.queue_free()
				obstacles.remove_at(i)
	for i in range(ramps.size() - 1, -1, -1):
		var rd: Dictionary = ramps[i]
		var rn: Node3D = rd.get("node")
		if is_instance_valid(rn):
			var dz := rn.position.z - z
			if dz >= -before and dz <= after:
				_remove_ramp_at(i)
	_cleanup_orphan_air_coins()


func _is_inside_bus_lane(lane_idx: int, z: float) -> bool:
	if lane_idx != 3:
		return false
	for bl: Dictionary in bus_lanes:
		if z >= float(bl.z_start) - 10.0 and z <= float(bl.z_end) + 10.0:
			return true
	return false


func spawn_penalty_speed_check(player: PlayerController) -> int:
	var check_z := player.position.z + 78.0
	var lim := _compute_camera_limit(player)
	_spawn_speed_camera(check_z, lim)
	_director_reserved_until_z = maxf(_director_reserved_until_z, check_z + 95.0)
	return lim


func _compute_camera_limit(player: PlayerController) -> int:
	var base_kmh := float(GameConfig.get_car_stats(player.car_tier).base_speed) * 3.6
	return clampi(int(round((base_kmh * 0.72) / 5.0)) * 5, 65, 130)


# Read Live City's baked head/stop lens tags once per model. Wheels can carry
# the same UV2.y value but have UV2.x set. The bike has one central lamp.
func _traffic_lamp_layout(kind: String, mesh: Mesh) -> Dictionary:
	if _traffic_optics.has(kind):
		return _traffic_optics[kind]
	var bins := {}
	for surface in mesh.get_surface_count():
		var data := mesh.surface_get_arrays(surface)
		var vertices: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		var tags: PackedVector2Array = data[Mesh.ARRAY_TEX_UV2]
		for i in tags.size():
			var role := roundi(tags[i].y)
			if tags[i].x > 0.5 or role < 1 or role > 2:
				continue
			var point := vertices[i]
			var key := role if kind == "motorcycle" or point.x > 0.0 else -role
			var box: AABB = bins.get(key, AABB(point, Vector3.ZERO))
			bins[key] = box.expand(point)
	var stops: Array[Vector3] = []
	var heads: Array[Vector3] = []
	var quad := QuadMesh.new()
	quad.material = _stop_glow
	for key: int in bins:
		var bounds: AABB = bins[key]
		if absi(key) == 1:
			heads.append(bounds.get_center())
		else:
			var rear := bounds.get_center()
			rear.z = bounds.position.z
			stops.append(rear)
			quad.size = Vector2.ONE + Vector2(bounds.size.x, bounds.size.y)
	# The tractor has no rear lens tags. Use its two rear mudguards.
	if stops.is_empty():
		var back: float = GameConfig.TRAFFIC_Z_BOUNDS[kind].x
		for side in [-1.0, 1.0]:
			stops.append(Vector3(side * 0.8, 0.95, back))
		quad.size = Vector2(1.2, 1.14)
	_traffic_optics[kind] = {"stops": stops, "heads": heads, "quad": quad}
	return _traffic_optics[kind]


func _pool_material(strength: float, front := false) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/drive/vehicle_spill.gdshader")
	mat.set_shader_parameter("intensity", strength)
	mat.set_shader_parameter("front", front)
	return mat


func _road_pool(parent: Node3D, id: String, mat: Material, extent: Vector2, z: float) -> MeshInstance3D:
	var pool := MeshInstance3D.new()
	pool.name = id
	var key := "rp_%d_%d" % [int(roundf(extent.x * 100.0)), int(roundf(extent.y * 100.0))]
	if not _shared_assets.has(key):
		var plane := PlaneMesh.new()
		plane.size = extent
		_shared_assets[key] = plane
	pool.mesh = _shared_assets[key]
	pool.material_override = mat
	pool.position = Vector3(0.0, 0.06, z)
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pool.visibility_range_end = 66.0
	pool.visible = false
	parent.add_child(pool)
	return pool


func _build_car_visual(kind: String) -> Dictionary:
	var node := ModelFactory.build_traffic_vehicle(kind, Color.WHITE)
	node.hide()
	add_child(node)

	var dims: Vector2 = GameConfig.TRAFFIC_DIMS.get(kind, Vector2(0.95, 2.2))
	var zb: Vector2 = GameConfig.TRAFFIC_Z_BOUNDS.get(kind, Vector2(-dims.y, dims.y))
	var z_back := zb.x
	var z_front := zb.y
	var body := node.get_node("body") as MeshInstance3D
	var body_mat := body.material_override as ShaderMaterial
	var lamps := _traffic_lamp_layout(kind, body.mesh)
	var tails := Node3D.new()
	tails.name = "TailLights"
	tails.visible = false
	node.add_child(tails)
	var heads := Node3D.new()
	heads.name = "HeadLights"
	heads.visible = false
	node.add_child(heads)
	for pos: Vector3 in lamps.stops:
		var stop := MeshInstance3D.new()
		stop.mesh = lamps.quad
		stop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		stop.position = pos - Vector3(0, 0, 0.012)
		stop.rotation.y = PI
		stop.visibility_range_end = 92.0
		tails.add_child(stop)
	var indicators: Array[MeshInstance3D] = []
	if kind == "tractor":
		# The tractor also lacks tagged turn signals.
		for side in [1.0, -1.0]:
			var indicator := Glow.halo(Color("#FFB300"), 0.84, true)
			indicator.position = Vector3(side * 0.8, 1.14, z_back - 0.02)
			indicator.rotation.y = PI
			indicator.visible = false
			indicators.append(indicator)
			node.add_child(indicator)
	for pos: Vector3 in lamps.heads:
		var glow := Glow.halo(Color("#FFF4D2"), 0.82, true)
		glow.position = pos
		glow.visibility_range_end = 52.0
		heads.add_child(glow)
	var tail_glow := _road_pool(node, "TailGlow", _tail_pool_mat, Vector2(dims.x * 3.5, 3.6), z_back - 1.55)
	var head_pool := _road_pool(node, "HeadPool", _head_pool_mat, Vector2(dims.x * 5.5, 10.0), z_front + 4.85)

	return {
		"node": node, "kind": kind, "dims": dims, "body_mat": body_mat,
		"indicators": indicators, "stop_lamps": tails, "head_lights": heads,
		"tail_glow": tail_glow, "head_pool": head_pool,
	}


func _recycle_car(car: Dictionary) -> void:
	var node: Node3D = car.node
	if not is_instance_valid(node) or node.is_queued_for_deletion():
		return
	var spares: Array = _spare_cars.get(car.kind, [])
	if spares.size() >= SPARES_PER_KIND or not _spare_cars.has(car.kind):
		node.queue_free()
		return
	node.hide()
	# Keep only the visual references. Never retain AI, damage or scoring flags.
	spares.append(car.visual)


func _spawn_traffic_car(lane_idx: int, z: float, forced_kind: String = "") -> void:
	var kind := forced_kind
	var paint: Color
	if vice_city_mode and kind.is_empty():
		kind = GameConfig.VICE_TRAFFIC_KINDS[_rng.randi() % GameConfig.VICE_TRAFFIC_KINDS.size()]
		paint = Color(GameConfig.VICE_CAR_COLORS[_rng.randi() % GameConfig.VICE_CAR_COLORS.size()])
	else:
		if kind.is_empty():
			kind = _pick_weighted_traffic_kind()
		paint = Color(TRAFFIC_COLORS[_rng.randi() % TRAFFIC_COLORS.size()])
	var spares: Array = _spare_cars.get(kind, [])
	var visual: Dictionary = _build_car_visual(kind) if spares.is_empty() else spares.pop_back()
	var node: Node3D = visual.node
	node.transform = Transform3D(Basis.IDENTITY, Vector3(GameConfig.lane_x(lane_idx), 0.0, z))
	var body_mat: ShaderMaterial = visual.body_mat
	var rgb := Vector3(paint.r, paint.g, paint.b)
	body_mat.set_shader_parameter("paint_colour", rgb)
	body_mat.set_shader_parameter("cab_colour", rgb)
	body_mat.set_shader_parameter("wheel_distance", z)
	body_mat.set_shader_parameter("left_on", false)
	body_mat.set_shader_parameter("right_on", false)
	for indicator: MeshInstance3D in visual.indicators:
		indicator.hide()
	var spd_rng: Vector2 = GameConfig.TRAFFIC_SPEEDS.get(kind, Vector2(10.0, 15.0))
	var spd := _rng.randf_range(spd_rng.x, spd_rng.y)
	var car := visual.duplicate()
	car.merge({
		"visual": visual,
		"lane": lane_idx,
		"speed": spd,
		"cruise_speed": spd,
		"smashed": false,
		"near_missed": false,
		"vel": Vector3.ZERO,
		"spin": Vector3.ZERO,
		"wants_shift": false,
		"shift_target": lane_idx,
		"shift_dir": 0,
		"shifts_done": 0,
		"shift_cooldown": 0.0,
		"urgent_dodge": false,
		"blinker_t": 0.0,
		"signal_side": 0,
		"braking": true, # Force a full light reset even after a night-time crash.
	})
	_set_traffic_lights(car, false, false)
	node.show()
	vehicles.append(car)


func _spawn_roadwork(lane_idx: int, z: float) -> void:
	## Compact realistic 5-6m road repair micro-site: dark patch + manhole + 3-cone wedge + barrier w/ blinking beacon + PDD 1.25 sign!
	var root := Node3D.new()
	root.name = "RoadworkSite"
	root.position = Vector3(GameConfig.lane_x(lane_idx), 0.0, z)

	# 1. Dark asphalt patch / excavation rim (cached meshes & materials!)
	_cache_shared_assets()
	var rim := MeshInstance3D.new()
	rim.mesh = _shared_assets["rw_rim_m"]
	rim.material_override = _shared_assets["rw_rim_mat"]
	rim.position = Vector3(0.0, 0.032, 0.25)
	rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(rim)

	var patch := MeshInstance3D.new()
	patch.mesh = _shared_assets["rw_pat_m"]
	patch.material_override = _shared_assets["rw_pat_mat"]
	patch.position = Vector3(0.0, 0.038, 0.3)
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(patch)

	# Metallic utility manhole plate inside the patch behind the barrier
	var manhole := MeshInstance3D.new()
	manhole.mesh = _shared_assets["rw_mh_m"]
	manhole.material_override = _shared_assets["rw_mh_mat"]
	manhole.position = Vector3(0.0, 0.05, 1.35)
	manhole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(manhole)

	# 2. Roadwork barrier + blinking amber hazard beacon
	var barrier := ModelFactory.build_parking_prop("roadworks_barrier")
	root.add_child(barrier)

	var beacon := MeshInstance3D.new()
	beacon.mesh = _shared_assets["rw_bc_m"]
	beacon.material_override = _shared_assets["rw_bc_mat"]
	beacon.position = Vector3(0.0, 1.18, 0.0)
	beacon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(beacon)

	# 3. 3-cone tapered warning wedge leading into the repair site
	for cp: Vector3 in [Vector3(0.0, 0.0, -2.55), Vector3(-0.78, 0.0, -1.65), Vector3(0.78, 0.0, -1.65)]:
		var cone := ModelFactory.build_parking_prop("cone")
		cone.position = cp
		root.add_child(cone)

	# The same roadworks sign and vector mask as Live City.
	var post := MeshInstance3D.new()
	post.mesh = _shared_assets["rw_ps_m"]
	post.material_override = _shared_assets["rw_ps_mat"]
	post.position = Vector3(-1.05, 1.02, -0.55)
	root.add_child(post)

	var sign_tex := SignFace.texture("1.25")
	var face := SignFace.picture(sign_tex, Vector3(-1.05, 2.22, -0.62), SignFace.legacy_size("1.25", 1.24))
	root.add_child(face)

	add_child(root)
	_clear_coins_at_barrier(lane_idx, z, 5.8)
	obstacles.append({
		"node": root, "lane": lane_idx, "z": z, "hit": false,
		"vel": Vector3.ZERO, "spin": Vector3.ZERO, "beacon": beacon,
	})


func _spawn_ramp(lane_idx: int, z: float) -> int:
	_clear_coins_at_barrier(lane_idx, z, 4.5)
	var rid := _next_ramp_id
	_next_ramp_id += 1
	var root := Node3D.new()
	root.position = Vector3(GameConfig.lane_x(lane_idx), 0.0, z)

	# Cached wedge ramp mesh & static materials (zero per-spawn SurfaceTool rebuild!)
	_cache_shared_assets()
	var hl := 2.75
	var h := 1.18
	var is_vc := vice_city_mode
	var body := MeshInstance3D.new()
	body.mesh = _shared_assets["ramp_m"]
	body.material_override = _shared_assets["ramp_mat_vc"] if is_vc else _shared_assets["ramp_mat_n"]
	root.add_child(body)

	var slope_angle := -rad_to_deg(atan2(h, hl * 2.0))
	var rail_m: Mesh = _shared_assets["ramp_rail_m"]
	var tip_m: Mesh = _shared_assets["ramp_tip_m"]
	var rail_mat: Material = _shared_assets["ramp_rail_vc_a"] if is_vc else _shared_assets["ramp_rail_n"]
	var rail_mat_alt: Material = _shared_assets["ramp_rail_vc_b"] if is_vc else _shared_assets["ramp_tip_n"]
	for side_x: float in [-1.0, 1.0]:
		var rail := MeshInstance3D.new()
		rail.mesh = rail_m
		rail.material_override = (rail_mat if side_x < 0.0 else rail_mat_alt) if is_vc else rail_mat
		rail.position = Vector3(side_x * 1.20, h * 0.5 + 0.08, 0.0)
		rail.rotation_degrees = Vector3(slope_angle, 0.0, 0.0)
		root.add_child(rail)
		if not is_vc:
			var tip := MeshInstance3D.new()
			tip.mesh = tip_m; tip.material_override = rail_mat_alt
			tip.position = Vector3(side_x * 1.20, h + 0.05, hl - 0.16)
			tip.rotation_degrees = Vector3(slope_angle, 0.0, 0.0)
			root.add_child(tip)

	var smat: Material = _shared_assets["ramp_chev_vc"] if is_vc else _shared_assets["ramp_chev_n"]
	var wing_m: Mesh = _shared_assets["ramp_wing_m"]
	for frac: float in [0.28, 0.56, 0.84]:
		for ws: float in [-1.0, 1.0]:
			var strip := MeshInstance3D.new()
			strip.mesh = wing_m
			strip.material_override = smat
			strip.position = Vector3(ws * 0.34, h * frac + 0.04, lerpf(-hl, hl, frac))
			strip.rotation_degrees = Vector3(slope_angle, ws * 28.0, 0.0)
			strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(strip)

	add_child(root)
	ramps.append({"node": root, "used": false, "id": rid, "lane": lane_idx, "z": z})
	return rid


func _spawn_coin(x: float, y: float, z: float, ramp_id: int = -1) -> bool:
	if _is_coin_spot_blocked(x, y, z):
		return false
	var root := Node3D.new()
	root.position = Vector3(x, y, z)
	add_child(root)
	coins.append({"node": root, "phase": fmod(z * 0.19, TAU), "ramp_id": ramp_id, "airborne": y > 1.25})
	return true


func _spawn_heart(lane_idx: int, z: float) -> void:
	var root := Node3D.new()
	root.name = "RoadHeart"
	root.position = Vector3(GameConfig.lane_x(lane_idx), 1.25, z)
	var heart := _pickups.piece("heart")
	root.add_child(heart)
	add_child(root)
	hearts.append({"node": root, "core": heart, "phase": fmod(z, TAU)})


func _spawn_capsule(lane_idx: int, z: float) -> void:
	var root := Node3D.new()
	root.name = "PDDCapsule"
	root.position = Vector3(GameConfig.lane_x(lane_idx), 0.0, z)
	var spinner := Node3D.new()
	spinner.name = "MascotHero"
	spinner.position.y = 1.30
	spinner.rotation.y = PI
	var mascot := ModelFactory.build_cone_mascot()
	mascot.scale = Vector3.ONE * 0.76
	mascot.position.y = -1.05
	spinner.add_child(mascot)
	root.add_child(spinner)
	add_child(root)
	capsules.append({"node": root, "spinner": spinner, "phase": fmod(z, TAU)})


func _spawn_portal(lane_idx: int, z: float) -> void:
	var root := Node3D.new()
	root.name = "VicePortal"
	root.position = Vector3(GameConfig.lane_x(lane_idx), 0.0, z)
	var arch := _pickups.piece("portal")
	arch.position.y = 1.62
	root.add_child(arch)
	var emblem := _pickups.piece("sunset")
	emblem.position.y = 1.63
	root.add_child(emblem)
	add_child(root)
	portals.append({"node": root, "emblem": emblem})


static func compute_question_answer_time(q: Dictionary) -> float:
	var ans_arr: Array = q.get("answers", [])
	var ans_count := ans_arr.size()
	var has_img: bool = q.get("image") != null and not String(q.get("image")).is_empty()
	var total_chars := str(q.get("question", "")).length()
	for a in ans_arr:
		total_chars += (str(a.get("text", "")) if a is Dictionary else str(a)).length()
	var t := 7.2 + (1.4 if has_img else 0.0) + 0.6 * float(maxi(0, ans_count - 2)) + clampf(float(total_chars) / 145.0, 0.0, 3.4)
	return clampf(t, 8.0, 13.5)


static func compute_question_gate_distance(q: Dictionary, car_tier: int, current_speed: float) -> float:
	var answer_time := compute_question_answer_time(q)
	var base_spd := float(GameConfig.get_car_stats(car_tier).base_speed)
	var speed_ratio := clampf((base_spd - 27.0) / 19.0, 0.0, 1.0)
	var flow_time := answer_time + speed_ratio * 1.8
	var effective_speed := maxf(base_spd, current_speed)
	return clampf(effective_speed * flow_time, 230.0, 740.0)


func trigger_question_now(player: PlayerController, question_bank: QuestionBank, custom_dist: float = -1.0, is_branch_question: bool = false, priority_ids: Array[String] = []) -> void:
	if has_active_question():
		return
	var q := question_bank.next_question(priority_ids)
	if q.is_empty():
		return
	# Smoothly shrink-fade leftover capsules instead of abrupt 1-frame disappearance!
	for cd: Dictionary in capsules:
		cd["fading"] = true
	SoundFX.play_event("question_pickup")
	_last_tick_sec = 99

	var ans_count: int = q.answers.size()
	var answer_time := compute_question_answer_time(q)
	var gate_dist := custom_dist if custom_dist > 20.0 else compute_question_gate_distance(q, player.car_tier, player.speed)
	var gate_z := player.position.z + gate_dist
	# Never pop objects out in front of the player! Only clear beyond the fog horizon.
	var fog_cutoff := player.position.z + 185.0
	var gate_clear_from := maxf(fog_cutoff, gate_z - 55.0)
	var gate_clear_to := gate_z + 32.0

	if gate_clear_to > gate_clear_from:
		for arr in [vehicles, obstacles, puddles, emergency_vehicles, powerups]:
			for ei in range(arr.size() - 1, -1, -1):
				var ed: Dictionary = arr[ei]
				if is_instance_valid(ed.get("node")):
					var ez := (ed.node as Node3D).position.z
					if ez >= gate_clear_from and ez <= gate_clear_to:
						if is_same(arr, vehicles):
							_recycle_car(ed)
						else:
							(ed.node as Node3D).queue_free()
						arr.remove_at(ei)
		for ri in range(ramps.size() - 1, -1, -1):
			var rd: Dictionary = ramps[ri]
			if is_instance_valid(rd.get("node")):
				var rz := (rd.node as Node3D).position.z
				if rz >= gate_clear_from and rz <= gate_clear_to:
					_remove_ramp_at(ri)
		_cleanup_orphan_air_coins()

	# Reserve corridor beyond fog horizon & past gate via Road Director
	var c_max := gate_z + 120.0
	for arr in [speed_cameras, traffic_lights, fork_gates, emergency_vehicles, puddles, powerups]:
		for ei in range(arr.size() - 1, -1, -1):
			var ed: Dictionary = arr[ei]
			if is_instance_valid(ed.get("node")):
				var ez := (ed.node as Node3D).position.z
				if ez >= fog_cutoff and ez <= c_max:
					(ed.node as Node3D).queue_free()
					arr.remove_at(ei)
	for bi in range(bus_lanes.size() - 1, -1, -1):
		var bd: Dictionary = bus_lanes[bi]
		if float(bd.z_start) >= fog_cutoff and float(bd.z_start) <= c_max:
			if is_instance_valid(bd.get("node")):
				(bd.node as Node3D).queue_free()
			bus_lanes.remove_at(bi)
	_next_event_z = maxf(_next_event_z, gate_z + 110.0)
	_director_reserved_until_z = maxf(_director_reserved_until_z, gate_z + 110.0)
	_next_puddle_z = maxf(_next_puddle_z, gate_z + 65.0)

	var layout := build_gate_layout(ans_count, _rng.randi_range(0, 1))
	for ci in range(coins.size() - 1, -1, -1):
		var cn: Node3D = coins[ci].node
		if is_instance_valid(cn) and cn.position.z > fog_cutoff and absf(cn.position.z - gate_z) <= 22.0:
			for li in layout.size():
				if layout[li] < 0 and absf(cn.position.x - GameConfig.lane_x(li)) < 1.6:
					cn.queue_free()
					coins.remove_at(ci)
					break
	_spawn_gate_3d(gate_z, ans_count, layout, q, answer_time, gate_dist, is_branch_question)
	capsule_collected.emit(q, answer_time, gate_z)


func _trigger_question(player: PlayerController, question_bank: QuestionBank) -> void:
	trigger_question_now(player, question_bank)


static func build_gate_layout(ans_count: int, offset_choice: int = 0) -> Array[int]:
	## Returns length-4 array mapping lane 0..3 -> answer index (0..ans_count-1) or -1 (blocked lane).
	if ans_count == 2:
		return [0, 0, 1, 1]
	elif ans_count == 3:
		if offset_choice == 0:
			return [0, 1, 2, -1]
		return [-1, 0, 1, 2]
	return [0, 1, 2, 3]


func _build_gate_visual(ans_count: int, lane_to_answer: Array[int]) -> Dictionary:
	var root := Node3D.new()
	root.name = "AnswerGateArray"
	root.hide()
	add_child(root)

	var gate_panels: Array[Dictionary] = []

	# Overhead crossbar gantry connecting all 4 lanes
	var bar := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(GameConfig.ROAD_HALF * 2.0 + 1.2, 0.55, 0.65)
	bar.mesh = bm
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = GameConfig.DARK_CARD
	bmat.emission_enabled = true
	bmat.emission = Color("#1E2842")
	bmat.emission_energy_multiplier = 0.8
	bar.material_override = bmat
	bar.position = Vector3(0.0, 6.2, 0.0)
	root.add_child(bar)

	var badge_root := Node3D.new()
	root.add_child(badge_root)
	var badge := MeshInstance3D.new()
	var bgm := BoxMesh.new()
	bgm.size = Vector3(5.6, 0.82, 0.25)
	badge.mesh = bgm
	var bg_mat := StandardMaterial3D.new()
	bg_mat.albedo_color = GameConfig.GOLD
	bg_mat.emission_enabled = true
	bg_mat.emission = GameConfig.GOLD
	bg_mat.emission_energy_multiplier = 1.2
	bg_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	badge.material_override = bg_mat
	badge.position = Vector3(0.0, 6.95, -0.25)
	badge_root.add_child(badge)
	var blbl := Label3D.new()
	blbl.text = "СПЕЦ-МАРШРУТ"
	blbl.font = _font_bold
	blbl.font_size = 56
	blbl.pixel_size = 0.011
	blbl.modulate = Color.WHITE
	blbl.outline_modulate = Color("#B06000")
	blbl.outline_size = 8
	blbl.position = Vector3(0.0, 6.95, -0.40)
	blbl.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	badge_root.add_child(blbl)

	if ans_count == 2:
		# 2 double-width gates (lanes 0-1 and lanes 2-3)
		for a_idx in 2:
			var cx := (GameConfig.lane_x(a_idx * 2) + GameConfig.lane_x(a_idx * 2 + 1)) * 0.5
			var panel := _make_gate_panel(cx, GameConfig.LANE_WIDTH * 1.94, a_idx, GameConfig.ACCENT, str(a_idx + 1))
			root.add_child(panel.node)
			gate_panels.append(panel)
	else:
		for l in GameConfig.LANE_COUNT:
			var a_idx: int = lane_to_answer[l]
			var cx := GameConfig.lane_x(l)
			if a_idx < 0:
				# Blocked lane (red roadwork wall + X sign)
				var wall := Node3D.new()
				wall.position = Vector3(cx, 0.0, 0.0)
				var rmat := StandardMaterial3D.new()
				rmat.albedo_color = Color(0.93, 0.23, 0.13, 0.3)
				rmat.emission_enabled = true
				rmat.emission = GameConfig.RED
				rmat.emission_energy_multiplier = 2.2
				rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				rmat.cull_mode = BaseMaterial3D.CULL_DISABLED
				var pm := PlaneMesh.new()
				pm.size = Vector2(GameConfig.LANE_WIDTH - 0.15, 5.2)
				var wi := MeshInstance3D.new()
				wi.mesh = pm
				wi.material_override = rmat
				wi.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
				wi.position = Vector3(0.0, 2.7, 0.0)
				wall.add_child(wi)
				var barr := ModelFactory.build_parking_prop("roadworks_barrier")
				wall.add_child(barr)
				var lbl := Label3D.new()
				lbl.text = "×"
				lbl.font = _font_bold
				lbl.font_size = 118
				lbl.pixel_size = 0.02
				lbl.modulate = Color.WHITE
				lbl.outline_modulate = Color("#A92724")
				lbl.outline_size = 14
				lbl.position = Vector3(0.0, 3.6, -0.3)
				lbl.rotation_degrees = Vector3(0.0, 180.0, 0.0)
				wall.add_child(lbl)
				root.add_child(wall)
			else:
				var panel := _make_gate_panel(cx, GameConfig.LANE_WIDTH * 0.94, a_idx, GameConfig.ACCENT, str(a_idx + 1))
				root.add_child(panel.node)
				gate_panels.append(panel)

	return {"root": root, "panels": gate_panels, "badge": badge_root}


func _spawn_gate_3d(gate_z: float, ans_count: int, lane_to_answer: Array[int], q: Dictionary, answer_time: float, gate_dist: float, is_branch_question: bool = false) -> void:
	_clear_active_gate()
	var visual: Dictionary = _gate_visuals[lane_to_answer]
	var root: Node3D = visual.root
	var gate_panels: Array[Dictionary] = visual.panels
	root.position.z = gate_z
	visual.badge.visible = is_branch_question
	for panel: Dictionary in gate_panels:
		panel.focus = -1.0
		var sheet: StandardMaterial3D = panel.mat
		sheet.albedo_color = Color(GameConfig.ACCENT, 0.24)
		sheet.emission = GameConfig.ACCENT
		sheet.emission_energy_multiplier = 1.35
		panel.pillar_mat.albedo_color = GameConfig.ACCENT
		panel.pillar_mat.emission = GameConfig.ACCENT
	root.show()
	active_gate = {
		"root": root,
		"z": gate_z,
		"lane_to_answer": lane_to_answer,
		"ans_count": ans_count,
		"question": q,
		"panels": gate_panels,
		"answer_time": answer_time,
		"total_dist": gate_dist,
		"resolved": false,
		"is_branch_question": is_branch_question,
	}


func _make_gate_panel(cx: float, width: float, ans_idx: int, col: Color, label_txt: String, label_font_size: int = 112, label_pixel_size: float = 0.022) -> Dictionary:
	var n := Node3D.new()
	n.position = Vector3(cx, 0.0, 0.0)

	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(col.r, col.g, col.b, 0.24)
	pmat.emission_enabled = true
	pmat.emission = col
	pmat.emission_energy_multiplier = 1.35
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var pm := PlaneMesh.new()
	pm.size = Vector2(width, 5.4)
	var sheet := MeshInstance3D.new()
	sheet.mesh = pm
	sheet.material_override = pmat
	sheet.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	sheet.position = Vector3(0.0, 2.75, 0.0)
	n.add_child(sheet)

	# Narrow supports leave the view through the gantry clear.
	var pillar_mat := StandardMaterial3D.new()
	pillar_mat.albedo_color = col
	pillar_mat.emission_enabled = true
	pillar_mat.emission = col
	pillar_mat.emission_energy_multiplier = 3.0
	pillar_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var pill_key := "gp_pill_%d" % int(roundf(width * 100.0))
	if not _shared_assets.has(pill_key):
		var pm_new := BoxMesh.new()
		pm_new.size = Vector3(0.13, 6.2, 0.34)
		_shared_assets[pill_key] = pm_new
	var pill_m: Mesh = _shared_assets[pill_key]
	for side: float in [-1.0, 1.0]:
		var pill := MeshInstance3D.new()
		pill.mesh = pill_m
		pill.material_override = pillar_mat
		pill.position = Vector3(side * (width * 0.5 - 0.065), 3.1, 0.0)
		n.add_child(pill)

	# Numbered plates sit on the same gantry as the fork panels.
	var numbered := label_txt.is_valid_int()
	if numbered:
		var plate := MeshInstance3D.new()
		_cache_shared_assets()
		plate.mesh = _shared_assets["gate_disc_m"]
		plate.material_override = pillar_mat
		plate.rotation.x = PI * 0.5
		plate.position = Vector3(0.0, 3.65, -0.24)
		plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(plate)
	var lbl := Label3D.new()
	lbl.text = label_txt
	lbl.font = _font_bold
	lbl.font_size = label_font_size
	lbl.pixel_size = 0.0175 if numbered else label_pixel_size
	lbl.modulate = Color.WHITE
	lbl.outline_modulate = col.darkened(0.55)
	lbl.outline_size = 0 if numbered else 12
	lbl.position = Vector3(0.0, 3.65, -0.35)
	lbl.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	n.add_child(lbl)

	# A short threshold uses the same colour as the corresponding plate.
	var floor_m := BoxMesh.new()
	floor_m.size = Vector3(width * 0.92, 0.03, 0.44)
	var floor_strip := MeshInstance3D.new()
	floor_strip.mesh = floor_m
	floor_strip.material_override = pillar_mat
	floor_strip.position = Vector3(0.0, 0.06, -0.35)
	n.add_child(floor_strip)

	return {"node": n, "ans_idx": ans_idx, "mat": pmat, "pillar_mat": pillar_mat, "sheet": sheet, "focus": -1.0}


func _focus_gate(lane: int, delta: float) -> void:
	var chosen: int = active_gate.lane_to_answer[lane] if lane >= 0 and lane < active_gate.lane_to_answer.size() else -1
	for panel: Dictionary in active_gate.panels:
		var target := 1.0 if panel.ans_idx == chosen else 0.0
		if panel.focus == target:
			continue
		var focus := target if _reduce_motion or panel.focus < 0.0 else move_toward(float(panel.focus), target, delta * 7.5)
		panel.focus = focus
		var plate: StandardMaterial3D = panel.pillar_mat
		plate.albedo_color = Color("#20324C").lerp(GameConfig.ACCENT, focus)
		plate.emission = plate.albedo_color
		var sheet: StandardMaterial3D = panel.mat
		sheet.albedo_color.a = lerpf(0.055, 0.30, focus)


static func evaluate_gate_lane(lane_idx: int, lane_to_answer: Array[int], correct_idx: int) -> Dictionary:
	var chosen := -1
	if lane_idx >= 0 and lane_idx < lane_to_answer.size():
		chosen = lane_to_answer[lane_idx]
	return {"chosen": chosen, "correct": chosen == correct_idx and chosen >= 0}


func _resolve_gate(player_lane: int) -> void:
	active_gate.resolved = true
	var q: Dictionary = active_gate.question
	var correct_idx := int(q.correct_index)
	var l2a: Array[int] = active_gate.lane_to_answer
	var res := evaluate_gate_lane(player_lane, l2a, correct_idx)
	var chosen: int = int(res.chosen)
	var is_correct: bool = bool(res.correct)

	# Visually burst chosen & correct gates!
	for p: Dictionary in active_gate.panels:
		var a_idx: int = int(p.ans_idx)
		var pmat: StandardMaterial3D = p.mat
		var pillar_mat: StandardMaterial3D = p.pillar_mat
		if a_idx == correct_idx:
			pmat.albedo_color = Color(GameConfig.GREEN.r, GameConfig.GREEN.g, GameConfig.GREEN.b, 0.65)
			pmat.emission = GameConfig.GREEN
			pmat.emission_energy_multiplier = 4.2
			pillar_mat.albedo_color = GameConfig.GREEN
			pillar_mat.emission = GameConfig.GREEN
		elif a_idx == chosen and not is_correct:
			pmat.albedo_color = Color(GameConfig.RED.r, GameConfig.RED.g, GameConfig.RED.b, 0.65)
			pmat.emission = GameConfig.RED
			pmat.emission_energy_multiplier = 4.2
			pillar_mat.albedo_color = GameConfig.RED
			pillar_mat.emission = GameConfig.RED
		else:
			pmat.albedo_color.a = 0.08

	# Celebratory or shatter 3D burst right at the gate!
	var burst_col := GameConfig.GREEN if is_correct else GameConfig.RED
	var gate_pos := Vector3(GameConfig.lane_x(player_lane), 2.2, float(active_gate.z))
	spawn_burst_vfx(gate_pos, burst_col, 20, 12.0)

	_next_capsule_z = float(active_gate.z) + (_rng.randf_range(110.0, 145.0) if exam_mode else _rng.randf_range(165.0, 225.0))
	question_resolved.emit(is_correct, chosen, q)


func _spawn_powerup(lane_idx: int, z: float, kind: String) -> void:
	var root := Node3D.new()
	root.name = "RoadPowerup_%s" % kind
	root.position = Vector3(GameConfig.lane_x(lane_idx), 0.0, z)
	var core := _pickups.piece(kind)
	core.position.y = 1.28
	root.add_child(core)
	add_child(root)
	powerups.append({"node": root, "core": core, "kind": kind, "phase": fmod(z * 0.19 + lane_idx, TAU)})


func _spawn_puddle(lane_idx: int, z: float, is_ice: bool = false) -> void:
	var root := Node3D.new()
	root.name = "RoadIcePatch" if is_ice else "RoadPuddle"
	root.position = Vector3(GameConfig.lane_x(lane_idx), 0.048, z)
	var disc := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(3.15, 6.8)
	disc.mesh = pm
	if _puddle_shader != null:
		var smat := ShaderMaterial.new()
		smat.shader = _puddle_shader
		smat.set_shader_parameter("ice_mode", 1.0 if is_ice else 0.0)
		smat.set_shader_parameter("seed_val", _rng.randf_range(0.0, 100.0))
		disc.material_override = smat
	else:
		var pmat := StandardMaterial3D.new()
		pmat.albedo_color = Color(0.76, 0.90, 0.99, 0.72) if is_ice else Color(0.20, 0.36, 0.54, 0.65)
		pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		disc.material_override = pmat
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(disc)
	add_child(root)
	puddles.append({"node": root, "lane": lane_idx, "z": z, "hit": false, "is_ice": is_ice})


func _spawn_speed_camera(z: float, limit_kmh: int = 75) -> void:
	z = _resolve_gantry_z(z)
	_clear_props_around_event(z, 20.0, 12.0)
	var root := Node3D.new()
	root.name = "SpeedCamera"
	root.position = Vector3(0.0, 0.0, z)

	_cache_shared_assets()
	var post_mat: Material = _shared_assets["sc_post_mat"]
	var post_m: Mesh = _shared_assets["sc_post_m"]
	for sx: float in [-1.0, 1.0]:
		var p := MeshInstance3D.new()
		p.mesh = post_m
		p.material_override = post_mat
		p.position = Vector3(sx * (GameConfig.ROAD_HALF + 0.45), 4.3, 0.0)
		root.add_child(p)
	var bar := MeshInstance3D.new()
	bar.mesh = _shared_assets["sc_bar_m"]
	bar.material_override = post_mat
	bar.position = Vector3(0.0, 8.25, 0.0)
	root.add_child(bar)

	# Overhead crisp circular speed limit sign (cached meshes & materials!)
	var sign_ring := MeshInstance3D.new()
	sign_ring.mesh = _shared_assets["sc_ring_m"]
	sign_ring.material_override = _shared_assets["sc_ring_mat"]
	sign_ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	sign_ring.position = Vector3(0.0, 8.25, -0.25)
	sign_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(sign_ring)

	var sign_face := MeshInstance3D.new()
	sign_face.mesh = _shared_assets["sc_face_m"]
	sign_face.material_override = _shared_assets["sc_face_mat"]
	sign_face.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	sign_face.position = Vector3(0.0, 8.25, -0.26)
	sign_face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(sign_face)

	var lbl := Label3D.new()
	lbl.text = str(limit_kmh)
	lbl.font = _font_bold
	lbl.font_size = 66 if limit_kmh >= 100 else 92
	lbl.outline_size = 0
	lbl.pixel_size = 0.013
	lbl.modulate = Color("#111827")
	lbl.position = Vector3(0.0, 8.25, -0.40)
	lbl.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	root.add_child(lbl)

	# Asphalt radar zone strip + 2 pre-warning deceleration strips (cached static meshes/materials)
	var warn_mat: Material = _shared_assets["sc_warn_mat"]
	var wm: Mesh = _shared_assets["sc_warn_m"]
	for wz: float in [-16.0, -8.0]:
		var wstrip := MeshInstance3D.new()
		wstrip.mesh = wm
		wstrip.material_override = warn_mat
		wstrip.position = Vector3(0.0, 0.052, wz)
		wstrip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(wstrip)

	var zone_mi := MeshInstance3D.new()
	zone_mi.mesh = _shared_assets["sc_zone_m"]
	var zmat := StandardMaterial3D.new()
	zmat.albedo_color = Color(0.93, 0.27, 0.13, 0.55)
	zmat.emission_enabled = true
	zmat.emission = GameConfig.RED
	zmat.emission_energy_multiplier = 1.2
	zmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	zmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	zone_mi.material_override = zmat
	zone_mi.position = Vector3(0.0, 0.055, 0.0)
	zone_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(zone_mi)

	add_child(root)
	speed_cameras.append({"node": root, "z": z, "limit_kmh": limit_kmh, "resolved": false, "zone_mat": zmat})


func _add_flush_livery(root: Node3D, kind: String, stripe_col: Color, with_cross: bool) -> float:
	# Exact body widths excluding side mirrors (measured from GLBs: van=1.027, suv=0.971)
	var is_van := kind == "van"
	var body_hw := 1.032 if is_van else 0.977
	var stripe_y := 0.88 if is_van else 0.82
	var stripe_h := 0.22 if is_van else 0.20
	var stripe_len := 2.55 if is_van else 2.15
	var stripe_z := -0.25 if is_van else -0.15
	var z_back := -2.458 if is_van else -2.253
	var rear_w := 1.82 if is_van else 1.66
	var roof_y := 2.065 if is_van else 1.935

	# Matte painted livery stripe cached by color — ZERO emission & zero shadow pass!
	var col_key := stripe_col.to_html(false)
	if not _livery_mats.has(col_key):
		var sm := StandardMaterial3D.new()
		sm.albedo_color = stripe_col
		sm.roughness = 0.42
		sm.metallic = 0.08
		_livery_mats[col_key] = sm
	var stripe_mat: StandardMaterial3D = _livery_mats[col_key]
	var side_m := BoxMesh.new()
	side_m.size = Vector3(0.024, stripe_h, stripe_len)
	for sx: float in [-1.0, 1.0]:
		var ss := MeshInstance3D.new()
		ss.mesh = side_m; ss.material_override = stripe_mat
		ss.position = Vector3(sx * body_hw, stripe_y, stripe_z)
		ss.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(ss)
	var rear_m := BoxMesh.new()
	rear_m.size = Vector3(rear_w, stripe_h, 0.024)
	var rs := MeshInstance3D.new()
	rs.mesh = rear_m; rs.material_override = stripe_mat
	rs.position = Vector3(0.0, stripe_y, z_back)
	rs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(rs)

	if with_cross:
		var chm := BoxMesh.new(); chm.size = Vector3(0.64, 0.18, 0.028)
		var cvm := BoxMesh.new(); cvm.size = Vector3(0.18, 0.64, 0.028)
		var ch := MeshInstance3D.new(); ch.mesh = chm; ch.material_override = stripe_mat
		ch.position = Vector3(0.0, 1.48, z_back - 0.004); ch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root.add_child(ch)
		var cv := MeshInstance3D.new(); cv.mesh = cvm; cv.material_override = stripe_mat
		cv.position = Vector3(0.0, 1.48, z_back - 0.004); cv.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root.add_child(cv)
	return roof_y


func _add_roof_lightbar(root: Node3D, roof_y: float, bar_z: float) -> Dictionary:
	# Sleek low-profile aerodynamic roof lightbar seated flush on the actual vehicle roof (cached!)
	_cache_shared_assets()
	var housing := MeshInstance3D.new()
	housing.mesh = _shared_assets["lb_hm"]; housing.material_override = _shared_assets["lb_base_mat"]
	housing.position = Vector3(0.0, roof_y + 0.036, bar_z)
	housing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(housing)
	var bm: Mesh = _shared_assets["lb_bm"]
	var bar_r := MeshInstance3D.new()
	var bar_b := MeshInstance3D.new()
	bar_r.mesh = bm; bar_r.material_override = _shared_assets["lb_red_mat"]; bar_r.position = Vector3(0.30, roof_y + 0.068, bar_z)
	bar_b.mesh = bm; bar_b.material_override = _shared_assets["lb_blue_mat"]; bar_b.position = Vector3(-0.30, roof_y + 0.068, bar_z)
	bar_r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bar_b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(bar_r)
	root.add_child(bar_b)
	return {"light_r": bar_r, "light_b": bar_b}


func _spawn_emergency_vehicle(lane_idx: int, z: float) -> void:
	var is_ambulance := _rng.randf() < 0.55
	var kind := "van" if is_ambulance else "suv"
	var root := ModelFactory.build_traffic_vehicle(kind, Color("#F8FAFC"))
	root.name = "EmergencyVehicle"
	root.position = Vector3(GameConfig.lane_x(lane_idx), 0.0, z)

	var stripe_col := Color("#D93025") if is_ambulance else Color("#1D4ED8")
	var roof_y := _add_flush_livery(root, kind, stripe_col, is_ambulance)
	var bars := _add_roof_lightbar(root, roof_y, 0.35 if is_ambulance else 0.05)

	# Choose ONE valid in-bounds adjacent lane direction for the player to clear into!
	# Screen-LEFT is +X (lower lane index), screen-RIGHT is -X (higher lane index).
	var shift_to_right := lane_idx == 0 or (lane_idx < 3 and lane_idx == 1)
	var shift_sign := -1.0 if shift_to_right else 1.0 # world X direction of escape arrow
	var role_txt := "СКОРАЯ" if is_ambulance else "ДПС"
	var tip_txt := (role_txt + "\nУСТУПИ →") if shift_to_right else (role_txt + "\n← УСТУПИ")

	# Subtle pulsing asphalt yield lane strip behind the emergency vehicle guiding the driver out of its lane
	var yield_mat := StandardMaterial3D.new()
	yield_mat.albedo_color = Color(stripe_col.r, stripe_col.g, stripe_col.b, 0.58)
	yield_mat.emission_enabled = true
	yield_mat.emission = stripe_col
	yield_mat.emission_energy_multiplier = 0.85
	yield_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	yield_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	yield_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var wing_m := BoxMesh.new(); wing_m.size = Vector3(0.95, 0.025, 0.24)
	for k in 3:
		var cz := -4.8 - float(k) * 3.8
		for wy: float in [-1.0, 1.0]:
			var seg := MeshInstance3D.new()
			seg.mesh = wing_m; seg.material_override = yield_mat
			seg.position = Vector3(shift_sign * 0.18, 0.055, cz + wy * 0.34)
			seg.rotation_degrees.y = shift_sign * wy * 36.0
			seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(seg)

	# Clean readable badge directly above the roof naming the service & exact lane shift direction
	var tip := Label3D.new()
	tip.text = tip_txt
	tip.font = _font_bold
	tip.font_size = 44
	tip.line_spacing = -4.0
	tip.pixel_size = 0.0105
	tip.modulate = Color.WHITE
	tip.outline_modulate = Color("#0F172A")
	tip.outline_size = 11
	tip.position = Vector3(0.0, roof_y + 1.04, 0.0)
	tip.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	root.add_child(tip)

	add_child(root)
	emergency_vehicles.append({
		"node": root, "lane": lane_idx, "speed": 18.0, "light_r": bars.light_r, "light_b": bars.light_b,
		"yield_mat": yield_mat, "is_ambulance": is_ambulance, "resolved": false, "clock": 0.0, "siren_played": false,
	})


func _spawn_bus_lane(z: float) -> void:
	var length := 96.0
	var root := Node3D.new()
	root.name = "BusLaneZone"
	root.position = Vector3(GameConfig.lane_x(3), 0.04, z + length * 0.5)

	# Clean solid white boundary line separating Bus Lane A from lane 2 (no brown carpet!)
	var line_mi := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(0.20, 0.03, length)
	line_mi.mesh = lm
	var lmat := StandardMaterial3D.new()
	lmat.albedo_color = Color("#FFFFFF")
	lmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	line_mi.material_override = lmat
	line_mi.position = Vector3(GameConfig.LANE_WIDTH * 0.5, 0.015, 0.0)
	line_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(line_mi)

	# Crisp white "A" lane markings directly on the dark asphalt
	for off_z: float in [-length * 0.36, 0.0, length * 0.36]:
		var lbl := Label3D.new()
		lbl.text = "A"
		lbl.font = _font_bold
		lbl.font_size = 128
		lbl.pixel_size = 0.024
		lbl.modulate = Color("#FFFFFF")
		lbl.position = Vector3(0.0, 0.03, off_z)
		lbl.rotation_degrees = Vector3(-90.0, 180.0, 0.0)
		root.add_child(lbl)

	# Authentic PDD 5.14 road sign on a pole at the start of the bus lane
	var pole := MeshInstance3D.new()
	var pm := CylinderMesh.new(); pm.top_radius = 0.08; pm.bottom_radius = 0.08; pm.height = 4.2
	pole.mesh = pm
	var pmat := StandardMaterial3D.new(); pmat.albedo_color = Color("#94A3B8")
	pole.material_override = pmat
	pole.position = Vector3(-GameConfig.LANE_WIDTH * 0.5 - 0.55, 2.1, -length * 0.5)
	root.add_child(pole)

	var frame := MeshInstance3D.new()
	var fm := BoxMesh.new(); fm.size = Vector3(1.52, 1.52, 0.10)
	frame.mesh = fm
	var fmat := StandardMaterial3D.new(); fmat.albedo_color = Color.WHITE; fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	frame.material_override = fmat
	frame.position = Vector3(-GameConfig.LANE_WIDTH * 0.5 - 0.55, 4.1, -length * 0.5)
	root.add_child(frame)

	var sign_blue := MeshInstance3D.new()
	var sbm := BoxMesh.new(); sbm.size = Vector3(1.36, 1.36, 0.12)
	sign_blue.mesh = sbm
	var sbmat := StandardMaterial3D.new(); sbmat.albedo_color = GameConfig.ACCENT; sbmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sign_blue.material_override = sbmat
	sign_blue.position = Vector3(-GameConfig.LANE_WIDTH * 0.5 - 0.55, 4.1, -length * 0.5)
	root.add_child(sign_blue)

	var s_lbl := Label3D.new()
	s_lbl.text = "A\n↓"
	s_lbl.font = _font_bold
	s_lbl.font_size = 76
	s_lbl.pixel_size = 0.0085
	s_lbl.modulate = Color.WHITE
	s_lbl.line_spacing = -18.0
	s_lbl.position = Vector3(-GameConfig.LANE_WIDTH * 0.5 - 0.55, 4.1, -length * 0.5 - 0.10)
	s_lbl.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	root.add_child(s_lbl)

	# Clear stars/barriers inside lane 3 for this segment & spawn 2 real buses!
	for ci in range(coins.size() - 1, -1, -1):
		var cn: Node3D = coins[ci].node
		if is_instance_valid(cn) and absf(cn.position.x - GameConfig.lane_x(3)) < 1.5 and cn.position.z >= z - 8.0 and cn.position.z <= z + length + 8.0:
			cn.queue_free()
			coins.remove_at(ci)
	for oi in range(obstacles.size() - 1, -1, -1):
		var od: Dictionary = obstacles[oi]
		if int(od.lane) == 3 and float(od.z) >= z - 10.0 and float(od.z) <= z + length + 10.0:
			if is_instance_valid(od.get("node")):
				(od.node as Node3D).queue_free()
			obstacles.remove_at(oi)
	for vi in range(vehicles.size() - 1, -1, -1):
		var vd: Dictionary = vehicles[vi]
		if not bool(vd.smashed) and is_instance_valid(vd.get("node")):
			var vn: Node3D = vd.node
			if absf(vn.position.x - GameConfig.lane_x(3)) < 1.8 and vn.position.z >= z - 14.0 and vn.position.z <= z + length + 14.0:
				_recycle_car(vd)
				vehicles.remove_at(vi)
	_spawn_traffic_car(3, z + 20.0, "bus")
	_spawn_traffic_car(3, z + 64.0, "bus")

	add_child(root)
	bus_lanes.append({"node": root, "z_start": z, "z_end": z + length, "violated": false, "resolved": false})


func _make_fork_plaque(cx: float, icon_kind: String, label_txt: String) -> Dictionary:
	_cache_shared_assets()
	var n := Node3D.new()
	n.position = Vector3(cx, 0.0, 0.0)
	var plate_mat: Material = _shared_assets["fg_plate_mat"]
	var trim_mat := StandardMaterial3D.new()
	trim_mat.albedo_color = Color("#34445E")
	trim_mat.emission_enabled = true
	trim_mat.emission = Color("#34445E")
	trim_mat.emission_energy_multiplier = 0.85
	trim_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	# Sleek unified dark sign plaque suspended cleanly under the portal beam (cached meshes!)
	var frame := MeshInstance3D.new()
	frame.mesh = _shared_assets["fg_frame_m"]; frame.material_override = trim_mat
	frame.position = Vector3(0.0, 6.25, -0.18)
	frame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(frame)

	var body := MeshInstance3D.new()
	body.mesh = _shared_assets["fg_body_m"]; body.material_override = plate_mat
	body.position = Vector3(0.0, 6.25, -0.18)
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(body)

	# Real sculpted 3D pickup emblem matching the road pickups!
	var icon_node: Node3D = null
	var is_wide := label_txt.length() > 4
	if _pickups != null:
		icon_node = _pickups.piece(icon_kind)
		icon_node.position = Vector3(1.96 if is_wide else 1.62, 6.25, -0.58)
		icon_node.scale = Vector3.ONE * (0.60 if is_wide else 0.72)
		n.add_child(icon_node)

	var lbl := Label3D.new()
	lbl.text = label_txt
	lbl.font = _font_bold
	lbl.font_size = 56 if is_wide else 78
	lbl.pixel_size = 0.0105
	lbl.modulate = Color.WHITE
	lbl.outline_modulate = Color("#0B1020")
	lbl.outline_size = 8
	lbl.position = Vector3(-0.56 if is_wide else -0.44, 6.25, -0.34)
	lbl.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	n.add_child(lbl)

	# Subtle unified flat road guide chevron on asphalt (no loud orange/green translucent walls!)
	var chev_mat := StandardMaterial3D.new()
	chev_mat.albedo_color = Color(0.18, 0.52, 0.98, 0.45)
	chev_mat.emission_enabled = true
	chev_mat.emission = Color("#0574F8")
	chev_mat.emission_energy_multiplier = 0.95
	chev_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	chev_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	chev_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var wing_m: Mesh = _shared_assets["fg_wing_m"]
	for cz_off: float in [-3.2, -1.0]:
		for ws: float in [-1.0, 1.0]:
			var seg := MeshInstance3D.new()
			seg.mesh = wing_m; seg.material_override = chev_mat
			seg.position = Vector3(ws * 0.62, 0.055, cz_off)
			seg.rotation_degrees.y = ws * 34.0
			seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.add_child(seg)
	var strip := MeshInstance3D.new()
	strip.mesh = _shared_assets["fg_strip_m"]; strip.material_override = chev_mat
	strip.position = Vector3(0.0, 0.052, 0.25)
	strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(strip)

	return {"node": n, "trim_mat": trim_mat, "chev_mat": chev_mat, "icon": icon_node}


func _spawn_fork_gate(z: float) -> void:
	z = _resolve_gantry_z(z)
	var root := Node3D.new()
	root.name = "ForkGate"
	root.position = Vector3(0.0, 0.0, z)
	var right_options := [
		{"kind": "shield", "title": "ЩИТ"},
		{"kind": "magnet", "title": "МАГНИТ"},
		{"kind": "heart", "title": "+1 ЖИЗНЬ"},
	]
	var r_opt: Dictionary = right_options[_rng.randi() % right_options.size()]
	var right_kind := "heal" if String(r_opt.kind) == "heart" else String(r_opt.kind)

	# Unified architectural gunmetal steel overhead portal gantry (cached!)
	_cache_shared_assets()
	var steel_mat: Material = _shared_assets["fg_steel_mat"]
	var post_m: Mesh = _shared_assets["fg_post_m"]
	for sx: float in [-1.0, 1.0]:
		var p := MeshInstance3D.new()
		p.mesh = post_m; p.material_override = steel_mat
		p.position = Vector3(sx * (GameConfig.ROAD_HALF + 0.45), 3.8, 0.0)
		root.add_child(p)
	var beam := MeshInstance3D.new()
	beam.mesh = _shared_assets["fg_beam_m"]; beam.material_override = steel_mat
	beam.position = Vector3(0.0, 7.42, 0.0)
	root.add_child(beam)

	var left_cx := (GameConfig.lane_x(0) + GameConfig.lane_x(1)) * 0.5
	var right_cx := (GameConfig.lane_x(2) + GameConfig.lane_x(3)) * 0.5
	var l_plaque := _make_fork_plaque(left_cx, "star", "×2")
	var r_plaque := _make_fork_plaque(right_cx, String(r_opt.kind), String(r_opt.title))
	root.add_child(l_plaque.node)
	root.add_child(r_plaque.node)
	add_child(root)
	fork_gates.append({
		"node": root, "z": z, "right_kind": right_kind, "right_title": String(r_opt.title),
		"left_trim": l_plaque.trim_mat, "right_trim": r_plaque.trim_mat,
		"left_chev": l_plaque.chev_mat, "right_chev": r_plaque.chev_mat,
		"left_icon": l_plaque.icon, "right_icon": r_plaque.icon,
		"resolved": false, "clock": 0.0,
	})


func _spawn_traffic_light(z: float) -> void:
	z = _resolve_gantry_z(z)
	_clear_props_around_event(z, 22.0, 14.0)
	var root := Node3D.new()
	root.name = "TrafficLightIntersection"
	root.position = Vector3(0.0, 0.0, z)

	var white_mat := StandardMaterial3D.new()
	white_mat.albedo_color = Color.WHITE
	white_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	# White STOP-line (at z - 5.5)
	var stop_line := MeshInstance3D.new()
	var slm := PlaneMesh.new(); slm.size = Vector2(GameConfig.ROAD_HALF * 1.95, 0.72)
	stop_line.mesh = slm; stop_line.material_override = white_mat
	stop_line.position = Vector3(0.0, 0.048, -5.5)
	stop_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(stop_line)

	# Crisp Zebra crosswalk stripes (7 stripes)
	var stripe_m := PlaneMesh.new(); stripe_m.size = Vector2(1.05, 3.8)
	for k in 7:
		var sx := lerpf(-5.4, 5.4, float(k) / 6.0)
		var st_mi := MeshInstance3D.new()
		st_mi.mesh = stripe_m; st_mi.material_override = white_mat
		st_mi.position = Vector3(sx, 0.046, 0.0)
		st_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(st_mi)

	# Overhead dark steel gantry (raised strictly above camera height 6.6m!)
	var steel_mat := StandardMaterial3D.new(); steel_mat.albedo_color = Color("#2C3440"); steel_mat.roughness = 0.65
	var post_m := BoxMesh.new(); post_m.size = Vector3(0.36, 8.8, 0.36)
	for sx: float in [-1.0, 1.0]:
		var p := MeshInstance3D.new()
		p.mesh = post_m; p.material_override = steel_mat
		p.position = Vector3(sx * (GameConfig.ROAD_HALF + 0.5), 4.4, 0.0)
		root.add_child(p)
	var bar_m := BoxMesh.new(); bar_m.size = Vector3(GameConfig.ROAD_HALF * 2.0 + 1.4, 0.42, 0.42)
	var bar := MeshInstance3D.new()
	bar.mesh = bar_m; bar.material_override = steel_mat
	bar.position = Vector3(0.0, 8.45, 0.0)
	root.add_child(bar)

	# Two authentic 3D Traffic Light housings with glowing Red / Yellow / Green lenses & countdown
	var housings: Array[Dictionary] = []
	var box_m := BoxMesh.new(); box_m.size = Vector3(1.12, 2.75, 0.68)
	var lens_m := CylinderMesh.new(); lens_m.top_radius = 0.34; lens_m.bottom_radius = 0.34; lens_m.height = 0.14
	var box_mat := StandardMaterial3D.new(); box_mat.albedo_color = Color("#181C24")
	for hx: float in [-2.8, 2.8]:
		var box := MeshInstance3D.new()
		box.mesh = box_m; box.material_override = box_mat
		box.position = Vector3(hx, 8.05, -0.35)
		root.add_child(box)

		var mats: Array[StandardMaterial3D] = []
		var cols: Array[Color] = [GameConfig.RED, GameConfig.GOLD, GameConfig.GREEN]
		var ys: Array[float] = [8.88, 8.05, 7.22]
		for li in 3:
			var lm_mat := StandardMaterial3D.new()
			lm_mat.albedo_color = cols[li]
			lm_mat.emission_enabled = true
			lm_mat.emission = cols[li]
			lm_mat.emission_energy_multiplier = 4.5 if li == 0 else 0.12
			lm_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			var lens := MeshInstance3D.new()
			lens.mesh = lens_m; lens.material_override = lm_mat
			lens.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			lens.position = Vector3(hx, ys[li], -0.72)
			root.add_child(lens)
			mats.append(lm_mat)
		housings.append({"mats": mats})

	# Center countdown display board between the two lights
	var cd_box := MeshInstance3D.new()
	var cbm := BoxMesh.new(); cbm.size = Vector3(1.55, 1.35, 0.42)
	cd_box.mesh = cbm; cd_box.material_override = box_mat
	cd_box.position = Vector3(0.0, 8.05, -0.35)
	root.add_child(cd_box)

	var cd_lbl := Label3D.new()
	cd_lbl.text = "3"
	cd_lbl.font = _font_bold
	cd_lbl.font_size = 96
	cd_lbl.pixel_size = 0.012
	cd_lbl.modulate = GameConfig.RED
	cd_lbl.position = Vector3(0.0, 8.05, -0.60)
	cd_lbl.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	root.add_child(cd_lbl)

	add_child(root)
	traffic_lights.append({
		"node": root, "z": z, "phase": "red", "timer_started": false,
		"red_left": 2.8, "housings": housings, "cd_label": cd_lbl, "resolved": false,
	})


func spawn_debug_event(kind: String, player_z: float, player_lane: int = 1) -> void:
	if has_active_question():
		_clear_active_gate()
	var tz := player_z + 56.0
	match kind:
		"camera":
			for arr in [traffic_lights, speed_cameras]:
				for i in range(arr.size() - 1, -1, -1):
					var ez := float(arr[i].get("z", -99999.0))
					if absf(ez - tz) < 48.0:
						if is_instance_valid(arr[i].get("node")):
							(arr[i].node as Node3D).queue_free()
						arr.remove_at(i)
			_spawn_speed_camera(tz, 70)
		"emergency":
			_spawn_emergency_vehicle(player_lane, player_z + 44.0)
		"bus_lane":
			_spawn_bus_lane(player_z + 24.0)
		"fork":
			_spawn_fork_gate(tz)
		"light":
			for arr in [traffic_lights, speed_cameras]:
				for i in range(arr.size() - 1, -1, -1):
					var ez := float(arr[i].get("z", -99999.0))
					if absf(ez - tz) < 48.0:
						if is_instance_valid(arr[i].get("node")):
							(arr[i].node as Node3D).queue_free()
						arr.remove_at(i)
			_spawn_traffic_light(tz)
		"puddle":
			_spawn_puddle(player_lane, player_z + 32.0, false)
		"ice":
			_spawn_puddle(player_lane, player_z + 32.0, true)
		"powerup":
			_spawn_powerup(player_lane, player_z + 32.0, "shield")
			_spawn_powerup((player_lane + 1) % 4, player_z + 32.0, "nitro_ram")
			_spawn_powerup((player_lane + 2) % 4, player_z + 32.0, "magnet")
			_spawn_heart((player_lane + 3) % 4, player_z + 32.0)


func _tick_new_events(delta: float, player: PlayerController) -> void:
	var pz := player.position.z
	var px := player.position.x
	var py := player.position.y
	var cur_kmh := roundi(player.speed * 3.6)

	# Direct road power-ups
	var i := 0
	while i < powerups.size():
		var pu: Dictionary = powerups[i]
		var n: Node3D = pu.node
		if not is_instance_valid(n):
			powerups.remove_at(i)
			continue
		_pickups.pose(n, pu.core, pu.kind, pu.phase, 1.28)
		if absf(n.position.x - px) < 2.2 and absf(n.position.z - pz) < 2.8:
			var k := String(pu.kind)
			_pickups.collect(n.position + Vector3.UP * 1.28, k)
			n.queue_free()
			powerups.remove_at(i)
			powerup_collected.emit(k)
			continue
		if n.position.z < pz - 18.0:
			n.queue_free()
			powerups.remove_at(i)
			continue
		i += 1

	# Puddles / Winter Ice patches
	i = 0
	while i < puddles.size():
		var pd: Dictionary = puddles[i]
		var n: Node3D = pd.node
		if not is_instance_valid(n):
			puddles.remove_at(i)
			continue
		if not bool(pd.hit) and not player.is_airborne and absf(n.position.x - px) < 1.55 and absf(float(pd.z) - pz) < 3.2:
			pd.hit = true
			var is_ice := bool(pd.get("is_ice", false))
			player.apply_skid(1.5 if is_ice else 1.15, is_ice)
			puddle_hit.emit(is_ice)
		if n.position.z < pz - 18.0:
			n.queue_free()
			puddles.remove_at(i)
			continue
		i += 1

	# Branch markers cleanup
	i = 0
	while i < branch_markers.size():
		var bm: Dictionary = branch_markers[i]
		var bn: Node3D = bm.node
		if not is_instance_valid(bn) or bn.position.z < pz - 18.0:
			if is_instance_valid(bn):
				bn.queue_free()
			branch_markers.remove_at(i)
			continue
		i += 1

	# Speed cameras
	i = 0
	while i < speed_cameras.size():
		var sc: Dictionary = speed_cameras[i]
		var n: Node3D = sc.node
		if not is_instance_valid(n):
			speed_cameras.remove_at(i)
			continue
		var cz := float(sc.z)
		var limit := int(sc.limit_kmh)
		if not bool(sc.resolved):
			var dist := cz - pz
			if dist > 0.0 and dist < 95.0:
				speed_camera_approaching.emit(limit, dist, cur_kmh)
			if pz >= cz:
				sc.resolved = true
				var ok := cur_kmh <= limit + 6
				var zmat: StandardMaterial3D = sc.get("zone_mat")
				if zmat != null:
					var col := GameConfig.GREEN if ok else GameConfig.RED
					zmat.albedo_color = Color(col.r, col.g, col.b, 0.72)
					zmat.emission = col
				speed_camera_resolved.emit(ok, limit)
		if cz < pz - 18.0:
			n.queue_free()
			speed_cameras.remove_at(i)
			continue
		i += 1

	# Emergency vehicles (ambulance / DPS)
	i = 0
	while i < emergency_vehicles.size():
		var ev: Dictionary = emergency_vehicles[i]
		var n: Node3D = ev.node
		if not is_instance_valid(n):
			emergency_vehicles.remove_at(i)
			continue
		ev.clock = float(ev.clock) + delta
		var flip := fmod(float(ev.clock) * 6.5, 1.0) > 0.5
		var lr: MeshInstance3D = ev.light_r
		var lb: MeshInstance3D = ev.light_b
		if is_instance_valid(lr): lr.visible = flip
		if is_instance_valid(lb): lb.visible = not flip
		var ym: StandardMaterial3D = ev.get("yield_mat")
		if ym != null:
			ym.albedo_color.a = 0.44 + 0.24 * (0.5 + 0.5 * sin(float(ev.clock) * 6.5))
		n.position.z += float(ev.speed) * delta
		var dist := n.position.z - pz
		if not bool(ev.resolved):
			if dist > -4.0 and dist < 92.0:
				if not bool(ev.siren_played):
					ev.siren_played = true
					SoundFX.play_event("siren_chirp")
				emergency_approaching.emit(int(ev.lane), maxf(0.0, dist))
			if pz >= n.position.z + 2.0:
				ev.resolved = true
				if player.lane != int(ev.lane):
					emergency_yielded.emit()
		if absf(n.position.x - px) < 1.9 and absf(n.position.z - pz) < 3.6 and py < 1.2:
			var outcome := player.take_collision_hit()
			if outcome == "smash":
				traffic_smashed.emit(150)
			ev.resolved = true
		if n.position.z < pz - 18.0:
			n.queue_free()
			emergency_vehicles.remove_at(i)
			continue
		i += 1

	# Dedicated Bus Lane "A"
	var in_any_bus := false
	i = 0
	while i < bus_lanes.size():
		var bl: Dictionary = bus_lanes[i]
		var n: Node3D = bl.node
		if not is_instance_valid(n):
			bus_lanes.remove_at(i)
			continue
		var zs := float(bl.z_start)
		var ze := float(bl.z_end)
		if zs - pz > 0.0 and zs - pz < 46.0 and player.lane == 3:
			bus_lane_approaching.emit(true)
		if pz >= zs and pz <= ze and player.lane == 3:
			bl.violated = true
			in_any_bus = true
		if not bool(bl.resolved) and pz > ze:
			bl.resolved = true
			bus_lane_passed.emit(not bool(bl.violated))
		if ze < pz - 18.0:
			n.queue_free()
			bus_lanes.remove_at(i)
			continue
		i += 1
	if in_any_bus != _last_bus_warn:
		_last_bus_warn = in_any_bus
		bus_lane_warning.emit(in_any_bus)

	# Fork Gates (Unified steel gantry + 3D pickup emblems + dynamic brand-blue hover focus)
	i = 0
	while i < fork_gates.size():
		var fg: Dictionary = fork_gates[i]
		var n: Node3D = fg.node
		if not is_instance_valid(n):
			fork_gates.remove_at(i)
			continue
		var fz := float(fg.z)
		fg.clock = float(fg.get("clock", 0.0)) + delta
		var clk := float(fg.clock)
		var l_ico: Node3D = fg.get("left_icon")
		var r_ico: Node3D = fg.get("right_icon")
		if is_instance_valid(l_ico): l_ico.rotation.y = PI + sin(clk * 2.2) * 0.28
		if is_instance_valid(r_ico): r_ico.rotation.y = PI + sin(clk * 2.2 + 1.2) * 0.28
		if not bool(fg.resolved):
			var on_left := player.lane <= 1
			var lt: StandardMaterial3D = fg.get("left_trim")
			var rt: StandardMaterial3D = fg.get("right_trim")
			var lc: StandardMaterial3D = fg.get("left_chev")
			var rc: StandardMaterial3D = fg.get("right_chev")
			if lt != null and rt != null:
				lt.albedo_color = GameConfig.ACCENT if on_left else Color("#34445E")
				lt.emission = lt.albedo_color
				lt.emission_energy_multiplier = 2.0 if on_left else 0.45
				rt.albedo_color = GameConfig.ACCENT if not on_left else Color("#34445E")
				rt.emission = rt.albedo_color
				rt.emission_energy_multiplier = 2.0 if not on_left else 0.45
			if lc != null and rc != null:
				lc.albedo_color.a = 0.72 if on_left else 0.20
				rc.albedo_color.a = 0.72 if not on_left else 0.20
				lc.emission_energy_multiplier = 1.35 if on_left else 0.35
				rc.emission_energy_multiplier = 1.35 if not on_left else 0.35
		if not bool(fg.resolved) and pz >= fz:
			fg.resolved = true
			if player.lane <= 1:
				# Risk path: spawn bonus wave of stars + 2 cars ahead!
				for w in 2:
					var lane_b := w
					for k in 6:
						_spawn_coin(GameConfig.lane_x(lane_b), 0.9, fz + 18.0 + float(w) * 14.0 + float(k) * 4.5)
				_spawn_traffic_car(0, fz + 44.0, "sedan")
				_spawn_traffic_car(1, fz + 64.0, "suv")
				fork_chosen.emit("risk", "Путь риска · волна ★!")
			else:
				var rk := String(fg.right_kind)
				fork_chosen.emit(rk, "Выбор: %s" % String(fg.right_title))
		if fz < pz - 18.0:
			n.queue_free()
			fork_gates.remove_at(i)
			continue
		i += 1

	# Authentic 3D Traffic Lights with adaptive Red -> Yellow -> Green wave!
	i = 0
	while i < traffic_lights.size():
		var tl: Dictionary = traffic_lights[i]
		var n: Node3D = tl.node
		if not is_instance_valid(n):
			traffic_lights.remove_at(i)
			continue
		var tz := float(tl.z)
		var dist := tz - pz
		if not bool(tl.resolved):
			if ideal_driver_mode and dist <= 115.0 and dist > 0.0:
				tl.timer_started = true
				tl.phase = "green"
				tl.red_left = 0.0
			if not bool(tl.timer_started) and dist <= 115.0 and dist > 0.0:
				tl.timer_started = true
				tl.red_left = clampf((dist / maxf(24.0, player.speed)) * 0.90, 1.8, 3.2)
			if bool(tl.timer_started) and String(tl.phase) != "green":
				tl.red_left = maxf(0.0, float(tl.red_left) - delta)
				var rleft := float(tl.red_left)
				if rleft <= 0.0:
					tl.phase = "green"
				elif rleft <= 0.55:
					tl.phase = "yellow"
				else:
					tl.phase = "red"
			var phase := String(tl.phase)
			var active_idx := 0 if phase == "red" else (1 if phase == "yellow" else 2)
			var active_col := GameConfig.RED if active_idx == 0 else (GameConfig.GOLD if active_idx == 1 else GameConfig.GREEN)
			for hd: Dictionary in tl.housings:
				var mats: Array = hd.mats
				for mi in 3:
					(mats[mi] as StandardMaterial3D).emission_energy_multiplier = 4.5 if mi == active_idx else 0.12
			var cd_lbl: Label3D = tl.cd_label
			if is_instance_valid(cd_lbl):
				cd_lbl.text = "●" if phase == "green" else str(maxi(1, ceili(float(tl.red_left))))
				cd_lbl.modulate = active_col
			if dist > 0.0 and dist < 110.0:
				traffic_light_approaching.emit(phase, ceili(float(tl.red_left)), dist)
			if pz >= tz:
				tl.resolved = true
				var is_green := phase == "green"
				spawn_burst_vfx(Vector3(px, 2.0, tz), GameConfig.GREEN if is_green else GameConfig.RED, 14, 9.0)
				traffic_light_resolved.emit(is_green)
		if tz < pz - 18.0:
			n.queue_free()
			traffic_lights.remove_at(i)
			continue
		i += 1


# --- Vice City Variety: Neon Slalom Rings & Miami Police Chase ---
func _ensure_heli_spotlight() -> void:
	if _heli_root != null and is_instance_valid(_heli_root):
		return
	_heli_root = Node3D.new()
	_heli_root.name = "PoliceHeliSpotlight"
	_heli_root.top_level = true
	_heli_root.visible = false
	add_child(_heli_root)

	_heli_spot = MeshInstance3D.new()
	var patch := PlaneMesh.new()
	patch.size = Vector2(SEARCH_RADIUS * 3.8, SEARCH_RADIUS * 5.0)
	_heli_spot.mesh = patch
	var smat := ShaderMaterial.new()
	smat.shader = preload("res://shaders/drive/searchlight_pool.gdshader")
	smat.set_shader_parameter("radius", SEARCH_RADIUS)
	_heli_spot.material_override = smat
	_heli_spot.position.y = 0.07
	_heli_spot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_heli_root.add_child(_heli_spot)

	_heli_beam = MeshInstance3D.new()
	_heli_beam.name = "HeliAnchoredBeam"
	_heli_beam.top_level = true
	var shaft := QuadMesh.new()
	shaft.size = Vector2(SEARCH_RADIUS * 2.5, 1.0)
	_heli_beam.mesh = shaft
	var bmat := ShaderMaterial.new()
	bmat.shader = preload("res://shaders/drive/searchlight.gdshader")
	bmat.set_shader_parameter("radius", SEARCH_RADIUS)
	_heli_beam.material_override = bmat
	_heli_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_heli_beam.visible = false
	_heli_root.add_child(_heli_beam)

	# Only this narrow spot lights the traffic caught in the shaft.
	_heli_light = SpotLight3D.new()
	_heli_light.top_level = true
	_heli_light.shadow_enabled = false
	_heli_light.spot_attenuation = 0.32
	_heli_light.spot_angle_attenuation = 1.8
	_heli_light.light_energy = 2.4
	_heli_root.add_child(_heli_light)


func _spawn_vice_ring(lane_idx: int, z: float) -> void:
	var root := Node3D.new()
	root.name = "ViceSlalomRing"
	root.position = Vector3(GameConfig.lane_x(lane_idx), 0.0, z)
	var hoop := _pickups.piece("slalom")
	hoop.position.y = 1.61
	root.add_child(hoop)
	var star := _pickups.piece("star")
	star.position = Vector3(0, 3.02, -0.205)
	root.add_child(star)
	add_child(root)
	vice_rings.append({"node": root, "lane": lane_idx, "z": z, "resolved": false, "star": star})


func _build_vice_pd_suv(kind: String = "suv") -> Dictionary:
	var is_swat := kind == "van"
	var body_col := Color("#16233E") if is_swat else Color("#F8FAFC")
	var stripe_col := Color("#E8EEF8") if is_swat else Color("#1B2D52")
	var root := ModelFactory.build_traffic_vehicle(kind, body_col)
	var roof_y := _add_flush_livery(root, kind, stripe_col, false)
	var bars := _add_roof_lightbar(root, roof_y, 0.35 if is_swat else 0.05)
	return {"node": root, "light_r": bars.light_r, "light_b": bars.light_b}


func _spawn_police_roadblock(z: float, forced_variant: int = -1) -> void:
	var root := Node3D.new()
	root.name = "PoliceRoadblock"
	root.position = Vector3(0.0, 0.0, z)

	var variant := forced_variant
	if variant < 0:
		variant = (_last_rb_variant + 1 + _rng.randi_range(0, 2)) % 4
	_last_rb_variant = variant

	var lanes := [0, 1, 2, 3]
	lanes.shuffle()
	var blocked_lanes: Array[int] = [lanes[0], lanes[1]]
	var open_lane: int = lanes[2]
	var units: Array[Dictionary] = []

	var add_unit := func(lane_i: int, kind: String, z_off: float, yaw_deg: float):
		var pd := _build_vice_pd_suv(kind)
		var car: Node3D = pd.node
		car.position = Vector3(GameConfig.lane_x(lane_i), 0.0, z_off)
		car.rotation_degrees.y = yaw_deg
		root.add_child(car)
		for cx: float in [-1.15, 1.15]:
			var cone := ModelFactory.build_parking_prop("cone")
			cone.position = Vector3(GameConfig.lane_x(lane_i) + cx, 0.0, z_off - 2.55)
			root.add_child(cone)
		units.append({
			"node": car, "lane": lane_i, "z_off": z_off, "light_r": pd.light_r, "light_b": pd.light_b,
			"hit": false, "vel": Vector3.ZERO, "spin": Vector3.ZERO,
		})

	match variant:
		0: # SUV Barricade
			add_unit.call(blocked_lanes[0], "suv", 0.0, 18.0 if (blocked_lanes[0] % 2 == 0) else -18.0)
			add_unit.call(blocked_lanes[1], "suv", 0.0, -18.0 if (blocked_lanes[1] % 2 == 0) else 18.0)
			if _rng.randf() < 0.55:
				_spawn_ramp(blocked_lanes[0], z - 18.0)
		1: # SWAT Van + Striped Barrier + Guaranteed Jump Ramp!
			add_unit.call(blocked_lanes[0], "van", 0.0, 12.0 if (blocked_lanes[0] % 2 == 0) else -12.0)
			var barr := ModelFactory.build_parking_prop("roadworks_barrier")
			barr.position = Vector3(GameConfig.lane_x(blocked_lanes[1]), 0.0, 0.0)
			root.add_child(barr)
			units.append({
				"node": barr, "lane": blocked_lanes[1], "z_off": 0.0, "light_r": null, "light_b": null,
				"hit": false, "vel": Vector3.ZERO, "spin": Vector3.ZERO,
			})
			_spawn_ramp(blocked_lanes[0], z - 18.0)
		2: # Staggered Chicane (2 cruisers offset by 18m!)
			add_unit.call(blocked_lanes[0], "suv", 0.0, 14.0)
			add_unit.call(blocked_lanes[1], "suv", 18.0, -14.0)
			var barr2 := ModelFactory.build_parking_prop("roadworks_barrier")
			barr2.position = Vector3(GameConfig.lane_x(blocked_lanes[1]), 0.0, -1.0)
			root.add_child(barr2)
			units.append({
				"node": barr2, "lane": blocked_lanes[1], "z_off": -1.0, "light_r": null, "light_b": null,
				"hit": false, "vel": Vector3.ZERO, "spin": Vector3.ZERO,
			})
		3: # Spike Strip Blockade (2 SUVs + glowing spike strip on 3rd lane!)
			add_unit.call(blocked_lanes[0], "suv", 0.0, 18.0)
			add_unit.call(blocked_lanes[1], "suv", 0.0, -18.0)
			var spike_lane: int = lanes[3]
			blocked_lanes.append(spike_lane)
			var sp_root := Node3D.new()
			sp_root.position = Vector3(GameConfig.lane_x(spike_lane), 0.05, 0.0)
			var base_m := BoxMesh.new()
			base_m.size = Vector3(2.8, 0.14, 0.65)
			var bmat := StandardMaterial3D.new()
			bmat.albedo_color = Color("#FF2B1A")
			bmat.emission_enabled = true
			bmat.emission = Color("#FF6A00")
			bmat.emission_energy_multiplier = 2.0
			bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			var base_mi := MeshInstance3D.new()
			base_mi.mesh = base_m; base_mi.material_override = bmat
			sp_root.add_child(base_mi)
			var spike_m := CylinderMesh.new()
			spike_m.top_radius = 0.01; spike_m.bottom_radius = 0.10; spike_m.height = 0.42; spike_m.radial_segments = 4
			var sp_mat := StandardMaterial3D.new(); sp_mat.albedo_color = Color("#FFE066"); sp_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			for sk in 6:
				var sp_mi := MeshInstance3D.new()
				sp_mi.mesh = spike_m; sp_mi.material_override = sp_mat
				sp_mi.position = Vector3(lerpf(-1.1, 1.1, float(sk) / 5.0), 0.22, 0.0)
				sp_root.add_child(sp_mi)
			root.add_child(sp_root)
			units.append({
				"node": sp_root, "lane": spike_lane, "z_off": 0.0, "light_r": null, "light_b": null,
				"hit": false, "vel": Vector3.ZERO, "spin": Vector3.ZERO,
			})
			_spawn_ramp(spike_lane, z - 18.0)

	# Sleek turquoise double-chevron directional arrows painted flat on the open escape lane!
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(0.0, 0.94, 0.88, 0.78)
	gmat.emission_enabled = true
	gmat.emission = Color("#00F0E0")
	gmat.emission_energy_multiplier = 1.8
	gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var g_wing_m := BoxMesh.new()
	g_wing_m.size = Vector3(1.30, 0.025, 0.34)
	for cz_off: float in [-3.6, -1.4]:
		for ws: float in [-1.0, 1.0]:
			var seg := MeshInstance3D.new()
			seg.mesh = g_wing_m
			seg.material_override = gmat
			seg.position = Vector3(GameConfig.lane_x(open_lane) + ws * 0.42, 0.055, cz_off)
			seg.rotation_degrees.y = ws * 38.0
			seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(seg)

	var esc_lbl := Label3D.new()
	esc_lbl.text = "↑"
	esc_lbl.font = _font_bold
	esc_lbl.font_size = 96
	esc_lbl.pixel_size = 0.015
	esc_lbl.modulate = Color("#00F0E0")
	esc_lbl.outline_modulate = Color("#12243A")
	esc_lbl.outline_size = 8
	esc_lbl.position = Vector3(GameConfig.lane_x(open_lane), 2.1, -0.5)
	esc_lbl.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	root.add_child(esc_lbl)

	# Clear any existing ground coins trapped inside blocked roadblock units
	for u: Dictionary in units:
		_clear_coins_at_barrier(int(u.lane), z + float(u.z_off), 5.8)

	# Trail of stars in the open escape lane
	for k in 3:
		_spawn_coin(GameConfig.lane_x(open_lane), 0.9, z - 10.0 + float(k) * 4.5)

	add_child(root)
	police_roadblocks.append({
		"node": root, "z": z, "units": units, "blocked_lanes": blocked_lanes,
		"open_lane": open_lane, "variant": variant, "resolved": false, "bumped": false, "smashed": false, "clock": 0.0,
	})


func _spawn_branch_chevron(z: float) -> void:
	var root := Node3D.new()
	root.name = "ExpressChevron"
	root.position = Vector3(0.0, 0.055, z)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.72, 0.24, 0.56)
	mat.emission_enabled = true
	mat.emission = GameConfig.GOLD
	mat.emission_energy_multiplier = 1.9
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var bar_m := BoxMesh.new()
	bar_m.size = Vector3(4.2, 0.03, 0.55)
	for side: float in [-1.0, 1.0]:
		var seg := MeshInstance3D.new()
		seg.mesh = bar_m
		seg.material_override = mat
		seg.position = Vector3(side * 1.45, 0.0, -0.6)
		seg.rotation_degrees.y = side * 28.0
		seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(seg)
	add_child(root)
	branch_markers.append({"node": root})


func _spawn_detour_barriers(z: float) -> void:
	var lanes := [0, 1, 2, 3]
	lanes.shuffle()
	# Strictly keep >=2 open lanes so construction detour is always fun and fair!
	for k in 2:
		var bl: int = lanes[k]
		if _is_lane_clear_for_spawn(bl, z, 18.0, 18.0):
			_spawn_roadwork(bl, z)
	# Crisp yellow directional detour chevron arrow painted flat on the open bypass lane (+Z)
	var warn_root := Node3D.new()
	warn_root.name = "DetourArrow"
	warn_root.position = Vector3(GameConfig.lane_x(lanes[2]), 0.055, z)
	var wmat := StandardMaterial3D.new()
	wmat.albedo_color = Color(1.0, 0.84, 0.0, 0.82)
	wmat.emission_enabled = true
	wmat.emission = Color("#FFD600")
	wmat.emission_energy_multiplier = 1.4
	wmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var shaft := MeshInstance3D.new()
	var sfm := BoxMesh.new(); sfm.size = Vector3(0.40, 0.025, 2.2)
	shaft.mesh = sfm; shaft.material_override = wmat
	shaft.position = Vector3(0.0, 0.0, -0.65)
	shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	warn_root.add_child(shaft)
	var wing_m := BoxMesh.new(); wing_m.size = Vector3(1.35, 0.025, 0.38)
	for ws: float in [-1.0, 1.0]:
		var wing := MeshInstance3D.new()
		wing.mesh = wing_m; wing.material_override = wmat
		wing.position = Vector3(ws * 0.42, 0.0, 0.48)
		wing.rotation_degrees.y = ws * 38.0
		wing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		warn_root.add_child(wing)
	add_child(warn_root)
	branch_markers.append({"node": warn_root})


func _spawn_police_pursuer(lane_idx: int, z: float) -> void:
	var pd := _build_vice_pd_suv()
	var root: Node3D = pd.node
	root.name = "PolicePursuer"
	root.position = Vector3(GameConfig.lane_x(lane_idx), 0.0, z)
	add_child(root)
	police_pursuers.append({
		"node": root, "lane": lane_idx, "speed": _rng.randf_range(21.0, 26.0),
		"light_r": pd.light_r, "light_b": pd.light_b,
		"hit": false, "vel": Vector3.ZERO, "spin": Vector3.ZERO, "clock": 0.0,
	})


func _tick_vice_scenarios(delta: float, player: PlayerController) -> void:
	var pz := player.position.z
	var px := player.position.x
	var py := player.position.y

	# Neon Slalom Rings
	var i := 0
	while i < vice_rings.size():
		var vr: Dictionary = vice_rings[i]
		var n: Node3D = vr.node
		if not is_instance_valid(n):
			vice_rings.remove_at(i)
			continue
		var rz := float(vr.z)
		if not bool(vr.resolved):
			_pickups.slalom(n, vr.star)
			if absf(n.position.x - px) < 1.95 and absf(rz - pz) < 2.6:
				vr.resolved = true
				_slalom_streak += 1
				_pickups.collect(Vector3(px, py + 1.4, rz), "slalom")
				n.visible = false
				vice_ring_passed.emit(_slalom_streak)
			elif pz > rz + 3.2:
				vr.resolved = true
				_slalom_streak = 0
				vice_ring_missed.emit()
		if rz < pz - 18.0:
			n.queue_free()
			vice_rings.remove_at(i)
			continue
		i += 1

	# Miami Police Roadblocks (non-lethal arcade chase!)
	i = 0
	while i < police_roadblocks.size():
		var rb: Dictionary = police_roadblocks[i]
		var n: Node3D = rb.node
		if not is_instance_valid(n):
			police_roadblocks.remove_at(i)
			continue
		rb.clock = float(rb.clock) + delta
		var flip := fmod(float(rb.clock) * 7.5, 1.0) > 0.5
		var rz := float(rb.z)
		for u: Dictionary in rb.units:
			var cn: Node3D = u.node
			if not is_instance_valid(cn):
				continue
			var lr = u.get("light_r")
			var lb = u.get("light_b")
			if is_instance_valid(lr): (lr as MeshInstance3D).visible = flip
			if is_instance_valid(lb): (lb as MeshInstance3D).visible = not flip
			if bool(u.hit):
				u.vel = Vector3(u.vel) + Vector3(0.0, -28.0, 0.0) * delta
				cn.position += Vector3(u.vel) * delta
				cn.rotation += Vector3(u.spin) * delta
				continue
			var u_z := rz + float(u.get("z_off", 0.0))
			if absf(cn.position.x - px) < 1.92 and absf(u_z - pz) < 3.1:
				if player.is_airborne and py > 1.35:
					continue
				u.hit = true
				var dir_x := 1.0 if cn.position.x >= px else -1.0
				if player.turbo_time > 0.0 or player.nitro_time > 0.0:
					u.vel = Vector3(dir_x * 11.0, 14.5, maxf(18.0, player.speed * 0.6))
					u.spin = Vector3(6.0, 7.0 * dir_x, -6.0 * dir_x)
					spawn_burst_vfx(cn.global_position + Vector3(0.0, 1.2, 0.0), Color("#FF4FA3"), 16, 11.0)
					SoundFX.play_event("smash")
					rb.smashed = true
				else:
					u.vel = Vector3(dir_x * 6.5, 7.2, 10.0)
					u.spin = Vector3(2.5, 4.0 * dir_x, -3.5 * dir_x)
					player.speed = maxf(16.0, player.speed * 0.62)
					rb.bumped = true
					rb.resolved = true
					chase_roadblock_bumped.emit()
		if not bool(rb.resolved) and pz > rz + 4.0:
			rb.resolved = true
			chase_roadblock_cleared.emit(bool(rb.smashed))
		if rz < pz - 18.0:
			n.queue_free()
			police_roadblocks.remove_at(i)
			continue
		i += 1

	# Miami Police Pursuers (fast patrol SUVs, non-lethal bump or turbo-smash!)
	i = 0
	while i < police_pursuers.size():
		var pp: Dictionary = police_pursuers[i]
		var n: Node3D = pp.node
		if not is_instance_valid(n):
			police_pursuers.remove_at(i)
			continue
		pp.clock = float(pp.clock) + delta
		var flip := fmod(float(pp.clock) * 8.0, 1.0) > 0.5
		var lr: MeshInstance3D = pp.light_r
		var lb: MeshInstance3D = pp.light_b
		if is_instance_valid(lr): lr.visible = flip
		if is_instance_valid(lb): lb.visible = not flip
		if bool(pp.hit):
			pp.vel = Vector3(pp.vel) + Vector3(0.0, -28.0, 0.0) * delta
			n.position += Vector3(pp.vel) * delta
			n.rotation += Vector3(pp.spin) * delta
		else:
			n.position.z += float(pp.speed) * delta
			if absf(n.position.x - px) < 1.92 and absf(n.position.z - pz) < 3.4:
				if not (player.is_airborne and py > 1.35):
					pp.hit = true
					var dir_x := 1.0 if n.position.x >= px else -1.0
					if player.turbo_time > 0.0 or player.nitro_time > 0.0:
						pp.vel = Vector3(dir_x * 11.5, 14.0, maxf(18.0, player.speed * 0.6))
						pp.spin = Vector3(6.0, 6.0 * dir_x, -5.0 * dir_x)
						spawn_burst_vfx(n.global_position + Vector3(0.0, 1.2, 0.0), Color("#00F0E0"), 14, 10.5)
						SoundFX.play_event("smash")
						traffic_smashed.emit(250)
					else:
						pp.vel = Vector3(dir_x * 6.5, 7.0, 12.0)
						pp.spin = Vector3(2.5, 3.5 * dir_x, -3.5 * dir_x)
						player.speed = maxf(16.0, player.speed * 0.66)
						chase_roadblock_bumped.emit()
		if n.position.z < pz - 18.0:
			n.queue_free()
			police_pursuers.remove_at(i)
			continue
		i += 1

	_tick_heli_spotlight(delta, player)


func set_heli_source_pos(world_pos: Vector3) -> void:
	_heli_source_pos = world_pos
	_has_heli_source = true
	_align_heli_beam()


func _align_heli_beam() -> void:
	if _heli_beam == null or not is_instance_valid(_heli_beam) or _heli_root == null:
		return
	var active := _heli_root.visible
	_heli_beam.visible = active
	if not active:
		return
	var spot_pos := _heli_spot.global_position
	var src_pos := _heli_source_pos if _has_heli_source else (spot_pos + Vector3(0.0, 16.8, 19.5))
	var diff := src_pos - spot_pos
	var beam_len := maxf(0.5, diff.length())
	var up_axis := diff / beam_len
	var ref_z := Vector3.FORWARD if absf(up_axis.dot(Vector3.FORWARD)) < 0.92 else Vector3.RIGHT
	var x_axis := up_axis.cross(ref_z).normalized()
	var z_axis := x_axis.cross(up_axis).normalized()
	_heli_beam.global_position = (src_pos + spot_pos) * 0.5
	_heli_beam.global_basis = Basis(x_axis, up_axis * beam_len, z_axis)
	_heli_light.global_transform = Transform3D(Basis.looking_at(-up_axis, ref_z), src_pos)
	_heli_light.spot_range = beam_len + 10.0
	_heli_light.spot_angle = rad_to_deg(atan2(SEARCH_RADIUS, beam_len))


func _tick_heli_spotlight(delta: float, player: PlayerController) -> void:
	if not vice_city_mode or vice_scenario != "chase":
		if _heli_root != null:
			_heli_root.visible = false
		if _heli_beam != null:
			_heli_beam.visible = false
		_heli_catch_t = 0.0
		return
	_ensure_heli_spotlight()
	_heli_root.visible = true
	_heli_clock += delta
	# Sweep independently of steering. The previous 10–15 m fixed lead made
	# it impossible for the beam ever to reach the car.
	var sweep_x := sin(_heli_clock * 0.96) * 4.8
	var reach := smoothstep(0.14, 0.86, sin(_heli_clock * 1.04 - 0.60))
	var lead := lerpf(14.0, 0.4, reach)
	_heli_root.global_position = Vector3(sweep_x, 0.0, player.position.z + lead)
	if not _has_heli_source:
		_align_heli_beam()

	var in_beam := Vector2(player.position.x - sweep_x, lead).length_squared() < SEARCH_RADIUS * SEARCH_RADIUS
	if in_beam and player.turbo_time <= 0.0 and player.nitro_time <= 0.0:
		_heli_catch_t = minf(1.0, _heli_catch_t + delta)
		if not _caught_this_pass and _heli_catch_t >= 1.0:
			_caught_this_pass = true
			player.speed = minf(player.speed, maxf(20.0, player.speed * 0.84))
			chase_spotlight_caught.emit()
	else:
		_heli_catch_t = maxf(0.0, _heli_catch_t - delta * 1.5)
		if lead > SEARCH_RADIUS:
			_caught_this_pass = false
	var alert := smoothstep(0.08, 0.86, _heli_catch_t)
	_heli_light.light_color = Color("#FFF8E0").lerp(Color("#FF642E"), alert)
	_heli_spot.material_override.set_shader_parameter("alert", alert)
	_heli_beam.material_override.set_shader_parameter("alert", alert)


func get_heli_world_x() -> float:
	if _heli_root != null and is_instance_valid(_heli_root):
		return _heli_root.global_position.x
	return 0.0


func spawn_debug_vice_demo(scenario: String, player_z: float, player_lane: int = 1) -> void:
	set_vice_scenario(scenario, player_z)
	if scenario == "slalom":
		_spawn_vice_ring(player_lane, player_z + 34.0)
		_spawn_vice_ring((player_lane + 1) % 4, player_z + 78.0)
		_next_vice_ring_z = player_z + 124.0
	elif scenario == "chase":
		_spawn_police_roadblock(player_z + 44.0, 1) # SWAT van + jump ramp!
		_spawn_police_roadblock(player_z + 96.0, 3) # Spike strip blockade!
		var p_lane: int = int(police_roadblocks[0].blocked_lanes[0])
		_spawn_police_pursuer(p_lane, player_z + 70.0)
		_next_roadblock_z = player_z + 178.0
		_next_pursuer_z = player_z + 132.0
