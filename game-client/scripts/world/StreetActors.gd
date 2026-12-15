## Mesh instances share their geometry. Only clothing and paint overrides differ.
extends RefCounted

const AMAN = preload("res://art/Aman.glb")
const KAVYA = preload("res://art/Kavya.glb")
const HERO = preload("res://art/Courier.glb")
const LOCAL = preload("res://art/Local.glb")
const HOST = preload("res://art/Mira.glb")
const TRAIL = preload("res://art/Atlas.glb")
const SKYE = preload("res://art/Skye.glb")
const WAGON = preload("res://art/Voyager.glb")
const SEDAN = preload("res://art/Solstice.glb")
const GULL = preload("res://art/Gull.glb")
const FOX = preload("res://art/Fox.glb")
const COLORS := ["#ffffff","#d5d9c3","#bdc6e3","#ecb797","#9dc5c9","#dc9999"]

static func person(parent: Node, index: int, style: Dictionary = {}) -> Node3D:
	var scene: PackedScene
	var city: bool = parent.get_meta("city",false)
	if index==-1:
		scene = (SKYE if style.outfit else HOST) if style.female else (TRAIL if style.outfit else HERO)
		if city and not style.outfit:
			scene = KAVYA if style.female else AMAN
	else:
		scene = [HOST,LOCAL,SKYE,TRAIL,HOST,HERO,SKYE,LOCAL,HOST][index%9]
		if city and index in [0,1,2,5]:
			scene = KAVYA if index%2==0 else AMAN
	var node: Node3D = scene.instantiate()
	var rig: Skeleton3D = node.get_node("Skeleton3D")
	var suit: MeshInstance3D = rig.get_node("Walker")
	var dye: String
	var skin: int
	var hair: int
	if index>=0:
		dye = COLORS[index%COLORS.size()]
		skin = [2,4,1,3,5,3,0,1,4][index%9]
		hair = [0,2,0,1,0,1,4,0,2][index%9]
		node.scale *= (1.06 if scene == HOST else 1.0) * (1+0.02*(index%3))
	else:
		dye = IslandCheckout.COLORS.get(style.premium,IslandExtras.DYE[int(style.dye)])
		skin = style.skin
		hair = style.hair
		node.scale *= (1.055 if scene==HOST else 1.0) * [0.955,1.0,1.055][int(style.height)]
	# These are per-person instances. A dye must never change an entire crowd.
	for i in [0,2,3,5]:
		var mat: StandardMaterial3D = suit.mesh.surface_get_material(i).duplicate()
		if i==0:
			mat.albedo_color = Color(dye)
			mat.roughness = 0.81
			if index==-1 and style.premium!="":
				mat.rim_enabled = true
				mat.rim = 0.6
				mat.rim_tint = 0.85
				mat.metallic = 0.19
		elif i==5:
			mat.albedo_color = Color(IslandExtras.TONES[skin])
			mat.roughness = 0.58
			mat.metallic_specular = 0.29
			mat.rim_enabled = true
			mat.rim = 0.17
			mat.rim_tint = 0.72
		else:
			mat.albedo_color = Color(IslandExtras.HAIR[hair]).darkened(0.23 if i==3 else 0.0)
			mat.roughness = 0.49
		suit.set_surface_override_material(i,mat)
	parent.add_child(node)
	suit.extra_cull_margin = 0.6
	pose(node,0,0,0)
	return node

static func bend(rig: Skeleton3D, bone: String, x: float, y: float, z: float) -> void:
	rig.set_bone_pose_rotation(rig.find_bone(bone),Quaternion.from_euler(Vector3(x,y,z)))

