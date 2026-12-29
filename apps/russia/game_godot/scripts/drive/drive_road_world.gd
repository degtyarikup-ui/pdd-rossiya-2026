class_name RoadWorld
extends Node3D

signal biome_changed(biome_id: String, title_ru: String)
signal weather_changed(weather_id: String, title_ru: String)
signal zone_changed(zone_id: String, title_ru: String)

const CHUNK_LEN := GameConfig.CHUNK_LENGTH
const TOTAL_CHUNKS := GameConfig.CHUNKS_AHEAD + GameConfig.CHUNKS_BEHIND + 1
const ROW_SPACING := 20.0
const GROUND_OUT := 110.0

const HOMES := ["buildings/home_0", "buildings/home_1", "buildings/home_2", "buildings/home_3", "buildings/home_4", "buildings/home_5"]
const BLOCKS := ["buildings/block_0", "buildings/block_1", "buildings/block_2", "buildings/block_3", "buildings/block_4", "buildings/block_5", "buildings/block_6", "buildings/block_7"]
const TOWERS := ["buildings/tower_0", "buildings/tower_1", "buildings/tower_2", "buildings/tower_3"]
const TREES := ["trees/round_0", "trees/pine_0", "trees/birch_0"]
const KIOSKS := ["street/kiosk_0", "street/kiosk_1", "street/kiosk_2"]
const HOME_COLORS := ["#F3E3C3", "#E8CFA8", "#D9B99B", "#C8D9C0", "#E9D5CC"]
const BLOCK_COLORS := ["#F5F6FA", "#E9ECF2", "#DDE1EA", "#C6CCD8", "#B5675A", "#A9B4C2"]
const VICE_COLORS := ["#FF94C8", "#7AE8E0", "#FFF0D6", "#FFB58A", "#C49BFF", "#8EE6FF"]

var _scenery: Scenery
var scenery_mat: ShaderMaterial
var curb_glow_mat: StandardMaterial3D
var curb_glow_mat_alt: StandardMaterial3D
var _street_glow_mat: ShaderMaterial
var _lamp_glows: MultiMeshInstance3D
var _palm_multi: MultiMesh
var _palm_counts: Array[int] = []
const PALM_PER_CHUNK := 18
var _lifeguard_multi: MultiMesh
var _lifeguard_counts: Array[int] = []
const LIFEGUARD_PER_CHUNK := 2
var _neon_sign_multi: MultiMesh
var _neon_sign_counts: Array[int] = []
const NEON_PER_CHUNK := 12
# Seasonal roadside MultiMesh pools (lightweight, zero-shadow)
var _summer_flower_multi: MultiMesh
var _summer_flower_counts: Array[int] = []
const SUMMER_FLOWER_PER_CHUNK := 4
var _summer_umbrella_multi: MultiMesh
var _summer_umbrella_counts: Array[int] = []
const SUMMER_UMBRELLA_PER_CHUNK := 2
var _autumn_pile_multi: MultiMesh
var _autumn_pile_counts: Array[int] = []
const AUTUMN_PILE_PER_CHUNK := 6
var _autumn_bench_multi: MultiMesh
var _autumn_bench_counts: Array[int] = []
const AUTUMN_BENCH_PER_CHUNK := 2
var _winter_snowman_multi: MultiMesh
var _winter_snowman_counts: Array[int] = []
const WINTER_SNOWMAN_PER_CHUNK := 3
var _winter_drift_multi: MultiMesh
var _winter_drift_counts: Array[int] = []
const WINTER_DRIFT_PER_CHUNK := 10
var _winter_festive_multi: MultiMesh
var _winter_festive_counts: Array[int] = []
const WINTER_FESTIVE_PER_CHUNK := 2
const LAMPS_PER_CHUNK := 4
var _lamp_halos: MultiMesh
var _lamp_counts: Array[int] = []
var _scenery_batches: Dictionary[MultiMesh, Dictionary] = {}
var _lightweight_scenery := false
var _blocks: MultiMesh
var _block_counts: Array[int] = []
const BLOCKS_PER_CHUNK := 12
var _contacts: MultiMesh
var _contact_counts: Array[int] = []
const CONTACTS_PER_CHUNK := 24
var _bridge_embankment_mat: StandardMaterial3D
var _bridge_water_mat: ShaderMaterial
var _bridge_rail_mat: StandardMaterial3D
var _bridge_accent_glow_mat: StandardMaterial3D
var _bridge_lamp_glow_mat: StandardMaterial3D
var _bridge_snow_mat: StandardMaterial3D
var _bridge_viaduct_mat: StandardMaterial3D
var _portal_hill_mat: ShaderMaterial
var _portal_rock_mat: StandardMaterial3D
var _country_hill_mat: StandardMaterial3D
var _country_field_mat: ShaderMaterial
var _tunnel_vault_mat: ShaderMaterial
var _tunnel_tile_mat: ShaderMaterial
var _bridge_train_win_mat: StandardMaterial3D
var _boat_cabin_mat: StandardMaterial3D
var _turbine_beacon_mat: StandardMaterial3D
var _debug_bridge_min_x := INF
var _vice_ocean_node: MeshInstance3D
var _cur_vice := 0.0
var _cur_mid_sky := Color("#F05A98")

# Living world ambience (distinct regular world + unique Vice City!)
var ambient_root: Node3D
var _sky_plane: Node3D
var _bridge_train: Node3D
var _bridge_boats: Array[Node3D] = []
var _park_balloons: Array[Node3D] = []
var _country_turbines: Array[Node3D] = []
var _country_turbine_rotors: Array[Node3D] = []
var _country_turbine_beacons: Array[MeshInstance3D] = []
var _city_crane: Node3D
var _city_crane_beacon: MeshInstance3D
var _vice_heli: Node3D
var _vice_heli_rotor: Node3D
var _vice_heli_tail_rotor: Node3D
var _vice_heli_strobe_r: MeshInstance3D
var _vice_heli_strobe_b: MeshInstance3D
var _vice_heli_lamp: Node3D
var _vice_heli_target_x := 0.0
var _vice_chase_active := false
var _vice_blimp: Node3D
var _vice_yachts: Array[Node3D] = []
var _season_birds: Node3D
var _season_bird_wings: Array[Node3D] = []
var _winter_aurora: MeshInstance3D
var _ambient_clock := 0.0
var _atmo_last_sig := ""

var current_zone := "city"
var _forced_zone := ""
var _showroom_mode := false
var zone_bridge_nodes: Array[Node3D] = []
var zone_bridge_abutment_in_nodes: Array[Node3D] = []
var zone_bridge_abutment_out_nodes: Array[Node3D] = []
var zone_country_nodes: Array[Node3D] = []
var zone_country_hill_mid_nodes: Array[MeshInstance3D] = []
var zone_country_hill_in_nodes: Array[MeshInstance3D] = []
var zone_country_hill_out_nodes: Array[MeshInstance3D] = []
var zone_country_field_nodes: Array[Node3D] = []
var zone_country_plot_nodes: Array[Node3D] = []
var zone_tunnel_nodes: Array[Node3D] = []
var zone_tunnel_portal_in_nodes: Array[Node3D] = []
var zone_tunnel_portal_out_nodes: Array[Node3D] = []
var _road_mesh_default: ArrayMesh
var _road_mesh_bridge: ArrayMesh
var _road_mesh_country: ArrayMesh

var environment: Environment
var sky_mat: ShaderMaterial
var sun: DirectionalLight3D

var ground_node: MeshInstance3D
var chunk_nodes: Array[MeshInstance3D] = []
var curb_glow_nodes: Array[Node3D] = []
var chunk_slots: Array[int] = [] # world chunk index in each slot

var prop_pools: Dictionary = {} # MultiMesh and placements grouped by road chunk
var prop_counts: Dictionary = {} # prop_name -> Array[int] per slot

# Weather layers
var weather_root: Node3D
var rain_mesh: MultiMeshInstance3D
var rain_mat: ShaderMaterial
var snow_mesh: MultiMeshInstance3D
var snow_mat: ShaderMaterial
var leaf_mesh: MultiMeshInstance3D
var leaf_mat: ShaderMaterial
var _fall := Vector3.ZERO

var current_biome := "summer"
var current_weather := "clear"
var _forced_biome := ""
var _forced_weather := ""
var _weather_timer := 52.0
var _cur_wetness := 0.0
var _cur_rain := 0.0
var _cur_snow_fx := 0.0
var _cur_leaves_fx := 0.0
var _dusk := 0.0
var _night := 0.0
var _cur_autumn := 0.0
var _under_cover := 0.0
var _still := Host.user_args().has("--reduce-motion")
var _cur_zenith := Color("#1457AD")
var _cur_horizon := Color("#88BCE8")
var _cur_cloud := 0.45
var _cur_sun_col := Color("#FFF6E6")
var _cur_sun_energy := 1.45
var _cur_amb_col := Color("#DCEEFF")
var _cur_amb_energy := 0.55
var _cur_fog_col := Color("#8AC0EA")
var _cur_fog_begin := 110.0
var _cur_fog_end := 280.0
var _cur_snow := 0.0
var _cur_glow := 0.0
var _cur_curb_col := Color("#0574F8")
var _cur_exposure := 1.0
var _storm_active := false
var _lightning_flash := 0.0
var _lightning_timer := 0.0

var _season_palettes: Dictionary = {}
var _last_center_chunk := -999999
var _placed_biome_override := ""
var _placed_zone_override := ""
var _player_z := 0.0
var _next_chunk_prepared := false


func setup(env: Environment, dir_light: DirectionalLight3D, initial_biome: String = "summer") -> void:
	environment = env
	sun = dir_light
	_build_materials()
	_build_sky()
	_build_ground()
	_build_pools()
	_build_chunks()
	_build_weather()
	_build_ambient_life()
	reset_for_run(initial_biome if initial_biome != "summer" else "")


## The driver compiles the tunnel and water shaders on first draw, even when
## the incoming section is already beyond the fog. Reuse a single section of
## each type behind the loader, without modifying the live streaming slots.
func warm_sections() -> Node3D:
	var preview := Node3D.new()
	add_child(preview)
	for item: Node3D in [zone_bridge_nodes[0], zone_country_nodes[0], zone_country_hill_mid_nodes[0], zone_country_field_nodes[0],
			zone_country_plot_nodes[0], zone_tunnel_nodes[0], zone_tunnel_portal_in_nodes[0]]:
		var section := item.duplicate(0) as Node3D
		section.position.z += CHUNK_LEN
		section.show()
		preview.add_child(section)
	# A narrow title camera can cull the distant field and ocean.
	var mesh := BoxMesh.new()
	for mat: Material in [_country_field_mat, _vice_ocean_node.material_override, curb_glow_mat, _bridge_embankment_mat]:
		var patch := MeshInstance3D.new()
		patch.mesh = mesh
		patch.material_override = mat
		patch.position = Vector3(0.0, 1.0, 9.0)
		preview.add_child(patch)
	# The seasonal pools have zero visible instances on a summer start.
	# Use the same mesh and material but never write into the live buffer.
	for pool: MultiMesh in [_palm_multi, _lifeguard_multi, _neon_sign_multi, _lamp_glows.multimesh]:
		var sample := MultiMesh.new()
		sample.transform_format = MultiMesh.TRANSFORM_3D
		sample.use_colors = pool.use_colors
		sample.use_custom_data = pool.use_custom_data
		sample.mesh = pool.mesh
		sample.instance_count = 1
		sample.set_instance_transform(0, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.4, 18.0)))
		var instance := MultiMeshInstance3D.new()
		instance.multimesh = sample
		instance.material_override = _scenery_batches[pool].node.material_override
		preview.add_child(instance)
	var rain := rain_mesh.duplicate(0) as Node3D
	rain.show()
	preview.add_child(rain)
	return preview


func _build_materials() -> void:
	# Use the same atlas, grain, texture periods and seasonal palettes as Live City.
	_scenery = Scenery.new("summer")
	_season_palettes = _scenery.index.seasons
	scenery_mat = ShaderMaterial.new()
	scenery_mat.shader = preload("res://shaders/drive/drive_scenery.gdshader")
	for key in ["detail", "foliage_layer", "macro", "macro_scale", "gain", "texture_periods", "detail_texels"]:
		scenery_mat.set_shader_parameter(key, _scenery.material.get_shader_parameter(key))
	for kind in ["asphalt", "window", "grass", "pavement"]:
		scenery_mat.set_shader_parameter(kind + "_layer", float(_scenery.layer_of(kind)))
	scenery_mat.set_shader_parameter("road_half", GameConfig.ROAD_HALF)
	scenery_mat.set_shader_parameter("snow_color", Vector3(0.74, 0.81, 0.88))

	curb_glow_mat = StandardMaterial3D.new()
	curb_glow_mat.albedo_color = Color("#00F0FF")
	curb_glow_mat.emission_enabled = true
	curb_glow_mat.emission = Color("#00F0FF")
	curb_glow_mat.emission_energy_multiplier = 0.0
	curb_glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	curb_glow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	curb_glow_mat_alt = StandardMaterial3D.new()
	curb_glow_mat_alt.albedo_color = Color("#FF4FA3")
	curb_glow_mat_alt.emission_enabled = true
	curb_glow_mat_alt.emission = Color("#FF4FA3")
	curb_glow_mat_alt.emission_energy_multiplier = 0.0
	curb_glow_mat_alt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	curb_glow_mat_alt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA


func _build_sky() -> void:
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/drive/drive_sky.gdshader")
	var clouds := load("res://textures/clouds.png") as Texture2D
	if clouds != null:
		sky_mat.set_shader_parameter("cloud_texture", clouds)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_sky_affect = 0.0
	environment.fog_density = MiniGameLighting.HAZE_DENSITY
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_sky_contribution = 0.0
	environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR


func _build_ground() -> void:
	ground_node = MeshInstance3D.new()
	ground_node.name = "GroundPlane"
	var pm := PlaneMesh.new()
	pm.size = Vector2(GROUND_OUT * 4.5, 900.0)
	ground_node.mesh = pm
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color("#5F8D4E")
	gmat.roughness = 0.95
	ground_node.material_override = gmat
	ground_node.position = Vector3(0.0, -0.85, 200.0)
	ground_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground_node)

	# Animated turquoise Miami Beach ocean along the right (-X) waterfront in Vice City!
	_vice_ocean_node = MeshInstance3D.new()
	_vice_ocean_node.name = "ViceOcean"
	var om := PlaneMesh.new()
	om.size = Vector2(240.0, 900.0)
	_vice_ocean_node.mesh = om
	var omat := ShaderMaterial.new()
	omat.shader = load("res://shaders/drive/vice_ocean.gdshader")
	_vice_ocean_node.material_override = omat
	_vice_ocean_node.position = Vector3(-139.0, 0.03, 200.0)
	_vice_ocean_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_vice_ocean_node.visible = false
	add_child(_vice_ocean_node)


# Keep a CPU copy per road slot. Only the occupied prefix of each GPU batch
# is drawn, including seasonal props (formerly parked below the ground).
func _register_batch(node: MultiMeshInstance3D, counts: Array[int]) -> Dictionary:
	var multi := node.multimesh
	node.visible = false
	multi.visible_instance_count = 0
	var placements: Array[Array] = []
	var offsets: Array[int] = []
	for slot in TOTAL_CHUNKS:
		placements.append([])
		offsets.append(-1)
	counts.resize(TOTAL_CHUNKS)
	counts.fill(0)
	var batch := {
		"multi": multi, "node": node, "bounds": multi.mesh.get_aabb(),
		"placements": placements, "counts": counts, "offsets": offsets,
	}
	_scenery_batches[multi] = batch
	return batch


func _build_pools() -> void:
	var all_props: Array[String] = []
	all_props.append_array(HOMES)
	all_props.append_array(BLOCKS)
	all_props.append_array(TOWERS)
	all_props.append_array(TREES)
	all_props.append_array(KIOSKS)
	all_props.append_array(["parking/bench", "parking/bin", "parking/flower_pot"])
	all_props.append("street/bush")
	all_props.append("street/lamp")

	for prop in all_props:
		var path := "res://scenery/%s.glb" % prop
		var mesh := ModelFactory.mesh_of(path)
		if mesh == null:
			continue
		var cap := 6
		if prop.begins_with("trees/"):
			cap = 14
		elif prop == "street/bush":
			cap = 10
		elif prop == "street/lamp":
			cap = 8
		elif prop.begins_with("buildings/"):
			cap = BLOCKS_PER_CHUNK

		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.use_colors = true # Required under GL Compatibility so vertex colors stay bright!
		multi.use_custom_data = true
		multi.mesh = mesh
		multi.instance_count = TOTAL_CHUNKS * cap
		var node := MultiMeshInstance3D.new()
		node.name = "Pool_%s" % prop.replace("/", "_")
		node.multimesh = multi
		node.material_override = scenery_mat
		# Facades use simple shadow casters instead of rendering all window triangles.
		if prop.begins_with("buildings/"):
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		var counts: Array[int] = []
		prop_pools[prop] = _register_batch(node, counts)
		prop_counts[prop] = counts

	# Procedural tropical palm tree MultiMesh pool for Vice City bonus level
	_palm_multi = MultiMesh.new()
	_palm_multi.transform_format = MultiMesh.TRANSFORM_3D
	_palm_multi.use_colors = true
	_palm_multi.mesh = _create_palm_mesh()
	_palm_multi.instance_count = TOTAL_CHUNKS * PALM_PER_CHUNK
	var palm_node := MultiMeshInstance3D.new()
	palm_node.name = "Pool_VicePalms"
	palm_node.multimesh = _palm_multi
	var pmat := StandardMaterial3D.new()
	pmat.vertex_color_use_as_albedo = true
	pmat.roughness = 0.78
	pmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	palm_node.material_override = pmat
	palm_node.extra_cull_margin = 350.0
	add_child(palm_node)
	_register_batch(palm_node, _palm_counts)

	# Procedural Miami Beach lifeguard towers (right sandy waterfront in Vice City)
	_lifeguard_multi = MultiMesh.new()
	_lifeguard_multi.transform_format = MultiMesh.TRANSFORM_3D
	_lifeguard_multi.use_colors = true
	_lifeguard_multi.mesh = _create_lifeguard_mesh()
	_lifeguard_multi.instance_count = TOTAL_CHUNKS * LIFEGUARD_PER_CHUNK
	var lg_node := MultiMeshInstance3D.new()
	lg_node.name = "Pool_ViceLifeguards"
	lg_node.multimesh = _lifeguard_multi
	var lgmat := StandardMaterial3D.new()
	lgmat.vertex_color_use_as_albedo = true
	lgmat.roughness = 0.68
	lgmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	lg_node.material_override = lgmat
	lg_node.extra_cull_margin = 350.0
	add_child(lg_node)
	_register_batch(lg_node, _lifeguard_counts)

	# Glowing Art Deco neon hotel architectural trim bars (left Ocean Drive promenade in Vice City)
	_neon_sign_multi = MultiMesh.new()
	_neon_sign_multi.transform_format = MultiMesh.TRANSFORM_3D
	_neon_sign_multi.use_colors = true
	var nbm := BoxMesh.new()
	nbm.size = Vector3(0.14, 0.22, 1.0)
	_neon_sign_multi.mesh = nbm
	_neon_sign_multi.instance_count = TOTAL_CHUNKS * NEON_PER_CHUNK
	var ns_node := MultiMeshInstance3D.new()
	ns_node.name = "Pool_ViceNeon"
	ns_node.multimesh = _neon_sign_multi
	var nsmat := StandardMaterial3D.new()
	nsmat.vertex_color_use_as_albedo = true
	nsmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ns_node.material_override = nsmat
	ns_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ns_node.extra_cull_margin = 350.0
	add_child(ns_node)
	_register_batch(ns_node, _neon_sign_counts)

	# Seasonal roadside pools (Summer flowers/umbrellas, Autumn leaf piles/benches, Winter snowmen/drifts/spruces, night streetlights)
	var vcol_mat := StandardMaterial3D.new()
	vcol_mat.vertex_color_use_as_albedo = true
	vcol_mat.roughness = 0.80
	vcol_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var make_pool := func(pname: String, mesh: Mesh, per_chunk: int, mat: Material, use_colors: bool = true) -> Dictionary:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = use_colors
		mm.mesh = mesh
		mm.instance_count = TOTAL_CHUNKS * per_chunk
		var mmi := MultiMeshInstance3D.new()
		mmi.name = pname
		mmi.multimesh = mm
		mmi.material_override = mat
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.extra_cull_margin = 350.0
		add_child(mmi)
		var cnt: Array[int] = []
		_register_batch(mmi, cnt)
		return {"multi": mm, "counts": cnt, "node": mmi}

	var sf: Dictionary = make_pool.call("Pool_SummerFlowers", _create_summer_flower_mesh(), SUMMER_FLOWER_PER_CHUNK, vcol_mat)
	_summer_flower_multi = sf.multi; _summer_flower_counts = sf.counts
	var su: Dictionary = make_pool.call("Pool_SummerUmbrellas", _create_summer_umbrella_mesh(), SUMMER_UMBRELLA_PER_CHUNK, vcol_mat)
	_summer_umbrella_multi = su.multi; _summer_umbrella_counts = su.counts
	var ap: Dictionary = make_pool.call("Pool_AutumnPiles", _create_autumn_pile_mesh(), AUTUMN_PILE_PER_CHUNK, vcol_mat)
	_autumn_pile_multi = ap.multi; _autumn_pile_counts = ap.counts
	var ab: Dictionary = make_pool.call("Pool_AutumnBenches", _create_autumn_bench_mesh(), AUTUMN_BENCH_PER_CHUNK, vcol_mat)
	_autumn_bench_multi = ab.multi; _autumn_bench_counts = ab.counts
	var ws: Dictionary = make_pool.call("Pool_WinterSnowmen", _create_winter_snowman_mesh(), WINTER_SNOWMAN_PER_CHUNK, vcol_mat)
	_winter_snowman_multi = ws.multi; _winter_snowman_counts = ws.counts
	var wd: Dictionary = make_pool.call("Pool_WinterDrifts", _create_winter_drift_mesh(), WINTER_DRIFT_PER_CHUNK, vcol_mat)
	_winter_drift_multi = wd.multi; _winter_drift_counts = wd.counts
	var wf: Dictionary = make_pool.call("Pool_WinterFestive", _create_winter_festive_mesh(), WINTER_FESTIVE_PER_CHUNK, vcol_mat)
	_winter_festive_multi = wf.multi; _winter_festive_counts = wf.counts

	# Only the small halos are transparent. The road and pavement receive light in their own shader.
	_street_glow_mat = ShaderMaterial.new()
	_street_glow_mat.shader = preload("res://shaders/drive/street_light.gdshader")
	var halo_mesh := QuadMesh.new()
	halo_mesh.size = Vector2(4.8, 6.2)
	var halos: Dictionary = make_pool.call("StreetLights", halo_mesh, LAMPS_PER_CHUNK, _street_glow_mat, false)
	_lamp_glows = halos.node
	_lamp_halos = halos.multi
	_lamp_counts = halos.counts

	var blocks: Dictionary = make_pool.call("FacadeShadows", BoxMesh.new(), BLOCKS_PER_CHUNK, null, false)
	_blocks = blocks.multi
	_block_counts = blocks.counts
	blocks.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	var contacts: Dictionary = make_pool.call("TreeShadows", Models.contact_mesh(), CONTACTS_PER_CHUNK, Models.contact_material(), false)
	_contacts = contacts.multi
	_contact_counts = contacts.counts


func _create_palm_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var trunk_c1 := Color("#7D5234")
	var trunk_c2 := Color("#9A6B47")
	var segs := 6
	var sides := 6
	var prev_ring: Array[Vector3] = []
	var crown := Vector3.ZERO
	for s in range(segs + 1):
		var t := float(s) / float(segs)
		var y := t * 7.2
		var bend_x := sin(t * PI * 0.65) * 1.15
		var rad := lerpf(0.32, 0.19, t)
		var ring: Array[Vector3] = []
		for k in sides:
			var a := TAU * float(k) / float(sides)
			ring.append(Vector3(bend_x + cos(a) * rad, y, sin(a) * rad))
		if not prev_ring.is_empty():
			var col := trunk_c1.lerp(trunk_c2, 0.5 + 0.5 * (float(s % 2)))
			for k in sides:
				var kn := (k + 1) % sides
				st.set_color(col); st.add_vertex(prev_ring[k])
				st.set_color(col); st.add_vertex(prev_ring[kn])
				st.set_color(col); st.add_vertex(ring[kn])
				st.set_color(col); st.add_vertex(prev_ring[k])
				st.set_color(col); st.add_vertex(ring[kn])
				st.set_color(col); st.add_vertex(ring[k])
		prev_ring = ring
		crown = Vector3(bend_x, y, 0.0)

	# Fibrous 3-ring crownshaft overlapping solidly inside trunk top (y = 6.72..7.52) so fronds NEVER float!
	var collar_specs := [
		{"y": 6.72, "r": 0.22, "c": Color("#5B4A2D")},
		{"y": 7.12, "r": 0.36, "c": Color("#3E6E36")},
		{"y": 7.52, "r": 0.22, "c": Color("#247C45")},
	]
	var prev_c: Array[Vector3] = []
	var prev_cc: Color = Color("#5B4A2D")
	for cs: Dictionary in collar_specs:
		var cring: Array[Vector3] = []
		var cr := float(cs.r)
		var cy := float(cs.y)
		var cc: Color = cs.c
		for k in sides:
			var a := TAU * float(k) / float(sides)
			cring.append(Vector3(crown.x + cos(a) * cr, cy, sin(a) * cr))
		if not prev_c.is_empty():
			for k in sides:
				var kn := (k + 1) % sides
				st.set_color(prev_cc); st.add_vertex(prev_c[k])
				st.set_color(prev_cc); st.add_vertex(prev_c[kn])
				st.set_color(cc); st.add_vertex(cring[kn])
				st.set_color(prev_cc); st.add_vertex(prev_c[k])
				st.set_color(cc); st.add_vertex(cring[kn])
				st.set_color(cc); st.add_vertex(cring[k])
		prev_c = cring
		prev_cc = cc
	# Cap crownshaft top cleanly
	var cap_top := Vector3(crown.x, 7.62, 0.0)
	for k in sides:
		var kn := (k + 1) % sides
		st.set_color(prev_cc); st.add_vertex(prev_c[k])
		st.set_color(prev_cc); st.add_vertex(prev_c[kn])
		st.set_color(Color("#2E8F52")); st.add_vertex(cap_top)

	# 10 lush multi-tiered arched tropical palm fronds anchored with WIDE solid stem bases inside the crownshaft!
	var leaf_base := Color("#1E7A4B")
	var leaf_tip := Color("#4ED17E")
	for f in 10:
		var is_upper := f >= 6
		var ang := TAU * float(f if not is_upper else f - 6) / (4.0 if is_upper else 6.0) + (0.42 if is_upper else 0.0)
		var dir := Vector3(cos(ang), 0.0, sin(ang))
		var side := Vector3(-sin(ang), 0.0, cos(ang))
		var len_k := 0.82 if is_upper else 1.08
		var lift := 0.28 if is_upper else 0.0
		var base_pt := crown + Vector3(0.0, 0.14 if is_upper else -0.02, 0.0) + dir * 0.06
		var w0 := side * 0.16
		var p1 := crown + dir * (1.10 * len_k) + Vector3(0.0, 0.62 + lift, 0.0)
		var p2 := crown + dir * (2.48 * len_k) + Vector3(0.0, 0.26 + lift * 0.55, 0.0)
		var p3 := crown + dir * (3.78 * len_k) + Vector3(0.0, (-0.24 if is_upper else -0.82), 0.0)
		var w1 := side * (0.44 if is_upper else 0.52)
		var w2 := side * (0.30 if is_upper else 0.38)
		st.set_color(leaf_base); st.add_vertex(base_pt - w0)
		st.set_color(leaf_base); st.add_vertex(base_pt + w0)
		st.set_color(leaf_base); st.add_vertex(p1 + w1)
		st.set_color(leaf_base); st.add_vertex(base_pt - w0)
		st.set_color(leaf_base); st.add_vertex(p1 + w1)
		st.set_color(leaf_base); st.add_vertex(p1 - w1)
		st.set_color(leaf_base); st.add_vertex(p1 - w1)
		st.set_color(leaf_base); st.add_vertex(p1 + w1)
		st.set_color(leaf_tip); st.add_vertex(p2 + w2)
		st.set_color(leaf_base); st.add_vertex(p1 - w1)
		st.set_color(leaf_tip); st.add_vertex(p2 + w2)
		st.set_color(leaf_tip); st.add_vertex(p2 - w2)
		st.set_color(leaf_tip); st.add_vertex(p2 - w2)
		st.set_color(leaf_tip); st.add_vertex(p2 + w2)
		st.set_color(leaf_tip); st.add_vertex(p3)

	# 3 small coconuts tucked snug underneath the crownshaft collar
	var nut_c := Color("#5A3921")
	for c in 3:
		var ca := TAU * float(c) / 3.0
		var nc := crown + Vector3(cos(ca) * 0.22, -0.22, sin(ca) * 0.22)
		var r := 0.14
		var top := nc + Vector3(0, r, 0)
		var bot := nc + Vector3(0, -r, 0)
		var l := nc + Vector3(-r, 0, 0)
		var rr := nc + Vector3(r, 0, 0)
		var ff := nc + Vector3(0, 0, r)
		var bb := nc + Vector3(0, 0, -r)
		for tri: Array in [[top, ff, rr], [top, rr, bb], [top, bb, l], [top, l, ff], [bot, rr, ff], [bot, bb, rr], [bot, l, bb], [bot, ff, l]]:
			for pt: Vector3 in tri:
				st.set_color(nut_c); st.add_vertex(pt)

	st.generate_normals()
	return st.commit()


func _create_lifeguard_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var add_box := func(cx: float, cy: float, cz: float, sx: float, sy: float, sz: float, col: Color):
		var hx := sx * 0.5
		var hy := sy * 0.5
		var hz := sz * 0.5
		var p000 := Vector3(cx - hx, cy - hy, cz - hz)
		var p100 := Vector3(cx + hx, cy - hy, cz - hz)
		var p110 := Vector3(cx + hx, cy + hy, cz - hz)
		var p010 := Vector3(cx - hx, cy + hy, cz - hz)
		var p001 := Vector3(cx - hx, cy - hy, cz + hz)
		var p101 := Vector3(cx + hx, cy - hy, cz + hz)
		var p111 := Vector3(cx + hx, cy + hy, cz + hz)
		var p011 := Vector3(cx - hx, cy + hy, cz + hz)
		var quads := [
			[p000, p010, p110, p100],
			[p101, p111, p011, p001],
			[p001, p011, p010, p000],
			[p100, p110, p111, p101],
			[p010, p011, p111, p110],
			[p001, p000, p100, p101],
		]
		for q: Array in quads:
			st.set_color(col); st.add_vertex(q[0])
			st.set_color(col); st.add_vertex(q[1])
			st.set_color(col); st.add_vertex(q[2])
			st.set_color(col); st.add_vertex(q[0])
			st.set_color(col); st.add_vertex(q[2])
			st.set_color(col); st.add_vertex(q[3])
	var wood := Color("#F2E8D8")
	var white := Color("#FFFFFF")
	# 4 stilts
	for sx: float in [-1.25, 1.25]:
		for sz: float in [-1.25, 1.25]:
			add_box.call(sx, 1.25, sz, 0.22, 2.5, 0.22, wood)
	# Platform deck
	add_box.call(0.0, 2.55, 0.0, 3.6, 0.22, 3.4, wood)
	# Cabin body (uses white so instance color tints it pastel turquoise/coral/yellow!)
	add_box.call(0.0, 3.85, 0.0, 2.6, 2.4, 2.5, white)
	# Window band
	add_box.call(0.0, 4.15, 0.0, 2.68, 0.72, 2.58, Color("#243B55"))
	# Slanted roof cap
	add_box.call(0.0, 5.25, 0.0, 3.4, 0.28, 3.3, white)
	# Small entry stairs toward road (+X)
	add_box.call(2.15, 1.25, 0.0, 0.9, 0.16, 1.1, wood)
	add_box.call(2.65, 0.55, 0.0, 0.9, 0.16, 1.1, wood)
	st.generate_normals()
	return st.commit()


