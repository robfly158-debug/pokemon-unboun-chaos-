extends Node
## Headless smoke test for the debug cheat gate in pause_menu.gd. Not part
## of the shipped game. Run with:
##   godot --headless --path . res://test/test_pause_menu_smoke.tscn

const PauseMenuScene := preload("res://scenes/PauseMenu.tscn")

func _ready() -> void:
	await _run()

func _run() -> void:
	print("--- PAUSE MENU SMOKE TEST START ---")

	GameState.start_new_game()
	var party_size_before := GameState.party.size()

	var pause_menu := PauseMenuScene.instantiate()
	add_child(pause_menu)
	await get_tree().process_frame

	# Species dropdown should be populated from the full roster.
	var species_option: OptionButton = pause_menu.get_node("CenterContainer/CheatsPanel/VBox/AddRow/SpeciesOption")
	assert(species_option.item_count == Database.species_by_id.size())
	assert(species_option.item_count > 0)
	print("OK: species dropdown populated with ", species_option.item_count, " species")

	# Cheats panel hidden for an ordinary name.
	GameState.player_name = "Trainer"
	pause_menu._refresh()
	assert(pause_menu.cheats_button.visible == false)
	print("OK: cheats hidden for player_name='Trainer'")

	# Cheats panel visible for the exact debug username.
	GameState.player_name = "SpawnHax"
	pause_menu._refresh()
	assert(pause_menu.cheats_button.visible == true)
	print("OK: cheats visible for player_name='SpawnHax'")

	# Case-insensitive, whitespace-trimmed match.
	GameState.player_name = "  spawnHAX  "
	pause_menu._refresh()
	assert(pause_menu.cheats_button.visible == true)
	print("OK: cheats visible for player_name='  spawnHAX  ' (case/whitespace insensitive)")

	# A near-miss must NOT unlock cheats.
	GameState.player_name = "SpawnHax2"
	pause_menu._refresh()
	assert(pause_menu.cheats_button.visible == false)
	print("OK: cheats hidden for player_name='SpawnHax2' (near-miss rejected)")

	# Exercise the actual cheat actions.
	GameState.player_name = "SpawnHax"
	pause_menu._refresh()

	var member := GameState.party[0]
	member.current_hp = 1
	pause_menu._on_heal_pressed()
	assert(member.current_hp == member.get_max_hp())
	print("OK: heal cheat restores full HP")

	var spheres_before: int = GameState.inventory.get("capture_sphere", 0)
	pause_menu._on_spheres_pressed()
	assert(GameState.inventory.get("capture_sphere", 0) == spheres_before + 10)
	print("OK: capture sphere cheat adds 10")

	var level_before := member.level
	pause_menu._on_level_up_pressed()
	assert(member.level == level_before + 5)
	print("OK: level-up cheat adds 5 levels")

	pause_menu._on_add_creature_pressed()
	assert(GameState.party.size() == party_size_before + 1)
	print("OK: add-creature cheat grows the party")

	pause_menu._on_no_encounters_toggled(true)
	assert(GameState.debug_no_encounters == true)
	pause_menu._on_no_encounters_toggled(false)
	assert(GameState.debug_no_encounters == false)
	print("OK: no-encounters toggle flips GameState flag")

	print("--- PAUSE MENU SMOKE TEST PASSED ---")
	Engine.get_main_loop().quit(0)
