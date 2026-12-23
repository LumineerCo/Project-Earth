## Game.gd
## Own the island session, paused UI, local saves and movement.
## Stages 3.12, 4 and 5
extends Node

const SAVE_INTERVAL := 30.0
const WALK := 3.1
const DRIVE := 15.0
var life := IslandLife.new()
var world: IslandWorld
var ui := IslandHUD.new()
var has_sector := false
var pending_city := false
var velocity := Vector2.ZERO
var sequence := ""
var wiring := ""
var forecast: HTTPRequest
var weather_time := -60000
var has_save := false
var save_problem := false
var in_game := false
var running := false
var menus: Array[String] = []
var autosave := 0.0
var stick_id := -1
var view_id := -1
var drag_length := 0.0
var zoom_id := -1
var view_pos := Vector2.ZERO
var zoom_pos := Vector2.ZERO
var clean_view := false
var jump_time := 0.0
var tone := AudioStreamPlayer.new()
var chime := AudioStreamWAV.new()
var brake := 0.0
var draft := {}
var alias_text := ""
var editor := LineEdit.new()
var picker: FileDialog
var transfer: FileDialog
var slots := []
var backup_slot := 0
var backup_preview := {}
var photo_callback: JavaScriptObject
var sku := ""
var selected := ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().auto_accept_quit = false
	PlayerStats.player_died.connect(_recover)
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(ui)
	ui.setup(self,life)
	ui.add_child(editor)
	editor.visible = false
	editor.add_theme_font_size_override("font_size",27)
	editor.text_submitted.connect(func(_value: String): _submit())
	# Resolve stamina use before PlayerStats regenerates it, for all input types.
	process_priority = -1
	add_child(tone)
	_make_sound()
	_show_title()
	# Automated journeys use the same scene and callbacks as normal play.
	if OS.has_feature("editor") and "--journey-test" in OS.get_cmdline_user_args():
		var test: Node = load("res://tests/Journey.gd").new()
		add_child(test)
		test.call_deferred("run",self)

func _make_sound() -> void:
	var bytes := PackedByteArray()
	for n in 4000:
		var t := n / 22050.0
		var hz := 523.25 if n < 2000 else 783.99
		var env := sin(PI*(n%2000)/2000.0)
		bytes.append(int(25*sin(TAU*hz*t)*env) & 255)
	chime.mix_rate = 22050
	chime.format = AudioStreamWAV.FORMAT_8_BITS
	chime.data = bytes
	tone.stream = chime

func _show_title() -> void:
	in_game = false
	if forecast:
		forecast.cancel_request()
		forecast.queue_free()
		forecast = null
	_refresh_saves()
	life.begin(true)
	_rebuild()
	menus.clear()
	_page("title")

func _rebuild() -> void:
	if world:
		remove_child(world)
		world.queue_free()
	world = SectorWorld.new() if life.city else IslandWorld.new()
	_quality()
	add_child(world)
	world.construct(life)
	_quality()
	world.preview = not in_game
	if not world.can_enter(life.pos,1.25 if life.state.driving else 0.42):
		life.pos = life.point("dispatch")
		life.park_car()
		world.last_position = life.pos
	WorldInspector.set_player(world.avatar)
	jump_time = 0
	brake = 0
	running = false
	autosave = 0
	world.advance(0,Vector2.ZERO,0)

func _start(resume: bool) -> void:
	if resume:
		if not SaveManager.load_game(1 if pending_city else 0):
			ui.say(SaveManager.last_error)
			return
		life.data = JSON.parse_string(FileAccess.get_file_as_string(IslandLife.FILE))
		if life.city:
			life.data.residents = Noida.LOCALS.duplicate()
			life.district = Noida.new()
	else:
		var slot := 1 if pending_city else 0
		var info := SaveManager.describe(slot)
		if info.lock!="" or (info.files and not ("confirm" in menus or "metro_confirm" in menus)):
			ui.say(info.lock if info.lock!="" else "Review this save in Backups first.")
			return
		life.begin(pending_city)
		GameManager.player_data.name = alias_text
		life.state.plus = draft.duplicate(true)
		if not SaveManager.start_replacement(slot):
			ui.say(SaveManager.last_error)
			return
		has_sector = has_sector or pending_city
		has_save = has_save or not pending_city
	in_game = true
	_rebuild()
	_close()
	if resume:
		ui.say("Recovered previous checkpoint." if SaveManager.recovered else "Welcome back to "+life.region.name)
	else:
		ui.say("Talk to Asha at the Metro desk. Tap the gold button." if life.city else "Meet Mira at Dispatch. Press E or tap Dispatch.")

