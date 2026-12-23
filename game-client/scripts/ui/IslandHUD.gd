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
	if page not in ["studio","try"]:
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
	if page in ["studio","try"]:
		left = center.x-36
	if page in ["rename","receipt"]:
		game.editor.position = center+Vector2(-280,-181)
	if page == "title":
		_title()
	elif page == "":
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
	label(Vector2(x+41,y+293),"NOIDA   /   SECTOR 63",23,GOLD)
	var keep: bool = game.has_save
	button(Rect2(x+40,y+318,444,60),"Review Noida save" if game.slots[1].files and (not game.has_sector or game.slots[1].recover) else ("Continue Noida" if game.has_sector else "Explore Noida"),"metro_continue" if game.has_sector else "metro_new",true)
	button(Rect2(x+40,y+387,444,54),"Review island save" if game.slots[0].files and (not keep or game.slots[0].recover) else ("Continue islands" if keep else "Explore the islands"),"continue" if keep else "new")
	button(Rect2(x+40,y+450,216,50),"New game" if keep or game.has_sector else "Credits","replay" if keep or game.has_sector else "credits")
	button(Rect2(x+268,y+450,216,50),"How to play","guide")
	button(Rect2(x+310,y+25,174,50),"Backups","backup_menu")
	label(Vector2(x+41,y+528),"0.5 P01   /    Map © OpenStreetMap contributors • ODbL",16,SOFT)
	if game.save_problem:
		label(Vector2(x+40,y+574),"Check Backups before starting a new game.",18,WHITE)

func minimap(rect: Rect2, big: bool) -> void:
	panel(rect,SEA,16)
	if life.city:
		_city_map(rect,big)
		return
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
	if life.weather() == "Rain" and not life.city:
		for i in 68:
			var p := Vector2(fmod(i*317.0,size.x),fmod(i*109+game.world.tick*425,size.y))
			draw_line(p,p+Vector2(-5,14),Color("#dbf5fe7a"),1.7)
	var s := life.state
	var compact: bool = life.city and s.sector.compact
	panel(Rect2(22,20,335,76 if compact else 125),GLASS)
	label(Vector2(41,52),life.region.name,25,WHITE,190)
	label(Vector2(246,52),"$%d" % MoneySystem.cash,23,GOLD,100)
	if life.city:
		label(Vector2(41,84),"%s    /    %s    /    %d°C   •   %s" % [WorldTime.get_time_string().left(5),life.season_name(),life.district.degrees(s.sector),life.weather()],18,SOFT,300)
	else:
		label(Vector2(41,84),"Day %d   /   %s   /   %s  •  %s" % [WorldTime.get_day()+1,WorldTime.get_time_string().left(5),life.season_name(),life.weather()],18,SOFT,300)
	var stats := ["health","hunger","thirst","stamina"]
	for i in (0 if compact else 4):
		var x := 41.0+i*76
		var val := PlayerStats.get_stat(stats[i])/float(PlayerStats.max_stats[stats[i]])
		label(Vector2(x,111),["Health","Food","Water","Run"][i],15,WHITE)
		draw_rect(Rect2(x,120,65,6),SEA)
		draw_rect(Rect2(x,120,65*val,6),MINT if val>0.2 else GOLD)
	var distance := life.pos.distance_to(life.point(life.target()))
	panel(Rect2(22,157,335,84),GLASS)
	label(Vector2(40,190),life.goal_text() if s.pin == "" else "Pinned • "+life.title(s.pin),21,GOLD,300)
	if life.city:
		label(Vector2(40,220),"%s   •   %d m    /    %d of 7" % [life.title(life.target()),roundi(distance),s.sector.chapter],17,WHITE,299)
	else:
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
	if to.length() > IslandLife.RADIUS and not game.inside():
		var dir := to.rotated(game.world.yaw).normalized()
		var pt := Vector2(center.x,137)+dir*31
		var v := dir.orthogonal()
		draw_colored_polygon(PackedVector2Array([pt+dir*18,pt-dir*15+v*16,pt-dir*9,pt-dir*15-v*16]),INK)
		draw_colored_polygon(PackedVector2Array([pt+dir*14,pt-dir*11+v*12,pt-dir*6,pt-dir*11-v*12]),GOLD)
	# Nearby prompts stay anchored to a stable HUD area even behind scenery.
	var near := life.closest()
	var talk: String = game.world.near_person()
	var action := "Interact"
	if game.inside():
		action = "Flat options"
	elif near != "":
		action = life.title(near)
		if s.job != "" and near == life.job_target():
			action = "Complete stop"
		elif life.story_running() and near==life.objective():
			action = "Story • Continue"
	elif life.nearby_trail()!="":
		action = Noida.TRAIL_NAMES[life.nearby_trail()]
	elif talk != "":
		action = "Talk • "+talk

	var stick_home := Vector2(137,size.y-135)
	draw_circle(stick_home,88,Color("#0c2637b0"))
	draw_arc(stick_home,87,0,TAU,64,SOFT,2,true)
	draw_circle(stick_home+stick*52,33,MINT)
	button(Rect2(size.x-245,size.y-109,220,82),action,"use",true)
	if game.inside():
		button(Rect2(size.x-245,size.y-179,220,60),"Exit flat","door")
	else:
		button(Rect2(size.x-245,size.y-179,106,60),"Exit" if s.driving else "Car","ride")
		button(Rect2(size.x-131,size.y-179,106,60),"Jump" if not s.driving else "Brake","jump")
		button(Rect2(241,size.y-105,110,62),"Walk" if game.running else "Run","run")
	if not s.plus.hints or compact:
		return
	panel(Rect2(center.x-278,size.y-57,556,44),GLASS,14)
	var help := "Drag the street to look around   •   Tap to exit View" if OS.has_feature("mobile") else "WASD  Move    •    Drag  Look    •    E  Use    •    C  View"
	label(Vector2(center.x-270,size.y-29),help,18,WHITE,540,true)

