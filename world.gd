extends Node3D

var player: CharacterBody3D
var pivot: Node3D
var hud: CanvasLayer
var stick := Vector2.ZERO
var move_touch := -1
var look_touch := -1
var jump_touch := -1
var jump_requested := false
var yaw := 0.0
var pitch := 0.0
var keys := Vector2.ZERO
var dragging := false
var rng := RandomNumberGenerator.new()
var mat_grass: StandardMaterial3D
var mat_rock: StandardMaterial3D
var mat_wood: StandardMaterial3D
var mat_leaf: StandardMaterial3D
var mat_water: StandardMaterial3D
var ground_body: StaticBody3D
var stick_base: Vector2
var stick_tip: Vector2
var stick_ring: Line2D
var stick_dot: Line2D
var jump_ring: Line2D
var hud_root: Control
var hint: Label
var elapsed := 0.0

func material(c: Color, rough := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m

func height_at(x: float, z: float) -> float:
	var h := 2.0 * sin(x * 0.035) + 1.6 * cos(z * 0.042) + 1.1 * sin((x+z)*0.067)
	var edge := maxf(absf(x), absf(z))
	h += pow(maxf(0.0, edge-58.0)/22.0, 1.7)*9.0
	var river := absf(x - 14.0*sin(z*0.035))
	var blend := 1.0-smoothstep(5.0, 12.0, river)
	return lerpf(h, -2.5, blend)

func mesh_instance(mesh: Mesh, pos: Vector3, mat: Material, parent: Node = self) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = mat
	n.position = pos
	parent.add_child(n)
	return n

func _ready() -> void:
	rng.seed = 2026
	Engine.max_fps = 60
	mat_grass = material(Color("547d42"))
	mat_rock = material(Color("777e76"))
	mat_wood = material(Color("62452e"))
	mat_leaf = material(Color("376b3c"))
	mat_water = material(Color("368d9c"), 0.28)
	setup_sky()
	terrain()
	forest()
	make_player()
	make_hud()

func setup_sky() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("5b9dd3")
	sky_mat.sky_horizon_color = Color("d2e3df")
	sky_mat.ground_bottom_color = Color("66785e")
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.8
	env.fog_enabled = true
	env.fog_light_color = Color("c0d7d5")
	env.fog_density = 0.004
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-43, -32, 0)
	sun.light_color = Color("fff0d2")
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 55
	add_child(sun)

func terrain() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step := 3.0
	for i in range(60):
		for j in range(60):
			var x := -90.0+i*step
			var z := -90.0+j*step
			var a := Vector3(x,height_at(x,z),z)
			var b := Vector3(x+step,height_at(x+step,z),z)
			var c := Vector3(x,height_at(x,z+step),z+step)
			var d := Vector3(x+step,height_at(x+step,z+step),z+step)
			for v in [a,c,b,b,c,d]:
				st.set_uv(Vector2(v.x,v.z)*0.1)
				st.add_vertex(v)
	st.generate_normals()
	var mesh := st.commit()
	mesh_instance(mesh, Vector3.ZERO, mat_grass)
	ground_body = StaticBody3D.new()
	add_child(ground_body)
	var collision := CollisionShape3D.new()
	collision.shape = mesh.create_trimesh_shape()
	ground_body.add_child(collision)
	var water := PlaneMesh.new()
	water.size = Vector2(180,180)
	mesh_instance(water, Vector3(0,-1.6,0), mat_water)
	# Keep water within the river: the terrain is above the water plane elsewhere.

func batch(mesh: Mesh, mat: Material, transforms: Array) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = mat
	add_child(node)

func forest() -> void:
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.13
	trunk.bottom_radius = 0.23
	trunk.height = 3.2
	trunk.radial_segments = 6
	var crown := SphereMesh.new()
	crown.radius = 1.0
	crown.height = 2.0
	crown.radial_segments = 7
	crown.rings = 3
	var trunks: Array = []
	var leaves: Array = []
	var rocks: Array = []
	for i in range(380):
		var x := rng.randf_range(-82,82)
		var z := rng.randf_range(-82,82)
		var h := height_at(x,z)
		if h < 0.2 or Vector2(x-23,z-20).length() < 10:
			continue
		var s := rng.randf_range(0.8,1.6)
		trunks.append(Transform3D(Basis.IDENTITY.scaled(Vector3(s,s,s)),Vector3(x,h+1.6*s,z)))
		for k in range(3):
			var p := Vector3(x+rng.randf_range(-0.6,0.6)*s,h+(3.2+k*0.65)*s,z+rng.randf_range(-0.6,0.6)*s)
			leaves.append(Transform3D(Basis.IDENTITY.scaled(Vector3(1.5,1.1,1.5)*s),p))
	for i in range(140):
		var x := rng.randf_range(-80,80)
		var z := rng.randf_range(-80,80)
		var h := height_at(x,z)
		if h > -1.5:
			var s := rng.randf_range(0.25,1.2)
			rocks.append(Transform3D(Basis.IDENTITY.scaled(Vector3(s*1.5,s,s)),Vector3(x,h,z)))
	batch(trunk,mat_wood,trunks)
	batch(crown,mat_leaf,leaves)
	batch(crown,mat_rock,rocks)

