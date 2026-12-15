extends Node3D
## Root script for Overworld.tscn. Handles first-boot new-game setup and
## restoring the player after returning from a battle.

@onready var player: CharacterBody3D = $Player
@onready var status_label: Label = $UI/StatusLabel

func _ready() -> void:
	if GameState.party.is_empty():
		GameState.start_new_game()
		_set_status("New game started — four areas to explore: grass, ashfield, mire, and the boneyard.")
	elif BattleTransition.returning_from_battle:
		player.global_position = BattleTransition.return_position
		_set_status(_status_for_result(BattleTransition.last_result))
		BattleTransition.returning_from_battle = false

func _set_status(text: String) -> void:
	if status_label:
		status_label.text = text

func _status_for_result(result: String) -> String:
	match result:
		"win":
			return "You won the battle!"
		"caught":
			return "Caught it! Added to your party."
		"fled":
			return "Got away safely."
		"lost":
			return "Your party was wiped — recovered at the last safe spot."
		_:
			return ""
