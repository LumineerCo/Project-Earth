## Sector 63. Only fictional, nonconvertible game credits are used.
class_name Noida
extends RefCounted

const MAP := "res://sector/noida.json"
const AREA := Rect2(-885,-690,1770,1410)
const REGION := {"name":"Sector 63","host":"Asha","trade":"Transit coordinator",
	"opening":"The Metro is running. Help us reopen the electronics hub. Start a Courier shift for the parts counter.",
	"again":"Check your phone for the next stop. You can call an auto if you need a lift.",
	"landmark":"Tech hub","points":{"dispatch":[-574,-2],"terminal":[-586,-19],
	"market":[-575,27],"garage":[-504,80],"home":[-513,166],"cafe":[-574,-18],
	"clinic":[-242,-197],"bank":[-260,112],"park":[-329,60],"landmark":[43,249]}}
const TITLES := {"dispatch":"Metro desk","market":"Parts market","bank":"Local bank","home":"PG flat",
	"terminal":"Electronic City","cafe":"Chai corner","park":"Green belt","clinic":"Health centre","garage":"EV workshop","landmark":"Tech hub"}
# Fictional green-belt expansion inside the existing mapped park boundary.
# Not new campaign IDs: prior v5 checkpoints and all existing routes remain valid.
const TRAIL := {"pond":Vector2(-372,86),"pavilion":Vector2(-296,102)}
const TRAIL_NAMES := {"pond":"Bird hide","pavilion":"Garden pavilion"}
const LOCALS := ["Ravi","Anika","Deepak","Preeti","Iqbal","Nisha","Kabir","Meera"]
const SEASONS := ["Summer","Monsoon","Autumn","Winter"]
const DEFAULT := {"chapter":0,"start_day":0,"settled":0,"debt":0,"support":0,"earned":0,
	"auto_day":-1,"compact":false,"quality":1,"visits":[],"neighbors":[],"climate":0}
const CHAPTERS := [
	["dispatch","Take your first shift"],
	["garage","Test the repair bench"],
	["home","Secure a place to live"],
	["park","Record a bird at the park"],
	["dispatch","Complete one phone story"],
	["landmark","Power up the tech hub"],
	["terminal","Return to Electronic City"],
	["dispatch","Free roam • Build a business"]
]
const TEMP := [42,32,28,15]
const WEATHER_URL := "https://api.open-meteo.com/v1/forecast?latitude=28.6280&longitude=77.3811&current=temperature_2m,weather_code"
var observed := ""
var temperature := 0
var received := -1
var _last_day := -1

static func date_at(day: int) -> Array:
	day = maxi(0,day)
	return [day/180+1,(day%180)/15+1,day%15+1,(day%180)/45]

static func season_id(c: Dictionary,day: int) -> int:
	return int(c.climate-1) if c.climate>0 else (day%180)/45

static func parse_observation(value: Variant) -> Dictionary:
	if not value is Dictionary or not value.get("current") is Dictionary:
		return {}
	var now: Dictionary = value.current
	for k in ["temperature_2m","weather_code"]:
		if not (now.get(k) is float or now.get(k) is int) or not is_finite(now[k]):
			return {}
	var t: float = now.temperature_2m
	if now.weather_code<0 or now.weather_code>99:
		return {}
	var code: int = int(now.weather_code)
	if t < -25 or t > 60 or now.weather_code!=code:
		return {}
	if code not in [0,1,2,3,45,48,51,53,55,56,57,61,63,65,66,67,71,73,75,77,80,81,82,85,86,95,96,99]:
		return {}
	var weather := "Rain" if code>=51 else ("Mist" if code>=45 else ("Breeze" if code>=2 else "Clear"))
	return {"temperature":roundi(t),"weather":weather}

func fresh() -> bool:
	return received>=0 and Time.get_ticks_msec()-received<1800000

func weather(c: Dictionary) -> String:
	if fresh() and c.climate==0:
		return observed
	var day := WorldTime.get_day()
	var season := season_id(c,day)
	var hour := WorldTime.get_hour()
	if c.climate>0:
		return ["Heat","Rain","Clear","Mist"][season]
	if season==1 and (day*3+hour/3)%5<3:
		return "Rain"
	if season==3 and hour<11:
		return "Mist"
	if season==0 and hour in range(11,18):
		return "Heat"
	return "Clear" if (day+hour/4)%2 else "Breeze"

func degrees(c: Dictionary) -> int:
	if fresh() and c.climate==0:
		return temperature
	return TEMP[season_id(c,WorldTime.get_day())]-roundi(5.0*(1-cos((WorldTime.get_hour()-14)*TAU/24.0)))

func start(c: Dictionary) -> void:
	observed = ""
	received = -1
	var india := int(Time.get_unix_time_from_system())+19800
	var local := Time.get_datetime_dict_from_unix_time(india)
	var day := posmod(int(local.month)-4,12)*15+mini(14,(int(local.day)-1)/2)
	c.start_day = day
	c.settled = day
	WorldTime.deserialize({"game_time_seconds":float(day*86400+india%86400),"time_scale":1.0})
	for i in LOCALS.size():
		c.neighbors.append({"balance":160+29*i,"due":110 if i%3==0 else 0,"mood":0,"goal":i%4,"memory":[]})
	_last_day = -1