func _add_st_box(st: SurfaceTool, cx: float, cy: float, cz: float, sx: float, sy: float, sz: float, col: Color) -> void:
	var hx := sx * 0.5; var hy := sy * 0.5; var hz := sz * 0.5
	var p := [
		Vector3(cx - hx, cy - hy, cz - hz), Vector3(cx + hx, cy - hy, cz - hz),
		Vector3(cx + hx, cy + hy, cz - hz), Vector3(cx - hx, cy + hy, cz - hz),
		Vector3(cx - hx, cy - hy, cz + hz), Vector3(cx + hx, cy - hy, cz + hz),
		Vector3(cx + hx, cy + hy, cz + hz), Vector3(cx - hx, cy + hy, cz + hz),
	]
	for q: Array in [[0,1,2,3], [5,4,7,6], [4,0,3,7], [1,5,6,2], [3,2,6,7], [4,5,1,0]]:
		st.set_color(col); st.add_vertex(p[q[0]])
		st.set_color(col); st.add_vertex(p[q[1]])
		st.set_color(col); st.add_vertex(p[q[2]])
		st.set_color(col); st.add_vertex(p[q[0]])
		st.set_color(col); st.add_vertex(p[q[2]])
		st.set_color(col); st.add_vertex(p[q[3]])


func _add_st_oct(st: SurfaceTool, center: Vector3, rx: float, ry: float, col: Color) -> void:
	var top := center + Vector3(0, ry, 0)
	var bot := center + Vector3(0, -ry, 0)
	var l := center + Vector3(-rx, 0, 0); var r := center + Vector3(rx, 0, 0)
	var f := center + Vector3(0, 0, rx); var b := center + Vector3(0, 0, -rx)
	for tri: Array in [[top, f, r], [top, r, b], [top, b, l], [top, l, f], [bot, r, f], [bot, b, r], [bot, l, b], [bot, f, l]]:
		for pt: Vector3 in tri:
			st.set_color(col); st.add_vertex(pt)


func _create_summer_flower_mesh() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_st_box(st, 0.0, 0.24, 0.0, 1.35, 0.48, 2.30, Color("#D7DCE4"))
	_add_st_box(st, 0.0, 0.56, 0.0, 1.08, 0.34, 1.98, Color("#3F8F45"))
	var blooms := [Color("#FF5C8D"), Color("#FFD600"), Color("#FF7043"), Color("#EC407A"), Color("#FFEE58")]
	for i in 5:
		var bz := lerpf(-0.72, 0.72, float(i) / 4.0)
		var bx := -0.22 if i % 2 == 0 else 0.22
		_add_st_oct(st, Vector3(bx, 0.78, bz), 0.22, 0.18, blooms[i])
	st.generate_normals(); return st.commit()


func _create_summer_umbrella_mesh() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_st_box(st, 0.0, 1.4, 0.0, 0.12, 2.8, 0.12, Color("#6D7888"))
	_add_st_box(st, 0.0, 0.72, 0.0, 1.25, 0.12, 1.25, Color("#F8FAFC"))
	var segs := 8
	var top := Vector3(0.0, 3.35, 0.0)
	var cols := [Color("#ED4621"), Color("#FFFFFF")]
	for s in segs:
		var a0 := TAU * float(s) / float(segs)
		var a1 := TAU * float(s + 1) / float(segs)
		var p0 := Vector3(cos(a0) * 1.65, 2.65, sin(a0) * 1.65)
		var p1 := Vector3(cos(a1) * 1.65, 2.65, sin(a1) * 1.65)
		var c: Color = cols[s % 2]
		st.set_color(c); st.add_vertex(top)
		st.set_color(c); st.add_vertex(p1)
		st.set_color(c); st.add_vertex(p0)
	st.generate_normals(); return st.commit()


func _create_autumn_pile_mesh() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_st_oct(st, Vector3(0.0, 0.14, 0.0), 1.05, 0.34, Color("#D97706"))
	_add_st_oct(st, Vector3(0.55, 0.10, 0.45), 0.72, 0.24, Color("#EA580C"))
	_add_st_oct(st, Vector3(-0.48, 0.10, -0.35), 0.68, 0.22, Color("#F59E0B"))
	_add_st_oct(st, Vector3(0.18, 0.20, -0.25), 0.52, 0.20, Color("#B91C1C"))
	st.generate_normals(); return st.commit()


func _create_autumn_bench_mesh() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wood := Color("#8D5B32")
	var iron := Color("#2B3240")
	_add_st_box(st, 0.0, 0.52, 0.0, 0.58, 0.10, 2.10, wood)
	_add_st_box(st, -0.24, 0.92, 0.0, 0.10, 0.56, 2.10, wood)
	for lz: float in [-0.88, 0.88]:
		_add_st_box(st, 0.0, 0.28, lz, 0.52, 0.56, 0.10, iron)
	_add_st_box(st, -0.35, 1.55, 1.45, 0.10, 3.1, 0.10, iron)
	_add_st_oct(st, Vector3(-0.35, 3.18, 1.45), 0.22, 0.26, Color("#FFBF47"))
	st.generate_normals(); return st.commit()


func _create_winter_snowman_mesh() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var snow := Color("#F4F8FC")
	_add_st_oct(st, Vector3(0.0, 0.52, 0.0), 0.62, 0.56, snow)
	_add_st_oct(st, Vector3(0.0, 1.24, 0.0), 0.45, 0.42, snow)
	_add_st_oct(st, Vector3(0.0, 1.78, 0.0), 0.31, 0.30, snow)
	_add_st_box(st, 0.0, 1.54, 0.0, 0.56, 0.12, 0.56, Color("#ED4621"))
	_add_st_box(st, 0.0, 2.14, 0.0, 0.36, 0.30, 0.36, Color("#3B82F6"))
	_add_st_box(st, 0.0, 1.78, -0.36, 0.08, 0.08, 0.28, Color("#FF7A18"))
	st.generate_normals(); return st.commit()


func _create_winter_drift_mesh() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_st_oct(st, Vector3(0.0, 0.12, 0.0), 1.45, 0.48, Color("#EEF4FA"))
	_add_st_oct(st, Vector3(0.65, 0.08, 0.90), 1.05, 0.34, Color("#DAE6F2"))
	st.generate_normals(); return st.commit()


func _create_winter_festive_mesh() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_st_box(st, 0.0, 0.45, 0.0, 0.44, 0.9, 0.44, Color("#6D4C30"))
	var tiers := [[1.4, 1.65, 1.6], [2.45, 1.25, 1.4], [3.35, 0.85, 1.2]]
	for t: Array in tiers:
		var ty := float(t[0]); var tr := float(t[1]); var th := float(t[2])
		var tip := Vector3(0.0, ty + th * 0.6, 0.0)
		for k in 6:
			var a0 := TAU * float(k) / 6.0
			var a1 := TAU * float(k + 1) / 6.0
			var p0 := Vector3(cos(a0) * tr, ty - th * 0.4, sin(a0) * tr)
			var p1 := Vector3(cos(a1) * tr, ty - th * 0.4, sin(a1) * tr)
			st.set_color(Color("#2D6B4A")); st.add_vertex(tip)
			st.set_color(Color("#E6F0F8")); st.add_vertex(p1)
			st.set_color(Color("#22573B")); st.add_vertex(p0)
	var o_cols := [Color("#FF4FA3"), Color("#FFD600"), Color("#38BDF8"), Color("#ED4621")]
	for oi in 4:
		var oa := TAU * float(oi) / 4.0
		_add_st_oct(st, Vector3(cos(oa) * 1.12, 1.52 + float(oi % 2) * 0.72, sin(oa) * 1.12), 0.16, 0.16, o_cols[oi])
	_add_st_oct(st, Vector3(0.0, 4.18, 0.0), 0.24, 0.30, Color("#FFD600"))
	st.generate_normals(); return st.commit()


func _put_season_prop(mm: MultiMesh, counts: Array[int], per_chunk: int, slot: int, xf: Transform3D, col: Color = Color.WHITE) -> void:
	if mm == null or slot < 0 or slot >= counts.size():
		return
	var used: int = counts[slot]
	if used >= per_chunk:
		return
	_scenery_batches[mm].placements[slot].append([xf, col])
	counts[slot] = used + 1


# These are small lights or distant fittings. The default 64 × 32 grid
# would spend more triangles on the bridge beacons than on the bridge.
static func _small_sphere(radius: float) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 16
	mesh.rings = 8
	return mesh


