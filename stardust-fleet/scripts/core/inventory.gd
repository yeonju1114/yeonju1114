# Role: Owned decorations and currencies, saved in save version 2 (docs/MODULE_SPECS.md section 10)
# Usage: var inv := Inventory.new(); inv.add_decoration("deco_lamp_01", 2); inv.available_decoration(layout, "deco_lamp_01")
# Author: YeonJu / Version : 1.0
class_name Inventory
extends RefCounted

# Decorations: deco_id -> owned count. Placed decorations still count as owned
# (design.md: removing a room returns its decorations to the inventory), so
# available = owned - placed in the layout.
# Currencies: whole-number counters such as route_coin and signal_coin (design.md 6-1,
# mission.json rewards). Production resources (scrap, ore ...) stay in GameState.resources.
# NEEDS CONFIRMATION: awakening shards (design.md 6-1) - shared or per crew - not designed yet.

var _decorations := {}  # deco_id -> owned count (> 0)
var _currencies := {}   # currency id -> amount (> 0)


func add_decoration(deco_id: String, count: int = 1) -> bool:
	if deco_id.is_empty() or count <= 0:
		return false
	_decorations[deco_id] = int(_decorations.get(deco_id, 0)) + count
	return true


func owned_decoration(deco_id: String) -> int:
	return int(_decorations.get(deco_id, 0))


static func placed_decoration(layout: ShipLayout, deco_id: String) -> int:
	return int(_placed_counts(layout).get(deco_id, 0))


# Owned copies not placed in any room (can be negative only for invalid data).
func available_decoration(layout: ShipLayout, deco_id: String) -> int:
	return owned_decoration(deco_id) - placed_decoration(layout, deco_id)


# Owned deco ids, sorted.
func decoration_ids() -> Array:
	var result: Array = _decorations.keys()
	result.sort()
	return result


func add_currency(currency_id: String, amount: int) -> bool:
	if currency_id.is_empty() or amount <= 0:
		return false
	_currencies[currency_id] = int(_currencies.get(currency_id, 0)) + amount
	return true


func currency(currency_id: String) -> int:
	return int(_currencies.get(currency_id, 0))


# Returns false (nothing spent) if the amount is not available.
func spend_currency(currency_id: String, amount: int) -> bool:
	if amount <= 0 or currency(currency_id) < amount:
		return false
	var left := currency(currency_id) - amount
	if left == 0:
		_currencies.erase(currency_id)
	else:
		_currencies[currency_id] = left
	return true


# True if no decoration is placed more times than it is owned.
func covers_layout(layout: ShipLayout) -> bool:
	var placed := _placed_counts(layout)
	for deco_id in placed:
		if int(placed[deco_id]) > owned_decoration(deco_id):
			return false
	return true


func to_dict() -> Dictionary:
	return {"decorations": _decorations.duplicate(), "currencies": _currencies.duplicate()}


# Returns null if a section is missing or a count is not a whole number >= 1.
static func from_dict(d) -> Inventory:
	if not JsonCheck.is_dict(d) or not JsonCheck.is_dict(d.get("decorations")) \
			or not JsonCheck.is_dict(d.get("currencies")):
		return null
	var inv := Inventory.new()
	for pair in [[d["decorations"], inv._decorations], [d["currencies"], inv._currencies]]:
		var src: Dictionary = pair[0]
		var dst: Dictionary = pair[1]
		for key in src:
			if not JsonCheck.text(key) or not JsonCheck.whole(src[key], 1):
				return null
			dst[str(key)] = int(src[key])
	return inv


# Save version 1 had no inventory: every placed decoration becomes owned (count = placements).
static func from_layout(layout: ShipLayout) -> Inventory:
	var inv := Inventory.new()
	var placed := _placed_counts(layout)
	for deco_id in placed:
		inv.add_decoration(deco_id, int(placed[deco_id]))
	return inv


static func _placed_counts(layout: ShipLayout) -> Dictionary:
	var counts := {}
	for id in layout.instance_ids():
		for deco_id in layout.room_decorations(id):
			counts[deco_id] = int(counts.get(deco_id, 0)) + 1
	return counts