static func valid(c: Dictionary,day: int) -> bool:
	if c.chapter<0 or c.chapter>7 or c.debt<0 or c.debt>40 or c.support<0 or c.support>c.debt:
		return false
	if c.climate<0 or c.climate>4 or c.quality<0 or c.quality>2 or c.earned<0 or c.neighbors.size()!=8:
		return false
	if c.start_day<0 or c.start_day>179 or c.settled<c.start_day or c.settled>day or c.auto_day>day or c.auto_day< -1:
		return false
	if c.visits.size()>10:
		return false
	for k in c.visits:
		if not k is String or not TITLES.has(k) or c.visits.count(k)>1:
			return false
	for n in c.neighbors:
		if not SaveManager._matches(n,{"balance":0,"due":0,"mood":0,"goal":0,"memory":[]}):
			return false
		if n.balance<0 or n.balance>10000000 or n.due<0 or n.due>2000 or absf(n.mood)>3 or n.goal<0 or n.goal>=4 or n.memory.size()>5:
			return false
		var previous := -1
		for memory in n.memory:
			if not SaveManager._matches(memory,0) or memory<=previous or memory>day:
				return false
			previous = int(memory)
	return true

func update(life: IslandLife) -> void:
	var s := life.state
	var c: Dictionary = s.sector
	var day := WorldTime.get_day()
	if day!=_last_day:
		_last_day = day
		for t in range(maxi(int(c.settled)+1,day-29),day+1):
			for i in c.neighbors.size():
				var n: Dictionary = c.neighbors[i]
				var income: int = 10+(i*13+t*7)%24
				n.balance = clampi(n.balance+income-17,0,9999999)
				if t%15==0:
					var bill := mini(55,n.due)
					n.balance = maxi(0,n.balance-60)
					var paid := mini(bill,n.balance)
					n.balance -= paid
					n.due -= paid
					n.mood = -2 if paid<bill else 1
				if n.balance<40 and n.due==0:
					n.balance += 100
					n.due = 110
				n.goal = 0 if n.due>0 else (3 if n.balance>400 else (1+i%2))
		c.settled = day
	var before: int = c.chapter
	if c.chapter==0 and s.shifts>0:
		c.chapter = 1
	if c.chapter==2 and s.house:
		c.chapter = 3
	if c.chapter==3 and s.birds.size()>0:
		c.chapter = 4
	if c.chapter==4 and s.plus.completed>0:
		c.chapter = 5
	if c.chapter!=before:
		s.pin = ""
		PhoneSystem.add_notification("Asha • Sector 63",CHAPTERS[c.chapter][1])

func greeting(life: IslandLife,who: String) -> String:
	var i := LOCALS.find(who)
	if i<0:
		return life.region.again
	var n: Dictionary = life.state.sector.neighbors[i]
	var today := WorldTime.get_day()
	if today not in n.memory:
		n.memory.append(today)
		if n.memory.size()>5:
			n.memory.pop_front()
		n.mood = mini(3,n.mood+1)
	var opener := "Welcome back" if n.memory.size()>1 else "Hello"
	if n.mood<0:
		opener = "It's been a hard week"
	return "%s • %s, %s. %s" % [who,opener,GameManager.player_data.name,
		["I'm taking extra shifts to repay my loan.","I’m saving for a room closer to the Metro.","I’m studying after work.","I want to open a repair shop."][int(n.goal)]]

static func reward(c: Dictionary, amount: int) -> bool:
	var repay := mini(amount/2,int(c.debt-c.support))
	if not MoneySystem.add_cash(amount-repay):
		return false
	c.debt -= repay
	c.earned += amount-repay
	if repay:
		PhoneSystem.add_notification("Aid repayment","Gross $%d • Repaid $%d • Net $%d" % [amount,repay,amount-repay])
	return true

static func essential(c: Dictionary,cost: int) -> bool:
	var used := mini(cost,c.support)
	if cost>used and not MoneySystem.spend_cash(cost-used):
		return false
	c.support -= used
	return true

func act(life: IslandLife,what: String) -> String:
	var s := life.state
	var c: Dictionary = s.sector
	var place := life.closest()
	update(life)
	if what=="repair" and place=="garage" and c.chapter==1:
		if not life.pay(175,"crafting"):
			return "Make room in your wallet."
		c.chapter = 2
		update(life)
		return "Workshop online. $175 gross. Visit the PG flat."
	if what=="hub" and place=="landmark" and c.chapter==5:
		if not life.pay(250,"intelligence"):
			return "Make room in your wallet."
		c.chapter = 6
		return "The hub is back online. Meet Asha at Electronic City."
	if what=="final" and place=="terminal" and c.chapter==6:
		if not life.pay(500,"charisma"):
			return "Make room in your wallet."
		c.chapter = 7
		return "Blue Line connected • $500 crew award. Free roam unlocked."
	if what=="aid" and c.debt==0 and MoneySystem.cash<20 and MoneySystem.bank_balance==0:
		c.debt = 40
		c.support = 40
		return "40 aid credits. Meals, lodging and local rides only."
	if what=="auto" and s.cafe and c.auto_day<WorldTime.get_day():
		if not reward(c,54):
			return "Make room in your wallet."
		c.auto_day = WorldTime.get_day()
		return "Chai orders • $60 gross, $6 service cost. Aid recovery applies."
	return "Check your balance, date or current chapter."
