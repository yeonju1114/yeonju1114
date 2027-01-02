# Role: Save/load of game state as checksummed JSON with 2 rotating backups (docs/MODULE_SPECS.md section 5-1)
# Usage: SaveGame.save(SaveGame.DEFAULT_DIR, state, now_unix); var r := SaveGame.load_game(SaveGame.DEFAULT_DIR, module_defs)
# Author: YeonJu / Version : 1.0
class_name SaveGame
extends RefCounted

# state = {resources: {resource_id: BigNum}, layout: ShipLayout, crew_roster: CrewRoster,
#          inventory: Inventory, missions: MissionLog, progress: Dictionary, saved_unix: int}
# progress (version 3) = whole-number counters: summon pity, summon count, next mission time,
# ship tier (0 = chapter default), voyage role index, next voyage time, notoriety, voyage count (missing keys = 0).
# File  = {format, version, checksum, data_json}; checksum = sha256(data_json).
# The checksum detects corruption only; it is not tamper-proof.
# Version 1 files (resources + layout only) are converted on load: placed crew and
# decorations become owned, no missions (see complete_state).

const OK := 0
const ERR_NOT_FOUND := 1
const ERR_PARSE := 2
const ERR_FORMAT := 3
const ERR_VERSION := 4
const ERR_CHECKSUM := 5
const ERR_INVALID_LAYOUT := 6
const ERR_WRITE := 7
const ERR_INVALID_RESOURCES := 8
const ERR_INVALID_CREW := 9        # bad roster entry, or placed crew not owned
const ERR_INVALID_INVENTORY := 10  # bad count, or a decoration placed more often than owned
const ERR_INVALID_MISSIONS := 11   # bad mission entry, or mission crew not owned / not on expedition
const ERR_MISSING_FIELD := 12      # version 2+ data without a required section
const ERR_INVALID_PROGRESS := 13   # version 3 progress counters missing or not whole numbers >= 0
const ERR_INVALID_OUTFIT := 14     # bad outfit section, or equipment / parts used more often than owned

const FORMAT_ID := "stardust_save"
const CURRENT_VERSION := 3
const DATA_KEYS_V2 := ["saved_unix", "resources", "layout", "crew_roster", "inventory", "missions"]
const DATA_KEYS_V3 := DATA_KEYS_V2 + ["progress"]
const PROGRESS_DEFAULTS := {"summon_since_hero": 0, "summon_since_legend": 0, "summons": 0,
	"next_mission_unix": 0, "ship_tier": 0, "voyage_role": 0, "next_voyage_unix": 0, "notoriety": 0, "voyages": 0,
	"system_at": 0, "travel_to": 0, "arrive_unix": 0,
	"rep_union": 0, "rep_colony": 0, "rep_authority": 0, "rep_company": 0, "rep_rift": 0, "rep_raven": 0, "rep_pirate": 0,
	"control_unix": 0, "war_next_unix": 0, "tutorial_step": 99,
	"end_pioneer": 0, "end_merchant": 0, "end_guardian": 0, "sectors_seen": 0, "trade_voyages": 0, "toll_total": 0, "ending": 0,
	"warp_count": 0, "route_coords": 0, "coords_total": 0, "cycle_earned": 0, "journal_cycle": 0,
	"wr_fast_start": 0, "wr_long_sleep": 0, "wr_skill_keep": 0, "wr_node_memory": 0, "wr_voyage_speed": 0, "wr_mochi_auto": 0,
	"medal_week": 0, "repair_kits": 0, "medals_total": 0, "mw_medal_repair_kit": 0, "mw_medal_rep_cert": 0, "mw_medal_signal_coin": 0,
	"mw_rot_0": 0, "mw_rot_1": 0, "mw_medal_seed_herb": 0,
	"herb_charges": 0, "tomato_buff": 0, "garden_seeded": 0, "rest_exp_milli": 0,
	"dm_large": 0, "dm_anchor": 0, "dm_vault": 0, "dm_alloy": 0, "dm_resonance": 0, "dm_rare_shop": 0, "dm_abyss": 0,
	"endings_seen": 0, "abyss_floor": 0, "abyss_next_unix": 0}
