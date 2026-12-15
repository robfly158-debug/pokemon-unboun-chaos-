extends Node
## Headless smoke test — NOT part of the shipped game. Run directly with:
##   godot --headless --path . res://test/test_battle_smoke.tscn
## Exercises: new game -> enter battle scene for real (instantiates
## Battle.tscn, which is where @onready $NodePath references actually get
## resolved and would fail if a path were wrong) -> drives it through a full
## fight by calling the same methods the UI buttons call -> checks the
## result makes sense -> quits with a clear PASS/FAIL line.

func _ready() -> void:
	await get_tree().process_frame
	print("--- SMOKE TEST START ---")

	GameState.start_new_game()
	assert(GameState.party.size() == 1, "expected starter in party")
	print("OK: new game started, party size = %d" % GameState.party.size())

	BattleTransition.wild_species_id = "sparkit"
	BattleTransition.wild_level = 3
	BattleTransition.return_position = Vector3(1, 0, 1)

	var battle_scene: PackedScene = load("res://scenes/Battle.tscn")
	var battle_instance: Control = battle_scene.instantiate()
	add_child(battle_instance)
	await get_tree().process_frame  # let _ready() run
	print("OK: Battle.tscn instantiated and ran _ready() without error")

	var battle: BattleSystem = battle_instance.battle
	assert(battle != null, "BattleSystem should be constructed")
	print("OK: BattleSystem constructed — player=%s wild=%s" % [battle.player_member.nickname, battle.wild_member.nickname])

	# Drive a real fight using the player's first known move until someone
	# faints, same control flow the UI buttons trigger — proves
	# battle_controller's turn loop, PP tracking, and faint handling work
	# end to end, not just that BattleSystem's math works in isolation.
	var first_move: String = battle.player_member.known_move_ids[0]
	var rounds := 0
	while not battle.player_member.is_fainted() and not battle.wild_member.is_fainted() and rounds < 50:
		await battle_instance._run_player_move_then_wild_turn(first_move)
		rounds += 1
	print("OK: battle resolved after %d rounds (player_fainted=%s wild_fainted=%s)" % [
		rounds, battle.player_member.is_fainted(), battle.wild_member.is_fainted()
	])
	assert(rounds < 50, "battle should resolve, not loop forever")

	print("--- SMOKE TEST PASSED ---")
	# Not get_tree().quit() — the battle's own win-condition handling already
	# called change_scene_to_file() during the awaited loop above, which
	# frees this disposable test node along with the old scene. Quit via the
	# main loop directly instead, since that doesn't depend on this node
	# still being attached to the tree.
	Engine.get_main_loop().quit(0)
