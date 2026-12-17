## Loaded only by the disposable P00 checkout. No player build includes this file.
extends "res://tests/Journey.gd"

var out := OS.get_environment("PE_REPLAY")
var trail := []
var samples := []
var slot := 0

func state_record() -> Dictionary:
	var stamp := {"page":game.ui.page if game.ui.page!="" else "street"}
	if not game.in_game:
		return stamp
	var s: Dictionary = life.state
	stamp.merge({"world":"noida" if life.city else "islands","place":life.closest(),
		"region":s.region,"cash":MoneySystem.cash,"job":s.job,"step":s.step,"driving":s.driving,
		"shifts":s.shifts,"stamps":s.stamps.size(),"house":s.house,"inside":game.inside(),
		"stage":s.plus.stage,"active":s.plus.active,"choice":s.plus.branch,"chapter":s.get("sector",{}).get("chapter",-1),
		"finished":s.finished})
	return stamp

func write_json(path: String, data: Variant) -> void:
	var f := FileAccess.open(out.path_join(path),FileAccess.WRITE)
	assert(f, "Cannot write evidence")
	f.store_string(JSON.stringify(data,"  ",true,true)+"\n")
	f.close()

func capture_step(label: String) -> void:
	if DisplayServer.get_name()=="headless":
		return
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	expect(image.save_png(out.path_join(label+".png"))==OK,"Frame "+label)

func tap(id: String) -> void:
	var point := Vector2(-1,-1)
	var page: String = game.ui.page
	for h in game.ui.hits:
		if h.id==id:
			point = h.rect.get_center()
			break
	if point.x<0 or game.ui.hit(point)!=id:
		print("FAIL control ",id," on ",page," visible ",game.ui.hits.map(func(h): return h.id))
		write_json("failed-input.json",trail)
		get_tree().quit(1)
		await get_tree().process_frame
		return
	var before := state_record()
	var rendered := DisplayServer.get_name()!="headless"
	var screen := get_viewport().get_screen_transform()*point if rendered else point
	press(id)
	await frame()
	trail.append({"action":id,"before":before,"after":state_record(),("touch_px" if rendered else "touch_ui"):[screen.x,screen.y]})

func taps(ids: Array) -> void:
	for id in ids:
		await tap(id)

func walk(place: String) -> void:
	var before := state_record()
	walk_to(place)
	await frame()
	trail.append({"action":"path/"+place,"before":before,"after":state_record()})

func stick_trial() -> void:
	var base := Vector2(137,game.ui.size.y-135)
	var touch := InputEventScreenTouch.new()
	touch.index = 1
	touch.position = base+Vector2(55,0)
	touch.pressed = true
	game._input(touch)
	expect(game.ui.stick.x>0.5,"HUD receives thumb input")
	touch.pressed = false
	game._input(touch)
	expect(game.ui.stick==Vector2.ZERO,"No stuck joystick")
	var prior: float = game.world.yaw
	touch.index = 2
	touch.position = game.ui.size*0.5
	touch.pressed = true
	game._input(touch)
	var drag := InputEventScreenDrag.new()
	drag.index = 2
	drag.relative = Vector2(32,0)
	drag.position = touch.position+drag.relative
	game._input(drag)
	touch.pressed = false
	game._input(touch)
	expect(game.world.yaw!=prior and game.view_id==-1,"Touch camera and release")

func freeze(label: String) -> void:
	var name := ("noida-" if slot else "islands-")+label+".json"
	expect(SaveManager.save_game(slot),"Save "+name)
	var source := SaveManager._slot_path(slot)
	var target := out.path_join(name)
	expect(DirAccess.copy_absolute(source,target)==OK,"Copy "+name)
	var saved := SaveManager._candidate(slot,target)
	expect(not saved.is_empty() and SaveManager._candidate(1-slot,target).is_empty(),"Slot validation "+name)
	samples.append({"file":name,"slot":slot,"sha256":FileAccess.get_sha256(target),"state":state_record()})
	print("FIXTURE ",name," ",JSON.stringify(state_record()))

func initialise() -> void:
	# Keep the offer, bench and time of day independent of the host.
	GameManager.world_seed = 215
	GameManager.player_data.player_id = "00000000-0000-4000-8000-00000000000"+str(slot)
	GameManager.player_data.name = "QA Player"
	WorldTime.game_time_seconds = WorldTime.get_day()*86400 + 9*3600
	stick_trial()
	freeze("start")

func air(index: int) -> void:
	await walk("terminal")
	await taps(["use","fly/"+str(index)])
	expect(life.state.region==index,"Crew flight")
	inspect_region()

