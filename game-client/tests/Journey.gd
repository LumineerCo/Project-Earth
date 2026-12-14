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
	await capture("creator")
	press("gender/female")
	await frame()
	await capture("female")
	press("begin")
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
	await test_customization()
	await test_stories()
	test_integrity()
	test_residents()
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

func test_integrity() -> void:
	var snapshot := SaveManager._snapshot().duplicate(true)
	for mutate in [
		func(d: Dictionary): d.player_data.life.shifts = -1,
		func(d: Dictionary): d.player_data.life.harvests = -1,
		func(d: Dictionary): d.player_data.life.birds.append("Unknown bird"),
		func(d: Dictionary): d.player_data.life.birds.append(d.player_data.life.birds[0]),
		func(d: Dictionary): d.player_data.life.plus.hair = -1,
		func(d: Dictionary): d.player_data.life.plus.changes = 3,
		func(d: Dictionary): d.player_data.life.plus.pet = "raven",
		func(d: Dictionary): d.player_data.life.plus.owned = ["fox","fox"],
		func(d: Dictionary): d.player_data.life.plus.premium = "aurora",
		func(d: Dictionary): d.player_data.life.plus.receipts = {"aurora":"claimed"},
		func(d: Dictionary): d.player_stats.level = 0,
		func(d: Dictionary): d.player_stats.skills.driving = 0,
		func(d: Dictionary): d.player_stats.current_xp = -10,
		func(d: Dictionary): d.player_stats.stats.health = 100000,
		func(d: Dictionary): d.inventory_system.max_weight = 400,
		func(d: Dictionary): d.shops.shops[IslandLife.MARKET].position[0] = "Here",
		func(d: Dictionary): d.shops.shops[IslandLife.MARKET].inventory[0].max_stock = 0,
		func(d: Dictionary): d.shops.shops[IslandLife.MARKET].inventory[1].item_id = "bread"
	]:
		var bad := snapshot.duplicate(true)
		mutate.call(bad)
		expect(not SaveManager._valid(bad),"Reject damaged save field")
	var old := snapshot.duplicate(true)
	old.save_version = 2
	old.game_version = "0.2.0-alpha"
	old.player_data.life.erase("plus")
	var body := JSON.stringify(old,"",true,true)
	var file := FileAccess.open(SaveManager._slot_path(2)+".tmp",FileAccess.WRITE)
	file.store_string(JSON.stringify({"body":body,"digest":body.sha256_text()}))
	file.close()
	var migrated := SaveManager._best(2)
	expect(not migrated.is_empty() and migrated.save_version==3 and migrated.player_data.life.plus.changes==0 and migrated.player_data.life.finished,"Recovered v2 staged file, added profile defaults")
	SaveManager.delete_save(2)
	expect(not InventorySystem.has_item("",0) and not InventorySystem.has_item("bread",-1),"No phantom stock")
	var bank := MoneySystem.bank_balance
	var count := MoneySystem.transaction_history.size()
	MoneySystem.bank_balance = MoneySystem.MAX_BANK-1
	expect(not MoneySystem.receive_bank_payment(2,"test") and MoneySystem.bank_balance==MoneySystem.MAX_BANK-1 and MoneySystem.transaction_history.size()==count,"Rejected overflow without a misleading receipt")
	MoneySystem.bank_balance = bank
	var shop := ShopData.from_dict({"inventory":[{"item_id":"bread","price":5,"stock":3,"max_stock":5}],"price_modifier":1.5,"money_reserve":5})
	expect(shop.sell_item("bread")==5 and shop.money_reserve==0,"Exact quoted resale on final available credits")
	PlayerStats.set_stat("stamina",45)
	game.running = true
	game.ui.stick = Vector2.RIGHT
	game._process(0.1)
	var used := PlayerStats.get_stat("stamina")
	PlayerStats._regen_stats(0.1)
	expect(PlayerStats.sprinting and used<45 and PlayerStats.get_stat("stamina")==used,"Stick sprint suppresses regeneration")
	game.running = false
	game.ui.stick = Vector2.ZERO
	game._process(0.1)
	PlayerStats._regen_stats(0.1)
	expect(PlayerStats.get_stat("stamina")>used,"Stamina recovers after running")
	var xp := PlayerStats.total_xp
	PlayerStats.add_xp(-15)
	expect(PlayerStats.total_xp==xp,"Reject negative XP")
	var path := OS.get_environment("PE_QA")
	if path!="":
		var key := FileAccess.get_file_as_string(path.path_join("test-public.pem"))
		var sig := FileAccess.get_file_as_string(path.path_join("test.sig"))
		expect(IslandCheckout.verify("test-profile","aurora",sig,key),"Merchant to client signature")
		expect(not IslandCheckout.verify("other","aurora",sig,key),"No receipt reuse across profiles")
		expect(not IslandCheckout.verify("test-profile","sunset",sig,key),"No receipt reuse across SKUs")
	expect(not IslandCheckout.enabled() and IslandCheckout.intent("player","aurora")=="","No collection in alpha")
	expect(IslandExtras.clean_name("  ")=="" and IslandExtras.clean_name("A")=="","Invalid names")
	expect(IslandExtras.clean_name("नमस्ते")=="नमस्ते","Unicode name storage")

