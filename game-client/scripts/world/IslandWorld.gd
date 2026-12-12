## IslandWorld.gd
## Build one island at a time, batching static scenery per lot for culling.
## Stages 3 and 5
extends Node3D
class_name IslandWorld

const ROADS := [-32, 0, 32]
const LOTS := [-48, -16, 16, 48]
const WALLS := ["#ffd9ac","#eb856d","#f1b66d","#e9ede5","#78b9bd","#f3cb98"]
const TEAL := "#175267"
const INK := "#153541"
const WHITE := "#fff5df"
const VEHICLES := ["#f48854","#56b5be","#f5ce6e","#eeeadd","#4975a0"]
var life: IslandLife
var camera := Camera3D.new()
var sun := DirectionalLight3D.new()
var env := Environment.new()
var avatar: Node3D
var motor: Node3D
var beacon: MeshInstance3D
var ferry: Node3D
var people: Array[Node3D] = []
var traffic: Array[Node3D] = []
var birds: Array[Node3D] = []
var lots: Array[Node3D] = []
var walls: Array[Rect2] = []
var trunks: Array[Vector2] = []
var shapes := {}
var paint := -1
var rng := RandomNumberGenerator.new()
var tick := 0.0
var preview := true
var gold := StandardMaterial3D.new()
var batch: Array[Array] = []
var box_mesh := BoxMesh.new()
var greens := ["#479679", "#67b86f", "#a0c854"]

func construct(model: IslandLife) -> void:
	life = model
	rng.seed = 226 + int(life.state.region)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	box_mesh.material = material
	var sky := WorldEnvironment.new()
	sky.environment = env
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#a5dfed")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#fff5eb")
	env.ambient_light_energy = 0.40
	env.fog_enabled = true
	env.fog_light_color = Color("#badfe5")
	env.fog_density = 0.004
	add_child(sky)
	sun.rotation_degrees = Vector3(-52, -38, 0)
	sun.shadow_enabled = life.state.shadows
	sun.directional_shadow_max_distance = 75
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(sun)
	camera.far = 350
	camera.current = true
	add_child(camera)
	_land()
	for x in LOTS:
		for z in LOTS:
			_block(x,z)
	_waterfront()
	for key in life.region.points:
		var p := life.point(key)
		var signpost := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.height = 0.10
		mesh.top_radius = 1.25
		mesh.bottom_radius = 1.35
		mesh.radial_segments = 20
		signpost.mesh = mesh
		signpost.position = Vector3(p.x,0.13,p.y)
		signpost.material_override = _mat("#f2ca61" if key == "landmark" else "#3cd6bb")
		add_child(signpost)
		if key == "dispatch":
			var host := person(life.region.color)
			host.position = signpost.position + Vector3(0,0,-0.75)
	avatar = person("#f56639", true)
	vehicle_update()
	for i in 8:
		var citizen := person(WALLS[i%6])
		citizen.add_to_group("npcs")
		people.append(citizen)
	for i in 6:
		var auto := car(VEHICLES[i%5])
		auto.add_to_group("vehicles")
		traffic.append(auto)
	for i in 5:
		var bird := Node3D.new()
		add_child(bird)
		part(bird, Vector3.ZERO,Vector3(0.22,0.2,0.6),WHITE)
		for side in [-1,1]:
			var wing := part(bird,Vector3(side*0.38,0,0),Vector3(0.64,0.09,0.3),INK)
			wing.rotation.z = side * 0.35
		birds.append(bird)
	beacon = MeshInstance3D.new()
	var diamond := CylinderMesh.new()
	diamond.radial_segments = 4
	diamond.top_radius = 0.65
	diamond.bottom_radius = 0
	diamond.height = 1.2
	beacon.mesh = diamond
	gold.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gold.albedo_color = Color("#ffcc4e")
	beacon.material_override = gold
	add_child(beacon)
	advance(0, Vector2.ZERO, 0)

func _mat(hex: String) -> StandardMaterial3D:
	if not shapes.has(hex):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(hex)
		shapes[hex] = mat
	return shapes[hex]

func part(parent: Node3D, at: Vector3, size: Vector3, color: String) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = box_mesh
	node.material_override = _mat(color)
	node.scale = size
	node.position = at
	parent.add_child(node)
	return node

