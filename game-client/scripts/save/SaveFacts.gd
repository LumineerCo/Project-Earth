## Coordinate-independent identities for the two shipped worlds.
extends RefCounted

const ISLANDS := ["nova", "harbor", "summit", "greenfield"]
const METRO := "earth.noida"
const FERRY := "earth.islands"
const REVISION := 1

static func world(slot: int) -> String:
	return METRO if slot == 1 else FERRY

static func region(s: Dictionary) -> String:
	return "sector63" if s.has("sector") else ISLANDS[int(s.region)]

# IDs are never derived from a translated label, an array of scene nodes or a position.
# Group deltas by home region even when the player has travelled elsewhere.
static func deltas(player: Dictionary) -> Dictionary:
	var s: Dictionary = player.life
	var metro := s.has("sector")
	var base := "sector63" if metro else "nova"
	var facts := {}
	var events := []
	if s.house:
		facts[base+".home"] = {"owner":player.player_id, "furnished":s.furniture}
	if s.cafe:
		facts[base+".cafe"] = {"owner":player.player_id}
	if metro and s.sector.chapter >= 2:
		facts["sector63.ev.bench"] = {"repaired_by":player.player_id}
		events.append("sector63.bench.repaired")
	if metro and s.sector.chapter == 7:
		events.append("sector63.metro.open")
	if not metro and s.finished:
		events.append("nova.ferry.launched")
	var regions := {base:{"entities":facts, "events":events}}
	for stamp in s.stamps:
		var key: String = ISLANDS[int(stamp)]
		if not regions.has(key):
			regions[key] = {"entities":{}, "events":[]}
		regions[key].events.append(key+".landmark.restored")
	return regions

static func record(player: Dictionary, generation: int, event: String) -> Dictionary:
	var s: Dictionary = player.life
	return {"world_id":world(1 if s.has("sector") else 0), "region_id":region(s),
		"map_revision":REVISION, "generation":generation, "checkpoint_id":event,
		"regions":deltas(player)}

static func valid(data: Dictionary) -> bool:
	var p = data.get("progress")
	if not p is Dictionary or not p.get("checkpoint_id") is String:
		return false
	if p.checkpoint_id.length()!=32 or not p.checkpoint_id.is_valid_hex_number(false):
		return false
	if not SaveManager._matches(p.get("generation"),0) or p.generation<0 or p.generation>9007199254740990:
		return false
	if not SaveManager._matches(p.get("map_revision"),0) or p.map_revision!=REVISION:
		return false
	var expected := record(data.player_data,int(p.generation),p.checkpoint_id)
	return p.get("world_id")==expected.world_id and p.get("region_id")==expected.region_id and p.get("regions")==expected.regions
