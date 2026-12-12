## IslandHUD.gd
## Responsive campaign HUD and menu surfaces shared by touch and keyboard.
## Stages 3.12 and 4
extends Control
class_name IslandHUD

const INK := Color("#102934")
const DEEP := Color("#0b222d")
const SEA := Color("#1d4350")
const GOLD := Color("#ffcf64")
const MINT := Color("#6ae7ce")
const WHITE := Color("#fff9e9")
const SOFT := Color("#bdd7da")
const GLASS := Color("#0b232eef")
var font := ThemeDB.fallback_font
var game: Node
var life: IslandLife
var hits: Array[Dictionary] = []
var page := "title"
var focus := -1
var toast := ""
var toast_clock := 0.0
var center := Vector2.ZERO
var left := 0.0
var top := 0.0
var cursor := 0.0
var stick := Vector2.ZERO
var pointer := Vector2(-1,-1)
var message_index := 0
var boxes := {}
var notices: Array[String] = []
var notice_index := 0

func load_notices() -> void:
	notice_index = 0
	if not notices.is_empty():
		return
	var text := "3D artwork and textures\nMakeHuman team and community • human meshes and outfits • CC0\nPoly Haven artists • textures and sky • CC0\nFox • PixelMannen 2014 model CC0. © 2014 tomkranis for rig and animation. © 2017 Asobo Studio and scurest for glTF conversion. CC BY 4.0. Scaled and instanced.\nhttps://github.com/KhronosGroup/glTF-Sample-Assets/tree/main/Models/Fox\nhttps://creativecommons.org/licenses/by/4.0/\n\n"
	for component in Engine.get_copyright_info():
		text += component.name+"\n"
		for part in component.parts:
			text += "\n".join(part.copyright)+"\n"+part.license+"\n"
	var licenses := Engine.get_license_info()
	for key in licenses:
		text += "\n"+key+"\n"+licenses[key]+"\n"
	var lines := 0
	var current := ""
	for raw in text.split("\n"):
		var line: String = raw
		while not line.is_empty():
			var count := mini(62,line.length())
			while count>1 and font.get_string_size(line.left(count),HORIZONTAL_ALIGNMENT_LEFT,-1,16).x > 565:
				count -= 1
			current += line.left(count)+"\n"
			line = line.substr(count)
			lines += 1
			if lines == 16:
				notices.append(current)
				current = ""
				lines = 0
	if current != "":
		notices.append(current)

func setup(controller: Node, model: IslandLife) -> void:
	game = controller
	life = model
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _process(delta: float) -> void:
	toast_clock -= delta
	queue_redraw()

func say(message: String) -> void:
	toast = message
	toast_clock = 4.5

func panel(rect: Rect2, color: Color, radius: int = 15) -> void:
	var key := str(color) + str(radius)
	if not boxes.has(key):
		var style := StyleBoxFlat.new()
		style.bg_color = color
		style.set_corner_radius_all(radius)
		boxes[key] = style
	draw_style_box(boxes[key],rect)

func label(at: Vector2, words: String, pixels := 21, tint := WHITE, width := -1.0, middle := false) -> void:
	while width > 0 and pixels > 14 and font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x > width:
		pixels -= 1
	draw_string(font,at,words,HORIZONTAL_ALIGNMENT_CENTER if middle else HORIZONTAL_ALIGNMENT_LEFT,width,pixels,tint)

func hit(p: Vector2) -> String:
	for entry in hits:
		if entry.rect.has_point(p):
			return entry.id
	return ""

func button(rect: Rect2, words: String, id: String, primary := false) -> void:
	var hot := focus == hits.size() or rect.has_point(pointer)
	hits.append({"rect":rect,"id":id})
	panel(rect,MINT if hot else (GOLD if primary else SEA),12)
	label(rect.position+Vector2(6,rect.size.y*0.5+7),words,21,INK if hot or primary else WHITE,rect.size.x-12,true)

func option(words: String, id: String, primary := false) -> void:
	button(Rect2(left+32,cursor,576,54),words,id,primary)
	cursor += 62

func frame(title: String, sub: String) -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("#051d2999"))
	panel(Rect2(left,top,640,614),GLASS,26)
	label(Vector2(left+32,top+53),title,34,WHITE,475)
	label(Vector2(left+32,top+89),sub,19,MINT,574)
	button(Rect2(left+508,top+16,100,48),"Back","back")
	cursor = top + 113

func paragraph(words: String) -> void:
	draw_multiline_string(font,Vector2(left+32,cursor+21),words,HORIZONTAL_ALIGNMENT_LEFT,574,20,4,SOFT,TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND)
	cursor += 116

