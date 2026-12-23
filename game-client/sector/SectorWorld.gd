## Noida • Physical street mesh and playable layer. Buildings without tagged heights
## use estimated storeys. Shopfronts, rolling stock and stops are fictional sets.
class_name SectorWorld
extends IslandWorld

var geo := MapSurface.new()
var train := Node3D.new()
var drops := MultiMeshInstance3D.new()
var lod_clock := PackedFloat32Array()
var last_rain := false

func build_city(model: IslandLife) -> void:
	life = model
	set_meta("city",true)
	city_preview = true
	yaw = 0.32
	pitch = -0.075
	rng.seed = 6363
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.66
	box_mesh.material = mat
	textured(self,Vector3(0,-0.21,15),Vector3(1850,0.42,1490),fabric("grass",7,"#aaa88c"))
	geo.build(self)
	_station()
	_row()
	_weather()
	_street_details()
	_park_expansion()
	_footsteps()
	lod_clock.resize(Noida.LOCALS.size())

func signboard(at: Vector3,caption: String,angle: float,scale_px: float) -> void:
	var sign_label := Label3D.new()
	sign_label.position = at
	sign_label.text = caption
	sign_label.rotation.y = angle
	sign_label.pixel_size = scale_px
	sign_label.font_size = 64
	sign_label.outline_size = 3
	sign_label.modulate = Color("#fff9df")
	sign_label.visibility_range_end = 86
	add_child(sign_label)

func _station() -> void:
	# Centreline approximation along the platform, with individual columns.
	for z in range(-242,311,20):
		var x := -590.0-0.063*z
		block(x,6.24,z,8.3,1.14,20.03,"#bbb4a6",-0.063)
		for side in [-1,1]:
			block(x+side*4.06,6.94,z,0.23,0.72,20.03,"#d4cebd",-0.063)
			block(x+side*3.99,6.02,z,0.39,0.24,20.03,"#1c67a5",-0.063)
		block(x,5.21,z,6.3,0.97,2.35,"#aaa595")
		block(x,2.4,z,1.8,4.83,1.9,"#b7afa3")
		walls.append(Rect2(x-0.9,z-0.95,1.8,1.9))
	for i in range(10):
		var z := -5.0-i*6.0
		var x := -590-0.063*z
		block(x,11.92,z,13.4,0.5,6.11,"#d5e1e4",-0.063)
		for side in [-1,1]:
			block(x+side*5.55,8.84,z,0.29,6.1,0.28,"#576c76")
			block(x+side*5.55,7.28,z,2.8,1.07,6.08,"#a7a396",-0.063)
			block(x+side*6.58,11.54,z,0.29,0.77,6.08,"#156799",-0.063)
			block(x+side*6.6,8.33,z,0.07,1.01,6.08,"#496370",-0.063)
			for j in 4:
				block(x+side*6.6,8.4,z-3+j*1.5,0.21,1.23,0.09,"#bec6c5")
	block(-589.84,6.62,-1.83,13.7,1.43,0.42,"#143b63")
	block(-589.84,5.99,-1.81,13.74,0.14,0.47,"#edae37")
	signboard(Vector3(-589.84,6.68,-1.57),"NOIDA ELECTRONIC CITY",0,0.013)
	block(-583.28,5.49,-16,0.4,1.35,17.25,"#1e4c76",-0.063)
	signboard(Vector3(-583.01,5.52,-16),"01    ELECTRONIC CITY    /    BLUE LINE",1.508,0.0106)
	add_child(train)
	flush(self)
	for car in range(-1,2):
		var z := car*14.6
		block(0,1.7,z,2.88,3.07,14.34,"#e7e9e7")
		block(0,3.34,z,2.21,0.21,12.5,"#868d93")
		block(0,1.97,z+7.18,2.58,1.53,0.12,"#1d3541")
		for side in [-1,1]:
			block(side*1.46,1.08,z,0.06,0.39,14.31,"#005c9f")
			for j in 8:
				block(side*1.47,2.04,z-6.1+j*1.74,0.08,1.09,1.51,"#253e4c")
				if j%3==1:
					block(side*1.48,1.66,z-6.1+j*1.74,0.13,2.49,0.045,"#566572")
	flush(train)
	train.rotation.y = -0.063

