# Role: Simple in-ship dot sprite for a crew member: small pixel image per race template, colors and one prop from the look
# Usage: var tex := CrewDot.texture(look, frame)  (frame 0 idle, 1 and 2 walk); draw at CrewDot.SCALE with nearest filtering
# Author: YeonJu / Version : 1.0
class_name CrewDot
extends RefCounted

# card_design.md 4: ship rooms show a dot sprite, cards show the large painted art. Same person: hair shape,
# color pair and one story prop carry over. 6-8 colors per sprite and a 1 px dark outline.

const W := 15            # inner pixels (outline adds 1 on each side)
const H := 22
const SCALE := 2.0
const FRAMES := 3

static var _cache: Dictionary = {}


static func size_px() -> Vector2:
	return Vector2(W + 2, H + 2) * SCALE


static func texture(look: Dictionary, frame: int = 0) -> ImageTexture:
	var key := "%s|%d" % [cache_key(look), frame]
	if not _cache.has(key):
		_cache[key] = ImageTexture.create_from_image(image(look, frame))
	return _cache[key]


static func cache_key(look: Dictionary) -> String:
	return "%s|%s|%s|%s|%s|%s" % [look.get("id", ""), look.get("race", ""), look.get("head", 0), look.get("eye", 0),
		look.get("deco", 0), str(look.get("overrides", {}))]


static func clear_cache() -> void:
	_cache.clear()


# Colors picked from the same parameters the large figure uses, so card and dot read as one person.
static func colors(look: Dictionary) -> Dictionary:
	var c := CrewArt.figure_params(look)
	var job: Color = c.get("job", Color("#8a8f98"))
	var skin: Color = c.get("skin", Color("#e0b090"))
	var hair: Color = c.get("hair", skin.darkened(0.5))
	var coat: Color = c.get("coat", job)
	var out := {"skin": skin, "hair": hair, "shirt": job, "coat": coat, "has_coat": c.has("coat") or c.has("apron"),
		"trim": c.get("coat_trim", c.get("collar", hair)), "pants": c.get("pants", job.darkened(0.45)),
		"boots": c.get("boots", Color("#2a2228")), "eye": Color("#1a1420")}
	if c.has("apron"):
		out["coat"] = c["apron"]
	return out


