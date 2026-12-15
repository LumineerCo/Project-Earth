## Live third-person camera, lighting, residents and traffic for one district.
extends "res://scripts/world/Streets.gd"
class_name IslandWorld

const Actors = preload("res://scripts/world/StreetActors.gd")
var camera := Camera3D.new()
var sun := DirectionalLight3D.new()
var env := Environment.new()
var avatar: Node3D
var motor: Node3D
var people: Array[Node3D] = []
var traffic: Array[Node3D] = []
var birds: Array[Node3D] = []
var foxes: Array[Node3D] = []
var paint := -1
var tick := 0.0
var inertia := 0.0
var city_preview := false
var preview := true
var yaw := 0.83
var pitch := 0.155
var distance := 3.92
var boom := 3.92
var step_phase := 0.0
var last_position := Vector2.ZERO
var guide: Node3D
var deer: Node3D
var pet: Node3D
var garden: Node3D
var studio: Node3D
var model_view: Node3D
var turn := 0.0
var close_up := false
var actor_destination := ""
var resident_index := -1
var meeting := Vector3.ZERO

func construct(model: IslandLife) -> void:
	build_city(model)
	var sky := WorldEnvironment.new()
	sky.environment = env
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var pano := PanoramaSkyMaterial.new()
	pano.panorama = preload("res://art/day.webp")
	env.sky.sky_material = pano
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_energy = 0.49
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.fog_enabled = true
	env.fog_light_color = Color("#bcd5e5")
	env.fog_sky_affect = 0.08
	add_child(sky)
	sun.rotation_degrees = Vector3(-43,34,0)
	sun.shadow_enabled = life.state.shadows
	sun.directional_shadow_max_distance = 48
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_split_1 = 0.28
	sun.shadow_bias = 0.035
	sun.shadow_normal_bias = 1.1
	add_child(sun)
	camera.near = 0.06
	camera.far = 248
	add_child(camera)
	camera.current = true
	for key in life.region.points:
		var p := life.point(key)
		var ring := MeshInstance3D.new()
		var mesh := TorusMesh.new()
		mesh.inner_radius = 1.17
		mesh.outer_radius = 1.229
		mesh.ring_segments = 6
		mesh.rings = 36
		ring.mesh = mesh
		ring.position = Vector3(p.x,0.16,p.y)
		ring.material_override = _mat("#ffd277" if key=="landmark" else "#48dcbe")
		ring.material_override.emission_enabled = true
		ring.material_override.emission = ring.material_override.albedo_color
		ring.material_override.emission_energy_multiplier = 0.34
		add_child(ring)
		if key=="dispatch":
			guide = Actors.person(self,[2,1,4,3][int(life.state.region)])
			guide.position = Vector3(p.x,0.122,p.y-0.35)
	avatar = Actors.person(self,-1,life.state.plus)
	avatar.rotation.y = yaw+PI
	last_position = life.pos
	vehicle_update()
	for i in 8:
		var citizen := Actors.person(self,i+1)
		citizen.add_to_group("npcs")
		people.append(citizen)
	_create_traffic()
	refresh_extras()
	advance(0,Vector2.ZERO,0)

func _create_traffic() -> void:
	for i in 6:
		var auto := Actors.car(self,VEHICLES[i%5],i%3==1)
		auto.add_to_group("vehicles")
		traffic.append(auto)
	if life.state.region==0:
		# Kerbside parking belongs to the same collision map as the street lots.
		var parked := Actors.car(self,"#8b3026")
		parked.position = Vector3(-23,0.052,3.02)
		parked.rotation.y = PI/2
		walls.append(Rect2(-25.22,2.06,4.44,1.92))
	for i in 8:
		var bird: Node3D = Actors.GULL.instantiate()
		add_child(bird)
		if i<5:
			var shape: MeshInstance3D = bird.get_node("Gull")
			var shade: StandardMaterial3D = shape.mesh.surface_get_material(0).duplicate()
			shade.albedo_color = Color(["#98aab2","#fffffa","#5e4737","#cba675"][int(life.state.region)])
			shape.set_surface_override_material(0,shade)
			bird.scale *= [0.63,1.0,1.24,0.71][int(life.state.region)]
		birds.append(bird)
	for i in 2:
		foxes.append(Actors.fox(self,0.38*i))
	deer = preload("res://art/Doe.glb").instantiate()
	add_child(deer)