# warp (late_acts_design.md 1): route_coords held, coords_total ever, cycle_earned credit-equivalent this cycle, wr_* research levels
# end_* / ending (galaxy_extras_design.md 2): leaning points, chosen ending 1-3 (0 = none); sectors_seen = bit per act
# tutorial_step (onboarding_design.md): 1-10 = guide step, 11 = done, 99 = skipped or an old save
# galaxy (galaxy_design.md): system_at / travel_to = index + 1 in galaxy.json (0 = start / none); rep_* = rep + 101 (0 = start)
const PROGRESS_REQUIRED := ["summon_since_hero", "summon_since_legend", "summons", "next_mission_unix"]
const DEFAULT_DIR := "user://save/"
const MAIN_FILE := "save.json"
const BACKUP_FILES := ["save.bak1.json", "save.bak2.json"]
const TMP_FILE := "save.tmp"


# Fills missing roster / inventory / missions the way version 1 data is converted:
# placed crew and decorations become owned, no missions. Returns a shallow copy.
static func complete_state(state: Dictionary) -> Dictionary:
	var s := state.duplicate()
	var layout: ShipLayout = s["layout"]
	if not (s.get("crew_roster") is CrewRoster):
		s["crew_roster"] = CrewRoster.from_layout(layout)
	if not (s.get("inventory") is Inventory):
		s["inventory"] = Inventory.from_layout(layout)
	if not (s.get("missions") is MissionLog):
		s["missions"] = MissionLog.new()
	if not (s.get("progress") is Dictionary):
		s["progress"] = PROGRESS_DEFAULTS.duplicate()
	if not (s.get("outfit") is ShipOutfit):
		s["outfit"] = ShipOutfit.new()
	return s


# Cross-checks a complete state. Returns OK or the matching ERR_INVALID_* code.
static func validate_state(state: Dictionary) -> int:
	var layout: ShipLayout = state["layout"]
	if layout.validate() != ShipLayout.OK:
		return ERR_INVALID_LAYOUT
	var roster: CrewRoster = state["crew_roster"]
	if not roster.covers_layout(layout):
		return ERR_INVALID_CREW
	var inv: Inventory = state["inventory"]
	if not inv.covers_layout(layout):
		return ERR_INVALID_INVENTORY
	var missions: MissionLog = state["missions"]
	if missions.validate(roster, layout) != MissionLog.OK:
		return ERR_INVALID_MISSIONS
	var outfit: ShipOutfit = state["outfit"]
	if not outfit.validate(roster):
		return ERR_INVALID_OUTFIT
	return OK


static func encode(state: Dictionary, now_unix: int) -> String:
	var s := complete_state(state)
	var resources := {}
	var res: Dictionary = s.get("resources", {})
	for key in res:
		var n: BigNum = res[key]
		resources[str(key)] = {"m": n.mantissa, "e": n.exponent}
	var layout: ShipLayout = s["layout"]
	var data := {"saved_unix": now_unix, "resources": resources, "layout": layout.to_dict(),
		"crew_roster": s["crew_roster"].to_dict(), "inventory": s["inventory"].to_dict(),
		"missions": s["missions"].to_dict(), "progress": _progress_out(s["progress"]),
		"outfit": s["outfit"].to_dict(), "nodes": _nodes_out(s.get("nodes", {})),
		"fleet": _fleet_out(s.get("fleet", [])), "control": _control_out(s.get("control", {})),
		"war": _war_out(s.get("war", {})), "garden": _garden_out(s.get("garden", {}))}
	# sort_keys + full_precision: deterministic text, no BigNum mantissa loss.
	var data_json := JSON.stringify(data, "", true, true)
	var envelope := {
		"format": FORMAT_ID,
		"version": CURRENT_VERSION,
		"checksum": data_json.sha256_text(),
		"data_json": data_json,
	}
	return JSON.stringify(envelope)