func _row() -> void:
	var shops := ["TECH   /   REPAIR","CHAI CORNER","MOBILE  63","METRO DESK","BOOKS  +  PRINT","FRESH MARKET","CITY PHARMACY"]
	for i in shops.size():
		var z := float([-26,-18,-10,-2,19,27,35][i])
		var x := -570.7-z*0.061
		var color: String = ["#226165","#ae4321","#214c6a","#216a60"][i%4]
		var h := 10.2+3.1*(i%3)
		textured(self,Vector3(x+6,h/2,z),Vector3(12,h,7.9),fabric("plaster",3,FINISH[i%4]))
		walls.append(Rect2(x,z-3.95,12,7.9))
		block(x-0.11,1.61,z,0.24,3.22,7.81,"#293d45")
		for j in 7:
			block(x-0.25,1.55,z-3.36+j*1.12,0.08,3.02,0.062,"#ced3cf")
		for level in range(4,int(h)-1,3):
			block(x-0.18,level+1.2,z,0.53,0.21,8,"#e5ded1")
			for j in 3:
				var slot := z-2.49+j*2.49
				block(x-0.09,level+0.12,slot,0.25,1.7,2.2,GLASS[(i+j)%5])
				block(x-0.22,level+0.12,slot,0.08,1.7,0.06,"#cbd0ca")
		block(x-0.98,3.19,z,2.1,0.23,7.95,color)
		block(x-1.94,3.04,z,0.22,0.79,7.96,color)
		signboard(Vector3(x-2.063,3.07,z),shops[i],-PI/2,0.0081)
		block(x-0.64,0.52,z-1.3,1.16,1.04,3.25,"#a48157")
		for j in 12:
			block(x-1.23,0.52,z-2.77+j*0.267,0.08,0.89,0.241,"#855135" if j%2 else "#946443")
		block(x-0.64,1.08,z-1.3,1.25,0.08,3.38,"#e5daca")
		walls.append(Rect2(x-1.25,z-3,1.28,3.4))
		for j in 6:
			block(x-0.7,1.26,z-2.5+j*0.39,0.27,0.29,0.32,VEHICLES[j%5])
		if i in [1,3,5]:
			var light := OmniLight3D.new()
			light.position = Vector3(x-1.45,2.38,z)
			light.light_color = Color("#ffda96")
			light.omni_range = 9
			street_lights.append(light)
			add_child(light)
	for z in range(-70,70,10):
		var x := -609.0-0.063*z
		var h := rng.randf_range(10,30)
		block(x,h/2,z,15,h,9.9,"#b2aaa2")
		walls.append(Rect2(x-7.5,z-4.95,15,9.9))
		for floor_y in range(2,int(h),3):
			block(x+7.54,floor_y,z,0.24,1.77,9,GLASS[absi(z/10)%5])
			for j in 6:
				block(x+7.68,floor_y,z-4.5+j*1.52,0.09,1.82,0.115,"#c9cac4")
	for z in range(-50,61,10):
		tree(Vector2(-597-0.061*z,z))
		if z not in [10,0,-20,50]:
			tree(Vector2(-573.9-0.061*z,z+3.0))
	for key in Noida.TITLES:
		var pos := life.point(key)
		if key not in ["dispatch","market","cafe","terminal"]:
			block(pos.x,3.05,pos.y-1.94,4.2,0.8,0.15,"#1e5251")
			signboard(Vector3(pos.x,3.04,pos.y-1.84),life.title(key).to_upper(),0,0.0074)
			for side in [-1,1]:
				var pole := pos+Vector2(side*1.9,-1.94)
				if not geo.on_road(pole) and geo.open(pole,0.1):
					block(pole.x,1.35,pole.y,0.09,2.7,0.09,INK)
					walls.append(Rect2(pole.x-0.05,pole.y-0.05,0.1,0.1))
			for i in (24 if key=="park" else 5):
				var loc := pos+Vector2.from_angle(i*2.41)*rng.randf_range(7.5,32)
				if geo.open(loc,1) and not geo.on_road(loc):
					tree(loc)
	flush(self)

