## Mesh instances share their geometry. Only clothing and paint overrides differ.
extends RefCounted

const HERO = preload("res://art/Courier.glb")
const LOCAL = preload("res://art/Local.glb")
const HOST = preload("res://art/Mira.glb")
const SEDAN = preload("res://art/Solstice.glb")
const GULL = preload("res://art/Gull.glb")
const FOX = preload("res://art/Fox.glb")
const COLORS := ["#ffffff","#d5d9c3","#bdc6e3","#ecb797","#9dc5c9","#dc9999"]

static func person(parent: Node, index: int) -> Node3D:
	var scene: PackedScene = HERO if index==-1 else (HOST if index%2==0 else LOCAL)
	var node: Node3D = scene.instantiate()
	parent.add_child(node)
	var rig: Skeleton3D = node.get_node("Skeleton3D")
	var suit: MeshInstance3D = rig.get_node("Walker")
	if index>=0:
		var coat: StandardMaterial3D = suit.mesh.surface_get_material(0).duplicate()
		coat.albedo_color = Color(COLORS[index%COLORS.size()])
		suit.set_surface_override_material(0,coat)
		node.scale *= (1.06 if index%2==0 else 1.0) * (1+0.02*(index%3))
	suit.extra_cull_margin = 0.6
	pose(node,0,0,0)
	return node

static func bend(rig: Skeleton3D, bone: String, x: float, y: float, z: float) -> void:
	rig.set_bone_pose_rotation(rig.find_bone(bone),Quaternion.from_euler(Vector3(x,y,z)))

static func pose(node: Node3D, clock: float, stride: float, air: float) -> void:
	var rig: Skeleton3D = node.get_node("Skeleton3D")
	var phase := sin(clock)
	var lift := minf(air,1)
	rig.position.y = stride*(0.025-0.031*cos(clock*2))
	bend(rig,"Back",stride*0.09,phase*stride*0.14,0.012*sin(clock))
	bend(rig,"Skull",-stride*0.08,-phase*stride*0.10,0)
	for side in ["L","R"]:
		var k := 1.0 if side=="L" else -1.0
		var swing := phase*stride*k
		var flex := maxf(0,-k*cos(clock))*stride
		bend(rig,"Thigh"+side,-swing*0.63-0.23*flex-0.37*lift*(1+k),0,-k*0.095)
		bend(rig,"Shin"+side,flex*0.98+lift*0.65,0,0)
		bend(rig,"Foot"+side,swing*0.29-flex*0.43,0,k*0.079)
		bend(rig,"Arm"+side,0.12+swing*0.61,0,-k*(0.56-0.06*stride-0.24*lift))
		bend(rig,"Forearm"+side,0.48-0.44*stride-0.17*swing,0,-0.055*k)

static func car(parent: Node, tint: String) -> Node3D:
	var node: Node3D = SEDAN.instantiate()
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
