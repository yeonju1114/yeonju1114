# Role: Owned items, crew equipment, mounted exterior parts and paint, saved as "outfit" (design.md 3-7)
# Usage: var o := ShipOutfit.new(); o.add_item("item_alloy_01", 2); o.equip("crew_human_001", "weapon", "item_weapon_01")
# Author: YeonJu / Version : 1.0
class_name ShipOutfit
extends RefCounted

# Stateful container like Inventory. Items: materials, equipment and parts by id -> owned count.
# Equipped items and mounted parts still count as owned (available = owned - used).

var items := {}     # item or part id -> count (> 0)
var equip := {}     # crew id -> {slot: item id}
var parts: Array = []   # mounted part ids in slot order
var paint := {"hull": 0, "stripe": 0, "pattern": 0, "emblem": 0}
var unlocked := {"hull": 1, "stripe": 1, "pattern": 1, "emblem": 1}  # bit mask, option 0 always owned


func add_item(id: String, count: int = 1) -> bool:
	if id.is_empty() or count <= 0:
		return false
	items[id] = int(items.get(id, 0)) + count
	return true


func owned(id: String) -> int:
	return int(items.get(id, 0))


func used(id: String) -> int:
	var n := 0
	for crew_id in equip:
		for slot in equip[crew_id]:
			if equip[crew_id][slot] == id:
				n += 1
	for p in parts:
		if p == id:
			n += 1
	return n


func available(id: String) -> int:
	return owned(id) - used(id)


# Returns false (nothing removed) if fewer than count are free.
func take_items(cost: Dictionary) -> bool:
	for id in cost:
		if available(str(id)) < int(cost[id]):
			return false
	for id in cost:
		var left := owned(str(id)) - int(cost[id])
		if left <= 0:
			items.erase(str(id))
		else:
			items[str(id)] = left
	return true


func equipped(crew_id: String) -> Dictionary:
	return equip.get(crew_id, {})


func set_equip(crew_id: String, slot: String, item_id: String) -> void:
	var d: Dictionary = equip.get(crew_id, {}).duplicate()
	if item_id.is_empty():
		d.erase(slot)
	else:
		d[slot] = item_id
	if d.is_empty():
		equip.erase(crew_id)
	else:
		equip[crew_id] = d


func is_unlocked(channel: String, index: int) -> bool:
	return index >= 0 and (int(unlocked.get(channel, 1)) >> index) & 1 == 1


func unlock(channel: String, index: int) -> void:
	unlocked[channel] = int(unlocked.get(channel, 1)) | (1 << index)


# True if every equipped item / mounted part is owned and every equipped crew is in the roster.
func validate(roster: CrewRoster) -> bool:
	for id in items:
		if int(items[id]) <= 0:
			return false
	var counted := {}
	for crew_id in equip:
		if not roster.has(crew_id):
			return false
		for slot in equip[crew_id]:
			if not OutfitRules.SLOTS.has(slot):
				return false
	for id in items.keys() + parts + _equipped_ids():
		counted[id] = true
	for id in counted:
		if used(str(id)) > owned(str(id)):
			return false
	for ch in OutfitRules.PAINT_CHANNELS:
		if not is_unlocked(ch, int(paint.get(ch, 0))):
			return false
	return true


func _equipped_ids() -> Array:
	var out: Array = []
	for crew_id in equip:
		for slot in equip[crew_id]:
			out.append(equip[crew_id][slot])
	return out


func to_dict() -> Dictionary:
	return {"items": items.duplicate(), "equip": equip.duplicate(true), "parts": parts.duplicate(),
		"paint": paint.duplicate(), "unlocked": unlocked.duplicate()}


# Returns null on a malformed section. Missing sections take defaults (saves before outfit existed).
static func from_dict(d) -> ShipOutfit:
	var o := ShipOutfit.new()
	if d == null:
		return o
	if not JsonCheck.is_dict(d):
		return null
	var src_items = d.get("items", {})
	if not JsonCheck.is_dict(src_items):
		return null
	for key in src_items:
		if not JsonCheck.text(key) or not JsonCheck.whole(src_items[key], 1):
			return null
		o.items[str(key)] = int(src_items[key])
	var src_equip = d.get("equip", {})
	if not JsonCheck.is_dict(src_equip):
		return null
	for crew_id in src_equip:
		var slots = src_equip[crew_id]
		if not JsonCheck.text(crew_id) or not JsonCheck.is_dict(slots):
			return null
		var out := {}
		for slot in slots:
			if not JsonCheck.text(slot) or not JsonCheck.text(slots[slot]):
				return null
			out[str(slot)] = str(slots[slot])
		if not out.is_empty():
			o.equip[str(crew_id)] = out
	var src_parts = d.get("parts", [])
	if typeof(src_parts) != TYPE_ARRAY:
		return null
	for p in src_parts:
		if not JsonCheck.text(p):
			return null
		o.parts.append(str(p))
	for pair in [["paint", o.paint, 0], ["unlocked", o.unlocked, 1]]:
		var src = d.get(pair[0], {})
		if not JsonCheck.is_dict(src):
			return null
		for ch in OutfitRules.PAINT_CHANNELS:
			if src.has(ch):
				if not JsonCheck.whole(src[ch], pair[2]):
					return null
				pair[1][ch] = int(src[ch])
	return o
