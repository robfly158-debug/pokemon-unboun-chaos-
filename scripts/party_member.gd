class_name PartyMember
extends RefCounted
## Runtime state for one owned creature — a specific individual, not the
## species definition. Looks up its species/moves from Database by id so
## save files only need to store small primitive data, not resource refs.

var species_id: String = ""
var nickname: String = ""
var level: int = 5
var exp: int = 0
var current_hp: int = 1
## Ids of moves this individual currently has equipped, in slot order.
var known_move_ids: Array[String] = []
## move_id -> pp remaining (separate from MoveData.max_pp, which is the cap).
var move_pp: Dictionary = {}

static func create(species_id_: String, level_: int) -> PartyMember:
	var member := PartyMember.new()
	member.species_id = species_id_
	member.level = level_
	var species := Database.get_species(species_id_)
	member.nickname = species.display_name if species else species_id_
	member.known_move_ids = species.get_moves_known_by_level(level_) if species else []
	for move_id in member.known_move_ids:
		var move := Database.get_move(move_id)
		member.move_pp[move_id] = move.max_pp if move else 0
	member.current_hp = member.get_max_hp()
	return member

func get_species() -> CreatureSpecies:
	return Database.get_species(species_id)

func get_max_hp() -> int:
	var species := get_species()
	if species == null:
		return 1
	return species.base_hp + level * 3

func get_attack() -> int:
	var species := get_species()
	if species == null:
		return 1
	return species.base_attack + level * 2

func get_defense() -> int:
	var species := get_species()
	if species == null:
		return 1
	return species.base_defense + level * 2

func get_speed() -> int:
	var species := get_species()
	if species == null:
		return 1
	return species.base_speed + level * 2

func is_fainted() -> bool:
	return current_hp <= 0

func apply_damage(amount: int) -> void:
	current_hp = clampi(current_hp - amount, 0, get_max_hp())

func heal(amount: int) -> void:
	current_hp = clampi(current_hp + amount, 0, get_max_hp())

## Checks evolution eligibility; caller (GameState) handles actually
## swapping species_id so it can fire a UI event around it.
func is_ready_to_evolve() -> bool:
	var species := get_species()
	return species != null and species.evolves_into != "" and level >= species.evolves_at_level

func to_dict() -> Dictionary:
	return {
		"species_id": species_id,
		"nickname": nickname,
		"level": level,
		"exp": exp,
		"current_hp": current_hp,
		"known_move_ids": known_move_ids,
		"move_pp": move_pp,
	}

static func from_dict(data: Dictionary) -> PartyMember:
	var member := PartyMember.new()
	member.species_id = data.get("species_id", "")
	member.nickname = data.get("nickname", "")
	member.level = data.get("level", 5)
	member.exp = data.get("exp", 0)
	member.current_hp = data.get("current_hp", 1)
	var ids: Array[String] = []
	for id in data.get("known_move_ids", []):
		ids.append(String(id))
	member.known_move_ids = ids
	member.move_pp = data.get("move_pp", {})
	return member