# Bake static local pieces once per material into a single clean triangle mesh.
# Extracts VERTEX + NORMAL explicitly so indexed primitives (Box/Cylinder/Sphere)
# and custom SurfaceTool meshes (tunnel vault/ribs) never drop on format mismatch.
func _batch_structure(root: Node3D) -> void:
	var groups := {}
	for piece: MeshInstance3D in root.get_children():
		var material := piece.material_override
		if not groups.has(material):
			var surface := SurfaceTool.new()
			surface.begin(Mesh.PRIMITIVE_TRIANGLES)
			groups[material] = surface
		var st: SurfaceTool = groups[material]
		var xf := piece.transform
		var nxf := xf.basis.inverse().transposed()
		var arrays := piece.mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var has_norms := arrays[Mesh.ARRAY_NORMAL] != null and (arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array).size() == verts.size()
		var norms: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if has_norms else PackedVector3Array()
		var has_uvs := arrays[Mesh.ARRAY_TEX_UV] != null and (arrays[Mesh.ARRAY_TEX_UV] as PackedVector2Array).size() == verts.size()
		var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV] if has_uvs else PackedVector2Array()
		var has_idx := arrays[Mesh.ARRAY_INDEX] != null and (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() > 0
		if has_idx:
			var idxs: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			for idx in idxs:
				if has_norms:
					st.set_normal((nxf * norms[idx]).normalized())
				st.set_uv(uvs[idx] if has_uvs else Vector2.ZERO)
				st.add_vertex(xf * verts[idx])
		else:
			for vi in verts.size():
				if has_norms:
					st.set_normal((nxf * norms[vi]).normalized())
				st.set_uv(uvs[vi] if has_uvs else Vector2.ZERO)
				st.add_vertex(xf * verts[vi])
		piece.free()
	for material: Material in groups:
		var st_out: SurfaceTool = groups[material]
		st_out.index()
		var batch := MeshInstance3D.new()
		batch.mesh = st_out.commit()
		batch.material_override = material
		batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(batch)


func _build_chunks() -> void:
	chunk_slots.resize(TOTAL_CHUNKS)
	chunk_slots.fill(-999999)
	_road_mesh_default = _create_road_mesh(true, false)
	_road_mesh_bridge = _create_road_mesh(false, false)
	_road_mesh_country = _create_road_mesh(true, true)
	_bridge_embankment_mat = StandardMaterial3D.new()
	_bridge_embankment_mat.albedo_color = Color("#466838")
	_bridge_embankment_mat.roughness = 0.94

	_bridge_water_mat = ShaderMaterial.new()
	_bridge_water_mat.shader = preload("res://shaders/drive/bridge_water.gdshader")
	_bridge_rail_mat = StandardMaterial3D.new()
	_bridge_rail_mat.albedo_color = Color("#F2F6FC")
	_bridge_rail_mat.roughness = 0.55
	_bridge_accent_glow_mat = StandardMaterial3D.new()
	_bridge_accent_glow_mat.albedo_color = GameConfig.ACCENT
	_bridge_accent_glow_mat.emission_enabled = true
	_bridge_accent_glow_mat.emission = Color("#38A5FF")
	_bridge_accent_glow_mat.emission_energy_multiplier = 0.0
	_bridge_accent_glow_mat.roughness = 0.42
	_bridge_lamp_glow_mat = StandardMaterial3D.new()
	_bridge_lamp_glow_mat.albedo_color = Color("#FFEAB8")
	_bridge_lamp_glow_mat.emission_enabled = true
	_bridge_lamp_glow_mat.emission = Color("#FFD685")
	_bridge_lamp_glow_mat.emission_energy_multiplier = 0.15
	_bridge_lamp_glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_bridge_snow_mat = StandardMaterial3D.new()
	_bridge_snow_mat.albedo_color = Color(0.92, 0.95, 0.98, 0.0)
	_bridge_snow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_bridge_snow_mat.roughness = 0.92
	_bridge_viaduct_mat = StandardMaterial3D.new()
	_bridge_viaduct_mat.albedo_color = Color("#CBD5E1")
	_bridge_viaduct_mat.roughness = 0.72
	_portal_hill_mat = ShaderMaterial.new()
	var hill_shader := Shader.new()
	hill_shader.code = """
shader_type spatial;
render_mode cull_disabled;
uniform vec3 grass_col : source_color = vec3(0.29, 0.45, 0.23);
uniform vec3 rock_col : source_color = vec3(0.46, 0.47, 0.46);
uniform float snow_amount = 0.0;
varying vec3 v_pos;
varying vec3 v_nrm;
void vertex() {
	v_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_nrm = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
void fragment() {
	vec3 n = normalize(v_nrm);
	float up = clamp(n.y, 0.0, 1.0);
	float strata_hi = sin(v_pos.y * 1.18 + sin(v_pos.x * 0.16 + v_pos.z * 0.14) * 2.2) * 0.5 + 0.5;
	float strata_lo = sin(v_pos.y * 0.44 - v_pos.x * 0.11 + v_pos.z * 0.13) * 0.5 + 0.5;
	float f_detail = sin(v_pos.x * 0.48 + v_pos.z * 0.42) * sin(v_pos.z * 0.53 - v_pos.x * 0.31) * 0.5 + 0.5;
	float g_macro = sin(v_pos.x * 0.13 - v_pos.z * 0.11) * 0.5 + 0.5;
	float edge_noise = (g_macro - 0.5) * 0.22 + (f_detail - 0.5) * 0.14;
	// Organic rock-to-grass transition biased toward alpine meadow on upper dome & flanks (no rectangular grey stripe!)
	float rock_bias = smoothstep(0.68, 0.42, up + edge_noise) * (1.0 - smoothstep(18.5, 25.5, v_pos.y) * 0.55);
	float grass_w = clamp(1.0 - rock_bias, 0.0, 1.0);
	float rock_tex = strata_hi * 0.38 + strata_lo * 0.36 + f_detail * 0.26;
	float moss = smoothstep(0.42, 0.80, f_detail * 0.60 + g_macro * 0.40) * 0.32;
	vec3 warm_rock = mix(rock_col * vec3(1.04, 1.02, 0.96), rock_col * vec3(0.86, 0.89, 0.93), strata_lo);
	vec3 rock = mix(warm_rock * mix(0.76, 1.16, rock_tex), grass_col * 0.92, moss);
	vec3 grass = grass_col * mix(0.84, 1.14, g_macro * 0.58 + f_detail * 0.42);
	vec3 col = mix(rock, grass, grass_w);
	float snow_mask = snow_amount * smoothstep(0.44, 0.78, up) * smoothstep(1.5, 9.0, v_pos.y);
	col = mix(col, vec3(0.88, 0.92, 0.96), snow_mask);
	ALBEDO = col;
	ROUGHNESS = mix(0.95, 0.86, snow_mask);
}
"""
	_portal_hill_mat.shader = hill_shader
	_portal_rock_mat = StandardMaterial3D.new()
	_portal_rock_mat.albedo_color = Color("#636D7A")
	_portal_rock_mat.roughness = 0.92
	_portal_rock_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_country_hill_mat = StandardMaterial3D.new()
	_country_hill_mat.albedo_color = Color("#4A743B")
	_country_hill_mat.roughness = 0.95
	_country_hill_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_country_field_mat = ShaderMaterial.new()
	var field_shader := Shader.new()
	field_shader.code = """
shader_type spatial;
render_mode cull_disabled;
uniform float snow_amount = 0.0;
uniform float autumn_amount = 0.0;
uniform float night_amount = 0.0;
varying vec3 v_pos;
void vertex() {
	v_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float cam_d = length(v_pos - CAMERA_POSITION_WORLD);
	float row_fade = 1.0 - smoothstep(45.0, 145.0, cam_d);
	float row = mix(0.5, sin(v_pos.x * 2.95) * 0.5 + 0.5, row_fade);
	float patch_n = sin(v_pos.z * 0.08 + v_pos.x * 0.05) * 0.5 + 0.5;
	float wind = sin(v_pos.z * 0.19 - v_pos.x * 0.11) * 0.5 + 0.5;
	vec3 wheat_a = vec3(0.80, 0.66, 0.30);
	vec3 wheat_b = vec3(0.68, 0.56, 0.25);
	vec3 furrow = vec3(0.60, 0.49, 0.22);
	vec3 base_col = mix(wheat_b, wheat_a, patch_n * 0.60 + wind * 0.40);
	vec3 summer_col = mix(furrow, base_col, smoothstep(0.16, 0.84, row));
	vec3 autumn_col = mix(vec3(0.42, 0.31, 0.18), vec3(0.60, 0.45, 0.23), smoothstep(0.18, 0.82, row));
	vec3 col = mix(summer_col, autumn_col, autumn_amount * 0.75);
	col = mix(col, vec3(0.84, 0.89, 0.94), snow_amount * 0.92);
	col *= mix(1.0, 0.42, night_amount);
	ALBEDO = col;
	ROUGHNESS = 0.96;
}
"""
	_country_field_mat.shader = field_shader
	_tunnel_vault_mat = ShaderMaterial.new()
	var tv_shader := Shader.new()
	tv_shader.code = """
shader_type spatial;
render_mode cull_disabled;
varying vec3 v_local;
void vertex() {
	v_local = VERTEX;
}
void fragment() {
	float ring_seam = 1.0 - smoothstep(0.02, 0.11, abs(fract(v_local.z / 3.0) - 0.5));
	float long_seam = 1.0 - smoothstep(0.015, 0.08, abs(fract((v_local.x + 12.0) / 3.2) - 0.5));
	float grain = sin(v_local.z * 1.7 + v_local.x * 2.3) * sin(v_local.y * 2.9 - v_local.z * 0.9) * 0.5 + 0.5;
	float h_t = clamp((v_local.y - 3.6) / 9.2, 0.0, 1.0);
	vec3 low_conc = vec3(0.30, 0.34, 0.40);
	vec3 top_conc = vec3(0.17, 0.20, 0.25);
	vec3 col = mix(low_conc, top_conc, smoothstep(0.0, 0.85, h_t));
	col *= mix(0.92, 1.07, grain);
	col *= 1.0 - max(ring_seam * 0.22, long_seam * 0.12);
	float bounce = exp(-max(0.0, v_local.y - 3.9) * 0.65) * 0.10;
	ALBEDO = col;
	EMISSION = vec3(1.0, 0.86, 0.62) * bounce;
	ROUGHNESS = 0.84;
}
"""
	_tunnel_vault_mat.shader = tv_shader
	_tunnel_tile_mat = ShaderMaterial.new()
	var tt_shader := Shader.new()
	tt_shader.code = """
shader_type spatial;
varying vec3 v_local;
void vertex() {
	v_local = VERTEX;
}
void fragment() {
	float vz = 1.0 - smoothstep(0.015, 0.07, abs(fract(v_local.z / 1.5) - 0.5));
	float hy = 1.0 - smoothstep(0.012, 0.06, abs(fract(v_local.y / 0.85) - 0.5));
	float grad = clamp((v_local.y - 1.1) / 2.7, 0.0, 1.0);
	vec3 col = mix(vec3(0.72, 0.76, 0.80), vec3(0.86, 0.89, 0.92), grad);
	col *= 1.0 - max(vz * 0.14, hy * 0.08);
	ALBEDO = col;
	ROUGHNESS = 0.46;
}
"""
	_tunnel_tile_mat.shader = tt_shader
	var conc_mat := StandardMaterial3D.new()
	conc_mat.albedo_color = Color("#B8C2CF")
	conc_mat.roughness = 0.85

	for slot in TOTAL_CHUNKS:
		var mi := MeshInstance3D.new()
		mi.name = "RoadChunk_%d" % slot
		mi.mesh = _road_mesh_default
		mi.material_override = scenery_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		chunk_nodes.append(mi)

		# Glowing curb accent strips (visible during neon_rain & winter)
		var strip_root := Node3D.new()
		strip_root.name = "CurbGlow_%d" % slot
		var strip_mesh := BoxMesh.new()
		strip_mesh.size = Vector3(0.16, 0.10, CHUNK_LEN)
		for side: float in [-1.0, 1.0]:
			var s := MeshInstance3D.new()
			s.mesh = strip_mesh
			s.material_override = curb_glow_mat_alt if side > 0.0 else curb_glow_mat
			s.position = Vector3(side * (GameConfig.ROAD_HALF + 0.08), 0.19, CHUNK_LEN * 0.5)
			s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			strip_root.add_child(s)
		mi.add_child(strip_root)
		curb_glow_nodes.append(strip_root)

		# The bridge, abutments, village and hills have one shared mesh set.
		if slot > 0:
			var bridge := zone_bridge_nodes[0].duplicate(0) as Node3D
			var ab_in := zone_bridge_abutment_in_nodes[0].duplicate(0) as Node3D
			var ab_out := zone_bridge_abutment_out_nodes[0].duplicate(0) as Node3D
			var country := zone_country_nodes[0].duplicate(0) as Node3D
			var ch_mid := zone_country_hill_mid_nodes[0].duplicate(0) as MeshInstance3D
			var ch_in := zone_country_hill_in_nodes[0].duplicate(0) as MeshInstance3D
			var ch_out := zone_country_hill_out_nodes[0].duplicate(0) as MeshInstance3D
			var c_plot := zone_country_plot_nodes[0].duplicate(0) as Node3D
			mi.add_child(bridge)
			mi.add_child(ab_in)
			mi.add_child(ab_out)
			mi.add_child(country)
			mi.add_child(ch_mid)
			mi.add_child(ch_in)
			mi.add_child(ch_out)
			mi.add_child(c_plot)
			zone_bridge_nodes.append(bridge)
			zone_bridge_abutment_in_nodes.append(ab_in)
			zone_bridge_abutment_out_nodes.append(ab_out)
			zone_country_nodes.append(country)
			zone_country_hill_mid_nodes.append(ch_mid)
			zone_country_hill_in_nodes.append(ch_in)
			zone_country_hill_out_nodes.append(ch_out)
			zone_country_plot_nodes.append(c_plot)
			continue

		# Zone: Cable-Stayed Waterfront Bridge (twin 17m portal pylons, 5-cable fans, deck lamps, beacons, animated river/ice shader!)
		var bridge_root := Node3D.new()
		bridge_root.name = "BridgeZone_%d" % slot
		bridge_root.visible = false
		var steel_mat := StandardMaterial3D.new()
		steel_mat.albedo_color = Color("#4B5B70")
		steel_mat.metallic = 0.50
		steel_mat.roughness = 0.45
		var beacon_mat := StandardMaterial3D.new()
		beacon_mat.albedo_color = Color("#FF3B30")
		beacon_mat.emission_enabled = true
		beacon_mat.emission = Color("#FF3B30")
		beacon_mat.emission_energy_multiplier = 3.2
		beacon_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

		var rail_m := BoxMesh.new(); rail_m.size = Vector3(0.38, 0.72, CHUNK_LEN)
		var deck_side_m := BoxMesh.new(); deck_side_m.size = Vector3(0.75, 0.85, CHUNK_LEN)
		var cap_m := BoxMesh.new(); cap_m.size = Vector3(0.46, 0.14, CHUNK_LEN)
		var snow_cap_m := BoxMesh.new(); snow_cap_m.size = Vector3(0.56, 0.12, CHUNK_LEN)
		var pylon_m := BoxMesh.new(); pylon_m.size = Vector3(0.92, 17.5, 1.55)
		var pylon_bar_m := BoxMesh.new(); pylon_bar_m.size = Vector3(GameConfig.ROAD_HALF * 2.0 + 3.8, 1.05, 1.25)
		var pier_br_m := CylinderMesh.new(); pier_br_m.top_radius = 1.15; pier_br_m.bottom_radius = 1.45; pier_br_m.height = 4.6; pier_br_m.radial_segments = 10
		var beacon_m := _small_sphere(0.24)
		var post_m := BoxMesh.new(); post_m.size = Vector3(0.14, 0.52, 0.14)
		var lamp_pole_m := BoxMesh.new(); lamp_pole_m.size = Vector3(0.16, 5.4, 0.16)
		var lamp_arm_m := BoxMesh.new(); lamp_arm_m.size = Vector3(1.55, 0.12, 0.18)
		var lamp_head_m := BoxMesh.new(); lamp_head_m.size = Vector3(0.78, 0.14, 0.34)
		var cable_m := BoxMesh.new(); cable_m.size = Vector3(0.14, 1.0, 0.14)

		for side: float in [-1.0, 1.0]:
			var rail_x := side * (GameConfig.ROAD_HALF + 0.38)
			var rail := MeshInstance3D.new(); rail.mesh = rail_m; rail.material_override = _bridge_rail_mat
			rail.position = Vector3(rail_x, 0.50, CHUNK_LEN * 0.5)
			bridge_root.add_child(rail)
			var dside := MeshInstance3D.new(); dside.mesh = deck_side_m; dside.material_override = conc_mat
			dside.position = Vector3(side * (GameConfig.ROAD_HALF + 0.65), -0.32, CHUNK_LEN * 0.5)
			bridge_root.add_child(dside)
			var cap := MeshInstance3D.new(); cap.mesh = cap_m; cap.material_override = _bridge_accent_glow_mat
			cap.position = Vector3(rail_x, 0.94, CHUNK_LEN * 0.5)
			bridge_root.add_child(cap)
			var scap := MeshInstance3D.new(); scap.mesh = snow_cap_m; scap.material_override = _bridge_snow_mat
			scap.position = Vector3(rail_x, 1.05, CHUNK_LEN * 0.5)
			bridge_root.add_child(scap)
			# Vertical steel railing posts every 4m
			var rpz := 2.0
			while rpz < CHUNK_LEN:
				var rp := MeshInstance3D.new(); rp.mesh = post_m; rp.material_override = steel_mat
				rp.position = Vector3(rail_x, 1.18, rpz)
				bridge_root.add_child(rp)
				rpz += 4.0
			# Bridge deck lamps (staggered)
			for lz: float in [15.0, 45.0]:
				var lp := MeshInstance3D.new(); lp.mesh = lamp_pole_m; lp.material_override = steel_mat
				lp.position = Vector3(side * (GameConfig.ROAD_HALF + 0.95), 2.8, lz)
				bridge_root.add_child(lp)
				var la := MeshInstance3D.new(); la.mesh = lamp_arm_m; la.material_override = steel_mat
				la.position = Vector3(side * (GameConfig.ROAD_HALF + 0.22), 5.5, lz)
				bridge_root.add_child(la)
				var lh := MeshInstance3D.new(); lh.mesh = lamp_head_m; lh.material_override = _bridge_lamp_glow_mat
				lh.position = Vector3(side * (GameConfig.ROAD_HALF - 0.32), 5.42, lz)
				bridge_root.add_child(lh)

			# Main Cable-Stayed Pylon at z=30.0 (one monumental portal per 60m chunk!)
			var py_z := 30.0
			var py_x := side * (GameConfig.ROAD_HALF + 1.55)
			var py := MeshInstance3D.new(); py.mesh = pylon_m; py.material_override = _bridge_rail_mat
			py.position = Vector3(py_x, 8.6, py_z)
			py.rotation_degrees.z = side * 4.5
			bridge_root.add_child(py)
			var py_glow := MeshInstance3D.new(); var pgm := BoxMesh.new(); pgm.size = Vector3(0.20, 15.8, 0.28)
			py_glow.mesh = pgm; py_glow.material_override = _bridge_accent_glow_mat
			py_glow.position = Vector3(side * (GameConfig.ROAD_HALF + 1.05), 8.2, py_z)
			py_glow.rotation_degrees.z = side * 4.5
			bridge_root.add_child(py_glow)
			var bcn := MeshInstance3D.new(); bcn.mesh = beacon_m; bcn.material_override = beacon_mat
			bcn.position = Vector3(side * (GameConfig.ROAD_HALF + 0.85), 17.6, py_z)
			bridge_root.add_child(bcn)
			# Underwater pier foundation under each pylon
			var bpier := MeshInstance3D.new(); bpier.mesh = pier_br_m; bpier.material_override = conc_mat
			bpier.position = Vector3(py_x, -2.1, py_z)
			bridge_root.add_child(bpier)
			# Fan of 5 tension cables on BOTH sides of the pylon anchored accurately to deck rail!
			for ci in 5:
				var top_pt := Vector3(side * (GameConfig.ROAD_HALF + 0.92), 10.6 + float(ci) * 1.25, py_z)
				for dir_z: float in [-1.0, 1.0]:
					var bot_pt := Vector3(rail_x, 1.05, py_z + dir_z * (6.0 + float(ci) * 5.2))
					var span := bot_pt - top_pt
					var clen := span.length()
					var cab := MeshInstance3D.new(); cab.mesh = cable_m; cab.material_override = _bridge_rail_mat
					cab.position = (top_pt + bot_pt) * 0.5
					cab.scale = Vector3(1.0, clen, 1.0)
					var up_dir := span.normalized()
					var ref := Vector3.RIGHT if absf(up_dir.dot(Vector3.RIGHT)) < 0.9 else Vector3.FORWARD
					var right_dir := up_dir.cross(ref).normalized()
					var fwd_dir := right_dir.cross(up_dir).normalized()
					cab.basis = Basis(right_dir, up_dir * clen, fwd_dir)
					bridge_root.add_child(cab)

		# Overhead portal crossbeam connecting twin pylons high above traffic
		var pbar := MeshInstance3D.new(); pbar.mesh = pylon_bar_m; pbar.material_override = _bridge_rail_mat
		pbar.position = Vector3(0.0, 15.8, 30.0)
		bridge_root.add_child(pbar)
		var pbar_g := MeshInstance3D.new(); var pbgm := BoxMesh.new(); pbgm.size = Vector3(GameConfig.ROAD_HALF * 2.0 + 1.8, 0.22, 1.32)
		pbar_g.mesh = pbgm; pbar_g.material_override = _bridge_accent_glow_mat
		pbar_g.position = Vector3(0.0, 15.22, 30.0)
		bridge_root.add_child(pbar_g)

		# Animated seasonal river water / winter ice planes
		var water_m := PlaneMesh.new(); water_m.size = Vector2(180.0, CHUNK_LEN + 1.0)
		var water_mi := MeshInstance3D.new(); water_mi.mesh = water_m; water_mi.material_override = _bridge_water_mat
		water_mi.position = Vector3(-(GameConfig.ROAD_HALF + 92.0), -0.55, CHUNK_LEN * 0.5)
		bridge_root.add_child(water_mi)
		var water_l := MeshInstance3D.new(); var wlm := PlaneMesh.new(); wlm.size = Vector2(22.0, CHUNK_LEN + 1.0)
		water_l.mesh = wlm; water_l.material_override = _bridge_water_mat
		water_l.position = Vector3(GameConfig.ROAD_HALF + 11.0, -0.55, CHUNK_LEN * 0.5)
		bridge_root.add_child(water_l)

		# Left embankment granite quay wall + parapet + buttresses + seasonal shore terrace
		var quay_mat := StandardMaterial3D.new()
		quay_mat.albedo_color = Color("#8D99A8")
		quay_mat.roughness = 0.85
		var quay := MeshInstance3D.new(); var qm := BoxMesh.new(); qm.size = Vector3(1.8, 2.0, CHUNK_LEN + 0.5)
		quay.mesh = qm; quay.material_override = quay_mat
		quay.position = Vector3(28.4, -0.45, CHUNK_LEN * 0.5)
		bridge_root.add_child(quay)
		var q_rail := MeshInstance3D.new(); var qrm := BoxMesh.new(); qrm.size = Vector3(0.50, 0.78, CHUNK_LEN + 0.5)
		q_rail.mesh = qrm; q_rail.material_override = _bridge_rail_mat
		q_rail.position = Vector3(28.1, 0.78, CHUNK_LEN * 0.5)
		bridge_root.add_child(q_rail)
		var q_snow := MeshInstance3D.new(); var qsm := BoxMesh.new(); qsm.size = Vector3(0.62, 0.14, CHUNK_LEN + 0.5)
		q_snow.mesh = qsm; q_snow.material_override = _bridge_snow_mat
		q_snow.position = Vector3(28.1, 1.22, CHUNK_LEN * 0.5)
		bridge_root.add_child(q_snow)
		var shore := MeshInstance3D.new(); var shm := PlaneMesh.new(); shm.size = Vector2(82.0, CHUNK_LEN + 0.8)
		shore.mesh = shm; shore.material_override = _bridge_embankment_mat
		shore.position = Vector3(70.0, -0.05, CHUNK_LEN * 0.5)
		bridge_root.add_child(shore)

		# Parallel railway viaduct along the right (-X) river span + catenary poles + snow edge!
		var viaduct_m := BoxMesh.new(); viaduct_m.size = Vector3(5.0, 0.95, CHUNK_LEN + 0.5)
		var viaduct := MeshInstance3D.new(); viaduct.mesh = viaduct_m; viaduct.material_override = _bridge_viaduct_mat
		viaduct.position = Vector3(-23.5, 0.95, CHUNK_LEN * 0.5)
		bridge_root.add_child(viaduct)
		var v_snow := MeshInstance3D.new(); var vsm := BoxMesh.new(); vsm.size = Vector3(5.2, 0.12, CHUNK_LEN + 0.5)
		v_snow.mesh = vsm; v_snow.material_override = _bridge_snow_mat
		v_snow.position = Vector3(-23.5, 1.46, CHUNK_LEN * 0.5)
		bridge_root.add_child(v_snow)
		var rail_line_m := BoxMesh.new(); rail_line_m.size = Vector3(0.18, 0.14, CHUNK_LEN + 0.5)
		var rl_mat := StandardMaterial3D.new(); rl_mat.albedo_color = Color("#475569")
		for rx: float in [-24.4, -22.6]:
			var rl := MeshInstance3D.new(); rl.mesh = rail_line_m; rl.material_override = rl_mat
			rl.position = Vector3(rx, 1.50, CHUNK_LEN * 0.5)
			bridge_root.add_child(rl)
		var pier_m := CylinderMesh.new(); pier_m.top_radius = 0.72; pier_m.bottom_radius = 0.98; pier_m.height = 4.4; pier_m.radial_segments = 10
		var cat_pole_m := BoxMesh.new(); cat_pole_m.size = Vector3(0.20, 6.2, 0.20)
		var cat_arm_m := BoxMesh.new(); cat_arm_m.size = Vector3(2.8, 0.12, 0.14)
		for pz_v: float in [15.0, 45.0]:
			for px_v: float in [-25.1, -21.9]:
				var pier := MeshInstance3D.new(); pier.mesh = pier_m; pier.material_override = _bridge_viaduct_mat
				pier.position = Vector3(px_v, -1.25, pz_v)
				bridge_root.add_child(pier)
			var cp := MeshInstance3D.new(); cp.mesh = cat_pole_m; cp.material_override = steel_mat
			cp.position = Vector3(-25.6, 4.4, pz_v)
			bridge_root.add_child(cp)
			var ca := MeshInstance3D.new(); ca.mesh = cat_arm_m; ca.material_override = steel_mat
			ca.position = Vector3(-24.2, 7.1, pz_v)
			bridge_root.add_child(ca)
		# Continuous overhead catenary contact & messenger wires aligned with the train pantograph!
		var wire_m := BoxMesh.new(); wire_m.size = Vector3(0.06, 0.06, CHUNK_LEN + 0.5)
		for wy: float in [6.95, 7.38]:
			var wire := MeshInstance3D.new(); wire.mesh = wire_m; wire.material_override = steel_mat
			wire.position = Vector3(-23.5, wy, CHUNK_LEN * 0.5)
			bridge_root.add_child(wire)
		_batch_structure(bridge_root)
		mi.add_child(bridge_root)
		zone_bridge_nodes.append(bridge_root)

		# Granite retaining abutments sealing bridge ends cleanly into city / countryside land!
		var ab_in := _build_bridge_abutment(0.0, -1.0, conc_mat, _bridge_embankment_mat)
		ab_in.name = "BridgeAbutmentIn_%d" % slot
		ab_in.visible = false
		mi.add_child(ab_in)
		zone_bridge_abutment_in_nodes.append(ab_in)

		var ab_out := _build_bridge_abutment(CHUNK_LEN, 1.0, conc_mat, _bridge_embankment_mat)
		ab_out.name = "BridgeAbutmentOut_%d" % slot
		ab_out.visible = false
		mi.add_child(ab_out)
		zone_bridge_abutment_out_nodes.append(ab_out)

		# Zone: Countryside Highway (clean metal guardrails, roadside delineators & 3 smooth left-hill variants)
		var country_root := _build_countryside_chunk(steel_mat)
		country_root.name = "CountryZone_%d" % slot
		country_root.visible = false
		mi.add_child(country_root)
		zone_country_nodes.append(country_root)

		var ch_mid := _build_country_hill_mesh("mid")
		ch_mid.name = "CountryHillMid_%d" % slot; ch_mid.visible = false
		mi.add_child(ch_mid); zone_country_hill_mid_nodes.append(ch_mid)
		var ch_in := _build_country_hill_mesh("in")
		ch_in.name = "CountryHillIn_%d" % slot; ch_in.visible = false
		mi.add_child(ch_in); zone_country_hill_in_nodes.append(ch_in)
		var ch_out := _build_country_hill_mesh("out")
		ch_out.name = "CountryHillOut_%d" % slot; ch_out.visible = false
		mi.add_child(ch_out); zone_country_hill_out_nodes.append(ch_out)
		var c_plot_root := _build_country_homestead_chunk()
		c_plot_root.name = "CountryPlot_%d" % slot
		c_plot_root.visible = false
		mi.add_child(c_plot_root)
		zone_country_plot_nodes.append(c_plot_root)

	# Alternating field details and emergency doors need two templates.
	for slot in TOTAL_CHUNKS:
		var mi := chunk_nodes[slot]
		if slot > 0:
			var portal_in := zone_tunnel_portal_in_nodes[0].duplicate(0) as Node3D
			var portal_out := zone_tunnel_portal_out_nodes[0].duplicate(0) as Node3D
			mi.add_child(portal_in)
			mi.add_child(portal_out)
			zone_tunnel_portal_in_nodes.append(portal_in)
			zone_tunnel_portal_out_nodes.append(portal_out)
		if slot >= 2:
			var c_field := zone_country_field_nodes[slot % 2].duplicate(0) as Node3D
			var tunnel := zone_tunnel_nodes[slot % 2].duplicate(0) as Node3D
			mi.add_child(c_field)
			mi.add_child(tunnel)
			zone_country_field_nodes.append(c_field)
			zone_tunnel_nodes.append(tunnel)
			continue

		var c_field_root := _build_country_field_chunk(slot)
		c_field_root.name = "CountryField_%d" % slot
		c_field_root.visible = false
		mi.add_child(c_field_root)
		zone_country_field_nodes.append(c_field_root)

		# Zone: Modern Mountain Highway Tunnel (smooth 20-seg precast vault shader, ceramic tile shader,
		# recessed ceiling LED luminaires, continuous cornice rail, rib-mounted lane signs, ZERO ceiling pipe stubs!)
		var tunnel_root := Node3D.new()
		tunnel_root.name = "TunnelZone_%d" % slot
		tunnel_root.visible = false
		var rib_mat := StandardMaterial3D.new()
		rib_mat.albedo_color = Color("#465364")
		rib_mat.roughness = 0.72
		rib_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		var curb_mat := StandardMaterial3D.new()
		curb_mat.albedo_color = Color("#8D99A8")
		curb_mat.roughness = 0.82
		var light_mat := StandardMaterial3D.new()
		light_mat.albedo_color = Color("#FFF0C9")
		light_mat.emission_enabled = true
		light_mat.emission = Color("#FFE3A3")
		light_mat.emission_energy_multiplier = 2.45
		light_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var exit_mat := StandardMaterial3D.new()
		exit_mat.albedo_color = Color("#2BC280")
		exit_mat.emission_enabled = true
		exit_mat.emission = Color("#2BC280")
		exit_mat.emission_energy_multiplier = 2.6
		exit_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var yel_mat := StandardMaterial3D.new()
		yel_mat.albedo_color = Color("#FFD600")
		yel_mat.emission_enabled = true
		yel_mat.emission = Color("#FFA53C")
		yel_mat.emission_energy_multiplier = 1.1
		yel_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var dark_steel_mat := StandardMaterial3D.new()
		dark_steel_mat.albedo_color = Color("#1B212A")
		dark_steel_mat.metallic = 0.45
		dark_steel_mat.roughness = 0.45

		# Smooth 20-segment arched precast-concrete tunnel shell!
		var arch_hw := GameConfig.ROAD_HALF + 1.38
		var arch_shell := MeshInstance3D.new()
		arch_shell.mesh = _create_tunnel_vault_mesh(arch_hw, 7.6, 5.4, CHUNK_LEN, 20)
		arch_shell.material_override = _tunnel_vault_mat
		tunnel_root.add_child(arch_shell)

		# Exterior organic mountain ridge burying the entire tunnel chunk seamlessly!
		var ridge_mi := MeshInstance3D.new()
		ridge_mi.mesh = _create_mountain_ridge_mesh(CHUNK_LEN, 24.5, 31.0)
		ridge_mi.material_override = _portal_hill_mat
		tunnel_root.add_child(ridge_mi)

		var twall_m := BoxMesh.new(); twall_m.size = Vector3(0.65, 8.0, CHUNK_LEN)
		var tband_m := BoxMesh.new(); tband_m.size = Vector3(0.18, 2.55, CHUNK_LEN)
		var tcurb_m := BoxMesh.new(); tcurb_m.size = Vector3(0.95, 1.05, CHUNK_LEN)
		var trail_back_m := BoxMesh.new(); trail_back_m.size = Vector3(0.14, 0.24, CHUNK_LEN)
		var trail_led_m := BoxMesh.new(); trail_led_m.size = Vector3(0.10, 0.12, CHUNK_LEN)
		var tpil_m := BoxMesh.new(); tpil_m.size = Vector3(0.55, 7.8, 1.05)
		for side: float in [-1.0, 1.0]:
			var tw := MeshInstance3D.new(); tw.mesh = twall_m; tw.material_override = _tunnel_vault_mat
			tw.position = Vector3(side * (GameConfig.ROAD_HALF + 1.68), 4.0, CHUNK_LEN * 0.5)
			tunnel_root.add_child(tw)
			var tb := MeshInstance3D.new(); tb.mesh = tband_m; tb.material_override = _tunnel_tile_mat
			tb.position = Vector3(side * (GameConfig.ROAD_HALF + 1.24), 2.55, CHUNK_LEN * 0.5)
			tunnel_root.add_child(tb)
			var curb := MeshInstance3D.new(); curb.mesh = tcurb_m; curb.material_override = curb_mat
			curb.position = Vector3(side * (GameConfig.ROAD_HALF + 0.88), 0.52, CHUNK_LEN * 0.5)
			tunnel_root.add_child(curb)
			# Flush continuous side-wall light rail atop the ceramic tile band
			var r_back := MeshInstance3D.new(); r_back.mesh = trail_back_m; r_back.material_override = dark_steel_mat
			r_back.position = Vector3(side * (GameConfig.ROAD_HALF + 1.22), 3.92, CHUNK_LEN * 0.5)
			tunnel_root.add_child(r_back)
			var r_led := MeshInstance3D.new(); r_led.mesh = trail_led_m; r_led.material_override = light_mat
			r_led.position = Vector3(side * (GameConfig.ROAD_HALF + 1.18), 3.92, CHUNK_LEN * 0.5)
			tunnel_root.add_child(r_led)

		# Segmented recessed ceiling LED luminaires seated strictly flush tangent to the 20-seg vault (NO hanging pipes!)
		var lum_back_m := BoxMesh.new(); lum_back_m.size = Vector3(0.68, 0.14, 4.4)
		var lum_led_m := BoxMesh.new(); lum_led_m.size = Vector3(0.42, 0.08, 4.0)
		var lz := 3.75
		while lz < CHUNK_LEN:
			for lx: float in [-3.8, 3.8]:
				var ang := acos(clampf(lx / arch_hw, -1.0, 1.0))
				var vy := 7.6 + sin(ang) * 5.4
				var tilt := atan2(-cos(ang) * 5.4, sin(ang) * arch_hw)
				var cb := MeshInstance3D.new(); cb.mesh = lum_back_m; cb.material_override = dark_steel_mat
				cb.position = Vector3(lx, vy - 0.05, lz)
				cb.rotation.z = tilt
				tunnel_root.add_child(cb)
				var cl := MeshInstance3D.new(); cl.mesh = lum_led_m; cl.material_override = light_mat
				cl.position = Vector3(lx, vy - 0.10, lz)
				cl.rotation.z = tilt
				tunnel_root.add_child(cl)
			lz += 7.5

		# Reflective yellow-black hazard panels along safety curb every 7.5m + low glowing cat-eye reflectors
		var haz_m := BoxMesh.new(); haz_m.size = Vector3(0.10, 0.42, 1.15)
		var cat_m := BoxMesh.new(); cat_m.size = Vector3(0.08, 0.10, 0.34)
		var hz := 3.75
		var h_i := 0
		while hz < CHUNK_LEN:
			for side_h: float in [-1.0, 1.0]:
				var hmi := MeshInstance3D.new(); hmi.mesh = haz_m
				hmi.material_override = yel_mat if h_i % 2 == 0 else dark_steel_mat
				hmi.position = Vector3(side_h * (GameConfig.ROAD_HALF + 0.34), 0.72, hz)
				tunnel_root.add_child(hmi)
				var cat := MeshInstance3D.new(); cat.mesh = cat_m; cat.material_override = yel_mat
				cat.position = Vector3(side_h * (GameConfig.ROAD_HALF - 0.05), 0.08, hz)
				tunnel_root.add_child(cat)
			hz += 7.5
			h_i += 1

		# Vaulted structural arch ribs (20 segments), pilasters, rib-mounted lane boards & flush SOS/EXIT alcoves
		var rib_ring_mesh := _create_tunnel_rib_mesh(GameConfig.ROAD_HALF + 1.18, 7.6, 5.15, 0.90, 20)
		var board_m := BoxMesh.new(); board_m.size = Vector3(GameConfig.ROAD_HALF * 2.0 + 0.2, 0.68, 0.30)
		var led_m := BoxMesh.new(); led_m.size = Vector3(0.56, 0.44, 0.36)
		var door_m := BoxMesh.new(); door_m.size = Vector3(0.14, 2.50, 1.52)
		var sign_m := BoxMesh.new(); sign_m.size = Vector3(0.16, 0.42, 1.24)
		var sos_m := BoxMesh.new(); sos_m.size = Vector3(0.12, 1.25, 0.44)
		var az := 6.0
		var rib_i := 0
		while az < CHUNK_LEN:
			var arch := MeshInstance3D.new(); arch.mesh = rib_ring_mesh; arch.material_override = rib_mat
			arch.position = Vector3(0.0, 0.0, az)
			tunnel_root.add_child(arch)
			for side_c: float in [-1.0, 1.0]:
				var pil := MeshInstance3D.new(); pil.mesh = tpil_m; pil.material_override = rib_mat
				pil.position = Vector3(side_c * (GameConfig.ROAD_HALF + 1.26), 3.9, az)
				tunnel_root.add_child(pil)
			# Every 2nd rib: mount slim green lane-status board directly ON the concrete arch rib (never floating!)
			if rib_i % 2 == 0:
				var board := MeshInstance3D.new(); board.mesh = board_m; board.material_override = dark_steel_mat
				board.position = Vector3(0.0, 9.4, az)
				tunnel_root.add_child(board)
				for li in GameConfig.LANE_COUNT:
					var led := MeshInstance3D.new(); led.mesh = led_m; led.material_override = exit_mat
					led.position = Vector3(GameConfig.lane_x(li), 9.4, az)
					tunnel_root.add_child(led)
				if az + 7.5 < CHUNK_LEN - 2.0:
					var door_side := -1.0 if ((slot + rib_i) % 2 == 0) else 1.0
					var door := MeshInstance3D.new(); door.mesh = door_m; door.material_override = dark_steel_mat
					door.position = Vector3(door_side * (GameConfig.ROAD_HALF + 1.15), 2.22, az + 7.5)
					tunnel_root.add_child(door)
					var ex_sign := MeshInstance3D.new(); ex_sign.mesh = sign_m; ex_sign.material_override = exit_mat
					ex_sign.position = Vector3(door_side * (GameConfig.ROAD_HALF + 1.14), 3.74, az + 7.5)
					tunnel_root.add_child(ex_sign)
					var sos := MeshInstance3D.new(); sos.mesh = sos_m; sos.material_override = yel_mat
					sos.position = Vector3(door_side * (GameConfig.ROAD_HALF + 1.14), 2.15, az + 5.7)
					tunnel_root.add_child(sos)
			az += 15.0
			rib_i += 1
		_batch_structure(tunnel_root)
		mi.add_child(tunnel_root)
		zone_tunnel_nodes.append(tunnel_root)
		if slot > 0:
			continue

		# Separate entry/exit curved arched concrete portals tucked cleanly under the mountain face
		var p_in := _build_tunnel_portal(0.0, -1.0, conc_mat, rib_mat, dark_steel_mat, yel_mat, light_mat, exit_mat)
		p_in.name = "TunnelPortalIn_%d" % slot
		p_in.visible = false
		mi.add_child(p_in)
		zone_tunnel_portal_in_nodes.append(p_in)

		var p_out := _build_tunnel_portal(CHUNK_LEN, 1.0, conc_mat, rib_mat, dark_steel_mat, yel_mat, light_mat, exit_mat)
		p_out.name = "TunnelPortalOut_%d" % slot
		p_out.visible = false
		mi.add_child(p_out)
		zone_tunnel_portal_out_nodes.append(p_out)


func _create_tunnel_vault_mesh(half_w: float, wall_h: float, arch_h: float, length: float, segs: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in segs:
		var a0 := PI * float(i) / float(segs)
		var a1 := PI * float(i + 1) / float(segs)
		var p0 := Vector3(cos(a0) * half_w, wall_h + sin(a0) * arch_h, 0.0)
		var p1 := Vector3(cos(a1) * half_w, wall_h + sin(a1) * arch_h, 0.0)
		var p2 := Vector3(p1.x, p1.y, length)
		var p3 := Vector3(p0.x, p0.y, length)
		st.add_vertex(p0); st.add_vertex(p1); st.add_vertex(p2)
		st.add_vertex(p0); st.add_vertex(p2); st.add_vertex(p3)
	st.generate_normals()
	return st.commit()


func _create_tunnel_rib_mesh(half_w: float, wall_h: float, arch_h: float, depth: float, segs: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var thick := 0.52
	var hz := depth * 0.5
	for i in segs:
		var a0 := PI * float(i) / float(segs)
		var a1 := PI * float(i + 1) / float(segs)
		var i0 := Vector3(cos(a0) * (half_w - thick), wall_h + sin(a0) * (arch_h - thick), -hz)
		var i1 := Vector3(cos(a1) * (half_w - thick), wall_h + sin(a1) * (arch_h - thick), -hz)
		var o0 := Vector3(cos(a0) * (half_w + 0.35), wall_h + sin(a0) * (arch_h + 0.35), -hz)
		var o1 := Vector3(cos(a1) * (half_w + 0.35), wall_h + sin(a1) * (arch_h + 0.35), -hz)
		var i0b := Vector3(i0.x, i0.y, hz); var i1b := Vector3(i1.x, i1.y, hz)
		var o0b := Vector3(o0.x, o0.y, hz); var o1b := Vector3(o1.x, o1.y, hz)
		# Inner soffit
		st.add_vertex(i0); st.add_vertex(i1); st.add_vertex(i1b)
		st.add_vertex(i0); st.add_vertex(i1b); st.add_vertex(i0b)
		# Front face
		st.add_vertex(o0); st.add_vertex(o1); st.add_vertex(i1)
		st.add_vertex(o0); st.add_vertex(i1); st.add_vertex(i0)
		# Back face
		st.add_vertex(i0b); st.add_vertex(i1b); st.add_vertex(o1b)
		st.add_vertex(i0b); st.add_vertex(o1b); st.add_vertex(o0b)
	st.generate_normals()
	return st.commit()


func _ridge_height_at(ax: float, crown_y: float) -> float:
	# High rounded alpine mountain dome arching continuously ABOVE the tunnel portal (ZERO V-notch!)
	var t := clampf(ax / 128.0, 0.0, 1.0)
	var main_dome := cos(t * PI * 0.5)
	main_dome = pow(maxf(0.0, main_dome), 1.05)
	var center_y := maxf(crown_y, 26.5)
	var shoulder := exp(-pow((ax - 34.0) / 30.0, 2.0)) * 5.2
	var ridge := (center_y + shoulder) * main_dome
	var edge_drop := smoothstep(92.0, 128.0, ax)
	return lerpf(ridge, -0.85, edge_drop)


func _add_cw_quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, out_hint: Vector3) -> void:
	# Godot 4 front faces use clockwise winding; orient each quad to match out_hint cleanly
	var n := (c - a).cross(b - a)
	if n.dot(out_hint) < 0.0:
		st.add_vertex(a); st.add_vertex(d); st.add_vertex(c)
		st.add_vertex(a); st.add_vertex(c); st.add_vertex(b)
	else:
		st.add_vertex(a); st.add_vertex(b); st.add_vertex(c)
		st.add_vertex(a); st.add_vertex(c); st.add_vertex(d)


func _country_hill_y(ax: float, local_z: float, side: float) -> float:
	# Flat wide agricultural plain on screen-RIGHT (-X); rolling green hills strictly on screen-LEFT (+X)
	if side < 0.0:
		return -0.05
	var xs: Array[float] = [50.0, 72.0, 100.0, 136.0, 175.0]
	var hs: Array[float] = [-0.3, 6.2, 13.8, 19.5, 9.0]
	if ax <= xs[0]:
		return hs[0]
	if ax >= xs[-1]:
		return hs[-1]
	var w := 0.82 + 0.24 * sin(local_z * TAU / CHUNK_LEN + side * 1.1)
	for ix in xs.size() - 1:
		if ax <= xs[ix + 1]:
			var t := (ax - xs[ix]) / (xs[ix + 1] - xs[ix])
			var h0 := hs[ix] * (1.0 if ix == 0 else w)
			var h1 := hs[ix + 1] * w
			return lerpf(h0, h1, t)
	return 0.0


func _create_mountain_ridge_mesh(length: float, crown_y: float, peak_y: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n_x := 24
	var xs: Array[float] = []
	var ys_base: Array[float] = []
	for ix in n_x + 1:
		var x := lerpf(-128.0, 128.0, float(ix) / float(n_x))
		xs.append(x)
		ys_base.append(_ridge_height_at(absf(x), crown_y))
	var nz := 5
	for iz in nz:
		var z0 := length * float(iz) / float(nz)
		var z1 := length * float(iz + 1) / float(nz)
		var bump0 := sin(z0 * 0.105) * maxf(0.0, peak_y - crown_y) * 0.22
		var bump1 := sin(z1 * 0.105) * maxf(0.0, peak_y - crown_y) * 0.22
		for ix in xs.size() - 1:
			var f0 := smoothstep(14.0, 32.0, absf(xs[ix])) * (1.0 - smoothstep(88.0, 128.0, absf(xs[ix])))
			var f1 := smoothstep(14.0, 32.0, absf(xs[ix + 1])) * (1.0 - smoothstep(88.0, 128.0, absf(xs[ix + 1])))
			var p00 := Vector3(xs[ix], ys_base[ix] + bump0 * f0, z0)
			var p10 := Vector3(xs[ix + 1], ys_base[ix + 1] + bump0 * f1, z0)
			var p11 := Vector3(xs[ix + 1], ys_base[ix + 1] + bump1 * f1, z1)
			var p01 := Vector3(xs[ix], ys_base[ix] + bump1 * f0, z1)
			st.add_vertex(p00); st.add_vertex(p10); st.add_vertex(p11)
			st.add_vertex(p00); st.add_vertex(p11); st.add_vertex(p01)
	st.generate_normals()
	return st.commit()


func _portal_surface_point(x: float, s: float, z_pos: float, outward_dir: float) -> Vector3:
	# Unified continuous alpine slope mapping crest (s=0, deep back 22m) smoothly to collar & wing toes (s=1)!
	var ax := absf(x)
	var face_z := z_pos + outward_dir * 0.6
	var z_crest := z_pos - outward_dir * 22.0
	var y_back := _ridge_height_at(ax, 25.0) + 0.15
	var z_front: float
	var y_front: float
	if ax <= 9.15:
		z_front = face_z
		y_front = 7.6 + sqrt(maxf(0.0, 1.0 - pow(ax / 9.25, 2.0))) * 5.95
	elif ax <= 14.0:
		var tw := (ax - 9.15) / (14.0 - 9.15)
		var sm := smoothstep(0.0, 1.0, tw)
		z_front = face_z + outward_dir * (sm * 20.0)
		y_front = lerpf(8.8, 0.45, sm)
	else:
		var tf := clampf((ax - 14.0) / 38.0, 0.0, 1.0)
		z_front = face_z + outward_dir * lerpf(20.0, 36.0, smoothstep(0.0, 1.0, tf))
		y_front = lerpf(0.45, -0.55, smoothstep(0.0, 0.42, tf))
	var sz := lerpf(z_crest, z_front, smoothstep(0.0, 1.0, s))
	var sy := lerpf(y_back, y_front, pow(s, 1.08))
	return Vector3(x, sy, sz)


func _create_portal_spandrel_mesh(arch_hw: float, wall_h: float, arch_h: float, outer_hw: float, top_y: float, depth: float, z_center: float) -> ArrayMesh:
	# Solid concrete seal filling the spandrel corners between curved inner tunnel arch and outer rectangular brow!
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hz := depth * 0.5
	var zf := z_center - hz
	var zb := z_center + hz
	var segs := 20
	for i in segs:
		var a0 := PI * float(i) / float(segs)
		var a1 := PI * float(i + 1) / float(segs)
		var ix0 := cos(a0) * arch_hw; var iy0 := wall_h + sin(a0) * arch_h
		var ix1 := cos(a1) * arch_hw; var iy1 := wall_h + sin(a1) * arch_h
		var ox0 := clampf(ix0 * (outer_hw / arch_hw), -outer_hw, outer_hw)
		var ox1 := clampf(ix1 * (outer_hw / arch_hw), -outer_hw, outer_hw)
		var oy0 := top_y
		var oy1 := top_y
		if absf(cos(a0)) > 0.90:
			oy0 = maxf(iy0, lerpf(wall_h, top_y, sin(a0) / 0.44))
		if absf(cos(a1)) > 0.90:
			oy1 = maxf(iy1, lerpf(wall_h, top_y, sin(a1) / 0.44))
		# Front & back faces
		_add_cw_quad(st, Vector3(ix0, iy0, zf), Vector3(ox0, oy0, zf), Vector3(ox1, oy1, zf), Vector3(ix1, iy1, zf), Vector3(0.0, 0.0, -1.0))
		_add_cw_quad(st, Vector3(ix0, iy0, zb), Vector3(ox0, oy0, zb), Vector3(ox1, oy1, zb), Vector3(ix1, iy1, zb), Vector3(0.0, 0.0, 1.0))
		# Inner curved soffit
		_add_cw_quad(st, Vector3(ix0, iy0, zf), Vector3(ix1, iy1, zf), Vector3(ix1, iy1, zb), Vector3(ix0, iy0, zb), Vector3(-cos(a0), -sin(a0), 0.0))
	st.generate_normals()
	return st.commit()


func _create_portal_hillside_mesh(z_pos: float, outward_dir: float) -> ArrayMesh:
	# ONE unified watertight 39x12 grid eliminating ALL vertical sky slits, corner holes & seams!
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var xs: Array[float] = [-128.0, -104.0, -82.0, -66.0, -52.0, -40.0, -31.0, -24.0, -19.0, -15.8, -13.4, -11.6, -10.2, -9.15, -8.3, -7.0, -5.4, -3.6, -1.8, 0.0, 1.8, 3.6, 5.4, 7.0, 8.3, 9.15, 10.2, 11.6, 13.4, 15.8, 19.0, 24.0, 31.0, 40.0, 52.0, 66.0, 82.0, 104.0, 128.0]
	var n_s := 12
	var grid: Array = []
	for ix in xs.size():
		var col: Array = []
		for ir in n_s + 1:
			var s := float(ir) / float(n_s)
			col.append(_portal_surface_point(xs[ix], s, z_pos, outward_dir))
		grid.append(col)
	var surf_hint := Vector3(0.0, 0.85, outward_dir * 0.55)
	for ix in xs.size() - 1:
		for ir in n_s:
			_add_cw_quad(st, grid[ix][ir], grid[ix + 1][ir], grid[ix + 1][ir + 1], grid[ix][ir + 1], surf_hint)
		# Back-blend lip descending slightly into _create_mountain_ridge_mesh so crest never shows a seam
		var b0: Vector3 = grid[ix][0]
		var b1: Vector3 = grid[ix + 1][0]
		var t0 := b0 + Vector3(0.0, -0.35, -outward_dir * 4.0)
		var t1 := b1 + Vector3(0.0, -0.35, -outward_dir * 4.0)
		_add_cw_quad(st, t0, t1, b1, b0, Vector3(0.0, 1.0, -outward_dir * 0.3))
		# Vertical earth skirt behind the sloped concrete wing walls (ax in 9.15..14.0)
		var m_ax := absf((xs[ix] + xs[ix + 1]) * 0.5)
		if m_ax >= 9.0 and m_ax <= 14.3:
			var f0: Vector3 = grid[ix][n_s]
			var f1: Vector3 = grid[ix + 1][n_s]
			var side_s := -1.0 if xs[ix] < 0.0 else 1.0
			_add_cw_quad(st, f0, f1, Vector3(f1.x, -0.6, f1.z), Vector3(f0.x, -0.6, f0.z), Vector3(-side_s, 0.0, outward_dir * 0.2))
	st.generate_normals()
	return st.commit()


func _create_tapered_wing_mesh(side: float, z_face: float, outward_dir: float) -> ArrayMesh:
	# Sloped concrete retaining wing wall flaring cleanly outward and tapering down into the verge over 20m
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var x_in0 := side * (GameConfig.ROAD_HALF + 1.85)
	var x_out0 := side * (GameConfig.ROAD_HALF + 3.05)
	var x_in1 := side * (GameConfig.ROAD_HALF + 6.60)
	var x_out1 := side * (GameConfig.ROAD_HALF + 7.80)
	var h0 := 9.2
	var h1 := 0.55
	var z0 := z_face
	var z1 := z_face + outward_dir * 20.0
	var i0b := Vector3(x_in0, -0.35, z0); var i0t := Vector3(x_in0, h0, z0)
	var i1b := Vector3(x_in1, -0.35, z1); var i1t := Vector3(x_in1, h1, z1)
	var o0b := Vector3(x_out0, -0.35, z0); var o0t := Vector3(x_out0, h0, z0)
	var o1b := Vector3(x_out1, -0.35, z1); var o1t := Vector3(x_out1, h1, z1)
	_add_cw_quad(st, i0b, i0t, i1t, i1b, Vector3(-side, 0.0, 0.1 * outward_dir))
	_add_cw_quad(st, o0b, o0t, o1t, o1b, Vector3(side, 0.0, 0.0))
	_add_cw_quad(st, i0t, o0t, o1t, i1t, Vector3(0.0, 1.0, 0.35 * outward_dir))
	_add_cw_quad(st, i0b, o0b, o0t, i0t, Vector3(0.0, 0.0, -outward_dir))
	_add_cw_quad(st, i1b, o1b, o1t, i1t, Vector3(0.0, 0.0, outward_dir))
	st.generate_normals()
	return st.commit()


func _build_bridge_abutment(z_pos: float, outward_dir: float, conc_mat: Material, emb_mat: Material) -> Node3D:
	var root := Node3D.new()
	var face_z := z_pos + outward_dir * 0.8
	# Solid granite retaining walls closing off the river banks cleanly behind the bridge rail
	var wall_m := BoxMesh.new(); wall_m.size = Vector3(110.0, 2.2, 2.4)
	for side_x: float in [-62.0, 62.0]:
		var w := MeshInstance3D.new(); w.mesh = wall_m; w.material_override = conc_mat
		w.position = Vector3(side_x, -0.1, face_z)
		root.add_child(w)
	# Grass shore ramps flush under city/countryside ground (-0.06) bridging the river bank cleanly (zero step!)
	var shore_m := BoxMesh.new(); shore_m.size = Vector3(120.0, 1.0, 16.0)
	for side_x: float in [-67.0, 67.0]:
		var s := MeshInstance3D.new(); s.mesh = shore_m; s.material_override = emb_mat
		s.position = Vector3(side_x, -0.56, face_z + outward_dir * 8.0)
		root.add_child(s)
	# Sloped concrete approach curbs linking bridge railing cleanly onto city sidewalk / highway shoulder
	var curb_m := BoxMesh.new(); curb_m.size = Vector3(0.55, 0.85, 8.0)
	for side_s: float in [-1.0, 1.0]:
		var c := MeshInstance3D.new(); c.mesh = curb_m; c.material_override = conc_mat
		c.position = Vector3(side_s * (GameConfig.ROAD_HALF + 0.52), 0.35, face_z + outward_dir * 4.0)
		c.rotation.x = outward_dir * 0.08
		root.add_child(c)
	# Railway viaduct concrete abutment & earth ramp at x=-23.5 so tracks enter land solidly (no floating end!)
	var r_abut := MeshInstance3D.new(); var ram := BoxMesh.new(); ram.size = Vector3(5.6, 3.0, 3.8)
	r_abut.mesh = ram; r_abut.material_override = conc_mat
	r_abut.position = Vector3(-23.5, 0.05, face_z + outward_dir * 1.4)
	root.add_child(r_abut)
	var r_berm := MeshInstance3D.new(); var rbm := BoxMesh.new(); rbm.size = Vector3(8.5, 1.65, 14.0)
	r_berm.mesh = rbm; r_berm.material_override = emb_mat
	r_berm.position = Vector3(-23.5, 0.15, face_z + outward_dir * 9.5)
	r_berm.rotation.x = outward_dir * 0.10
	root.add_child(r_berm)
	_batch_structure(root)
	return root


func _build_country_hill_mesh(mode: String) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var xs := [50.0, 72.0, 100.0, 136.0, 175.0]
	var nz := 6
	for iz in nz:
		var z0 := CHUNK_LEN * float(iz) / float(nz)
		var z1 := CHUNK_LEN * float(iz + 1) / float(nz)
		var k0 := 1.0
		var k1 := 1.0
		if mode == "in":
			k0 = smoothstep(0.0, CHUNK_LEN, z0)
			k1 = smoothstep(0.0, CHUNK_LEN, z1)
		elif mode == "out":
			k0 = 1.0 - smoothstep(0.0, CHUNK_LEN, z0)
			k1 = 1.0 - smoothstep(0.0, CHUNK_LEN, z1)
		for ix in xs.size() - 1:
			var p00 := Vector3(xs[ix], lerpf(-0.3, _country_hill_y(xs[ix], z0, 1.0), k0), z0)
			var p10 := Vector3(xs[ix + 1], lerpf(-0.3, _country_hill_y(xs[ix + 1], z0, 1.0), k0), z0)
			var p11 := Vector3(xs[ix + 1], lerpf(-0.3, _country_hill_y(xs[ix + 1], z1, 1.0), k1), z1)
			var p01 := Vector3(xs[ix], lerpf(-0.3, _country_hill_y(xs[ix], z1, 1.0), k1), z1)
			_add_cw_quad(st, p00, p10, p11, p01, Vector3(-0.3, 1.0, 0.0))
	st.generate_normals()
	var hill := MeshInstance3D.new()
	hill.mesh = st.commit()
	hill.material_override = _country_hill_mat
	hill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return hill


func _build_countryside_chunk(steel_mat: Material) -> Node3D:
	var root := Node3D.new()
	# Sleek highway steel W-beam guardrails + white/red roadside delineator posts
	var rail_m := BoxMesh.new(); rail_m.size = Vector3(0.14, 0.34, CHUNK_LEN)
	var post_m := BoxMesh.new(); post_m.size = Vector3(0.12, 0.90, 0.12)
	var delin_m := BoxMesh.new(); delin_m.size = Vector3(0.14, 1.05, 0.14)
	var ref_m := BoxMesh.new(); ref_m.size = Vector3(0.16, 0.18, 0.08)
	var white_mat := StandardMaterial3D.new(); white_mat.albedo_color = Color("#F1F5F9"); white_mat.roughness = 0.55
	var red_mat := StandardMaterial3D.new(); red_mat.albedo_color = Color("#ED4621"); red_mat.emission_enabled = true; red_mat.emission = Color("#ED4621"); red_mat.emission_energy_multiplier = 0.65
	var guard_x := GameConfig.ROAD_HALF + 1.55
	for side: float in [-1.0, 1.0]:
		var rail := MeshInstance3D.new(); rail.mesh = rail_m; rail.material_override = steel_mat
		rail.position = Vector3(side * guard_x, 0.68, CHUNK_LEN * 0.5)
		root.add_child(rail)
		var pz := 2.5
		while pz < CHUNK_LEN:
			var post := MeshInstance3D.new(); post.mesh = post_m; post.material_override = steel_mat
			post.position = Vector3(side * (guard_x + 0.08), 0.38, pz)
			root.add_child(post)
			pz += 5.0
		var dz := 10.0
		while dz < CHUNK_LEN:
			var d := MeshInstance3D.new(); d.mesh = delin_m; d.material_override = white_mat
			d.position = Vector3(side * (guard_x + 0.48), 0.48, dz)
			root.add_child(d)
			var rf := MeshInstance3D.new(); rf.mesh = ref_m; rf.material_override = red_mat
			rf.position = Vector3(side * (guard_x + 0.48), 0.88, dz - 0.06)
			root.add_child(rf)
			dz += 20.0
	_batch_structure(root)
	return root


func _build_country_field_chunk(slot_variant: int) -> Node3D:
	# Right side (-X): Flat wide meadow verge -> wooden ranch fence at x=-24.5 -> expansive wheat field (-24.5..-115.0)!
	var root := Node3D.new()
	var field_m := BoxMesh.new(); field_m.size = Vector3(90.5, 0.06, CHUNK_LEN)
	var field := MeshInstance3D.new(); field.mesh = field_m; field.material_override = _country_field_mat
	field.position = Vector3(-69.75, -0.02, CHUNK_LEN * 0.5)
	root.add_child(field)

	var wood_mat := StandardMaterial3D.new(); wood_mat.albedo_color = Color("#7A593C"); wood_mat.roughness = 0.88
	var bale_mat := StandardMaterial3D.new(); bale_mat.albedo_color = Color("#D8B25C"); bale_mat.roughness = 0.94
	var barn_mat := StandardMaterial3D.new(); barn_mat.albedo_color = Color("#A83B2E"); barn_mat.roughness = 0.82
	var roof_mat := StandardMaterial3D.new(); roof_mat.albedo_color = Color("#464D56"); roof_mat.roughness = 0.72
	var trim_mat := StandardMaterial3D.new(); trim_mat.albedo_color = Color("#F1ECE2"); trim_mat.roughness = 0.76
	var silo_mat := StandardMaterial3D.new(); silo_mat.albedo_color = Color("#C4CDD6"); silo_mat.metallic = 0.42; silo_mat.roughness = 0.48

	# Wooden ranch fence set back cleanly from the road (x = -24.5)
	var post_m := BoxMesh.new(); post_m.size = Vector3(0.16, 1.15, 0.16)
	var rail_m := BoxMesh.new(); rail_m.size = Vector3(0.10, 0.12, CHUNK_LEN)
	for ry: float in [0.48, 0.92]:
		var r := MeshInstance3D.new(); r.mesh = rail_m; r.material_override = wood_mat
		r.position = Vector3(-24.5, ry, CHUNK_LEN * 0.5)
		root.add_child(r)
	var fz := 2.0
	while fz < CHUNK_LEN:
		var p := MeshInstance3D.new(); p.mesh = post_m; p.material_override = wood_mat
		p.position = Vector3(-24.5, 0.52, fz)
		root.add_child(p)
		fz += 4.0

	# Scattered golden round hay bales further back across the wide flat plain
	var bale_m := CylinderMesh.new(); bale_m.top_radius = 0.92; bale_m.bottom_radius = 0.92; bale_m.height = 1.55; bale_m.radial_segments = 12
	var bale_pts := [
		Vector3(-33.5, 0.88, 12.0), Vector3(-36.4, 0.88, 14.8),
		Vector3(-46.0, 0.88, 28.0), Vector3(-35.0, 0.88, 44.0), Vector3(-54.5, 0.88, 50.0),
	]
	for bi in bale_pts.size():
		var bm := MeshInstance3D.new(); bm.mesh = bale_m; bm.material_override = bale_mat
		bm.position = bale_pts[bi]
		bm.rotation_degrees = Vector3(0.0, float(bi) * 37.0 + 18.0, 90.0)
		root.add_child(bm)

	# Rustic red wooden farm barn + silver cylindrical grain silo on variant 0 (set well back at x=-64.0)
	if slot_variant == 0:
		var bx := -64.0; var bz := 32.0
		var b_body := MeshInstance3D.new(); var bbm := BoxMesh.new(); bbm.size = Vector3(8.5, 5.4, 12.2)
		b_body.mesh = bbm; b_body.material_override = barn_mat; b_body.position = Vector3(bx, 2.65, bz); root.add_child(b_body)
		var b_roof := MeshInstance3D.new(); var brm := PrismMesh.new(); brm.size = Vector3(9.6, 3.2, 13.0)
		b_roof.mesh = brm; b_roof.material_override = roof_mat; b_roof.position = Vector3(bx, 6.9, bz); root.add_child(b_roof)
		var b_door := MeshInstance3D.new(); var bdm := BoxMesh.new(); bdm.size = Vector3(0.18, 3.5, 3.8)
		b_door.mesh = bdm; b_door.material_override = trim_mat; b_door.position = Vector3(bx + 4.28, 1.75, bz); root.add_child(b_door)
		var b_in := MeshInstance3D.new(); var bim := BoxMesh.new(); bim.size = Vector3(0.22, 3.1, 3.3)
		b_in.mesh = bim; b_in.material_override = wood_mat; b_in.position = Vector3(bx + 4.28, 1.65, bz); root.add_child(b_in)
		var silo := MeshInstance3D.new(); var sm := CylinderMesh.new(); sm.top_radius = 2.4; sm.bottom_radius = 2.4; sm.height = 10.6; sm.radial_segments = 14
		silo.mesh = sm; silo.material_override = silo_mat; silo.position = Vector3(bx + 1.2, 5.25, bz - 9.2); root.add_child(silo)
		var dome := MeshInstance3D.new(); var dm := SphereMesh.new(); dm.radius = 2.45; dm.height = 2.8; dm.radial_segments = 14; dm.rings = 7
		dome.mesh = dm; dome.material_override = roof_mat; dome.position = Vector3(bx + 1.2, 10.55, bz - 9.2); root.add_child(dome)

	_batch_structure(root)
	return root


func _build_country_homestead_chunk() -> Node3D:
	# Left side (+X): Fenced village homestead plot framing the house at (x = 26.5, z = 30.0)!
	var root := Node3D.new()
	var gravel_mat := StandardMaterial3D.new(); gravel_mat.albedo_color = Color("#A89E8B"); gravel_mat.roughness = 0.96
	var wood_mat := StandardMaterial3D.new(); wood_mat.albedo_color = Color("#876342"); wood_mat.roughness = 0.86
	var soil_mat := StandardMaterial3D.new(); soil_mat.albedo_color = Color("#4A3828"); soil_mat.roughness = 0.98
	var crop_mat := StandardMaterial3D.new(); crop_mat.albedo_color = Color("#3E8036"); crop_mat.roughness = 0.88
	var shed_mat := StandardMaterial3D.new(); shed_mat.albedo_color = Color("#B08A60"); shed_mat.roughness = 0.84
	var roof_mat := StandardMaterial3D.new(); roof_mat.albedo_color = Color("#4C545E"); roof_mat.roughness = 0.72
	var glass_mat := StandardMaterial3D.new(); glass_mat.albedo_color = Color(0.84, 0.93, 0.97, 0.72); glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; glass_mat.roughness = 0.22

	# Packed gravel yard pad & straight rural driveway out to highway shoulder
	var yard := MeshInstance3D.new(); var ym := BoxMesh.new(); ym.size = Vector3(19.6, 0.06, 24.4)
	yard.mesh = ym; yard.material_override = gravel_mat; yard.position = Vector3(25.6, -0.015, 30.0); root.add_child(yard)
	var drive := MeshInstance3D.new(); var dvm := BoxMesh.new(); dvm.size = Vector3(6.8, 0.06, 6.2)
	drive.mesh = dvm; drive.material_override = gravel_mat; drive.position = Vector3(12.8, -0.015, 30.0); root.add_child(drive)

	# Perimeter wooden fence (x: 15.8..35.4, z: 17.8..42.2) with open 5m front gate at z: 27.5..32.5!
	var post_m := BoxMesh.new(); post_m.size = Vector3(0.20, 1.32, 0.20)
	var gate_post_m := BoxMesh.new(); gate_post_m.size = Vector3(0.32, 1.75, 0.32)
	var add_fence_seg := func(p0: Vector3, p1: Vector3):
		var seg_len := p0.distance_to(p1)
		var mid := (p0 + p1) * 0.5
		var dir := (p1 - p0).normalized()
		var yaw := atan2(dir.x, dir.z)
		var rail_m := BoxMesh.new(); rail_m.size = Vector3(0.10, 0.14, seg_len)
		for ry: float in [0.46, 0.92]:
			var r := MeshInstance3D.new(); r.mesh = rail_m; r.material_override = wood_mat
			r.position = Vector3(mid.x, ry, mid.z); r.rotation.y = yaw
			root.add_child(r)
		var steps := maxi(1, int(round(seg_len / 3.0)))
		for si in steps + 1:
			var pt := p0.lerp(p1, float(si) / float(steps))
			var po := MeshInstance3D.new(); po.mesh = post_m; po.material_override = wood_mat
			po.position = Vector3(pt.x, 0.62, pt.z)
			root.add_child(po)
	add_fence_seg.call(Vector3(15.8, 0.0, 17.8), Vector3(15.8, 0.0, 27.5))
	add_fence_seg.call(Vector3(15.8, 0.0, 32.5), Vector3(15.8, 0.0, 42.2))
	add_fence_seg.call(Vector3(15.8, 0.0, 17.8), Vector3(35.4, 0.0, 17.8))
	add_fence_seg.call(Vector3(15.8, 0.0, 42.2), Vector3(35.4, 0.0, 42.2))
	add_fence_seg.call(Vector3(35.4, 0.0, 17.8), Vector3(35.4, 0.0, 42.2))
	for gz_p: float in [27.5, 32.5]:
		var gp := MeshInstance3D.new(); gp.mesh = gate_post_m; gp.material_override = wood_mat
		gp.position = Vector3(15.8, 0.84, gz_p)
		root.add_child(gp)

	# 3 raised vegetable garden beds with dark soil & leafy green crop rows!
	var bed_m := BoxMesh.new(); bed_m.size = Vector3(4.8, 0.34, 1.35)
	var crop_m := BoxMesh.new(); crop_m.size = Vector3(4.2, 0.38, 0.42)
	for bi in 3:
		var bz := 19.6 + float(bi) * 2.15
		var bed := MeshInstance3D.new(); bed.mesh = bed_m; bed.material_override = soil_mat
		bed.position = Vector3(21.2, 0.16, bz); root.add_child(bed)
		for cz_off: float in [-0.30, 0.30]:
			var cr := MeshInstance3D.new(); cr.mesh = crop_m; cr.material_override = crop_mat
			cr.position = Vector3(21.2, 0.46, bz + cz_off); root.add_child(cr)

	# Backyard wooden tool shed
	var sh_body := MeshInstance3D.new(); var sbm := BoxMesh.new(); sbm.size = Vector3(3.4, 2.5, 4.2)
	sh_body.mesh = sbm; sh_body.material_override = shed_mat; sh_body.position = Vector3(32.0, 1.25, 38.2); root.add_child(sh_body)
	var sh_roof := MeshInstance3D.new(); var srm := PrismMesh.new(); srm.size = Vector3(4.0, 1.15, 4.7)
	sh_roof.mesh = srm; sh_roof.material_override = roof_mat; sh_roof.position = Vector3(32.0, 3.08, 38.2); root.add_child(sh_roof)

	# Arched polycarbonate greenhouse ("теплица")
	var gh_base := MeshInstance3D.new(); var gbm := BoxMesh.new(); gbm.size = Vector3(2.8, 0.25, 5.2)
	gh_base.mesh = gbm; gh_base.material_override = wood_mat; gh_base.position = Vector3(21.4, 0.12, 38.0); root.add_child(gh_base)
	var gh_arch := MeshInstance3D.new(); var gam := CylinderMesh.new(); gam.top_radius = 1.38; gam.bottom_radius = 1.38; gam.height = 5.0; gam.radial_segments = 12
	gh_arch.mesh = gam; gh_arch.material_override = glass_mat; gh_arch.position = Vector3(21.4, 1.05, 38.0); gh_arch.rotation_degrees.x = 90.0; root.add_child(gh_arch)

	_batch_structure(root)
	return root


func _build_tunnel_portal(z_pos: float, outward_dir: float, conc_mat: Material, rib_mat: Material, dark_mat: Material, yel_mat: Material, light_mat: Material, exit_mat: Material) -> Node3D:
	var root := Node3D.new()
	var face_z := z_pos + outward_dir * 0.6
	var arch_hw := GameConfig.ROAD_HALF + 1.38
	# Curved 20-segment thick concrete portal collar wrapping the arched vault opening cleanly
	var collar := MeshInstance3D.new()
	collar.mesh = _create_tunnel_rib_mesh(arch_hw + 1.35, 7.6, 5.85, 2.6, 20)
	collar.material_override = conc_mat
	collar.position = Vector3(0.0, 0.0, face_z)
	root.add_child(collar)

	var pier_m := BoxMesh.new(); pier_m.size = Vector3(2.6, 9.2, 2.6)
	var beam_warn_m := BoxMesh.new(); beam_warn_m.size = Vector3(1.85, 0.56, 0.24)
	var spot_m := BoxMesh.new(); spot_m.size = Vector3(1.8, 0.26, 0.42)
	for side: float in [-1.0, 1.0]:
		var pier := MeshInstance3D.new(); pier.mesh = pier_m; pier.material_override = conc_mat
		pier.position = Vector3(side * (GameConfig.ROAD_HALF + 2.3), 4.6, face_z)
		root.add_child(pier)
		# Tapered sloped concrete wing walls flaring cleanly into the verge (NO giant boxy blocks!)
		var wing := MeshInstance3D.new()
		wing.mesh = _create_tapered_wing_mesh(side, face_z, outward_dir)
		wing.material_override = rib_mat
		root.add_child(wing)

	# Compact curved concrete portal brow + dark architectural coping cap tucked seamlessly into slope
	var brow := MeshInstance3D.new(); var brm := BoxMesh.new(); brm.size = Vector3(GameConfig.ROAD_HALF * 2.0 + 4.8, 1.65, 2.75)
	brow.mesh = brm; brow.material_override = conc_mat
	brow.position = Vector3(0.0, 13.05, face_z)
	root.add_child(brow)
	var coping := MeshInstance3D.new(); var cpm := BoxMesh.new(); cpm.size = Vector3(GameConfig.ROAD_HALF * 2.0 + 5.6, 0.42, 3.05)
	coping.mesh = cpm; coping.material_override = rib_mat
	coping.position = Vector3(0.0, 13.98, face_z + outward_dir * 0.12)
	root.add_child(coping)

	var ci := 0
	var cx := -GameConfig.ROAD_HALF + 0.9
	while cx < GameConfig.ROAD_HALF:
		var bw := MeshInstance3D.new(); bw.mesh = beam_warn_m
		bw.material_override = yel_mat if ci % 2 == 0 else dark_mat
		bw.position = Vector3(cx, 12.22, face_z + outward_dir * 1.42)
		root.add_child(bw)
		cx += 1.85
		ci += 1

	# Solid concrete arch-to-headwall spandrel sealing both upper corner holes flush with collar & brow (zero z-fight!)
	var spandrel := MeshInstance3D.new()
	spandrel.mesh = _create_portal_spandrel_mesh(arch_hw + 0.14, 7.6, 5.45, GameConfig.ROAD_HALF + 2.4, 13.85, 2.25, face_z)
	spandrel.material_override = conc_mat
	root.add_child(spandrel)

	# Unified watertight alpine mountain hillside mesh (ZERO vertical sky slits or seams!)
	var hillside := MeshInstance3D.new()
	hillside.mesh = _create_portal_hillside_mesh(z_pos, outward_dir)
	hillside.material_override = _portal_hill_mat
	root.add_child(hillside)

	# Chunky angular boulders seated deeply outside the concrete wing toes (zero clipping through wing walls!)
	var rock_m := SphereMesh.new(); rock_m.radius = 1.0; rock_m.height = 1.85; rock_m.radial_segments = 6; rock_m.rings = 3
	var rock_spots := [
		[15.4, 0.97, 1.35, 0.88], [18.0, 0.98, 1.15, 0.74], [20.8, 0.96, 1.28, 0.70],
	]
	for rs: Array in rock_spots:
		for sx: float in [-1.0, 1.0]:
			var rp := _portal_surface_point(sx * float(rs[0]), float(rs[1]), z_pos, outward_dir) - Vector3(0.0, 0.62, 0.0)
			var rk := MeshInstance3D.new(); rk.mesh = rock_m; rk.material_override = _portal_rock_mat
			rk.position = rp
			rk.scale = Vector3(float(rs[2]) * (1.12 if sx > 0.0 else 0.94), float(rs[3]), float(rs[2]) * 0.90)
			rk.rotation = Vector3(0.14 * sx, 0.72 * float(rs[0]), -0.10 * sx)
			root.add_child(rk)

	# 16 rooted full-height alpine pine trees placed cleanly on visible slope face (never clipped behind crest!)
	var bark_mat := StandardMaterial3D.new(); bark_mat.albedo_color = Color("#5A3E2A"); bark_mat.roughness = 0.92
	var pine_mat := StandardMaterial3D.new(); pine_mat.albedo_color = Color("#2E5D3A"); pine_mat.roughness = 0.88
	var trunk_m := CylinderMesh.new(); trunk_m.top_radius = 0.24; trunk_m.bottom_radius = 0.34; trunk_m.height = 2.4; trunk_m.radial_segments = 6
	var tier1_m := CylinderMesh.new(); tier1_m.top_radius = 0.12; tier1_m.bottom_radius = 2.35; tier1_m.height = 3.6; tier1_m.radial_segments = 7
	var tier2_m := CylinderMesh.new(); tier2_m.top_radius = 0.08; tier2_m.bottom_radius = 1.85; tier2_m.height = 3.2; tier2_m.radial_segments = 7
	var tier3_m := CylinderMesh.new(); tier3_m.top_radius = 0.05; tier3_m.bottom_radius = 1.32; tier3_m.height = 2.8; tier3_m.radial_segments = 7
	var pine_spots := [
		[4.8, 0.56, 1.06], [10.8, 0.62, 1.22],
		[17.8, 0.74, 1.12], [23.2, 0.58, 1.30], [29.8, 0.78, 1.00],
		[34.5, 0.44, 1.36], [43.2, 0.62, 1.20], [54.0, 0.46, 1.42],
	]
	for sp_i: Array in pine_spots:
		for sx: float in [-1.0, 1.0]:
			var tx := sx * (float(sp_i[0]) + (0.9 if sx > 0.0 else -0.7))
			var ts := clampf(float(sp_i[1]) + (0.03 if sx > 0.0 else -0.02), 0.40, 0.88)
			var sc := float(sp_i[2]) * (0.94 if sx < 0.0 else 1.06)
			var base_p := _portal_surface_point(tx, ts, z_pos, outward_dir) - Vector3(0.0, 0.35, 0.0)
			var tr := MeshInstance3D.new(); tr.mesh = trunk_m; tr.material_override = bark_mat
			tr.position = base_p + Vector3(0.0, 1.2 * sc, 0.0); tr.scale = Vector3.ONE * sc
			root.add_child(tr)
			for t_cfg: Array in [[tier1_m, 3.2], [tier2_m, 5.1], [tier3_m, 6.8]]:
				var cone := MeshInstance3D.new(); cone.mesh = t_cfg[0]; cone.material_override = pine_mat
				cone.position = base_p + Vector3(0.0, float(t_cfg[1]) * sc, 0.0); cone.scale = Vector3.ONE * sc
				root.add_child(cone)

	# Recessed lane-status header & flush threshold LED light strip tucked neatly inside the brow recess
	var sign_bar := MeshInstance3D.new(); var sbm := BoxMesh.new(); sbm.size = Vector3(GameConfig.ROAD_HALF * 2.0, 0.85, 0.30)
	sign_bar.mesh = sbm; sign_bar.material_override = dark_mat
	sign_bar.position = Vector3(0.0, 13.18, face_z + outward_dir * 1.42)
	root.add_child(sign_bar)
	var arrow_m := BoxMesh.new(); arrow_m.size = Vector3(0.62, 0.44, 0.36)
	for li in GameConfig.LANE_COUNT:
		var ar := MeshInstance3D.new(); ar.mesh = arrow_m; ar.material_override = exit_mat if outward_dir < 0.0 else light_mat
		ar.position = Vector3(GameConfig.lane_x(li), 13.18, face_z + outward_dir * 1.42)
		root.add_child(ar)
	var strip_m := BoxMesh.new(); strip_m.size = Vector3(GameConfig.ROAD_HALF * 1.68, 0.14, 0.24)
	var sp := MeshInstance3D.new(); sp.mesh = strip_m; sp.material_override = light_mat
	sp.position = Vector3(0.0, 11.98, face_z + outward_dir * 1.24)
	root.add_child(sp)
	_batch_structure(root)
	return root


func _create_road_mesh(with_verge: bool = true, country: bool = false) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)

	var rh := GameConfig.ROAD_HALF
	var sw := 1.45 if country else GameConfig.SIDEWALK_WIDTH
	var z0 := 0.0
	var z1 := CHUNK_LEN
	var asphalt_col := Color("#272C34")
	var sidewalk_col := Color("#4D545E") if country else Color("#747970")
	var mark_col := Color("#E8ECF2")
	var kerb_col := Color("#8F959C")
	var verge_col := Color("#466838")

	# Main carriageway asphalt
	_add_quad(st, -rh, rh, z0, z1, 0.0, asphalt_col, "asphalt", not with_verge)

	# Solid outer white lines
	for side: float in [-1.0, 1.0]:
		var lx := side * (rh - 0.18)
		_add_quad(st, lx - 0.10, lx + 0.10, z0, z1, 0.035, mark_col, "")

	# Dashed lane dividers (3 inner boundaries separating 4 lanes)
	var divider_xs := [-3.2, 0.0, 3.2]
	var dash_len := 4.0
	var dash_gap := 6.0
	var dz := 0.0
	while dz < CHUNK_LEN:
		var de := minf(dz + dash_len, CHUNK_LEN)
		for idx in divider_xs.size():
			var dx: float = divider_xs[idx]
			var col := Color("#FFE066") if idx == 1 else mark_col
			var hw := 0.11 if idx == 1 else 0.085
			_add_quad(st, dx - hw, dx + hw, dz, de, 0.035, col, "")
		dz += dash_len + dash_gap

	# Sidewalks (or narrow highway gravel/paved shoulder), raised kerbs, and grass verges
	for side: float in [-1.0, 1.0]:
		var inner := side * rh
		var outer := side * (rh + sw)
		if country:
			_add_quad(st, minf(inner, outer), maxf(inner, outer), z0, z1, 0.0, sidewalk_col, "asphalt")
		else:
			_add_quad(st, minf(inner, outer), maxf(inner, outer), z0, z1, 0.16, sidewalk_col, "pavement", not with_verge)
			# Vertical kerb wall
			_add_kerb(st, inner, z0, z1, 0.0, 0.16, kerb_col, side)
		# Verge grass strip (omitted on bridges so water shows right beside the railing!)
		if with_verge:
			var v_outer := side * (rh + sw + (46.0 if country else 28.0))
			_add_quad(st, minf(outer, v_outer), maxf(outer, v_outer), z0, z1, -0.05, verge_col, "grass")

	st.generate_normals()
	return st.commit()


func _add_quad(st: SurfaceTool, x0: float, x1: float, z0: float, z1: float, y: float, col: Color, kind: String, bridge := false) -> void:
	var layer := float(_scenery.layer_of(kind)) if not kind.is_empty() else 0.0
	var period := float(_scenery.kinds[kind].period) if layer > 0.0 else 1.0
	var uv2 := Vector2(layer, 0.0)
	# Alpha 0.5 marks seasonal snow-capped surfaces (grass verge turns snowy in winter)
	# Fixed paint below 0.25 can encode which lamp spacing to use per section.
	var v_alpha := 0.5 if kind == "grass" else (0.125 if bridge else 0.0)
	var v_col := Color(col.r, col.g, col.b, v_alpha)

	var p00 := Vector3(x0, y, z0)
	var p10 := Vector3(x1, y, z0)
	var p11 := Vector3(x1, y, z1)
	var p01 := Vector3(x0, y, z1)
	var u0 := x0 / period
	var u1 := x1 / period
	var v0 := z0 / period
	var v1 := z1 / period

	st.set_color(v_col); st.set_uv2(uv2); st.set_uv(Vector2(u0, v0)); st.add_vertex(p00)
	st.set_color(v_col); st.set_uv2(uv2); st.set_uv(Vector2(u1, v0)); st.add_vertex(p10)
	st.set_color(v_col); st.set_uv2(uv2); st.set_uv(Vector2(u1, v1)); st.add_vertex(p11)

	st.set_color(v_col); st.set_uv2(uv2); st.set_uv(Vector2(u0, v0)); st.add_vertex(p00)
	st.set_color(v_col); st.set_uv2(uv2); st.set_uv(Vector2(u1, v1)); st.add_vertex(p11)
	st.set_color(v_col); st.set_uv2(uv2); st.set_uv(Vector2(u0, v1)); st.add_vertex(p01)


func _add_kerb(st: SurfaceTool, x: float, z0: float, z1: float, y0: float, y1: float, col: Color, _side: float) -> void:
	var uv2 := Vector2(0.0, 1.0)
	var v_col := Color(col.r, col.g, col.b, 0.0)
	st.set_color(v_col); st.set_uv2(uv2); st.set_uv(Vector2(0, 0)); st.add_vertex(Vector3(x, y0, z0))
	st.set_color(v_col); st.set_uv2(uv2); st.set_uv(Vector2(1, 0)); st.add_vertex(Vector3(x, y0, z1))
	st.set_color(v_col); st.set_uv2(uv2); st.set_uv(Vector2(1, 1)); st.add_vertex(Vector3(x, y1, z1))

	st.set_color(v_col); st.set_uv2(uv2); st.set_uv(Vector2(0, 0)); st.add_vertex(Vector3(x, y0, z0))
	st.set_color(v_col); st.set_uv2(uv2); st.set_uv(Vector2(1, 1)); st.add_vertex(Vector3(x, y1, z1))
	st.set_color(v_col); st.set_uv2(uv2); st.set_uv(Vector2(0, 1)); st.add_vertex(Vector3(x, y1, z0))


func _build_weather() -> void:
	weather_root = Node3D.new()
	weather_root.name = "WeatherRoot"
	add_child(weather_root)

	var rng := RandomNumberGenerator.new()
	rng.seed = 4242

	rain_mat = ShaderMaterial.new()
	snow_mat = ShaderMaterial.new()
	leaf_mat = ShaderMaterial.new()
	rain_mesh = _weather_layer(rng, rain_mat, 0, 340, Vector2(0.038, 0.86))
	snow_mesh = _weather_layer(rng, snow_mat, 1, 240, Vector2(0.125, 0.125))
	leaf_mesh = _weather_layer(rng, leaf_mat, 2, 72, Vector2(0.19, 0.32))


func _weather_layer(rng: RandomNumberGenerator, mat: ShaderMaterial, kind: int, count: int, size: Vector2) -> MultiMeshInstance3D:
	mat.shader = preload("res://shaders/drive/precipitation.gdshader")
	mat.set_shader_parameter("kind", kind)
	var quad := QuadMesh.new()
	quad.size = size
	var drops := MultiMesh.new()
	drops.transform_format = MultiMesh.TRANSFORM_3D
	drops.use_custom_data = true
	drops.mesh = quad
	drops.instance_count = count
	for i in count:
		drops.set_instance_transform(i, Transform3D.IDENTITY)
		drops.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), 1.0))
	var layer := MultiMeshInstance3D.new()
	layer.multimesh = drops
	layer.material_override = mat
	layer.custom_aabb = AABB(Vector3(-19, -1, -8), Vector3(38, 20, 63))
	layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	layer.visible = false
	weather_root.add_child(layer)
	return layer