func _park_expansion() -> void:
	# A compact fictional landscaped park; all new structures stay local to the
	# existing green-belt footprint, with no new texture downloads.
	var pond: Vector2 = Noida.TRAIL.pond
	var pavilion: Vector2 = Noida.TRAIL.pavilion
	var centre := life.point("park")
	for end in [pond,pavilion]:
		var delta: Vector2 = end-centre
		var mid: Vector2 = (end+centre)/2.0
		block(mid.x,0.057,mid.y,2.8,0.045,delta.length(), "#bcad85",atan2(delta.x,delta.y))
	# Pond is deliberately non-walkable; the observation deck is outside it.
	var water := pond+Vector2(0,10)
	block(water.x,0.08,water.y,16.8,0.12,12.8,"#827b5c")
	block(water.x,0.146,water.y,16,0.022,12,"#397e90")
	walls.append(Rect2(water.x-8.4,water.y-6.4,16.8,12.8))
	for j in range(-6,7,2):
		block(water.x+j,0.162,water.y+float(j%3),1.3,0.02,0.08,"#98c8c0")
	for side in [-1,1]:
		for j in range(-4,5,2):
			block(water.x+side*7.45,0.44,water.y+j,0.13,0.65,0.13,"#87925d")
	block(pond.x,0.07,pond.y,5.6,0.08,3.9,"#b89869")
	for side in [-1,1]:
		block(pond.x+side*2.7,0.58,pond.y,0.16,1.0,0.16,"#66503b")
		walls.append(Rect2(pond.x+side*2.7-0.08,pond.y-0.08,0.16,0.16))
	signboard(Vector3(pond.x,2.17,pond.y+1.8),"BIRD HIDE",PI,0.008)
	# Pavilion roof has four collision posts; entry, centre and benches remain walkable.
	for dx in [-3.1,3.1]:
		for dz in [-2.7,2.7]:
			block(pavilion.x+dx,1.52,pavilion.y+dz,0.22,3,0.22,"#766245")
			walls.append(Rect2(pavilion.x+dx-0.11,pavilion.y+dz-0.11,0.22,0.22))
	block(pavilion.x,3.06,pavilion.y,7.0,0.28,6.1,"#a45d43")
	block(pavilion.x,0.071,pavilion.y,6.8,0.09,5.7,"#c4ad8e")
	for side in [-1,1]:
		block(pavilion.x+side*2.1,0.5,pavilion.y+1.8,1.5,0.21,0.56,"#c89c60")
		walls.append(Rect2(pavilion.x+side*2.1-0.75,pavilion.y+1.52,1.5,0.56))
	signboard(Vector3(pavilion.x,2.55,pavilion.y-2.85),"GARDEN PAVILION",0,0.008)
	for key in Noida.TRAIL:
		var at: Vector2 = Noida.TRAIL[key]
		var mark := cylinder(self,Vector3(at.x,0.15,at.y),0.8,0.03,"#48dcbe")
		mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(at.x+2.3,2.4,at.y-2.2)
		lamp.light_color = Color("#ffdfae")
		lamp.omni_range = 8
		street_lights.append(lamp)
		add_child(lamp)
		block(lamp.position.x,1.2,lamp.position.z,0.10,2.4,0.10,"#465755")
		walls.append(Rect2(lamp.position.x-0.05,lamp.position.z-0.05,0.10,0.10))
	flush(self)

func apply_quality() -> void:
	var tier := int(life.state.sector.quality)
	camera.far = [155.0,205.0,248.0][tier]
	sun.directional_shadow_max_distance = [24.0,36.0,48.0][tier]

func _weather() -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.009,0.32,0.009)
	mesh.material = _mat("#c5d9df")
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = 410
	for i in mm.instance_count:
		mm.set_instance_transform(i,Transform3D(Basis(Vector3.BACK,0.09),Vector3(rng.randf_range(-8,8),rng.randf_range(-3,12),rng.randf_range(-8,8))))
	drops.multimesh = mm
	drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(drops)

func _environment(_dt: float,p: Vector3) -> void:
	var offset := fposmod(tick+8,52)
	var z := -25.0+clampf(offset-18,0,17)*12.7-clampf(9-offset,0,9)*22.1
	train.position = Vector3(-588.31-0.063*z,6.82,z)
	drops.visible = life.weather()=="Rain"
	drops.multimesh.visible_instance_count = [110,260,410][int(life.state.sector.quality)]
	drops.position = p-Vector3.UP*fmod(tick*12,5)
	if last_rain!=drops.visible:
		last_rain = drops.visible
		geo.asphalt.set_shader_parameter("wetness",1.0 if last_rain else 0.0)

