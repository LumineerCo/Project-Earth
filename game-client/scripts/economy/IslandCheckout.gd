## MIT licensed with gateway/. Offline entitlement verification only.
extends RefCounted
class_name IslandCheckout

const VPA := "lumineerco@ibl"
const PRICES := {"aurora":500, "sunset":1000}
const TITLES := {"aurora":"Aurora • sea glass", "sunset":"Sunset • rose gold"}
const COLORS := {"aurora":"54ffdb","sunset":"ff9061"}
# A verified merchant build supplies its public key and player support address.
# Never embed the private key. Default exports cannot open payment apps.
const MERCHANT_KEY := ""
const CONTACT := ""

static func enabled() -> bool:
	if MERCHANT_KEY.is_empty() or CONTACT.is_empty() or OS.has_feature("web"):
		return false
	return CryptoKey.new().load_from_string(MERCHANT_KEY,true)==OK

static func order_id(id: String, sku: String) -> String:
	return "PE"+("A" if sku=="aurora" else "S")+(id+"|"+sku+"|"+VPA).sha256_text().left(18).to_upper()

static func intent(id: String, sku: String) -> String:
	if not enabled() or not PRICES.has(sku) or id.is_empty():
		return ""
	var order := order_id(id,sku)
	return "upi://pay?pa=%s&pn=LumineerCo&tr=%s&tn=%s&am=%.2f&cu=INR" % [VPA.uri_encode(),order,order,PRICES[sku]/100.0]

static func verify(id: String, sku: String, receipt: String, pem := MERCHANT_KEY) -> bool:
	if not PRICES.has(sku) or id.is_empty() or pem.is_empty() or receipt.length()!=344:
		return false
	var public := CryptoKey.new()
	if public.load_from_string(pem,true)!=OK:
		return false
	var canonical := "PE1|%s|%s|%d|INR|%s" % [order_id(id,sku),sku,PRICES[sku],VPA]
	var sig := Marshalls.base64_to_raw(receipt)
	return sig.size()==256 and Crypto.new().verify(HashingContext.HASH_SHA256,canonical.sha256_buffer(),sig,public)

static func valid(player: Dictionary) -> bool:
	var e: Dictionary = player.life.plus
	if e.order != "" and not PRICES.has(e.order):
		return false
	for sku in e.receipts:
		if not PRICES.has(sku) or not e.receipts[sku] is String or not verify(player.player_id,sku,e.receipts[sku]):
			return false
	return e.premium=="" or e.receipts.has(e.premium)