func vehicle_update() -> void:
	if paint != int(life.state.paint):
		if motor:
			remove_child(motor)
			motor.queue_free()
		paint = int(life.state.paint)
		motor = Actors.car(self,IslandLife.PAINT[paint],life.state.plus.wagon)
		motor.rotation.y = avatar.rotation.y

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


func orbit(delta: Vector2) -> void:
	yaw = wrapf(yaw-delta.x*0.005,-PI,PI)
	pitch = clampf(pitch+delta.y*0.004,-0.21,1.08)

func heading(input: Vector2) -> Vector2:
	return input.rotated(-yaw)

func _camera(p: Vector3, dt: float) -> void:
	if preview:
		camera.fov = 54
		camera.position = Vector3(11+cos(tick*0.065)*1.3,3.4,-2.1)
		camera.look_at(Vector3(-6,2.5,-5.3))
		return
	var car: bool = life.state.driving
	camera.fov = 59 if car else 55
	var aim := p+Vector3.UP*(1.34 if car else 1.07)
	var back := Vector3(sin(yaw)*cos(pitch),sin(pitch),cos(yaw)*cos(pitch))
	var limit := distance+(2.4 if car else 0.0)
	if back.y<0:
		limit = minf(limit,(aim.y-0.35)/-back.y)
	limit = geometry_limit(Vector2(back.x,back.z),limit)
	# Cast the camera arm against the same lot and trunk footprints used for motion.
	var flat := Vector2(back.x,back.z)
	for rect in walls:
		var region := rect.grow(0.41)
		var point := Vector2(aim.x,aim.z)
		var far := point+flat*limit
		if not region.has_point(far) and not Rect2(point,Vector2.ZERO).expand(far).intersects(region,true):
			continue
		var hit := 0.12
		while hit<limit:
			if region.has_point(point+flat*hit):
				limit = maxf(0.31,hit-0.12)
				break
			hit += 0.12
	for loc in trunks:
		var rel := loc-life.pos
		var along := rel.dot(flat)/flat.length_squared()
		if along>0 and along<limit+0.45 and (rel-flat*along).length()<0.48:
			limit = minf(limit,maxf(0.32,along-0.5))
	boom = minf(limit,lerpf(boom,limit,1.0-exp(-9*dt))) if dt>0 else limit
	camera.position = aim+back*boom
	camera.look_at(aim)
	avatar.visible = not car and boom>0.72
	motor.visible = car and boom>2.3
	for vehicle in traffic:
		var delta := vehicle.position-p
		var along := delta.dot(back)
		vehicle.visible = not (along>-0.7 and along<boom+1.2 and absf(delta.dot(camera.basis.x))<1.55)
	if not motor.visible and car:
		camera.position.y = maxf(camera.position.y,1.66)

func geometry_limit(_dir: Vector2,limit: float) -> float:
	return limit

func _wildlife() -> void:
	var trail := life.point("park")
	for i in foxes.size():
		var a := tick*0.285+i*PI
		var v := Vector2(48*signf(trail.x),48*signf(trail.y))
		foxes[i].position = Vector3(v.x+sin(a)*6.1,0.15,v.y+cos(a)*5.8)
		foxes[i].rotation.y = a+PI*0.5
	var site := Vector2(48*signf(trail.x),48*signf(trail.y))
	var t := tick*0.174+1.54
	deer.position = Vector3(site.x+sin(t)*4.5,0.149,site.y+cos(t)*3.32)
	deer.rotation.y = atan2(4.5*cos(t),-3.32*sin(t))
	deer.get_node("Neck").rotation.x = 0.12+0.11*sin(tick*2.52)
	for j in 4:
		deer.get_node("Leg"+str(j)).rotation.x = 0.167*sin(tick*4.44)*(1.0 if j in [1,2] else -1.0)
	for i in birds.size():
		var a := tick*0.61+i*1.26
		if i<5:
			birds[i].position = Vector3(trail.x+sin(a)*5.5,3.4+sin(3*a),trail.y+cos(a)*4.6)
			birds[i].rotation.y = a+PI/2
		else:
			var b := tick*0.247+i*0.34
			birds[i].position = Vector3(-12+sin(b)*27,4.65+sin(b*3),cos(b)*2.9)
			birds[i].rotation.y = atan2(cos(b)*27,-sin(b)*2.9)
		Actors.flight(birds[i],tick*6.7+i*3.4)