func _lighting() -> void:
	super._lighting()
	var daylight := clampf(sun.light_energy*1.55,0,1)
	env.ambient_light_energy = lerpf(0.83,0.54,daylight)
	env.ambient_light_color = Color("#869bbd").lerp(Color("#c9d6e5"),daylight)
	env.fog_density = 0.022 if life.weather()=="Mist" else 0.0049
	sun.light_energy *= 0.83
	sun.shadow_enabled = life.state.shadows and life.state.sector.quality!=0
	geo.facade.set_shader_parameter("dusk",1.0-daylight)

func _camera(p: Vector3,dt: float) -> void:
	if preview:
		camera.fov = 58
		camera.position = Vector3(-574.8+sin(tick*0.09)*0.72,3.2,13.1)
		camera.look_at(Vector3(-599.5,5.2,-13))
		return
	super._camera(p,dt)

func can_enter(p: Vector2,radius: float) -> bool:
	if not geo.open(p,radius):
		return false
	for rect in walls:
		if rect.grow(radius).has_point(p):
			return false
	for trunk in trunks:
		if p.distance_squared_to(trunk)<pow(radius+0.32,2):
			return false
	return true

func geometry_limit(dir: Vector2,limit: float) -> float:
	var d := 0.23
	while d<limit+0.17:
		if not geo.open(life.pos+dir*d,0.24):
			return maxf(0.3,d-0.18)
		d += 0.18
	return limit

func _create_traffic() -> void:
	for i in 6:
		var vehicle: Node3D
		if i%3==0:
			vehicle = preload("res://art/Auto.glb").instantiate()
			add_child(vehicle)
		else:
			vehicle = Actors.car(self,VEHICLES[i%5],i%3==1)
		vehicle.add_to_group("vehicles")
		traffic.append(vehicle)
	for i in 7:
		var bird := Actors.GULL.instantiate() as Node3D
		add_child(bird)
		bird.scale *= 0.69
		birds.append(bird)

func _people(dt: float,p: Vector3) -> void:
	for i in traffic.size():
		var lead := 1 if i%2==0 else -1
		var z := (fposmod(tick*6.4+i*31+39,149)-47)*lead+12
		traffic[i].position = Vector3(-580-z*0.061+lead*1.96,0.055,z)
		traffic[i].rotation.y = -0.061+(PI if lead<0 else 0.0)
		if i%3!=0:
			Actors.roll(traffic[i],dt*6.4)
	_assign_story()
	for i in people.size():
		var citizen := people[i]
		var a := tick*0.25+2.53*i
		var z := (i%4-2)*7.0+sin(a)*4.7
		var at := Vector2((-575.0 if i<4 else -585.8)-0.062*z,z)
		var moving := absf(cos(a))
		if i==resident_index:
			at = Vector2(meeting.x,meeting.z)
			moving = 0
		elif i>4:
			var goal: int = life.state.sector.neighbors[i].goal
			var base := life.point(["garage","home","park","market"][(goal+i+WorldTime.get_hour()/6)%4])
			at = base+Vector2(sin(a)*3,1.12)
			if not can_enter(at,0.4):
				at = base
		var target := Vector3(at.x,0.076,at.y)
		var delta := p-citizen.position
		var facing := citizen.rotation.y
		if dt==0 or i==resident_index or citizen.position.distance_to(target)>12:
			citizen.position = target
		elif delta.length()<2.24 and not life.state.driving:
			moving = 0
		else:
			var step := target-citizen.position
			if step.length()>0.001:
				facing = atan2(step.x,step.z)
			citizen.position = citizen.position.move_toward(target,dt*1.65)
		var d := p.distance_to(citizen.position)
		citizen.visible = d<45.0
		if not citizen.visible or tick<lod_clock[i]:
			continue
		if d<3 and moving<0.2:
			facing = atan2(delta.x,delta.z)
		lod_clock[i] = tick+(0.0 if d<8 else (0.065 if d<20 else 0.19))
		citizen.rotation.y = lerp_angle(citizen.rotation.y,facing,0.28)
		Actors.pose(citizen,tick*5.4+i,moving*0.82,0,tick)
	for i in birds.size():
		var base := Noida.TRAIL.pond if i<2 else life.point("park" if i<4 else "cafe")
		var a := tick*0.38+i*1.9
		birds[i].position = Vector3(base.x+sin(a)*7,4.9+sin(a*3),base.y+cos(a)*6)
		birds[i].rotation.y = a+PI/2
		if birds[i].position.distance_squared_to(p)<2400:
			Actors.flight(birds[i],tick*6.6+i)