func _page(next: String) -> void:
	if not is_instance_valid(world):
		return
	if next not in ["studio","photo","rename","try"] and world.studio and world.studio.visible:
		world.leave_studio()
	if editor.visible:
		editor.release_focus()
		if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
			DisplayServer.virtual_keyboard_hide()
		editor.hide()
	if next in ["rename","receipt"]:
		editor.max_length = 18 if next=="rename" else 344
		editor.placeholder_text = "Character name" if next=="rename" else "Paste signed receipt"
		editor.text = alias_text if next=="rename" else ""
		editor.position = ui.size*0.5+Vector2(-280,-181)
		editor.size = Vector2(560,64)
		editor.show()
		editor.grab_focus()
		editor.select_all()
		if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
			DisplayServer.virtual_keyboard_show(editor.text,editor.get_global_rect(),DisplayServer.KEYBOARD_TYPE_DEFAULT,editor.max_length,0,editor.text.length())
	if next in ["studio","try"]:
		world.present(draft)
	velocity = Vector2.ZERO
	ui.page = next
	PlayerStats.sprinting = false
	ui.hits.clear()
	ui.focus = -1
	ui.stick = Vector2.ZERO
	stick_id = -1
	view_id = -1
	zoom_id = -1
	clean_view = false
	if next == "":
		GameManager.set_state(GameManager.GameState.PLAYING)
	else:
		GameManager.set_state(GameManager.GameState.PAUSED)
	ui.queue_redraw()

func _push(next: String) -> void:
	menus.append(ui.page)
	_page(next)

func _close() -> void:
	menus.clear()
	_page("")

func _back() -> void:
	if transfer:
		_cancel_transfer()
		return
	if ui.page=="restore":
		SaveManager.cancel_preview()
		backup_preview = {}
	if ui.page == "title":
		return
	if ui.page == "":
		_push("pause")
	else:
		_page(menus.pop_back() if not menus.is_empty() else ("" if in_game else "title"))

func _save() -> bool:
	if not in_game:
		return false
	autosave = 0
	if not SaveManager.save_game(1 if life.city else 0):
		ui.say(SaveManager.last_error)
		return false
	if life.city:
		has_sector = true
	else:
		has_save = true
	return true

func _notification(what: int) -> void:
	if not is_node_ready():
		return
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if picker and picker.visible:
			picker.hide()
		else:
			_back()
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if not in_game or _save():
			get_tree().quit()
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if in_game:
			if ui.page=="":
				_push("pause")
			_save()

func _input(event: InputEvent) -> void:
	if not is_node_ready() or not world or DebugConsole.is_open():
		return
	if transfer or (picker and picker.visible):
		return
	if editor.visible and event is InputEventKey and editor.has_focus() and event.keycode!=KEY_ESCAPE:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		_key(event.keycode)
	elif event is InputEventScreenTouch:
		_pointer(event.index,event.position,event.pressed)
	elif event is InputEventScreenDrag:
		if stick_id==event.index:
			_stick(event.position)
		elif zoom_id!=-1 and event.index in [zoom_id,view_id]:
			var old := view_pos.distance_to(zoom_pos)
			if event.index==view_id:
				view_pos = event.position
			else:
				zoom_pos = event.position
			world.distance = clampf(world.distance+(old-view_pos.distance_to(zoom_pos))*0.012,2.3,7)
		elif view_id==event.index:
			view_pos = event.position
			_pan(event.relative)
	elif event is InputEventMouseButton and event.pressed and ui.page=="" and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		world.distance = clampf(world.distance+(0.45 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -0.45),2.3,7)
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		_pointer(64,event.position,event.pressed)
	elif event is InputEventMouseMotion:
		ui.pointer = event.position
		ui.focus = -1
		if stick_id==64:
			_stick(event.position)
		elif view_id==64:
			_pan(event.relative)