static func image(look: Dictionary, frame: int = 0) -> Image:
	var c := CrewArt.figure_params(look)
	var col := colors(look)
	var race: String = c.get("race", "human")
	var img := Image.create(W + 2, H + 2, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var bob := 1 if frame == 2 else 0
	_legs(img, race, col, frame)
	_body(img, race, col, c, bob)
	_head(img, race, col, c, bob)
	_hair(img, race, col, c, bob)
	_marks(img, race, col, c, bob)
	_prop(img, col, c, bob)
	_outline(img)
	return img


# ---------------------------------------------------------------- parts (x, y inside the 15 x 22 area)

static func _px(img: Image, x: int, y: int, col: Color) -> void:
	var ix := x + 1
	var iy := y + 1
	if ix >= 1 and iy >= 1 and ix <= W and iy <= H:
		img.set_pixel(ix, iy, col)


static func _rect(img: Image, x: int, y: int, w: int, h: int, col: Color) -> void:
	for yy in range(y, y + h):
		for xx in range(x, x + w):
			_px(img, xx, yy, col)


static func _legs(img: Image, race: String, col: Dictionary, frame: int) -> void:
	if race == "xeno":  # tentacle skirt instead of legs
		for k in 5:
			var x := 4 + k * 2 - (1 if frame == 1 and k % 2 == 0 else 0)
			_rect(img, x, 16, 1, 4 + (k % 2), Color(col["skin"]).darkened(0.15))
		return
	if race == "ether":  # fading glow, no feet
		for y in range(16, 21):
			var a := 1.0 - float(y - 15) / 6.0
			_rect(img, 5, y, 5, 1, Color(Color(col["coat"]).lightened(0.3), a))
		return
	var lx := 5
	var rx := 8
	var ly := 0
	var ry := 0
	if frame == 1:
		ly = -1
	elif frame == 2:
		ry = -1
	var pants: Color = col["pants"]
	if race == "android":
		pants = Color(col["skin"]).darkened(0.2)
	_rect(img, lx, 16 + ly, 2, 4, pants)
	_rect(img, rx, 16 + ry, 2, 4, pants)
	_rect(img, lx, 20 + ly, 2, 1, col["boots"])
	_rect(img, rx, 20 + ry, 2, 1, col["boots"])
	_rect(img, lx - 1 if lx > 0 else lx, 20 + ly, 1, 1, col["boots"])
	_rect(img, rx + 2, 20 + ry, 1, 1, col["boots"])


static func _body(img: Image, race: String, col: Dictionary, c: Dictionary, bob: int) -> void:
	var y0 := 10 + bob
	var shirt: Color = col["shirt"]
	var coat: Color = col["coat"]
	var skin: Color = col["skin"]
	if race == "android":
		shirt = skin.darkened(0.1)
	if race == "ether":
		_rect(img, 4, y0, 7, 6, Color(coat.lightened(0.2), 0.85))
		_rect(img, 7, y0 + 1, 1, 3, Color("#ffffff"))
		_rect(img, 3, y0 + 1, 1, 4, Color(skin, 0.8))
		_rect(img, 11, y0 + 1, 1, 4, Color(skin, 0.8))
		return
	_rect(img, 4, y0, 7, 6, shirt)
	if col["has_coat"]:
		_rect(img, 4, y0, 2, 6, coat)
		_rect(img, 9, y0, 2, 6, coat)
		var hem := 2 if float(c.get("coat_len", 0.0)) > 4.0 else 0
		if hem > 0:
			_rect(img, 4, y0 + 6, 2, hem, coat)
			_rect(img, 9, y0 + 6, 2, hem, coat)
		_px(img, 6, y0, col["trim"])
		_px(img, 8, y0, col["trim"])
	_rect(img, 4, y0 + 5, 7, 1, Color(shirt.darkened(0.4)))  # belt
	var arm: Color = coat if col["has_coat"] else shirt
	var left_arm: Color = arm
	if c.get("mech_left", false) or race == "cyborg":
		left_arm = Color("#8a8f98")
	_rect(img, 3, y0 + 1, 1, 4, left_arm)
	_rect(img, 11, y0 + 1, 1, 4, arm)
	_px(img, 3, y0 + 5, skin if race != "cyborg" else Color("#b0b4bc"))
	_px(img, 11, y0 + 5, skin)


static func _head(img: Image, race: String, col: Dictionary, c: Dictionary, bob: int) -> void:
	var skin: Color = col["skin"]
	var y0 := 2 + bob
	match race:
		"xeno":
			_rect(img, 5, y0 - 1, 5, 1, skin)
			_rect(img, 4, y0, 7, 7, skin)
			_rect(img, 5, y0 + 7, 5, 1, skin)
			_px(img, 5, y0 + 3, col["eye"])
			_px(img, 7, y0 + 2, col["eye"])
			_px(img, 9, y0 + 3, col["eye"])
			return
		"android":
			_rect(img, 4, y0, 7, 7, skin)
			_rect(img, 5, y0 + 3, 5, 1, Color("#7fe8ff"))
			_px(img, 7, y0 - 1, Color("#f05a4a"))
			_px(img, 7, y0 - 2, Color("#c0c4cc"))
			return
		"ether":
			_rect(img, 5, y0, 5, 6, Color(skin.lightened(0.3), 0.95))
			_rect(img, 4, y0 + 1, 7, 4, Color(skin.lightened(0.3), 0.95))
			_px(img, 6, y0 + 3, Color("#ffffff"))
			_px(img, 8, y0 + 3, Color("#ffffff"))
			return
	_rect(img, 4, y0 + 1, 7, 6, skin)
	_rect(img, 5, y0 + 7, 5, 1, skin)
	_px(img, 5, y0 + 4, col["eye"])
	_px(img, 9, y0 + 4, col["eye"])
	if race == "cyborg":
		_px(img, 9, y0 + 4, Color("#f05a4a"))
		_px(img, 10, y0 + 4, Color("#5a5f68"))
	match str(c.get("expr", "calm")):
		"grin":
			_rect(img, 6, y0 + 6, 3, 1, Color("#7a2a2a"))
		"fierce", "smirk":
			_px(img, 8, y0 + 6, Color("#5a1a1a"))
		_:
			_px(img, 7, y0 + 6, Color(skin.darkened(0.35)))


static func _hair(img: Image, race: String, col: Dictionary, c: Dictionary, bob: int) -> void:
	if race == "xeno" or race == "android" or race == "ether":
		return
	var hair: Color = col["hair"]
	var y0 := 2 + bob
	if race == "demon":
		var horn := Color("#2a1a22")
		_px(img, 3, y0 - 1, horn)
		_px(img, 4, y0, horn)
		if "broken_horn" not in c.get("marks", []):
			_px(img, 11, y0 - 1, horn)
		_px(img, 10, y0, horn)
	var style := str(c.get("hair_style", "short"))
	_rect(img, 4, y0, 7, 2, hair)
	match style:
		"long":
			_rect(img, 3, y0 + 1, 1, 9, hair)
			_rect(img, 11, y0 + 1, 1, 9, hair)
		"bob":
			_rect(img, 3, y0 + 1, 1, 6, hair)
			_rect(img, 11, y0 + 1, 1, 6, hair)
		"tied", "low_bun":
			_rect(img, 3, y0 + 1, 1, 3, hair)
			_rect(img, 11, y0 + 2, 2, 2, hair)
		"wild", "spiky":
			_rect(img, 3, y0 + 1, 1, 4, hair)
			_rect(img, 11, y0 + 1, 1, 4, hair)
			_px(img, 4, y0 - 1, hair)
			_px(img, 7, y0 - 1, hair)
			_px(img, 10, y0 - 1, hair)
			_px(img, 2, y0 + 2, hair)
			_px(img, 12, y0 + 2, hair)
		"buns":
			_rect(img, 3, y0 - 1, 2, 2, hair)
			_rect(img, 10, y0 - 1, 2, 2, hair)
		"mohawk":
			_rect(img, 6, y0 - 2, 3, 2, hair)
		"swept":
			_rect(img, 3, y0 + 1, 1, 5, hair)
			_rect(img, 8, y0 + 2, 3, 2, hair)  # covers one eye side
		"undercut":
			_rect(img, 4, y0 - 1, 5, 1, hair)
		_:
			_rect(img, 3, y0 + 1, 1, 2, hair)
			_rect(img, 11, y0 + 1, 1, 2, hair)


static func _marks(img: Image, race: String, col: Dictionary, c: Dictionary, bob: int) -> void:
	var y0 := 2 + bob
	var marks: Array = c.get("marks", [])
	if "goggles" in marks and race != "android":
		_rect(img, 4, y0 + 2, 7, 1, Color("#3a3028"))
		_px(img, 5, y0 + 2, Color("#f2c75c"))
		_px(img, 9, y0 + 2, Color("#f2c75c"))
	if "glasses" in marks:
		_px(img, 5, y0 + 4, Color("#cfe8ff"))
		_px(img, 9, y0 + 4, Color("#cfe8ff"))
	if "scarf" in marks:
		_rect(img, 4, 10 + bob, 7, 1, col["trim"] if col["has_coat"] else Color("#d84a3a"))
		_px(img, 10, 11 + bob, Color("#d84a3a"))
	if "backpack" in marks:
		_rect(img, 12, 11 + bob, 2, 4, Color("#6a5a3a"))
	if "star_pin" in marks:
		_px(img, 9, 11 + bob, Color("#f2c75c"))
	var face: Array = c.get("face_marks", [])
	if "bandage_cheek" in face:
		_px(img, 4, y0 + 5, Color("#f0e8d8"))
	if "scar_eye" in face:
		_px(img, 5, y0 + 3, Color("#c04040"))
	if "freckles" in face:
		_px(img, 6, y0 + 5, Color(Color(col["skin"]).darkened(0.25)))
		_px(img, 8, y0 + 5, Color(Color(col["skin"]).darkened(0.25)))


static func _prop(img: Image, col: Dictionary, c: Dictionary, bob: int) -> void:
	match str(c.get("prop", "")):
		"lantern":
			_rect(img, 12, 15 + bob, 2, 2, Color("#f2c75c"))
			_px(img, 12, 14 + bob, Color("#5a4a2a"))
		"banner":
			_rect(img, 13, 2 + bob, 1, 15, Color("#4a3a2a"))
			_rect(img, 14, 2 + bob, 1, 4, Color("#7a1f2a"))
		"teacup":
			_rect(img, 12, 14 + bob, 2, 1, Color("#e8e0d0"))
		"wrench":
			_rect(img, 12, 12 + bob, 1, 4, Color("#9aa0aa"))


# 1 px dark outline around every filled pixel (card_design.md 4).
static func _outline(img: Image) -> void:
	var src := img.duplicate() as Image
	var w := src.get_width()
	var h := src.get_height()
	for y in h:
		for x in w:
			if src.get_pixel(x, y).a > 0.05:
				continue
			var near := false
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nx: int = x + d.x
				var ny: int = y + d.y
				if nx >= 0 and ny >= 0 and nx < w and ny < h and src.get_pixel(nx, ny).a > 0.5:
					near = true
					break
			if near:
				img.set_pixel(x, y, Color("#151019"))