func block(x: float,y: float,z: float,w: float,h: float,d: float,hex: String,angle: float = 0) -> void:
	var basis := Basis(Vector3.UP,angle).scaled_local(Vector3(w,h,d))
	batch.append([Transform3D(basis,Vector3(x,y,z)),Color(hex)])

func flush(parent: Node3D) -> void:
	if batch.is_empty():
		return
	var group := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = box_mesh
	mm.instance_count = batch.size()
	for i in batch.size():
		mm.set_instance_transform(i,batch[i][0])
		mm.set_instance_color(i,batch[i][1])
	group.multimesh = mm
	parent.add_child(group)
	batch.clear()

func _land() -> void:
	block(0,-1.5,0,480,2,480,life.region.coast)
	block(0,-0.72,0,125,1.4,125,"#f2dca9")
	block(0,-0.2,0,120,0.4,120,life.region.ground)
	for i in 350:
		block(rng.randf_range(63,99),-0.45,rng.randf_range(-70,30),rng.randf_range(0.5,3.7),0.025,0.16,"#bae6dc" if i%3==0 else "#369eaf",0.1)
	for i in 410:
		var x := rng.randf_range(-159,159)
		var z := rng.randf_range(-159,159)
		if maxf(absf(x),absf(z)) > 63:
			block(x,-0.48,z,rng.randf_range(0.9,4.2),0.02,0.2,"#94dede")
	for axis in 2:
		for line in ROADS:
			lane(axis,line,0,12,120,0.02,"#ded8c5")
			lane(axis,line,0,8.4,120,0.035,"#424f5a")
			for side in [-1,1]:
				for start in [-46,-16,16,46]:
					lane(axis,line+side*3.9,start,0.12,20,0.053,"#e6e4d8")
				for cross in ROADS:
					for k in range(-3,4):
						lane(axis,line+k,cross+side*5.1,0.48,1.5,0.054,"#f9f5de")
			for mark in range(-58,59,4):
				if abs(mark) > 6 and abs(abs(mark)-32) > 6:
					lane(axis,line,mark,0.16,1.65,0.05,"#ffd477")
	flush(self)
	# Ordered horizons stay outside the playable footprint.
	for i in 32:
		var a := i*TAU/32
		var mass := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.bottom_radius = 30
		cone.top_radius = 2
		cone.radial_segments = 7
		cone.height = rng.randf_range(16,55) if life.state.region == 2 else rng.randf_range(6,21)
		mass.mesh = cone
		mass.position = Vector3(cos(a)*136,0,sin(a)*136)
		mass.material_override = _mat("#98acb7" if life.state.region == 2 else "#559c96")
		add_child(mass)

func lane(axis: int, line: float, along: float, width: float, length: float, y: float, hex: String) -> void:
	if axis == 0:
		block(line,y,along,width,0.015,length,hex)
	else:
		block(along,y,line,length,0.015,width,hex)