func _pan(delta: Vector2) -> void:
	drag_length += delta.length()
	world.orbit(delta*float([0.55,1.0,1.6][int(life.state.plus.look)]))

func _key(key: Key) -> void:
	if key == KEY_ESCAPE:
		_back()
		return
	if ui.page != "":
		if ui.hits.is_empty():
			return
		if key in [KEY_DOWN,KEY_RIGHT,KEY_UP,KEY_LEFT,KEY_TAB]:
			ui.pointer = -Vector2.ONE
			var step := -1 if key in [KEY_UP,KEY_LEFT] else 1
			ui.focus = posmod(ui.focus+step,ui.hits.size()) if ui.focus>=0 else 0
		elif key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
			var index := maxi(0,ui.focus)
			if ui.focus<0 and ui.hits[0].id=="back" and ui.hits.size()>1:
				index = 1
			choose(ui.hits[index].id)
		elif (key==KEY_M and ui.page=="map") or (key==KEY_P and ui.page=="phone") or (key==KEY_I and ui.page=="bag"):
			_back()
		return
	var keys := {KEY_C:"view",KEY_R:"center",KEY_M:"map",KEY_P:"phone",KEY_I:"bag",KEY_E:"use",KEY_SPACE:"jump",KEY_V:"ride",KEY_F5:"save"}
	if key in keys:
		choose(keys[key])

func _pointer(id: int, p: Vector2, down: bool) -> void:
	if not down:
		if zoom_id==id:
			zoom_id = -1
		if view_id==id:
			view_id = zoom_id
			view_pos = zoom_pos
			zoom_id = -1
			if clean_view and drag_length<6:
				clean_view = false
		if stick_id==id:
			stick_id = -1
			ui.stick = Vector2.ZERO
		return
	var action := "" if clean_view else ui.hit(p)
	if action != "":
		choose(action)
	elif ui.page == "" and not clean_view and p.distance_to(Vector2(137,ui.size.y-135))<120:
		stick_id = id
		_stick(p)
	elif ui.page=="" and view_id==-1:
		view_id = id
		view_pos = p
		drag_length = 0
	elif ui.page=="" and zoom_id==-1 and view_id!=id:
		zoom_pos = p
		zoom_id = id
		drag_length = 9

func _stick(p: Vector2) -> void:
	ui.stick = ((p-Vector2(137,ui.size.y-135))/68).limit_length()

func inside() -> bool:
	return world is SectorWorld and world.indoors()

func _use() -> void:
	if inside():
		_push("site")
	elif life.story_running() and life.state.job=="" and life.closest()==life.objective():
		_push("stories")
	elif life.closest() != "":
		_push("site")
	elif life.nearby_trail() != "":
		_push("trail")
	elif world.near_person() != "":
		_report(life.talk(world.near_person()))
	else:
		ui.say("Move closer to a mint pad or resident. M opens your map.")

func _report(msg: String, close := true) -> void:
	if life.city:
		life.district.update(life)
	if close:
		_close()
	if msg != "":
		PhoneSystem.add_notification(life.region.name,msg)
		ui.say(msg)
		if life.state.sound:
			tone.play()
	_save()

