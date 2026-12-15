## Only preset numbers enter the profile. Photos never enter the save or the renderer.
extends RefCounted
class_name IslandExtras

const DEFAULT := {
	"female":false, "skin":2, "hair":0, "dye":0, "height":1, "changes":0,
	"owned":[], "outfit":false, "wagon":false, "pet":"", "garden":false,
	"look":1, "hints":true, "auto":false, "active":false, "serial":0, "completed":0,
	"stage":0, "branch":0, "receipts":{}, "premium":"", "order":""
}
const DYE := ["ffffff","82bbed","f99276","92d7ad","d9a2f5","f5cd76","7e8594"]
const DYES := ["Original","Lagoon","Coral","Jade","Lilac","Honey","Storm"]
const TONES := ["fffaf3","ffdec5","edc6ad","d6a287","b8866d","986553","744538"]
const HAIR := ["433631","884f39","bf875b","ebcc94","afacb1"]
const CATALOG := {
	"outfit":["Trail collection",75,""],
	"fox":["Ember • fox companion",95,""],
	"fawn":["Clover • fawn companion",125,""],
	"garden":["Planters for your flat",90,"house"],
	"wagon":["Voyager • touring EV",420,"car"]
}
const LIMIT := {"skin":7,"hair":5,"dye":7,"height":3,"changes":3,"look":3,"stage":3,"branch":2}

static func clean_name(raw: String) -> String:
	var value := raw.strip_edges()
	if value.length() < 2 or value.length() > 18:
		return ""
	var regex := RegEx.new()
	regex.compile("^[\\p{L}\\p{N}][\\p{L}\\p{M}\\p{N} .'_-]*$")
	return value if regex.search(value) else ""

static func valid(s: Dictionary) -> bool:
	var e: Dictionary = s.plus
	for k in LIMIT:
		if e[k] < 0 or e[k] >= LIMIT[k]:
			return false
	if e.serial < 0 or e.serial > 100000000 or e.completed < 0 or e.completed > e.serial:
		return false
	if not e.get("paused",false) is bool or (e.get("paused",false) and not e.active):
		return false
	if (not e.active and e.stage != 0) or (e.stage == 0 and e.branch != 0):
		return false
	var seen := {}
	for key in e.owned:
		if not key is String or not CATALOG.has(key) or seen.has(key):
			return false
		var need: String = CATALOG[key][2]
		if need != "" and not s[need]:
			return false
		seen[key] = true
	for key in ["outfit","garden","wagon"]:
		if e[key] and not seen.has(key):
			return false
	if e.pet != "" and (e.pet not in ["fox","fawn"] or not seen.has(e.pet)):
		return false
	return true

static func equipped(e: Dictionary, key: String) -> bool:
	return e.pet == key if key in ["fox","fawn"] else e[key]

static func shop(s: Dictionary, key: String) -> String:
	if not CATALOG.has(key):
		return "Unknown item."
	var info: Array = CATALOG[key]
	var e: Dictionary = s.plus
	if info[2] == "house" and not s.house:
		return "Buy a flat first."
	if info[2] == "car" and not s.car:
		return "Buy your first EV at the garage."
	if key not in e.owned:
		if not MoneySystem.spend_cash(info[1]):
			return "Complete another shift to earn more credits."
		e.owned.append(key)
	var on := not equipped(e,key)
	if key in ["fox","fawn"]:
		e.pet = key if on else ""
	else:
		e[key] = on
	return info[0] + (" equipped." if on else " stored.")

# Check dimensions before asking a decoder to allocate memory.
static func dimensions(buf: PackedByteArray) -> Vector2i:
	if buf.size() < 24 or buf.size() > 8388608:
		return Vector2i.ZERO
	var read := StreamPeerBuffer.new()
	read.data_array = buf
	read.big_endian = true
	if buf.slice(0,8).hex_encode()=="89504e470d0a1a0a":
		read.seek(16)
		return Vector2i(read.get_32(), read.get_32())
	if read.get_u16() != 0xffd8:
		return Vector2i.ZERO
	while read.get_available_bytes() >= 10 and read.get_u8() == 255:
		var code := read.get_u8()
		var start := read.get_position()
		var length := read.get_u16()
		if length < 2 or start+length > buf.size():
			break
		if code in [192,193,194]:
			read.get_u8()
			var h := read.get_u16()
			return Vector2i(read.get_u16(),h)
		if code == 218:
			break
		read.seek(start+length)
	return Vector2i.ZERO

static func match_photo(buf: PackedByteArray, e: Dictionary) -> bool:
	var size := dimensions(buf)
	if size.x < 64 or size.y < 64 or size.x > 6000 or size.y > 6000 or size.x*size.y > 16000000:
		return false
	var img := Image.new()
	var err := img.load_png_from_buffer(buf) if buf[0]==137 else img.load_jpg_from_buffer(buf)
	if err != OK or img.get_size()!=size:
		return false
	img.resize(40,40,Image.INTERPOLATE_BILINEAR)
	var selected := {}
	for key in ["skin","hair","dye"]:
		var colors: Array = {"skin":TONES,"hair":HAIR,"dye":DYE}[key]
		var row: int = {"skin":20,"hair":5,"dye":35}[key]
		var sample := Vector3.ZERO
		var n := 0
		for x in range(14,26):
			for y in range(row-2,row+3):
				var c := img.get_pixel(x,y)
				if c.a > 0.8:
					sample += Vector3(c.r,c.g,c.b)
					n += 1
		if n < 20:
			return false
		sample /= n
		var best := INF
		for i in colors.size():
			var col := Color(colors[i])
			var swatch := Vector3(col.r,col.g,col.b)
			var diff := sample.normalized().distance_to(swatch.normalized()) if key=="dye" else sample.distance_to(swatch)
			if diff < best:
				selected[key] = i
				best = diff
	e.merge(selected,true)
	return true
