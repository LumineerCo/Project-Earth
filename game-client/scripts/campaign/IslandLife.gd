## IslandLife.gd
## Local career, property, transport and ferry restoration campaign.
## Stages 4 and 5
extends RefCounted
class_name IslandLife

var district := Noida.new()
var city: bool:
	get: return state.has("sector")

const FILE := "res://data/campaign/islands.json"
const RADIUS := 4.2
const MARKET := "grocery_old_town_01"
const PAINT := ["#ee624a", "#5abbcb", "#ffcd53", "#ede9da"]
const SEASONS := ["Spring", "Summer", "Autumn", "Winter"]
const WEATHER := ["Clear", "Breeze", "Rain", "Clear", "Mist"]
const CROP_TIME := 2400
const INITIAL := {
	"region": 0, "x": -10.0, "z": -2.5, "rides": 0, "car": false, "driving": false,
	"fuel": 100.0, "paint": 0, "house": false, "furniture": false, "cafe": false,
	"paid": -1, "last_shift": -1, "crop": -1.0, "harvests": 0, "job": "", "step": 0, "shifts": 0,
	"visited": [], "stamps": [], "friends": {}, "birds": [], "finished": false,
	"pin": "", "miles": 0.0, "sound": true, "shadows": true, "assist": false, "plus":IslandExtras.DEFAULT
}
var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE))
var jobs: Dictionary = {}
var state: Dictionary:
	get: return GameManager.player_data.life
var region: Dictionary:
	get: return Noida.REGION if city else data.regions[int(state.region)]
var pos: Vector2:
	get: return Vector2(state.x, state.z)
	set(value):
		state.x = value.x
		state.z = value.y

func _init() -> void:
	for row in data.jobs:
		jobs[row.job_id] = JobData.from_dict(row)

func begin(noida := false) -> void:
	GameManager.start_new_game()
	GameManager.player_data.life = INITIAL.duplicate(true)
	state.visited.append(0)
	if noida:
		state.sector = Noida.DEFAULT.duplicate(true)
		district.start(state.sector)
		pos = Vector2(-576,1.2)
		data.residents = Noida.LOCALS.duplicate()
	else:
		WorldTime.set_time_scale(120)
		data = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	PhoneSystem.add_notification("Asha • Sector 63" if city else "Mira • Nova City", region.opening)
	InventorySystem.add_item(ItemDatabase.get_item("apple"), 2)
	InventorySystem.add_item(ItemDatabase.get_item("water_bottle"), 2)

func point(key: String) -> Vector2:
	var pair: Array = region.points[key]
	return Vector2(pair[0], pair[1])

func title(key: String) -> String:
	if city:
		return Noida.TITLES.get(key,"")
	if key == "landmark":
		return region.landmark
	return data.places.get(key, "")

func closest() -> String:
	var distance := RADIUS
	var result := ""
	for key in region.points:
		var d := pos.distance_to(point(key))
		if d <= distance:
			distance = d
			result = key
	return result

func nearby_trail() -> String:
	if not city or state.driving:
		return ""
	for key in Noida.TRAIL:
		if pos.distance_to(Noida.TRAIL[key]) <= RADIUS:
			return key
	return ""

func trail_action(action: String) -> String:
	var site := nearby_trail()
	if site == "pond" and action == "observe":
		return observe_bird()
	if site == "pavilion" and action == "rest":
		WorldTime.game_time_seconds += 1800
		PlayerStats.set_stat("stamina",PlayerStats.get_stat("stamina")+35)
		PlayerStats.set_stat("energy",PlayerStats.get_stat("energy")+15)
		return "Garden break • 30 minutes. Stamina and energy recovered."
	return "Walk to the marked trail stop first."

func observe_bird() -> String:
	var birds: Array = data.wildlife[int(state.region)]
	var bird: String = birds[floori(WorldTime.get_total_seconds() / 3600.0) % birds.size()]
	if bird not in state.birds:
		state.birds.append(bird)
		PlayerStats.add_xp(40)
	WorldTime.game_time_seconds += 3600
	return "%s spotted • %d/%d in your field journal." % [bird, state.birds.size(),5 if city else 20]