func _draw() -> void:
	if not game or not game.world or not life:
		return
	hits.clear()
	center = size/2
	left = center.x-320
	top = center.y-307
	if page == "title":
		_title()
		return
	if page == "":
		if game.clean_view:
			return
		_hud()
	else:
		_dialog()
	if toast_clock > 0:
		var width := minf(730,size.x-862) if page=="" else 730.0
		var x := center.x-width/2.0
		if page=="" and font.get_string_size(toast,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x>width-20:
			panel(Rect2(x,16,width,86),GLASS,15)
			draw_multiline_string(font,Vector2(x+12,41),toast,HORIZONTAL_ALIGNMENT_CENTER,width-24,17,3,GOLD,TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND)
		else:
			panel(Rect2(x,16 if page=="" else 4,width,46),GLASS,15)
			label(Vector2(x+10,46 if page=="" else 34),toast,19,GOLD,width-20,true)

func _title() -> void:
	var x := maxf(56,size.x*0.065)
	var y := center.y-275
	panel(Rect2(x,y,524,550),GLASS,28)
	draw_circle(Vector2(x+55,y+50),17,GOLD)
	draw_arc(Vector2(x+55,y+50),23,0.15,3.1,28,MINT,4,true)
	label(Vector2(x+92,y+57),"L U M I N E E R C O",19,MINT)
	label(Vector2(x+34,y+153),"PROJECT",74,WHITE)
	label(Vector2(x+32,y+244),"EARTH",96,WHITE)
	label(Vector2(x+41,y+293),"THE FIRST CROSSING",23,GOLD)
	label(Vector2(x+41,y+330),"Four islands. One ferry to bring them together.",19,SOFT)
	var keep: bool = game.has_save
	button(Rect2(x+40,y+362,444,63),"Continue journey" if keep else "Start your journey","continue" if keep else "new",true)
	button(Rect2(x+40,y+436,216,54),"New journey" if keep else "How to play","confirm" if keep else "guide")
	button(Rect2(x+268,y+436,216,54),"Controls" if keep else "Credits","guide" if keep else "credits")
	label(Vector2(x+41,y+527),"OFFLINE    /    ALPHA   0.2.0",16,SOFT)
	if game.save_problem:
		label(Vector2(x+40,y+574),"Unreadable save. Start fresh or restore a copy.",18,WHITE)

func minimap(rect: Rect2, big: bool) -> void:
	panel(rect,SEA,16)
	var c := rect.get_center()
	var scale_map := (rect.size.x-14)/120
	for road in IslandWorld.ROADS:
		for axis in [Vector2.RIGHT,Vector2.DOWN]:
			var shift: Vector2 = axis.orthogonal()*road*scale_map
			var edge: Vector2 = axis*(rect.size.x-15)/2
			draw_line(c+shift-edge,c+shift+edge,Color("#53747a"),6 if big else 4)
	for key in life.region.points:
		var loc := c+life.point(key)*scale_map
		var goal: bool = key == life.target()
		draw_circle(loc,9 if goal else 5,GOLD if goal else WHITE)
		if big:
			var idx: int = life.region.points.keys().find(key)+1
			draw_circle(loc,13,GOLD if goal else WHITE)
			label(loc+Vector2(-12,6),str(idx),16,INK,24,true)
	var p := c+life.pos*scale_map
	if big:
		draw_arc(p,16,0,TAU,32,MINT,4,true)
	else:
		var nose: Vector2 = game.world.heading(Vector2.UP)
		draw_colored_polygon(PackedVector2Array([p+nose*17,p+nose.orthogonal()*6,p-nose.orthogonal()*6]),MINT)
		draw_circle(p,8,INK)
		draw_circle(p,5,MINT)
	label(rect.position+Vector2(9,21),"N",15,MINT)

func _hud() -> void:
	if life.weather() == "Rain":
		for i in 68:
			var p := Vector2(fmod(i*317.0,size.x),fmod(i*109+game.world.tick*425,size.y))
			draw_line(p,p+Vector2(-5,14),Color("#dbf5fe7a"),1.7)
	var s := life.state
	panel(Rect2(22,20,335,125),GLASS)
	label(Vector2(41,52),life.region.name,25,WHITE,190)
	label(Vector2(246,52),"$%d" % MoneySystem.cash,23,GOLD,100)
	label(Vector2(41,84),"Day %d   /   %s   /   %s  •  %s" % [WorldTime.get_day()+1,WorldTime.get_time_string().left(5),life.season_name(),life.weather()],18,SOFT,300)
	var stats := ["health","hunger","thirst","stamina"]
	for i in 4:
		var x := 41.0+i*76
		var val := PlayerStats.get_stat(stats[i])/float(PlayerStats.max_stats[stats[i]])
		label(Vector2(x,111),["Health","Food","Water","Run"][i],15,WHITE)
		draw_rect(Rect2(x,120,65,6),SEA)
		draw_rect(Rect2(x,120,65*val,6),MINT if val>0.2 else GOLD)
	var distance := life.pos.distance_to(life.point(life.target()))
	panel(Rect2(22,157,335,84),GLASS)
	label(Vector2(40,190),life.goal_text() if s.pin == "" else "Pinned • "+life.title(s.pin),21,GOLD,300)
	label(Vector2(40,220),"%s   •   %d m     /     %d of 4" % [life.title(life.target()),roundi(distance),s.stamps.size()],17,WHITE,299)
	if s.driving:
		panel(Rect2(22,251,335,48),GLASS)
		label(Vector2(40,283),"Battery %d%%     /     %.1f km" % [s.fuel,s.miles/1000.0],19,MINT)
	minimap(Rect2(size.x-214,20,190,190),false)
	hits.append({"rect":Rect2(size.x-214,20,190,190),"id":"map"})
	button(Rect2(size.x-214,220,190,50),"Map   M","map")
	button(Rect2(size.x-421,20,88,52),"Bag  I","bag")
	button(Rect2(size.x-323,20,99,52),"Phone","phone")
	button(Rect2(size.x-323,81,99,52),"Pause","pause")
	button(Rect2(size.x-323,142,99,48),"View","view")
	button(Rect2(size.x-323,199,99,48),"Center","center")
	var to := life.point(life.target())-life.pos
	if to.length() > IslandLife.RADIUS:
		var dir := to.rotated(game.world.yaw).normalized()
		var pt := Vector2(center.x,137)+dir*31
		var v := dir.orthogonal()
		draw_colored_polygon(PackedVector2Array([pt+dir*18,pt-dir*15+v*16,pt-dir*9,pt-dir*15-v*16]),INK)
		draw_colored_polygon(PackedVector2Array([pt+dir*14,pt-dir*11+v*12,pt-dir*6,pt-dir*11-v*12]),GOLD)
	# Nearby prompts stay anchored to a stable HUD area even behind scenery.
	var near := life.closest()
	var talk: String = game.world.near_person()
	var action := "Interact"
	if near != "":
		action = life.title(near)
		if s.job != "" and near == life.job_target():
			action = "Complete stop"
	elif talk != "":
		action = "Talk • "+talk

	var stick_home := Vector2(137,size.y-135)
	draw_circle(stick_home,88,Color("#0c2637b0"))
	draw_arc(stick_home,87,0,TAU,64,SOFT,2,true)
	draw_circle(stick_home+stick*52,33,MINT)
	button(Rect2(size.x-245,size.y-109,220,82),action,"use",true)
	button(Rect2(size.x-245,size.y-179,106,60),"Exit" if s.driving else "Car","ride")
	button(Rect2(size.x-131,size.y-179,106,60),"Jump" if not s.driving else "Brake","jump")
	button(Rect2(241,size.y-105,110,62),"Walk" if game.running else "Run","run")
	panel(Rect2(center.x-278,size.y-57,556,44),GLASS,14)
	var help := "Drag the street to look around   •   Tap to exit View" if OS.has_feature("mobile") else "WASD  Move    •    Drag  Look    •    E  Use    •    C  View"
	label(Vector2(center.x-270,size.y-29),help,18,WHITE,540,true)

func _dialog() -> void:
	var s := life.state
	var place := life.closest()
	match page:
		"confirm":
			frame("New journey","Your previous autosave will be replaced.")
			option("Start over","new",true)
			option("Keep current save","back")
		"guide":
			frame("How to play","Tap the buttons or use arrows and Enter in menus.")
			paragraph("Take a job at Dispatch. Follow the gold arrow and press E at your stop. Visit the landmark on each island, then return to Mira in Nova City.")
			paragraph("WASD or stick to move. Drag to look and pinch to zoom. Center resets the camera. View hides controls until you tap. Shift runs, Space jumps, V calls your car.")
			paragraph("Buy food at the market. The clinic and flights are free. Use your phone to cancel a shift. Your progress saves after actions and every 30 seconds.")
			option("Got it","back",true)
		"credits":
			frame("Project Earth","The First Crossing   /   0.2.0")
			paragraph("A LumineerCo game made with Godot. Characters from MakeHuman. Surfaces and sky from Poly Haven. Fox from the Khronos sample collection. See notices for attribution.")
			option("Godot license","license")
			option("Third-party notices","notices")
		"notices":
			frame("Third-party notices","Artwork and engine   /   "+"%d of %d" % [notice_index+1,notices.size()])
			draw_multiline_string(font,Vector2(left+32,cursor+18),notices[notice_index],HORIZONTAL_ALIGNMENT_LEFT,574,16,17,SOFT,TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND)
			if notice_index>0:
				button(Rect2(left+32,top+530,270,54),"Previous","previous_notice")
			if notice_index+1<notices.size():
				button(Rect2(left+336,top+530,270,54),"Next","next_notice")
		"license":
			frame("Godot Engine","MIT license   •   godotengine.org/license")
			var lines := Engine.get_license_text().split("\n")
			var content := "\n".join(lines)
			draw_multiline_string(font,Vector2(left+32,cursor+15),content,HORIZONTAL_ALIGNMENT_LEFT,576,15,-1,SOFT,TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND)
		"pause":
			frame("Paused","%s    •    World clock stopped" % life.region.name)
			option("Resume","close",true)
			option("Save progress","save")
			option("Settings","settings")
			option("How to play","guide")
			option("Credits","credits")
			option("Save and return to title","title")
			if not OS.has_feature("web"):
				option("Save and quit","quit")
		"settings":
			frame("Settings","Changes are saved with this journey.")
			option("Sounds     /     "+("On" if s.sound else "Off"),"sound")
			option("Sun shadows     /     "+("On" if s.shadows else "Off"),"shadows")
			option("Relaxed needs     /     "+("On" if s.assist else "Off"),"assist")
			paragraph("Relaxed needs keeps hunger, thirst and energy above the danger zone. Turn off shadows to reduce graphics load.")
		"phone":
			frame("Phone","Level %d    /    %d XP    /    %d shifts    /    %d birds" % [PlayerStats.level,PlayerStats.total_xp,s.shifts,s.birds.size()])
			paragraph(life.goal_text()+"\n"+(jobs_hint() if s.job != "" else "Take paid work at Dispatch or explore at your own pace."))
			option("Island map","map",true)
			option("Messages  •  %d" % PhoneSystem.notifications.size(),"messages")
			option("Property and skills","profile")
			option("Field journal","journal")
			if s.job != "":
				option("Cancel shift  •  no pay","cancel")
			option("Clear pin" if s.pin != "" else "Show objective","unpin")
		"messages":
			frame("Messages","Recent updates from the islands")
			var notes := PhoneSystem.notifications
			if not notes.is_empty():
				message_index = clampi(message_index,0,notes.size()-1)
				var msg := notes[notes.size()-1-message_index]
				paragraph(msg.title+"\n"+msg.message)
				if message_index < notes.size()-1:
					option("Older","older")
				if message_index > 0:
					option("Newer","newer")
		"profile":
			frame("Local profile","Wallet $%d    /    Bank $%d" % [MoneySystem.cash,MoneySystem.bank_balance])
			paragraph("Garage • %s\nFlat • %s\nBusiness • %s" % ["Compact EV" if s.car else "Empty",("Furnished" if s.furniture else "Owned") if s.house else "Available","Pier café" if s.cafe else "Available"])
			for skill in ["driving","fitness","charisma","intelligence","crafting","cooking"]:
				label(Vector2(left+32,cursor+18),"%s   /   Level %d   /   %d XP" % [skill.capitalize(),PlayerStats.skills[skill],PlayerStats.skill_xp[skill]],20)
				cursor += 37
		"journal":
			frame("Bird journal","Spend an hour at any nature trail to record a bird.")
			for i in 4:
				label(Vector2(left+32,cursor+20),life.data.regions[i].name,22,GOLD)
				var found: Array[String] = []
				for species in life.data.wildlife[i]:
					found.append(species if species in s.birds else "?")
				label(Vector2(left+32,cursor+60),"   /   ".join(found),19,WHITE,560)
				cursor += 110
		"map":
			frame("Island map","Select a destination to pin it. The mint dot is you.")
			minimap(Rect2(left+25,top+139,338,338),true)
			var idx := 0
			for key in life.region.points:
				button(Rect2(left+377,cursor,241,45),"%d  %s" % [idx+1,life.title(key)],"pin/"+key,life.target()==key)
				cursor += 49
				idx += 1
			button(Rect2(left+30,top+508,323,62),"Track story or shift","unpin")
		"bag":
			frame("Your bag","Food %d   •   Water %d   •   Energy %d   •   Tap to use" % [PlayerStats.stats.hunger,PlayerStats.stats.thirst,PlayerStats.stats.energy])
			for code in ["apple","bread","milk","water_bottle"]:
				var qty := InventorySystem.get_item_count(code)
				if qty > 0:
					var item := ItemDatabase.get_item(code)
					option("%s × %d   /   %s" % [item.display_name,qty,item.get_use_text()],"eat/"+code)
			paragraph("Refill at the market. Free care is always available at CityCare.")
		"ending":
			frame("The first crossing","All four islands connected   /   +$600")
			paragraph("The first basket aboard carries Dev’s harvest. Isha calls from the ridge. Jin flashes the harbor light twice, and Mira writes your name on the first line of the crew log.")
			paragraph("You finished the story in %d shifts and %d flights. Stay to collect birds, grow crops, furnish your flat and run a café." % [s.shifts,s.rides])
			option("Continue in free roam","close",true)
			option("Save and return to title","title")
		"site":
			_site(place)

func jobs_hint() -> String:
	return life.jobs[life.state.job].description

func _site(place: String) -> void:
	var s := life.state
	frame(life.title(place),"%s   /   Cash $%d    •    Bank $%d" % [life.region.name,MoneySystem.cash,MoneySystem.bank_balance])
	if s.job != "" and life.job_target() == place:
		option("Complete %s stop" % life.jobs[s.job].job_name,"stop",true)
	match place:
		"dispatch":
			paragraph("%s   /   %s\n%s" % [life.region.host,life.region.trade,life.region.again if s.shifts>0 and s.region==0 else life.region.opening])
			if s.stamps.size()==4 and not s.finished and s.region==0:
				option("Launch the ferry","act/sail",true)
			if s.job == "":
				for code in life.jobs:
					var job: JobData = life.jobs[code]
					var details := " • needs a car" if code=="taxi" and not s.car else ""
					option("%s    /    $%d base%s" % [job.job_name,job.base_pay,details],"job/"+code,code=="parcel")
			else:
				option("Shift details","phone")
			option("Talk to "+life.region.host,"chat")
		"terminal":
			paragraph("Crew flights take one hour. You can always return home for free. Finish or cancel active work before boarding.")
			for i in 4:
				if i != s.region:
					option(life.data.regions[i].name+("    /    Connected" if i in s.stamps else "    /    Free flight"),"fly/"+str(i),i not in s.stamps)
		"market":
			var shop := ShopManager.get_shop(IslandLife.MARKET)
			for id in ["bread","water_bottle","milk"]:
				var price := shop.get_item_price(id)
				option("Buy %s   •   $%d     /     %d left" % [ItemDatabase.get_item(id).display_name,ceili(price),shop.get_item_stock(id)],"act/"+id)
				if InventorySystem.has_item(id):
					option("Sell one   •   $%d" % floori(price*0.7),"act/sell_"+id)
		"bank":
			option("Deposit $100","act/deposit")
			option("Withdraw up to $100","act/withdraw")
			var entries := MoneySystem.transaction_history
			for i in mini(entries.size(),5):
				var row: Dictionary = entries[-1-i]
				label(Vector2(left+40,cursor+30),"%s     %d" % [row.description,row.amount],19,SOFT)
				cursor += 40
		"garage":
			if s.car:
				option("Put car away" if s.driving else "Call car","ride",true)
				option("Charge battery   /   Free","act/charge")
				option("Change paint   /   $15","act/paint")
			else:
				option("Buy compact EV   /   $350","act/buy",true)
			paragraph("Use V or the car button anywhere. Move with your usual controls. Call the car again to park it.")
		"home":
			if not s.house:
				option("Buy Garden flat   /   $850","act/buy")
			elif not s.furniture:
				option("Install kitchen   /   $120","act/furnish")
			option("Sleep 8 hours   /   "+("Free" if s.house else "$20"),"act/sleep")
		"cafe":
			option("Eat lunch   /   $12","act/meal")
			if s.cafe:
				option("Collect $120   /   One shift per payout","act/collect")
			else:
				option("Buy the café   /   $1,200","act/buy")
		"clinic":
			option("Rest and recover   /   Free","act/aid")
		"landmark":
			paragraph(life.region.opening)
			if s.region==3:
				option("Plant seedlings" if s.crop<0 else "Harvest   /   %ds" % life.crop_seconds(),"act/restore",true)
			elif s.region not in s.stamps:
				option(life.region.task,"act/restore",true)
			else:
				paragraph("Connected. Visit the air terminal for the next crossing.")
		"park":
			option("Watch birds for one hour","act/observe",true)
			option("View field journal","journal")