func _dialog() -> void:
	var s := life.state
	var place := life.closest()
	match page:
		"backup_menu":
			frame("Backups","Choose a world. The other save stays separate.")
			for slot in [1,0]:
				var row: Dictionary = game.slots[slot]
				var status := "Ready" if row.saved else "Empty"
				if row.files and not row.saved:
					status = "Locked" if row.lock!="" else "Needs attention"
				elif row.recover:
					status = "Recovery available"
				option(("Noida" if slot else "Islands")+"   •   "+status,"backups/"+str(slot),true)
			paragraph("Export a copy before changing phones. Files contain your profile and game progress. Keep them private.")
		"backups":
			var slot: int = game.backup_slot
			var row: Dictionary = game.slots[slot]
			frame("Noida backups" if slot else "Island backups","Slot %d   •   Offline storage" % slot)
			paragraph(row.summary)
			if row.lock=="":
				if row.saved:
					option("Continue from recovery copy" if row.recover else "Continue journey","metro_continue" if slot else "continue",true)
					option("Export a private copy","export_backup")
				option("Choose a backup to restore","import_backup")
				if row.backup:
					option("Review previous checkpoint","prior_backup")
				if row.files and not row.saved:
					option("Start over…","metro_confirm" if slot else "confirm")
			else:
				paragraph("Your files were kept. Use a compatible version before saving or restoring this world.")
			option("Copy diagnostic code","save_diagnostic")
		"restore":
			frame("Restore this save?","Only the selected world will change.")
			paragraph("Selected file   •   Format %d\n%s" % [game.backup_preview.version,game.backup_preview.summary])
			paragraph("Current slot\n"+game.slots[game.backup_slot].summary)
			option("Cancel and keep current save","back")
			option("Restore selected file","apply_backup",true)
		"replay":
			frame("New game","Each world has a separate save.")
			option("Start Noida again" if game.has_sector else "Start Noida","metro_confirm" if game.has_sector else "metro_new")
			option("Start the islands again" if game.has_save else "Start islands","confirm" if game.has_save else "new")
		"metro_confirm":
			frame("Replace Noida save?","Your island save stays available.")
			paragraph("Beginning a new Noida game replaces your current Noida character, items and progress.")
			option("Keep current save","back",true)
			option("Create replacement","metro_new")
		"confirm":
			frame("New journey","Starting replaces this profile, its items and any receipt access.")
			option("Create a new character","new",true)
			option("Keep current save","back")
		"guide":
			frame("How to play","Tap the buttons or use arrows and Enter in menus.")
			paragraph("Noida • Tap Metro desk and choose Courier. Follow the gold arrow, or open Phone → Book auto. Use the EV workshop bench after your shift. City life shows your next task and weather." if life.city else "Take a job at Dispatch. Follow the gold arrow and press E at your stop. Visit the landmark on each island, then return to Mira in Nova City.")
			paragraph("WASD or stick to move. Drag to look and pinch to zoom. Center resets the camera. View hides controls until you tap. Shift runs, Space jumps, V calls your car.")
			paragraph("Buy food at the market. The clinic is free. Use your phone to cancel a shift. Your progress saves after actions and every 30 seconds.")
			option("Got it","back",true)
		"credits":
			frame("Project Earth","Noida + The First Crossing   /   0.5.0 P01")
			paragraph("A LumineerCo game made with Godot. Characters from MakeHuman. Surfaces and sky from Poly Haven. Fox from the Khronos sample collection. See notices for attribution.")
			paragraph("Noida map © OpenStreetMap contributors, ODbL 1.0\nopenstreetmap.org/copyright\nOptional weather by Open-Meteo.com • CC BY 4.0")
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
			pair("Character","edit","Shop & pets","store")
			pair("Settings","settings","Stories","stories")
			option("How to play","guide")
			option("Credits","credits")
			option("Save and return to title","title")
			if not OS.has_feature("web"):
				option("Save and quit","quit")
		"settings":
			frame("Settings","Changes are saved with this journey.")
			pair("Sound  /  "+toggle(s.sound),"sound","Tips  /  "+toggle(s.plus.hints),"assist_hints")
			option("Camera speed     /     "+["Slow","Normal","Fast"][int(s.plus.look)],"look")
			option("Auto-start next story     /     "+toggle(s.plus.auto),"auto")
			if life.city:
				pair("Shadows  /  "+("Off" if s.sector.quality==0 else toggle(s.shadows)),"shadows","Graphics  /  "+["Eco","Balanced","High"][int(s.sector.quality)],"quality")
			else:
				option("Sun shadows     /     "+toggle(s.shadows),"shadows")
			option("Relaxed needs     /     "+("On" if s.assist else "Off"),"assist")
			paragraph("Relaxed needs protects food, water and energy. Eco reduces the camera range, shadow distance and rain density. Auto-start links side stories.")
			if life.city:
				pair("Compact HUD / "+toggle(s.sector.compact),"compact","Diagnostics","diagnostics")
			else:
				pair("Controls and help","guide","Diagnostics","diagnostics")
		"phone":
			frame("Phone","Level %d    /    %d XP    /    %d shifts    /    %d birds" % [PlayerStats.level,PlayerStats.total_xp,s.shifts,s.birds.size()])
			label(Vector2(left+32,cursor+21),life.goal_text(),20,GOLD,574)
			cursor += 40
			pair("Stories","stories","Shop & pets","store")
			pair("Character","edit","Skills & property","profile")
			if life.city:
				pair("City life","city","Book auto","routes",true)
			else:
				option("Island map","map",true)
			if life.city:
				pair("Street map","map","Messages","messages")
			else:
				option("Messages  •  %d" % PhoneSystem.notifications.size(),"messages")
			pair("Field journal","journal","Settings","settings")
			if s.job != "":
				option("Cancel shift  •  no pay","cancel")
			option("Clear pin" if s.pin != "" else "Show objective","unpin")
		"messages":
			frame("Messages","Recent local updates")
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
			frame(GameManager.player_data.name+"  /  Profile","Wallet $%d    /    Bank $%d" % [MoneySystem.cash,MoneySystem.bank_balance])
			paragraph("Garage • %s\nFlat • %s\nBusiness • %s" % [("Voyager EV" if s.plus.wagon else "Compact EV") if s.car else "Empty",("Furnished" if s.furniture else "Owned") if s.house else "Available",("Chai corner" if life.city else "Pier café") if s.cafe else "Available"])
			for skill in ["driving","fitness","charisma","intelligence","crafting","cooking"]:
				label(Vector2(left+32,cursor+18),"%s   /   Level %d   /   %d XP" % [skill.capitalize(),PlayerStats.skills[skill],PlayerStats.skill_xp[skill]],20)
				cursor += 37
		"journal":
			frame("Bird journal","Spend an hour at any nature trail to record a bird.")
			for i in 4:
				if life.city and i>0:
					break
				label(Vector2(left+32,cursor+20),life.region.name if life.city else life.data.regions[i].name,22,GOLD)
				var found: Array[String] = []
				for species in life.data.wildlife[i]:
					found.append(species if species in s.birds else "?")
				label(Vector2(left+32,cursor+60),"   /   ".join(found),19,WHITE,560)
				cursor += 110
		"map":
			frame("Sector 63" if life.city else "Island map","Select a destination to pin it. The mint dot is you.")
			minimap(Rect2(left+25,top+139,338,338),true)
			var idx := 0
			for key in life.region.points:
				button(Rect2(left+377,cursor,241,45),"%d  %s" % [idx+1,life.title(key)],"pin/"+key,life.target()==key)
				cursor += 49
				idx += 1
			if life.city:
				label(Vector2(left+30,top+486),"© OpenStreetMap contributors • ODbL",15,SOFT)
				button(Rect2(left+30,top+504,152,58),"Book auto","routes")
				button(Rect2(left+190,top+504,160,58),"Track goal","unpin")
			else:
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
		"diagnostics":
			frame("Graphics diagnostics","Live local readings • no personal data sent")
			paragraph("Engine %s  /  %s
FPS %d   •   Viewport %d × %d
3D render scale %.0f%%" % [Engine.get_version_info().string,RenderingServer.get_current_rendering_method(),Engine.get_frames_per_second(),int(size.x),int(size.y),100.0*get_viewport().scaling_3d_scale])
			paragraph("Per-frame objects %d  /  Draw calls %d
Video memory %.1f MB (0 if unavailable)
Camera range %.0f m" % [int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)),int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.0,game.world.camera.far])
			option("Controls and help","guide")
		"trail_guide":
			frame("Green Belt Trail","Walk from the Green belt • fictional nature extension")
			paragraph("Follow the tan paths to the turquoise markers. The bird hide is west-southwest and the pavilion southeast. Watch birds at the pond and take a quiet garden break.")
			for key in Noida.TRAIL:
				label(Vector2(left+32,cursor+22),"%s • %.0f m from you" % [Noida.TRAIL_NAMES[key],life.pos.distance_to(Noida.TRAIL[key])],22,GOLD)
				cursor += 48
			option("Street map","map")
		"trail":
			var stop:=life.nearby_trail()
			frame(Noida.TRAIL_NAMES.get(stop,"Green Belt Trail"),"Nature walk • offline activity")
			if stop=="pond":
				paragraph("Watch the pond from the deck. Add native birds to the existing field journal. No cash reward and no repeated XP for the same species.")
				option("Observe birds • 1 hour","trail_action/observe",true)
				option("Field journal","journal")
			elif stop=="pavilion":
				paragraph("Rest under the pavilion for 30 game minutes. Restore some stamina and energy. No meal or health recovery.")
				option("Take a garden break","trail_action/rest",true)
			else:
				paragraph("Move closer to a trail marker.")
			option("Trail guide","trail_guide")
		"city","routes","climate","locals","bench": _city_dialog()
		_: _extra_page()

func jobs_hint() -> String:
	return life.jobs[life.state.job].description

func _site(place: String) -> void:
	var s := life.state
	frame(life.title(place),"%s   /   Cash $%d    •    Bank $%d" % [life.region.name,MoneySystem.cash,MoneySystem.bank_balance])
	if s.job != "" and life.job_target() == place:
		option("Complete %s stop" % life.jobs[s.job].job_name,"stop",true)
	if life.city and place in ["terminal","landmark"]:
		if place=="terminal" and s.sector.chapter==6:
			option("Meet Asha • Finish the Blue Line story","sector_action/final",true)
		elif place=="landmark" and s.sector.chapter==5:
			option("Bring the tech hub online","sector_action/hub",true)
		else:
			paragraph("The Metro connects Sector 63 to the city. You can explore the local district in this build. Check City life for the next chapter.")
		option("City life","city")
		option("Book an auto","routes")
		return
	match place:
		"dispatch":
			paragraph("%s   /   %s\n%s" % [life.region.host,life.region.trade,life.region.again if s.shifts>0 and s.region==0 else life.region.opening])
			if s.stamps.size()==4 and not s.finished and s.region==0:
				option("Launch the ferry","act/sail",true)
			if s.job == "":
				for code in life.jobs:
					var job: JobData = life.jobs[code]
					var details := " • stay in car" if code=="taxi" and s.car else (" • needs a car" if code=="taxi" else "")
					option("%s    /    $%d base%s" % [job.job_name,job.base_pay,details],"job/"+code,code=="parcel")
			else:
				option("Shift details","phone")
			if life.city:
				pair("Talk to Asha","chat","Local stories","stories")
			else:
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
			if life.city and s.sector.chapter==1:
				option("Test repair bench   /   $175","bench",true)
			if s.car:
				option("Put car away" if s.driving else "Call car","ride",true)
				option("Charge battery   /   Free","act/charge")
				option("Change paint   /   $15","act/paint")
				option("Touring EV & accessories","store")
			else:
				option("Buy compact EV   /   $350","act/buy",true)
			paragraph("Use V or the car button anywhere. Move with your usual controls. Call the car again to park it.")
		"home":
			if life.city and s.house:
				option("Return to the street" if game.inside() else "Enter your flat","door",true)
			if not s.house:
				option("Buy PG flat   /   $850" if life.city else "Buy Garden flat   /   $850","act/buy")
			elif not s.furniture:
				option("Install kitchen   /   $120","act/furnish")
			if s.house:
				option("Home accessories","store")
			option("Sleep 8 hours   /   "+("Free" if s.house else "$20"),"act/sleep")
		"cafe":
			option("Eat lunch   /   $12","act/meal")
			if s.cafe:
				option("Collect $120   /   One shift per payout","act/collect")
				if life.city:
					option("Collect daily chai orders   /   $54 net","sector_action/auto")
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
			option("Adopt a companion","store")
			option("View field journal","journal")
			if life.city:
				option("Explore Green Belt Trail","trail_guide")

func toggle(on: bool) -> String:
	return "On" if on else "Off"

func pair(a: String, first: String, b: String, second: String, hot_a:=false, hot_b:=false) -> void:
	button(Rect2(left+32,cursor,282,54),a,first,hot_a)
	button(Rect2(left+326,cursor,282,54),b,second,hot_b)
	cursor += 62

func _extra_page() -> void:
	var e: Dictionary = life.state.plus
	var d: Dictionary = game.draft
	var sku: String = game.sku
	match page:
		"studio":
			frame("Character studio","Tap to cycle a style. Back discards your edits.")
			pair("Male","gender/male","Female","gender/female",not d.female,d.female)
			pair("Name  •  "+game.alias_text,"rename","Match a selfie","photo")
			pair("Skin  /  %d of 7" % [d.skin+1],"style/skin","Hair  /  %d of 5" % [d.hair+1],"style/hair")
			pair("Outfit  /  "+IslandExtras.DYES[int(d.dye)],"style/dye","Height  /  "+["Short","Medium","Tall"][int(d.height)],"style/height")
			pair("Rotate","turn","Full length" if game.world.close_up else "Closer look","zoom")
			cursor += 13
			label(Vector2(left+32,cursor+20),("Free name changes left  •  %d of 2" % [2-e.changes]) if game.in_game else "Choose a name now. You can change it twice for free.",18,SOFT,572)
			cursor += 43
			option("Save character" if game.in_game else "Begin journey","begin",true)
		"rename","receipt":
			var rename := page=="rename"
			frame("Choose a name" if rename else "Signed receipt","2–18 characters. No phone numbers or private details." if rename else "Paste the code provided after merchant verification.")
			cursor += 98
			option("Use this name" if rename else "Check receipt","submit",true)
			paragraph("Your first name is free. Saving a different name after starting uses one of two free changes. This limit belongs to this journey." if rename else "A screenshot, UPI reference or bank message cannot unlock an item. Keep the same journey until delivery.")
		"photo":
			frame("Match a selfie","Optional  /  Local processing  /  No upload")
			paragraph("Choose a front-facing photo of yourself. Center your face, with hair near the top and your shirt at the bottom. Use daylight for the closest color match.")
			paragraph("We match skin, hair and clothing colors to presets. You choose the model. Only your final style settings are stored. The game does not retain your picture.")
			option("Choose JPG or PNG   /   Up to 8 MB","import",true)
			option("Use manual controls","back")
		"stories":
			_story_page()
		"store":
			frame("Island shop","$%d game credits    /    Select an item for details" % MoneySystem.cash)
			for key in IslandExtras.CATALOG:
				var row: Array = IslandExtras.CATALOG[key]
				var status := "$%d" % row[1]
				if key in e.owned:
					status = "Equipped" if IslandExtras.equipped(e,key) else "Owned"
				option(row[0]+"     /     "+status,"inspect/"+key)
			cursor += 13
			option("Optional finishes   •   INR 5 and 10","premium")
			label(Vector2(left+32,cursor+20),"All story chapters are free. Credits are earned in play.",18,SOFT,574)
		"details":
			var key: String = game.selected
			var item: Array = IslandExtras.CATALOG[key]
			frame(item[0],"$%d game credits available" % MoneySystem.cash)
			paragraph({"fox":"An animated fox walks beside you and rests when you drive.","fawn":"A young deer follows you on foot. Take one companion at a time.","garden":"Add a pair of flowering planters at your Garden flat. You need to own the flat.","wagon":"An electric estate car with roof rails. Buy the compact EV at Motor works first. Both cars share a battery and paint.","outfit":"Switch to a trail jacket or a tee with jeans, alternate hair and shoes. Change the color in Character studio."}[key])
			var action := "Buy and equip   /   $%d credits" % item[1]
			if key in e.owned:
				action = "Store for later" if IslandExtras.equipped(e,key) else "Equip free"
			option(action,"equip",true)
			option("Return to shop","back")
		"premium":
			frame("Studio finishes","Optional real-money cosmetics   /   INR")
			paragraph("Try a finish on your 3D character for free. These colors have no effect on rewards, skills or access to the story.")
			for key in IslandCheckout.PRICES:
				option("%s    /    %s" % [IslandCheckout.TITLES[key],"Owned" if e.receipts.has(key) else "Rs %d" % (IslandCheckout.PRICES[key]/100)],"sample/"+key)
			paragraph("UPI is available for this merchant build. Receipts are delivered after manual review." if IslandCheckout.enabled() else "Preview only in this build. Payments are off. Do not send money.")
		"try":
			frame(IslandCheckout.TITLES[sku],"Studio preview   /   Rs %d" % (IslandCheckout.PRICES[sku]/100))
			pair("Rotate","turn","Zoom","zoom")
			if e.receipts.has(sku):
				option("Remove finish" if e.premium==sku else "Apply finish","apply",true)
			elif IslandCheckout.enabled():
				option("Review order","checkout",true)
				option("Redeem signed receipt","receipt")
			else:
				paragraph("Preview only. Real-money purchases are disabled. You can change your regular clothes and colors using game credits or the free studio.")
			option("Return to collection","back")
		"payment_help":
			frame("Payment pending","Avoid paying twice.")
			paragraph("If money left your bank, leave the order pending and contact "+IslandCheckout.CONTACT+" with your reference. Only clear it after the bank confirms failure or cancellation.")
			option("Keep pending","back",true)
			option("Bank confirmed no charge • Clear pending","clear_pending")
		"payment":
			frame("Review UPI order",IslandCheckout.TITLES[sku]+"   /   Rs %d" % (IslandCheckout.PRICES[sku]/100))
			paragraph("Pay LumineerCo at "+IslandCheckout.VPA+". Check the bank name in your UPI app. One journey only. Replacing this journey or deleting game data loses access.")
			paragraph("Send the order reference and bank transaction ID to "+IslandCheckout.CONTACT+" for manual verification and receipt delivery. Never share a PIN or OTP.")
			option("Copy   /   "+IslandCheckout.order_id(GameManager.player_data.player_id,sku),"copy")
			if e.order=="":
				option("Open UPI app","pay",true)
			else:
				option("Pending   •   "+IslandCheckout.TITLES[e.order]+"   /   Get help","payment_help")
			option("Redeem signed receipt","receipt")

func _story_page() -> void:
	var e: Dictionary = life.state.plus
	var story := IslandTales.offer(life)
	var card: Array = story.card
	frame(story.title,"%s   /   %s   /   %d stories finished" % [story.npc,life.region.name,e.completed])
	paragraph(story.line)
	var here: bool = life.closest()==story.goal
	label(Vector2(left+32,cursor+19),"Stop %d of 3    •    %s" % [e.stage+1,life.title(story.goal)],21,GOLD,562)
	cursor += 39
	if life.state.job!="":
		paragraph("Your shift has priority. Finish or cancel it to follow this story.")
	elif not life.story_running():
		option("Resume story" if e.active else "Start story","accept",true)
	elif not here:
		option("Track this stop","unpin",true)
	elif e.stage==0:
		option(card[3][0]+"   •   Charisma","scene/0",true)
		option(card[4][0]+"   •   Crafting","scene/1")
	else:
		option("File story   /   +$%d" % story.pay if e.stage==2 else "Help "+story.npc,"scene/2",true)
	if life.story_running() and life.state.job=="":
		if here:
			pair("Other actions","venue","Pause story","pause_story")
		else:
			option("Pause story","pause_story")
	pair("Skip story","skip","Auto-next  /  "+toggle(e.auto),"auto")

func _city_dialog() -> void:
	var c: Dictionary = life.state.sector
	var date := Noida.date_at(WorldTime.get_day())
	match page:
		"city":
			frame("City life","Year %d   /   Month %d   /   Day %d   •   %d of 10 stops visited" % [date[0],date[1],date[2],c.visits.size()])
			paragraph("%s  •  %s\n%s" % [Noida.CHAPTERS[c.chapter][1],life.title(Noida.CHAPTERS[c.chapter][0]),[
				"Take a shift and finish every marked stop.",
				"Open the test bench and repeat its numbered pattern.",
				"Earn $850 from shifts or stories. Buy your PG flat.",
				"Watch birds at the green belt for an hour.",
				"Start a story on your phone. Follow all three stops.",
				"Visit the tech hub to switch on the new network.",
				"Meet Asha at the station for your award.",
				"Explore freely. Run a café and collect daily orders."][c.chapter]])
			pair("Stories","stories","Book auto","routes",true)
			pair("Weather","climate","Neighbours","locals")
			paragraph("Game credits only   /   $%d earned after aid\n$%d aid available  •  $%d due\nAid covers meals, sleep and rides. Up to half of job earnings repays used aid." % [c.earned,c.support,c.debt])
			option("Request 40 aid credits  /  Wallet below $20, bank $0","sector_action/aid")
		"routes":
			frame("Book an auto","10 min   /   $5 per ride   •   Metro desk is free")
			for i in 5:
				var a: String = Noida.TITLES.keys()[i*2]
				var b: String = Noida.TITLES.keys()[i*2+1]
				pair(life.title(a),"transport/"+a,life.title(b),"transport/"+b,a==life.target(),b==life.target())
			paragraph("Gold marks your destination. Booking takes you to that stop and parks your car. Taxi passengers need you to drive.")
		"climate":
			var live: bool = life.district.fresh() and c.climate==0
			frame("Weather","%s   /   %s   /   %d°C" % ["Open-Meteo" if live else "Simulation",life.weather(),life.district.degrees(c)])
			option("Seasonal cycle","climate_mode/0",c.climate==0)
			pair("Summer heat","climate_mode/1","Monsoon rain","climate_mode/2",c.climate==1,c.climate==2)
			pair("Clear autumn","climate_mode/3","Winter mist","climate_mode/4",c.climate==3,c.climate==4)
			paragraph("Refresh sends a one-time request to Open-Meteo.com with fixed Noida coordinates. The service sees your IP address. No GPS, photo or save data is sent. Results last 30 minutes.")
			option("Refreshing…" if game.forecast else "Refresh from Open-Meteo","observe")
		"locals":
			frame("Neighbours","Local goals and days you talked  •  Last five per person")
			for i in Noida.LOCALS.size():
				var n: Dictionary = c.neighbors[i]
				label(Vector2(left+32,cursor+27),Noida.LOCALS[i],20,GOLD)
				label(Vector2(left+154,cursor+27),["Work","Housing","Study","Business"][n.goal]+"   /   "+("Struggling" if n.mood<0 else ("Friendly" if n.mood>0 else "Quiet")),19,WHITE)
				label(Vector2(left+508,cursor+27),"%d days" % n.memory.size(),17,SOFT)
				cursor += 55
		"bench":
			frame("Workshop test","Repeat the numbered circuit in order.")
			paragraph("Target     /     "+"   ".join(game.sequence.split(""))+"\nEntered   /     "+"   ".join(game.wiring.split("")))
			for i in 3:
				option(["1    /    Power","2    /    Sensor","3    /    Indicator"][i],"switch/"+str(i+1))

func _city_map(rect: Rect2,big: bool) -> void:
	var geo: MapSurface = game.world.geo
	var c := rect.get_center()
	var m := (rect.size.x-16.0)/1770.0 if big else 2.0
	var origin := Vector2(0,15) if big else life.pos
	var anchor := c-origin*m
	if big:
		draw_set_transform(anchor,0,Vector2(m,m))
		for line in geo.streets:
			draw_polyline(line,Color("#668489"),7)
		for line in geo.rails:
			draw_polyline(line,Color("#70bbf5"),11)
		draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	else:
		draw_texture_rect_region(geo.atlas,rect.grow(-5),Rect2(life.pos-Vector2(45,45)-Noida.AREA.position+Vector2(50,50),Vector2(90,90)))
	var i := 0
	for key in life.region.points:
		var pos := anchor+life.point(key)*m
		if big:
			var offset: Vector2 = [Vector2(13,-57),Vector2(-32,-26),Vector2(-33,12),Vector2(8,36),Vector2(36,58),Vector2(44,-34),Vector2(49,-25),Vector2(50,18),Vector2(24,-6),Vector2(0,0)][i]
			draw_line(pos,pos+offset,SOFT,1.2)
			pos += offset
		i += 1
		if not rect.grow(-7).has_point(pos):
			continue
		draw_circle(pos,12 if big else 5,GOLD if life.target()==key else WHITE)
		if big:
			label(pos+Vector2(-12,6),str(i),16,INK,24,true)
	for key in Noida.TRAIL:
		var trail_pos: Vector2 = anchor+Noida.TRAIL[key]*m
		if rect.grow(-7).has_point(trail_pos):
			draw_arc(trail_pos,5 if big else 7,0,TAU,12,MINT,2)
	var p := anchor+life.pos*m
	var nose: Vector2 = game.world.heading(Vector2.UP)
	draw_colored_polygon(PackedVector2Array([p+nose*14,p+nose.orthogonal()*7,p-nose.orthogonal()*7]),MINT)
	draw_circle(p,6,INK)
	draw_circle(p,4,MINT)
	label(rect.position+Vector2(9,21),"N",15,MINT)