func choose(command: String) -> void:
	# Invalidate touch targets until the current operation has been drawn.
	ui.hits.clear()
	ui.focus = -1
	ui.queue_redraw()
	var key := command.get_slice("/",0)
	var arg := command.get_slice("/",1)
	var s := life.state
	match key:
		"backup_menu":
			_refresh_saves()
			_push("backup_menu")
		"backups": _review(int(arg))
		"export_backup": _pick_backup(true)
		"import_backup": _pick_backup(false)
		"prior_backup": _preview_file(SaveManager._slot_path(backup_slot)+".bak")
		"apply_backup": _confirm_file()
		"save_diagnostic":
			var info: Dictionary = slots[backup_slot]
			var status := "LOCK" if info.lock!="" else ("RECOVER" if info.recover else ("OK" if info.saved else ("INVALID" if info.files else "EMPTY")))
			var code := "PE-%s-S%d-%s" % [GameManager.game_version,backup_slot,status]
			if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
				DisplayServer.clipboard_set(code)
			ui.say(code)
		"notices":
			ui.load_notices()
			_push("notices")
		"previous_notice": ui.notice_index = maxi(0,ui.notice_index-1)
		"next_notice": ui.notice_index = mini(ui.notices.size()-1,ui.notice_index+1)
		"back": _back()
		"close": _close()
		"confirm","guide","credits","license","pause","map","phone","bag","settings","profile","journal","messages":
			ui.message_index = 0
			_push(key)
		"new","metro_new","edit":
			pending_city = key=="metro_new" or (key=="edit" and life.city)
			if key!="edit":
				var slot := 1 if pending_city else 0
				if slots[slot].lock!="" or (slots[slot].files and ui.page!=("metro_confirm" if slot else "confirm")):
					_review(slot)
					return
			world.city_preview = pending_city
			draft = s.plus.duplicate(true)
			alias_text = GameManager.player_data.name
			world.turn = 0
			world.close_up = false
			_push("studio")
		"rename":
			if in_game and s.plus.changes>=2:
				ui.say("Both free name changes have been used.")
			else:
				_push("rename")
		"submit": _submit()
		"begin":
			if not in_game:
				_start(false)
			else:
				if alias_text != GameManager.player_data.name:
					if s.plus.changes>=2:
						ui.say("No free changes left.")
						return
					draft.changes = s.plus.changes+1
					GameManager.player_data.name = alias_text
				s.plus = draft.duplicate(true)
				world.replace_avatar()
				_report("Style saved • %s" % alias_text)
		"gender":
			draft.female = arg=="female"
			world.present(draft)
		"style":
			if arg in ["hair","skin","dye","height"]:
				draft[arg] = (draft[arg]+1)%IslandExtras.LIMIT[arg]
				if arg=="dye":
					draft.premium = ""
				world.present(draft)
		"turn": world.turn += PI/3
		"zoom": world.close_up = not world.close_up
		"photo","stories","store","premium","receipt": _push(key)
		"import": _pick_photo()
		"assist_hints","auto":
			var setting := "hints" if key=="assist_hints" else "auto"
			s.plus[setting] = not s.plus[setting]
			_save()
		"look":
			s.plus.look = (s.plus.look+1)%3
			_save()
		"pause_story":
			if life.story_running():
				s.plus.paused = true
				s.pin = ""
				_report("Story paused. Resume from Phone → Stories.")
		"accept":
			s.plus.erase("paused")
			s.plus.active = true
			s.pin = ""
			_report("Story tracked • "+life.title(life.objective()))
		"skip":
			IslandTales.next(life,false)
			_report("A new local story is ready.",false)
		"scene":
			_report(IslandTales.act(life,int(arg)))
		"venue": _page("site")
		"inspect":
			selected = arg
			_push("details")
		"equip":
			var message := IslandExtras.shop(s,selected)
			world.refresh_extras()
			world.replace_avatar()
			_back()
			_report(message,false)
		"sample":
			sku = arg
			draft = s.plus.duplicate(true)
			draft.premium = sku
			world.turn = 0.0
			world.close_up = false
			_push("try")
		"apply":
			if s.plus.receipts.has(sku) and IslandCheckout.verify(GameManager.player_data.player_id,sku,s.plus.receipts[sku]):
				s.plus.premium = sku if s.plus.premium!=sku else ""
				world.replace_avatar()
				_report("Finish updated.")
		"checkout":
			if IslandCheckout.enabled() and sku in IslandCheckout.PRICES and not s.plus.receipts.has(sku):
				_push("payment")
		"pay": _pay()
		"payment_help": _push(key)
		"clear_pending":
			if ui.page=="payment_help" and IslandCheckout.enabled():
				s.plus.order = ""
				_back()
				_save()
		"copy":
			DisplayServer.clipboard_set(IslandCheckout.order_id(GameManager.player_data.player_id,sku))
			ui.say("Order reference copied.")

		"continue","metro_continue":
			pending_city = key=="metro_continue"
			var slot := 1 if pending_city else 0
			if ui.page=="title" and slots[slot].recover:
				_review(slot)
				return
			_start(true)
		"replay","metro_confirm","city","routes","climate","locals","trail_guide","diagnostics":
			_push(key)
		"quality":
			s.sector.quality = (s.sector.quality+1)%3
			_quality()
			_save()
		"compact":
			s.sector.compact = not s.sector.compact
			_save()
		"climate_mode":
			if not life.city or arg not in ["0","1","2","3","4"]:
				return
			if forecast:
				forecast.cancel_request()
				forecast.queue_free()
				forecast = null
			s.sector.climate = int(arg)
			_save()
		"observe": _weather_request()
		"transport": _travel(arg)
		"trail_action":
			if life.city and arg in ["observe","rest"] and ui.page=="trail":
				_report(life.trail_action(arg))
		"sector_action":
			if life.city and arg in ["aid","auto","final","hub"]:
				_report(life.district.act(life,arg))
		"bench":
			if life.city and s.sector.chapter==1 and life.closest()=="garage":
				sequence = ["3123","1213","2231","1321"][posmod(GameManager.world_seed+s.shifts,4)]
				wiring = ""
				_push("bench")
		"switch":
			if ui.page=="bench" and arg in ["1","2","3"]:
				wiring += arg
				if not sequence.begins_with(wiring):
					wiring = ""
					ui.say("Test reset. Follow the numbers in order.")
				elif wiring==sequence:
					_report(life.district.act(life,"repair"))
		"title":
			if _save():
				_show_title()
		"quit":
			if _save():
				get_tree().quit()
		"save":
			if _save():
				ui.say("Journey saved.")
		"sound","shadows","assist":
			if key=="shadows" and life.city and s.sector.quality==0:
				ui.say("Eco turns off shadows. Choose Balanced or High first.")
				return
			s[key] = not s[key]
			_save()
		"run": running = not running
		"view":
			clean_view = not clean_view
			ui.stick = Vector2.ZERO
			stick_id = -1
		"center":
			world.yaw = world.avatar.rotation.y+PI
			world.pitch = 0.17
			world.distance = 3.92
		"jump":
			if inside():
				ui.say("Use the door to return to the street.")
				return
			if s.driving:
				brake = 0.45
			elif jump_time <= 0 and PlayerStats.stats.stamina>=8:
				jump_time = 0.62
				PlayerStats.set_stat("stamina",PlayerStats.stats.stamina-8)
		"use": _use()
		"job": _report(life.start_shift(arg))
		"stop": _report(life.finish_stop())
		"door":
			if life.city and s.house and life.closest()=="home":
				world.set_room(not inside())
				_report("Welcome home. Use the PG flat button for options." if inside() else "Back outside.")
		"ride":
			if inside():
				ui.say("Step outside to drive.")
				return
			if not s.driving and s.car and not world.can_enter(life.pos,1.25):
				ui.say("Step onto the road to call your car.")
			else:
				jump_time = 0
				brake = 0
				_report(life.ride())
		"cancel":
			s.job = ""
			s.step = 0
			s.pin = ""
			_report("Shift cancelled. No pay issued.")
		"pin":
			if life.region.points.has(arg):
				s.pin = arg
				_report("Pinned • "+life.title(arg))
		"unpin":
			s.pin = ""
			_close()
			_save()
		"older": ui.message_index += 1
		"newer": ui.message_index -= 1
		"fly":
			if life.city:
				return
			var old: int = s.region
			var msg := life.travel(int(arg))
			if old != s.region:
				_rebuild()
			_report(msg)
		"chat": _report(life.talk(life.region.host))
		"eat":
			for index in InventorySystem.slots.size():
				if InventorySystem.slots[index].item_id == arg:
					InventorySystem.use_item(index)
					_report("Used "+ItemDatabase.get_item(arg).display_name,false)
					break
		"act":
			var finished: bool = s.finished
			if arg=="buy" and life.closest()=="garage" and not world.can_enter(life.pos,1.25):
				ui.say("Move onto the road by the garage first.")
				return
			var msg := life.interact(life.closest(),arg)
			_report(msg,life.closest() not in ["bank","market","garage","home","cafe","park"])
			if not finished and s.finished:
				_push("ending")

