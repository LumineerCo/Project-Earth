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

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().auto_accept_quit = false
	PlayerStats.player_died.connect(_recover)
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(ui)
	ui.setup(self,life)
	add_child(tone)
	_make_sound()
	_show_title()
	# Automated journeys use the same scene and callbacks as normal play.
	if OS.is_debug_build() and "--journey-test" in OS.get_cmdline_user_args():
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
	has_save = SaveManager.has_save(0)
	save_problem = not has_save and (FileAccess.file_exists(SaveManager._slot_path(0)) or FileAccess.file_exists(SaveManager._slot_path(0)+".bak"))
	life.begin()
	_rebuild()
	menus.clear()
	_page("title")

func _rebuild() -> void:
	if world:
		remove_child(world)
		world.queue_free()
	world = IslandWorld.new()
	add_child(world)
	world.construct(life)
	world.preview = not in_game
	if not world.can_enter(life.pos,1.25 if life.state.driving else 0.42):
		life.pos = life.point("dispatch")
		life.state.driving = false
	WorldInspector.set_player(world.avatar)
	jump_time = 0
	running = false
	autosave = 0
	world.advance(0,Vector2.ZERO,0)

func _start(resume: bool) -> void:
	if resume:
		if not SaveManager.load_game(0):
			ui.say("Could not load the journey.")
			return
	else:
		life.begin()
	in_game = true
	_rebuild()
	_close()
	if resume:
		ui.say("Recovered previous checkpoint." if SaveManager.recovered else "Welcome back to "+life.region.name)
	else:
		ui.say("Meet Mira at Dispatch. Press E or tap Dispatch.")
		_save()

func _page(next: String) -> void:
	ui.page = next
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
	if not SaveManager.save_game(0):
		ui.say("Save failed. Keep playing and retry from Pause.")
		return false
	has_save = true
	return true

func _notification(what: int) -> void:
	if not is_node_ready():
		return
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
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
	world.orbit(delta)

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

func _use() -> void:
	if life.closest() != "":
		_push("site")
	elif world.near_person() != "":
		_report(life.talk(world.near_person()))
	else:
		ui.say("Move closer to a mint pad or resident. M opens your map.")

func _report(msg: String, close := true) -> void:
	if close:
		_close()
	if msg != "":
		PhoneSystem.add_notification(life.region.name,msg)
		ui.say(msg)
		if life.state.sound:
			tone.play()
	_save()

func choose(command: String) -> void:
	var key := command.get_slice("/",0)
	var arg := command.get_slice("/",1)
	var s := life.state
	match key:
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
		"new": _start(false)
		"continue": _start(true)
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
			if s.driving:
				brake = 0.45
			elif jump_time <= 0 and PlayerStats.stats.stamina>=8:
				jump_time = 0.62
				PlayerStats.set_stat("stamina",PlayerStats.stats.stamina-8)
		"use": _use()
		"job": _report(life.start_shift(arg))
		"stop": _report(life.finish_stop())
		"ride":
			if not s.driving and s.car and not world.can_enter(life.pos,1.25):
				ui.say("Step onto the road to call your car.")
			else:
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
	life.state.driving = false
	life.pos = life.point("clinic")
	_report(life.interact("clinic","aid")+" Shift progress kept.")

func _process(delta: float) -> void:
	if not world:
		return
	if ui.page=="title":
		world.advance(delta,Vector2.ZERO,0)
	if ui.page!="":
		return
	var state := life.state
	var dt := minf(delta,0.1)
	var dir := Input.get_vector("move_left","move_right","move_forward","move_backward")
	dir += Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	var turn := float(Input.is_key_pressed(KEY_Q))-float(Input.is_key_pressed(KEY_F))
	world.yaw += turn*dt*2.2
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
		PlayerStats.set_stat("stamina",PlayerStats.stats.stamina-dt*14)
	elif PlayerStats.stats.stamina<=1:
		running = false
	var moved := world.move(dir,speed*dt)
	if state.driving:
		state.miles += moved
		state.fuel = maxf(0,state.fuel-moved*0.065)
		if state.fuel<=0:
			state.driving = false
			ui.say("Battery empty. Walk to Motor works to recharge.")
	brake = maxf(0,brake-dt)
	jump_time = maxf(0,jump_time-dt)
	world.advance(dt,dir,1.5*sin(PI*jump_time/0.62))
	autosave += delta
	if autosave >= SAVE_INTERVAL:
		_save()