func advance(dt: float, direction: Vector2, jump: float) -> void:
	tick += dt
	var pos := life.pos
	var pavement := true
	for axis in ROADS:
		if absf(pos.x-axis)<4.23 or absf(pos.y-axis)<4.23:
			pavement = false
	var p := Vector3(pos.x,0.122 if pavement and not life.city else 0.052,pos.y)
	vehicle_update()
	avatar.position = p+Vector3.UP*jump
	motor.position = p
	if direction.length_squared()>0.01:
		var facing := atan2(direction.x,direction.y)
		avatar.rotation.y = lerp_angle(avatar.rotation.y,facing,1-exp(-dt*17))
		motor.rotation.y = avatar.rotation.y
	var travelled := pos.distance_to(last_position)
	last_position = pos
	var stride := clampf(travelled/maxf(dt,0.001)/3.1,0,1)
	step_phase += minf(travelled*3.28,dt*16.8)
	inertia = lerpf(inertia,stride,1.0-exp(-dt/0.08))
	Actors.pose(avatar,step_phase if inertia>0.01 else tick*1.5,inertia,jump,tick,0.0,1.0-PlayerStats.get_stat("stamina")/PlayerStats.max_stats.stamina)
	_follow(dt,p)
	Actors.roll(motor,travelled)
	_environment(dt,p)
	var d := p-guide.position
	guide.rotation.y = atan2(d.x,d.z) if d.length()<6 else 0.0
	Actors.pose(guide,tick*1.42,0,0,tick,1.0 if d.length()<5 else 0.0)
	_people(dt,p)
	_lighting()
	_camera(p,dt)

func _environment(_dt: float,_p: Vector3) -> void:
	_ferry_update()

func _people(dt: float,p: Vector3) -> void:
	for i in traffic.size():
		var lead := 1 if i%2==0 else -1
		var line := float(ROADS[i%3])+lead*1.9
		var along := (fmod(tick*6.5+i*21+35,116.0)-58.0)*lead
		traffic[i].position = Vector3(line,0.052,along) if i<3 else Vector3(along,0.052,line)
		traffic[i].rotation.y = (0 if i<3 else PI/2)+(PI if lead<0 else 0.0)
		Actors.roll(traffic[i],dt*6.5)
	_assign_story()
	for i in people.size():
		var hour := WorldTime.get_hour()
		var line := float(ROADS[i%3])+(-5.1 if i%2 else 5.1)
		var t := (WorldTime.get_total_seconds()/120.0+i*13.0)*0.036
		var walk := sin(t)*51
		var moving := absf(cos(t))
		if hour>=20 or hour<6:
			walk = 14.0+4.0*(i%4)
			moving = 0
		elif hour>=9 and hour<15:
			walk = -12.0+(i%4)*6.0
			moving = 0
		var destination := Vector3(line,0.12,walk) if i<4 else Vector3(walk,0.12,line)
		var citizen := people[i]
		if i==resident_index:
			destination = meeting
			moving = 0
		var toward := p-citizen.position
		var facing := (0.0 if i<4 else PI/2)+(PI if cos(t)<0 else 0.0)
		if toward.length()<2.6 and not life.state.driving and i!=resident_index:
			moving = 0
		elif dt==0 or i==resident_index or citizen.position.distance_to(destination)>15 and toward.length()>12:
			citizen.position = destination
		else:
			var prev := citizen.position
			citizen.position = prev.move_toward(destination,dt*1.95)
			var step := citizen.position-prev
			if step.length()>0.001:
				facing = atan2(step.x,step.z)
				moving = clampf(step.length()/maxf(0.001,dt*1.9),0,1)
		toward = p-citizen.position
		if toward.length()<3.2 and moving<0.2:
			facing = atan2(toward.x,toward.z)
		citizen.rotation.y = lerp_angle(citizen.rotation.y,facing,1-exp(-dt*10)) if dt>0 else facing
		people[i].visible = people[i].position.distance_squared_to(p)<2800
		if people[i].position.distance_squared_to(p)<1450:
			Actors.pose(people[i],tick*(7.8 if moving>0 else 1.5)+i,0.77*moving,0)
	_wildlife()

