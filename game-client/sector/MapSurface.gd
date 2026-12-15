## Render the clipped UTM extract in metre units. Buckets also bound collision queries.
extends RefCounted
class_name MapSurface
const CELL := 100.0
const WALL := ["#ecd7b6","#dcd6c6","#7d9ba4","#fce3ce","#fbf2de","#758c9f","#deb39a"]
var buildings := {}
var widths := PackedFloat32Array()
var streets: Array[PackedVector2Array] = []
var rails: Array[PackedVector2Array] = []
var parts := {}
var facade := ShaderMaterial.new()
var asphalt := ShaderMaterial.new()
var roofs := StandardMaterial3D.new()
var count := 0

class Batch:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uv := PackedVector2Array()
	var indices := PackedInt32Array()

	func vertex(p: Vector3,normal: Vector3,co: Vector2,tint: Color) -> void:
		vertices.append(p)
		normals.append(normal)
		uv.append(co)
		colors.append(tint)

	func quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,size: Vector2,n: Vector3,color: Color) -> void:
		var i := vertices.size()
		vertex(a,n,Vector2.ZERO,color)
		vertex(b,n,Vector2(size.x,0),color)
		vertex(c,n,size,color)
		vertex(d,n,Vector2(0,size.y),color)
		indices.append_array(PackedInt32Array([i,i+1,i+2,i,i+2,i+3]))

	func finish(parent: Node3D,material: Material) -> void:
		if indices.is_empty():
			return
		var m := ArrayMesh.new()
		var data := []
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX] = vertices
		data[Mesh.ARRAY_NORMAL] = normals
		data[Mesh.ARRAY_TEX_UV] = uv
		data[Mesh.ARRAY_COLOR] = colors
		data[Mesh.ARRAY_INDEX] = indices
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		m.surface_set_material(0,material)
		var node := MeshInstance3D.new()
		node.mesh = m
		node.visibility_range_end = 345.0
		parent.add_child(node)

static func v(p: Vector2,y: float) -> Vector3:
	return Vector3(p.x,y,p.y)

static func line(raw: Array) -> PackedVector2Array:
	var path := PackedVector2Array()
	for pair in raw:
		path.append(Vector2(pair[0],pair[1]))
	return path

func batch(p: Vector2,i: int) -> Batch:
	var key := Vector3i(floori(p.x/CELL),i,floori(p.y/CELL))
	if not parts.has(key):
		parts[key] = Batch.new()
	return parts[key]

func plate(poly: PackedVector2Array,h: float,color: Color) -> void:
	var dest := batch(poly[0],2)
	var start := dest.vertices.size()
	for p in poly:
		dest.vertex(v(p,h),Vector3.UP,p/6,color)
	for i in Geometry2D.triangulate_polygon(poly):
		dest.indices.append(start+i)

func build(parent: Node3D) -> void:
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Noida.MAP))
	facade.shader = preload("res://sector/Frontage.gdshader")
	facade.set_shader_parameter("finish",preload("res://art/plaster.webp"))
	asphalt.shader = preload("res://sector/Tarmac.gdshader")
	asphalt.set_shader_parameter("asphalt",preload("res://art/road.webp"))
	asphalt.set_shader_parameter("relief",preload("res://art/road_normal.webp"))
	roofs.cull_mode = BaseMaterial3D.CULL_DISABLED
	roofs.vertex_color_use_as_albedo = true
	for park in raw.parks:
		plate(line(park),0.032,Color("#74915a"))
	for track in raw.rail:
		rails.append(line(track))
	for road in raw.roads:
		var path := line(road[1])
		streets.append(path)
		widths.append(road[0])
		var width: float = road[0]
		var h := 0.036+0.002*width
		for i in range(1,path.size()):
			var a := path[i-1]
			var b := path[i]
			var dir := a.direction_to(b)
			var across := dir.orthogonal()
			var norm := across*width/2
			var out := batch((a+b)/2,0)
			var over := dir*0.24
			out.quad(v(a-norm-over,h),v(a+norm-over,h),v(b+norm+over,h),v(b-norm+over,h),Vector2(1,a.distance_to(b)),Vector3.UP,Color.WHITE if width>6 else Color.BLACK)
			norm += across*1.52
			batch((a+b)/2,2).quad(v(a-norm,h-0.024),v(a+norm,h-0.024),v(b+norm,h-0.024),v(b-norm,h-0.024),Vector2.ONE,Vector3.UP,Color("#b4ada1"))
	for feature in raw.buildings:
		var ring := line(feature[1])
		var bounds := Rect2(ring[0],Vector2.ZERO)
		for p in ring:
			bounds = bounds.expand(p)
		if Geometry2D.is_polygon_clockwise(ring):
			ring.reverse()
		var centre := bounds.get_center()
		var floors := int(feature[0])
		if floors==0:
			floors = 4 if centre.x>-550 else 3+count%5
		var top := floors*3.2
		var tint := Color(WALL[(count*13+int(absf(centre.y)))%WALL.size()])
		for i in ring.size():
			var a := ring[i]
			var b := ring[(i+1)%ring.size()]
			if a.distance_to(b)<0.01:
				continue
			var n := v(a.direction_to(b).orthogonal(),0)
			var uv := Vector2(maxi(1,roundi(a.distance_to(b)/3.08)),floors)
			batch(centre,1).quad(v(a,0),v(b,0),v(b,top),v(a,top),uv,n,tint)
		plate(ring,top,Color("#b5aa99"))
		var margin := bounds.grow(2)
		for x in range(floori(margin.position.x/32),floori(margin.end.x/32)+1):
			for z in range(floori(margin.position.y/32),floori(margin.end.y/32)+1):
				var key := Vector2i(x,z)
				if not buildings.has(key):
					buildings[key] = []
				buildings[key].append([margin,ring])
		count+=1
	for key in parts:
		parts[key].finish(parent,[asphalt,facade,roofs][key.y])
	parts.clear()
	streets_atlas()

func open(p: Vector2,r: float) -> bool:
	if not Noida.AREA.grow(-r).has_point(p):
		return false
	var bucket := Vector2i((p/32.0).floor())
	if not buildings.has(bucket):
		return true
	for item in buildings[bucket]:
		if not item[0].has_point(p):
			continue
		var poly: PackedVector2Array = item[1]
		if Geometry2D.is_point_in_polygon(p,poly):
			return false
		for j in poly.size():
			if p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p,poly[j-1],poly[j]))<r*r:
				return false
	return true

var atlas: ImageTexture

func streets_atlas() -> void:
	var image := Image.create(1870,1510,false,Image.FORMAT_RGB8)
	image.fill(Color("#1d4350"))
	for channel in [streets,rails]:
		var color := Color("#65b8f4") if channel==rails else Color("#668489")
		for path: PackedVector2Array in channel:
			for i in range(1,path.size()):
				var a := path[i-1]
				var b := path[i]
				var steps := ceili(a.distance_to(b))
				for j in steps:
					var pt := a.lerp(b,float(j)/steps)-Noida.AREA.position+Vector2(49,49)
					image.fill_rect(Rect2i(Vector2i(pt),Vector2i(3,3)),color)
	atlas = ImageTexture.create_from_image(image)

func on_road(p: Vector2) -> bool:
	for idx in streets.size():
		var path := streets[idx]
		for i in range(1,path.size()):
			if p.distance_to(Geometry2D.get_closest_point_to_segment(p,path[i-1],path[i]))<widths[idx]/2.0+0.55:
				return true
	return false
