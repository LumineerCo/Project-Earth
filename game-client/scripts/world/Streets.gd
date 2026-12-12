## Buildings, planted streets and landscape. Local coordinates use metres.
extends Node3D

const ROADS := [-32,0,32]
const LOTS := [-48,-16,16,48]
const OAK = preload("res://art/Linden.glb")
const FIR = preload("res://art/Fir.glb")
const TEAL := "#2f4d49"
const INK := "#22292d"
const WHITE := "#e4dfd3"
const VEHICLES := ["#a32d22","#42757c","#ccc9bb","#dddfe2","#36465b"]
const TRIMS := ["#1d423b","#853d29","#263747","#534641"]
const FINISH := ["#d3d1bd","#c29973","#d8b998","#d3c6ac"]
const GLASS := ["#334451","#506470","#35404a","#263540","#303839"]
var life: IslandLife
var walls: Array[Rect2] = []
var trunks: Array[Vector2] = []
var rng := RandomNumberGenerator.new()
var batch: Array[Array] = []
var box_mesh := BoxMesh.new()
var surfaces := {}
var shapes := {}
var ferry: Node3D
var woods := {}
var street_lights: Array[OmniLight3D] = []
var nightglass := StandardMaterial3D.new()

func _mat(hex: String) -> StandardMaterial3D:
	if not shapes.has(hex):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(hex)
		shapes[hex] = m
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

func fabric(key: String, tile: float, tint := "#ffffff") -> StandardMaterial3D:
	var id := key+str(tile)+tint
	if not surfaces.has(id):
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = load("res://art/"+key+".webp")
		mat.albedo_color = Color(tint)
		mat.roughness = 0.83
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		mat.uv1_triplanar = true
		mat.uv1_scale = Vector3.ONE/tile
		if key in ["slab","road"]:
			mat.normal_enabled = true
			mat.normal_texture = load("res://art/"+key+"_normal.webp")
			mat.normal_scale = 0.62
		surfaces[id] = mat
	return surfaces[id]

func textured(parent: Node3D, p: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	node.mesh = box
	node.material_override = mat
	node.position = p
	parent.add_child(node)
	return node

func cylinder(parent: Node3D, p: Vector3, radius: float, h: float, color: String, head := -1.0) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.radial_segments = 16
	mesh.rings = 1
	mesh.bottom_radius = radius
	mesh.top_radius = radius if head<0 else head
	mesh.height = h
	node.position = p
	node.mesh = mesh
	node.material_override = _mat(color)
	parent.add_child(node)
	return node

func build_city(model: IslandLife) -> void:
	life = model
	rng.seed = 226+int(life.state.region)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.58
	box_mesh.material = mat
	nightglass.emission_enabled = true
	nightglass.emission = Color("#ffcb81")
	nightglass.albedo_color = Color("#bcb59a")
	_land()
	for x in LOTS:
		for z in LOTS:
			_block(x,z)
	_waterfront()

func _land() -> void:
	var ocean := MeshInstance3D.new()
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(454,454)
	sheet.subdivide_width = 160
	sheet.subdivide_depth = 160
	ocean.mesh = sheet
	ocean.position.y = -0.54
	var water := ShaderMaterial.new()
	water.shader = preload("res://scripts/world/Marine.gdshader")
	water.set_shader_parameter("swell",load("res://art/slab_normal.webp"))
	ocean.material_override = water
	ocean.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ocean)
	textured(self,Vector3(0,-0.82,0),Vector3(125,1.5,125),fabric("sand",5))
	textured(self,Vector3(0,-0.22,0),Vector3(120,0.44,120),fabric("sand" if life.state.region==1 else "grass",5))
	# Slightly offset crossing surfaces prevent depth flicker.
	for line in ROADS:
		textured(self,Vector3(line,0.024,0),Vector3(8.44,0.045,120),fabric("road",5.5,"#dbdee2"))
		textured(self,Vector3(0,0.03,line),Vector3(120,0.045,8.44),fabric("road",5.5,"#dbdee2"))
	for axis in 2:
		for line in ROADS:
			for side in [-1,1]:
				for start in [-46,-16,16,46]:
					lane(axis,line+side*3.91,start,0.092,19,0.061,"#cdc9b7")
				for cross in ROADS:
					for k in range(-4,5):
						lane(axis,line+k*0.82,cross+side*5.35,0.385,1.85,0.061,"#e0daca")
			for mark in range(-58,59,4):
				if abs(mark)>6 and abs(abs(mark)-32)>6:
					lane(axis,line,mark,0.103,1.83,0.062,"#e3b34d")
	flush(self)
	# Generate a broken ridge beyond the sea instead of a row of identical cones.
	var noise := FastNoiseLite.new()
	noise.seed = 208+int(life.state.region)
	noise.frequency = 0.037
	var hill := SurfaceTool.new()
	hill.begin(Mesh.PRIMITIVE_TRIANGLES)
	var last: Array[Vector3] = []
	for i in 481:
		var a := TAU*i/480.0
		var row: Array[Vector3] = []
		for j in 19:
			var p := Vector3(cos(a),0,sin(a))*(109+j*4.8)
			var h := noise.get_noise_2d(p.x,p.z)+0.33+0.15*noise.get_noise_2d(p.x*4,p.z*4)
			p.y = -2+maxf(0,h)*(47 if life.state.region==2 else 17)*sin(j*PI/18)
			row.append(p)
			if i and j:
				for v in [last[j-1],row[j-1],p,p,last[j],last[j-1]]:
					hill.add_vertex(v)
		last = row
	hill.generate_normals()
	var horizon := MeshInstance3D.new()
	horizon.mesh = hill.commit()
	horizon.material_override = fabric("cliff",23,"#c6d4e4" if life.state.region==2 else "#729270")
	horizon.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
	horizon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(horizon)