func _recover() -> void:
	if not in_game:
		return
	life.park_car()
	if inside():
		world.set_room(false)
	life.pos = life.point("clinic")
	_report(life.interact("clinic","aid")+" Shift progress kept.")

func _process(delta: float) -> void:
	if not world:
		return
	if ui.page in ["studio","try","photo","rename"]:
		world.showcase(delta)
		return
	if ui.page=="title":
		world.advance(delta,Vector2.ZERO,0)
	if ui.page!="":
		return
	var state := life.state
	if life.city:
		life.district.update(life)
		var site := life.closest()
		if site!="" and not state.sector.visits.has(site):
			state.sector.visits.append(site)
	var dt := GameManager.simulation_step(delta)
	PlayerStats.sprinting = false
	var dir := Input.get_vector("move_left","move_right","move_forward","move_backward")
	dir += Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	var turn := float(Input.is_key_pressed(KEY_Q))-float(Input.is_key_pressed(KEY_F))
	world.yaw += turn*dt*2.2*float([0.55,1.0,1.6][int(state.plus.look)])
	dir = world.heading((dir+ui.stick).limit_length())
	if state.assist:
		for k in ["hunger","thirst","energy"]:
			if PlayerStats.stats[k]<35:
				PlayerStats.set_stat(k,35)
	var speed := WALK
	if state.driving:
		speed = DRIVE * (0.8 if life.weather()=="Rain" else 1.0)
		if brake>0:
			speed = 0
	elif (running or Input.is_key_pressed(KEY_SHIFT)) and dir.length()>0.1 and PlayerStats.stats.stamina>1 and PlayerStats.stats.energy>10:
		speed = WALK*1.65
		PlayerStats.sprinting = true
		PlayerStats.set_stat("stamina",PlayerStats.stats.stamina-dt*(19 if life.city and life.district.degrees(state.sector)>37 else 14))
	elif PlayerStats.stats.stamina<=1:
		running = false
	if life.city:
		var accel := 12.0 if state.driving else 23.0
		velocity = velocity.move_toward(dir*speed,accel*dt) if speed>0 else Vector2.ZERO
		speed = velocity.length()
		dir = velocity.normalized()
	if inside():
		speed = minf(2.4,speed)
	# Charge only actual movement. Even the final frame must fit the battery.
	var distance := speed*dt
	if state.driving:
		distance = minf(distance,state.fuel/0.065)
	var moved := world.move(dir,distance)
	if state.driving:
		state.miles += moved
		state.fuel = maxf(0,state.fuel-moved*0.065)
		if state.fuel<0.000001:
			state.fuel = 0
			life.park_car()
			velocity = Vector2.ZERO
			ui.say("Battery empty. Visit the garage to recharge.")
	brake = maxf(0,brake-dt)
	jump_time = maxf(0,jump_time-dt)
	world.advance(dt,dir,1.5*sin(PI*jump_time/0.62))
	autosave += delta
	if autosave >= SAVE_INTERVAL:
		_save()