func island_route() -> void:
	await taps(["new","gender/female","begin"])
	initialise()
	inspect_region()
	await capture_step("islands-street")
	await taps(["use","job/parcel"])
	await walk("market")
	await taps(["use","stop"])
	expect(MoneySystem.cash==625,"Island delivery")
	await walk("garage")
	await taps(["use","act/buy","back","ride"])
	await walk("dispatch")
	await taps(["use","job/taxi"])
	await walk("terminal")
	await taps(["ride","use","stop"])
	expect(life.state.step==1 and life.state.driving and MoneySystem.cash==275,"Pickup without payment")
	freeze("taxi")
	await capture_step("taxi")
	for x in range(-59,60):
		for z in range(-59,60):
			graph.set_point_solid(Vector2i(x,z),not game.world.can_enter(Vector2(x,z),1.25))
	await walk("home")
	await taps(["use","stop","ride"])
	expect(MoneySystem.cash==540 and life.state.shifts==2,"Legal taxi drop")
	inspect_region()
	for j in 4:
		if j>0:
			await air(j)
		await walk("landmark")
		await taps(["use","act/restore"])
		if j==3:
			WorldTime.game_time_seconds += IslandLife.CROP_TIME
			await taps(["use","act/restore"])
		expect(j in life.state.stamps,"Island restoration "+str(j))
	await air(0)
	await walk("dispatch")
	var payout := MoneySystem.cash
	await tap("use")
	await capture_step("ferry-offer")
	await tap("act/sail")
	expect(life.state.finished and MoneySystem.cash==payout+600 and game.ui.page=="ending","Launch the first ferry")
	freeze("finale")
	await tap("close")
	await walk("home")
	await taps(["use","act/buy","act/furnish"])
	expect(life.state.furniture and life.state.house and not game.inside(),"Islands have home services only")
	freeze("home")
	await tap("back")
	await taps(["phone","stories","accept"])
	await walk(life.objective())
	await taps(["use","scene/0"])
	expect(life.state.plus.active and life.state.plus.stage==1,"Island story branch")
	freeze("story")
	await taps(["pause","save","title"])

func auto_to(place: String) -> void:
	if life.closest()!=place:
		await taps(["phone","routes","transport/"+place])
	expect(life.closest()==place,"Arrive "+place)

func city_route() -> void:
	slot = 1
	await taps(["metro_new","gender/male","begin"])
	initialise()
	await capture_step("noida-street")
	await taps(["map","back","pause","settings"])
	await capture_step("settings")
	await taps(["back","close","use","job/parcel"])
	await capture_step("metro-job")
	await auto_to("market")
	expect(MoneySystem.cash==495,"Five credit ride")
	await taps(["use","stop"])
	expect(life.state.sector.chapter==1 and MoneySystem.cash==620,"Delivery")
	freeze("market")
	await auto_to("garage")
	await taps(["use","bench"])
	for digit in game.sequence:
		await tap("switch/"+digit)
	expect(life.state.sector.chapter==2 and MoneySystem.cash==790,"Bench")
	await auto_to("dispatch")
	await taps(["use","job/parcel"])
	await auto_to("clinic")
	await taps(["use","stop"])
	await auto_to("home")
	await taps(["use","act/buy","door"])
	expect(game.inside() and life.state.sector.chapter==3,"In the Noida flat")
	freeze("indoors")
	await capture_step("noida-flat")
	await taps(["door","pause","title","metro_continue"])
	expect(life.closest()=="home" and life.state.house and not game.inside(),"Continue at exterior")
	await auto_to("park")
	await taps(["use","act/observe","back","phone","stories","accept"])
	for choice in ["1","2","2"]:
		await auto_to(life.objective())
		await taps(["use","scene/"+choice])
		if choice=="1":
			expect(life.state.plus.stage==1 and life.state.plus.branch==1,"Noida choice")
			freeze("story")
			await taps(["phone","stories","pause_story","phone","stories","accept"])
	expect(life.state.plus.completed==1 and life.state.sector.chapter==5,"City tale")
	await auto_to("landmark")
	await taps(["use","sector_action/hub"])
	await auto_to("terminal")
	await taps(["use","sector_action/final"])
	expect(life.state.sector.chapter==7,"Asha finale")
	freeze("finale")
	await capture_step("noida-finale")
	await taps(["pause","save","title","continue"])
	expect(not life.city and life.state.plus.stage==1 and life.state.finished,"Independent island save")

func run(controller: Node) -> void:
	game = controller
	life = game.life
	assert(OS.has_feature("editor") and not out.is_empty())
	SaveManager.directory = "user://p00/"
	DirAccess.make_dir_recursive_absolute(SaveManager.directory)
	await frame()
	await capture_step("title")
	await island_route()
	await city_route()
	write_json("fixtures.json",samples)
	write_json("inputs.json",trail)
	game.tone.stop()
	OS.delay_msec(300)
	print("P00 REPLAY COMPLETE • %d passed • %d failed • %d samples • %d events" % [passed,failed,samples.size(),trail.size()])
	get_tree().quit(1 if failed else 0)
