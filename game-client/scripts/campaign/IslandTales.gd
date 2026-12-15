## One reproducible three-stop story at a time. Choices affect route, ending, pay and skill.
extends RefCounted
class_name IslandTales

# Title, request, start, two possible responses with destination and ending.
const SCENES := [
	["The midnight reel","The cinema lost its screen in the storm. We still have the projector.","garage",
	["Hang a sheet in the park","park","Fireflies dance through the final credits."],
	["Borrow the café wall","cafe","Every table stays until the last frame."]],
	["Letters in salt","I found a sealed mailbag from the last crossing. The ink is fading.","market",
	["Bring it to the family","home","A grandmother recognises the handwriting."],
	["Build a public archive","landmark","Four families leave a reply for the next ferry."]],
	["The spare seat","A musician missed the last flight. The island choir has no lead singer.","terminal",
	["Record a song at home","home","The crowd sings along with the recording."],
	["Stage an open rehearsal","park","A shy singer steps forward from the crowd."]],
	["Lantern watch","The annual lantern walk is tonight. The tide has covered the old path.","landmark",
	["Ask the shops to light a route","market","Warm shop windows guide everyone home."],
	["Repair the solar lamps","garage","The lights stay on long after the walk ends."]],
	["The orchard tin","A tin full of old orchard seeds turned up under the floorboards.","home",
	["Share them with stallholders","market","Every stall plants a different variety."],
	["Start a community nursery","park","The first little shoots have names already."]],
	["A bowl for everyone","The café prepared a hundred extra portions when the crossing was delayed.","cafe",
	["Deliver them to the night staff","clinic","The nurses finally get a warm dinner."],
	["Feed the waiting travellers","terminal","The whole departure hall smells of cardamom."]]
]

const METRO_STORIES := [
	["The last e-rickshaw","The last auto has a flat battery. Six people are waiting after a late shift.","garage",
	["Organise a shared ride","terminal","A driver makes the last round trip before closing."],
	["Set up a charging point","landmark","The first charger goes live for every driver."]],
	["A notebook in the rain","Wet pages from a student’s notebook are scattered across the market.","market",
	["Take the notes to her building","home","She reaches the exam hall with a dry copy."],
	["Digitise the notes","landmark","A study group starts a free library."]],
	["Platform music","A singer has a new song. The Metro crowds drown out the quiet parts.","terminal",
	["Make a recording in the flat","home","A neighbour adds a tabla rhythm."],
	["Stage a park rehearsal","park","The evening walkers sing the chorus."]],
	["Festival lights","A storm has left the lane to the festival dark.","landmark",
	["Ask the shops to light a route","market","Shop windows guide the procession."],
	["Restore the solar lamps","garage","The footpath stays bright all evening."]],
	["The window garden","A family moving out left a bag of marigold seeds.","home",
	["Share seeds with vendors","market","The vendors save flowers for the next festival."],
	["Plant a community garden","park","An empty patch of earth turns gold."]],
	["Chai for the late shift","A delayed train has left two flasks of tea at the counter.","cafe",
	["Take tea to the night staff","clinic","The nurses get their first break in hours."],
	["Share it with passengers","terminal","The platform smells of ginger and cardamom."]]
]

static func generate(seed_value: int, region: int, serial: int, residents: Array) -> Dictionary:
	var slot := posmod(seed_value+region*7+serial*5,SCENES.size())
	var card: Array = METRO_STORIES[slot] if residents==Noida.LOCALS else SCENES[slot]
	var mix := ("%d/%d/%d" % [seed_value,region,serial]).sha256_text()
	var npc: String = residents[mix.left(2).hex_to_int()%residents.size()]
	var end: Array = ["bank","dispatch","clinic","home","cafe","park"]
	for i in [2,3,4]:
		end.erase(card[2] if i==2 else card[i][1])
	var finish: String = end[mix.substr(2,2).hex_to_int()%end.size()]
	return {"card":card,"npc":npc,"finish":finish,"bonus":5*(mix.substr(4,2).hex_to_int()%6)}

static func offer(life: IslandLife) -> Dictionary:
	var e: Dictionary = life.state.plus
	var info := generate(GameManager.world_seed,life.state.region,e.serial,life.data.residents)
	var card: Array = info.card
	var path: Array = card[3+int(e.branch)]
	info.title = card[0]
	info.goal = [card[2],path[1],info.finish][int(e.stage)]
	info.line = [card[1],path[0]+". Meet "+info.npc+" there to help.","The work is done. File the story at "+life.title(info.finish)+"."][int(e.stage)]
	info.result = path[2]
	info.skill = "charisma" if e.branch==0 else "crafting"
	info.pay = 135+info.bonus+15*e.branch
	return info

static func next(life: IslandLife, done: bool) -> void:
	var e: Dictionary = life.state.plus
	e.serial += 1
	e.completed += int(done)
	e.erase("paused")
	e.active = done and e.auto
	e.stage = 0
	e.branch = 0
	life.state.pin = ""

static func act(life: IslandLife, choice: int) -> String:
	var e: Dictionary = life.state.plus
	var story := offer(life)
	if not life.story_running() or life.state.job != "" or life.closest()!=story.goal:
		return "Follow the marked stop after any active shift."
	if e.stage==0:
		if choice not in [0,1]:
			return "Choose how to help."
		e.branch = choice
	elif choice != 2:
		return "Already decided."
	if e.stage == 2:
		if not life.pay(story.pay,story.skill):
			return "Deposit cash before collecting your reward."
		next(life,true)
		return "%s  +$%d • %s XP +60" % [story.result,story.pay,story.skill]
	e.stage += 1
	life.state.pin = ""
	return offer(life).line