func _reset_slot_props(slot: int) -> void:
	for batch: Dictionary in _scenery_batches.values():
		if batch.counts[slot] == 0:
			continue
		batch.placements[slot].clear()
		batch.counts[slot] = 0
		batch.offsets[slot] = -1


func set_lightweight_scenery(enabled: bool) -> void:
	if _lightweight_scenery == enabled:
		return
	_lightweight_scenery = enabled
	if not chunk_slots.is_empty():
		_upload_props()


# Only on road boundaries, profile changes and explicit rebuilds. Keep the
# whole skyline. The forward-facing camera retreats up to 25 m behind the
# car for questions and boost. Test the full mesh bounds against a 32 m
# guard behind the START of this chunk, including any overhanging roofs.
func _upload_props() -> void:
	var trim := _lightweight_scenery and (sun == null or not sun.shadow_enabled)
	var behind := _last_center_chunk * CHUNK_LEN - 32.0
	for batch: Dictionary in _scenery_batches.values():
		var multi: MultiMesh = batch.multi
		if multi.visible_instance_count == 0 and batch.counts.max() == 0:
			continue
		var placements: Array = batch.placements
		var bounds: AABB = batch.bounds
		var offsets: Array = batch.offsets
		var index := 0
		var tinted := multi.use_custom_data
		var colored := multi.use_colors
		for slot in TOTAL_CHUNKS:
			var items: Array = placements[slot]
			if items.is_empty():
				continue
			var check_rear := trim and chunk_slots[slot] < _last_center_chunk
			# The same unchanged slot still occupies this exact GPU range.
			if not check_rear and offsets[slot] == index:
				index += items.size()
				continue
			offsets[slot] = -1 if check_rear else index
			for item: Array in items:
				var xf: Transform3D = item[0]
				if check_rear and (xf * bounds).end.z < behind:
					continue
				multi.set_instance_transform(index, xf)
				if tinted:
					multi.set_instance_color(index, Color.WHITE)
					multi.set_instance_custom_data(index, item[1])
				elif colored:
					multi.set_instance_color(index, item[1])
				index += 1
		multi.visible_instance_count = index
		# Street light halos also depend on time and weather.
		if batch.node != _lamp_glows:
			batch.node.visible = index > 0