# Returns {error, state}; state is empty on error. Version 1 data is converted (complete_state).
static func decode(text: String, module_defs: Dictionary) -> Dictionary:
	var fail := func(code: int) -> Dictionary: return {"error": code, "state": {}}
	var parser := JSON.new()
	if parser.parse(text) != OK or typeof(parser.data) != TYPE_DICTIONARY:
		return fail.call(ERR_PARSE)
	var env: Dictionary = parser.data
	if env.get("format", "") != FORMAT_ID or not JsonCheck.is_number(env.get("version")) \
			or typeof(env.get("data_json")) != TYPE_STRING or typeof(env.get("checksum")) != TYPE_STRING:
		return fail.call(ERR_FORMAT)
	var version: int = int(env["version"])
	if version < 1 or version > CURRENT_VERSION:
		return fail.call(ERR_VERSION)
	var data_json: String = env["data_json"]
	if data_json.sha256_text() != env["checksum"]:
		return fail.call(ERR_CHECKSUM)
	var inner := JSON.new()
	if inner.parse(data_json) != OK or typeof(inner.data) != TYPE_DICTIONARY:
		return fail.call(ERR_PARSE)
	var data: Dictionary = inner.data
	if version >= 2:
		for key in (DATA_KEYS_V3 if version >= 3 else DATA_KEYS_V2):
			if not data.has(key):
				return fail.call(ERR_MISSING_FIELD)
		if not JsonCheck.whole(data["saved_unix"], 0):
			return fail.call(ERR_MISSING_FIELD)
	var resources = _parse_resources(data.get("resources", {}))
	if resources == null:
		return fail.call(ERR_INVALID_RESOURCES)
	if not JsonCheck.is_dict(data.get("layout", {})):
		return fail.call(ERR_INVALID_LAYOUT)
	var layout := ShipLayout.from_dict(data.get("layout", {}), module_defs)
	if layout == null:
		return fail.call(ERR_INVALID_LAYOUT)
	var state := {"resources": resources, "layout": layout, "saved_unix": int(data.get("saved_unix", 0))}
	if version >= 2:
		state["crew_roster"] = CrewRoster.from_dict(data["crew_roster"])
		if state["crew_roster"] == null:
			return fail.call(ERR_INVALID_CREW)
		state["inventory"] = Inventory.from_dict(data["inventory"])
		if state["inventory"] == null:
			return fail.call(ERR_INVALID_INVENTORY)
		state["missions"] = MissionLog.from_dict(data["missions"])
		if state["missions"] == null:
			return fail.call(ERR_INVALID_MISSIONS)
	if version >= 3:
		state["progress"] = _parse_progress(data["progress"])
		if state["progress"] == null:
			return fail.call(ERR_INVALID_PROGRESS)
		state["outfit"] = ShipOutfit.from_dict(data.get("outfit"))  # optional: added after version 3 shipped
		if state["outfit"] == null:
			return fail.call(ERR_INVALID_OUTFIT)
		state["nodes"] = _parse_nodes(data.get("nodes", {}))  # optional: galaxy v3.8 phase 2
		if state["nodes"] == null:
			return fail.call(ERR_INVALID_PROGRESS)
		state["fleet"] = _parse_fleet(data.get("fleet", []))  # optional: galaxy v3.8 phase 3
		if state["fleet"] == null:
			return fail.call(ERR_INVALID_PROGRESS)
		state["control"] = _parse_control(data.get("control", {}))  # optional: galaxy v3.8 phase 4
		if state["control"] == null:
			return fail.call(ERR_INVALID_PROGRESS)
		state["war"] = _parse_war(data.get("war", {}))  # optional: galaxy v3.8 phase 5
		if state["war"] == null:
			return fail.call(ERR_INVALID_PROGRESS)
		state["garden"] = _parse_garden(data.get("garden", {}))  # optional: v4.0 act 4 garden
		if state["garden"] == null:
			return fail.call(ERR_INVALID_PROGRESS)
	state = complete_state(state)
	var err := validate_state(state)
	if err != OK:
		return fail.call(err)
	return {"error": OK, "state": state}


# My resource nodes (galaxy_design.md 4): {node id: {lv, since, raid}} as whole numbers.
static func _nodes_out(n) -> Dictionary:
	var out := {}
	if n is Dictionary:
		for id in n:
			out[str(id)] = {"lv": int(n[id].get("lv", 1)), "since": int(n[id].get("since", 0)), "raid": int(n[id].get("raid", 0))}
	return out


static func _parse_nodes(n):
	if not JsonCheck.is_dict(n):
		return null
	var out := {}
	for id in n:
		var e = n[id]
		if not JsonCheck.is_dict(e):
			return null
		for k in ["lv", "since", "raid"]:
			if not JsonCheck.whole(e.get(k), 0):
				return null
		out[str(id)] = {"lv": clampi(int(e["lv"]), 1, 3), "since": int(e["since"]), "raid": int(e["raid"])}
	return out