func _submit() -> void:
	if ui.page=="rename":
		var alias := IslandExtras.clean_name(editor.text)
		if alias.is_empty():
			ui.say("Use 2–18 letters or numbers. Spaces, dots, - and _ are OK.")
			return
		alias_text = alias
		_back()
	elif ui.page=="receipt":
		var receipt := editor.text.strip_edges()
		var p := GameManager.player_data
		if not IslandCheckout.enabled() or not IslandCheckout.verify(p.player_id,sku,receipt):
			ui.say("Receipt did not match. Check the item and player. Do not pay again.")
			return
		p.life.plus.receipts[sku] = receipt
		p.life.plus.premium = sku
		if p.life.plus.order==sku:
			p.life.plus.order = ""
		world.replace_avatar()
		_report("Verified • "+IslandCheckout.TITLES[sku])

func _pay() -> void:
	var player := GameManager.player_data
	var e: Dictionary = player.life.plus
	if ui.page!="payment" or e.order!="" or e.receipts.has(sku):
		return
	var uri := IslandCheckout.intent(player.player_id,sku)
	if uri.is_empty():
		return
	e.order = sku
	if not _save():
		e.order = ""
		return
	if OS.shell_open(uri)!=OK:
		e.order = ""
		_save()
		ui.say("No payment app opened. You have not been charged by the game.")