func test_customization() -> void:
	var sample := Image.create(180,240,false,Image.FORMAT_RGB8)
	sample.fill(Color("#d6a287"))
	sample.fill_rect(Rect2i(0,0,180,58),Color("#884f39"))
	sample.fill_rect(Rect2i(0,180,180,60),Color("#82bbed"))
	var palette := IslandExtras.DEFAULT.duplicate(true)
	expect(IslandExtras.match_photo(sample.save_png_to_buffer(),palette) and palette.skin==3 and palette.hair==1 and palette.dye==1,"PNG preset sampling")
	expect(IslandExtras.match_photo(sample.save_jpg_to_buffer(),palette) and palette.hair==1,"JPEG preset sampling")
	var png := sample.save_png_to_buffer()
	png[16] = 127
	expect(not IslandExtras.match_photo(png,palette) and not IslandExtras.match_photo(PackedByteArray([1,2]),palette),"Invalid and oversized images refused")
	for word in ["River","River","Sky"]:
		game.choose("edit")
		await frame()
		press("rename")
		await frame()
		game.editor.text = word
		press("submit")
		await frame()
		expect(game.ui.page=="studio","Name returned to studio")
		press("begin")
		await frame()
		expect(GameManager.player_data.name==word and life.state.plus.changes==(2 if word=="Sky" else 1),"Only saved changes count")
	game.choose("edit")
	game.choose("rename")
	expect(game.ui.page=="studio","Third rename blocked")
	game.choose("photo")
	game._use_photo(sample.save_png_to_buffer())
	expect(game.draft.hair==1 and life.state.plus.hair==0,"Photo remains a draft")
	game.choose("back")
	expect(life.state.plus.hair==0,"Back discards style")
	game.ui.toast_clock = 0
	game.choose("phone")
	await frame()
	press("store")
	await frame()
	await capture("shop")
	for key in IslandExtras.CATALOG:
		var before := MoneySystem.cash
		press("inspect/"+key)
		await frame()
		press("equip")
		await frame()
		expect(key in life.state.plus.owned and MoneySystem.cash==before-IslandExtras.CATALOG[key][1],"Purchased "+key)
		if key=="fox":
			expect(game.world.pet!=null,"Companion spawned")
			game.choose("close")
			await frame()
			await capture("companion")
			game.choose("store")
			await frame()
	var cash := MoneySystem.cash
	IslandExtras.shop(life.state,"outfit")
	IslandExtras.shop(life.state,"outfit")
	IslandExtras.shop(life.state,"unknown")
	expect(MoneySystem.cash==cash,"Re-equipping is free")
	expect(game.world.motor.scene_file_path.ends_with("Voyager.glb") and game.world.garden!=null,"Car and home changes visible")
	game.choose("premium")
	await frame()
	press("sample/aurora")
	await frame()
	game.ui.toast_clock = 0
	await capture("look")
	expect(life.state.plus.premium=="" and game.ui.hits.all(func(h: Dictionary): return h.id!="checkout"),"Preview grants no ownership or payment option")
	game.choose("close")
	game.choose("edit")
	game.choose("gender/male")
	game.choose("zoom")
	await frame()
	await capture("jacket")
	game.choose("back")
	expect(SaveManager.save_game(0) and SaveManager.load_game(0) and life.state.plus.changes==2 and life.state.plus.owned.size()==5,"Profile, renames and purchases persist")

