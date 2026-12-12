## Journey.gd
## Test the installed scene, real controls, path reachability, finances and persistence.
## Stages 3 through 5
extends Node

var game: Node
var life: IslandLife
var passed := 0
var failed := 0
var graph := AStarGrid2D.new()

func expect(value: bool, detail: String) -> void:
	if value:
		passed += 1
	else:
		failed += 1
		print("FAIL ",detail)

func inspect_region() -> void:
	graph.region = Rect2i(-59,-59,119,119)
	graph.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	graph.update()
	for x in range(-59,60):
		for y in range(-59,60):
			graph.set_point_solid(Vector2i(x,y),not game.world.can_enter(Vector2(x,y),0.42))
	for key in life.region.points:
		var point := life.point(key)
		expect(not graph.get_id_path(Vector2i.ZERO,Vector2i(point)).is_empty(),life.region.name+" / unreachable "+key)
	for key in ["dispatch","terminal","home","garage"]:
		expect(game.world.can_enter(life.point(key),1.25),"Car access "+key)

func walk_to(key: String) -> void:
	var route := graph.get_id_path(Vector2i(life.pos.round()),Vector2i(life.point(key)))
	for cell in route:
		var offset := Vector2(cell)-life.pos
		game.world.move(offset.normalized(),offset.length())
	expect(life.closest()==key, "Route to %s, ended at %s" % [key,life.pos])

func press(id: String) -> void:
	for target in game.ui.hits:
		if target.id == id:
			var touch := InputEventScreenTouch.new()
			touch.position = target.rect.get_center()
			touch.pressed = true
			game._input(touch)
			touch.pressed = false
			game._input(touch)
			return
	expect(false,"Missing control %s on page %s" % [id,game.ui.page])

func frame() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	for hit in game.ui.hits:
		expect(Rect2(Vector2.ZERO,game.ui.size).encloses(hit.rect),"Offscreen "+hit.id)

func capture(view: String) -> void:
	if "--capture" not in OS.get_cmdline_user_args() or DisplayServer.get_name()=="headless":
		return
	await RenderingServer.frame_post_draw
	var path := OS.get_environment("CAPTURE_DIR").path_join(view+".png")
	print("CAPTURE ",path)
	expect(get_viewport().get_texture().get_image().save_png(path)==OK,"Capture "+view)

func check_camera() -> void:
	var world: IslandWorld = game.world
	var angle := world.yaw
	expect(world.camera.projection==Camera3D.PROJECTION_PERSPECTIVE,"Perspective on start")
	expect(world.avatar.get_node("Skeleton3D").get_bone_count()==13,"Rigged courier")
	expect(world.foxes.size()==2 and world.birds.size()==8 and world.deer!=null,"Active wildlife")
	var p := Vector2(137,game.ui.size.y-135)
	game._pointer(1,p+Vector2(40,0),true)
	game._pointer(2,game.ui.size/2,true)
	var drag := InputEventScreenDrag.new()
	drag.index = 2
	drag.relative = Vector2(82,21)
	game._input(drag)
	expect(game.ui.stick.x>0 and world.yaw<angle,"Look while walking")
	game._pointer(2,Vector2.ZERO,false)
	expect(game.stick_id==1 and game.view_id==-1,"Look release preserves movement")
	game._pointer(1,Vector2.ZERO,false)
	game.choose("center")
	expect(world.heading(Vector2.UP).dot(Vector2(sin(world.avatar.rotation.y),cos(world.avatar.rotation.y)))>0.999,"Recenter follows model")
	game.choose("view")
	await frame()
	expect(game.clean_view and game.ui.hits.is_empty(),"Unobstructed camera")
	game._pointer(7,Vector2(451,322),true)
	game._pointer(8,Vector2(671,322),true)
	drag.index = 8
	drag.position = Vector2(731,322)
	game._input(drag)
	expect(world.distance<3.5,"Pinch changes camera distance")
	game._pointer(7,Vector2.ZERO,false)
	game._pointer(8,Vector2.ZERO,false)
	expect(game.view_id==-1 and game.zoom_id==-1 and game.clean_view,"Pinch release preserves clean view")
	world.distance = 3.92
	game._pointer(3,game.ui.size/2,true)
	game._pointer(3,game.ui.size/2,false)
	expect(not game.clean_view,"Tap restores interface")
	world.yaw = angle
	world.pitch = 0.155
	await frame()