func _pick_photo() -> void:
	if OS.has_feature("web"):
		photo_callback = JavaScriptBridge.create_callback(_web_photo)
		var window := JavaScriptBridge.get_interface("window")
		window.projectEarthPhoto = photo_callback
		JavaScriptBridge.eval("""
		(() => {
		  const input = document.createElement('input');
		  input.type='file'; input.accept='image/png,image/jpeg';
		  input.onchange=async () => {
		    const photo=input.files[0];
		    if (!photo || photo.size>8388608) { window.projectEarthPhoto(null); return; }
		    window.projectEarthPhoto(new Uint8Array(await photo.arrayBuffer()));
		  };
		  input.click();
		})();
		""",true)
		return
	if not picker:
		picker = FileDialog.new()
		picker.access = FileDialog.ACCESS_FILESYSTEM
		picker.file_mode = FileDialog.FILE_MODE_OPEN_FILE
		picker.use_native_dialog = true
		picker.filters = PackedStringArray(["*.jpg,*.jpeg,*.png ; Portraits ; image/jpeg,image/png"])
		picker.file_selected.connect(_selected_photo)
		add_child(picker)
	picker.popup_centered_ratio(0.85)

func _web_photo(args: Array) -> void:
	if args.is_empty() or args[0]==null:
		ui.say("Choose a JPG or PNG no larger than 8 MB.")
		return
	_use_photo(JavaScriptBridge.js_buffer_to_packed_byte_array(args[0]))

func _selected_photo(path: String) -> void:
	var f := FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()>8388608:
		ui.say("Cannot read this file. Choose a JPG or PNG up to 8 MB.")
		return
	_use_photo(f.get_buffer(f.get_length()))

func _use_photo(data: PackedByteArray) -> void:
	if ui.page!="photo":
		return
	if not IslandExtras.match_photo(data,draft):
		ui.say("Choose a clear JPG or PNG. Limit 8 MB, 16 MP and 6000 px per side.")
		return
	draft.premium = ""
	_back()
	ui.say("Colors matched. Adjust the preview before saving.")

func _quality() -> void:
	get_viewport().scaling_3d_scale = [0.68,0.85,1.0][int(life.state.sector.quality)] if life.city and in_game else 1.0
	if world is SectorWorld and world.life != null:
		world.apply_quality()

func _travel(dest: String) -> void:
	if not life.city or not Noida.TITLES.has(dest):
		return
	var s := life.state
	if s.job=="taxi":
		ui.say("Drive your passenger or cancel the shift first.")
		return
	if life.closest()==dest:
		ui.say("You are already here.")
		return
	if not world.can_enter(life.point(dest),0.42):
		ui.say("This stop is blocked.")
		return
	if dest!="dispatch" and not Noida.essential(s.sector,5):
		ui.say("Need 5 credits. Return to the Metro desk for free.")
		return
	s.driving = false
	if inside():
		world.set_room(false)
	life.pos = life.point(dest)
	world.last_position = life.pos
	world.yaw = 0.28
	world.pitch = 0.04
	jump_time = 0
	s.pin = ""
	WorldTime.game_time_seconds += 600
	world.advance(0,Vector2.ZERO,0)
	_report("Arrived • "+life.title(dest))