# My control per system (galaxy_design.md 5): {system id: {pct, pact, toll}} as whole numbers.
static func _control_out(c) -> Dictionary:
	var out := {}
	if c is Dictionary:
		for id in c:
			out[str(id)] = {"pct": int(c[id].get("pct", 0)), "pact": int(c[id].get("pact", 0)), "toll": int(c[id].get("toll", 0))}
	return out


static func _parse_control(c):
	if not JsonCheck.is_dict(c):
		return null
	var out := {}
	for id in c:
		var e = c[id]
		if not JsonCheck.is_dict(e):
			return null
		for k in ["pct", "pact", "toll"]:
			if not JsonCheck.whole(e.get(k, 0), 0):
				return null
		out[str(id)] = {"pct": clampi(int(e.get("pct", 0)), 0, 100), "pact": clampi(int(e.get("pact", 0)), 0, 1),
			"toll": int(e.get("toll", 0))}
	return out


const WAR_INTS := ["id", "end", "wins", "fights", "counter"]
const WAR_STRS := ["sys", "atk", "def", "side"]


# Faction war (galaxy_design.md 6-3): {cur: {} or war dict, owners: {system id: faction}}.
static func _war_out(w) -> Dictionary:
	var cur := {}
	var owners := {}
	if w is Dictionary:
		var c = w.get("cur", {})
		if c is Dictionary and not c.is_empty():
			for k in WAR_INTS:
				cur[k] = int(c.get(k, 0))
			for k in WAR_STRS:
				cur[k] = str(c.get(k, ""))
		var o = w.get("owners", {})
		if o is Dictionary:
			for id in o:
				owners[str(id)] = str(o[id])
	return {"cur": cur, "owners": owners}


static func _parse_war(w):
	if not JsonCheck.is_dict(w):
		return null
	var c = w.get("cur", {})
	var o = w.get("owners", {})
	if not JsonCheck.is_dict(c) or not JsonCheck.is_dict(o):
		return null
	var cur := {}
	if not c.is_empty():
		for k in WAR_INTS:
			if not JsonCheck.whole(c.get(k), 0):
				return null
			cur[k] = int(c[k])
		for k in WAR_STRS:
			if typeof(c.get(k)) != TYPE_STRING:
				return null
			cur[k] = str(c[k])
	var owners := {}
	for id in o:
		if typeof(o[id]) != TYPE_STRING:
			return null
		owners[str(id)] = str(o[id])
	return {"cur": cur, "owners": owners}


# My escorts (galaxy_design.md 6): [{id, row, repair, out}].
static func _fleet_out(f) -> Array:
	var out: Array = []
	if f is Array:
		for e in f:
			out.append({"id": str(e.get("id", "")), "row": str(e.get("row", "front")), "repair": int(e.get("repair", 0)),
				"out": str(e.get("out", ""))})
	return out


static func _parse_fleet(f):
	if typeof(f) != TYPE_ARRAY:
		return null
	var out: Array = []
	for e in f:
		if not JsonCheck.is_dict(e) or typeof(e.get("id")) != TYPE_STRING or typeof(e.get("out", "")) != TYPE_STRING \
				or not JsonCheck.whole(e.get("repair", 0), 0) or not (str(e.get("row", "")) in ["front", "back"]):
			return null
		out.append({"id": str(e["id"]), "row": str(e["row"]), "repair": int(e.get("repair", 0)), "out": str(e.get("out", ""))})
	return out


# Every PROGRESS_DEFAULTS key as an int (missing keys take the default).
static func _progress_out(p: Dictionary) -> Dictionary:
	var out := {}
	for key in PROGRESS_DEFAULTS:
		out[key] = int(p.get(key, PROGRESS_DEFAULTS[key]))
	return out


# Dictionary of whole numbers >= 0 for every PROGRESS_DEFAULTS key, or null.
static func _parse_progress(p):
	if not JsonCheck.is_dict(p):
		return null
	var out := {}
	for key in PROGRESS_DEFAULTS:
		if not p.has(key) and not PROGRESS_REQUIRED.has(key):
			out[key] = int(PROGRESS_DEFAULTS[key])  # added after version 3 shipped (ship tier, voyages)
			continue
		if not JsonCheck.whole(p.get(key), 0):
			return null
		out[key] = int(p[key])
	return out