func _block(x: int,z: int) -> void:
	var lot := Node3D.new()
	add_child(lot)
	lot.position = Vector3(x,0,z)
	var field: bool = life.state.region == 3 and abs(x) == 48
	var park: bool = life.point("park").distance_to(Vector2(x,z)) < 16 or field
	if life.point("landmark").distance_to(Vector2(x,z)) < 15:
		park = true
	if park:
		block(0,0.04,0,19,0.08,19,life.region.ground)
		if field:
			for j in 8:
				block(j*2-7,0.13,0,1.45,0.2,15,"#b98149")
				for k in 7:
					block(j*2-7,0.54,2*k-6,0.64,0.8,0.65,"#f3cd60" if k%2 else "#90bd48",0.45)
		else:
			block(0,0.09,0,18,0.06,2,"#efce99")
			block(0,0.09,0,2,0.06,18,"#efce99")
	else:
		var height := rng.randf_range(4.0,7.5)
		if life.state.region == 0:
			height += rng.randf_range(0,6)
		var wall: String = WALLS[rng.randi_range(0,5)]
		var accent: String = life.region.color
		block(0,height/2,0,15,height,15,wall)
		block(0,0.55,0,15.25,1,15.25,TEAL)
		block(0,height,0,15.65,0.42,15.65,WHITE)
		block(0,height+0.25,0,14.8,0.2,14.8,TEAL)
		block(-3,height+0.95,2,4,1.35,3,wall)
		block(-3,height+1.7,2,4.25,0.18,3.25,WHITE)
		block(3,height+0.55,-3,4.0,0.36,2.5,"#356384")
		for side in [-1,1]:
			block(0,1.45,7.56*side,2.1,2.9,0.17,INK)
			for i in 9:
				block(i*0.72-2.88,3.15,8.15*side,0.74,0.36,1.52,accent if i%2 else WHITE)
			for floor_y in range(2,int(height),3):
				for k in [-5.5,-2.9,2.9,5.5]:
					block(k,floor_y,7.52*side,1.72,1.9,0.16,TEAL)
					block(k,floor_y+0.58,7.62*side,1.52,0.48,0.08,"#8eccdd")
					block(k,floor_y-1,7.62*side,2.1,0.14,0.38,WHITE)
					block(7.52*side,floor_y,k,0.16,1.76,1.8,TEAL)
					block(7.62*side,floor_y+0.45,k,0.09,0.45,1.55,"#8eccdd")
		walls.append(Rect2(x-7.6,z-7.6,15.2,15.2))
		lot.set_meta("height",height)
		lots.append(lot)
	flush(lot)
	for dx in [-9,9]:
		for dz in [-9,9]:
			var loc := Vector2(x+dx,z+dz)
			var free := true
			for key in life.region.points:
				if loc.distance_to(life.point(key)) < 3.2:
					free = false
			if free:
				tree(loc)
	if park and not field:
		tree(Vector2(x+4,z+4))
		tree(Vector2(x-5,z-4))
	block(x+9.6,1.85,z,0.16,3.7,0.16,INK)
	block(x+9.6,3.8,z,0.7,0.45,0.7,"#ffdf82")
	flush(self)

func tree(loc: Vector2) -> void:
	var x := loc.x
	var z := loc.y
	trunks.append(loc)
	block(x,1.4,z,0.45,2.8,0.45,"#92563c")
	if life.state.region == 2:
		for j in 3:
			block(x,2.45+j,z,3-j*0.65,1.4,3-j*0.65,WHITE if j == 2 else "#286857",0.73)
	elif life.state.region == 1:
		for j in 5:
			var a := j*TAU/5
			block(x+sin(a),3.1,z+cos(a),0.76,0.36,2.5,greens[j%3],a)
	else:
		var shade: String = greens[rng.randi_range(0,2)]
		block(x,3.1,z,2.7,2.55,2.65,shade,0.3)
		block(x+0.65,3.75,z-0.35,1.85,1.9,1.9,"#96c967",0.9)