func test_stories() -> void:
	var e: Dictionary = life.state.plus
	var seen := {}
	for region_id in 4:
		for episode in 36:
			var info := IslandTales.generate(215,region_id,episode,life.data.residents)
			var card: Array = info.card
			seen[card[0]] = true
			for choice in [3,4]:
				var points: Dictionary = life.data.regions[region_id].points
				expect(points.has(card[2]) and points.has(card[choice][1]) and points.has(info.finish) and info.finish not in [card[2],card[choice][1]],"Valid generated route")
	expect(seen.size()==6,"Every story template reached")
	game.choose("stories")
	await frame()
	press("auto")
	await frame()
	game.ui.toast_clock = 0
	await capture("story")
	press("accept")
	walk_to("terminal")
	life.travel(1)
	expect(life.state.region==0,"Active story cannot change island")
	for choice in [0,1]:
		game.world.advance(0.1,Vector2.ZERO,0)
		var index: int = game.world.resident_index
		expect(index>=0 and life.data.residents[index]==IslandTales.offer(life).npc and game.world.people[index].position.distance_to(game.world.meeting)<0.01,"Correct NPC at story stop")
		var initial := MoneySystem.cash
		walk_to(life.objective())
		game.choose("use")
		await frame()
		await capture("choice"+str(choice))
		press("scene/"+str(choice))
		expect(e.branch==choice and e.stage==1,"Branch recorded")
		IslandTales.act(life,2)
		expect(e.stage==1,"Remote delivery blocked")
		expect(SaveManager.save_game(0) and SaveManager.load_game(0),"Resume story")
		e = life.state.plus
		expect(e.branch==choice and e.stage==1,"Choice persisted")
		walk_to(life.objective())
		game.choose("scene/2")
		walk_to(life.objective())
		var pay: int = IslandTales.offer(life).pay
		game.choose("scene/2")
		game.choose("scene/2")
		expect(e.completed==choice+1 and e.active and e.stage==0 and MoneySystem.cash==initial+pay,"One reward and automatic follow-up")
	game.choose("skip")
	expect(not e.active and e.completed==2,"Skip without reward")

func test_residents() -> void:
	var resident: String = life.data.residents[0]
	var stock := InventorySystem.get_item_count("apple")
	var first := life.talk(resident)
	expect(first.contains("pier lamps"),"Ari gives a personal tip")
	life.talk(resident)
	expect(InventorySystem.get_item_count("apple")==stock,"No same-day gift")
	for i in 2:
		WorldTime.game_time_seconds += 86400
		life.talk(resident)
	life.talk(resident)
	expect(InventorySystem.get_item_count("apple")==stock+1,"One friendship gift on third day")
	var t := WorldTime.game_time_seconds
	WorldTime._process(1)
	expect(is_equal_approx(WorldTime.game_time_seconds-t,30.0),"Long stall advances at most 250 ms")
	var level := PlayerStats.level
	var needed := level*500 - PlayerStats.current_xp
	PlayerStats.add_xp(needed + level*500)
	expect(PlayerStats.level==level+1 and PlayerStats.current_xp==level*500,"Multiple level thresholds are recomputed")