# {id: BigNum}, or null if an entry is not {m: number, e: whole number}.
static func _parse_resources(res):
	if not JsonCheck.is_dict(res):
		return null
	var resources := {}
	for key in res:
		var v = res[key]
		if not JsonCheck.is_dict(v) or not JsonCheck.is_number(v.get("m")) \
				or not JsonCheck.whole(v.get("e"), -JsonCheck.MAX_WHOLE):
			return null
		resources[str(key)] = BigNum.from_parts(float(v["m"]), int(v["e"]))
	return resources


# WARNING: overwrites save files. Writes tmp, rotates main -> bak1 -> bak2, then tmp -> main.
# An invalid state (validate_state) is refused before any file is touched.
static func save(dir: String, state: Dictionary, now_unix: int) -> int:
	var err := validate_state(complete_state(state))
	if err != OK:
		return err
	DirAccess.make_dir_recursive_absolute(dir)
	var f := FileAccess.open(dir + TMP_FILE, FileAccess.WRITE)
	if f == null:
		return ERR_WRITE
	f.store_string(encode(state, now_unix))
	f.close()
	var chain: Array = [MAIN_FILE] + BACKUP_FILES
	for i in range(chain.size() - 1, 0, -1):
		if FileAccess.file_exists(dir + chain[i - 1]):
			if _replace(dir + chain[i - 1], dir + chain[i]) != OK:
				return ERR_WRITE
	return OK if _replace(dir + TMP_FILE, dir + MAIN_FILE) == OK else ERR_WRITE


# WARNING: deletes `to` before renaming (rename-over-existing behavior differs by OS).
static func _replace(from: String, to: String) -> int:
	if FileAccess.file_exists(to) and DirAccess.remove_absolute(to) != OK:
		return ERR_WRITE
	return OK if DirAccess.rename_absolute(from, to) == OK else ERR_WRITE


# Tries main, then bak1, bak2. Returns {error, state, source}; source is "main"/"bak1"/"bak2" or "".
# Old Godot default user folder (before use_custom_user_dir, save_cloud_design.md 1). Linux uses a lower-case "godot".
static func legacy_dir() -> String:
	var vendor := "godot" if OS.get_name() == "Linux" else "Godot"
	return OS.get_data_dir().path_join(vendor).path_join("app_userdata").path_join("Stardust Fleet").path_join("save") + "/"


# One-time copy of save files into new_dir when it has no main save yet. Old files are kept. Returns files copied.
static func migrate(old_dir: String, new_dir: String) -> int:
	if FileAccess.file_exists(new_dir + MAIN_FILE) or not FileAccess.file_exists(old_dir + MAIN_FILE):
		return 0
	DirAccess.make_dir_recursive_absolute(new_dir)
	var copied := 0
	for name in [MAIN_FILE] + BACKUP_FILES:
		if FileAccess.file_exists(old_dir + name) and DirAccess.copy_absolute(old_dir + name, new_dir + name) == OK:
			copied += 1
	return copied


static func load_game(dir: String, module_defs: Dictionary) -> Dictionary:
	var names: Array = [MAIN_FILE] + BACKUP_FILES
	var sources := ["main", "bak1", "bak2"]
	var first_error := ERR_NOT_FOUND
	for i in names.size():
		var path: String = dir + names[i]
		if not FileAccess.file_exists(path):
			continue
		var r := decode(FileAccess.get_file_as_string(path), module_defs)
		if r["error"] == OK:
			r["source"] = sources[i]
			return r
		if first_error == ERR_NOT_FOUND:
			first_error = r["error"]
	return {"error": first_error, "state": {}, "source": ""}


# Garden beds (late_acts_design.md 2): {room instance id: [[plant index, planted unix] or []]}.
static func _garden_out(g) -> Dictionary:
	var out := {}
	if g is Dictionary:
		for id in g:
			var beds: Array = []
			for b in (g[id] if g[id] is Array else []):
				beds.append([int(b[0]), int(b[1])] if b is Array and b.size() >= 2 else [])
			out[str(id)] = beds
	return out


static func _parse_garden(g):
	if not JsonCheck.is_dict(g):
		return null
	var out := {}
	for id in g:
		if not (g[id] is Array):
			return null
		var beds: Array = []
		for b in g[id]:
			if not (b is Array) or (b.size() != 0 and b.size() != 2):
				return null
			if b.size() == 2:
				if not JsonCheck.whole(b[0], 0) or not JsonCheck.whole(b[1], 0):
					return null
				beds.append([int(b[0]), int(b[1])])
			else:
				beds.append([])
		out[str(id)] = beds
	return out