func _waterfront() -> void:
	var site := life.point("landmark")
	var x := site.x
	var z := site.y
	match int(life.state.region):
		0:
			block(64,0.12,z,14,0.25,4,"#b77d55")
			for i in 6:
				block(58+i*2,0.65,z-2,0.32,1.3,0.32,INK)
		1:
			for i in 5:
				block(-59,i*1.6+0.8,z,3,1.6,3,WHITE if i%2 else "#ef6042")
			block(-59,8.5,z,3.6,1,3.6,"#ffdd68")
			block(-59,9.2,z,4,0.4,4,INK)
		2:
			block(x,4,-59,0.6,8,0.6,TEAL)
			for i in 3:
				block(x,4+i*2,-59,4-i,0.35,0.5,WHITE)
		3:
			block(x+4,2,z,3.5,4,4,"#c3503f")
			block(x+4,4,z,4,0.5,4.5,WHITE)
			block(x+4,3,z+2.2,1.5,2,0.4,INK)
	if life.state.region==0:
		for j in 3:
			for i in 2:
				var bx := 56.7+j*1.7
				var bz := -42.0-i*2.0
				block(bx,0.85,bz,1.5,1.5,1.5,"#c38348")
				block(bx,0.85,bz,1.55,1.6,0.24,"#e5b779")
		for i in 3:
			block(71.5,0.7,-40+i*2,0.75,0.65,1,INK)
			block(59+i*5,1.45,-36,0.3,3,0.3,INK)
			block(59+i*5,3,-36,0.6,0.5,0.6,"#ffcc66")
		for i in 22:
			block(59+i*0.54,0.28,-38,0.45,0.14,3.85,"#d29c68")
		for i in 2:
			var sail_x := 69.0+i*7
			var sail_z := -55.0+i*3
			block(sail_x,0.12,sail_z,2,1.1,4.5,"#e96d4a" if i==0 else "#2c6480")
			block(sail_x,2,sail_z,0.14,5.2,0.14,INK)
			for j in 6:
				block(sail_x,1.2+j*0.56,sail_z+0.75-j*0.12,0.15,0.55,1.8-j*0.25,WHITE)
	flush(self)
	ferry = Node3D.new()
	add_child(ferry)
	part(ferry,Vector3.ZERO,Vector3(4,1.6,9),TEAL)
	part(ferry,Vector3(0,1,0),Vector3(4.2,0.48,9.4),WHITE)
	part(ferry,Vector3(0,2,-1),Vector3(3,1.7,4),WHITE)
	part(ferry,Vector3(0,2.25,-1),Vector3(3.1,0.74,4.1),TEAL)
	part(ferry,Vector3(0,3,-1),Vector3(3.4,0.26,4.4),"#f45b36")
	part(ferry,Vector3(0,3.6,-1.8),Vector3(0.55,1.14,0.55),INK)
	part(ferry,Vector3(0,4.1,-1.8),Vector3(0.6,0.35,0.6),"#ffbc49")
	part(ferry,Vector3(0,2.2,3.35),Vector3(0.14,2.6,0.14),TEAL)
	part(ferry,Vector3(0.6,3.4,3.35),Vector3(1.2,0.64,0.08),"#f45b36")
	for side in [-1,1]:
		for i in 4:
			part(ferry,Vector3(2*side,0.52,-3+i*2),Vector3(0.3,0.62,0.55),INK)

func person(tint: String, player := false) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	var skin: String = "#c4835b" if player else ["#9c583f","#cd8f67","#ecb88a"][rng.randi_range(0,2)]
	for side in [-1,1]:
		part(n,Vector3(side*0.16,0.42,0),Vector3(0.25,0.77,0.32),INK)
	part(n,Vector3(0,1.02,0),Vector3(0.68,0.78,0.48),tint)
	part(n,Vector3(0,1.72,0),Vector3(0.62,0.65,0.59),skin)
	part(n,Vector3(0,2,-0.07),Vector3(0.69,0.3,0.67),INK)
	for side in [-1,1]:
		part(n,Vector3(side*0.42,1,0),Vector3(0.17,0.66,0.27),skin)
		part(n,Vector3(side*0.14,1.72,0.3),Vector3(0.07,0.09,0.06),INK)
	if player:
		part(n,Vector3(0,2.14,0.03),Vector3(0.75,0.2,0.72),"#ffc244")
		part(n,Vector3(0,2.1,0.43),Vector3(0.74,0.09,0.32),"#ffc244")
		part(n,Vector3(0,1.12,-0.32),Vector3(0.58,0.56,0.29),TEAL)
		n.scale *= 1.28
	return n

func car(tint: String) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	part(n,Vector3(0,0.64,0),Vector3(1.86,0.72,3.65),tint)
	part(n,Vector3(0,1.25,-0.15),Vector3(1.67,0.62,2.1),TEAL)
	part(n,Vector3(0,1.62,-0.15),Vector3(1.74,0.18,2.19),tint)
	for side in [-1,1]:
		for axle in [-1,1]:
			part(n,Vector3(side*0.86,0.39,axle*1.1),Vector3(0.31,0.72,0.72),INK)
		part(n,Vector3(side*0.6,0.74,1.84),Vector3(0.39,0.23,0.08),WHITE)
	return n

func vehicle_update() -> void:
	if paint != int(life.state.paint):
		if motor:
			motor.queue_free()
		paint = int(life.state.paint)
		motor = car(IslandLife.PAINT[paint])