func gallery() -> void:
	var world: IslandWorld = game.world
	game.choose("view")
	world.yaw = 1.21
	world.distance = 4.2
	world.pitch = 0.101
	await frame()
	await capture("street")
	world.yaw = -1.92
	world.distance = 2.37
	world.pitch = 0.058
	world.boom = 2.37
	await frame()
	await capture("portrait")
	life.pos = Vector2(-16,-1.5)
	world.yaw = 2.46
	world.pitch = 0.16
	world.distance = 3.2
	world.boom = 6
	life.state.car = true
	life.state.driving = true
	world.motor.rotation.y = -0.1
	await frame()
	await capture("car")
	life.state.driving = false
	life.pos = Vector2(-48,48)
	world.yaw = -0.49
	world.pitch = 0.125
	world.distance = 4.1
	world.boom = 4.1
	await frame()
	await capture("park")
	world.yaw = -1.14
	world.pitch = 0.041
	world.distance = 3.23
	life.pos = Vector2(-47.82,47.15)
	await frame()
	await capture("wildlife")
	life.pos = Vector2(54,-38)
	world.yaw = -1.75
	world.pitch = 0.13
	world.distance = 3.45
	world.boom = 3.45
	await frame()
	await capture("pier")
	get_tree().quit(0)

func run(controller: Node) -> void:
	game = controller
	life = game.life
	SaveManager.directory = "user://qa-%d/" % Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(SaveManager.directory)
	await frame()
	await capture("title")
	expect(game.ui.page=="title","Title")
	if game.ui.hits.is_empty():
		print("No draw events from headless driver")
		get_tree().quit(1)
		return
	press("new")
	await frame()
	await capture("play")
	await check_camera()
	if "--gallery" in OS.get_cmdline_user_args():
		await gallery()
		return
	expect(game.in_game and SaveManager.has_save(0),"Started and saved")
	inspect_region()
	press("use")
	await frame()
	expect(game.ui.page=="site","Dispatch interaction")
	await capture("dispatch")
	press("job/parcel")
	expect(life.state.job=="parcel","Courier selected")
	expect(life.finish_stop().begins_with("Follow"),"No remote completion")
	expect(life.start_shift("repair").begins_with("Visit"),"No duplicate shifts")
	walk_to("market")
	game._key(KEY_E)
	await frame()
	press("stop")
	expect(MoneySystem.cash==625 and life.state.shifts==1,"First paycheck")
	life.finish_stop()
	expect(MoneySystem.cash==625,"No duplicate payout")
	var shop := ShopManager.get_shop(IslandLife.MARKET)
	var cost := ceili(shop.get_item_price("bread"))
	life.interact("market","bread")
	expect(MoneySystem.cash==625-cost and InventorySystem.has_item("bread"),"Single charge")
	expect(not InventorySystem.remove_item("bread",2) and InventorySystem.has_item("bread"),"Atomic removal")
	var total := MoneySystem.cash
	expect(not ShopManager.player_buy(IslandLife.MARKET,"bread",-3),"Negative purchase")
	expect(not ShopManager.player_sell(IslandLife.MARKET,"milk",1) and MoneySystem.cash==total,"Phantom resale")
	var previous_weight := InventorySystem.max_weight
	InventorySystem.max_weight = InventorySystem._get_current_weight()
	expect(not ShopManager.player_buy(IslandLife.MARKET,"bread") and MoneySystem.cash==total,"Stack weight cap")
	InventorySystem.max_weight = previous_weight
	PlayerStats.set_stat("hunger",30)
	game.choose("eat/bread")
	expect(not InventorySystem.has_item("bread") and PlayerStats.stats.hunger>=74,"Food consumed")
	walk_to("bank")
	life.interact("bank","deposit")
	expect(MoneySystem.cash==total-100 and MoneySystem.bank_balance==100,"Deposit conservation")
	life.interact("bank","withdraw")
	expect(MoneySystem.cash==total and MoneySystem.bank_balance==0,"Withdrawal conservation")
	expect(not MoneySystem.withdraw(1) and not MoneySystem.deposit(-1),"Invalid bank transfers")
	MoneySystem.bank_balance = MoneySystem.MAX_BANK
	expect(not MoneySystem.deposit(1) and MoneySystem.cash==total,"No balance overflow")
	MoneySystem.bank_balance = 0
	walk_to("garage")
	life.interact("garage","buy")
	expect(life.state.driving and life.state.car,"Car purchase")
	life.interact("garage","paint")
	life.ride()
	walk_to("dispatch")
	life.talk("Mira")
	var xp: int = PlayerStats.skill_xp.charisma
	life.talk("Mira")
	expect(PlayerStats.skill_xp.charisma==xp,"Repeat greeting cooldown")
	life.start_shift("taxi")
	walk_to("terminal")
	life.finish_stop()
	life.travel(1)
	expect(life.state.step==0 and life.state.region==0,"Taxi requires car, shifts block flight")
	life.ride()
	life.finish_stop()
	expect(life.state.step==1,"Taxi pickup")
	expect(SaveManager.save_game(0),"Mid-job save")
	life.begin()
	expect(SaveManager.load_game(0) and life.state.job=="taxi" and life.state.step==1 and life.state.driving and life.state.paint==1,"Resume job and car")
	life.ride()
	walk_to("home")
	life.ride()
	life.finish_stop()
	life.ride()
	expect(life.state.shifts==2,"Taxi paid")
	await frame()
	await capture("neighborhood")
	for job in ["survey","repair"]:
		walk_to("dispatch")
		life.start_shift(job)
		for k in 2:
			walk_to(life.job_target())
			life.finish_stop()
	expect(life.state.shifts==4,"Every job")
	for i in 4:
		if i > 0:
			walk_to("terminal")
			game.choose("fly/"+str(i))
			await frame()
			inspect_region()
		walk_to("landmark")
		await frame()
		await capture("island"+str(i))
		life.stamp()
		if i==3:
			life.stamp()
			expect(life.state.harvests==0,"No early harvest")
			WorldTime.game_time_seconds += IslandLife.CROP_TIME
			life.stamp()
		expect(i in life.state.stamps,"Restored "+life.region.name)
		walk_to("park")
		for j in 5:
			life.interact("park","observe")
		expect(life.state.birds.size()==5*(i+1),"Nature journal")
		expect(SaveManager.save_game(0),"Progress persisted on "+life.region.name)
	walk_to("terminal")
	game.choose("fly/0")
	inspect_region()
	walk_to("dispatch")
	game.choose("act/sail")
	await frame()
	expect(life.state.finished and game.ui.page=="ending","Campaign finale")
	total = MoneySystem.cash
	life.sail()
	expect(MoneySystem.cash==total,"No repeat finale reward")
	press("close")
	MoneySystem.add_cash(2500)
	walk_to("home")
	life.interact("home","buy")
	life.interact("home","furnish")
	expect(life.state.house and life.state.furniture,"Furnished flat")
	walk_to("cafe")
	life.interact("cafe","buy")
	WorldTime.game_time_seconds += 86400
	total = MoneySystem.cash
	life.interact("cafe","collect")
	expect(total==MoneySystem.cash,"Skipping days alone earns no dividends")
	walk_to("dispatch")
	life.start_shift("parcel")
	walk_to(life.job_target())
	life.finish_stop()
	walk_to("cafe")
	total = MoneySystem.cash
	life.interact("cafe","collect")
	life.interact("cafe","collect")
	expect(life.state.cafe and MoneySystem.cash==total+120,"One dividend per day")
	for page in ["phone","journal","bag","profile","guide","settings","map","credits","license","notices","messages","pause"]:
		game.choose(page)
		var clock := WorldTime.get_total_seconds()
		await frame()
		if page in ["map","phone"]:
			await capture(page)
		expect(game.ui.hits.size()>0 and clock==WorldTime.get_total_seconds(),"Active modal, frozen clock "+page)
		game.choose("back")
	for key in life.region.points:
		walk_to(key)
		game.choose("use")
		await frame()
		game.choose("back")
	game._pointer(1,Vector2(196,game.ui.size.y-135),true)
	expect(game.ui.stick.x>0.5,"Touch movement")
	game._pointer(1,Vector2.ZERO,false)
	expect(game.ui.stick==Vector2.ZERO,"Touch releases")
	game._key(KEY_ESCAPE)
	expect(get_tree().paused,"Pause")
	game._key(KEY_ESCAPE)
	expect(not get_tree().paused,"Resume")
	PlayerStats.set_stat("health",0)
	game._recover()
	expect(life.closest()=="clinic" and PlayerStats.stats.health>=100,"Clinic recovery")
	var checkpoint := MoneySystem.cash
	expect(SaveManager.save_game(0),"Backup baseline")
	MoneySystem.add_cash(100)
	expect(SaveManager.save_game(0),"Second save")
	var file := FileAccess.open(SaveManager._slot_path(0),FileAccess.WRITE)
	file.store_string("{")
	file.close()
	expect(SaveManager.load_game(0) and SaveManager.recovered and MoneySystem.cash==checkpoint and life.state.finished,"Backup recovery")
	expect(SaveManager.save_game(0),"Post-recovery save")
	var broken := SaveManager._snapshot()
	broken.player_data = broken.player_data.duplicate(true)
	broken.player_data.life.region = 1024
	expect(not SaveManager._valid(broken),"Reject invalid region")
	expect(not SaveManager.load_game(99) and not SaveManager.save_game(-1),"Reject invalid slots")
	game.choose("title")
	await frame()
	press("continue")
	expect(game.in_game and life.state.finished and life.state.furniture,"Continue after credits")
	SaveManager.delete_save(0)
	DirAccess.remove_absolute(SaveManager.directory)
	game.tone.stop()
	OS.delay_msec(300) # Allow the audio thread to release the final effect.
	print("JOURNEY COMPLETE • %d passed • %d failed" % [passed,failed])
	get_tree().quit(1 if failed else 0)