func lane(axis: int, line: float, along: float, width: float, length: float, y: float, hex: String) -> void:
	if axis==0:
		block(line,y,along,width,0.007,length,hex)
	else:
		block(along,y,line,length,0.007,width,hex)

func _block(x: int,z: int) -> void:
	var lot := Node3D.new()
	add_child(lot)
	lot.position = Vector3(x,0,z)
	var field: bool = life.state.region==3 and abs(x)==48
	var nature := life.point("park").distance_to(Vector2(x,z))<16
	field = field and not nature
	var park := nature or field or life.point("landmark").distance_to(Vector2(x,z))<15
	textured(lot,Vector3(0,0.044,0),Vector3(23.55,0.15,23.55),fabric("slab",3.7,"#ebecee"))
	for s in [-1,1]:
		block(s*11.67,0.106,0,0.18,0.102,23.5,"#aca79b")
		block(0,0.106,s*11.67,23.5,0.102,0.18,"#aca79b")
	flush(lot)
	if park:
		textured(lot,Vector3(0,0.08,0),Vector3(20,0.1,20),fabric("grass",4))
		if field:
			for j in 9:
				block(j*2-8,0.145,0,1.12,0.044,15,"#6d5034")
				for k in 30:
					for d in [-1,1]:
						var stem := Vector3(j*2-8+0.1*d,0.48,k*0.48-7)
						var basis := Basis(Vector3.BACK,-0.52*d).scaled_local(Vector3(0.075,0.61,0.063))
						batch.append([Transform3D(basis,stem), Color("#6a7733" if k%3 else "#97893c")])
						batch.append([Transform3D(basis.scaled_local(Vector3(1.52,0.31,1.28)),stem+Vector3(d*0.174,0.281,0)),Color("#d3b05a")])
		else:
			textured(lot,Vector3(0,0.12,0),Vector3(19.7,0.042,1.9),fabric("sand",3))
			textured(lot,Vector3(0,0.122,0),Vector3(1.9,0.042,19.7),fabric("sand",3))
			for j in [-1,1]:
				tree(Vector2(x+6*j,z+5.5*j) if nature else Vector2(x+4*j,z+4*j))
				if nature:
					# Keep both walking circuits and the crossing clear of planted beds.
					for n in 64:
						var pos := Vector3(j*rng.randf_range(2.5,8.5),0.14,j*rng.randf_range(6.76,8.7))
						for blade in 5:
							var dir := Vector3(sin(blade*1.25),1.4,cos(blade*1.25)).normalized()
							var length := rng.randf_range(0.22,0.55)
							var basis := Basis(Quaternion(Vector3.UP,dir)).scaled_local(Vector3(0.045,length,0.026))
							batch.append([Transform3D(basis,pos+dir*length*0.5),Color("#606838" if n%2 else "#849053")])
						if n%2==0:
							block(pos.x,0.48,pos.z+0.17,0.076,0.072,0.076,"#d6b442" if n%4 else WHITE)
				for i in 6:
					block(7.84*j,0.61,2.65*j+i*0.09,2,0.07,0.063,"#986640")
				for i in [-1,1]:
					block(7.84*j+i*0.79,0.38,2.65*j+0.23,0.12,0.43,0.39,INK)
		flush(lot)
	else:
		_building(lot,x,z)
	for dx in [-9,9]:
		for dz in [-9,9]:
			var loc := Vector2(x+dx,z+dz)
			var free := true
			for key in life.region.points:
				if loc.distance_to(life.point(key))<3.2:
					free = false
			if free:
				tree(loc)
	var pole := Vector3(10.9,0,-4.5)
	cylinder(lot,pole+Vector3.UP*2.41,0.097,4.68,INK,0.043)
	cylinder(lot,pole+Vector3.UP*0.37,0.18,0.54,INK,0.095)
	cylinder(lot,pole+Vector3.UP*4.88,0.17,0.42,WHITE,0.28).material_override = nightglass
	cylinder(lot,pole+Vector3.UP*5.2,0.39,0.25,INK,0.09)
	var lamp := OmniLight3D.new()
	lamp.position = pole+Vector3.UP*4.58
	lamp.light_color = Color("#ffc67b")
	lamp.omni_range = 10
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 23
	lamp.distance_fade_length = 10
	lot.add_child(lamp)
	street_lights.append(lamp)