func can_enter(p: Vector2, radius: float) -> bool:
	if maxf(absf(p.x),absf(p.y)) > 59.5 - radius:
		return false
	for rect in walls:
		if rect.grow(radius).has_point(p):
			return false
	for trunk in trunks:
		if p.distance_squared_to(trunk) < (radius+0.23)*(radius+0.23):
			return false
	return true

func move(direction: Vector2, distance: float) -> float:
	var start := life.pos
	var steps := maxi(1,ceili(distance / 0.36))
	var delta := direction.limit_length() * distance / steps
	var r := 1.25 if life.state.driving else 0.42
	for i in steps:
		var p := life.pos
		if can_enter(p + Vector2(delta.x,0),r):
			p.x += delta.x
		if can_enter(p + Vector2(0,delta.y),r):
			p.y += delta.y
		life.pos = p
	return start.distance_to(life.pos)

func near_person() -> String:
	for i in people.size():
		if people[i].position.distance_to(avatar.position) < 3.0:
			return life.data.residents[i]
	return ""

func advance(dt: float, direction: Vector2, jump: float) -> void:
	tick += dt
	var p := Vector3(life.pos.x,0.12,life.pos.y)
	vehicle_update()
	avatar.visible = not life.state.driving
	motor.visible = life.state.driving
	avatar.position = p + Vector3.UP*jump
	motor.position = p
	if direction.length_squared() > 0.01:
		avatar.rotation.y = atan2(direction.x,direction.y)
		motor.rotation.y = avatar.rotation.y
	for i in 2:
		avatar.get_child(i).rotation.x = (1-2*i)*sin(tick*13)*direction.length()*0.58
	var marker := life.point(life.target())
	beacon.position = Vector3(marker.x,3.5+0.2*sin(tick*3),marker.y)
	beacon.rotation.y = tick
	beacon.visible = not preview
	ferry.position = Vector3(74,0.1*sin(tick),fmod(tick*3,128)-64 if life.state.finished else -38.0)
	for i in traffic.size():
		var lead := 1 if i%2 == 0 else -1
		var line := float(ROADS[i%3]) + lead*1.9
		var along := (fmod(tick*6.5 + i*21,116.0)-58.0)*lead
		traffic[i].position = Vector3(line,0.12,along) if i<3 else Vector3(along,0.12,line)
		traffic[i].rotation.y = (0 if i<3 else PI/2) + (PI if lead < 0 else 0.0)
	for i in people.size():
		var hour := WorldTime.get_hour()
		var line := float(ROADS[i%3]) + (-5.1 if i%2 else 5.1)
		var t := (WorldTime.get_total_seconds()/120.0+i*13.0)*0.07
		var walk := sin(t)*51
		if hour >= 20 or hour < 6:
			walk = 14.0 + 4.0*(i%4)
		elif hour >= 9 and hour < 15:
			walk = -12.0 + (i%4)*6.0
		people[i].position = Vector3(line,0.12,walk) if i<4 else Vector3(walk,0.12,line)
		people[i].rotation.y = (0.0 if i<4 else PI/2) + (PI if cos(t)<0 else 0.0)
	var trail := life.point("park")
	for i in birds.size():
		var a := tick*0.62+i*1.26
		birds[i].position = Vector3(trail.x+sin(a)*6,4.8+sin(3*a),trail.y+cos(a)*5)
		birds[i].rotation.y = a+PI/2
	var day := clampf(sin((WorldTime.get_day_progress()-0.25)*TAU)*1.6,0,1)
	sun.light_energy = 0.12+day*0.58
	sun.light_color = Color("#f8b088").lerp(Color("#fff3db"),day)
	sun.shadow_enabled = life.state.shadows
	env.ambient_light_color = Color("#7791bf").lerp(Color("#fff6ed"),day)
	env.fog_density = 0.007 if life.weather() == "Mist" else 0.0012
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 35.0 if life.state.driving else 25.5
	camera.position = p+Vector3(0,29,25)
	if preview:
		camera.size = 51
		camera.position = Vector3(77,31,-2)
		camera.look_at(Vector3(50,0,-34))
	else:
		camera.look_at(p)
	for lot in lots:
		var diff: Vector3 = lot.position-p
		lot.visible = preview or not (abs(diff.x) < 8 and diff.z > 0 and diff.z < 8.5+float(lot.get_meta("height"))*0.9)