func _lighting() -> void:
	var day := clampf(sin((WorldTime.get_day_progress()-0.25)*TAU)*1.6,0,1)
	var wet := life.weather()=="Rain"
	sun.light_energy = 0.065+day*(0.43 if wet else 1.04)
	sun.rotation_degrees.x = -15.0-day*32.0
	sun.rotation_degrees.y = 32.0+(WorldTime.get_day_progress()-0.5)*128.0
	sun.light_color = Color("#ffad7a").lerp(Color("#fff1db"),day)
	sun.shadow_enabled = life.state.shadows
	env.ambient_light_color = Color("#455587").lerp(Color("#c9d6e5"),day)
	env.background_energy_multiplier = 0.12+day*(0.54 if wet else 1.06)
	env.fog_density = 0.026 if life.weather()=="Mist" else 0.0037
	env.fog_light_energy = 0.19+day*0.74
	nightglass.emission_energy_multiplier = 2.4*(1-day)
	for light in street_lights:
		light.visible = day<0.69
		light.light_energy = (1-day)*4.1

func _ferry_update() -> void:
	ferry.rotation.y = 0.15
	ferry.rotation.z = 0.021*sin(tick*0.71)
	ferry.position = Vector3(74,-0.23+0.087*sin(tick),fmod(tick*3,128)-64 if life.state.finished else -38.0)

func refresh_extras() -> void:
	var e: Dictionary = life.state.plus
	if pet:
		pet.queue_free()
		pet = null
	if e.pet=="fox":
		pet = Actors.fox(self,0)
		pet.scale *= 0.66
	elif e.pet=="fawn":
		pet = preload("res://art/Doe.glb").instantiate()
		pet.scale *= 0.69
		add_child(pet)
	if pet:
		pet.position = avatar.position
	if garden:
		garden.queue_free()
		garden = null
	if e.garden:
		garden = Node3D.new()
		add_child(garden)
		var addr := life.point("home")
		garden.position = Vector3(addr.x,0.12,addr.y)
		for side in [-1,1]:
			var base := Vector3(side*1.68,0,0)
			cylinder(garden,base+Vector3.UP*0.26,0.24,0.52,"#a24f34",0.37)
			cylinder(garden,base+Vector3.UP*0.52,0.39,0.10,"#dc8352")
			for j in 12:
				var angle := j*2.4
				var sprig := base+Vector3(0.27*sin(angle),0.72+0.09*sin(2*angle),0.27*cos(angle))
				var leaf := part(garden,sprig,Vector3(0.12,0.5,0.07),"#5d863c" if j%2 else "#8daf54")
				leaf.rotation = Vector3(0.7,angle,0)
				if j%2:
					cylinder(garden,sprig+Vector3.UP*0.21,0.096,0.12,"#ffc649",0.061)
	paint = -1
	vehicle_update()