func weather() -> String:
	if city:
		return district.weather(state.sector)
	var index := (WorldTime.get_day() * 3 + WorldTime.get_hour() / 4 + int(state.region) + 3) % 5
	return WEATHER[index]

func season_name() -> String:
	if city:
		return Noida.SEASONS[Noida.season_id(state.sector,WorldTime.get_day())]
	return SEASONS[(WorldTime.get_day() / 3) % 4]

func story_running() -> bool:
	return state.plus.active and not state.plus.get("paused",false)

func objective() -> String:
	if state.job != "":
		return job_target()
	if story_running():
		return IslandTales.offer(self).goal
	if city:
		return Noida.CHAPTERS[int(state.sector.chapter)][0]
	if state.shifts == 0:
		return "dispatch"
	if not state.region in state.stamps:
		return "landmark"
	if state.stamps.size() < 4 or state.region != 0:
		return "terminal"
	if not state.finished:
		return "dispatch"
	return "cafe" if not state.cafe else "park"

func goal_text() -> String:
	if state.job != "":
		return "%s • %s" % [jobs[state.job].job_name, title(job_target())]
	if story_running():
		return IslandTales.offer(self).title+"  •  "+str(state.plus.stage+1)+"/3"
	if city:
		return Noida.CHAPTERS[int(state.sector.chapter)][1]
	if state.shifts == 0:
		return "Meet %s • Take a shift" % region.host
	if not state.region in state.stamps:
		if state.region == 3 and state.crop >= 0:
			return "Harvest at Willow Farm • %ds" % crop_seconds()
		return region.task
	if state.stamps.size() < 4:
		return "Fly to an unmarked island"
	if state.region != 0:
		return "Return to Nova City"
	if not state.finished:
		return "Meet Mira • Launch the ferry"
	return "Free roam • " + ("Explore the trails" if state.cafe else "Own a café")

func target() -> String:
	return state.pin if state.pin != "" else objective()

func job_stops() -> Array:
	for row in data.jobs:
		if row.job_id == state.job:
			if state.job == "parcel":
				return [row.goals[int(state.shifts) % row.goals.size()]]
			return row.goals
	return []

func job_target() -> String:
	return job_stops()[int(state.step)]

func pay(credits: int, skill: String) -> bool:
	if not (Noida.reward(state.sector,credits) if city else MoneySystem.add_cash(credits)):
		return false
	PlayerStats.add_xp(credits)
	PlayerStats.add_skill_xp(skill, 60)
	return true

func start_shift(code: String) -> String:
	if closest() != "dispatch" or state.job != "" or not jobs.has(code):
		return "Visit "+title("dispatch")+" with no active shift."
	if code == "taxi" and not state.car:
		return "Buy a car at "+title("garage")+" first."
	state.job = code
	state.pin = ""
	state.step = 0
	return jobs[code].description

func finish_stop() -> String:
	if state.job == "" or closest() != job_target():
		return "Follow the gold waypoint."
	if state.job == "taxi" and not state.driving:
		return "Get in your car first."
	if state.step + 1 < job_stops().size():
		state.step += 1
		state.pin = ""
		return "Stop logged. Next up • " + title(job_target())
	var job: JobData = jobs[state.job]
	var reward := job.base_pay + 10 * mini(10, int(PlayerStats.skills[job.required_skill]) - 1)
	if not pay(reward, job.required_skill):
		return "Wallet full. Deposit cash at the bank first."
	state.shifts += 1
	state.job = ""
	state.step = 0
	state.pin = ""
	if city:
		district.update(self)
		return "Shift complete. $%d gross • %s XP +60" % [reward,job.required_skill]
	return "Shift complete. +$%d • %s XP +60" % [reward, job.required_skill]