func _weather_request() -> void:
	if not life.city or ui.page!="climate" or forecast:
		return
	if Time.get_ticks_msec()-weather_time<60000:
		ui.say("Wait one minute before refreshing.")
		return
	weather_time = Time.get_ticks_msec()
	forecast = HTTPRequest.new()
	add_child(forecast)
	forecast.timeout = 8
	forecast.body_size_limit = 16384
	forecast.max_redirects = 0
	forecast.request_completed.connect(_observation.bind(forecast))
	if forecast.request(Noida.WEATHER_URL)!=OK:
		_observation(-1,0,[],PackedByteArray(),forecast)

func _observation(result: int,code: int,_headers: PackedStringArray,body: PackedByteArray,source: HTTPRequest) -> void:
	if not forecast or source!=forecast:
		return
	forecast.queue_free()
	forecast = null
	if not in_game or not life.city:
		return
	var info := {}
	if result==HTTPRequest.RESULT_SUCCESS and code==200:
		var parsed := JSON.new()
		if parsed.parse(body.get_string_from_utf8())==OK:
			info = Noida.parse_observation(parsed.data)
	if info.is_empty():
		ui.say("Weather unavailable. Current mode kept.")
		return
	life.district.observed = info.weather
	life.district.temperature = info.temperature
	life.district.received = Time.get_ticks_msec()
	life.state.sector.climate = 0
	ui.say("Noida weather refreshed for 30 minutes.")
	_save()

func _refresh_saves() -> void:
	slots = [SaveManager.describe(0),SaveManager.describe(1)]
	has_save = slots[0].saved
	has_sector = slots[1].saved
	save_problem = false
	for item in slots:
		if item.files and not item.saved:
			save_problem = true

func _review(slot: int) -> void:
	if in_game or slot not in [0,1]:
		return
	SaveManager.cancel_preview()
	_refresh_saves()
	backup_slot = slot
	_push("backups")

func _pick_backup(writing: bool) -> void:
	if in_game or ui.page!="backups" or transfer or slots[backup_slot].lock!="":
		return
	transfer = FileDialog.new()
	transfer.access = FileDialog.ACCESS_FILESYSTEM
	transfer.file_mode = FileDialog.FILE_MODE_SAVE_FILE if writing else FileDialog.FILE_MODE_OPEN_FILE
	transfer.use_native_dialog = true
	transfer.filters = PackedStringArray(["*.json ; Project Earth backup ; application/json"])
	transfer.title = "Save a private copy" if writing else "Choose a Project Earth backup"
	add_child(transfer)
	if writing:
		var world_id := "Noida" if backup_slot==1 else "Islands"
		transfer.current_file = "Earth-%s-%d.json" % [world_id,int(Time.get_unix_time_from_system())]
	transfer.file_selected.connect(_picked_backup.bind(writing,backup_slot))
	transfer.canceled.connect(_cancel_transfer)
	transfer.popup_centered_ratio(0.88)

func _cancel_transfer() -> void:
	if transfer:
		transfer.queue_free()
		transfer = null

func _picked_backup(path: String, writing: bool, slot: int) -> void:
	_cancel_transfer()
	if in_game or ui.page!="backups" or slot!=backup_slot:
		return
	if writing:
		ui.say("Backup checked. Keep it private." if SaveManager.export_copy(slot,path) else SaveManager.last_error)
	else:
		_preview_file(path)

func _preview_file(path: String) -> void:
	if in_game or ui.page!="backups":
		return
	backup_preview = SaveManager.preview(backup_slot,path)
	if backup_preview.is_empty():
		ui.say(SaveManager.last_error)
	else:
		_push("restore")

func _confirm_file() -> void:
	if in_game or ui.page!="restore" or backup_preview.is_empty():
		return
	var ok := SaveManager.confirm_restore(backup_slot)
	_refresh_saves()
	_back()
	ui.say("Restored. Use Continue when ready." if ok else SaveManager.last_error)