func _put_prop(prop: String, slot: int, xf: Transform3D, tint: Color, snow_amt: float = 0.0) -> void:
	if not prop_pools.has(prop):
		return
	var info: Dictionary = prop_pools[prop]
	if prop.begins_with("buildings/"):
		var bounds: AABB = info.multi.mesh.get_aabb()
		var box := Transform3D(Basis.from_scale(bounds.size * 0.96), bounds.get_center())
		_put_season_prop(_blocks, _block_counts, BLOCKS_PER_CHUNK, slot, xf * box)
	elif prop.begins_with("trees/") or prop == "street/bush":
		var size := _scenery.size_of(prop).x * xf.basis.get_scale().x * 0.82
		var shadow := Transform3D(Basis.from_scale(Vector3(size, 1.0, size)), xf.origin)
		shadow.origin.y = -0.035
		_put_season_prop(_contacts, _contact_counts, CONTACTS_PER_CHUNK, slot, shadow)
	info.placements[slot].append([xf, Color(tint.r, tint.g, tint.b, snow_amt)])
	prop_counts[prop][slot] += 1


func _pick_palette_color(val: Variant, rng: RandomNumberGenerator, fallback: Color = Color("#4E8B3D")) -> Color:
	if val is Array and not (val as Array).is_empty():
		var arr: Array = val
		return Color(String(arr[rng.randi() % arr.size()]))
	if val is String and not String(val).is_empty():
		return Color(String(val))
	return fallback


func _populate_chunk(slot: int, chunk_idx: int) -> void:
	_reset_slot_props(slot)
	var z0 := float(chunk_idx) * CHUNK_LEN
	chunk_nodes[slot].position = Vector3(0.0, 0.0, z0)
	chunk_slots[slot] = chunk_idx

	var rng := RandomNumberGenerator.new()
	rng.seed = hash(chunk_idx * 7919 + 1337)
	var district := posmod(int(floor(float(chunk_idx) / 2.0)), 4)

	# Chunks spawn hundreds of metres ahead. Dress them for their own
	# season so the roadside changes together with the sky at the boundary.
	var biome := biome_for(z0 + CHUNK_LEN * 0.5)
	var season_name := String(GameConfig.BIOME_CONFIG.get(biome, {}).get("scenery_season", "summer"))
	var is_winter := biome == "winter"
	var is_vice := biome == "vice_city"
	var zone := "city" if is_vice else _zone_for(z0)
	var prev_zone := "city" if is_vice else _zone_for(z0 - CHUNK_LEN)
	var next_zone := "city" if is_vice else _zone_for(z0 + CHUNK_LEN)
	if slot < chunk_nodes.size() and _road_mesh_default != null and _road_mesh_bridge != null:
		if zone == "bridge":
			chunk_nodes[slot].mesh = _road_mesh_bridge
		elif zone == "park" and not is_vice and _road_mesh_country != null:
			chunk_nodes[slot].mesh = _road_mesh_country
		else:
			chunk_nodes[slot].mesh = _road_mesh_default
	if slot < zone_bridge_nodes.size():
		zone_bridge_nodes[slot].visible = zone == "bridge"
	if slot < zone_bridge_abutment_in_nodes.size():
		zone_bridge_abutment_in_nodes[slot].visible = zone == "bridge" and prev_zone != "bridge"
	if slot < zone_bridge_abutment_out_nodes.size():
		zone_bridge_abutment_out_nodes[slot].visible = zone == "bridge" and next_zone != "bridge"
	var is_country := zone == "park" and not is_vice
	if slot < zone_country_nodes.size():
		zone_country_nodes[slot].visible = is_country
	if slot < zone_country_hill_mid_nodes.size():
		var hill_in := is_country and prev_zone != "park"
		var hill_out := is_country and next_zone != "park"
		zone_country_hill_in_nodes[slot].visible = hill_in
		zone_country_hill_out_nodes[slot].visible = hill_out and not hill_in
		zone_country_hill_mid_nodes[slot].visible = is_country and not hill_in and not hill_out
	if slot < zone_tunnel_nodes.size():
		zone_tunnel_nodes[slot].visible = zone == "tunnel"
	if slot < zone_tunnel_portal_in_nodes.size():
		zone_tunnel_portal_in_nodes[slot].visible = zone == "tunnel" and prev_zone != "tunnel"
	if slot < zone_tunnel_portal_out_nodes.size():
		zone_tunnel_portal_out_nodes[slot].visible = zone == "tunnel" and next_zone != "tunnel"
	var near_tunnel_portal := (prev_zone == "tunnel" or next_zone == "tunnel") and not is_vice
	var country_entry := is_country and prev_zone != "park"
	var show_country_field := is_country and not near_tunnel_portal and not country_entry
	var show_country_plot := show_country_field and posmod(chunk_idx, 2) == 0
	if slot < zone_country_field_nodes.size():
		zone_country_field_nodes[slot].visible = show_country_field
	if slot < zone_country_plot_nodes.size():
		zone_country_plot_nodes[slot].visible = show_country_plot
	if zone == "tunnel":
		# Enclosed tunnel chunk — skip outer buildings & trees
		return
	if show_country_plot:
		# Place village house & orchard trees strictly inside the fenced homestead plot (x = 26.5, z = z0 + 30.0)
		var hp_id: String = HOMES[posmod(absi(chunk_idx), HOMES.size())]
		var hp_col := Color(HOME_COLORS[posmod(absi(chunk_idx * 3), HOME_COLORS.size())])
		_put_prop(hp_id, slot, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(26.5, -0.05, z0 + 30.0)), hp_col, 1.0 if is_winter else 0.0)
		var s_dict: Dictionary = _season_palettes.get(season_name, {})
		var c_raw = s_dict.get("canopy", ["#4E8B3D", "#5FA047"])
		var b_raw = s_dict.get("birch", ["#69A64C", "#7FB65A"])
		_put_prop("trees/round_0", slot, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * 1.08), Vector3(31.2, -0.05, z0 + 21.6)), _pick_palette_color(c_raw, rng), 1.0 if is_winter else 0.0)
		_put_prop("trees/birch_0", slot, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * 1.12), Vector3(17.6, -0.05, z0 + 38.8)), _pick_palette_color(b_raw, rng), 1.0 if is_winter else 0.0)
		_put_prop("street/bush", slot, Transform3D(Basis.from_scale(Vector3.ONE * 1.05), Vector3(17.2, -0.05, z0 + 24.8)), _pick_palette_color(c_raw, rng), 1.0 if is_winter else 0.0)

	if zone == "bridge":
		# Match the four fittings of this bridge deck, without placing extra city poles.
		for side: float in [-1.0, 1.0]:
			for offset: float in [15.0, 45.0]:
				var lamp := Vector3(side * (GameConfig.ROAD_HALF - 0.32), 5.35, z0 + offset)
				_put_season_prop(_lamp_halos, _lamp_counts, LAMPS_PER_CHUNK, slot, Transform3D(Basis.IDENTITY, lamp))

	var season_dict: Dictionary = _season_palettes.get(season_name, {})
	var canopy_raw = season_dict.get("canopy", ["#4E8B3D", "#5FA047"])
	var birch_raw = season_dict.get("birch", ["#69A64C", "#7FB65A"])
	var pine_raw = season_dict.get("pine", ["#2D5E3A", "#386D45"])
	var snow_a := 1.0 if is_winter else 0.0

	var edge_x := GameConfig.ROAD_HALF + GameConfig.SIDEWALK_WIDTH
	var z := z0 + 10.0
	var row_i := 0
	while z < z0 + CHUNK_LEN:
		for side: float in [-1.0, 1.0]:
			# In bridge zone, keep right (-X) side open over the river!
			if zone == "bridge" and side < 0.0:
				continue
			# Keep tunnel exit foothills (first 38m of city after tunnel) completely free of clipping props/buildings!
			if not is_vice and zone == "city" and prev_zone == "tunnel" and z < z0 + 38.0:
				continue
			# Stagger every 20 m, repeating after 40 m on each side.
			var has_lamp := (side < 0.0) == (posmod(chunk_idx * 3 + row_i, 2) == 0)
			if has_lamp and zone != "bridge" and zone != "park":
				var lamp_x := side * (GameConfig.ROAD_HALF + 0.9)
				var lamp_rot := PI if side < 0.0 else 0.0
				_put_prop("street/lamp", slot, Transform3D(Basis(Vector3.UP, lamp_rot), Vector3(lamp_x, 0.16, z)), Color("#C8D0DC"), snow_a)
				# The diffuser in street/lamp sits 1.23 m in from its pole.
				var lamp := Vector3(lamp_x - side * 1.23, 5.15, z)
				_put_season_prop(_lamp_halos, _lamp_counts, LAMPS_PER_CHUNK, slot, Transform3D(Basis.IDENTITY, lamp))

			# Urban sidewalk furniture only in the city (NOT on bridges or countryside highways!)
			if not is_vice and zone == "city" and (posmod(chunk_idx * 3 + row_i, 3) == (0 if side > 0 else 1)):
				var facing := Basis(Vector3.UP, side * -PI * 0.5)
				var seat := Vector3(side * (edge_x - 0.6), 0.16, z + 7.0)
				_put_prop("parking/bench", slot, Transform3D(facing, seat), Color.WHITE, snow_a)
				var prop := "parking/flower_pot" if biome == "summer" else "parking/bin"
				_put_prop(prop, slot, Transform3D(facing, seat + Vector3(0, 0, 1.95)), Color.WHITE, snow_a)

			# Countryside Highway ("park" zone): wheat field + ranch fence on RIGHT (-X), fenced homestead plots on LEFT (+X)!
			if zone == "park" and not is_vice:
				if near_tunnel_portal:
					# Keep flat ground trees strictly outside the 36m mountain foothills (alpine pines stand on the slope!)
					var inside_foothills := (next_zone == "tunnel" and z > z0 + 22.0) or (prev_zone == "tunnel" and z < z0 + 38.0)
					if not inside_foothills:
						var pt_id: String = "trees/pine_0" if rng.randf() < 0.72 else TREES[rng.randi() % TREES.size()]
						var pt_raw = pine_raw if pt_id.contains("pine") else (birch_raw if pt_id.contains("birch") else canopy_raw)
						var pt_x := side * rng.randf_range(edge_x + 4.0, edge_x + 16.0)
						var pt_s := rng.randf_range(1.1, 1.78)
						_put_prop(pt_id, slot, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * pt_s), Vector3(pt_x, -0.05, z + rng.randf_range(-5.5, 5.5))), _pick_palette_color(pt_raw, rng), snow_a)
						_put_prop("street/bush", slot, Transform3D(Basis.from_scale(Vector3.ONE * rng.randf_range(0.9, 1.35)), Vector3(side * rng.randf_range(edge_x + 2.5, edge_x + 6.5), -0.05, z + rng.randf_range(-4.5, 4.5))), _pick_palette_color(canopy_raw, rng), snow_a)
				elif side < 0.0:
					# Wide flat meadow verge (-12.5..-22.5) before the wheat field fence at -24.5; distant windbreak beyond field!
					if rng.randf() < 0.28:
						var vt_id: String = TREES[rng.randi() % TREES.size()]
						var vt_raw = pine_raw if vt_id.contains("pine") else (birch_raw if vt_id.contains("birch") else canopy_raw)
						var vt_s := rng.randf_range(0.95, 1.38)
						_put_prop(vt_id, slot, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * vt_s), Vector3(-rng.randf_range(14.5, 20.5), -0.05, z + rng.randf_range(-6.0, 6.0))), _pick_palette_color(vt_raw, rng), snow_a)
					if rng.randf() < 0.32:
						_put_prop("street/bush", slot, Transform3D(Basis.from_scale(Vector3.ONE * rng.randf_range(0.85, 1.25)), Vector3(-rng.randf_range(12.5, 21.5), -0.05, z + rng.randf_range(-5.0, 5.0))), _pick_palette_color(canopy_raw, rng), snow_a)
					if rng.randf() < 0.50:
						var wt_id: String = TREES[rng.randi() % TREES.size()]
						var wt_raw = pine_raw if wt_id.contains("pine") else (birch_raw if wt_id.contains("birch") else canopy_raw)
						var wt_s := rng.randf_range(1.2, 1.72)
						_put_prop(wt_id, slot, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * wt_s), Vector3(-rng.randf_range(118.0, 132.0), -0.05, z + rng.randf_range(-6.0, 6.0))), _pick_palette_color(wt_raw, rng), snow_a)
				elif not show_country_plot:
					# Left side between homestead plots: natural sparse roadside groves & bushes
					if rng.randf() < 0.72:
						var lt_id: String = TREES[rng.randi() % TREES.size()]
						var lt_raw = pine_raw if lt_id.contains("pine") else (birch_raw if lt_id.contains("birch") else canopy_raw)
						var lt_s := rng.randf_range(1.0, 1.62)
						_put_prop(lt_id, slot, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * lt_s), Vector3(rng.randf_range(edge_x + 4.5, edge_x + 22.0), -0.05, z + rng.randf_range(-6.0, 6.0))), _pick_palette_color(lt_raw, rng), snow_a)
					if rng.randf() < 0.45:
						_put_prop("street/bush", slot, Transform3D(Basis.from_scale(Vector3.ONE * rng.randf_range(0.85, 1.3)), Vector3(rng.randf_range(edge_x + 2.8, edge_x + 7.2), -0.05, z + rng.randf_range(-5.0, 5.0))), _pick_palette_color(canopy_raw, rng), snow_a)
				continue

			# Bridge left embankment: trees & skyline strictly ON solid granite embankment shore (x >= 30.8)!
			# On the final bridge chunk entering countryside, taper towers down into low homes & trees.
			if zone == "bridge" and not is_vice:
				var bt_id: String = TREES[rng.randi() % TREES.size()]
				var bt_s := rng.randf_range(0.9, 1.25)
				var bt_x := rng.randf_range(30.8, 34.2)
				_debug_bridge_min_x = minf(_debug_bridge_min_x, bt_x)
				_put_prop(bt_id, slot, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(bt_s, bt_s, bt_s)), Vector3(bt_x, -0.05, z)), _pick_palette_color(canopy_raw, rng), snow_a)
				if next_zone == "park" and row_i >= 1:
					var lh_id: String = HOMES[rng.randi() % HOMES.size()]
					var lh_x := rng.randf_range(39.0, 46.0)
					_put_prop(lh_id, slot, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(lh_x, -0.05, z + rng.randf_range(-2.5, 2.5))), Color(HOME_COLORS[rng.randi() % HOME_COLORS.size()]), snow_a)
				else:
					var b_tower: String = TOWERS[rng.randi() % TOWERS.size()]
					var tw_x := rng.randf_range(39.0, 48.5)
					_debug_bridge_min_x = minf(_debug_bridge_min_x, tw_x)
					_put_prop(b_tower, slot, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(tw_x, -0.05, z + rng.randf_range(-3.0, 3.0))), Color(BLOCK_COLORS[rng.randi() % BLOCK_COLORS.size()]), snow_a)
				_place_seasonal_props(slot, biome, 1.0, edge_x, z, rng, true, row_i, district)
				continue

			# Trees / bushes along boulevard (tropical palms in Vice City!)
			if is_vice:
				# Asymmetric Ocean Drive Miami Beach layout!
				var p_scale := rng.randf_range(0.95, 1.30)
				var p_yaw := (PI if side > 0.0 else 0.0) + rng.randf_range(-0.35, 0.35)
				var pb := Basis(Vector3.UP, p_yaw).scaled(Vector3(p_scale, p_scale, p_scale))
				_put_season_prop(_palm_multi, _palm_counts, PALM_PER_CHUNK, slot, Transform3D(pb, Vector3(side * (edge_x + rng.randf_range(1.4, 3.0)), -0.02, z + rng.randf_range(-2.2, 2.2))))
				if side < 0.0:
					# RIGHT (-X): Open Miami Beach sand + colorful lifeguard huts + close turquoise ocean!
					if rng.randf() < 0.42:
						var lg_cols := [Color("#2CE5D8"), Color("#FF6B9D"), Color("#FFD166")]
						_put_season_prop(_lifeguard_multi, _lifeguard_counts, LIFEGUARD_PER_CHUNK, slot, Transform3D(Basis(Vector3.UP, rng.randf_range(-0.18, 0.18)), Vector3(-16.2 + rng.randf_range(-0.8, 0.6), 0.0, z)), lg_cols[rng.randi() % lg_cols.size()])
				else:
					# LEFT (+X): Ocean Drive Art Deco pastel hotels + clean architectural roofline & corner neon trim!
					var vh_id: String = BLOCKS[rng.randi() % BLOCKS.size()]
					var vh_col := Color(VICE_COLORS[rng.randi() % VICE_COLORS.size()])
					var vh_x := edge_x + rng.randf_range(11.5, 14.0)
					_put_prop(vh_id, slot, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(vh_x, -0.05, z)), vh_col, snow_a)
					# Architectural Art Deco neon: strictly roofline cornice + outer vertical corners (NEVER crossing windows!)
					var neon_cols := [Color("#FF4FA3"), Color("#00F0E0"), Color("#FFD166")]
					var nc: Color = neon_cols[rng.randi() % neon_cols.size()]
					var nc_alt: Color = neon_cols[(rng.randi() + 1) % neon_cols.size()]
					var sz := _scenery.size_of(vh_id)
					var prop_meta: Dictionary = _scenery.index.get("props", {}).get(vh_id, {})
					var fp_arr: Array = prop_meta.get("footprint", [sz.x - 0.4, sz.y - 1.0, sz.z - 0.4])
					var fp_w := float(fp_arr[0]) # along world Z after -PI/2 rotation
					var fp_h := float(fp_arr[1]) # parapet cornice height
					var fp_d := float(fp_arr[2]) # depth along world X
					var roof_nx := vh_x - sz.z * 0.5 - 0.06
					var wall_nx := vh_x - fp_d * 0.5 - 0.06
					# Roofline cornice trim spanning cleanly across the top parapet edge
					_put_season_prop(_neon_sign_multi, _neon_sign_counts, NEON_PER_CHUNK, slot, Transform3D(Basis.from_scale(Vector3(1.0, 1.0, fp_w * 0.94)), Vector3(roof_nx, fp_h + 0.08, z)), nc)
					# Twin slim vertical Art Deco corner edge trims on blank masonry edges (zero window overlap!)
					var strip_h := maxf(2.0, fp_h - 0.8)
					var sy := strip_h / 0.22
					for cz_s: float in [-1.0, 1.0]:
						_put_season_prop(_neon_sign_multi, _neon_sign_counts, NEON_PER_CHUNK, slot, Transform3D(Basis.from_scale(Vector3(1.0, sy, 0.18)), Vector3(wall_nx, strip_h * 0.5 + 0.35, z + cz_s * (fp_w * 0.5 - 0.12))), nc_alt)
					# 2nd-row pastel Art Deco skyline
					var vt_id: String = TOWERS[rng.randi() % TOWERS.size()]
					_put_prop(vt_id, slot, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(edge_x + rng.randf_range(26.0, 36.0), -0.05, z + rng.randf_range(-4.0, 4.0))), Color(VICE_COLORS[rng.randi() % VICE_COLORS.size()]), snow_a)
				continue
			elif rng.randf() < 0.85:
				var tree_id: String = TREES[rng.randi() % TREES.size()]
				var t_raw = canopy_raw
				if tree_id.contains("birch"):
					t_raw = birch_raw
				elif tree_id.contains("pine"):
					t_raw = pine_raw
				var t_col := _pick_palette_color(t_raw, rng)
				var tx := side * (edge_x + rng.randf_range(2.2, 4.8))
				var ts := rng.randf_range(0.85, 1.32)
				var tb := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(ts, ts, ts))
				_put_prop(tree_id, slot, Transform3D(tb, Vector3(tx, -0.05, z + rng.randf_range(-4.0, 4.0))), t_col, snow_a)

			if not is_vice and rng.randf() < 0.55:
				var b_col := _pick_palette_color(canopy_raw, rng)
				var bx := side * (edge_x + rng.randf_range(1.4, 3.0))
				var bs := rng.randf_range(0.8, 1.25)
				_put_prop("street/bush", slot, Transform3D(Basis.from_scale(Vector3(bs, bs, bs)), Vector3(bx, -0.05, z + rng.randf_range(-6.0, 6.0))), b_col, snow_a)

			# Smooth transitions on city edges approaching bridge or leaving tunnel!
			if not is_vice and zone == "city" and next_zone == "bridge" and side < 0.0 and row_i >= 1:
				# Right river approach: open shoreline with trees/bushes only, no wall of towers!
				_place_seasonal_props(slot, biome, side, edge_x, z, rng, false, row_i, district)
				continue
			# Buildings by district
			var b_id := ""
			var b_col := Color.WHITE
			var b_dist := 14.0
			var city_edge_low := not is_vice and zone == "city" and ((prev_zone == "tunnel") or (next_zone == "bridge" and side < 0.0))
			if city_edge_low:
				b_id = HOMES[rng.randi() % HOMES.size()]
				b_col = Color(HOME_COLORS[rng.randi() % HOME_COLORS.size()])
				b_dist = 14.5
			else:
				match district:
					0: # Park + occasional kiosk
						if rng.randf() < 0.45:
							b_id = KIOSKS[rng.randi() % KIOSKS.size()]
							b_col = Color(HOME_COLORS[rng.randi() % HOME_COLORS.size()])
							b_dist = 7.5
						else:
							# Extra background trees
							var tid: String = TREES[rng.randi() % TREES.size()]
							var tcol := _pick_palette_color(canopy_raw, rng)
							var sc := rng.randf_range(1.0, 1.5)
							_put_prop(tid, slot, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc, sc)), Vector3(side * (edge_x + rng.randf_range(8.5, 16.0)), -0.05, z)), tcol, snow_a)
					1: # Residential homes
						b_id = HOMES[rng.randi() % HOMES.size()]
						b_col = Color(HOME_COLORS[rng.randi() % HOME_COLORS.size()])
						b_dist = 12.5
					2: # City blocks
						b_id = BLOCKS[rng.randi() % BLOCKS.size()]
						b_col = Color(BLOCK_COLORS[rng.randi() % BLOCK_COLORS.size()])
						b_dist = 15.0
					3: # Towers skyline
						b_id = TOWERS[rng.randi() % TOWERS.size()]
						b_col = Color(BLOCK_COLORS[rng.randi() % BLOCK_COLORS.size()])
						b_dist = 17.5

			if not is_vice and zone == "city" and next_zone == "bridge" and side > 0.0 and row_i >= 1:
				b_dist += 12.0 # Step left buildings smoothly back toward the bridge quay!

			if not b_id.is_empty():
				var bx := side * (edge_x + b_dist)
				var rot := PI * 0.5 if side < 0.0 else -PI * 0.5
				var final_col := Color(VICE_COLORS[rng.randi() % VICE_COLORS.size()]) if is_vice else b_col
				_put_prop(b_id, slot, Transform3D(Basis(Vector3.UP, rot), Vector3(bx, -0.05, z)), final_col, snow_a)

			# 2nd-row background city skyline so sides never look empty (skip right near tunnel exit/river bank!)
			if not city_edge_low:
				var bg_id: String = TOWERS[rng.randi() % TOWERS.size()] if rng.randf() < 0.45 else BLOCKS[rng.randi() % BLOCKS.size()]
				var bg_col := Color(VICE_COLORS[rng.randi() % VICE_COLORS.size()]) if is_vice else Color(BLOCK_COLORS[rng.randi() % BLOCK_COLORS.size()])
				var bg_dist := rng.randf_range(29.0, 42.0)
				if not is_vice and zone == "city" and next_zone == "bridge" and side > 0.0:
					bg_dist += 8.0
				var bg_rot := PI * 0.5 if side < 0.0 else -PI * 0.5
				_put_prop(bg_id, slot, Transform3D(Basis(Vector3.UP, bg_rot), Vector3(side * (edge_x + bg_dist), -0.05, z + rng.randf_range(-5.0, 5.0))), bg_col, snow_a)
			_place_seasonal_props(slot, biome, side, edge_x, z, rng, false, row_i, district)
		z += ROW_SPACING
		row_i += 1


func _place_seasonal_props(slot: int, biome: String, side: float, edge_x: float, z: float, rng: RandomNumberGenerator, on_bridge: bool, _row_i: int = 0, district: int = 0) -> void:
	var base_x := (31.5 if on_bridge else (edge_x + 2.0)) * side
	match biome:
		"summer":
			if not on_bridge:
				if rng.randf() < 0.28:
					var fs := rng.randf_range(0.88, 1.12)
					_put_season_prop(_summer_flower_multi, _summer_flower_counts, SUMMER_FLOWER_PER_CHUNK, slot, Transform3D(Basis(Vector3.UP, 0.0 if side > 0.0 else PI).scaled(Vector3(fs, fs, fs)), Vector3(side * (edge_x - 0.8), 0.14, z + rng.randf_range(-4.0, 4.0))))
				if district <= 1 and rng.randf() < 0.16:
					_put_season_prop(_summer_umbrella_multi, _summer_umbrella_counts, SUMMER_UMBRELLA_PER_CHUNK, slot, Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(side * (edge_x + 4.8), -0.05, z + rng.randf_range(-3.0, 3.0))))
		"autumn":
			if rng.randf() < (0.72 if on_bridge else 0.65):
				_put_season_prop(_autumn_pile_multi, _autumn_pile_counts, AUTUMN_PILE_PER_CHUNK, slot, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.95, 1.45)), Vector3(base_x, -0.02, z + rng.randf_range(-4.5, 4.5))))
			if not on_bridge and rng.randf() < 0.26:
				_put_season_prop(_autumn_bench_multi, _autumn_bench_counts, AUTUMN_BENCH_PER_CHUNK, slot, Transform3D(Basis(Vector3.UP, 0.0 if side > 0.0 else PI), Vector3(side * (edge_x + 0.35), 0.12, z + rng.randf_range(-3.5, 3.5))))
		"winter":
			if rng.randf() < 0.72:
				_put_season_prop(_winter_drift_multi, _winter_drift_counts, WINTER_DRIFT_PER_CHUNK, slot, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(1.0, 1.5)), Vector3(base_x, -0.04, z + rng.randf_range(-4.5, 4.5))))
			if on_bridge and rng.randf() < 0.65:
				# Snowdrifts / ice hummocks scattered onto the frozen river on the right side!
				_put_season_prop(_winter_drift_multi, _winter_drift_counts, WINTER_DRIFT_PER_CHUNK, slot, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(1.4, 2.2)), Vector3(-rng.randf_range(12.0, 48.0), -0.46, z + rng.randf_range(-5.0, 5.0))))
			if rng.randf() < 0.34:
				_put_season_prop(_winter_snowman_multi, _winter_snowman_counts, WINTER_SNOWMAN_PER_CHUNK, slot, Transform3D(Basis(Vector3.UP, 0.0 if side > 0.0 else PI), Vector3(side * (32.8 if on_bridge else (edge_x + 3.2)), -0.05, z + rng.randf_range(-3.5, 3.5))))
			if rng.randf() < 0.30:
				_put_season_prop(_winter_festive_multi, _winter_festive_counts, WINTER_FESTIVE_PER_CHUNK, slot, Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(side * (35.5 if on_bridge else (edge_x + 6.4)), -0.05, z + rng.randf_range(-3.0, 3.0))))


func biome_for(distance_m: float) -> String:
	if not _forced_biome.is_empty():
		return current_biome
	var index := floori(maxf(0.0, distance_m) / GameConfig.BIOME_DISTANCE)
	return GameConfig.BIOMES[index % GameConfig.BIOMES.size()]


func _zone_for(distance_m: float) -> String:
	if not _forced_zone.is_empty():
		return _forced_zone
	var index := floori(maxf(0.0, distance_m) / GameConfig.ZONE_DISTANCE)
	return GameConfig.ROAD_ZONES[index % GameConfig.ROAD_ZONES.size()]


func zone_at_z(distance_m: float) -> String:
	if current_biome == "vice_city":
		return "city"
	return _zone_for(distance_m)


# Choose the new position and climate together, so a restart never dresses
# the previous 600 m of road before immediately replacing those same slots.
func reset_for_run(forced_biome: String) -> void:
	_forced_biome = forced_biome
	current_zone = _zone_for(0.0)
	_place_ground(0.0)
	set_biome(forced_biome if not forced_biome.is_empty() else "summer", true)


func rebuild_around(player_z: float) -> void:
	_place_ground(player_z)
	_stream_chunks()


func _place_ground(player_z: float) -> void:
	_player_z = player_z
	ground_node.position.z = player_z + 210.0
	if _vice_ocean_node != null:
		_vice_ocean_node.position.z = player_z + 210.0
	weather_root.position.z = player_z


func update_for_player(player_z: float) -> void:
	_place_ground(player_z)
	var center := floori(player_z / CHUNK_LEN)
	if center != _last_center_chunk:
		_stream_chunks()
	elif not _next_chunk_prepared and player_z >= (center + 1) * CHUNK_LEN - 12.0:
		# Replace only the rearmost section, already over 100 m behind the car.
		# Dress the new section beyond the fog now, pack its MultiMeshes at the
		# boundary. The two expensive steps no longer share a driving frame.
		var incoming := center + GameConfig.CHUNKS_AHEAD + 1
		_populate_chunk(posmod(incoming, TOTAL_CHUNKS), incoming)
		_next_chunk_prepared = true