var room: Flat
var stride_audio := AudioStreamPlayer.new()
var stride_metres := 0.0

func _footsteps() -> void:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = 22050
	var data := PackedByteArray()
	var filtered := 0.0
	for sample in 3500:
		var t := sample/22050.0
		filtered = 0.80*filtered+0.2*rng.randf_range(-1,1)
		var heel := sin(TAU*t*(123.0-210*t))*exp(-t*45.0)
		var crunch := filtered*(exp(-absf(t-0.018)*45)+0.54*exp(-absf(t-0.082)*60))
		data.append(int((24*heel+56*crunch)*minf(1,t*410))&255)
	wav.data = data
	stride_audio.stream = wav
	stride_audio.volume_db = -9
	add_child(stride_audio)

func indoors() -> bool:
	return room!=null and room.visible

func set_room(inside: bool) -> void:
	if inside and life.state.house and life.closest()=="home":
		if not room:
			room = Flat.new()
			room.furnish(self)
		room.offset = Vector2.ZERO
		room.visible = true
		life.park_car()
		motor.visible = false
		drops.visible = false
		yaw = -0.14
		pitch = 0.13
	elif room:
		room.hide()
	advance(0,Vector2.ZERO,0)

func move(direction: Vector2,amount: float) -> float:
	var walked := room.walk(direction,amount) if indoors() else super.move(direction,amount)
	if life.state.sound and not life.state.driving and avatar.position.y<0.23 and not indoors():
		stride_metres += walked
		if stride_metres>0.92:
			stride_metres = 0.0
			stride_audio.pitch_scale = rng.randf_range(0.83,1.09)
			stride_audio.play()
	return walked

func advance(dt: float,direction: Vector2,jump: float) -> void:
	if indoors():
		tick += dt
		_lighting()
		room.view(self,dt,direction)
		return
	super.advance(dt,direction,jump)

func _street_details() -> void:
	# Broken kerb paint, ribbed station soffit, safety rails and small placards.
	nightglass.albedo_color = Color("#a2cade")
	nightglass.emission_enabled = true
	nightglass.emission = Color("#ede0b2")
	for side in [-1,1]:
		for j in range(-55,66):
			if abs(j-9)<5 or abs(j-47)<5:
				continue
			var cx: float = -580.0-0.061*j+4.93*side
			block(cx,0.096,j,0.17,0.123,1.0,"#e5ac25" if j%2 else "#282c2e",-0.061)
		for j in range(-44,43,4):
			var x := -590-0.063*j
			if side>0:
				block(x,5.59,j,8.3,0.19,0.41,"#7a7d7c",-0.063)
	for z in range(-42,50,20):
		var x := -590-0.063*z
		for j in 4:
			block(x,0.35+0.26*j,z,1.84,0.26,1.94,"#343d42" if j%2 else "#e5a83c")
		block(x+0.93,2.88,z,0.11,1.14,1.21,"#225682")
		signboard(Vector3(x+1.0,2.88,z),"63",PI/2,0.009)
	walls.append(Rect2(-590.05,-14.08,0.87,10.1))
	for j in range(12):
		var z := -14+j*0.9
		block(-590.2-0.063*z,0.69,z,0.094,1.24,0.09,"#405667")
	for j in 2:
		block(-589.6,0.49+j*0.78,-9,0.105,0.094,9.9,"#576772",-0.063)
	for z in [-37,-11,14,39]:
		var x: float = -585.6-0.061*z
		block(x,2.46,z,0.117,4.9,0.117,"#45555c")
		block(x+0.85,4.8,z,1.84,0.1,0.16,"#434647")
		block(x+1.59,4.72,z,0.81,0.12,0.43,"#ffe6a1")
		walls.append(Rect2(x-0.07,z-0.07,0.14,0.14))
	for z in [7,11,47,52]:
		for j in 9:
			block(-583.6-0.061*z+j*0.9,0.070,z,0.43,0.012,1.81,"#e4dfcc",-0.061)
	flush(self)