func _building(lot: Node3D,x: int,z: int) -> void:
	var region := int(life.state.region)
	var style := rng.randi_range(0,3)
	var floors := rng.randi_range(3,6) if region==0 else rng.randi_range(2,3)
	if x==-16 and z==-16:
		style = 0 if region==0 else 1
		floors = 3
	var height := floors*3.2+0.55
	var wall := fabric("brick",2.5,"#e1c5ac") if style%2==0 else fabric("plaster",5,FINISH[style])
	var trim: String = TRIMS[style]
	var base := Vector2(x,z)
	walls.append(Rect2(x-7.65,z-7.65,15.3,15.3))
	textured(lot,Vector3.UP*height/2,Vector3(15,height,15),wall)
	block(0,0.43,0,15.23,0.8,15.23,"#7e786c")
	for h in [3.65,height-0.16,height+0.22]:
		block(0,h,0,15.48,0.23,15.48,"#d4c7b1")
		block(0,h-0.155,0,15.3,0.1,15.3,"#796e61")
	if region==2 or region==3:
		for d in [-1,1]:
			var slope := textured(lot,Vector3(d*3.92,height+1.31,0),Vector3(8.32,0.24,15.97),fabric("tile",3))
			slope.rotation.z = -d*0.31
		for j in 23:
			block(0,height+0.26+j*0.1,0,15.05-j*0.646,0.106,15,FINISH[style])
	else:
		textured(lot,Vector3(1,height+0.8,2),Vector3(4.2,1.6,3.5),fabric("plaster",4))
		block(1,height+1.65,2,4.49,0.19,3.7,INK)
		for i in 3:
			block(-4+i*1.66,height+0.52,-4,1.45,1.09,1.5,"#918e85")
			cylinder(lot,Vector3(-4+i*1.66,height+1.11,-4),0.555,0.12,INK)
	flush(lot)
	for side in 4:
		var front := Node3D.new()
		lot.add_child(front)
		front.rotation.y = side*PI*0.5
		var normal := Vector2(sin(front.rotation.y),cos(front.rotation.y))
		var service := ""
		for k in life.region.points:
			var delta := life.point(k)-base
			if delta.dot(normal)>7 and delta.dot(normal)<12.3 and absf(delta.dot(normal.orthogonal()))<8.5:
				service = life.title(k)
		for col in [-7.29,7.29]:
			block(col,height/2,7.53,0.34,height,0.25,"#c9b9a4")
		for level in range(1,floors):
			var y := 2.11+level*3.2
			for k in 5:
				var a := (k-2)*2.88
				var width := 1.57 if style<2 else 2.11
				block(a,y,7.53,width+0.24,2.25,0.16,"#cec2af")
				block(a,y,7.63,width,2.04,0.11,INK)
				block(a,y,7.69,width-0.14,1.9,0.05,GLASS[rng.randi_range(0,4)])
				block(a,y+0.68,7.725,width-0.15,0.5,0.012,"#627888")
				block(a,y,7.75,0.054,1.98,0.048,trim)
				block(a,y+0.44,7.75,width,0.063,0.063,trim)
				block(a,y-1.12,7.61,width+0.44,0.145,0.53,"#d7cdb5")
				block(a,y+1.18,7.61,width+0.36,0.143,0.39,"#cbbba0")
				if k%2==1 and level<4:
					block(a,y-1.14,7.91,2.65,0.175,1.01,"#bbb2a2")
					block(a,y-0.2,8.36,2.6,0.063,0.051,INK)
					for i in 12:
						block(a-1.23+i*0.225,y-0.65,8.36,0.031,0.89,0.032,INK)
					for d in [-1,1]:
						block(a+d*1.23,y-0.2,8,0.05,0.067,0.77,INK)
		# Five bays separated by masonry piers, door hardware and street-facing fascia.
		block(0,1.9,7.58,14.34,3.45,0.24,trim)
		for i in range(-2,3):
			var x0 := 2.77*i
			var door := i==0
			var bh := 2.46 if door else 1.96
			var by := 1.41 if door else 1.66
			block(x0,by,7.72,2.44,bh,0.08,"#263c46")
			block(x0,2.39,7.768,2.41,0.42,0.014,"#516973")
			block(x0,by,7.8,0.068,bh,0.126,INK)
			block(x0,2.155,7.8,2.5,0.08,0.12,INK)
			if door:
				for d in [-1,1]:
					block(x0+d*0.14,1.33,7.9,0.034,0.43,0.045,"#cdc097")
			else:
				block(x0,0.64,7.84,2.55,0.1,0.33,"#c6b69e")
				block(x0,1.16,7.773,2.42,0.047,0.031,"#626761")
		for i in 6:
			block(-6.92+i*2.77,1.52,7.77,0.25,2.74,0.24,"#b9ae9b")
		block(0,3.1,7.81,14.25,0.77,0.29,trim)
		for d in [-1,1]:
			block(d*5.08,3.09,7.97,3.2,0.034,0.021,"#e0c797")
			var hood := part(front,Vector3(4.12*d,2.65,8.29),Vector3(5.34,0.09,1.17),trim)
			hood.rotation.x = 0.22
			block(4.12*d,2.44,8.84,5.34,0.185,0.05,trim)
			block(4.12*d,2.366,8.867,5.34,0.027,0.016,"#d9bf87")
		if service!="" or side==0:
			var label := Label3D.new()
			label.position = Vector3(0,3.09,7.987)
			label.text = (service if service!="" else ["AURORA","THE QUAY","NORTH LODGE","ORCHARD"][region]).to_upper()
			label.font_size = 64
			label.pixel_size = 0.0074
			label.modulate = Color("#ffe9b8")
			label.outline_size = 1
			label.visibility_range_end = 54
			front.add_child(label)
		flush(front)