func _stream_chunks() -> void:
	var center := floori(_player_z / CHUNK_LEN)
	# With automatic seasons the biome belongs to the chunk, not the player.
	var biome_override := current_biome if not _forced_biome.is_empty() else ""
	var refresh := _placed_biome_override != biome_override or _placed_zone_override != _forced_zone
	if not refresh and center == _last_center_chunk and not _next_chunk_prepared:
		return
	_next_chunk_prepared = false
	_placed_biome_override = biome_override
	_placed_zone_override = _forced_zone
	_last_center_chunk = center
	var min_c := center - GameConfig.CHUNKS_BEHIND
	var max_c := center + GameConfig.CHUNKS_AHEAD
	for c in range(min_c, max_c + 1):
		var slot := posmod(c, TOTAL_CHUNKS)
		if refresh or chunk_slots[slot] != c:
			_populate_chunk(slot, c)
	_upload_props()


func set_biome(biome_id: String, instant: bool = false) -> void:
	if not GameConfig.BIOME_CONFIG.has(biome_id):
		biome_id = "summer"
	var changed := biome_id != current_biome
	current_biome = biome_id
	if (changed or instant) and _forced_weather.is_empty():
		current_weather = String(GameConfig.SEASON_WEATHERS.get(biome_id, ["clear"])[0])
		_weather_timer = randf_range(46.0, 66.0)
	if instant:
		_refresh_scenery()
	elif changed:
		biome_changed.emit(biome_id, String(GameConfig.BIOME_TITLES.get(biome_id, biome_id)))


func get_rain_intensity() -> float:
	if _showroom_mode or current_biome == "vice_city":
		return 0.0
	return clampf(_cur_rain, 0.0, 1.0)


func _refresh_scenery() -> void:
	_update_atmosphere(0.0, true)
	_update_weather(0.0)
	_stream_chunks()


func set_weather(weather_id: String, instant: bool = false) -> void:
	if not GameConfig.WEATHER_CONFIG.has(weather_id):
		return
	var changed := weather_id != current_weather
	current_weather = weather_id
	if instant:
		_update_atmosphere(0.0, true)
		_update_weather(0.0)
	if changed and not instant:
		weather_changed.emit(weather_id, String(GameConfig.WEATHER_CONFIG[weather_id].get("title_ru", weather_id)))


func set_forced_weather(weather_id: String) -> void:
	if weather_id.is_empty() and not _forced_weather.is_empty():
		set_weather(GameConfig.SEASON_WEATHERS.get(current_biome, ["clear"])[0], true)
		_weather_timer = randf_range(46.0, 66.0)
	elif not weather_id.is_empty():
		set_weather(weather_id, true)
	_forced_weather = weather_id


func set_forced_biome(biome_id: String) -> void:
	_forced_biome = biome_id
	if not biome_id.is_empty():
		set_biome(biome_id, true)


func set_zone(zone_id: String, instant: bool = false) -> void:
	if not (zone_id in GameConfig.ROAD_ZONES):
		zone_id = "city"
	var changed := zone_id != current_zone
	current_zone = zone_id
	if instant:
		_refresh_scenery()
	if changed and not instant and current_biome != "vice_city":
		zone_changed.emit(zone_id, String(GameConfig.ZONE_TITLES.get(zone_id, zone_id)))


func set_forced_zone(zone_id: String) -> void:
	if zone_id == _forced_zone:
		return
	_forced_zone = zone_id
	set_zone(_zone_for(_last_center_chunk * CHUNK_LEN), true)


func set_showroom_mode(active: bool) -> void:
	_showroom_mode = active
	if weather_root != null:
		weather_root.visible = not active
	if active:
		if ambient_root != null:
			ambient_root.hide()
		if environment != null:
			environment.fog_enabled = false
			environment.ambient_light_color = Color("#F5F8FD")
			environment.ambient_light_energy = 0.66
			environment.tonemap_exposure = 1.0
		if sun != null:
			sun.light_color = Color("#FFFFFF")
			sun.light_energy = 0.44
	else:
		if environment != null:
			environment.fog_enabled = true
		_apply_atmosphere()


func set_fog_debuff(active: bool) -> void:
	if active and not _storm_active:
		_lightning_timer = 0.45
	_storm_active = active


func trigger_lightning() -> void:
	_lightning_flash = 1.0


func get_lightning_flash() -> float:
	return 0.0 if _still else _lightning_flash


func project_headlights(mount: Node3D, power: float) -> void:
	# Project the dipped pattern from the moving lamp cluster. During a stunt,
	# only the real spotlights should hit objects that the car points at.
	if power < 0.01:
		scenery_mat.set_shader_parameter("beam_strength", 0.0)
		return
	var fwd := mount.global_basis.z.normalized()
	var focus := power * (1.0 - smoothstep(0.08, 0.34, absf(fwd.y))) * clampf(mount.global_basis.y.y, 0.0, 1.0)
	focus *= 1.0 - smoothstep(1.1, 2.8, mount.global_position.y)
	var pos := mount.global_position
	scenery_mat.set_shader_parameter("headlights", Vector4(pos.x, pos.z, fwd.x, fwd.z))
	scenery_mat.set_shader_parameter("beam_strength", focus)


func get_headlight_strength() -> float:
	if _storm_active:
		return 1.0
	if current_zone == "tunnel" and current_biome != "vice_city":
		return 0.72
	var base_h := float(GameConfig.BIOME_CONFIG.get(current_biome, {}).get("headlights", 0.0))
	if current_biome == "vice_city":
		return base_h
	var wc: Dictionary = GameConfig.WEATHER_CONFIG.get(current_weather, {})
	return maxf(base_h, float(wc.get("headlights_min", 0.0)))


func tick(delta: float, player_z: float, distance_m: float) -> void:
	if _showroom_mode:
		if ambient_root != null:
			ambient_root.visible = false
		return
	if ambient_root != null:
		ambient_root.visible = true
	update_for_player(player_z)

	# Auto-cycle architectural zones every 900m unless forced (or Vice City)
	if _forced_zone.is_empty() and current_biome != "vice_city":
		var target_zone := _zone_for(distance_m)
		if target_zone != current_zone:
			set_zone(target_zone, false)

	# Auto-cycle biome every 3800m unless forced
	if _forced_biome.is_empty():
		var target_biome := biome_for(distance_m)
		if target_biome != current_biome:
			set_biome(target_biome, false)

	# Decoupled weather cycling inside each long season
	if _forced_weather.is_empty() and current_biome != "vice_city" and GameConfig.SEASON_WEATHERS.has(current_biome):
		_weather_timer -= delta
		if _weather_timer <= 0.0:
			var wlist: Array = GameConfig.SEASON_WEATHERS[current_biome]
			if wlist.size() > 1:
				var cur_i := wlist.find(current_weather)
				var next_w := String(wlist[(cur_i + 1) % wlist.size()])
				set_weather(next_w, false)
			_weather_timer = randf_range(46.0, 66.0)

	_tick_ambient_life(delta, player_z)
	_update_atmosphere(delta)
	_update_weather(delta)


func _update_atmosphere(delta: float, instant := false) -> void:
	var cfg: Dictionary = GameConfig.BIOME_CONFIG.get(current_biome, GameConfig.BIOME_CONFIG.summer)
	var wc: Dictionary = GameConfig.WEATHER_CONFIG.get("clear" if current_biome == "vice_city" else current_weather, GameConfig.WEATHER_CONFIG.clear)
	var k := 1.0 if instant else 1.0 - exp(-delta * 0.38)
	var storm_k := 1.0 if instant else 1.0 - exp(-delta * 4.2)
	_night = lerpf(_night, float(current_biome == "neon_rain"), k)
	_cur_autumn = lerpf(_cur_autumn, float(current_biome == "autumn"), k)
	_dusk = lerpf(_dusk, float(current_weather == "golden_sunset" and current_biome != "vice_city"), k)
	_under_cover = lerpf(_under_cover, float(is_in_tunnel()), storm_k)
	_lightning_flash = maxf(0.0, _lightning_flash - delta * 3.8)
	if _storm_active:
		_lightning_timer -= delta
		if _lightning_timer <= 0.0:
			_lightning_flash = 1.0
			_lightning_timer = randf_range(1.4, 2.3)
			SoundFX.play_event("thunder")

	var wtint := float(wc.get("tint_amt", 0.0)) if current_biome != "vice_city" else 0.0
	var base_z: Color = cfg.zenith
	var base_h: Color = cfg.horizon
	var target_zenith: Color = Color("#1B2030") if _storm_active else base_z.lerp(wc.get("zenith_tint", Color.WHITE), wtint)
	var target_horizon: Color = Color("#3D4657") if _storm_active else base_h.lerp(wc.get("horizon_tint", Color.WHITE), wtint)
	var target_sun_col: Color = Color("#B8C6DC") if _storm_active else cfg.sun_color
	var target_sun_e: float = 0.24 if _storm_active else (float(cfg.sun_energy) * float(wc.get("sun_mult", 1.0)))
	var target_amb_col: Color = Color("#5A687E") if _storm_active else cfg.ambient_color
	var target_amb_e: float = 0.34 if _storm_active else float(cfg.ambient_energy)
	var target_fog_col: Color = Color("#485263") if _storm_active else (cfg.fog_color as Color).lerp(wc.get("horizon_tint", Color.WHITE), wtint * 0.75)
	var target_fog_begin := 14.0 if _storm_active else (float(cfg.get("fog_begin", 110.0)) * float(wc.get("fog_begin_mult", 1.0)))
	var target_fog_end := 54.0 if _storm_active else (float(cfg.get("fog_end", 280.0)) * float(wc.get("fog_end_mult", 1.0)))

	_cur_zenith = _cur_zenith.lerp(target_zenith, storm_k if _storm_active else k)
	_cur_horizon = _cur_horizon.lerp(target_horizon, storm_k if _storm_active else k)
	_cur_cloud = lerpf(_cur_cloud, 0.96 if _storm_active else clampf(float(cfg.cloud_coverage) + float(wc.get("cloud_add", 0.0)), 0.12, 0.96), storm_k if _storm_active else k)
	_cur_sun_col = _cur_sun_col.lerp(target_sun_col, storm_k if _storm_active else k)
	_cur_sun_energy = lerpf(_cur_sun_energy, target_sun_e, storm_k if _storm_active else k)
	_cur_amb_col = _cur_amb_col.lerp(target_amb_col, storm_k if _storm_active else k)
	_cur_amb_energy = lerpf(_cur_amb_energy, target_amb_e, storm_k if _storm_active else k)
	_cur_fog_col = _cur_fog_col.lerp(target_fog_col, storm_k if _storm_active else k)
	_cur_fog_begin = lerpf(_cur_fog_begin, target_fog_begin, storm_k)
	_cur_fog_end = lerpf(_cur_fog_end, target_fog_end, storm_k)
	_cur_snow = lerpf(_cur_snow, float(cfg.snow), k)
	_cur_glow = lerpf(_cur_glow, float(cfg.curb_glow), k)
	_cur_curb_col = _cur_curb_col.lerp(cfg.curb_color, k)
	_cur_exposure = lerpf(_cur_exposure, float(cfg.tonemap_exposure), k)
	_cur_vice = lerpf(_cur_vice, float(cfg.get("vice_sun", 0.0)), k)
	_cur_mid_sky = _cur_mid_sky.lerp(cfg.get("mid_sky", Color("#F05A98")), k)
	_cur_wetness = lerpf(_cur_wetness, 0.85 if _storm_active else float(wc.get("wetness", 0.0)), storm_k if _storm_active else k)
	_cur_rain = lerpf(_cur_rain, 1.35 if _storm_active else float(wc.get("rain", 0.0)), storm_k if _storm_active else k)
	_cur_snow_fx = lerpf(_cur_snow_fx, 0.0 if _storm_active else float(wc.get("snow", 0.0)), k)
	_cur_leaves_fx = lerpf(_cur_leaves_fx, 0.0 if _storm_active else float(wc.get("leaves", 0.0)), k)
	_apply_atmosphere(instant)



func _update_weather(delta: float) -> void:
	if rain_mesh == null:
		return
	var exposed := not is_in_tunnel()
	var rain_speed := 36.0 if _storm_active else lerpf(18.0, 28.0, minf(_cur_rain, 1.0))
	_fall += Vector3(rain_speed, 3.2 + _cur_snow_fx * 2.8, 2.9) * delta
	rain_mesh.visible = exposed and _cur_rain > 0.05
	snow_mesh.visible = exposed and _cur_snow_fx > 0.05
	leaf_mesh.visible = exposed and _cur_leaves_fx > 0.05
	if rain_mesh.visible:
		_set_precipitation(rain_mat, _fall.x, _cur_rain)
	if snow_mesh.visible:
		_set_precipitation(snow_mat, _fall.y, _cur_snow_fx)
	if leaf_mesh.visible:
		_set_precipitation(leaf_mat, _fall.z, _cur_leaves_fx)


func _set_precipitation(mat: ShaderMaterial, fall: float, amount: float) -> void:
	mat.set_shader_parameter("fall", fall)
	mat.set_shader_parameter("amount", amount * (0.42 if _still else 1.0))
	mat.set_shader_parameter("clock", _ambient_clock)


func _apply_atmosphere(instant: bool = false) -> void:
	if _showroom_mode:
		return
	var clk := 0.0 if _still else _ambient_clock
	if sky_mat != null:
		sky_mat.set_shader_parameter("clock", clk)
	if scenery_mat != null:
		scenery_mat.set_shader_parameter("clock", clk)
	if _bridge_water_mat != null and current_zone == "bridge":
		_bridge_water_mat.set_shader_parameter("clock", clk)
	var flash := 0.0 if _still else _lightning_flash
	var sig := "%s|%s|%.3f|%.3f|%.3f|%.3f|%.3f|%.3f|%.3f|%.2f|%.2f" % [
		current_biome, current_weather, _night, _dusk, _cur_snow, _cur_rain, _cur_vice, _under_cover, flash, _cur_fog_begin, _cur_fog_end
	]
	if not instant and sig == _atmo_last_sig:
		return
	_atmo_last_sig = sig
	var mat_k := 1.0 if instant else 0.14
	var lamps := maxf(_night, maxf(_dusk * 0.68, _cur_vice * 0.55))
	var sky_warmth := maxf(_dusk, _cur_vice * 0.6)
	var haze := _cur_fog_col.lerp(Color("#FFC48E"), _dusk * 0.70).lerp(Color("#45546E"), _under_cover)
	var direct := _cur_sun_col.lerp(Color("#FFAE6A"), sky_warmth).lerp(Color("#CFDCFA"), _under_cover)
	var fill := _cur_amb_col.lerp(Color("#C5BADF"), _dusk).lerp(Color("#B4C9DF"), _under_cover)
	if sky_mat != null:
		sky_mat.set_shader_parameter("zenith_color", _cur_zenith.lerp(Color.WHITE, flash * 0.45))
		sky_mat.set_shader_parameter("horizon_color", _cur_horizon.lerp(Color("#DDE9FF"), flash * 0.55))
		sky_mat.set_shader_parameter("mid_sky_color", _cur_mid_sky)
		sky_mat.set_shader_parameter("vice_sun", _cur_vice)
		sky_mat.set_shader_parameter("cloud_coverage", _cur_cloud)
		sky_mat.set_shader_parameter("twilight", _dusk)
		sky_mat.set_shader_parameter("night", _night)
		sky_mat.set_shader_parameter("overcast", clampf(_cur_rain + 0.42 * _cur_snow_fx, 0.0, 1.0))
		sky_mat.set_shader_parameter("clock", 0.0 if _still else _ambient_clock)
	if sun != null:
		sun.light_color = direct.lerp(Color.WHITE, flash * 0.8)
		sun.light_energy = (lerpf(_cur_sun_energy, 0.22, _under_cover) + flash * 1.1) * (1.0 if sun.shadow_enabled else Quality.NO_SHADOW_SUN)
	if environment != null:
		environment.ambient_light_color = fill.lerp(Color("#DCE8FF"), flash * 0.6)
		environment.ambient_light_energy = (lerpf(_cur_amb_energy, 0.58, _under_cover) + flash * 0.75) * (Quality.NO_SHADOW_AMBIENT if sun != null and not sun.shadow_enabled else 1.0)
		environment.fog_light_color = haze.lerp(Color("#DCE8FF"), flash * 0.55)
		environment.fog_depth_begin = _cur_fog_begin
		environment.fog_depth_end = _cur_fog_end
		environment.tonemap_exposure = _cur_exposure
	if scenery_mat != null:
		scenery_mat.set_shader_parameter("plain_snow", _cur_snow)
		scenery_mat.set_shader_parameter("vice_sand", _cur_vice)
		scenery_mat.set_shader_parameter("wetness", _cur_wetness * (1.0 - _under_cover))
		scenery_mat.set_shader_parameter("night", _night)
		scenery_mat.set_shader_parameter("lamps", lamps)
		scenery_mat.set_shader_parameter("twilight", _dusk)
		scenery_mat.set_shader_parameter("tunnel", _under_cover)
		scenery_mat.set_shader_parameter("sky_tint", haze)
		scenery_mat.set_shader_parameter("clock", 0.0 if _still else _ambient_clock)
	if _vice_ocean_node != null:
		_vice_ocean_node.visible = _cur_vice > 0.05
	if curb_glow_mat != null:
		curb_glow_mat.albedo_color = Color(_cur_curb_col.r, _cur_curb_col.g, _cur_curb_col.b, clampf(_cur_glow * 0.9, 0.0, 0.9))
		curb_glow_mat.emission = _cur_curb_col
		curb_glow_mat.emission_energy_multiplier = _cur_glow * 3.5
	if curb_glow_mat_alt != null:
		var alt_c: Color = GameConfig.BIOME_CONFIG.get(current_biome, {}).get("curb_color_alt", _cur_curb_col)
		curb_glow_mat_alt.albedo_color = Color(alt_c.r, alt_c.g, alt_c.b, clampf(_cur_glow * 0.9, 0.0, 0.9))
		curb_glow_mat_alt.emission = alt_c
		curb_glow_mat_alt.emission_energy_multiplier = _cur_glow * 3.5
	if _street_glow_mat != null:
		_lamp_glows.visible = lamps > 0.01
		_street_glow_mat.set_shader_parameter("intensity", lamps)
		_street_glow_mat.set_shader_parameter("mist", clampf(_cur_rain + _cur_snow_fx * 0.5, 0.0, 1.0))
	for i in curb_glow_nodes.size():
		curb_glow_nodes[i].visible = _cur_glow > 0.05 and not zone_tunnel_nodes[i].visible
	if ground_node != null and ground_node.material_override is StandardMaterial3D:
		var gm := ground_node.material_override as StandardMaterial3D
		var target_ground := Color("#466838")
		if current_biome == "autumn":
			target_ground = Color("#635933")
		elif current_biome == "winter":
			target_ground = Color("#9BA8B4")
		elif current_biome == "neon_rain":
			target_ground = Color("#181E34")
		elif current_biome == "vice_city":
			target_ground = Color("#C29A6B")
		gm.albedo_color = gm.albedo_color.lerp(target_ground, mat_k)
	if _bridge_embankment_mat != null:
		var target_em := Color("#466838")
		if current_biome == "autumn":
			target_em = Color("#8B6E3A")
		elif current_biome == "winter":
			target_em = Color("#DCE6F0")
		elif current_biome == "neon_rain":
			target_em = Color("#1D243C")
		_bridge_embankment_mat.albedo_color = _bridge_embankment_mat.albedo_color.lerp(target_em, mat_k)
	if _portal_hill_mat != null:
		var target_hill := Color("#4A743B")
		var target_rock := Color("#66707D")
		if current_biome == "autumn":
			target_hill = Color("#8B6E3A")
			target_rock = Color("#6A686E")
		elif current_biome == "winter":
			target_hill = Color("#DCE6F0")
			target_rock = Color("#8B98A8")
		elif current_biome == "neon_rain":
			target_hill = Color("#1F2A3E")
			target_rock = Color("#343E4F")
		_portal_hill_mat.set_shader_parameter("grass_col", target_hill)
		_portal_hill_mat.set_shader_parameter("rock_col", target_rock)
		_portal_hill_mat.set_shader_parameter("snow_amount", _cur_snow)
	if _country_field_mat != null:
		_country_field_mat.set_shader_parameter("snow_amount", _cur_snow)
		_country_field_mat.set_shader_parameter("autumn_amount", _cur_autumn)
		_country_field_mat.set_shader_parameter("night_amount", _night)
	if _portal_rock_mat != null:
		var target_rock := Color("#636D7A")
		if current_biome == "winter":
			target_rock = Color("#94A3B4")
		elif current_biome == "neon_rain":
			target_rock = Color("#2C3546")
		_portal_rock_mat.albedo_color = _portal_rock_mat.albedo_color.lerp(target_rock, mat_k)
	if _country_hill_mat != null:
		var target_ch := Color("#4A743B")
		if current_biome == "autumn":
			target_ch = Color("#8B7137")
		elif current_biome == "winter":
			target_ch = Color("#D7E3F0")
		elif current_biome == "neon_rain":
			target_ch = Color("#1A2338")
		_country_hill_mat.albedo_color = _country_hill_mat.albedo_color.lerp(target_ch, mat_k)
	if _bridge_train_win_mat != null:
		var win_glow := maxf(_night, _dusk * 0.75)
		_bridge_train_win_mat.albedo_color = Color("#182538").lerp(Color("#FFE8A6"), win_glow * 0.85)
		_bridge_train_win_mat.emission_enabled = win_glow > 0.05
		_bridge_train_win_mat.emission = Color("#FFD670")
		_bridge_train_win_mat.emission_energy_multiplier = win_glow * 2.1
	if _boat_cabin_mat != null:
		var cabin_glow := maxf(_night, maxf(_dusk * 0.8, _cur_vice * 0.55))
		_boat_cabin_mat.albedo_color = Color("#1C3A57").lerp(Color("#FFE6A8"), cabin_glow * 0.8)
		_boat_cabin_mat.emission_enabled = cabin_glow > 0.05
		_boat_cabin_mat.emission = Color("#FFD178")
		_boat_cabin_mat.emission_energy_multiplier = cabin_glow * 1.9
	if _turbine_beacon_mat != null:
		var tb_on := maxf(_night, maxf(_dusk * 0.8, _cur_snow * 0.85))
		_turbine_beacon_mat.emission_energy_multiplier = 0.25 + tb_on * 4.5
	if _bridge_water_mat != null:
		_bridge_water_mat.set_shader_parameter("ice_amount", _cur_snow)
		_bridge_water_mat.set_shader_parameter("autumn_amount", _cur_autumn)
		_bridge_water_mat.set_shader_parameter("night_amount", _night)
		_bridge_water_mat.set_shader_parameter("dusk_amount", _dusk)
		_bridge_water_mat.set_shader_parameter("clock", 0.0 if _still else _ambient_clock)
	if _bridge_rail_mat != null:
		var target_rail := Color("#F2F6FC")
		if current_biome == "autumn":
			target_rail = Color("#EAE4DC")
		elif current_biome == "winter":
			target_rail = Color("#EDF4FC")
		elif current_biome == "neon_rain":
			target_rail = Color("#7A8BA6")
		_bridge_rail_mat.albedo_color = _bridge_rail_mat.albedo_color.lerp(target_rail, mat_k)
	if _bridge_snow_mat != null:
		_bridge_snow_mat.albedo_color.a = clampf(_cur_snow * 0.96, 0.0, 0.96)
	if _bridge_accent_glow_mat != null:
		var glow_col := Color("#38A5FF")
		var glow_e := maxf(_night * 2.2, _dusk * 1.1)
		if current_biome == "autumn":
			glow_col = Color("#FFB04D")
		elif current_biome == "winter":
			glow_col = Color("#7CD8FF")
			glow_e = maxf(glow_e, 0.75)
		_bridge_accent_glow_mat.albedo_color = Color("#0574F8").lerp(glow_col, maxf(_night, _cur_snow * 0.6))
		_bridge_accent_glow_mat.emission = glow_col
		_bridge_accent_glow_mat.emission_energy_multiplier = glow_e
	if _bridge_lamp_glow_mat != null:
		_bridge_lamp_glow_mat.emission_energy_multiplier = 0.25 + lamps * 3.8 + _cur_snow * 0.65
	if _bridge_viaduct_mat != null:
		var target_via := Color("#CBD5E1")
		if current_biome == "winter":
			target_via = Color("#DDE6F0")
		elif current_biome == "neon_rain":
			target_via = Color("#5C6A82")
		_bridge_viaduct_mat.albedo_color = _bridge_viaduct_mat.albedo_color.lerp(target_via, mat_k)


# --- Living World Ambience (Regular World + Unique Vice City World) ---
func is_in_tunnel() -> bool:
	return current_zone == "tunnel" and current_biome != "vice_city"


func set_vice_chase_active(active: bool) -> void:
	_vice_chase_active = active
	if _vice_heli != null:
		_vice_heli.visible = current_biome == "vice_city" and _vice_chase_active


func set_vice_heli_target_x(x: float) -> void:
	_vice_heli_target_x = x


func get_vice_heli_nose_pos() -> Vector3:
	if _vice_heli_lamp != null and is_instance_valid(_vice_heli_lamp):
		return _vice_heli_lamp.global_position
	if _vice_heli != null and is_instance_valid(_vice_heli):
		return _vice_heli.global_position + Vector3(0.0, -0.95, 2.2)
	return Vector3(_vice_heli_target_x, 16.0, 32.0)


