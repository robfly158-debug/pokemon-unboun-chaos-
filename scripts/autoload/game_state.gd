extends Node
## Autoload singleton (registered in project.godot as "GameState").
## Owns the player's party, inventory, and save/load. Battle and overworld
## scenes read/write through this rather than holding their own copies.

const SAVE_PATH := "user://save.json"
const MAX_PARTY_SIZE := 6

var party: Array[PartyMember] = []
var inventory: Dictionary = {}       # item_id -> count
var player_position: Vector3 = Vector3.ZERO
var player_name: String = "Trainer"

## Runtime-only debug flag, set from the debug cheat menu (pause_menu.gd).
## Never saved to disk.
var debug_no_encounters: bool = false

signal creature_fainted(member: PartyMember)
signal creature_evolved(member: PartyMember, from_id: String, to_id: String)

func add_to_party(member: PartyMember) -> bool:
	if party.size() >= MAX_PARTY_SIZE:
		return false
	party.append(member)
	return true

func get_first_usable_party_member() -> PartyMember:
	for member in party:
		if not member.is_fainted():
			return member
	return null

func is_party_wiped() -> bool:
	for member in party:
		if not member.is_fainted():
			return false
	return true

func add_item(item_id: String, count: int = 1) -> void:
	inventory[item_id] = inventory.get(item_id, 0) + count

func remove_item(item_id: String, count: int = 1) -> bool:
	if inventory.get(item_id, 0) < count:
		return false
	inventory[item_id] -= count
	if inventory[item_id] <= 0:
		inventory.erase(item_id)
	return true

## Called by the battle system after a victory; applies exp and checks for
## an evolution, emitting creature_evolved if one happens.
func grant_exp(member: PartyMember, amount: int) -> void:
	member.exp += amount
	var exp_to_level := member.level * 20
	while member.exp >= exp_to_level and member.level < 100:
		member.exp -= exp_to_level
		member.level += 1
		exp_to_level = member.level * 20
	if member.is_ready_to_evolve():
		var species := member.get_species()
		var from_id := member.species_id
		member.species_id = species.evolves_into
		creature_evolved.emit(member, from_id, member.species_id)

func save_game() -> bool:
	var data := {
		"player_name": player_name,
		"player_position": [player_position.x, player_position.y, player_position.z],
		"inventory": inventory,
		"party": party.map(func(m): return m.to_dict()),
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("[GameState] Could not open save file for writing")
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	return true

func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	var text := file.get_as_text()
	file.close()

	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("[GameState] Save file is corrupt or not an object")
		return false

	player_name = parsed.get("player_name", "Trainer")
	var pos: Array = parsed.get("player_position", [0, 0, 0])
	player_position = Vector3(pos[0], pos[1], pos[2])
	inventory = parsed.get("inventory", {})

	party.clear()
	for member_data in parsed.get("party", []):
		party.append(PartyMember.from_dict(member_data))
	return true

func start_new_game() -> void:
	party.clear()
	inventory.clear()
	player_position = Vector3.ZERO
	var starter := PartyMember.create("fenbit", 5)
	add_to_party(starter)
	add_item("capture_sphere", 5)