func tree(loc: Vector2) -> void:
	trunks.append(loc)
	var pine: bool = int(life.state.region)==2
	if not woods.has(pine):
		var original: Node3D = (FIR if pine else OAK).instantiate()
		var m: MeshInstance3D = original.find_children("*","MeshInstance3D")[0]
		var leaves := StandardMaterial3D.new()
		leaves.albedo_texture = load("res://art/pine.webp" if pine else "res://art/leaf.webp")
		leaves.vertex_color_use_as_albedo = true
		leaves.cull_mode = BaseMaterial3D.CULL_DISABLED
		leaves.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		leaves.alpha_scissor_threshold = 0.37
		leaves.roughness = 0.92
		leaves.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
		woods[pine] = [m.mesh,leaves]
		original.free()
	var node := MeshInstance3D.new()
	node.mesh = woods[pine][0]
	node.set_surface_override_material(0,fabric("trunk",1.8,"#b09b84"))
	node.set_surface_override_material(1,woods[pine][1])
	node.scale *= rng.randf_range(0.81,1.24)
	node.rotation.y = rng.randf_range(0,TAU)
	node.position = Vector3(loc.x,0.135,loc.y)
	node.visibility_range_end = 88
	add_child(node)
	cylinder(self,Vector3(loc.x,0.14,loc.y),0.82,0.04,"#594d39")

