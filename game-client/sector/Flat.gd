## The street door stays in the save. A fresh visit always starts in the room centre.
class_name Flat
extends Node3D

var kitchen := Node3D.new()
var offset := Vector2.ZERO
var counter := Rect2(0.4,-3.8,3.3,0.9)
var bed := Rect2(-3.75,-3.5,2.12,3.05)
var desk := Rect2(3.09,0.6,0.9,2.43)

func furnish(world: SectorWorld) -> void:
	world.add_child(self)
	position = Vector3(-513,120,166)
	world.textured(self,Vector3(0,-0.09,0),Vector3(8,0.18,8),world.fabric("slab",2.45,"#e8dbcb"))
	for side in [-1,1]:
		world.textured(self,Vector3(side*4,1.72,0),Vector3(0.16,3.44,8),world.fabric("plaster",3,"#fff2da"))
	world.textured(self,Vector3(0,1.72,-4),Vector3(8,3.44,0.16),world.fabric("plaster",2,"#57908d"))
	world.part(self,Vector3(0,1.72,4),Vector3(8,3.44,0.16),"#dbcfb5")
	world.part(self,Vector3(0,3.5,0),Vector3(8,0.12,8),"#d3cdbf")
	world.part(self,Vector3(-2.69,0.28,-1.97),Vector3(2.12,0.49,3.05),"#614032")
	world.part(self,Vector3(-2.69,0.595,-1.97),Vector3(2.11,0.24,3.04),"#dfcfb6")
	world.part(self,Vector3(-2.69,0.718,-1.44),Vector3(2.14,0.08,2.04),"#2a6775")
	for i in 2:
		world.part(self,Vector3(-3.2+i,0.81,-2.96),Vector3(0.87,0.22,0.57),"#faead4")
	for i in range(4):
		world.part(self,Vector3(-2.69,0.765,-0.64-i*0.12),Vector3(2.14,0.015,0.045),"#dec092")
	world.part(self,Vector3(0,0.02,0),Vector3(2.35,0.03,3.63),"#a44424")
	for i in 10:
		world.part(self,Vector3(0,0.037,1.59-i*0.35),Vector3(2.15,0.01,0.05),"#e2b171")
	world.part(self,Vector3(3.49,0.78,1.8),Vector3(0.84,0.12,2.4),"#996145")
	for i in 2:
		world.part(self,Vector3(3.49,0.39,0.72+2.15*i),Vector3(0.68,0.78,0.13),"#573e32")
	world.part(self,Vector3(3.42,0.87,1.8),Vector3(0.52,0.04,0.72),"#374047")
	world.part(self,Vector3(3.67,1.08,1.8),Vector3(0.04,0.41,0.72),"#1b242f")
	world.part(self,Vector3(3.64,1.09,1.8),Vector3(0.03,0.35,0.65),"#72bfcc")
	world.part(self,Vector3(0,1.18,3.89),Vector3(1.29,2.36,0.09),"#634437")
	for i in 2:
		var x := -2.28+3.95*i
		world.part(self,Vector3(x,1.94,-3.9),Vector3(2.54,1.61,0.09),"#533b34")
		for j in 3:
			var window := world.part(self,Vector3(x-0.79+j*0.79,1.94,-3.83),Vector3(0.74,1.43,0.06),"#88afc1")
			window.material_override = world.nightglass
		for side in [-1,1]:
			for j in 4:
				world.part(self,Vector3(x+side*(1.13+j*0.09),1.81,-3.67-j%2*0.08),Vector3(0.13,2.1,0.17),"#d89a5a" if j%2==0 else "#c37846")
	add_child(kitchen)
	world.part(kitchen,Vector3(2,0.47,-3.38),Vector3(3.18,0.94,0.88),"#5c4135")
	world.part(kitchen,Vector3(2,0.96,-3.38),Vector3(3.25,0.09,0.93),"#ebd9bc")
	for i in 4:
		world.part(kitchen,Vector3(0.81+0.79*i,0.48,-2.93),Vector3(0.73,0.8,0.065),"#368076")
		world.part(kitchen,Vector3(0.81+0.79*i,0.76,-2.88),Vector3(0.29,0.03,0.07),"#cfbe99")
	world.cylinder(kitchen,Vector3(2.8,1.14,-3.3),0.225,0.26,"#49535b")
	world.cylinder(kitchen,Vector3(2.8,1.29,-3.3),0.24,0.04,"#b9c4c8")
	var lamp := OmniLight3D.new()
	add_child(lamp)
	lamp.position = Vector3(0,2.99,-0.77)
	lamp.light_color = Color("#ffe3bd")
	lamp.omni_range = 8
	lamp.light_energy = 1.42

func walk(dir: Vector2,distance: float) -> float:
	var prev := offset
	for axis in [Vector2.RIGHT,Vector2.DOWN]:
		var at: Vector2 = offset+axis*dir*distance
		if absf(at.x)>3.47 or absf(at.y)>3.47:
			continue
		if bed.grow(0.33).has_point(at) or desk.grow(0.33).has_point(at) or (kitchen.visible and counter.grow(0.33).has_point(at)):
			continue
		offset = at
	return offset.distance_to(prev)

func view(world: SectorWorld,dt: float,dir: Vector2) -> void:
	var hero := world.avatar
	kitchen.visible = world.life.state.furniture
	hero.position = position+Vector3(offset.x,0.042,offset.y)
	if dir.length()>0.01:
		hero.rotation.y = lerp_angle(hero.rotation.y,atan2(dir.x,dir.y),1-exp(-dt*16))
	world.step_phase += dt*dir.length()*9.5
	world.Actors.pose(hero,world.step_phase,dir.length(),0,world.tick)
	var aim := hero.position+Vector3.UP*1.13
	var back := Vector3(sin(world.yaw),clampf(world.pitch,-0.16,0.55),cos(world.yaw)).normalized()
	var d := minf(3.83,world.distance)
	while d>0.29:
		var point := aim+back*d-position
		if absf(point.x)<3.58 and absf(point.z)<3.54 and point.y<3.15:
			break
		d -= 0.08
	hero.visible = d>0.85
	world.camera.position = aim+back*d
	world.camera.look_at(aim)
	world.camera.fov = 64