static func pose(node: Node3D, clock: float, stride: float, air: float, elapsed := 0.0, emotion := 0.0, fatigue := 0.0) -> void:
	var rig: Skeleton3D = node.get_node("Skeleton3D")
	if rig.get_bone_count()>=78:
		var t := elapsed+int(node.get_instance_id()%11)*0.37
		var breath := sin(t*(1.57+fatigue*3.0))*(0.008+fatigue*0.026)
		var blink := smoothstep(0.0,0.075,0.087-absf(fmod(t,3.71)-1.28))
		bend(rig,"Chest",breath+stride*0.048,0.06*sin(clock)*stride,0.013*sin(t*0.63))
		bend(rig,"Neck",-breath+0.055*fatigue,0.044*sin(1.31*t),0)
		bend(rig,"Jaw",maxf(0,emotion)*0.045*absf(sin(6.1*t)),0,0)
		for side in ["L","R"]:
			var sign_side := 1.0 if side=="L" else -1.0
			bend(rig,"Eye"+side,0.02*cos(t*1.24),0.044*sin(t*1.8),0)
			bend(rig,"UpperLid"+side,blink*0.39,0,0)
			bend(rig,"LowerLid"+side,-blink*0.22,0,0)
			bend(rig,"Brow"+side,0,0,-emotion*sign_side*0.07)
			bend(rig,"Wrist"+side,0.07*sin(clock)*stride,0.064*sign_side,0)
			for digit in range(2,6):
				bend(rig,"Digit%d2%s" % [digit,side],(0.10+stride*0.16),0,0)
	var phase := sin(clock)
	var lift := minf(air,1)
	var idle := (1-stride)*(1-lift)
	rig.position.y = idle*0.004*sin(clock*1.2)+stride*(0.025-0.031*cos(clock*2))
	bend(rig,"Back",stride*0.09+idle*0.018*sin(clock*1.2),phase*stride*0.14,0.012*sin(clock))
	bend(rig,"Skull",-stride*0.08+idle*0.022*cos(clock),-phase*stride*0.10+idle*0.14*sin(clock*0.53),idle*0.018*cos(clock*0.61))
	for side in ["L","R"]:
		var k := 1.0 if side=="L" else -1.0
		var swing := phase*stride*k
		var flex := maxf(0,-k*cos(clock))*stride
		bend(rig,"Thigh"+side,-swing*0.63-0.23*flex-0.37*lift*(1+k),0,-k*0.095)
		bend(rig,"Shin"+side,flex*0.98+lift*0.65,0,0)
		bend(rig,"Foot"+side,swing*0.29-flex*0.43,0,k*0.079)
		bend(rig,"Arm"+side,0.12+swing*0.61,0,-k*(0.504-0.02*stride-0.24*lift))
		bend(rig,"Forearm"+side,0.48-0.44*stride-0.17*swing,0,-0.055*k)

static func car(parent: Node, tint: String, touring := false) -> Node3D:
	var node: Node3D = (WAGON if touring else SEDAN).instantiate()
	parent.add_child(node)
	var mesh: MeshInstance3D = node.get_node("Chassis")
	var paint: StandardMaterial3D = mesh.mesh.surface_get_material(0).duplicate()
	paint.albedo_color = Color(tint)
	mesh.set_surface_override_material(0,paint)
	return node

static func roll(node: Node3D, distance: float) -> void:
	for i in range(1,5):
		node.get_child(i).rotate_x(distance/0.35)

static func fox(parent: Node, offset: float) -> Node3D:
	var node: Node3D = FOX.instantiate()
	parent.add_child(node)
	node.scale *= 0.009
	node.process_mode = Node.PROCESS_MODE_PAUSABLE
	var anim: AnimationPlayer = node.get_node("AnimationPlayer")
	anim.get_animation("Walk").loop_mode = Animation.LOOP_LINEAR
	anim.play("Walk")
	anim.seek(offset,true)
	return node

static func flight(node: Node3D, phase: float) -> void:
	node.rotation.z = -0.19+0.09*cos(0.3*phase)
	var flap := 0.13+0.56*sin(phase)*smoothstep(-1,0.2,cos(phase*0.14))
	node.get_node("Port").rotation.z = flap
	node.get_node("Starboard").rotation.z = -flap