func make_player() -> void:
	player = CharacterBody3D.new()
	add_child(player)
	var x := 23.0
	var z := 20.0
	player.position = Vector3(x,height_at(x,z)+2.0,z)
	var col := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.8
	col.shape = capsule
	player.add_child(col)
	pivot = Node3D.new()
	pivot.position.y = 0.65
	player.add_child(pivot)
	var cam := Camera3D.new()
	cam.fov = 75
	cam.current = true
	pivot.add_child(cam)

func ring(parent: Control, center: Vector2, radius: float) -> Line2D:
	var l := Line2D.new()
	l.width = 3
	l.default_color = Color(1,1,1,0.55)
	for i in range(33):
		var a := TAU*i/32.0
		l.add_point(center+Vector2(cos(a),sin(a))*radius)
	parent.add_child(l)
	return l

func make_hud() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	hud_root = Control.new()
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(hud_root)
	layout_hud()
	get_viewport().size_changed.connect(layout_hud)

func layout_hud() -> void:
	for child in hud_root.get_children():
		child.queue_free()
	var size := get_viewport().get_visible_rect().size
	stick_base = Vector2(120,size.y-120)
	stick_ring = ring(hud_root,stick_base,75)
	stick_dot = ring(hud_root,stick_base,25)
	jump_ring = ring(hud_root,Vector2(size.x-105,size.y-110),48)
	var jump_label := Label.new()
	jump_label.text = "JUMP"
	jump_label.position = Vector2(size.x-133,size.y-123)
	jump_label.add_theme_font_size_override("font_size",20)
	hud_root.add_child(jump_label)
	var cross := Label.new()
	cross.text = "+"
	cross.position = size/2-Vector2(7,14)
	cross.add_theme_font_size_override("font_size",24)
	hud_root.add_child(cross)
	hint = Label.new()
	hint.text = "NATURE WORLD  |  Explore"
	hint.position = Vector2(20,18)
	hint.add_theme_font_size_override("font_size",20)
	hud_root.add_child(hint)

func _input(e: InputEvent) -> void:
	if not is_instance_valid(player): return
	var size := get_viewport().get_visible_rect().size
	if e is InputEventScreenTouch:
		if e.pressed:
			if e.position.distance_to(Vector2(size.x-105,size.y-110)) < 65:
				jump_requested = true
				jump_touch = e.index
			elif e.position.x < size.x*0.42 and e.position.y > size.y*0.48 and move_touch == -1:
				move_touch = e.index
				update_stick(e.position)
			elif look_touch == -1:
				look_touch = e.index
		else:
			if e.index == move_touch:
				move_touch = -1
				stick = Vector2.ZERO
				if is_instance_valid(stick_dot): stick_dot.position = Vector2.ZERO
			if e.index == look_touch: look_touch = -1
			if e.index == jump_touch: jump_touch = -1
	elif e is InputEventScreenDrag:
		if e.index == move_touch: update_stick(e.position)
		elif e.index == look_touch: rotate_view(e.relative)
	elif e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_RIGHT: dragging = e.pressed
	elif e is InputEventMouseMotion and dragging:
		rotate_view(e.relative)

func update_stick(pos: Vector2) -> void:
	stick = (pos-stick_base).limit_length(75)/75.0
	if is_instance_valid(stick_dot): stick_dot.position = stick*75

func rotate_view(delta: Vector2) -> void:
	yaw -= delta.x*0.003
	pitch = clampf(pitch-delta.y*0.003,-1.3,1.3)
	player.rotation.y = yaw
	pivot.rotation.x = pitch

func _physics_process(delta: float) -> void:
	if not is_instance_valid(player): return
	var k := Vector2(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W)))
	var direction := (stick+k).limit_length(1)
	var velocity := player.velocity
	var world_dir := player.basis * Vector3(direction.x,0,direction.y)
	velocity.x = world_dir.x*5.0
	velocity.z = world_dir.z*5.0
	if not player.is_on_floor(): velocity.y -= 18.0*delta
	if (jump_requested or Input.is_key_pressed(KEY_SPACE)) and player.is_on_floor(): velocity.y = 6.0
	jump_requested = false
	player.velocity = velocity
	player.move_and_slide()