func crop_seconds() -> int:
	return maxi(0, ceili((state.crop + CROP_TIME - WorldTime.get_total_seconds()) / WorldTime.time_scale))

func stamp() -> String:
	if closest() != "landmark" or state.shifts < 1:
		return "Finish your first shift for the ferry crew."
	if state.region == 3:
		if state.crop < 0:
			state.crop = WorldTime.get_total_seconds()
			return "Planted. Come back in 20 seconds to harvest."
		if crop_seconds() > 0:
			return "Growing • %ds left" % crop_seconds()
		if not pay(80, "crafting"):
			return "Deposit cash before harvesting."
		state.crop = -1
		state.harvests += 1
	elif state.region in state.stamps:
		return "This island is already connected."
	elif not pay(100, "intelligence"):
		return "Deposit cash at the bank first."
	if not state.region in state.stamps:
		state.stamps.append(int(state.region))
	state.pin = ""
	return "%s ready • %d/4 • +$%d" % [region.name, state.stamps.size(), 80 if state.region == 3 else 100]

func sail() -> String:
	if state.finished or state.stamps.size() != 4 or closest() != "dispatch" or state.region != 0:
		return "Reconnect all four islands and return to Mira."
	if not pay(600, "charisma"):
		return "Make space in your wallet first."
	state.finished = true
	state.pin = ""
	return "The first ferry sails at dawn. Crew bonus +$600."

func travel(index: int) -> String:
	if city:
		return "Use your phone to book a local ride."
	if closest() != "terminal" or index == state.region or index < 0 or index >= data.regions.size():
		return "Choose a different destination at the terminal."
	if state.job != "":
		return "Finish your shift or cancel it on the phone."
	if state.plus.active:
		return "Finish or skip your local story before flying, even if paused."
	# The free crew route prevents a player being stranded without cash.
	state.region = index
	state.driving = false
	state.rides += 1
	state.pin = ""
	pos = point("terminal") - Vector2(0, 2.0)
	WorldTime.game_time_seconds += 3600
	if index not in state.visited:
		state.visited.append(index)
	PhoneSystem.add_notification(region.host + " • " + region.name, region.opening)
	return "Welcome to " + region.name

func park_car() -> bool:
	state.driving = false
	if state.job=="taxi" and state.step>0:
		state.step = 0
		state.pin = ""
		PhoneSystem.add_notification("Taxi","Ride interrupted. Return to "+title("terminal")+" for pickup.")
		return true
	return false

func ride() -> String:
	if not state.car:
		return "Buy a car at "+title("garage")+"."
	if not state.driving and state.fuel <= 0:
		return "Visit "+title("garage")+" for a free recharge."
	if state.driving:
		return "Pickup reset. Drive back to "+title("terminal")+"." if park_car() else "Car stored in your garage."
	state.driving = true
	return "Drive with the movement controls."

const NEIGHBORS := [
	"Try the night shift. The pier lamps look like stars from the curb.",
	"Keep an apple for the walk back. You can eat straight from your bag.",
	"I take the crew flights. Just wrap up your shift and stories first.",
	"My first car ran out of charge here. Motor works topped it up for free.",
	"Check the trail each hour. You might see a new bird.",
	"I run the café. Work a shift before coming back for the next day's share.",
	"Save for the kitchen. Breakfast is included every time you sleep.",
	"The phone has stories from our neighbors. We could use a hand."
]

