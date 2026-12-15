class_name CreatureSpecies
extends Resource
## Static definition of one original creature species (not an instance you
## own — see PartyMember in game_state.gd for the runtime, per-creature
## state: level, current HP, learned moves, etc).

@export var id: String = ""
@export var display_name: String = ""
@export var types: Array[String] = []

@export_group("Base Stats")
@export var base_hp: int = 50
@export var base_attack: int = 50
@export var base_defense: int = 50
@export var base_speed: int = 50

@export_group("Progression")
## Move id -> minimum level at which it's learned.
@export var learnset: Dictionary = {}
## Species id this evolves into, or "" if none.
@export var evolves_into: String = ""
@export var evolves_at_level: int = 0

@export_group("Presentation")
@export var description: String = ""
## Placeholder hook: point this at a real model/scene once art exists.
## Until then, battle_scene.gd and overworld encounter spawners fall back
## to a simple primitive mesh colored by this creature's primary type.
@export var model_scene: PackedScene

func get_primary_type() -> String:
	return types[0] if types.size() > 0 else "Wild"

func get_moves_known_by_level(level: int) -> Array[String]:
	var known: Array[String] = []
	for move_id in learnset:
		if learnset[move_id] <= level:
			known.append(move_id)
	return known
