extends Node
## Autoload singleton (registered in project.godot as "BattleTransition").
## Carries the handful of parameters a battle scene needs across the
## scene-change boundary (Godot scenes don't get constructor arguments),
## and remembers where to send the player back to afterward.

const BATTLE_SCENE := "res://scenes/Battle.tscn"
const OVERWORLD_SCENE := "res://scenes/Overworld.tscn"

var wild_species_id: String = ""
var wild_level: int = 5
var return_position: Vector3 = Vector3.ZERO
var last_result: String = ""  # "win" | "fled" | "caught" | "lost", read by Overworld on return
## True for exactly one Overworld._ready() after a battle — distinguishes
## "just returned from battle, restore position" from "fresh boot, position
## happens to be zero." Overworld clears it after consuming it.
var returning_from_battle: bool = false

func start_wild_encounter(species_id: String, level: int, player_position: Vector3) -> void:
	wild_species_id = species_id
	wild_level = level
	return_position = player_position
	get_tree().change_scene_to_file(BATTLE_SCENE)

func end_battle(result: String) -> void:
	last_result = result
	returning_from_battle = true
	get_tree().change_scene_to_file(OVERWORLD_SCENE)