func _waterfront() -> void:
	var site := life.point("landmark")
	var x := site.x
	var z := site.y
	ferry = preload("res://art/Ferry.glb").instantiate()
	add_child(ferry)
	match int(life.state.region):
		0:
			textured(self,Vector3(64,0.052,z),Vector3(14,0.31,4),fabric("wood",3))
			for i in 8:
				for side in [-1,1]:
					var p := Vector3(57.8+i*1.83,0.1,z+side*1.86)
					cylinder(self,p,0.15,2.42,"#463d32")
					cylinder(self,p+Vector3.UP*1.21,0.166,0.11,"#928878")
					if i%3==0:
						cylinder(self,p+Vector3.UP*1.91,0.06,1.4,INK)
						cylinder(self,p+Vector3.UP*2.79,0.155,0.39,WHITE).material_override = nightglass
						cylinder(self,p+Vector3.UP*3.05,0.231,0.16,INK,0.035)
			for i in 26:
				block(57.25+i*0.53,0.215,z,0.014,0.015,3.99,"#493927")
			for j in 3:
				for i in 2:
					var p := Vector3(56.7+j*1.7,0.86,-42.0-i*2.0)
					textured(self,p,Vector3(1.5,1.5,1.5),fabric("wood",1.51,"#d7b183"))
					for side in [-1,1]:
						block(p.x+side*0.59,p.y,p.z,0.062,1.527,1.547,"#453a32")
			for i in 2:
				var sail := preload("res://art/Sloop.glb").instantiate()
				add_child(sail)
				sail.position = Vector3(69+i*9,-0.33,-55+i*5)
				sail.rotation.y = 0.46+i*0.72
				sail.scale *= 0.56+i*0.16
		1:
			for i in 5:
				cylinder(self,Vector3(-59,0.96+i*1.8,z),2.21-i*0.21,1.81,"#a63421" if i%2==0 else WHITE,2.0-i*0.21)
			cylinder(self,Vector3(-59,9.16,z),1.85,0.24,INK)
			cylinder(self,Vector3(-59,10.12,z),1.05,1.7,WHITE).material_override = nightglass
			cylinder(self,Vector3(-59,11.5,z),1.59,1.15,"#97311d",0.19)
			for i in 12:
				var a := TAU*i/12
				cylinder(self,Vector3(-59+sin(a)*1.06,10.12,z+cos(a)*1.06),0.073,1.66,INK)
				cylinder(self,Vector3(-59+sin(a)*1.75,9.76,z+cos(a)*1.75),0.032,1,INK)
			block(-56.98,1.22,z,0.26,2.16,1.14,"#3e2923")
			walls.append(Rect2(-61, z-2,4,4))
		2:
			for d in [-1,1]:
				cylinder(self,Vector3(x+d*0.51,5,-59),0.094,10,INK)
			for i in 18:
				block(x,0.23+i*0.55,-59,1.15,0.082,0.09,WHITE)
			for i in 3:
				var dish := cylinder(self,Vector3(x,7+i*1.4,-58.8),0.88-i*0.14,0.42,WHITE,0.15)
				dish.rotation.x = -1.78
		3:
			textured(self,Vector3(x+4,1.84,z),Vector3(3.5,3.56,4),fabric("wood",2,"#c9694e"))
			for d in [-1,1]:
				var roof := textured(self,Vector3(x+4+d,4.07,z),Vector3(2.44,0.17,4.64),fabric("tile",3))
				roof.rotation.z = -d*0.5
			block(x+4,1.57,z+2.06,2.42,2.9,0.155,WHITE)
			block(x+4,1.54,z+2.15,2.12,2.75,0.1,"#522f24")
			walls.append(Rect2(x+2.24,z-2.1,3.52,4.2))
	flush(self)