func talk(name: String) -> String:
	if name!=region.host and name not in data.residents:
		return "Find a resident nearby."
	var key := str(int(state.region)) + "/" + name
	var friend: Dictionary = state.friends.get(key, {"day":-1, "visits":0})
	if friend.day == WorldTime.get_day():
		return "%s remembers you. Come back tomorrow." % name
	friend.visits += 1
	friend.day = WorldTime.get_day()
	state.friends[key] = friend
	PlayerStats.add_skill_xp("charisma", 30)
	MemoryEventBus.record_simple(MemoryEventType.CONVERSATION, "player", key)
	if city and name!=region.host:
		return district.greeting(self,name)
	if name==region.host:
		return "%s • %s" % [name,region.opening if friend.visits==1 else region.again]
	if friend.visits%3==0 and InventorySystem.add_item(ItemDatabase.get_item("apple"),1)==0:
		return "%s • Good to see you again, %s. Here’s an apple for the road." % [name,GameManager.player_data.name]
	if story_running() and IslandTales.offer(self).npc==name:
		return name+" • "+IslandTales.offer(self).line
	var hint: int = (data.residents.find(name)+int(friend.visits)-1)%NEIGHBORS.size()
	return "%s • %s" % [name,NEIGHBORS[hint]]

func rest(hours: int) -> void:
	WorldTime.game_time_seconds += hours * 3600
	for stat in ["stamina","health","energy"]:
		PlayerStats.set_stat(stat, PlayerStats.max_stats[stat])

func interact(place: String, action: String) -> String:
	if place.is_empty() or closest() != place or (city and action in ["restore","sail"]):
		return "Move closer first."
	match [place, action]:
		["garage","buy"]:
			if not state.car and MoneySystem.spend_cash(350):
				state.car = true
				return ride()
		["garage","paint"]:
			if state.car and MoneySystem.spend_cash(15):
				state.paint = (int(state.paint) + 1) % PAINT.size()
				return "Fresh paint applied."
		["garage","charge"]:
			if state.car:
				state.fuel = 100.0
				return "Battery full."
		["home","buy"]:
			if not state.house and MoneySystem.spend_cash(850):
				state.house = true
				return "You own the flat. Sleep here for free."
		["home","furnish"]:
			if state.house and not state.furniture and MoneySystem.spend_cash(120):
				state.furniture = true
				return "Kitchen installed. Breakfast included with every rest."
		["home","sleep"]:
			if state.house or (Noida.essential(state.sector,20) if city else MoneySystem.spend_cash(20)):
				rest(8)
				if state.furniture:
					PlayerStats.set_stat("thirst", 100)
					PlayerStats.set_stat("hunger", 100)
				return "Eight hours later • fully rested."
		["cafe","buy"]:
			if not state.cafe and MoneySystem.spend_cash(1200):
				state.cafe = true
				state.paid = WorldTime.get_day()
				state.last_shift = state.shifts
				return "Café open. Work a shift and collect tomorrow."
		["cafe","collect"]:
			if state.cafe and state.shifts > state.last_shift and state.paid < WorldTime.get_day() and pay(120, "cooking"):
				state.paid = WorldTime.get_day()
				state.last_shift = state.shifts
				return "Today's takings • +$120"
			return "Work a new shift and wait until the next day. Check wallet space."
		["cafe","meal"]:
			if (Noida.essential(state.sector,12) if city else MoneySystem.spend_cash(12)):
				PlayerStats.set_stat("thirst", 100)
				PlayerStats.set_stat("hunger", 100)
				return "Lunch served • hunger and thirst restored."
		["clinic","aid"]:
			rest(1)
			PlayerStats.set_stat("thirst", 100)
			PlayerStats.set_stat("hunger", 100)
			return "Community clinic • fully recovered."
		["bank","deposit"]:
			if MoneySystem.deposit(100):
				return "Deposited $100."
		["bank","withdraw"]:
			if MoneySystem.withdraw(mini(100, MoneySystem.bank_balance)):
				return "Withdrawal complete."
		["park","observe"]:
			return observe_bird()
		["landmark","restore"]:
			return stamp()
		["dispatch","sail"]:
			return sail()
		["market",_]:
			if action.begins_with("sell_"):
				return "Item sold." if ShopManager.player_sell(MARKET, action.trim_prefix("sell_")) else "No stock or buyer."
			return "Added to bag." if ShopManager.player_buy(MARKET, action) else "Check cash, stock and bag space."
	return "Check ownership and available cash."