func _build_ambient_life() -> void:
	ambient_root = Node3D.new()
	ambient_root.name = "AmbientLife"
	add_child(ambient_root)

	var white_m := StandardMaterial3D.new(); white_m.albedo_color = Color("#F8FAFC"); white_m.roughness = 0.42
	var silver_m := StandardMaterial3D.new(); silver_m.albedo_color = Color("#CBD5E1"); silver_m.metallic = 0.45; silver_m.roughness = 0.35
	var blue_m := StandardMaterial3D.new(); blue_m.albedo_color = GameConfig.ACCENT; blue_m.roughness = 0.38
	var red_m := StandardMaterial3D.new(); red_m.albedo_color = GameConfig.RED; red_m.roughness = 0.40
	var dark_m := StandardMaterial3D.new(); dark_m.albedo_color = Color("#1B2536"); dark_m.roughness = 0.48
	var glass_m := StandardMaterial3D.new(); glass_m.albedo_color = Color("#2C5E8A"); glass_m.metallic = 0.55; glass_m.roughness = 0.16
	var brown_m := StandardMaterial3D.new(); brown_m.albedo_color = Color("#8D5B3C"); brown_m.roughness = 0.85

	# 1. Sky Airliner: tapered nose/tail, swept wings w/ winglets, 2 turbofan engines, nav lights & soft contrails
	_sky_plane = Node3D.new(); _sky_plane.name = "SkyAirliner"
	var fus := MeshInstance3D.new(); var fm := CylinderMesh.new(); fm.top_radius = 0.68; fm.bottom_radius = 0.68; fm.height = 9.5; fm.radial_segments = 12
	fus.mesh = fm; fus.material_override = white_m; fus.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	_sky_plane.add_child(fus)
	var nose := MeshInstance3D.new(); var nm := CylinderMesh.new(); nm.top_radius = 0.08; nm.bottom_radius = 0.68; nm.height = 2.6; nm.radial_segments = 12
	nose.mesh = nm; nose.material_override = white_m; nose.rotation_degrees = Vector3(0.0, 0.0, -90.0); nose.position = Vector3(6.05, 0.0, 0.0)
	_sky_plane.add_child(nose)
	var tail_cone := MeshInstance3D.new(); var tcm := CylinderMesh.new(); tcm.top_radius = 0.18; tcm.bottom_radius = 0.68; tcm.height = 3.2; tcm.radial_segments = 12
	tail_cone.mesh = tcm; tail_cone.material_override = white_m; tail_cone.rotation_degrees = Vector3(0.0, 0.0, 90.0); tail_cone.position = Vector3(-6.35, 0.15, 0.0)
	_sky_plane.add_child(tail_cone)
	var p_win := MeshInstance3D.new(); var pwm := BoxMesh.new(); pwm.size = Vector3(7.6, 0.24, 1.40)
	p_win.mesh = pwm; p_win.material_override = dark_m; p_win.position = Vector3(0.8, 0.22, 0.0)
	_sky_plane.add_child(p_win)
	# Swept-back left & right wings + winglets + engine nacelles
	var sw_m := BoxMesh.new(); sw_m.size = Vector3(2.4, 0.22, 7.6)
	var wl_m := BoxMesh.new(); wl_m.size = Vector3(1.1, 1.25, 0.16)
	var eng_m := CylinderMesh.new(); eng_m.top_radius = 0.42; eng_m.bottom_radius = 0.46; eng_m.height = 2.1; eng_m.radial_segments = 10
	for side_z: float in [-1.0, 1.0]:
		var sw := MeshInstance3D.new(); sw.mesh = sw_m; sw.material_override = white_m
		sw.position = Vector3(-0.3, -0.15, side_z * 4.2); sw.rotation_degrees.y = side_z * -22.0
		_sky_plane.add_child(sw)
		var wl := MeshInstance3D.new(); wl.mesh = wl_m; wl.material_override = blue_m
		wl.position = Vector3(-1.85, 0.48, side_z * 7.6); wl.rotation_degrees.x = side_z * 14.0
		_sky_plane.add_child(wl)
		var eng := MeshInstance3D.new(); eng.mesh = eng_m; eng.material_override = silver_m
		eng.rotation_degrees.z = 90.0; eng.position = Vector3(0.35, -0.58, side_z * 2.95)
		_sky_plane.add_child(eng)
		var nav := MeshInstance3D.new(); var navm := _small_sphere(0.24)
		var nmat := StandardMaterial3D.new(); var nc := Color("#2BC280") if side_z > 0.0 else Color("#ED4621")
		nmat.albedo_color = nc; nmat.emission_enabled = true; nmat.emission = nc; nmat.emission_energy_multiplier = 4.0; nmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		nav.mesh = navm; nav.material_override = nmat; nav.position = Vector3(-1.95, 0.1, side_z * 7.65)
		_sky_plane.add_child(nav)
	# Swept tail fin + horizontal stabilizer
	var vfin := MeshInstance3D.new(); var vfm := BoxMesh.new(); vfm.size = Vector3(2.4, 2.9, 0.26)
	vfin.mesh = vfm; vfin.material_override = blue_m; vfin.position = Vector3(-6.4, 1.65, 0.0); vfin.rotation_degrees.z = 26.0
	_sky_plane.add_child(vfin)
	var hstab := MeshInstance3D.new(); var hsm := BoxMesh.new(); hsm.size = Vector3(1.4, 0.18, 4.8)
	hstab.mesh = hsm; hstab.material_override = white_m; hstab.position = Vector3(-6.6, 0.45, 0.0)
	_sky_plane.add_child(hstab)
	var trail_mat := StandardMaterial3D.new(); trail_mat.albedo_color = Color(1.0, 1.0, 1.0, 0.30); trail_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; trail_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var trail_m := BoxMesh.new(); trail_m.size = Vector3(44.0, 0.16, 0.36)
	for tz: float in [-2.95, 2.95]:
		var tr := MeshInstance3D.new(); tr.mesh = trail_m; tr.material_override = trail_mat; tr.position = Vector3(-23.0, -0.55, tz)
		_sky_plane.add_child(tr)
	_sky_plane.scale = Vector3(1.18, 1.18, 1.18)
	_batch_structure(_sky_plane)
	ambient_root.add_child(_sky_plane)

	# Shared CW-outward quad helper guaranteeing zero backface-culled/inside-out faces!
	var emit_quad_cw := func(st_q: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, out_hint: Vector3):
		var n := (c - a).cross(b - a)
		if n.dot(out_hint) < 0.0:
			st_q.add_vertex(a); st_q.add_vertex(d); st_q.add_vertex(c)
			st_q.add_vertex(a); st_q.add_vertex(c); st_q.add_vertex(b)
		else:
			st_q.add_vertex(a); st_q.add_vertex(b); st_q.add_vertex(c)
			st_q.add_vertex(a); st_q.add_vertex(c); st_q.add_vertex(d)

	# Helper: solid watertight tapered V-hull boat mesh facing +Z with outward CW winding on ALL faces!
	var build_v_hull := func(half_w: float, depth: float, freeboard: float, length: float, hull_mat: Material, deck_mat: Material, stripe_mat: Material = null) -> Node3D:
		var root_b := Node3D.new()
		var st_h := SurfaceTool.new(); st_h.begin(Mesh.PRIMITIVE_TRIANGLES)
		var st_d := SurfaceTool.new(); st_d.begin(Mesh.PRIMITIVE_TRIANGLES)
		var st_s := SurfaceTool.new(); st_s.begin(Mesh.PRIMITIVE_TRIANGLES)
		var stations := [
			[-0.50, 0.80, 0.62, 0.00],
			[-0.22, 1.00, 0.78, -0.04],
			[0.10, 1.00, 0.76, -0.04],
			[0.34, 0.68, 0.42, 0.08],
			[0.54, 0.04, 0.02, 0.28],
		]
		var rings: Array = []
		for s: Array in stations:
			var zs := float(s[0]) * length
			var wt := half_w * float(s[1])
			var wb := half_w * float(s[2])
			var ys := float(s[3])
			rings.append([
				Vector3(-wt, freeboard + ys, zs),
				Vector3(-wb, -depth, zs),
				Vector3(0.0, -depth - 0.18, zs),
				Vector3(wb, -depth, zs),
				Vector3(wt, freeboard + ys, zs),
			])
		for ri in rings.size() - 1:
			var r0: Array = rings[ri]
			var r1: Array = rings[ri + 1]
			var hints := [Vector3(-1.0, 0.15, 0.0), Vector3(-0.35, -1.0, 0.0), Vector3(0.35, -1.0, 0.0), Vector3(1.0, 0.15, 0.0)]
			for k in 4:
				emit_quad_cw.call(st_h, r0[k], r0[k + 1], r1[k + 1], r1[k], hints[k])
			# Flush hull accent stripe wrapping seamlessly along the port & starboard sheer line!
			if stripe_mat != null:
				var y_top0: float = (r0[0] as Vector3).y; var y_top1: float = (r1[0] as Vector3).y
				for side_i: Array in [[0, 1, -1.0], [4, 3, 1.0]]:
					var idx_t: int = side_i[0]; var idx_b: int = side_i[1]; var sx: float = side_i[2]
					var p0t := (r0[idx_t] as Vector3).lerp(r0[idx_b] as Vector3, 0.14) + Vector3(sx * 0.03, 0.0, 0.0)
					var p0b := (r0[idx_t] as Vector3).lerp(r0[idx_b] as Vector3, 0.36) + Vector3(sx * 0.03, 0.0, 0.0)
					var p1t := (r1[idx_t] as Vector3).lerp(r1[idx_b] as Vector3, 0.14) + Vector3(sx * 0.03, 0.0, 0.0)
					var p1b := (r1[idx_t] as Vector3).lerp(r1[idx_b] as Vector3, 0.36) + Vector3(sx * 0.03, 0.0, 0.0)
					emit_quad_cw.call(st_s, p0b, p0t, p1t, p1b, Vector3(sx, 0.1, 0.0))
					var _unused := y_top0 + y_top1
			# Watertight deck cap facing UP (+Y)
			emit_quad_cw.call(st_d, r0[0], r0[4], r1[4], r1[0], Vector3(0.0, 1.0, 0.0))
		# Watertight transom stern facing AFT (-Z)
		var t0: Array = rings[0]
		emit_quad_cw.call(st_h, t0[0], t0[1], t0[2], t0[3], Vector3(0.0, 0.0, -1.0))
		emit_quad_cw.call(st_h, t0[0], t0[3], t0[4], t0[4], Vector3(0.0, 0.0, -1.0))
		# Close pointed bow stem
		var tb: Array = rings[-1]
		emit_quad_cw.call(st_h, tb[0], tb[1], tb[2], tb[3], Vector3(0.0, 0.0, 1.0))
		emit_quad_cw.call(st_h, tb[0], tb[3], tb[4], tb[4], Vector3(0.0, 0.0, 1.0))
		st_h.generate_normals(); st_d.generate_normals()
		var hm := MeshInstance3D.new(); hm.mesh = st_h.commit(); hm.material_override = hull_mat; root_b.add_child(hm)
		var dm := MeshInstance3D.new(); dm.mesh = st_d.commit(); dm.material_override = deck_mat; root_b.add_child(dm)
		if stripe_mat != null:
			st_s.generate_normals()
			var sm_i := MeshInstance3D.new(); sm_i.mesh = st_s.commit(); sm_i.material_override = stripe_mat; root_b.add_child(sm_i)
		return root_b

	# Helper: gently billowed curved TRIANGULAR sail (mainsail or jib) with proper 3D curve (no rectangular billboards!)
	var build_curved_sail := func(foot_z0: float, foot_z1: float, foot_y: float, head_y: float, head_z: float, camber_x: float, mat: Material) -> MeshInstance3D:
		var st_s := SurfaceTool.new(); st_s.begin(Mesh.PRIMITIVE_TRIANGLES)
		var nu := 6
		var nv := 6
		for iv in nv:
			var v0 := float(iv) / float(nv)
			var v1 := float(iv + 1) / float(nv)
			for iu in nu:
				var u0 := float(iu) / float(nu)
				var u1 := float(iu + 1) / float(nu)
				var sample_pt := func(u: float, v: float) -> Vector3:
					var z_le := lerpf(foot_z0, head_z, v)
					var z_te := lerpf(foot_z1, head_z, v)
					var y := lerpf(foot_y, head_y, v)
					var z := lerpf(z_le, z_te, u)
					var billow := camber_x * sin(u * PI) * (1.0 - v * 0.72)
					return Vector3(billow, y, z)
				var p00: Vector3 = sample_pt.call(u0, v0)
				var p10: Vector3 = sample_pt.call(u1, v0)
				var p11: Vector3 = sample_pt.call(u1, v1)
				var p01: Vector3 = sample_pt.call(u0, v1)
				st_s.add_vertex(p00); st_s.add_vertex(p10); st_s.add_vertex(p11)
				st_s.add_vertex(p00); st_s.add_vertex(p11); st_s.add_vertex(p01)
		st_s.generate_normals()
		var sm := MeshInstance3D.new(); sm.mesh = st_s.commit(); sm.material_override = mat
		return sm

	# 2. Bridge Express Train: streamlined dual-cab bullet train, flush tinted windows, bogies, catenary pantograph!
	_bridge_train = Node3D.new(); _bridge_train.name = "BridgeExpressTrain"
	_bridge_train_win_mat = StandardMaterial3D.new()
	_bridge_train_win_mat.albedo_color = Color("#182538")
	_bridge_train_win_mat.roughness = 0.16
	_bridge_train_win_mat.metallic = 0.45
	var bogie_m := BoxMesh.new(); bogie_m.size = Vector3(2.35, 0.52, 2.55)
	var car_m := BoxMesh.new(); car_m.size = Vector3(2.96, 2.65, 13.8)
	var skirt_m := BoxMesh.new(); skirt_m.size = Vector3(3.04, 0.72, 13.7)
	var roof_crown_m := BoxMesh.new(); roof_crown_m.size = Vector3(2.42, 0.52, 13.6)
	var ac_m := BoxMesh.new(); ac_m.size = Vector3(1.65, 0.34, 2.8)
	var stripe_m := BoxMesh.new(); stripe_m.size = Vector3(3.00, 0.24, 13.82)
	var win_ribbon_m := BoxMesh.new(); win_ribbon_m.size = Vector3(2.99, 0.84, 12.2)
	var pillar_m := BoxMesh.new(); pillar_m.size = Vector3(3.01, 0.86, 0.34)
	var coupler_m := BoxMesh.new(); coupler_m.size = Vector3(2.42, 2.45, 1.4)
	var hl_mat := StandardMaterial3D.new(); hl_mat.albedo_color = Color("#FFFFFF"); hl_mat.emission_enabled = true; hl_mat.emission = Color("#FFF4C2"); hl_mat.emission_energy_multiplier = 4.2; hl_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var tl_mat := StandardMaterial3D.new(); tl_mat.albedo_color = Color("#FF3B30"); tl_mat.emission_enabled = true; tl_mat.emission = Color("#FF2A20"); tl_mat.emission_energy_multiplier = 3.6; tl_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for ci in 4:
		var zc := -float(ci) * 15.1
		var skirt := MeshInstance3D.new(); skirt.mesh = skirt_m; skirt.material_override = dark_m; skirt.position = Vector3(0.0, 0.72, zc); _bridge_train.add_child(skirt)
		var body := MeshInstance3D.new(); body.mesh = car_m; body.material_override = white_m; body.position = Vector3(0.0, 2.25, zc); _bridge_train.add_child(body)
		var rcrown := MeshInstance3D.new(); rcrown.mesh = roof_crown_m; rcrown.material_override = silver_m; rcrown.position = Vector3(0.0, 3.74, zc); _bridge_train.add_child(rcrown)
		var stp := MeshInstance3D.new(); stp.mesh = stripe_m; stp.material_override = red_m; stp.position = Vector3(0.0, 1.42, zc); _bridge_train.add_child(stp)
		var stp_b := MeshInstance3D.new(); stp_b.mesh = stripe_m; stp_b.material_override = blue_m; stp_b.position = Vector3(0.0, 1.18, zc); _bridge_train.add_child(stp_b)
		# Sleek continuous flush tinted window band + narrow vertical mullions (zero protruding yellow cubes!)
		var wr := MeshInstance3D.new(); wr.mesh = win_ribbon_m; wr.material_override = _bridge_train_win_mat; wr.position = Vector3(0.0, 2.48, zc); _bridge_train.add_child(wr)
		for mk in 5:
			var pm := MeshInstance3D.new(); pm.mesh = pillar_m; pm.material_override = white_m; pm.position = Vector3(0.0, 2.48, zc + lerpf(-4.2, 4.2, float(mk) / 4.0)); _bridge_train.add_child(pm)
		# Bogie wheel trucks resting right on rail top (local y = 0.0)
		for bz_off: float in [-4.5, 4.5]:
			var bg := MeshInstance3D.new(); bg.mesh = bogie_m; bg.material_override = dark_m; bg.position = Vector3(0.0, 0.26, zc + bz_off); _bridge_train.add_child(bg)
		# Roof AC units
		for az_off: float in [-3.4, 3.4]:
			var ac := MeshInstance3D.new(); ac.mesh = ac_m; ac.material_override = white_m; ac.position = Vector3(0.0, 4.06, zc + az_off); _bridge_train.add_child(ac)
		if ci < 3:
			var cpl := MeshInstance3D.new(); cpl.mesh = coupler_m; cpl.material_override = dark_m; cpl.position = Vector3(0.0, 2.15, zc - 7.55); _bridge_train.add_child(cpl)
	# Streamlined seamless bullet nose cabs on BOTH ends (front -Z, tail +Z) with exact cross-section match!
	var emit_quad := func(st_q: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, out_hint: Vector3):
		var n := (c - a).cross(b - a)
		if n.dot(out_hint) < 0.0:
			st_q.add_vertex(a); st_q.add_vertex(d); st_q.add_vertex(c)
			st_q.add_vertex(a); st_q.add_vertex(c); st_q.add_vertex(b)
		else:
			st_q.add_vertex(a); st_q.add_vertex(b); st_q.add_vertex(c)
			st_q.add_vertex(a); st_q.add_vertex(c); st_q.add_vertex(d)
	var build_bullet_cab := func(z_base: float, dir_z: float, is_front: bool):
		# Cross-section matches car_m (hw=1.48, y=0.92..3.575), skirt_m (hw=1.52, y=0.36..1.08), roof_crown_m (hw=1.21, y=3.575..4.00)
		# Stations: [z_dist, body_hw, skirt_hw, skirt_yb, body_yb, body_yt, roof_yt]
		var stns := [
			[0.00, 1.48, 1.52, 0.36, 1.08, 3.575, 4.00],
			[0.95, 1.46, 1.50, 0.40, 1.08, 3.52, 3.90],
			[2.05, 1.38, 1.42, 0.48, 1.08, 3.16, 3.38],
			[3.25, 1.20, 1.24, 0.58, 1.08, 2.38, 2.52],
			[4.30, 0.94, 0.98, 0.66, 1.08, 1.72, 1.80],
			[5.05, 0.58, 0.62, 0.72, 1.08, 1.38, 1.42],
		]
		var st_sk := SurfaceTool.new(); st_sk.begin(Mesh.PRIMITIVE_TRIANGLES)
		var st_bd := SurfaceTool.new(); st_bd.begin(Mesh.PRIMITIVE_TRIANGLES)
		var st_rf := SurfaceTool.new(); st_rf.begin(Mesh.PRIMITIVE_TRIANGLES)
		var st_sr := SurfaceTool.new(); st_sr.begin(Mesh.PRIMITIVE_TRIANGLES)
		var st_sb := SurfaceTool.new(); st_sb.begin(Mesh.PRIMITIVE_TRIANGLES)
		var st_sw := SurfaceTool.new(); st_sw.begin(Mesh.PRIMITIVE_TRIANGLES)
		var st_ws := SurfaceTool.new(); st_ws.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in stns.size() - 1:
			var a: Array = stns[i]; var b: Array = stns[i + 1]
			var za := z_base + dir_z * float(a[0]); var zb := z_base + dir_z * float(b[0])
			var ahw := float(a[1]); var bhw := float(b[1])
			var asw := float(a[2]); var bsw := float(b[2])
			var asyb := float(a[3]); var bsyb := float(b[3])
			var ayb := float(a[4]); var byb := float(b[4])
			var ayt := float(a[5]); var byt := float(b[5])
			var art := float(a[6]); var brt := float(b[6])
			var arhw := ahw * 0.82; var brhw := bhw * 0.82
			for sx: float in [-1.0, 1.0]:
				var side_n := Vector3(sx, 0.0, 0.0)
				# Continuous tapered dark lower skirt
				emit_quad.call(st_sk, Vector3(sx * asw, asyb, za), Vector3(sx * asw, ayb, za), Vector3(sx * bsw, byb, zb), Vector3(sx * bsw, bsyb, zb), side_n)
				# Tapered white main side body panel (crisp vertical normal matching car_m!)
				emit_quad.call(st_bd, Vector3(sx * ahw, ayb, za), Vector3(sx * ahw, ayt, za), Vector3(sx * bhw, byt, zb), Vector3(sx * bhw, byb, zb), side_n)
				# Sloped silver roof shoulder fairing
				emit_quad.call(st_rf, Vector3(sx * ahw, ayt, za), Vector3(sx * arhw, art, za), Vector3(sx * brhw, brt, zb), Vector3(sx * bhw, byt, zb), Vector3(sx * 0.7, 0.7, 0.0))
				# Flush tapered red & blue livery stripes matching car_m (y=1.18..1.42)
				emit_quad.call(st_sb, Vector3(sx * (ahw + 0.02), 1.08, za), Vector3(sx * (ahw + 0.02), 1.30, za), Vector3(sx * (bhw + 0.02), 1.30, zb), Vector3(sx * (bhw + 0.02), 1.08, zb), side_n)
				emit_quad.call(st_sr, Vector3(sx * (ahw + 0.02), 1.30, za), Vector3(sx * (ahw + 0.02), 1.54, za), Vector3(sx * (bhw + 0.02), 1.54, zb), Vector3(sx * (bhw + 0.02), 1.30, zb), side_n)
				# Flush cab side window on segment 0..1
				if i == 0:
					var w_za := lerpf(za, zb, 0.25); var w_zb := lerpf(za, zb, 0.96)
					var w_ha := lerpf(ahw, bhw, 0.25) + 0.025; var w_hb := lerpf(ahw, bhw, 0.96) + 0.025
					emit_quad.call(st_sw, Vector3(sx * w_ha, 2.06, w_za), Vector3(sx * w_ha, 2.90, w_za), Vector3(sx * w_hb, 2.90, w_zb), Vector3(sx * w_hb, 2.06, w_zb), side_n)
			# Roof / nose hood center deck
			emit_quad.call(st_rf, Vector3(-arhw, art, za), Vector3(arhw, art, za), Vector3(brhw, brt, zb), Vector3(-brhw, brt, zb), Vector3(0.0, 1.0, dir_z * 0.3))
			# Bottom skirt closure
			emit_quad.call(st_sk, Vector3(-asw, asyb, za), Vector3(asw, asyb, za), Vector3(bsw, bsyb, zb), Vector3(-bsw, bsyb, zb), Vector3(0.0, -1.0, 0.0))
			# Panoramic wraparound windshield flush on sloped front hood (segments 1 & 2)
			if i == 1 or i == 2:
				var n_off := Vector3(0.0, 0.055, dir_z * 0.035)
				emit_quad.call(st_ws, Vector3(-arhw * 0.90, art, za) + n_off, Vector3(arhw * 0.90, art, za) + n_off, Vector3(brhw * 0.90, brt, zb) + n_off, Vector3(-brhw * 0.90, brt, zb) + n_off, Vector3(0.0, 0.7, dir_z * 0.7))
		# Close streamlined nose cap smoothly
		var tp: Array = stns[-1]; var tz := z_base + dir_z * float(tp[0])
		var thw := float(tp[1]); var tsw := float(tp[2]); var tsyb := float(tp[3]); var tyb := float(tp[4]); var tyt := float(tp[5]); var trhw := thw * 0.82; var trt := float(tp[6])
		var cap_n := Vector3(0.0, 0.0, dir_z)
		emit_quad.call(st_sk, Vector3(-tsw, tsyb, tz), Vector3(tsw, tsyb, tz), Vector3(tsw, tyb, tz), Vector3(-tsw, tyb, tz), cap_n)
		emit_quad.call(st_bd, Vector3(-thw, tyb, tz), Vector3(thw, tyb, tz), Vector3(thw, tyt, tz), Vector3(-thw, tyt, tz), cap_n)
		emit_quad.call(st_rf, Vector3(-thw, tyt, tz), Vector3(thw, tyt, tz), Vector3(trhw, trt, tz), Vector3(-trhw, trt, tz), cap_n)
		for pair: Array in [[st_sk, dark_m], [st_bd, white_m], [st_rf, silver_m], [st_sr, red_m], [st_sb, blue_m], [st_sw, _bridge_train_win_mat]]:
			var s_tool: SurfaceTool = pair[0]
			s_tool.generate_normals()
			var mi_c := MeshInstance3D.new(); mi_c.mesh = s_tool.commit(); mi_c.material_override = pair[1]
			_bridge_train.add_child(mi_c)
		st_ws.generate_normals()
		var ws_mat := glass_m.duplicate() as StandardMaterial3D
		ws_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		var ws := MeshInstance3D.new(); ws.mesh = st_ws.commit(); ws.material_override = ws_mat
		_bridge_train.add_child(ws)
		# Recessed twin headlights (front) or red taillights (rear) cleanly inside nose fairing
		var l_m := BoxMesh.new(); l_m.size = Vector3(0.32, 0.16, 0.14)
		for lx: float in [-0.36, 0.36]:
			var lamp_mi := MeshInstance3D.new(); lamp_mi.mesh = l_m; lamp_mi.material_override = hl_mat if is_front else tl_mat
			lamp_mi.position = Vector3(lx, 1.24, z_base + dir_z * 5.04)
			_bridge_train.add_child(lamp_mi)
		# Under-cab bogie wheel truck resting right on rail top
		var c_bg := MeshInstance3D.new(); c_bg.mesh = bogie_m; c_bg.material_override = dark_m
		c_bg.position = Vector3(0.0, 0.26, z_base + dir_z * 1.15)
		_bridge_train.add_child(c_bg)
	build_bullet_cab.call(-45.3 - 6.9, -1.0, true)
	build_bullet_cab.call(6.9, 1.0, false)
	# Articulated diamond pantograph on car 2 reaching EXACTLY up to the overhead catenary wire (world y=6.95 => local y=5.45)!
	var pant_z := -15.1
	var pant_bar_m := BoxMesh.new(); pant_bar_m.size = Vector3(0.10, 0.88, 0.10)
	for side_p: float in [-0.55, 0.55]:
		var lo := MeshInstance3D.new(); lo.mesh = pant_bar_m; lo.material_override = dark_m
		lo.position = Vector3(side_p, 4.35, pant_z + 0.22); lo.rotation_degrees.x = -34.0; _bridge_train.add_child(lo)
		var hi := MeshInstance3D.new(); hi.mesh = pant_bar_m; hi.material_override = dark_m
		hi.position = Vector3(side_p, 5.05, pant_z + 0.08); hi.rotation_degrees.x = 34.0; _bridge_train.add_child(hi)
	var pant_head := MeshInstance3D.new(); var phm := BoxMesh.new(); phm.size = Vector3(1.85, 0.10, 0.28)
	pant_head.mesh = phm; pant_head.material_override = dark_m; pant_head.position = Vector3(0.0, 5.44, pant_z); _bridge_train.add_child(pant_head)
	_batch_structure(_bridge_train)
	ambient_root.add_child(_bridge_train)

	# 3. River Vessels (sculpted for 3/4 player view from the bridge: 2 sleek motor cruisers + 1 curved-sail sailboat!)
	_boat_cabin_mat = StandardMaterial3D.new()
	_boat_cabin_mat.albedo_color = Color("#1C3A57")
	_boat_cabin_mat.roughness = 0.18
	_boat_cabin_mat.metallic = 0.48
	var teak_m := StandardMaterial3D.new(); teak_m.albedo_color = Color("#B8895A"); teak_m.roughness = 0.72
	var navy_m := StandardMaterial3D.new(); navy_m.albedo_color = Color("#183254"); navy_m.roughness = 0.42
	var emerald_m := StandardMaterial3D.new(); emerald_m.albedo_color = Color("#1A6B66"); emerald_m.roughness = 0.42
	var sail_white := StandardMaterial3D.new(); sail_white.albedo_color = Color("#F8FAFC"); sail_white.roughness = 0.62; sail_white.cull_mode = BaseMaterial3D.CULL_DISABLED
	var sail_blue := StandardMaterial3D.new(); sail_blue.albedo_color = Color("#2C7CE0"); sail_blue.roughness = 0.62; sail_blue.cull_mode = BaseMaterial3D.CULL_DISABLED
	var wake_mat := StandardMaterial3D.new(); wake_mat.albedo_color = Color(1.0, 1.0, 1.0, 0.44); wake_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; wake_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var add_v_wake := func(parent_b: Node3D, stern_z: float, len_w: float, spread: float):
		var wk_m := PlaneMesh.new(); wk_m.size = Vector2(0.85, len_w)
		for ws: float in [-1.0, 1.0]:
			var wk := MeshInstance3D.new(); wk.mesh = wk_m; wk.material_override = wake_mat
			wk.position = Vector3(ws * spread, 0.06, stern_z - len_w * 0.46)
			wk.rotation_degrees.y = ws * -11.5
			parent_b.add_child(wk)
	var add_rig_cable := func(parent_b: Node3D, p0: Vector3, p1: Vector3, mat: Material):
		var seg_len := p0.distance_to(p1)
		var c := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.035; cm.bottom_radius = 0.035; cm.height = seg_len; cm.radial_segments = 6
		c.mesh = cm; c.material_override = mat
		c.position = (p0 + p1) * 0.5
		var dir := (p1 - p0).normalized()
		c.basis = Basis(Vector3.UP.cross(dir).normalized() if absf(dir.y) < 0.99 else Vector3.RIGHT, acos(clampf(dir.y, -1.0, 1.0)))
		parent_b.add_child(c)
	for bi in 3:
		var boat: Node3D
		if bi == 1:
			# True sculpted sailboat with curved triangular mainsail + jib & rigging stays (ZERO floating sails!)
			boat = build_v_hull.call(1.65, 0.72, 0.92, 10.6, navy_m, teak_m)
			var cabin := MeshInstance3D.new(); var cm := BoxMesh.new(); cm.size = Vector3(2.0, 0.68, 3.6)
			cabin.mesh = cm; cabin.material_override = white_m; cabin.position = Vector3(0.0, 1.18, -0.4); boat.add_child(cabin)
			var win_s := MeshInstance3D.new(); var wsm := BoxMesh.new(); wsm.size = Vector3(2.06, 0.28, 2.2)
			win_s.mesh = wsm; win_s.material_override = _boat_cabin_mat; win_s.position = Vector3(0.0, 1.24, -0.2); boat.add_child(win_s)
			var mast := MeshInstance3D.new(); var msm := CylinderMesh.new(); msm.top_radius = 0.08; msm.bottom_radius = 0.12; msm.height = 9.2; msm.radial_segments = 10
			mast.mesh = msm; mast.material_override = silver_m; mast.position = Vector3(0.0, 5.2, 0.65); boat.add_child(mast)
			var boom := MeshInstance3D.new(); var bmm := CylinderMesh.new(); bmm.top_radius = 0.06; bmm.bottom_radius = 0.06; bmm.height = 4.6; bmm.radial_segments = 8
			boom.mesh = bmm; boom.material_override = silver_m; boom.rotation_degrees.x = 90.0; boom.position = Vector3(0.0, 1.95, -1.65); boat.add_child(boom)
			boat.add_child(build_curved_sail.call(0.60, -3.85, 1.98, 9.45, 0.65, 0.62, sail_white))
			boat.add_child(build_curved_sail.call(4.65, 0.85, 1.12, 8.35, 0.68, 0.42, sail_blue))
			add_rig_cable.call(boat, Vector3(0.0, 1.12, 4.75), Vector3(0.0, 8.45, 0.65), silver_m)
			add_rig_cable.call(boat, Vector3(0.0, 0.96, -4.95), Vector3(0.0, 9.45, 0.65), silver_m)
			add_v_wake.call(boat, -5.2, 16.0, 1.8)
		else:
			# Sleek river motor cruiser with solid flybridge pillars, helm console, supported radar arch & dome!
			var h_mat := navy_m if bi == 0 else emerald_m
			boat = build_v_hull.call(2.15, 0.85, 1.05, 13.8, h_mat, white_m)
			var deck_in := MeshInstance3D.new(); var dim := BoxMesh.new(); dim.size = Vector3(3.1, 0.12, 4.2)
			deck_in.mesh = dim; deck_in.material_override = teak_m; deck_in.position = Vector3(0.0, 1.12, -4.2); boat.add_child(deck_in)
			var cab1 := MeshInstance3D.new(); var c1m := BoxMesh.new(); c1m.size = Vector3(3.2, 1.18, 6.2)
			cab1.mesh = c1m; cab1.material_override = white_m; cab1.position = Vector3(0.0, 1.62, -0.8); boat.add_child(cab1)
			var gl1 := MeshInstance3D.new(); var g1m := BoxMesh.new(); g1m.size = Vector3(3.28, 0.52, 4.4)
			gl1.mesh = g1m; gl1.material_override = _boat_cabin_mat; gl1.position = Vector3(0.0, 1.72, -0.2); boat.add_child(gl1)
			var windshield := MeshInstance3D.new(); var wsm := BoxMesh.new(); wsm.size = Vector3(2.96, 0.72, 0.24)
			windshield.mesh = wsm; windshield.material_override = _boat_cabin_mat; windshield.position = Vector3(0.0, 1.68, 2.24); windshield.rotation_degrees.x = -38.0; boat.add_child(windshield)
			# Solid 4-pillar flybridge support frame connecting cabin roof (y=2.21) to canopy (y=2.92)!
			var pil_m := BoxMesh.new(); pil_m.size = Vector3(0.14, 0.82, 0.14)
			for px: float in [-1.18, 1.18]:
				for pz: float in [-0.10, -3.10]:
					var pil := MeshInstance3D.new(); pil.mesh = pil_m; pil.material_override = silver_m
					pil.position = Vector3(px, 2.55, pz); boat.add_child(pil)
			var helm := MeshInstance3D.new(); var hlm := BoxMesh.new(); hlm.size = Vector3(1.5, 0.48, 0.85)
			helm.mesh = hlm; helm.material_override = white_m; helm.position = Vector3(0.0, 2.44, -0.65); boat.add_child(helm)
			var canopy := MeshInstance3D.new(); var cnm := BoxMesh.new(); cnm.size = Vector3(2.6, 0.22, 3.8)
			canopy.mesh = cnm; canopy.material_override = white_m; canopy.position = Vector3(0.0, 2.92, -1.6); boat.add_child(canopy)
			# Radar arch with twin solid side struts & white radar dome!
			var arch_leg_m := BoxMesh.new(); arch_leg_m.size = Vector3(0.24, 1.18, 0.44)
			for sx: float in [-1.28, 1.28]:
				var leg := MeshInstance3D.new(); leg.mesh = arch_leg_m; leg.material_override = red_m if bi == 0 else blue_m
				leg.position = Vector3(sx, 2.66, -2.72); leg.rotation_degrees.x = -14.0; boat.add_child(leg)
			var arch_p := MeshInstance3D.new(); var apm := BoxMesh.new(); apm.size = Vector3(2.85, 0.24, 0.42)
			arch_p.mesh = apm; arch_p.material_override = red_m if bi == 0 else blue_m; arch_p.position = Vector3(0.0, 3.16, -2.85); boat.add_child(arch_p)
			var rdome := MeshInstance3D.new(); var rdm := CylinderMesh.new(); rdm.top_radius = 0.34; rdm.bottom_radius = 0.38; rdm.height = 0.24; rdm.radial_segments = 12
			rdome.mesh = rdm; rdome.material_override = white_m; rdome.position = Vector3(0.0, 3.38, -2.85); boat.add_child(rdome)
			add_v_wake.call(boat, -6.8, 20.0, 2.2)
			boat.set_meta("flybridge_pillars", 4)
		boat.set_meta("prism_sails", 0)
		_batch_structure(boat)
		ambient_root.add_child(boat)
		_bridge_boats.append(boat)

	# 4. Countryside Distant Hot-Air Balloons (high far sky in summer/autumn) & Distant Wind Turbines on rolling hills!
	var b_cols := [Color("#FF6B6B"), Color("#FFA53C"), Color("#2BC280")]
	var b_stripes := [Color("#FFF7D6"), Color("#FFE0B2"), Color("#E8F8F0")]
	for bi in 3:
		var bal := Node3D.new()
		var bmat := StandardMaterial3D.new(); bmat.albedo_color = b_cols[bi]; bmat.roughness = 0.55
		var smat := StandardMaterial3D.new(); smat.albedo_color = b_stripes[bi]; smat.roughness = 0.55
		var crown := MeshInstance3D.new(); var cr := SphereMesh.new(); cr.radius = 4.2; cr.height = 7.4; cr.radial_segments = 16; cr.rings = 8
		crown.mesh = cr; crown.material_override = bmat; crown.position = Vector3(0.0, 6.6, 0.0); bal.add_child(crown)
		var band := MeshInstance3D.new(); var bdm := TorusMesh.new(); bdm.inner_radius = 3.85; bdm.outer_radius = 4.25; bdm.rings = 20; bdm.ring_segments = 8
		band.mesh = bdm; band.material_override = smat; band.position = Vector3(0.0, 6.6, 0.0); bal.add_child(band)
		var throat := MeshInstance3D.new(); var thm := CylinderMesh.new(); thm.top_radius = 3.4; thm.bottom_radius = 1.25; thm.height = 3.4; thm.radial_segments = 14
		throat.mesh = thm; throat.material_override = bmat; throat.position = Vector3(0.0, 3.6, 0.0); bal.add_child(throat)
		var flame := MeshInstance3D.new(); var flm := _small_sphere(0.45)
		var fl_mat := StandardMaterial3D.new(); fl_mat.albedo_color = Color("#FFD166"); fl_mat.emission_enabled = true; fl_mat.emission = Color("#FF8800"); fl_mat.emission_energy_multiplier = 3.8; fl_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		flame.mesh = flm; flame.material_override = fl_mat; flame.position = Vector3(0.0, 1.85, 0.0); bal.add_child(flame)
		var cab_m := BoxMesh.new(); cab_m.size = Vector3(0.08, 1.5, 0.08)
		for cx: float in [-0.65, 0.65]:
			for cz: float in [-0.65, 0.65]:
				var cb := MeshInstance3D.new(); cb.mesh = cab_m; cb.material_override = dark_m; cb.position = Vector3(cx, 1.25, cz); bal.add_child(cb)
		var basket := MeshInstance3D.new(); var bkm := BoxMesh.new(); bkm.size = Vector3(1.65, 1.35, 1.65)
		basket.mesh = bkm; basket.material_override = brown_m; basket.position = Vector3(0.0, 0.0, 0.0); bal.add_child(basket)
		_batch_structure(bal)
		ambient_root.add_child(bal)
		_park_balloons.append(bal)

	_turbine_beacon_mat = StandardMaterial3D.new()
	_turbine_beacon_mat.albedo_color = Color("#FF3B30")
	_turbine_beacon_mat.emission_enabled = true
	_turbine_beacon_mat.emission = Color("#FF3B30")
	_turbine_beacon_mat.emission_energy_multiplier = 0.25
	_turbine_beacon_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var t_plinth_m := CylinderMesh.new(); t_plinth_m.top_radius = 1.8; t_plinth_m.bottom_radius = 2.35; t_plinth_m.height = 5.5; t_plinth_m.radial_segments = 10
	var t_tower_m := CylinderMesh.new(); t_tower_m.top_radius = 0.45; t_tower_m.bottom_radius = 1.15; t_tower_m.height = 38.0; t_tower_m.radial_segments = 10
	var t_nac_m := BoxMesh.new(); t_nac_m.size = Vector3(1.8, 1.8, 4.4)
	var t_hub_m := _small_sphere(0.95)
	var t_blade_m := BoxMesh.new(); t_blade_m.size = Vector3(0.75, 15.5, 0.28)
	var t_bcn_m := _small_sphere(0.48)
	for ti in 6:
		var wt := Node3D.new(); wt.name = "CountryWindTurbine_%d" % ti
		var plinth := MeshInstance3D.new(); plinth.mesh = t_plinth_m; plinth.material_override = silver_m; plinth.position = Vector3(0.0, -1.2, 0.0); wt.add_child(plinth)
		var tw := MeshInstance3D.new(); tw.mesh = t_tower_m; tw.material_override = white_m; tw.position = Vector3(0.0, 19.0, 0.0); wt.add_child(tw)
		var nac := MeshInstance3D.new(); nac.mesh = t_nac_m; nac.material_override = white_m; nac.position = Vector3(0.0, 38.2, 0.4); wt.add_child(nac)
		var bcn := MeshInstance3D.new(); bcn.mesh = t_bcn_m; bcn.material_override = _turbine_beacon_mat; bcn.position = Vector3(0.0, 39.6, 1.4); wt.add_child(bcn)
		var rotor := Node3D.new(); rotor.position = Vector3(0.0, 38.2, -2.0)
		var hub := MeshInstance3D.new(); hub.mesh = t_hub_m; hub.material_override = silver_m; rotor.add_child(hub)
		for bk in 3:
			var arm := Node3D.new(); arm.rotation.z = TAU * float(bk) / 3.0
			var bl := MeshInstance3D.new(); bl.mesh = t_blade_m; bl.material_override = white_m; bl.position = Vector3(0.0, 7.8, 0.0); arm.add_child(bl)
			rotor.add_child(arm)
		wt.add_child(rotor)
		for m_ch in wt.find_children("*", "MeshInstance3D", true, false):
			(m_ch as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ambient_root.add_child(wt)
		_country_turbines.append(wt)
		_country_turbine_rotors.append(rotor)
		_country_turbine_beacons.append(bcn)

	# 5. City Skyline Tower Crane: lattice mast, operator cab, counter-jib + counterweight, guy cables & hook
	_city_crane = Node3D.new(); _city_crane.name = "CityCrane"
	var gold_m := StandardMaterial3D.new(); gold_m.albedo_color = Color("#FFA53C"); gold_m.roughness = 0.50
	var post_cm := BoxMesh.new(); post_cm.size = Vector3(0.38, 46.0, 0.38)
	for px: float in [-0.85, 0.85]:
		for pz: float in [-0.85, 0.85]:
			var mp := MeshInstance3D.new(); mp.mesh = post_cm; mp.material_override = gold_m; mp.position = Vector3(px, 23.0, pz); _city_crane.add_child(mp)
	var brace_m := BoxMesh.new(); brace_m.size = Vector3(2.0, 0.28, 2.0)
	for by: float in [6.0, 14.0, 22.0, 30.0, 38.0, 44.5]:
		var br := MeshInstance3D.new(); br.mesh = brace_m; br.material_override = gold_m; br.position = Vector3(0.0, by, 0.0); _city_crane.add_child(br)
	var cab_cr := MeshInstance3D.new(); var ccm := BoxMesh.new(); ccm.size = Vector3(2.6, 2.8, 2.4)
	cab_cr.mesh = ccm; cab_cr.material_override = glass_m; cab_cr.position = Vector3(1.2, 44.2, 0.0); _city_crane.add_child(cab_cr)
	var jib := MeshInstance3D.new(); var jm := BoxMesh.new(); jm.size = Vector3(34.0, 1.35, 1.3)
	jib.mesh = jm; jib.material_override = gold_m; jib.position = Vector3(-9.0, 46.2, 0.0); _city_crane.add_child(jib)
	var cweight := MeshInstance3D.new(); var cwm := BoxMesh.new(); cwm.size = Vector3(4.2, 2.4, 2.2)
	cweight.mesh = cwm; cweight.material_override = silver_m; cweight.position = Vector3(7.2, 46.0, 0.0); _city_crane.add_child(cweight)
	var apex := MeshInstance3D.new(); var apm := PrismMesh.new(); apm.size = Vector3(2.2, 5.2, 1.6)
	apex.mesh = apm; apex.material_override = gold_m; apex.position = Vector3(0.0, 49.4, 0.0); _city_crane.add_child(apex)
	var hoist := MeshInstance3D.new(); var hcm := BoxMesh.new(); hcm.size = Vector3(0.18, 12.0, 0.18)
	hoist.mesh = hcm; hoist.material_override = dark_m; hoist.position = Vector3(-21.0, 39.8, 0.0); _city_crane.add_child(hoist)
	_batch_structure(_city_crane)
	_city_crane_beacon = MeshInstance3D.new(); var bcm := _small_sphere(0.72)
	var bcmat := StandardMaterial3D.new(); bcmat.albedo_color = GameConfig.RED; bcmat.emission_enabled = true; bcmat.emission = GameConfig.RED; bcmat.emission_energy_multiplier = 4.2; bcmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_city_crane_beacon.mesh = bcm; _city_crane_beacon.material_override = bcmat; _city_crane_beacon.position = Vector3(0.0, 52.5, 0.0)
	_city_crane_beacon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_city_crane.add_child(_city_crane_beacon)
	ambient_root.add_child(_city_crane)

	# 6. UNIQUE VICE CITY: Sculpted Police Helicopter (canopy, tail boom w/ fin, skids, blur disc, nose searchlight!)
	_vice_heli = Node3D.new(); _vice_heli.name = "VicePoliceHelicopter"
	var h_fus := MeshInstance3D.new(); var hfm := SphereMesh.new(); hfm.radius = 1.55; hfm.height = 3.1; hfm.radial_segments = 14; hfm.rings = 8
	h_fus.mesh = hfm; h_fus.material_override = dark_m; h_fus.scale = Vector3(0.95, 0.88, 1.95); _vice_heli.add_child(h_fus)
	var h_stripe := MeshInstance3D.new(); var h_st_m := BoxMesh.new(); h_st_m.size = Vector3(2.86, 0.46, 3.6)
	h_stripe.mesh = h_st_m; h_stripe.material_override = white_m; h_stripe.position = Vector3(0.0, -0.18, -0.1); _vice_heli.add_child(h_stripe)
	var canopy := MeshInstance3D.new(); var cpm := SphereMesh.new(); cpm.radius = 1.18; cpm.height = 2.0; cpm.radial_segments = 12; cpm.rings = 6
	canopy.mesh = cpm; canopy.material_override = glass_m; canopy.position = Vector3(0.0, 0.25, -1.95); canopy.scale = Vector3(0.95, 0.82, 1.15); _vice_heli.add_child(canopy)
	# Tail boom tapering backward (+Z away from player camera)
	var h_boom := MeshInstance3D.new(); var hbom := CylinderMesh.new(); hbom.top_radius = 0.24; hbom.bottom_radius = 0.56; hbom.height = 5.4; hbom.radial_segments = 10
	h_boom.mesh = hbom; h_boom.material_override = dark_m; h_boom.rotation_degrees = Vector3(90.0, 0.0, 0.0); h_boom.position = Vector3(0.0, 0.35, 4.4); _vice_heli.add_child(h_boom)
	var h_fin := MeshInstance3D.new(); var hfinm := BoxMesh.new(); hfinm.size = Vector3(0.24, 2.2, 1.1)
	h_fin.mesh = hfinm; h_fin.material_override = white_m; h_fin.position = Vector3(0.0, 1.1, 6.8); h_fin.rotation_degrees.x = -18.0; _vice_heli.add_child(h_fin)
	var h_stab := MeshInstance3D.new(); var hstm := BoxMesh.new(); hstm.size = Vector3(2.8, 0.16, 0.72)
	h_stab.mesh = hstm; h_stab.material_override = dark_m; h_stab.position = Vector3(0.0, 0.35, 6.1); _vice_heli.add_child(h_stab)
	# Twin landing skids
	var skid_m := BoxMesh.new(); skid_m.size = Vector3(0.16, 0.16, 4.4)
	var strut_m := BoxMesh.new(); strut_m.size = Vector3(0.12, 0.9, 0.14)
	for sx: float in [-1.15, 1.15]:
		var sk := MeshInstance3D.new(); sk.mesh = skid_m; sk.material_override = silver_m; sk.position = Vector3(sx, -1.75, -0.2); _vice_heli.add_child(sk)
		for sz_s: float in [-1.1, 0.8]:
			var st_leg := MeshInstance3D.new(); st_leg.mesh = strut_m; st_leg.material_override = silver_m; st_leg.position = Vector3(sx * 0.85, -1.3, sz_s); _vice_heli.add_child(st_leg)
	# Nose-mounted glowing searchlight lamp (EXACT origin of searchlight beam!)
	_vice_heli_lamp = MeshInstance3D.new()
	var lamp_m := _small_sphere(0.42)
	var lamp_mat := StandardMaterial3D.new(); lamp_mat.albedo_color = Color("#FFFFFF"); lamp_mat.emission_enabled = true; lamp_mat.emission = Color("#FFF4C2"); lamp_mat.emission_energy_multiplier = 6.5; lamp_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	(_vice_heli_lamp as MeshInstance3D).mesh = lamp_m; (_vice_heli_lamp as MeshInstance3D).material_override = lamp_mat
	_vice_heli_lamp.position = Vector3(0.0, -1.05, -2.35)
	_vice_heli.add_child(_vice_heli_lamp)
	var glow := ParkingHeadlightGlow.make(Color("#FFF2D6"), 2.6)
	glow.position = _vice_heli_lamp.position + Vector3(0.0, -0.16, -0.42)
	_vice_heli.add_child(glow)
	# Main rotor + translucent spinning blur disc + tail rotor
	_vice_heli_rotor = Node3D.new(); _vice_heli_rotor.position = Vector3(0.0, 1.55, 0.0)
	var r_blade := MeshInstance3D.new(); var rbm := BoxMesh.new(); rbm.size = Vector3(10.6, 0.12, 0.36)
	r_blade.mesh = rbm; r_blade.material_override = white_m; _vice_heli_rotor.add_child(r_blade)
	var r_blade2 := MeshInstance3D.new(); r_blade2.mesh = rbm; r_blade2.material_override = white_m; r_blade2.rotation_degrees.y = 90.0; _vice_heli_rotor.add_child(r_blade2)
	var disc := MeshInstance3D.new(); var dcm := CylinderMesh.new(); dcm.top_radius = 5.3; dcm.bottom_radius = 5.3; dcm.height = 0.03; dcm.radial_segments = 24
	var dmat := StandardMaterial3D.new(); dmat.albedo_color = Color(0.88, 0.94, 1.0, 0.14); dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	disc.mesh = dcm; disc.material_override = dmat; _vice_heli_rotor.add_child(disc)
	_vice_heli.add_child(_vice_heli_rotor)
	_vice_heli_tail_rotor = MeshInstance3D.new(); var trm := BoxMesh.new(); trm.size = Vector3(0.10, 2.2, 0.24)
	_vice_heli_tail_rotor.mesh = trm; _vice_heli_tail_rotor.material_override = white_m; _vice_heli_tail_rotor.position = Vector3(0.32, 0.95, 7.05)
	_vice_heli.add_child(_vice_heli_tail_rotor)
	var sr_mat := StandardMaterial3D.new(); sr_mat.albedo_color = Color("#FF241A"); sr_mat.emission_enabled = true; sr_mat.emission = Color("#FF241A"); sr_mat.emission_energy_multiplier = 6.0; sr_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var sb_mat := StandardMaterial3D.new(); sb_mat.albedo_color = Color("#00D4FF"); sb_mat.emission_enabled = true; sb_mat.emission = Color("#00D4FF"); sb_mat.emission_energy_multiplier = 6.0; sb_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var stm := _small_sphere(0.36)
	_vice_heli_strobe_r = MeshInstance3D.new(); _vice_heli_strobe_r.mesh = stm; _vice_heli_strobe_r.material_override = sr_mat; _vice_heli_strobe_r.position = Vector3(1.15, -0.85, -0.2)
	_vice_heli_strobe_b = MeshInstance3D.new(); _vice_heli_strobe_b.mesh = stm; _vice_heli_strobe_b.material_override = sb_mat; _vice_heli_strobe_b.position = Vector3(-1.15, -0.85, -0.2)
	_vice_heli.add_child(_vice_heli_strobe_r); _vice_heli.add_child(_vice_heli_strobe_b)
	for m_ch in _vice_heli.find_children("*", "MeshInstance3D", true, false):
		(m_ch as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ambient_root.add_child(_vice_heli)

	# 7. UNIQUE VICE CITY: Neon Retro Blimp (prolate ellipsoid + 4 cruciform tail fins + gondola + glowing neon strips!)
	_vice_blimp = Node3D.new(); _vice_blimp.name = "ViceNeonBlimp"
	var bl_body := MeshInstance3D.new(); var blm := SphereMesh.new(); blm.radius = 4.2; blm.height = 8.4; blm.radial_segments = 20; blm.rings = 10
	bl_body.mesh = blm
	var bl_mat := StandardMaterial3D.new(); bl_mat.albedo_color = Color("#342466"); bl_mat.roughness = 0.32; bl_mat.metallic = 0.18
	bl_body.material_override = bl_mat; bl_body.scale = Vector3(2.4, 0.92, 0.92); _vice_blimp.add_child(bl_body)
	var bn_mat := StandardMaterial3D.new(); bn_mat.albedo_color = Color("#FF4FA3"); bn_mat.emission_enabled = true; bn_mat.emission = Color("#FF4FA3"); bn_mat.emission_energy_multiplier = 2.8; bn_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var bn_mat2 := StandardMaterial3D.new(); bn_mat2.albedo_color = Color("#00F0E0"); bn_mat2.emission_enabled = true; bn_mat2.emission = Color("#00F0E0"); bn_mat2.emission_energy_multiplier = 2.8; bn_mat2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for r_off: Array in [[-2.6, bn_mat], [2.6, bn_mat2]]:
		var bl_r := MeshInstance3D.new(); var br := TorusMesh.new(); br.inner_radius = 3.55; br.outer_radius = 3.95; br.rings = 24; br.ring_segments = 8
		bl_r.mesh = br; bl_r.material_override = r_off[1]; bl_r.rotation_degrees = Vector3(0.0, 0.0, 90.0); bl_r.position = Vector3(float(r_off[0]), 0.0, 0.0); _vice_blimp.add_child(bl_r)
	var gon := MeshInstance3D.new(); var gnm := BoxMesh.new(); gnm.size = Vector3(4.6, 1.4, 1.6)
	gon.mesh = gnm; gon.material_override = white_m; gon.position = Vector3(0.4, -4.15, 0.0); _vice_blimp.add_child(gon)
	var gon_w := MeshInstance3D.new(); var gwm := BoxMesh.new(); gwm.size = Vector3(3.8, 0.52, 1.70)
	gon_w.mesh = gwm; gon_w.material_override = bn_mat2; gon_w.position = Vector3(0.4, -4.05, 0.0); _vice_blimp.add_child(gon_w)
	# 4 cruciform tail fins
	var vfin_b := BoxMesh.new(); vfin_b.size = Vector3(3.4, 2.8, 0.28)
	var hfin_b := BoxMesh.new(); hfin_b.size = Vector3(3.4, 0.28, 2.8)
	for sy: float in [-1.0, 1.0]:
		var vf := MeshInstance3D.new(); vf.mesh = vfin_b; vf.material_override = bn_mat; vf.position = Vector3(-7.9, sy * 2.4, 0.0); _vice_blimp.add_child(vf)
		var hf := MeshInstance3D.new(); hf.mesh = hfin_b; hf.material_override = bn_mat2; hf.position = Vector3(-7.9, 0.0, sy * 2.4); _vice_blimp.add_child(hf)
	_batch_structure(_vice_blimp)
	ambient_root.add_child(_vice_blimp)

	# 8. UNIQUE VICE CITY: Sculpted Miami Luxury Sport-Yachts (solid watertight V-hull w/ wrapped stripe, flybridge & dome!)
	var y_cols := [Color("#2CE5D8"), Color("#FF6B9D"), Color("#FFD166")]
	for yi in 3:
		var ycmat := StandardMaterial3D.new(); ycmat.albedo_color = y_cols[yi]; ycmat.roughness = 0.36
		var yacht: Node3D = build_v_hull.call(2.4, 0.95, 1.25, 15.8, white_m, teak_m, ycmat)
		var y_cab := MeshInstance3D.new(); var ycm := BoxMesh.new(); ycm.size = Vector3(3.4, 1.22, 6.6)
		y_cab.mesh = ycm; y_cab.material_override = white_m; y_cab.position = Vector3(0.0, 1.78, -0.8); yacht.add_child(y_cab)
		var y_win := MeshInstance3D.new(); var ywm := BoxMesh.new(); ywm.size = Vector3(3.48, 0.48, 4.8)
		y_win.mesh = ywm; y_win.material_override = _boat_cabin_mat; y_win.position = Vector3(0.0, 1.92, -0.2); yacht.add_child(y_win)
		var y_ws := MeshInstance3D.new(); var ywsm := BoxMesh.new(); ywsm.size = Vector3(3.15, 0.72, 0.24)
		y_ws.mesh = ywsm; y_ws.material_override = _boat_cabin_mat; y_ws.position = Vector3(0.0, 1.84, 2.46); y_ws.rotation_degrees.x = -38.0; yacht.add_child(y_ws)
		# Solid 4-pillar flybridge support frame + helm console connecting cabin roof (y=2.39) to canopy (y=3.05)!
		var y_pil_m := BoxMesh.new(); y_pil_m.size = Vector3(0.15, 0.78, 0.15)
		for px: float in [-1.28, 1.28]:
			for pz: float in [0.10, -3.15]:
				var y_pil := MeshInstance3D.new(); y_pil.mesh = y_pil_m; y_pil.material_override = silver_m
				y_pil.position = Vector3(px, 2.68, pz); yacht.add_child(y_pil)
		var y_helm := MeshInstance3D.new(); var yhm := BoxMesh.new(); yhm.size = Vector3(1.65, 0.50, 0.92)
		y_helm.mesh = yhm; y_helm.material_override = white_m; y_helm.position = Vector3(0.0, 2.62, -0.55); yacht.add_child(y_helm)
		var y_top := MeshInstance3D.new(); var ytm := BoxMesh.new(); ytm.size = Vector3(2.8, 0.22, 4.2)
		y_top.mesh = ytm; y_top.material_override = white_m; y_top.position = Vector3(0.0, 3.05, -1.5); yacht.add_child(y_top)
		# Solid twin-strut radar arch + radar dome!
		var y_leg_m := BoxMesh.new(); y_leg_m.size = Vector3(0.24, 1.15, 0.44)
		for sx: float in [-1.36, 1.36]:
			var yl := MeshInstance3D.new(); yl.mesh = y_leg_m; yl.material_override = ycmat
			yl.position = Vector3(sx, 2.80, -2.72); yl.rotation_degrees.x = -14.0; yacht.add_child(yl)
		var arch := MeshInstance3D.new(); var arm := BoxMesh.new(); arm.size = Vector3(3.0, 0.28, 0.46)
		arch.mesh = arm; arch.material_override = ycmat; arch.position = Vector3(0.0, 3.30, -2.85); yacht.add_child(arch)
		var y_dome := MeshInstance3D.new(); var ydm := CylinderMesh.new(); ydm.top_radius = 0.36; ydm.bottom_radius = 0.40; ydm.height = 0.24; ydm.radial_segments = 12
		y_dome.mesh = ydm; y_dome.material_override = white_m; y_dome.position = Vector3(0.0, 3.54, -2.85); yacht.add_child(y_dome)
		add_v_wake.call(yacht, -7.8, 22.0, 2.4)
		yacht.set_meta("flybridge_pillars", 4)
		_batch_structure(yacht)
		ambient_root.add_child(yacht)
		_vice_yachts.append(yacht)

	# 9. Seasonal Sky Flock (V-formation birds: white gulls in summer, warm geese in autumn)
	_season_birds = Node3D.new(); _season_birds.name = "SeasonBirdFlock"
	var bird_mat := StandardMaterial3D.new(); bird_mat.albedo_color = Color("#3F3530"); bird_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var wing_m := BoxMesh.new(); wing_m.size = Vector3(1.15, 0.08, 0.34)
	var v_offs := [Vector3(0, 0, 0), Vector3(-1.9, -0.2, -1.6), Vector3(1.9, 0.15, -1.6), Vector3(-3.8, -0.35, -3.2), Vector3(3.8, 0.28, -3.2)]
	for bo: Vector3 in v_offs:
		var b_node := Node3D.new(); b_node.position = bo
		var lw := MeshInstance3D.new(); lw.mesh = wing_m; lw.material_override = bird_mat; lw.position = Vector3(-0.52, 0.0, 0.0); lw.rotation_degrees.z = 18.0
		var rw := MeshInstance3D.new(); rw.mesh = wing_m; rw.material_override = bird_mat; rw.position = Vector3(0.52, 0.0, 0.0); rw.rotation_degrees.z = -18.0
		b_node.add_child(lw); b_node.add_child(rw)
		_season_birds.add_child(b_node)
		_season_bird_wings.append(b_node)
	for m_ch in _season_birds.find_children("*", "MeshInstance3D", true, false):
		(m_ch as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ambient_root.add_child(_season_birds)

	# 10. Winter Aurora Borealis shimmering feathered shader ribbon high on distant northern horizon
	_winter_aurora = MeshInstance3D.new(); _winter_aurora.name = "WinterAurora"
	var au_m := PlaneMesh.new(); au_m.size = Vector2(220.0, 32.0); au_m.subdivide_width = 16
	_winter_aurora.mesh = au_m
	var au_shader := Shader.new()
	au_shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
void fragment() {
	float fx = smoothstep(0.0, 0.24, UV.x) * smoothstep(1.0, 0.76, UV.x);
	float fy = smoothstep(0.0, 0.42, UV.y) * smoothstep(1.0, 0.58, UV.y);
	float wave1 = 0.5 + 0.5 * sin(UV.x * 16.0 + TIME * 0.55 + sin(UV.y * 5.0));
	float wave2 = 0.5 + 0.5 * sin(UV.x * 28.0 - TIME * 0.35 + UV.y * 4.0);
	float curtains = pow(wave1 * 0.65 + wave2 * 0.35, 1.8);
	vec3 col = mix(vec3(0.10, 0.90, 0.62), vec3(0.28, 0.66, 1.0), UV.y);
	ALBEDO = col;
	ALPHA = fx * fy * curtains * 0.34;
}
"""
	var au_mat := ShaderMaterial.new()
	au_mat.shader = au_shader
	_winter_aurora.material_override = au_mat
	_winter_aurora.rotation_degrees = Vector3(-72.0, 0.0, 4.0)
	_winter_aurora.visible = false
	ambient_root.add_child(_winter_aurora)


func _tick_ambient_life(delta: float, player_z: float) -> void:
	if not _still:
		_ambient_clock += delta
	var is_vice := current_biome == "vice_city"
	var z := current_zone
	var z_mid := _zone_for(player_z + 90.0)
	var z_ahead := _zone_for(player_z + 200.0)
	var show_bridge_life := not is_vice and (z == "bridge" or z_mid == "bridge" or z_ahead == "bridge")
	var show_park_life := not is_vice and (z == "park" or z_mid == "park" or z_ahead == "park")

	# Regular World Ambient Objects (look-ahead visibility prevents pop-in at 900m boundaries!)
	if _sky_plane != null:
		_sky_plane.visible = not is_vice and z != "tunnel"
		if _sky_plane.visible:
			var px := lerpf(-85.0, 95.0, fmod(_ambient_clock * 0.045, 1.0))
			_sky_plane.position = Vector3(px, 52.0, player_z + 185.0)

	if _bridge_train != null:
		var tz := player_z + 240.0 - fmod(_ambient_clock * 58.0, 360.0)
		_bridge_train.visible = show_bridge_life and (_forced_zone == "bridge" or (_forced_zone == "" and _zone_for(tz) == "bridge"))
		if _bridge_train.visible:
			_bridge_train.position = Vector3(-23.5, 1.5, tz)

	for bi in _bridge_boats.size():
		var boat := _bridge_boats[bi]
		var bz := player_z + 75.0 + float(bi) * 68.0 - fmod(_ambient_clock * (5.5 + float(bi) * 1.4), 150.0)
		boat.visible = show_bridge_life and current_biome != "winter" and (_forced_zone == "bridge" or (_forced_zone == "" and _zone_for(bz) == "bridge"))
		if boat.visible:
			boat.position = Vector3(-40.0 - float(bi) * 15.0, -0.48 + sin(_ambient_clock * 2.0 + float(bi)) * 0.12, bz)
			boat.rotation.y = (0.16 if bi % 2 == 0 else -0.14) + sin(_ambient_clock * 0.45 + float(bi)) * 0.04
			boat.rotation.z = sin(_ambient_clock * 1.6 + float(bi) * 1.3) * 0.035

	for bi in _park_balloons.size():
		var bal := _park_balloons[bi]
		var bal_z := player_z + 150.0 + float(bi) * 48.0
		bal.visible = show_park_life and current_biome != "winter" and current_biome != "neon_rain" and (_forced_zone == "park" or (_forced_zone == "" and _zone_for(bal_z) == "park"))
		if bal.visible:
			var side := -1.0 if bi % 2 == 0 else 1.0
			bal.position = Vector3(side * (48.0 + float(bi) * 16.0), 28.0 + sin(_ambient_clock * 0.8 + float(bi) * 2.1) * 3.5, bal_z)

	# Distant stationary world-anchored wind turbines (visible on horizon approaching countryside too!)
	const TURBINE_STEP := 96.0
	var turbine_bcn_on := (_night > 0.15 or _dusk > 0.2 or _cur_snow > 0.2) and (_still or fmod(_ambient_clock * 1.2, 1.0) < 0.55)
	var base_idx := int(floor((player_z - 30.0) / TURBINE_STEP))
	for ti in _country_turbines.size():
		var wt := _country_turbines[ti]
		var g_idx := base_idx + ti
		var wz := float(g_idx) * TURBINE_STEP + 52.0
		var wt_zone := _zone_for(wz)
		var safe_portal := _forced_zone == "park" or (_forced_zone == "" and _zone_for(wz - 55.0) != "tunnel" and _zone_for(wz + 55.0) != "tunnel")
		wt.visible = not is_vice and z != "tunnel" and (_forced_zone == "park" or (_forced_zone == "" and wt_zone == "park")) and safe_portal
		if wt.visible:
			var side := -1.0 if (posmod(g_idx, 2) == 0) else 1.0
			var wx := side * (124.0 + float(posmod(absi(g_idx) * 5, 3)) * 18.0)
			var wy := _country_hill_y(absf(wx), fposmod(wz, CHUNK_LEN), side) - 0.55
			wt.position = Vector3(wx, wy, wz)
			wt.rotation.y = side * 0.42
			if ti < _country_turbine_rotors.size():
				_country_turbine_rotors[ti].rotation.z += delta * (1.1 + float(posmod(absi(g_idx), 3)) * 0.18)
			if ti < _country_turbine_beacons.size():
				_country_turbine_beacons[ti].visible = turbine_bcn_on

	if _city_crane != null:
		const CRANE_STEP := 180.0
		var cz := float(int(floor((player_z + 60.0) / CRANE_STEP)) + 1) * CRANE_STEP
		_city_crane.visible = not is_vice and z != "tunnel" and (_forced_zone == "city" or (_forced_zone == "" and _zone_for(cz) == "city" and _zone_for(cz - 60.0) != "tunnel"))
		if _city_crane.visible:
			_city_crane.position = Vector3(46.0, 0.0, cz)
			if _city_crane_beacon != null:
				_city_crane_beacon.visible = _still or fmod(_ambient_clock * 1.4, 1.0) > 0.45

	# Unique Vice City Ambient Objects (Police Helicopter ONLY visible during Police Chase!)
	if _vice_heli != null:
		_vice_heli.visible = is_vice and _vice_chase_active
		if _vice_heli.visible:
			var dx_h := _vice_heli_target_x - _vice_heli.position.x
			_vice_heli.position = Vector3(lerpf(_vice_heli.position.x, _vice_heli_target_x, clampf(delta * 4.5, 0.0, 1.0)), 12.45 + sin(_ambient_clock * 1.8) * 0.38, player_z + 36.0)
			_vice_heli.rotation.z = lerpf(_vice_heli.rotation.z, clampf(dx_h * -0.05, -0.22, 0.22), clampf(delta * 6.0, 0.0, 1.0))
			_vice_heli.rotation.x = lerpf(_vice_heli.rotation.x, 0.14, clampf(delta * 4.0, 0.0, 1.0))
			if _vice_heli_rotor != null:
				_vice_heli_rotor.rotation.y += delta * 26.0
			if _vice_heli_tail_rotor != null:
				_vice_heli_tail_rotor.rotation.x += delta * 32.0
			var flip := fmod(_ambient_clock * 2.0, 1.0) > 0.5
			if _vice_heli_strobe_r != null: _vice_heli_strobe_r.visible = _still or flip
			if _vice_heli_strobe_b != null: _vice_heli_strobe_b.visible = not flip

	if _vice_blimp != null:
		_vice_blimp.visible = is_vice
		if is_vice:
			_vice_blimp.position = Vector3(28.0 + sin(_ambient_clock * 0.22) * 14.0, 44.0 + cos(_ambient_clock * 0.4) * 2.0, player_z + 195.0)

	for yi in _vice_yachts.size():
		var yacht := _vice_yachts[yi]
		yacht.visible = is_vice
		if is_vice:
			var yz := player_z + 55.0 + fmod(float(yi) * 85.0 + _ambient_clock * 14.0, 220.0)
			yacht.position = Vector3(-36.0 - float(yi) * 18.0, 0.55 + sin(_ambient_clock * 2.2 + float(yi)) * 0.16, yz)

	if _season_birds != null:
		_season_birds.visible = not is_vice and z != "tunnel" and (current_biome == "summer" or current_biome == "autumn")
		if _season_birds.visible:
			var bx := lerpf(-48.0, 52.0, fmod(_ambient_clock * 0.065 + 0.35, 1.0))
			_season_birds.position = Vector3(bx, 39.0 + sin(_ambient_clock * 0.7) * 2.2, player_z + 145.0)
			for wi in _season_bird_wings.size():
				_season_bird_wings[wi].rotation.z = sin(_ambient_clock * 8.5 + float(wi) * 0.9) * 0.16

	if _winter_aurora != null:
		_winter_aurora.visible = not is_vice and z != "tunnel" and current_biome == "winter"
		if _winter_aurora.visible:
			_winter_aurora.position = Vector3(sin(_ambient_clock * 0.25) * 14.0, 48.0 + sin(_ambient_clock * 0.4) * 3.0, player_z + 230.0)
			_winter_aurora.rotation_degrees.z = 5.0 + sin(_ambient_clock * 0.32) * 3.5