func _follow(dt: float, p: Vector3) -> void:
	if not pet:
		return
	pet.visible = not life.state.driving
	if not pet.visible:
		pet.position = p
		return
	var delta := p-pet.position
	var length := delta.length()
	var placed := false
	if length > 4.0 or length < 0.35:
		for i in 8:
			var side := Vector2.RIGHT.rotated(i*PI/4)
			if can_enter(life.pos+side*1.32,0.32):
				pet.position = p+Vector3(side.x,0,side.y)*1.32
				placed = true
				break
	elif length>1.32:
		var goal := pet.position.move_toward(p,minf(length-1.30,dt*5.8))
		if can_enter(Vector2(goal.x,goal.z),0.26):
			pet.position = goal
			pet.rotation.y = lerp_angle(pet.rotation.y,atan2(delta.x,delta.z),1-exp(-dt*9))
			placed = true
	if life.state.plus.pet=="fox":
		pet.get_node("AnimationPlayer").speed_scale = 1.6 if placed else 0.0
	else:
		pet.get_node("Neck").rotation.x = 0.09*sin(tick*2)
		for j in 4:
			pet.get_node("Leg"+str(j)).rotation.x = (0.27 if placed else 0.0)*sin(tick*12)*(1 if j in [1,2] else -1)

func replace_avatar() -> void:
	var old := avatar
	avatar = Actors.person(self,-1,life.state.plus)
	avatar.position = old.position
	avatar.rotation = old.rotation
	old.get_node("Skeleton3D/Walker").mesh = null
	remove_child(old)
	old.queue_free()
	WorldInspector.set_player(avatar)

func present(style: Dictionary) -> void:
	if not studio:
		studio = Node3D.new()
		add_child(studio)
		studio.position.y = 90
		part(studio,Vector3(0,1,-3),Vector3(30,14,0.1),"#315562")
		part(studio,Vector3(0,-0.18,0),Vector3(28,0.1,14),"#344e58")
		cylinder(studio,Vector3(0,-0.078,0),0.72,0.14,"#182f3a")
		cylinder(studio,Vector3(0,-0.01,0),0.725,0.018,"#69dece")
		for i in 2:
			var light := OmniLight3D.new()
			studio.add_child(light)
			light.position = Vector3(1.6,2.2,-1.35) if i else Vector3(-1.5,2.6,2)
			light.omni_range = 6
			light.light_color = Color("#9ae3ff") if i else Color("#fff2df")
			light.light_energy = 1.55 if i else 1.85
	if model_view:
		model_view.get_node("Skeleton3D/Walker").mesh = null
		studio.remove_child(model_view)
		model_view.queue_free()
	studio.set_meta("city",city_preview if preview else life.city)
	model_view = Actors.person(studio,-1,style)
	studio.visible = true
	sun.light_energy = 0.32
	env.ambient_light_color = Color("#d9e3ee")
	env.fog_density = 0.002
	showcase(0.0)

func showcase(dt: float) -> void:
	tick += dt
	camera.fov = 38
	var depth := 1.22 if close_up else 3.33
	var look_y := ((1.51 if model_view.scene_file_path.ends_with("Aman.glb") else 1.43)*model_view.scale.y) if close_up else 0.955
	var width := get_viewport().get_visible_rect().size
	var offset := 320.0*2*tan(deg_to_rad(camera.fov*0.5))*depth/width.y
	camera.position = studio.position+Vector3(offset,look_y,depth)
	camera.rotation = Vector3.ZERO
	model_view.rotation.y = turn+0.09*sin(tick*0.8)
	Actors.pose(model_view,tick*1.4,0,0,tick,0.25)

func leave_studio() -> void:
	if studio:
		studio.visible = false
		advance(0,Vector2.ZERO,0)

func _assign_story() -> void:
	# Assign the speaking resident to the current errand, without spawning a duplicate.
	var active: bool = life.story_running() and life.state.job==""
	var mark := str(life.state.plus.serial)+"/"+str(life.state.plus.stage) if active else ""
	if mark!=actor_destination:
		actor_destination = mark
		resident_index = -1
		if active:
			var story := IslandTales.offer(life)
			resident_index = life.data.residents.find(story.npc)
			var center := life.point(story.goal)
			for a in 8:
				var at := center+Vector2.RIGHT.rotated(a*PI/4)*1.45
				if can_enter(at,0.45):
					meeting = Vector3(at.x,0.12,at.y)
					break
